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

It needs McCLIM from Quicklisp, and glass and its siblings beside this checkout, as
in the workspace:

```sh
bin/glass-mcclim            # bin/glass-mcclim --help for the environment it reads
```

then point a VNC client at `localhost:5901`. A desktop that stays up wants more heap
and stack than `--script` gives by default:

```sh
$LISP --dynamic-space-size 4096 --control-stack-size 256 --script bin/glass-mcclim
```

`bin/glass-mcclim` loads `src/inspect/serve-desktop.lisp`, the launcher it always was.
The system names still say `mcclim-glass`, as they did inside glass.

## Tests

```sh
bin/test
# glass-mcclim: every test passed
```

It checks the command's usage in the image, then runs fourteen gates from
`src/inspect/` that drive the desktop in-process (no VNC client, no network, no
display), each in a fresh image, side by side: about 40 seconds. The gates it runs are
listed in `src/inspect/gates.lisp`.

Both are Lisp files that run on `$LISP` (default `sbcl`). In a running image,
`(mcclim-glass.cli:main '("--help"))` is the same command without a process.

The other scripts under `src/inspect/` are demos, benches, or need a VNC client, a
microphone, a speech model or the network; run them by hand with
`$LISP --script src/inspect/NAME.lisp`. One of them fails:
`seat-resize-gate.lisp`'s "SetDesktopSize from a client resizes THIS SEAT" (11 of 12
pass), so it is not in `bin/test`.

## Checked

`mcclim-glass` loads on SBCL against glass `master` with McCLIM from Quicklisp
(2026-11-29). That McCLIM keeps a port's frame managers in its properties, not a
slot, so `glass-port` registers its frame manager through `climi::frame-managers`;
before that fix no `glass-port` could be made. `bin/glass-mcclim` starts the desktop
and answers RFB on its port.

## License

MIT; see `LICENSE`.
