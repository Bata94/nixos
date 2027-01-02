import array
import fcntl
import json
import os
import select
import shutil
import signal
import socket
import subprocess
import sys
import time
from ctypes import CDLL, c_char_p, c_int, c_ulong, c_uint32, get_errno

import evdev
from evdev import ecodes as e

TARGET_UID = os.getuid()
RUNTIME_DIR = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{TARGET_UID}")
STATE_FILE = os.path.join(RUNTIME_DIR, "tablet-mode")
LOCK_FILE = os.path.join(RUNTIME_DIR, "wvkbd-locked")
SOCKET_PATH = os.path.join(RUNTIME_DIR, "wvkbd-control.sock")
WVKBD = os.environ.get("WVKBD", "wvkbd-de")

# wvkbd uses a signalfd. A signal delivered before it installs the handler uses
# the default action, which terminates the process.
SIGNAL_READY_DELAY = 0.4

# Only keyboards on buses that can actually be detached count. x86 machines
# always expose an "AT Translated Set 2 keyboard" on i8042 even with no cover.
HOTPLUG_BUSES = (0x03, 0x05)  # BUS_USB, BUS_BLUETOOTH
ALPHA_KEYS = {e.KEY_A, e.KEY_Q, e.KEY_Z}

PR_SET_PDEATHSIG = 1
_LIBC = CDLL("libc.so.6", use_errno=True)
_LIBC.prctl.argtypes = [c_int, c_ulong, c_ulong, c_ulong, c_ulong]
_LIBC.prctl.restype = c_int


def child_preexec(parent_pid):
    def setup():
        # Ensure a wvkbd process cannot outlive its controller, even when the
        # controller is killed outside systemd's cgroup cleanup.
        _LIBC.prctl(PR_SET_PDEATHSIG, signal.SIGTERM, 0, 0, 0)
        if os.getppid() != parent_pid:
            os.kill(os.getpid(), signal.SIGTERM)

    return setup


def log(*args):
    print(*args, flush=True)


def find_tablet_switch():
    for path in evdev.list_devices():
        try:
            dev = evdev.InputDevice(path)
        except OSError:
            continue
        try:
            caps = dev.capabilities().get(e.EV_SW) or []
        except OSError:
            dev.close()
            continue
        if e.SW_TABLET_MODE in caps:
            return dev
        dev.close()
    return None


def read_tablet_mode(dev):
    buf = array.array("B", [0] * 8)
    fcntl.ioctl(dev.fd, 0x8008451B, buf)  # EVIOCGSW(8)
    bits = int.from_bytes(buf.tobytes(), "little")
    return bool((bits >> e.SW_TABLET_MODE) & 1)


def keyboard_attached():
    for path in evdev.list_devices():
        try:
            dev = evdev.InputDevice(path)
        except OSError:
            continue
        try:
            keys = set(dev.capabilities().get(e.EV_KEY, []))
            if ALPHA_KEYS <= keys and dev.info.bustype in HOTPLUG_BUSES:
                return True
        finally:
            dev.close()
    return False


def publish(state):
    body = "".join(f"{key}={value}\n" for key, value in state.items())
    tmp = f"{STATE_FILE}.tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(body)
    os.replace(tmp, STATE_FILE)
    os.chmod(STATE_FILE, 0o644)


def set_lock_marker(locked):
    try:
        if locked:
            tmp = f"{LOCK_FILE}.tmp"
            with open(tmp, "w", encoding="utf-8") as fh:
                fh.write("1\n")
            os.replace(tmp, LOCK_FILE)
        else:
            try:
                os.unlink(LOCK_FILE)
            except FileNotFoundError:
                pass
    except OSError as exc:
        log(f"failed to update lock marker: {exc}")


def load_lock_marker():
    return os.path.exists(LOCK_FILE)


def wayland_env():
    env = os.environ.copy()
    env["XDG_RUNTIME_DIR"] = RUNTIME_DIR
    env.setdefault("DBUS_SESSION_BUS_ADDRESS", f"unix:path={RUNTIME_DIR}/bus")

    display = env.get("WAYLAND_DISPLAY")
    if display:
        path = display if os.path.isabs(display) else os.path.join(RUNTIME_DIR, display)
        if os.path.exists(path):
            return env

    try:
        names = sorted(os.listdir(RUNTIME_DIR))
    except OSError:
        return None
    for name in names:
        if name.startswith("wayland-") and not name.endswith(".lock"):
            if os.path.exists(os.path.join(RUNTIME_DIR, name)):
                env["WAYLAND_DISPLAY"] = name
                return env
    return None


