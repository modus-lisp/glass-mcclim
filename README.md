# glass-mcclim

McCLIM support for [glass](https://github.com/modus-lisp/glass), as a repository of
its own, so that nothing else in the org has to know McCLIM exists.

glass's own window manager, `glass/wm`, replaced the McCLIM desktop on 2026-11-25,
and glass removed it (glass commit `0bfc8e8`). This repository is where that code
lives now, with its history: a McCLIM backend on a glass framebuffer, and the OPEN
LOOK desktop that was built on it. Use it to run a legacy CLIM application
(the Listener, Climacs, `clim-examples`) over VNC. Nothing else loads it.

## What is here

- `src/` — glass's `backend/` as it stood before the removal, unchanged:
  `mcclim-glass.asd` (systems `mcclim-glass`, `mcclim-glass/speak`, `/listen`,
  `/music`, `/mixer`, `/remote`, `/climacs`), the port, the window manager it drew,
  and its launchers and gates under `src/inspect/`. `src/README.md` is its own
  manual.
- `src/inspect/` also holds the nine gates that drove the McCLIM desktop from
  glass's `inspect/` (density, chrome-scale, content-scale, focus-history,
  menu-gesture, seat-resize, dictation-keyboard, models-env, nested-copyrect) and
  glass's `mcclim-demo.lisp`, with their paths adjusted for the new depth.
- `PLAN.md` — the August plan to split this out of glass. glass went the other way
  (it rewrote the window manager without McCLIM and removed this), so the plan is
  history now; it is kept for its measurements.

## Running it

It needs McCLIM from Quicklisp, and glass and its siblings on the ASDF path:

```sh
sbcl --control-stack-size 256 --dynamic-space-size 4096 \
     --load glass-mcclim/src/inspect/serve-desktop.lisp
```

then point a VNC client at `localhost:5901`. The system names still say
`mcclim-glass`, as they did inside glass.

## Checked

The code is moved unchanged. `mcclim-glass` loads on SBCL against glass `master`
(`c93b8c5`, 2026-12-01), with McCLIM from Quicklisp. Starting the desktop and running
the gates under `src/inspect/` have not been re-checked since the move.

MIT.
