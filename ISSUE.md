<!-- Draft of an issue for https://github.com/emilk/egui.
Title: Wayland: a logic-only pass in a visible window turns off the IME and drops the composition -->

**Describe the bug**

On Wayland, when no frame callback arrives for 250 ms (`MISSED_REDRAW_TIMEOUT`), eframe runs a `PassMode::LogicOnly`
pass, although the window is visible and has the keyboard focus. The `PlatformOutput` of that pass is empty, so
egui-winit calls `set_ime_allowed(false)` and sets the default cursor icon. The next full pass turns the IME on again.

An active IME composition is lost, and the mouse pointer flickers between an arrow and a text cursor.

This has the same root as #9308 (Windows, while resizing), but it needs no resizing, and #9319 does not fix it:
that change is only in the Windows branch of `handle_event_result`.

**Background**

On Wayland, a window paints when the compositor asks for it with a *frame callback*. A compositor may send none, for
example because it thinks the window is hidden, and it does not tell the app. In time order:

*1. Up to 0.36.2: eframe waits.* Without a frame callback nothing runs, so the IME stays on. The drawback: `App::logic`
also stops while a window is hidden (#5136).

```mermaid
sequenceDiagram
    participant C as Compositor
    participant E as eframe
    participant A as App
    participant W as egui-winit
    participant I as IME
    C->>E: frame callback
    E->>A: logic + ui
    A-->>E: output: text field has the focus
    E->>W: ime = Some
    W->>I: enable
    Note over I: the user composes text
    Note over C,E: no frame callback: eframe waits
    Note over I: composition is kept
    C->>E: frame callback
    E->>A: logic + ui
```

*2. Since 0.37.0 (#8631): eframe stops waiting after 250 ms* and runs `App::logic` alone, so that hidden windows keep
working. But "no ui ran" looks the same to egui-winit as "no text field has the focus". This is the bug.

```mermaid
sequenceDiagram
    participant C as Compositor
    participant E as eframe
    participant A as App
    participant W as egui-winit
    participant I as IME
    Note over I: the user composes text
    Note over C,E: no frame callback for 250 ms (new timeout)
    E->>A: logic only
    A-->>E: empty output, because no ui ran
    E->>W: ime = None
    W->>I: disable
    Note over I: composition is lost
    C->>E: frame callback
    E->>A: logic + ui
    A-->>E: output: text field has the focus
    E->>W: ime = Some
    W->>I: enable, but the text is gone
```

*3. With the fix suggested below:* `App::logic` still runs after 250 ms, so #8631 keeps its effect, but the IME and the
cursor are left alone.

```mermaid
sequenceDiagram
    participant C as Compositor
    participant E as eframe
    participant A as App
    participant W as egui-winit
    participant I as IME
    Note over I: the user composes text
    Note over C,E: no frame callback for 250 ms
    E->>A: logic only
    A-->>E: empty output, because no ui ran
    E->>W: commands only, no IME or cursor change
    Note over I: composition is kept
    C->>E: frame callback
    E->>A: logic + ui
    A-->>E: output: text field has the focus
    E->>W: ime = Some (no change)
```

The same check (see "To Reproduce") with each version, 2 runs of 10 s each:

| eframe | IME turned off | logic-only passes |
|---|---|---|
| 0.36.2 | 0, 0 | 0, 0 |
| 0.37.0 | 36, 35 | 38, 37 |
| 0.38.1 | 30, 32 | 32, 34 |
| 0.38.1 with the suggested fix | 0, 0 | 4, 4 |

The compositor withheld frame callbacks in all of them. The last two columns differ together because, in the log, frames
resume shortly after the IME is switched off, and the next gap then starts sooner.

**Cause**

1. `check_redraw_requests` finds the redraw overdue and calls `run_ui_and_paint(.., PassMode::LogicOnly)` (since #8631).
2. `Context::run_logic` returns the output of a viewport in which no ui ran: `ime: None`, `cursor_icon: Default`.
3. `run_ui_and_paint` passes it to `handle_platform_output_with_event_loop` like the output of a full pass.

**To Reproduce**

Minimal app and an automatic check: https://github.com/ucoka/eframe-wayland-ime-repro

`./headless.sh` runs one focused `TextEdit` with continuous repaints in a headless GNOME Shell, and counts
`zwp_text_input_v3.disable()`. In 10 seconds the IME was turned off 30 and 32 times (2 runs).

From the `WAYLAND_DEBUG` log (excerpt). The logic-only pass comes 250 ms after the last commit:

```
[1515484.772]  -> wl_surface#19.commit()
[1515735.066]  -> zwp_text_input_v3#133.disable()
[1515735.090]  -> zwp_text_input_v3#133.commit()
[1515737.089] wl_callback#144.done(86833675)
[repro] 3.477 s: logic-only pass, 251 ms after the last ui
[1515737.204]  -> zwp_text_input_v3#133.enable()
```

With a real IME (Fcitx5 with Mozc) in the same kind of session, but with a larger eframe app, the composition
disappeared: the preedit (one kana) was followed by `disable()` and an empty preedit, and the text field was empty again.

**Expected behavior**

A pass that runs no ui should not change the IME state or the cursor icon.

**Suggested fix**

For a logic-only pass, leave the IME and the cursor as they are, and handle only the rest of its `PlatformOutput`
(commands and so on). That should also cover #9308 (not tested). I tried this locally in the wgpu backend, see the table
above, and can open a pull request.

Workaround in an app: remember `ime` and `cursor_icon` in `App::output_hook`, set them again in `App::logic`, and clear
them at the start of `App::ui`. With it, the IME was never turned off (2 runs, with 4 logic-only passes each).

**Desktop:**
 - OS: Ubuntu 26.04.1, GNOME Shell 50.1, Wayland
 - eframe/egui/egui-winit 0.38.1, winit 0.30.13, wgpu renderer

**Additional context**

- It also happens on a normal GNOME Wayland desktop, with Fcitx5 and Mozc: composing text in the minimal app by hand
  showed the bug. With `--workaround` it did not, although the logic-only passes went on.
- The counts and the protocol log are from the headless GNOME Shell. I have no protocol log from the normal desktop.
- I have not run `main`, but `run_logic` and the `!show_ui` branch in `wgpu_integration.rs` looked the same there on
  2026-12-31.
- I only tested wgpu. The `!show_ui` branch in `glow_integration.rs` looks the same.