def inotify_devinput():
    libc = CDLL("libc.so.6", use_errno=True)
    libc.inotify_init1.restype = c_int
    libc.inotify_add_watch.argtypes = [c_int, c_char_p, c_uint32]
    fd = libc.inotify_init1(0o4000)  # IN_NONBLOCK
    if fd < 0:
        raise OSError(get_errno(), "inotify_init1")
    IN_CREATE, IN_DELETE, IN_ATTRIB = 0x100, 0x200, 0x4
    if libc.inotify_add_watch(fd, b"/dev/input", IN_CREATE | IN_DELETE | IN_ATTRIB) < 0:
        raise OSError(get_errno(), "inotify_add_watch")
    return fd


class KeyboardManager:
    """Owns the only wvkbd process and serializes every visibility change."""

    def __init__(self, locked):
        self.proc = None
        self.mode = None
        self.locked = locked
        self.usable = True
        self.auto = False
        self.visible = False
        self.ready_at = 0.0
        self.pending_signal = None
        self.last_failure = 0.0

    def stop(self):
        self.pending_signal = None
        if self.proc is None:
            return
        if self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=1)
            except subprocess.TimeoutExpired:
                self.proc.kill()
                self.proc.wait(timeout=1)
        self.proc = None
        self.mode = None
        self.auto = False
        self.visible = False
        self.ready_at = 0.0

    def desired_mode(self):
        return (self.locked, self.usable)

    def ensure(self):
        now = time.monotonic()
        mode = self.desired_mode()

        if self.proc is not None and self.proc.poll() is None and self.mode == mode:
            self.flush_signal()
            return

        if self.proc is not None:
            log("wvkbd exited or its mode changed; restarting")
            self.stop()

        if now - self.last_failure < 1.0:
            return

        auto = not self.locked and not self.usable
        visible = self.locked and not self.usable
        env = wayland_env()
        if env is None:
            self.last_failure = now
            log("no Wayland session available yet; waiting")
            return

        args = [
            WVKBD,
            "--wayland-layer",
            "overlay",
            "-H",
            "300",
            "-L",
            "300",
        ]
        if auto:
            args.append("--auto")
        if not visible:
            args.append("--hidden")

        try:
            self.proc = subprocess.Popen(
                args,
                env=env,
                stdin=subprocess.DEVNULL,
                close_fds=True,
                preexec_fn=child_preexec(os.getpid()),
            )
        except OSError as exc:
            self.last_failure = now
            self.proc = None
            log(f"failed to start {WVKBD}: {exc}")
            return

        self.mode = mode
        self.auto = auto
        self.visible = visible
        self.ready_at = now + SIGNAL_READY_DELAY
        self.pending_signal = None
        log(
            f"started {WVKBD} "
            f"(locked={self.locked}, keyboard_usable={self.usable}, auto={auto}, visible={visible})"
        )

    def flush_signal(self):
        if self.pending_signal is None or self.proc is None:
            return
        if self.proc.poll() is not None:
            self.pending_signal = None
            return
        if time.monotonic() < self.ready_at:
            return
        sig = self.pending_signal
        self.pending_signal = None
        try:
            os.kill(self.proc.pid, sig)
        except OSError as exc:
            log(f"failed to signal wvkbd: {exc}")

    def send_visibility_signal(self, sig, visible):
        self.ensure()
        if self.proc is None or self.proc.poll() is not None:
            return
        self.visible = visible
        self.pending_signal = sig
        self.flush_signal()

    def show(self):
        if self.locked:
            return
        self.send_visibility_signal(signal.SIGUSR2, True)

    def hide(self):
        if self.locked:
            return
        self.send_visibility_signal(signal.SIGUSR1, False)

    def toggle(self):
        if self.locked:
            return
        self.ensure()
        if self.proc is None or self.proc.poll() is not None:
            return
        self.visible = not self.visible
        self.pending_signal = signal.SIGRTMIN
        self.flush_signal()

    def set_locked(self, locked):
        if self.locked == locked:
            return
        self.locked = locked
        set_lock_marker(locked)
        log(f"session locked={locked}")
        self.ensure()

    def set_usable(self, usable):
        if self.usable == usable:
            return
        self.usable = usable
        self.ensure()

    def status(self):
        running = self.proc is not None and self.proc.poll() is None
        return {
            "running": running,
            "pid": self.proc.pid if running else None,
            "locked": self.locked,
            "keyboard_usable": self.usable,
            "auto": self.auto,
            "visible": self.visible,
        }


