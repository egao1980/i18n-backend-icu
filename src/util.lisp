(in-package #:i18n-backend-icu)

(defun %locale-tag (locale)
  (cond ((null locale) "en")
        ((stringp locale) locale)
        ((typep locale 'locale) (or (locale-string locale) "en"))
        (t (princ-to-string locale))))

(defun %fill-buf (fn capacity-hint)
  "Call FN with (buf capacity err) expecting int32 return length; grow once on overflow."
  (labels ((fill-into (cap growp)
             (with-foreign-pointer (buf cap)
               (let ((n (cl-stack-icu:with-icu-error (err "uloc-buf")
                          (let ((n (funcall fn buf cap err)))
                            ;; too small: the RETURN-FROM skips the overflow check
                            (when (and growp (plusp n) (>= n cap))
                              (return-from fill-into (values nil (1+ n))))
                            n))))
                 (foreign-string-to-lisp buf :count (max 0 n))))))
    (multiple-value-bind (string need) (fill-into (max 16 capacity-hint) t)
      (or string (fill-into need nil)))))
