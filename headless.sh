#!/bin/bash
# Runs the app in a GNOME Shell without a screen, on a private D-Bus, and counts how often the input method is
# switched off while the text field keeps its focus. Your own session is not touched. No input method is needed.
# Needs: gnome-shell, dbus-run-session, python3 with gi, cargo. Logs: logs/
#   ./headless.sh               the bug
#   ./headless.sh --workaround  the same with the workaround
cd "$(dirname "$(readlink -f "$0")")" || exit 1
if [ "$1" != --inside ]; then
    [ -n "$SKIP_BUILD" ] || cargo build --release || exit 1
    export LOGS=${LOGS:-logs}
    mkdir -p "$LOGS"
    tmp=$(mktemp -d) || exit 1
    trap 'rm -rf "$tmp"' EXIT
    mkdir -m 700 "$tmp/run" "$tmp/home"
    env -u DISPLAY -u WAYLAND_DISPLAY -u XAUTHORITY -u DBUS_SESSION_BUS_ADDRESS \
        HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/run" XDG_CONFIG_HOME="$tmp/home/.config" \
        XDG_CACHE_HOME="$tmp/home/.cache" XDG_DATA_HOME="$tmp/home/.local/share" \
        timeout -k 5 50 dbus-run-session -- "./$(basename "$0")" --inside "$@" 2>"$LOGS/session.log" | grep -E "^(input method:|The text field)"
    exit "${PIPESTATUS[0]}"
fi
shift
gnome-shell --headless --wayland --no-x11 --virtual-monitor 1280x800 >"$LOGS/shell.log" 2>&1 &
shell=$!
for _ in $(seq 40); do [ -S "$XDG_RUNTIME_DIR/wayland-0" ] && break; sleep .5; done
sleep 3
WAYLAND_DISPLAY=wayland-0 WAYLAND_DEBUG=1 target/release/eframe-wayland-ime-repro "$@" >"$LOGS/app.log" 2>&1 &
app=$!
sleep 3
# The compositor gives the window the keyboard focus once there is a keyboard: tap Ctrl on a virtual one, then wait
python3 - <<'PY'
import time
from gi.repository import Gio, GLib
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
name = 'org.gnome.Mutter.RemoteDesktop'
def call(path, interface, method, args=None):
    return bus.call_sync(name, path, interface, method, args, None, 0, 5000, None).unpack()
session = call('/org/gnome/Mutter/RemoteDesktop', name, 'CreateSession')[0]
call(session, name + '.Session', 'Start')
for pressed in (True, False):
    call(session, name + '.Session', 'NotifyKeyboardKeycode', GLib.Variant('(ub)', (29, pressed)))
time.sleep(10)
PY
# Count before the end, because closing the session also switches the input method off
cp "$LOGS/app.log" "$LOGS/result.log"
kill $app $shell
wait
on=$(grep -c 'zwp_text_input_v3.*\.enable()' "$LOGS/result.log")
off=$(grep -c 'zwp_text_input_v3.*\.disable()' "$LOGS/result.log")
echo "input method: enabled $on times, disabled $off times in 10 s; logic-only passes: $(grep -c '^\[repro\]' "$LOGS/result.log")"
if [ "$on" = 0 ]; then echo "The text field never got the focus, see logs/"; exit 2; fi
[ "$off" = 0 ]
