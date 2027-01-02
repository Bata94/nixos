import os
import socket
import sys
import time

RUNTIME_DIR = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
SOCKET_PATH = os.path.join(RUNTIME_DIR, "wvkbd-control.sock")
LOCK_FILE = os.path.join(RUNTIME_DIR, "wvkbd-locked")
COMMANDS = {"lock", "unlock", "show", "hide", "toggle", "status", "refresh"}


def update_lock_marker(locked):
    try:
        if locked:
            tmp = f"{LOCK_FILE}.{os.getpid()}.tmp"
            with open(tmp, "w", encoding="utf-8") as fh:
                fh.write("1\n")
            os.replace(tmp, LOCK_FILE)
        else:
            try:
                os.unlink(LOCK_FILE)
            except FileNotFoundError:
                pass
    except OSError:
        pass


def main():
    command = sys.argv[1] if len(sys.argv) > 1 else "toggle"
    if command not in COMMANDS:
        print(f"usage: wvkbdctl [{'|'.join(sorted(COMMANDS))}]", file=sys.stderr)
        return 2

    request = (command + "\n").encode("utf-8")
    deadline = time.monotonic() + 8.0
    reply = b""
    sent = False

    while time.monotonic() < deadline:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as conn:
            conn.settimeout(6.0)
            try:
                conn.connect(SOCKET_PATH)
            except OSError:
                time.sleep(0.05)
                continue

            try:
                conn.sendall(request)
                sent = True
                while b"\n" not in reply:
                    chunk = conn.recv(4096)
                    if not chunk:
                        break
                    reply += chunk
            except OSError:
                # The command may already have run; only toggle is not safe to
                # repeat after it has been sent.
                if sent and command == "toggle":
                    return 0
            break

    if sent and reply:
        if command == "status":
            sys.stdout.buffer.write(reply)
        return 0

    # The controller may still be starting. Preserve the lock state so a
    # restarted controller does not leave the lock screen without a keyboard.
    if command == "lock":
        update_lock_marker(True)
    elif command == "unlock":
        update_lock_marker(False)
    if command == "status":
        print("wvkbd controller is not running", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
