# eframe on Wayland: a logic-only pass switches the input method off

A minimal reproduction for [egui](https://github.com/emilk/egui) / eframe 0.38.1.

When the compositor sends no frame callback for 250 ms, eframe runs a logic-only pass: `App::logic` without `App::ui`.
Its `PlatformOutput` is empty, and egui-winit takes that as "no text field has the focus": it calls
`set_ime_allowed(false)` and sets the default mouse pointer. The next full pass switches both back.
Text that is being composed at that moment is lost, and the pointer flickers between an arrow and a text cursor.

The app is one focused text field that repaints continuously, see [src/main.rs](src/main.rs).

## Automatic check

```sh
./headless.sh               # the bug: exit code 1
./headless.sh --workaround  # exit code 0
```

This runs the app for 10 seconds in a GNOME Shell without a screen, on a private D-Bus and with a temporary home
directory. It counts the `zwp_text_input_v3` requests in the `WAYLAND_DEBUG` log. No input method is needed.
It takes about 20 seconds after the build, and writes its logs to `logs/`.

It needs `gnome-shell`, `dbus-run-session`, `python3` with `gi` (PyGObject) and Rust 1.95 or later.
Set `LOGS=<directory>` and `SKIP_BUILD=1` to run several at the same time.

Results on Ubuntu 26.04.1, GNOME Shell 50.1, eframe 0.38.1 (wgpu), winit 0.30.13:

| | run | input method switched off in 10 s | logic-only passes |
|---|---|---|---|
| default | 1 | 30 times | 32 |
| default | 2 | 32 times | 34 |
| `--workaround` | 1 | 0 times | 4 |
| `--workaround` | 2 | 0 times | 4 |

## By hand

```sh
cargo run --release
```

In a Wayland session, compose some text with an input method and wait. A line `[repro] … logic-only pass` in the
terminal tells that it happened. It depends on when the compositor withholds frame callbacks, so it may not happen on
every system.

Tried by hand on a normal GNOME desktop with Fcitx5 and Mozc: the bug showed by default, and not with `--workaround`.
The `[repro]` lines appear in both cases, because the workaround does not prevent the logic-only passes. It only keeps
the input method on during them.

## Workaround

With `--workaround`, the app remembers `ime` and `cursor_icon` in `App::output_hook`, sets them again in `App::logic`,
and clears them at the start of `App::ui`. It uses only the public API.

## License

[MIT](LICENSE-MIT) or [Apache-2.0](LICENSE-APACHE), at your option.
