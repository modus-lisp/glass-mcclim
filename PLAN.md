# Moving McCLIM out of glass

**Goal:** McCLIM support lives here, and nothing else knows McCLIM exists. glass
gets a window manager that runs without it; this repo becomes the shim that
teaches McCLIM to be one client of that window manager among others.

**Superseded (2026-12-01).** glass did not split this way: it rewrote the window manager
without McCLIM (`glass/wm`) and removed the McCLIM desktop in glass commit `0bfc8e8`. That
code now lives in `src/` here, unchanged and with its history; see the README. What follows
is the August measurement and plan, kept as history.

## Why it is worth doing

McCLIM is the last thing keeping three separate properties out of reach at once:

- **C.** McCLIM's umbrella and `clim-examples`/`clim-listener` are the only source
  of CFFI in the kiln image. Everything else in the workspace is already clean.
- **Quicklisp.** `serve-desktop.lisp` needs Quicklisp's installed dist for exactly four
  systems — `mcclim`, `mcclim-render`, `clim-examples`, `clim-listener`. The rest
  are sibling repos that plain ASDF finds. Remove those four and the file needs no
  Quicklisp at all.
- **Unix.** Not McCLIM's fault, but the same cleanup: the desktop's "terminal" is
  a pty and a bash, and `glass/repl` now puts a Lisp listener on the same grid.

## What was measured (2026-08-21)

The class hierarchy makes this look enormous — `glass-port` is literally
`(defclass glass-port (mcclim-render::render-port-mixin) …)`, so the window
manager's central object *is* a McCLIM object. The vocabulary tells a different
story.

Every window-manager file was copied to a scratch directory, its `(in-package
#:clim-glass)` rewritten to a package using only `#:cl`, and compiled against
glass alone. **All seven compiled.** The only failures were *qualified*
references, and undefined functions that live in `backend.lisp`.

| file | lines | qualified CLIM refs |
|---|---|---|
| `seat.lisp` | 424 | **0** |
| `control.lisp` | 89 | **0** |
| `remote-app.lisp` | 163 | **0** |
| `compositor.lisp` | 123 | 1 |
| `clim-token.lisp` | 470 | 1 |
| `message-port.lisp` | 99 | 5 |
| `wm.lisp` | 2272 | 12 |

**19 references in ~3,600 lines.** A `grep` for `clim:` undercounts in general —
the package `:use`s `#:clim`, so unqualified CLIM symbols would be invisible — but
the compile proves there are none that matter.

## File disposition

**Moves here** (~2,200 lines, genuinely the shim):

- `backend.lisp` — the port, 20 CLIM methods, sheet mirroring. This *is* the shim.
- `listen-app.lisp`, `speak-app.lisp` — CLIM frames over `glass/hearing` and
  `glass/speech`. The engines know nothing about McCLIM; only the UI is CLIM.
  `speak-app` says why in its own header: Drei was already a text editor and the
  typing IS the app. `glass/repl` weakens that argument — porting both to glass
  surfaces is a good follow-up, but **move them as-is first**.
- `climacs-compat.lisp` — Climacs shim.
- `render-fix.lisp` — patches `mcclim-render`.
- `mcclim-glass.asd` → `glass-mcclim.asd`.

**Stays in glass, as a new `glass/wm` system:** `wm.lisp`, `seat.lisp`,
`compositor.lisp`, `clim-token.lisp`, `control.lisp`, `message-port.lisp`,
`remote-app.lisp` — under a `glass-wm` package that uses only `#:cl`.

`message-port.lisp` is the one judgement call: 5 of its refs are mirroring and it
defines a `destroy-mirror` method. It may belong here instead. Decide when moving
`backend.lisp`, since they are the two halves of the same mechanism.

## The seam, itemised

Every reference, and the hook it should become. The window manager declares these;
this repo installs them.

| what | where | becomes |
|---|---|---|
| `mcclim-render::image-mirror-image` | wm 261, 838, 852, 1007; message-port 54, 71 | `window-image (w)` — the pixels behind a mirrored window |
| `clime:sheet-pretty-name`, `clim:frame-pretty-name`, `clim:pane-frame` | wm 40–41 | `window-title (w)` — already wrapped in `ignore-errors`, so a default is easy |
| `climi::top-level-sheet-mixin`, `climi::window-manager-focus-event` | wm 1040, 1045 | `focus-window (port w)` — surfaces already take focus the other way, via `GLASS-PORT-FOCUS-SURFACE` |
| `climi::restart-port` | wm 2127, compositor 119 | `start-client (port)` — a backend's event loop |
| `climi::update-mirror-geometry` | clim-token 228 | `window-geometry-changed (w)` |
| `climi::*default-frame-manager*` | wm 1900, 1918, 1932 | not a hook — these are CLIM app-launch paths and move here wholesale |
| `mcclim-render::with-image-locked`, `climi::pattern-array`, `climi::mirrored-sheet-mixin`, `destroy-mirror` | message-port 54–71 | see the `message-port` question above |

## The class inversion

The only structural change. Today:

```lisp
(defclass glass-port (mcclim-render::render-port-mixin) …)   ; in backend.lisp
```

After: `glass-port` moves to the glass side **without** the mixin, and this repo
defines its port as that plus the mixin. The 20 CLIM methods then dispatch on the
subclass and need no edits.

The slots already split cleanly. `glass-port` is seats, mailbox, mirrors,
surfaces, z-order, menu — all glass concepts; only `clim-token` is CLIM-named, and
it really means "which seat drives the single-focus client", which is a general
idea worth renaming. On `glass-mirror`, only `sheet`, `clim-x`, `clim-y` are
CLIM-specific and become a generic client handle.

The class's own comment already frames it this way: *"the seat abstraction lives
at the surface level and McCLIM is one surface-producing client that does not
implement it."* The intent was always this; only the inheritance runs backwards.

## Order of work

Keep the gates green at each step — `glass/run-tests.sh`, and `kiln test` for the
image.

1. `glass/wm` system + `glass-wm` package, files moved, seam left as-is but
   behind hook variables that default to no-ops. glass still builds *with*
   McCLIM.
2. Invert `glass-port`. `mcclim-glass` still lives in glass and still works.
3. Move the shim files to this repo, `glass-mcclim.asd`, depend on `glass/wm`.
   Install the hooks here.
4. `serve-desktop.lisp` loads `glass/wm`, and `glass-mcclim` only when asked.
   Verify a desktop with **no McCLIM**: wallpaper, root menu, surfaces,
   `loom` browser, `warren` files, `glass/repl` listener.
5. kiln: `repos.lock` gains `glass-mcclim`; a config switch for legacy CLIM apps,
   off by default. Confirm the image then has no CFFI.

## Watch out for

- **glass is actively edited by more than one context.** Rebase before starting
  and keep the move mechanical, so conflicts stay readable.
- **`kiln` pins glass by commit.** Step 4 needs a repin, and the image cannot be
  rebuilt from a clean checkout until glass is pushed.
- **The apps people actually use from the CLIM list are the Listener and
  Climacs.** `glass/repl` replaces the first. Lem was raised for the second, but
  `lem-core`'s dependency on `async-process` (C) has not been checked — do that
  before committing to it.
