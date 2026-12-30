# Roadmap

Goal: the bug is reported to emilk/egui with a public, minimal reproduction, and is fixed upstream.

## Done

- [x] Find the cause in eframe
- [x] Minimal app, and an automatic check without a screen or an input method
- [x] Workaround with the public API, checked in the same way
- [x] Search upstream for existing reports
- [x] Draft of the report (`ISSUE.md`)
- [x] Public repository

## Next, in this order

1. [ ] Confirm on a normal desktop: `cargo run --release`, compose text, look for `[repro]` lines (needs the user)
2. [ ] Choose a license (the user decides)
3. [ ] Look at #9308 and #9319 for news, and finish the text of `ISSUE.md`
4. [ ] Post the issue after the user has approved the text
5. [ ] Follow the answers. When a fixed release is out, check it with `headless.sh` and note it in `README.md`

## Optional

- Test the glow renderer, and egui `main`
- Offer a pull request: a logic-only pass leaves the IME and the cursor icon as they are
