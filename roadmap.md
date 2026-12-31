# Roadmap

Goal: the bug is reported to emilk/egui with a public, minimal reproduction, and is fixed upstream.

## Done

- [x] Find the cause in eframe
- [x] Minimal app, and an automatic check without a screen or an input method
- [x] Workaround with the public API, checked in the same way
- [x] Search upstream for existing reports
- [x] Draft of the report (`ISSUE.md`)
- [x] Public repository
- [x] License: MIT OR Apache-2.0
- [x] Confirmed by hand on a normal desktop, with and without the workaround
- [x] Checked #9308 and #9319 for news (2026-12-31), and finished the text of `ISSUE.md`
- [x] Background with sequence diagrams in `ISSUE.md`, and a check of 0.36.2, 0.37.0 and the suggested fix

## Next, in this order

1. [ ] Post the issue after the user has approved the text
2. [ ] Follow the answers. When a fixed release is out, check it with `headless.sh` and note it in `README.md`

## Optional

- Test the glow renderer, and egui `main`
- Offer a pull request: a logic-only pass leaves the IME and the cursor icon as they are