def handle_client(conn, keyboards):
    try:
        conn.settimeout(0.2)
        data = b""
        while b"\n" not in data and len(data) < 256:
            chunk = conn.recv(256)
            if not chunk:
                break
            data += chunk
        command = data.decode("utf-8", "replace").strip().split(" ", 1)[0]

        if command == "lock":
            keyboards.set_locked(True)
        elif command == "unlock":
            keyboards.set_locked(False)
        elif command == "show":
            keyboards.show()
        elif command == "hide":
            keyboards.hide()
        elif command == "toggle":
            keyboards.toggle()
        elif command == "refresh":
            keyboards.ensure()
        elif command not in ("", "status"):
            conn.sendall(b"error: unknown command\n")
            return

        conn.sendall((json.dumps(keyboards.status()) + "\n").encode("utf-8"))
    except OSError as exc:
        log(f"control socket error: {exc}")
    finally:
        try:
            conn.close()
        except OSError:
            pass


def main():
    if shutil.which(WVKBD) is None and not os.path.exists(WVKBD):
        log(f"{WVKBD} not found")
        return 1

    running = [True]

    def stop(_signum, _frame):
        running[0] = False

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)

    ino = inotify_devinput()
    switch = find_tablet_switch()
    log(f"tablet switch: {switch.name if switch else 'none (treating as no cover)'}")

    # Bind the control socket before reading the lock marker so a hook that runs
    # while the service is starting either reaches us or leaves a marker that we
    # load below, instead of losing the lock transition.
    server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    try:
        os.unlink(SOCKET_PATH)
    except FileNotFoundError:
        pass
    server.bind(SOCKET_PATH)
    os.chmod(SOCKET_PATH, 0o600)
    server.listen(8)
    server.setblocking(False)

    keyboards = KeyboardManager(load_lock_marker())

    last_state = None

    def apply():
        nonlocal last_state
        tablet = False
        if switch is not None:
            try:
                tablet = read_tablet_mode(switch)
            except OSError:
                tablet = False
        attached = keyboard_attached()
        state = {
            "TABLET_MODE": int(tablet),
            "KEYBOARD_ATTACHED": int(attached),
            "KEYBOARD_USABLE": int(attached and not tablet),
        }
        if state != last_state:
            publish(state)
            log(
                f"tablet={state['TABLET_MODE']} "
                f"keyboard_attached={state['KEYBOARD_ATTACHED']} "
                f"keyboard_usable={state['KEYBOARD_USABLE']}"
            )
            last_state = state
        keyboards.set_usable(bool(state["KEYBOARD_USABLE"]))

    try:
        apply()
        keyboards.ensure()
        while running[0]:
            fds = [ino, server]
            if switch is not None:
                fds.append(switch.fd)
            try:
                ready, _, _ = select.select(fds, [], [], 0.2)
            except InterruptedError:
                continue
            except (OSError, ValueError):
                keyboards.stop()
                if switch is not None:
                    switch.close()
                switch = find_tablet_switch()
                continue

            if server in ready:
                while True:
                    try:
                        conn, _ = server.accept()
                    except BlockingIOError:
                        break
                    handle_client(conn, keyboards)

            if ino in ready:
                os.read(ino, 4096)
                old_switch = switch
                old_path = old_switch.path if old_switch else None
                switch = find_tablet_switch()
                if old_switch is not None:
                    old_switch.close()
                new_path = switch.path if switch else None
                if old_path != new_path:
                    log(f"tablet switch now: {switch.name if switch else 'none'}")
            elif switch is None:
                switch = find_tablet_switch()
                if switch is not None:
                    log(f"tablet switch now: {switch.name}")
            elif switch.fd in ready:
                try:
                    for _ in switch.read():
                        pass
                except OSError:
                    switch.close()
                    switch = find_tablet_switch()

            apply()
            keyboards.ensure()
    finally:
        keyboards.stop()
        if switch is not None:
            switch.close()
        os.close(ino)
        server.close()
        try:
            os.unlink(SOCKET_PATH)
        except FileNotFoundError:
            pass


if __name__ == "__main__":
    sys.exit(main())
