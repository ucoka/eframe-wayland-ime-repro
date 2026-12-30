# eframe Wayland IME reproduction

@status.md
@roadmap.md

## Purpose

Show, in the smallest possible project, that eframe 0.38.1 switches the input method off on Wayland while a text field
has the focus, so that the text being composed is lost. Anyone should be able to run it and see the same.

## Goal

The bug is reported to emilk/egui with a link to this public repository, and is fixed upstream.

## Files

| File | Role |
|---|---|
| `src/main.rs` | The app: one focused text field. `--workaround` keeps the input method on |
| `headless.sh` | Automatic check in a GNOME Shell without a screen. Exit code 0: never switched off, 1: the bug, 2: no focus |
| `README.md` | For visitors: the bug, how to run it, results |
| `ISSUE.md` | Draft of the upstream report |
| `status.md` | The current state and findings. Rewrite it, do not append a history |
| `roadmap.md` | The steps to the goal |

## When asked to start

1. Run `git status --short` and compare `status.md` with the actual state.
2. Do the first open item of `roadmap.md`. Say in one or two sentences what it is.
3. Update `status.md` and `roadmap.md` after each step.

## Rules

- Everything is in English only: code, comments, script output, documents, commit messages. No Japanese text.
- Keep it minimal. Add nothing that the reproduction does not need.
- Write only results that were measured, with the number of runs. Say what was not tested.
- After a change of `src/main.rs` or `headless.sh`, run `./headless.sh` and `./headless.sh --workaround` again. With
  `SKIP_BUILD=1` and different `LOGS=<directory>` they can run at the same time.
- Ask the user before each of these: commit, push, post anything upstream.
- This repository is public: no private paths, names or projects in tracked files.
