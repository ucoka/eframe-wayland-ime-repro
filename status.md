# Status

Updated: 2026-12-31

## Now

- The reproduction works. Numbers are in `README.md`: switched off 30 and 32 times in 10 s, 0 with the workaround.
- Public repository: https://github.com/ucoka/eframe-wayland-ime-repro
- `ISSUE.md` is a draft with that URL. Nothing has been posted upstream.

## Waiting for the user

- Does composing text on the normal desktop show the bug here, and not with `--workaround`?
- License (there is none yet)

## Findings

- Cause: after 250 ms without a frame callback, eframe runs only `App::logic`. The empty output of that pass makes
  egui-winit call `set_ime_allowed(false)`.
- A text field repainted only by its blinking cursor did not reproduce it (0 in 10 s). Repainting every 100 ms: 2 times.
  Two frames in a row each second: 14. Five in a row each 500 ms: 15. (1 run each, 4 sessions at the same time)
- Why the headless compositor withholds the callback is not known.
- With Fcitx5 and Mozc in a larger app, also headless: each composed syllable vanished, and Enter left the field empty.
  With the workaround, the text stayed and was committed.
- To type in a headless session: use the `jp` layout, start `fcitx5 --disable=wayland` inside it, and call
  `SetCurrentIM mozc` on its D-Bus controller. Keep the pointer moving, or clicks are processed too late to count.

## Upstream (checked 2026-12-31, latest release 0.38.1)

- #8631, merged: added the 250 ms timeout, for windows that are hidden on Wayland.
- #9308, open: the same root on Windows, while resizing.
- #9319, open: fixes #9308 only in the Windows branch, so not this.
- #8748, closed without merging: would have run the ui in overdue passes. #9297, open: does so for some child viewports.
- No report about Wayland was found by searching.
