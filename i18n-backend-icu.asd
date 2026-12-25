(defsystem "i18n-backend-icu"
  :version "0.1.2"
  :description "i18n-protocol backend over cl-stack-icu (ICU4C + MF2 shim)"
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ("i18n-protocol" (:version "cl-stack-icu" "79.1.4") "cffi" "trivial-garbage")
  :serial t
  :pathname "src"
  :components ((:file "package")
               (:file "util")
               (:file "backend")
               (:file "locale")
               (:file "message")
               (:file "plural")
               (:file "catalog"))
  :in-order-to ((test-op (test-op "i18n-backend-icu/tests"))))

(defsystem "i18n-backend-icu/tests"
  :depends-on ("i18n-backend-icu" (:version "rove" "0.15.1") (:version "rove-fixtures" "0.1.2"))
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "backend-test"))
  :perform (test-op (o c)
             (unless (symbol-call :rove :run c)
               (error "tests failed for ~A" (component-name c)))))
