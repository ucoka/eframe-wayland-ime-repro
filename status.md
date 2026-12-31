# Status

Updated: 2026-12-31

## Now

- The reproduction works. Numbers are in `README.md`: switched off 30 and 32 times in 10 s, 0 with the workaround.
- Public repository: https://github.com/ucoka/eframe-wayland-ime-repro
- License: MIT OR Apache-2.0.
- Confirmed by the user by hand on a normal GNOME desktop: the bug shows by default, and not with `--workaround`.
  `[repro]` lines go on with the workaround, as expected. Number of tries and protocol log: not recorded.
- `ISSUE.md` is complete, with that URL, this result, and a Background with sequence diagrams (before, bug, fix). Nothing has been posted upstream.

## Waiting for the user

- Approval of the text of `ISSUE.md`, then of posting it

## Findings

- Cause: after 250 ms without a frame callback, eframe runs only `App::logic`. The empty output of that pass makes
  egui-winit call `set_ime_allowed(false)`.
- A text field repainted only by its blinking cursor did not reproduce it (0 in 10 s). Repainting every 100 ms: 2 times.
  Two frames in a row each second: 14. Five in a row each 500 ms: 15. (1 run each, 4 sessions at the same time)
- Older versions with the same check (2 runs each): 0.36.2 switched off 0 times, 0.37.0 36 and 35 times. #8631 is first
  in 0.37.0. For both, `output_hook` and the workaround were removed from the app, as they do not have that method.
- The suggested fix, as a local patch of eframe (wgpu) and egui-winit 0.38.1: 0 times in 2 runs, 4 logic-only passes each.
  The patch is not in this repository.
- Why the headless compositor withholds the callback is not known. It does so in all versions: with 0.36.2 and with the
  fix, the last gap was about 10 s. With the bug, gaps end after about 260 ms, so switching the IME seems to end them.
  That is why there are fewer logic-only passes without the bug.
- With Fcitx5 and Mozc in a larger app, also headless: each composed syllable vanished, and Enter left the field empty.
  With the workaround, the text stayed and was committed.
- To type in a headless session: use the `jp` layout, start `fcitx5 --disable=wayland` inside it, and call
  `SetCurrentIM mozc` on its D-Bus controller. Keep the pointer moving, or clicks are processed too late to count.

## Upstream (checked 2026-12-31, latest release 0.38.1)

- #8631, merged 2026-10-06, first in 0.37.0: added the 250 ms timeout, for windows that are hidden on Wayland.
- #9308, open: the same root on Windows, while resizing.
- #9319, open: fixes #9308 only in the Windows branch, so not this.
- #8748, closed without merging: would have run the ui in overdue passes. #9297, open: does so for some child viewports.
- No report about Wayland was found by searching.
