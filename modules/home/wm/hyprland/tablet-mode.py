import array
import fcntl
import os
import select
import shutil
import subprocess
import sys
import time
from ctypes import CDLL, c_char_p, c_int, c_uint32, get_errno

import evdev
from evdev import ecodes as e

TARGET_UID = os.getuid()
RUNTIME_DIR = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{TARGET_UID}")
STATE_FILE = os.path.join(RUNTIME_DIR, "tablet-mode")
WVKBD = os.environ.get("WVKBD", "wvkbd-mobintl")

# Only keyboards on buses that can actually be detached count. x86 machines
# always expose an "AT Translated Set 2 keyboard" on i8042 even with no cover.
HOTPLUG_BUSES = (0x03, 0x05)  # BUS_USB, BUS_BLUETOOTH
ALPHA_KEYS = {e.KEY_A, e.KEY_Q, e.KEY_Z}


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
    def __init__(self):
        self.proc = None
        self.auto = None
        self.last_failure = 0.0

    def stop(self):
        if self.proc is None:
            return
        if self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                self.proc.kill()
                self.proc.wait(timeout=2)
        self.proc = None
        self.auto = None

    def ensure(self, auto):
        if self.proc is not None:
            if self.proc.poll() is None and self.auto == auto:
                return
            self.stop()

        env = wayland_env()
        if env is None:
            now = time.monotonic()
            if now - self.last_failure >= 5:
                log("no Wayland session available yet; waiting")
                self.last_failure = now
            return

        args = [WVKBD, "--hidden", "-H", "300", "-L", "300"]
        if auto:
            args.append("--auto")
        try:
            self.proc = subprocess.Popen(
                args,
                env=env,
                stdin=subprocess.DEVNULL,
                close_fds=True,
            )
            self.auto = auto
            log(f"started {WVKBD} ({'tablet mode' if auto else 'laptop mode'})")
        except OSError as exc:
            log(f"failed to start {WVKBD}: {exc}")
            self.proc = None
            self.auto = None


def main():
    if shutil.which(WVKBD) is None and not os.path.exists(WVKBD):
        log(f"{WVKBD} not found")
        return 1

    ino = inotify_devinput()
    switch = find_tablet_switch()
    log(f"tablet switch: {switch.name if switch else 'none (treating as no cover)'}")

    keyboards = KeyboardManager()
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
        keyboards.ensure(auto=not state["KEYBOARD_USABLE"])

    try:
        apply()
        while True:
            fds = [ino]
            if switch is not None:
                fds.append(switch.fd)
            try:
                ready, _, _ = select.select(fds, [], [], 1.0)
            except (OSError, ValueError):
                keyboards.stop()
                if switch is not None:
                    switch.close()
                switch = find_tablet_switch()
                continue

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
    finally:
        keyboards.stop()
        if switch is not None:
            switch.close()
        os.close(ino)


if __name__ == "__main__":
    sys.exit(main())
