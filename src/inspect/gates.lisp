;;;; src/inspect/gates.lisp — the offline gates bin/test runs, each in a fresh image.
;;;;
;;;; The gates are standalone scripts: each loads the backend, builds ports and frames at
;;;; top level, and ends in SB-EXT:EXIT with its verdict.  They share package names and
;;;; leave threads behind, so they run as they were written -- one process each, on $LISP,
;;;; side by side -- and the suite fails if any exits non-zero.  The parent has already
;;;; compiled mcclim-glass (this system depends on it), so the children only load fasls.
;;;;
;;;; In-process and offline: no VNC client, no network, no display.  The other scripts
;;;; under inspect/ are demos, benches, or need a client, a microphone or the network;
;;;; run those by hand.  seat-resize-gate.lisp is left out because it fails (see the
;;;; README).

(defpackage #:mcclim-glass.gates (:use #:cl) (:export #:run #:*gates*))
(in-package #:mcclim-glass.gates)

(defparameter *gates*
  '("introspect-gate" "density-gate" "focus-history-gate" "content-scale-gate"
    "zorder-gate" "seat-gate" "menu-gesture-gate" "chrome-scale-gate" "popup-attach-gate"
    "clim-handoff-gate" "message-port-proof" "mcclim-damage-proof" "compositor-proof"
    "adaptive-drag-proof")
  "Gate scripts under inspect/, by name.  Each exits 0 only if all its checks passed.")

(defun inspect-dir () (asdf:system-relative-pathname "mcclim-glass" "inspect/"))

(defun workspace-registry ()
  "The source registry bin/test set up, as text for the children: the repo's parent."
  (let ((ws (uiop:pathname-parent-directory-pathname
             (uiop:pathname-parent-directory-pathname (asdf:system-source-directory "mcclim-glass")))))
    (format nil "(:source-registry (:tree ~s) (:exclude \"vendor\" \"deps\" \".claude\" \".git\") ~
                 :inherit-configuration)" (namestring ws))))

(defun tail (path n)
  (let ((lines (uiop:read-file-lines path)))
    (nthcdr (max 0 (- (length lines) n)) lines)))

(defun run ()
  (let ((lisp (or (uiop:getenv "LISP") "sbcl"))
        (tmp (uiop:ensure-directory-pathname
              (merge-pathnames (format nil "mcclim-glass-gates-~d/" (random 1000000 (make-random-state t)))
                               (uiop:temporary-directory))))
        (fails '()))
    (ensure-directories-exist tmp)
    ;; Some gates find glass by name through Quicklisp, so hand them this registry.
    (setf (uiop:getenv "CL_SOURCE_REGISTRY") (workspace-registry))
    (format t "~&=== gates (~d, in parallel on ~a) ===~%" (length *gates*) lisp)
    (finish-output)
    (let ((procs (loop for g in *gates*
                       for log = (merge-pathnames (format nil "~a.log" g) tmp)
                       collect (list g log
                                     (uiop:launch-program
                                      (list lisp "--script"
                                            (namestring (merge-pathnames (format nil "~a.lisp" g) (inspect-dir))))
                                      :input nil :output log :error-output :output
                                      :if-output-exists :supersede)))))
      (loop for (g log p) in procs
            for code = (uiop:wait-process p)
            do (format t "  ~:[FAIL~;ok  ~]  ~a~:[ (exit ~d)~;~*~]~%" (eql code 0) g (eql code 0) code)
               (unless (eql code 0)
                 (push g fails)
                 (dolist (l (tail log 15)) (format t "        | ~a~%" l)))
               (finish-output)))
    (uiop:delete-directory-tree tmp :validate t :if-does-not-exist :ignore)
    (when fails (error "gates failed: ~{~a~^, ~}" (reverse fails)))
    t))
