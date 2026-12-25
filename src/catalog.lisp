(in-package #:i18n-backend-icu)

;;; ICU ResourceBundle catalogs via ures_*.
;;; SOURCE NIL/"" → ICU data; string → package name/path; pathname → namestring.

(defun %catalog-ures (catalog)
  (getf (catalog-raw catalog) :ures))

(defun %open-ures (package locale)
  (let ((loc (%locale-tag locale)))
    (cl-stack-icu:with-icu-error (err "ures-open")
      (if package
          (cl-stack-icu:ures-open (string package) loc err)
          (cl-stack-icu:ures-open (null-pointer) loc err)))))

(defun %ures→string (resource)
  "RESOURCE's string, or NIL when it has none."
  (with-foreign-object (len :int32)
    (setf (mem-ref len :int32) 0)
    (cl-stack-icu:with-icu-error (err "ures-get-string")
      (let ((ptr (cl-stack-icu:ures-get-string resource len err)))
        ;; no string: NIL, and the RETURN-FROM skips the error check
        (unless (and (cl-stack-icu:u-success-p (mem-ref err :int))
                     (not (null-pointer-p ptr)))
          (return-from %ures→string nil))
        (cl-stack-icu:u-chars-to-lisp ptr (mem-ref len :int32))))))

(defun %with-key (root key fn)
  "Resolve KEY (\"a\" or \"a/b/c\") under ROOT; call FN with resource; close temps."
  (let ((parts (remove "" (uiop:split-string (string key) :separator "/")
                       :test #'string=))
        (cur root)
        (owned '()))
    (unwind-protect
         (progn
           (dolist (part parts)
             (let ((next (cl-stack-icu:with-icu-error (err "ures-get-by-key")
                           (let ((next (cl-stack-icu:ures-get-by-key cur part (null-pointer) err)))
                             ;; missing key: NIL, and the RETURN-FROM skips the error check
                             (unless (cl-stack-icu:u-success-p (mem-ref err :int))
                               (return-from %with-key nil))
                             next))))
               (push next owned)
               (setf cur next)))
           (funcall fn cur))
      (mapc (lambda (o) (ignore-errors (cl-stack-icu:ures-close o))) owned))))

(defmethod backend-load-catalog ((backend icu-backend) source &key locale)
  (declare (ignore backend))
  (let* ((package (cond
                    ((null source) nil)
                    ((pathnamep source) (uiop:native-namestring source))
                    ((stringp source) (if (string= source "") nil source))
                    (t (princ-to-string source))))
         (ures (%open-ures package locale))
         (cat (make-instance 'message-catalog
                             :locale locale
                             :raw (list :ures ures :package package))))
    (tg:finalize cat (lambda ()
                       (ignore-errors (cl-stack-icu:ures-close ures))))
    cat))

(defmethod backend-make-message-catalog ((backend icu-backend) &key locale)
  (backend-load-catalog backend nil :locale locale))

(defmethod backend-catalog-get ((backend icu-backend) catalog key &key default)
  (declare (ignore backend))
  (let ((ures (%catalog-ures catalog)))
    (unless ures
      (return-from backend-catalog-get default))
    (or (%with-key
         ures key
         (lambda (res)
           (let ((ty (cl-stack-icu:ures-get-type res))
                 (string-ty (cffi:foreign-enum-value 'cl-stack-icu:u-res-type :string))
                 (alias-ty (cffi:foreign-enum-value 'cl-stack-icu:u-res-type :alias)))
             (when (or (= ty string-ty) (= ty alias-ty))
               (%ures→string res)))))
        default)))

(defmethod backend-catalog-has-p ((backend icu-backend) catalog key)
  (declare (ignore backend))
  (let ((ures (%catalog-ures catalog)))
    (and ures
         (not (null (%with-key ures key (constantly t)))))))

(defmethod backend-catalog-locales ((backend icu-backend) catalog)
  (declare (ignore backend))
  (let ((ures (%catalog-ures catalog)))
    (when ures
      (let ((actual (block actual
                      (cl-stack-icu:with-icu-error (err "ures-get-locale-by-type")
                        (let ((loc (cl-stack-icu:ures-get-locale-by-type ures 0 err))) ; ULOC_ACTUAL_LOCALE
                          ;; no actual locale: NIL, and the RETURN-FROM skips the error check
                          (unless (cl-stack-icu:u-success-p (mem-ref err :int))
                            (return-from actual nil))
                          loc)))))
        (remove nil (list (catalog-locale catalog) actual))))))
