(in-package #:i18n-backend-icu)

(defmethod backend-make-plural-rules ((backend icu-backend) locale &key type)
  (declare (ignore backend))
  (let* ((ptype (foreign-enum-value 'cl-stack-icu:u-plural-type
                                    (ecase (or type :cardinal)
                                      (:cardinal :cardinal)
                                      (:ordinal :ordinal))))
         (raw (cl-stack-icu:with-icu-error (err "uplrules-open")
                (cl-stack-icu:uplrules-open-for-type (%locale-tag locale) ptype err))))
    (let ((rules (make-instance 'plural-rules
                                :locale locale
                                :type (or type :cardinal)
                                :raw raw)))
      (tg:finalize rules (lambda () (cl-stack-icu:uplrules-close raw)))
      rules)))

(defmethod backend-plural-category ((backend icu-backend) rules number)
  (declare (ignore backend))
  (let ((s (cl-stack-icu:call-with-uchar-output
            (lambda (dest capacity err)
              (cl-stack-icu:uplrules-select (plural-rules-raw rules)
                                            (float number 1d0)
                                            dest capacity err))
            "uplrules-select")))
    (cond ((string= s "zero") :zero)
          ((string= s "one") :one)
          ((string= s "two") :two)
          ((string= s "few") :few)
          ((string= s "many") :many)
          (t :other))))
