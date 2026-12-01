;;;; src/inspect/cli-test.lisp — the glass-mcclim command's argument handling, in the image.
;;;;
;;;; Calls MCCLIM-GLASS.CLI:MAIN the way bin/glass-mcclim does, minus the process: no
;;;; desktop starts, because every case here returns before serving.

(defpackage #:mcclim-glass.cli-test (:use #:cl) (:export #:run))
(in-package #:mcclim-glass.cli-test)

(defun call (&rest args)
  "MAIN on ARGS => (values exit-code stdout stderr)."
  (let* ((err (make-string-output-stream))
         (code nil)
         (out (with-output-to-string (*standard-output*)
                (let ((*error-output* err)) (setf code (mcclim-glass.cli:main args))))))
    (values code out (get-output-stream-string err))))

(defun run ()
  (let ((fails 0))
    (flet ((check (name ok) (format t "  ~:[FAIL~;ok  ~]  ~a~%" ok name) (unless ok (incf fails))))
      (format t "~&=== glass-mcclim command ===~%")
      (dolist (flag '("--help" "-h"))
        (multiple-value-bind (code out) (call flag)
          (check (format nil "~a: usage on stdout, exit 0" flag)
                 (and (eql code 0) (search "usage: glass-mcclim" out)))))
      (multiple-value-bind (code out err) (call "--bogus")
        (check "an unknown argument: usage on stderr, exit 2"
               (and (eql code 2) (string= out "") (search "usage: glass-mcclim" err)))))
    (when (plusp fails) (error "glass-mcclim command: ~d failures" fails))
    t))
