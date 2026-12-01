;;;; src/cli.lisp — the `glass-mcclim' command: serve the McCLIM desktop over VNC.
;;;;
;;;; MAIN takes the argument list and RETURNS an exit code; it never quits.  bin/glass-mcclim
;;;; quits with what it returns, and the tests call it in the image -- which is also how a
;;;; Lisp machine with no shell runs it: (mcclim-glass.cli:main '("--help")).
;;;;
;;;; The desktop itself is inspect/serve-desktop.lisp, the launcher it has always been: it
;;;; reads its settings from the environment and blocks serving.  MAIN loads it.

(defpackage #:mcclim-glass.cli
  (:use #:cl)
  (:export #:main #:usage))

(in-package #:mcclim-glass.cli)

(defun usage (stream)
  (format stream "usage: glass-mcclim

Serve the McCLIM OPEN LOOK desktop (the Listener, Climacs, clim-examples, ...) on a
glass framebuffer over VNC, until interrupted.  Point a VNC client at localhost:5901.
It needs McCLIM from Quicklisp.  A long-lived desktop wants a bigger heap than the
default: $LISP --dynamic-space-size 4096 --control-stack-size 256 --script bin/glass-mcclim

options:
  -h, --help         this text

environment:
  GLASS_DISPLAY      display number N (default 1): VNC on 5900+N, audio on 5910+N,
                     the control socket on 4008+N
  GLASS_BIND         the address VNC listens on (default 127.0.0.1)
  GLASS_RFB_SOCKET   serve on a socket file instead of a port (\"auto\" or a path)
  GLASS_APPS         comma-separated windows to open at start (\"terminal\", frame classes)
  GLASS_NOSTR_SEC    this desktop's key, to answer admission (also NOSTR_SEC)
  GLASS_VOICE        the speech voice, when glass/speech is loaded
  LISP               the Lisp bin/glass-mcclim runs on (default: sbcl)

A VNC password is read from ~~/.glass-vnc-pass when that file exists.
"))

(defun serve ()
  (load (asdf:system-relative-pathname "mcclim-glass" "inspect/serve-desktop.lisp")))

(defun main (args)
  (cond ((intersection args '("-h" "--help") :test #'string=)
         (usage *standard-output*) 0)
        (args
         (format *error-output* "glass-mcclim: unexpected argument~p ~{~s~^ ~}~%~%"
                 (length args) args)
         (usage *error-output*) 2)
        (t (handler-case (progn (serve) 0)
             (error (e)
               (format *error-output* "~&glass-mcclim: ~a~%" e)
               1)))))
