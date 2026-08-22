# glass-mcclim

McCLIM support for [glass](https://github.com/modus-lisp/glass), as a repo of its
own — so that glass does not know McCLIM exists.

**Nothing has moved here yet.** [PLAN.md](PLAN.md) has the measurement and the
steps: what moves, what stays, the nineteen references that make up the seam, and
the one class that has to be turned around.

The short version: the window manager, seats, compositing and z-order — about
3,600 lines — compile against plain Common Lisp and glass. Only 19 qualified
references and one inherited class tie them to McCLIM. What is genuinely a McCLIM
backend is about 2,200 lines, and that is what belongs here.

MIT.
