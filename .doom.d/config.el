;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!

(setq gnutls-log-level 3)

;; Emacs.app's Info.plist hardcodes a versioned gcc LIBRARY_PATH that goes stale
;; on every `brew upgrade gcc' (ld then warns "search path ... not found" in
;; SPC c c builds). native-comp doesn't need it: site-start.el passes the gcc
;; dirs via `native-comp-driver-options'. Keep it out of child processes.
(setenv "LIBRARY_PATH" nil)

;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
(setq user-full-name "Kevin Rathbun"
      user-mail-address "kdrath@gmail.com")

(load! "lisp/kr-text-tools")
;; pick unused keys if you want to bind this
;; (map! :leader
;;       :desc "Sum first column" "m s" #'kr/sum-first-column)

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-unicode-font' -- for unicode glyphs
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
;;(setq doom-font (font-spec :family "Fira Code" :size 12 :weight 'semi-light)
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

(setq doom-font (font-spec :family "Fira Code" :size 14)
      doom-big-font (font-spec :family "Fira Code" :size 36)
      doom-variable-pitch-font (font-spec :family "Overpass" :size 14))
;; https://github.com/tonsky/FiraCode/wiki/Emacs-instructions
;; enable fira code ligatures on emacs-mac
(if (fboundp 'mac-auto-operator-composition-mode)
      (mac-auto-operator-composition-mode))

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
(setq doom-theme 'modus-vivendi-tinted)

;; start in fullscreen
;;(add-hook 'window-setup-hook #'toggle-frame-fullscreen)

;; add current workspace name and major mode icon
(after! doom-modeline
  (setq doom-modeline-persp-name t
        doom-modeline-major-mode-icon t))

;; Workspace names for new (emacsclient) frames: Doom picks "#N" from
;; `persp-names-cache', which can drift from the real perspective table
;; (`persp-names'). A drifted name gets reused, and closing one frame then
;; kills the other frame's workspace, dropping it onto the GUI's workspace.
;; Pick N from the real table instead.
(defadvice! +my/workspace-generate-id-a ()
  :override #'+workspace--generate-id
  (1+ (or (cl-loop for name in (persp-names)
                   when (string-match-p "^#[0-9]+$" name)
                   maximize (string-to-number (substring name 1)))
          0)))

(setq mac-command-modifier 'super)
(setq mac-option-modifier  'meta)

(map! "s-q" nil)
(map! "s-w" nil)

(setq which-key-max-description-length 35)

;; https://docs.doomemacs.org/v21.12/#/how-do-i.../include-underscores-in-evil-word-motions
;; gives underscore the word syntax-class
(modify-syntax-entry ?_ "w")

;; https://tecosaur.github.io/emacs-config/config.html
(setq-default
 uniquify-buffer-name-style 'forward
 window-combination-resize t
 x-stretch-cursor t)

(setq
 undo-limit 80000000
 evil-want-fine-undo t)

(setq confirm-kill-emacs nil)

;; startup size
(pushnew! initial-frame-alist
          '(width . 106)
          '(height . 64)
          '(left . 0)
          '(top . 0))

(global-subword-mode 1)

(setq frame-title-format
      '(""
        ;; (:eval "%b") ;; %b shows buffer name
        (:eval
         (let ((project-name (projectile-project-name)))
           (unless (string= "-" project-name)
             (format (if (buffer-modified-p)  " ◉ %s" "  ●  %s") project-name))))))

(setq display-line-numbers-type 'visual)

(setq org-directory "/Volumes/dev/org/")
(setq org-agenda-files (list org-directory))
(setq org-enforce-todo-dependencies t)   ; makes :ORDERED: actually bite
(setq org-log-done 'time)                 ; timestamp on completion
(setq org-log-into-drawer t)              ; tuck state-change/repeat logs into a :LOGBOOK: drawer
;; SPC m A (org-archive-subtree-default): archive in place under a per-parent
;; "Archive :ARCHIVE:" sibling instead of moving the subtree to <file>.org_archive.
(setq org-archive-default-command #'org-archive-to-archive-sibling)
;; Work around an org 9.8.6 bug: with the default value t, archiving a visual
;; selection to the archive sibling loops over EVERY heading in the buffer
;; (`when' instead of `if' in org-archive.el leaves the map scope nil).
;; 'start-level keeps region commands to headings at the selection's level.
(setq org-loop-over-headlines-in-active-region 'start-level)
;; Open :ARCHIVE: subtrees. Org's own key is C-c C-<tab>, but in terminal
;; Emacs under tmux (extended-keys off) Ctrl-Tab arrives as plain TAB.
(map! :after org :map org-mode-map :localleader
      "TAB" #'org-cycle-force-archived)
;; Open org files folded to top-level headlines (a file's #+startup: still wins).
;; In after! because Doom's org-load-hook sets this to nil when org loads.
(after! org
  (setq org-startup-folded 'overview))

;; Agenda follow mode (F): show the entry under point in a side window as j/k
;; move. Indirect = reuse ONE narrowed side window. The plain version pops the
;; file via display-buffer, and once the frame can't split further (2 windows
;; < split-width-threshold) it lands in the agenda's own window instead.
(setq org-agenda-follow-indirect t)
;; evil-org-agenda puts F on filter-remove-all; give F back to follow mode.
(after! evil-org-agenda
  (evil-define-key '(motion normal) org-agenda-mode-map "F" #'org-agenda-follow-mode))

;; Clip capture from any macOS app: Hammerspoon hyper-o copies the selection,
;; asks the app for URL/title, and calls `+my/org-clip' via emacsclient -e.
;; Opens Doom's small capture frame; C-c C-c files it and closes the frame.
(after! org-capture
  (add-to-list 'org-capture-templates
               '("w" "Clip (hyper-o)" entry
                 (file+headline +org-capture-notes-file "Inbox")
                 "* %:description\n%U  %:link\n%i%?"
                 :prepend t)
               t))

(defun +my/org-clip (link title body)
  "Capture LINK, TITLE and selected BODY with the \"w\" template in a popup frame."
  (require 'org-capture)
  (org-link-store-props :link link :description title)
  ;; Like org-protocol: keep org-capture from overwriting the link props above.
  (let ((org-capture-link-is-already-stored t))
    (+org-capture/open-frame
     (unless (string-empty-p body)
       (format "#+begin_quote\n%s\n#+end_quote\n" body))
     "w")))

;; vc-gutter (diff-hl): Doom's 'thread async update never draws on macOS GUI
;; Emacs 30.2 (verified 2026-11-11: no marks after save until set to nil).
;; Faces: modus-vivendi-tinted leaves them unspecified, so all marks were white.
(after! diff-hl
  (setq diff-hl-update-async nil))
(custom-set-faces!
  '(diff-hl-insert :foreground "#44bc44" :background unspecified)   ; added: green
  '(diff-hl-change :foreground "#2fafff" :background unspecified)   ; changed: blue
  '(diff-hl-delete :foreground "#ff5f59" :background unspecified))  ; deleted: red

;; gptel: Anthropic backend; API key read from the macOS login keychain
;; (stored via: security add-generic-password -s anthropic-api-key -a gptel -w <key>)
;; Model set to current Sonnet (verified via /v1/models 2026-10-29); switch anytime via SPC o l.
(after! gptel
  (setq gptel-model 'claude-sonnet-5-5
        gptel-backend (gptel-make-anthropic "Claude"
                        :stream t
                        ;; gptel's built-in list lags the API; register current models explicitly
                        :models '(claude-sonnet-5-5 claude-opus-5-5 claude-haiku-5-5 claude-sonnet-4-6)
                        :key (lambda ()
                               (string-trim
                                (shell-command-to-string
                                 "security find-generic-password -w -s anthropic-api-key -a gptel"))))))

;; French verb lookup: Hammerspoon hyper-f copies the selected word (e.g. in
;; Books) and calls `+my/french-verb' via emacsclient -e. Opens a small frame,
;; asks Claude (Haiku, for speed) for the form + conjugation tables; q closes.
(defvar +my/french-verb-tenses
  '(("présent" "imparfait" "futur simple" "conditionnel présent")
    ("passé composé" "conditionnel passé" "subjonctif présent"))
  "Tenses shown by `+my/french-verb': one org table per sublist, columns in order.")

(defun +my/french-verb-close ()
  "Kill the French verb buffer and its frame."
  (interactive)
  (let ((frame (selected-frame)))
    (kill-buffer (current-buffer))
    (when (equal (frame-parameter frame 'name) "french-verb")
      (delete-frame frame))))

(defun +my/french-verb (word)
  "Show what verb form WORD is, its infinitive, and conjugation tables."
  (require 'gptel)
  (let* ((frame (make-frame '((name . "french-verb") (width . 135) (height . 32))))
         (buf (get-buffer-create "*french-verb*")))
    (select-frame-set-input-focus frame)
    (with-selected-frame frame
      (switch-to-buffer buf)
      (erase-buffer)
      (org-mode)
      (insert (format "* %s\n\n" word) "/asking Claude…/\n")
      ;; Buffer-local only. NOT `local-set-key': in an org-mode buffer the local
      ;; map is the shared `org-mode-map', so q would close every org buffer.
      (evil-local-set-key 'normal (kbd "q") #'+my/french-verb-close)
      (let ((gptel-model 'claude-haiku-5-5))
        (gptel-request
            (format "Word selected while reading a French book: %s" word)
          :buffer buf
          :system
          (concat
           "You help an English speaker learning French. Reply in org-mode markup only, "
           "no preamble, no code fences.\n"
           "If the word is a conjugated verb or verb form: first line "
           "\"*<word>* → *<infinitive>* (<English meaning>) — <tense/mood>, <person(s)>\" "
           "(list every reading if ambiguous). Then these org tables, each with a "
           "header row | personne | <tense> | … | and rows je, tu, il/elle/on, nous, vous, "
           "ils/elles: "
           (mapconcat (lambda (tenses) (concat "[" (string-join tenses ", ") "]"))
                      +my/french-verb-tenses " then ")
           ". Use full forms with pronoun (j'ai parlé, que je parle). "
           "Then one short line noting irregularities or the auxiliary if notable.\n"
           "If it is not a verb: give its part of speech, lemma and English meaning in one line.")
          :callback
          (lambda (response info)
            (when (buffer-live-p buf)
              (with-current-buffer buf
                ;; gptel may also call back with non-text values, e.g.
                ;; (reasoning . "…") for thinking blocks; only text is shown,
                ;; and only nil means the request failed.
                (when (or (stringp response) (null response))
                  (goto-char (point-min))
                  (when (search-forward "/asking Claude…/\n" nil t)
                    (replace-match ""))
                  (goto-char (point-max))
                  (insert (or response
                              (format "/request failed: %s/" (plist-get info :status))))
                  (org-table-map-tables #'org-table-align t)
                  (goto-char (point-min)))))))))))

;; so-long: when a file declares its own major mode (e.g. a "# -*- mode: org -*-"
;; prop line, as my generated Claude transcript org files do), trust that mode
;; and skip so-long entirely instead of merely "downgrading" it. The downgrade
;; keeps the major mode but kills font-lock, flattening all org colors (headings,
;; tool-use/result highlighting); `so-long-inhibit' keeps full fontification.
;; Trade-off: a genuinely minified file opened with an explicit mode line would
;; also skip so-long's speed guard — rare in practice.
(setq so-long-file-local-mode-function 'so-long-inhibit)

(setq initial-major-mode 'emacs-lisp-mode)

(setq company-idle-delay 1.0) ;; was 0.5

(add-hook 'persp-before-deactivate-functions #'deactivate-mark)

;; f/F/t/T/s/S will repeat last search (after an initial one)
(after! evil-snipe (setq evil-snipe-repeat-keys t))

;; kkp's delete-frame advice errors on dead frames, which breaks corfu's popup.
(after! kkp
  (advice-add 'kkp--pre-delete-frame :before-while
              (lambda (&optional frame &rest _)
                (or (null frame) (frame-live-p frame)))))

(display-time-mode t)

;; ELIDE COMMENTS (cribbed from hideshow.el)
;; used to elide excessive comments in crafting interpreters java source
(defun comments-fold ()
  "comment"
  (interactive)
  (goto-char (point-min))
  (while (comment-search-forward (point-max) t)
    (let ((c-reg (hs-inside-comment-p)))
      (when (and c-reg (car c-reg))
        (hs-make-overlay (car c-reg) (cadr c-reg) 'comment)))))

;; HLEDGER
(setq ledger-binary-path "hledger")
(setq ledger-mode-should-check-version nil)
(add-to-list 'auto-mode-alist '("\\.\\(h?ledger\\|journal\\|j\\)$" . ledger-mode))

;; NOTMUCH
(after! notmuch (set-popup-rule! "^\\*notmuch-hello" :ignore t))

;; DIFF
;; FIX: "SPC f" show "+Find directory" instead of "diff"
(map! :leader
       (:prefix "f"
        :desc "" "d" nil  ; remove existing binding
        (:prefix ("d" . "diff")
         :desc "3 files" "3" #'ediff3
         :desc "ediff" "d" #'diff
         :desc "ediff" "e" #'ediff
         :desc "version" "r" #'vc-root-diff
         :desc "version" "v" #'vc-ediff)))

;; FORMAT
(map! :leader
       (:prefix ("=" . "format")
         :desc "buffer" "=" #'+format/buffer
         :desc "buffer" "b" #'+format/buffer
         :desc "region" "r" #'+format/region
         :desc "whitespace" "w" #'delete-trailing-whitespace))

;; KEYCAST - show keys and commands in modeline
;; https://github.com/staticaland/doom-emacs-config/blob/master/config.el
(use-package! keycast
  :commands keycast-mode   ;; load package on issuing command
  :config
  (define-minor-mode keycast-mode
    "Show current command and its key binding in the mode line."
    :global t
    (if keycast-mode
        (progn
          (add-hook 'pre-command-hook 'keycast-mode-line-update t)
          (add-to-list 'global-mode-string '("" mode-line-keycast " ")))
      (remove-hook 'pre-command-hook 'keycast-mode-line-update)
      (setq global-mode-string (remove '("" mode-line-keycast " ") global-mode-string))))
  (custom-set-faces!
    '(keycast-command :inherit doom-modeline-debug
      :height 0.9)
    '(keycast-key :inherit custom-modified
      :height 1.1
      :weight bold)))

;; Toggle keycast-mode
(map! :leader
      (:prefix "t"
       :desc "keycast" "k" #'keycast-mode))

;; JAVASCRIPT
(setq-hook! 'rjsx-mode-hook +format-with-lsp nil) ; to use prettier

;; PYTHON
;; Use ruff for formatting + import sorting (replaces black + isort).
;; ruff/ruff-isort are built-in apheleia formatters; the chain sorts then formats.
(after! apheleia
  (setf (alist-get 'python-mode    apheleia-mode-alist) '(ruff-isort ruff))
  (setf (alist-get 'python-ts-mode apheleia-mode-alist) '(ruff-isort ruff)))

;; SWIFT
;; Apheleia ships no Swift entry, and Xcode's swift-format isn't on PATH —
;; invoke it via the `swift format` driver subcommand ("-" = read stdin).
(after! apheleia
  (setf (alist-get 'swift-format apheleia-formatters)
        '("swift" "format" "-"))
  (setf (alist-get 'swift-mode    apheleia-mode-alist) 'swift-format)
  (setf (alist-get 'swift-ts-mode apheleia-mode-alist) 'swift-format))

;; JAVA
;; google-java-format is deliberately zero-config: Google style (2-space) or
;; --aosp (4-space), nothing else. Default stays Google; projects opt into the
;; AOSP variant via .dir-locals.el: (apheleia-formatter . google-java-format-aosp)
(after! apheleia
  (setf (alist-get 'google-java-format-aosp apheleia-formatters)
        '("google-java-format" "--aosp" "-")))

;; Swift LSP: sourcekit-lsp ships in the Xcode toolchain but isn't on PATH —
;; resolve it through xcrun (tracks the active toolchain, like `swift format`).
(after! lsp-sourcekit
  (setq lsp-sourcekit-executable
        (string-trim (shell-command-to-string "xcrun --find sourcekit-lsp"))))

;; Java LSP: use the nix-managed jdtls instead of lsp-java's self-download.
;; Two quirks (verified against lsp-java source):
;; 1. The client's presence test is lsp-java--locate-server-jar, which ONLY
;;    checks install-dir/plugins/ for the Eclipse launcher jar and ignores the
;;    native-command settings — so install-dir must point at the nix package's
;;    Eclipse layout or the download prompt appears anyway.
;; 2. The native command is searched in install-dir/bin, not PATH — so give
;;    lsp-java-jdt-ls-command the absolute profile path.
(after! lsp-java
  (setq lsp-java-server-install-dir
        (expand-file-name "~/.nix-profile/share/java/jdtls/")
        lsp-java-jdt-ls-prefer-native-command t
        lsp-java-jdt-ls-command (expand-file-name "~/.nix-profile/bin/jdtls")))

;; Lua LSP: same disease as jdtls — lsp-lua's presence test f-exists?-checks its
;; own install-dir paths, never PATH. Point bin + main.lua at the nix package
;; (test passes), and set -command to the bare wrapper so lsp-lua doesn't
;; append -E/main.lua args the nix wrapper already injects itself.
(after! lsp-lua
  (setq lsp-clients-lua-language-server-bin
        (expand-file-name "~/.nix-profile/bin/lua-language-server")
        lsp-clients-lua-language-server-main-location
        (expand-file-name "~/.nix-profile/share/lua-language-server/main.lua")
        lsp-clients-lua-language-server-command
        (list (expand-file-name "~/.nix-profile/bin/lua-language-server"))))

;; ASTRO
;; (use-package! treesit-auto
;;   :custom
;;   (treesit-auto-install 'prompt)
;;   :config
;;   (treesit-auto-add-to-auto-mode-alist 'all)
;;   (global-treesit-auto-mode))

;; (use-package! astro-ts-mode
;;   :after (treesit-auto)
;;   :init
;;   (when (modulep! +lsp)
;;     (add-hook 'astro-ts-mode-hook #'lsp! 'append))
;;   :config
;;   (let ((astro-recipe (make-treesit-auto-recipe
;;                        :lang 'astro
;;                        :ts-mode 'astro-ts-mode
;;                        :url "https://github.com/virchau13/tree-sitter-astro"
;;                        :revision "master"
;;                        :source-dir "src")))
;;     (add-to-list 'treesit-auto-recipe-list astro-recipe)))

; (set-formatter! 'prettier-astro
;   '("npx" "prettier" "--parser=astro"
;     (apheleia-formatters-indent "--use-tabs" "--tab-width" 'astro-ts-mode-indent-offset))
;   :modes '(astro-ts-mode))

(use-package! lsp-tailwindcss
  :when (modulep! +lsp)
  :init
  (setopt lsp-tailwindcss-add-on-mode t)
  :config
  (add-to-list 'lsp-tailwindcss-major-modes 'astro-ts-mode))

;; MDX Support
(add-to-list 'auto-mode-alist '("\\.\\(mdx\\)$" . markdown-mode))
(when (modulep! +lsp)
  (add-hook 'markdown-mode-local-vars-hook #'lsp! 'append))

;; CLOJURE

(add-hook 'clojure-mode-hook #'subword-mode) ; CamelCase support for editing Java names

(add-hook 'cider-mode-hook #'eldoc-mode)
(add-hook 'cider-repl-mode-hook #'eldoc-mode)

;; commented out after switching from company to corfu
;; (add-hook 'cider-mode-hook #'company-mode)
;; (add-hook 'cider-repl-mode-hook #'company-mode)

;; jack in with the :dev alias (user deps.edn: dev/ + classes/ on the classpath)
(setq cider-clojure-cli-aliases ":dev")

;; skip warning when using gD to find all references
(setq cljr-warn-on-eval nil)

;; comment to see if this fixes indentation issues in repl after an exception
;; (add-hook 'cider-repl-mode-hook #'aggressive-indent-mode)

(setq cider-dynamic-indentation nil)

(setq cider-repl-pop-to-buffer-on-connect t)

;; When there's a cider error, show its buffer and switch to it
(setq cider-show-error-buffer t)
(setq cider-auto-select-error-buffer t)

(setq cider-repl-history-file (concat doom-cache-dir "cider-history"))
(setq cider-repl-wrap-history t)

(setq clojure-toplevel-inside-comment-form t)

(defun +toggle-lsp-eldoc-enable-hover ()
  "Toggle lsp-eldoc-enable-hover"
  (interactive)
  (setq lsp-eldoc-enable-hover (unless lsp-eldoc-enable-hover t))
  (message "LSP eldoc enable hover %s"
           (if lsp-eldoc-enable-hover "enabled" "disabled")))

(defun +toggle-lsp-ui-sideline-show-hover ()
  "Toggle lsp-ui-sideline-show-hover"
  (interactive)
  (setq lsp-ui-sideline-show-hover (unless lsp-ui-sideline-show-hover t))
  (message "LSP ui sideline show hover %s"
           (if lsp-ui-sideline-show-hover "enabled" "disabled")))

;; this doesn't work, the error buffer replaces the repl buffer
;; (after! cider (set-popup-rule! "^\\*cider-error*" :select nil))

;; (map!
;;  (:after clj-refactor
;;    :leader "r" clj-refactor-map))
;; (cljr-add-keybindings-with-prefix "r")

;; should this be inside of def-package! without the :after
;; (def-package! smartparens
;;  :config
;; or inside after!
;; (after! smartparens)

;; was working with (after! evil (define-key evil-normal-state-map (kbd "C-t") nil))

(map! :n "C-t" nil
      :n "C-h" #'evil-window-left
      :n "C-j" #'evil-window-down
      :n "C-k" #'evil-window-up
      :n "C-l" #'evil-window-right

      :m "gl"  #'open-line)

;; may need an :after lsp here
;; not working, says lsp-ui-menu not a command
;; :leader
;; (:prefix "c"
;; :n "i" #'lsp-ui-imenu))

(map!
 (:after smartparens
  :leader
  :map smartparens-mode-map
  :prefix "r"
  :n "a"      #'sp-beginning-of-sexp
  :n "e"      #'sp-end-of-sexp

  :n "d"      #'sp-down-sexp
  ;; :n "bd"  #'sp-backward-down-sexp ; not very useful
  :n "]"      #'sp-up-sexp
  :n "["      #'sp-backward-up-sexp

  ;; :n "f"   #'sp-forward-sexp ; not so useful
  :n "p"      #'sp-backward-sexp

  :n "n"      #'sp-next-sexp ; useful with =.= repeater
  ;; :n "p"   #'sp-previous-sexp ; not so useful

  :n "m"      #'sp-forward-symbol
  ;; :n "bm"  #'sp-backward-symbol

  :n "s"      #'sp-forward-slurp-sexp
  :n "S"      #'sp-backward-slurp-sexp
  :n "b"      #'sp-forward-barf-sexp
  :n "B"      #'sp-backward-barf-sexp

  :n "t"      #'sp-transpose-sexp
  :n "k"      #'sp-kill-sexp
  :n "hk"     #'sp-kill-hybrid-sexp
  ;; :n "bk"  #'sp-backward-kill-sexp
  :n "c"      #'sp-copy-sexp
  ;; :n "l"   #'delete-sexp ;; getting wrong type argument

  ;; :n "bwk" #'sp-backward-kill-word ;; just use M-DEL

  :n "u"      #'sp-unwrap-sexp
  ;; :n "bu"  #'sp-backward-unwrap-sexp

  ;; :n "o"   #'sp-transpose-hybrid-sexp ; not sure how to use

  :n "w"      #'sp-wrap-round
  :n "y"      #'sp-wrap-curly
  :n "r"      #'sp-wrap-square))

;; C-MODE
;; ~/.emacs.d/modules/lang/cc/README.org

;; Drop the file-templates rule that seeds every new .cc/.cpp with
;; #include "<name>.h". A PRED with no plist deletes the rule; the main.cpp
;; and header (.h/.hpp include-guard) templates are kept.
(set-file-template! "\\.c\\(?:c\\|pp\\)$")
(after! lsp-clangd
  ;; Use Xcode's clangd, not the Nix one (doom-tools clang-tools): the Nix
  ;; wrapper injects nixpkgs libc++/libSystem headers that clash with the Xcode
  ;; SDK (e.g. "unknown type name 'uint8_t'") when the build uses Apple clang.
  (setq lsp-clients-clangd-executable
        (string-trim (shell-command-to-string "xcrun --find clangd")))
  (setq lsp-clients-clangd-args
        '("-j=3"
          "--background-index"
          "--clang-tidy"
          "--completion-style=detailed"
          "--header-insertion=never"
          "--header-insertion-decorators=0"))
  (set-lsp-priority! 'clangd 2))

;; COMMON LISP
;; fuzzy completion
(after! sly
  (setq sly-complete-symbol-function 'sly-flex-completions))

;; SCHEME
(setq geiser-chez-binary "chez")
(setq geiser-default-implementation 'chez)

;; PROLOG
;; use prolog instead of perl for .pl files
(add-to-list 'auto-mode-alist '("\\.\\(pl\\|pro\\|lgt\\)" . prolog-mode))
;;
;; https://github.com/jamesnvc/lsp_server
(after! lsp-mode
  (lsp-register-client
   (make-lsp-client
    :new-connection
    (lsp-stdio-connection (list "swipl"
                                "-g" "use_module(library(lsp_server))."
                                "-g" "lsp_server:main"
                                "-t" "halt"
                                "--" "stdio"))
    :major-modes '(prolog-mode)
    :priority 1
    :multi-root t
    :server-id 'prolog-ls)))

;; RETIRED
;;
;; for access to system library source
;; someone reported simply doing this:
;; (if (eq system-type 'darwin) (add-hook 'c++-mode-hook (setq +cc-default-compiler-options "-isystem"))
;; henrik said it should actually be this:
;; (setf (alist-get 'c++-mode +cc-default-compiler-options) '("-std=c++1z" "-isystem/path/to/your/system/libs" ...))
;; commented 09172023 forgot how i was using this and whether it still works
;; (after! ccls
;;   (setq ccls-initialization-options
;;         '(:clang (:extraArgs ["-isystem/Library/Developer/CommandLineTools/usr/include/c++/v1"
;;                               "-isystem/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk/usr/include"
;;                               "-isystem/usr/local/include"
;;                               "-isystem/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/clang/11.0.0/include"
;;                               "-isystem/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/include"
;;                               "-isystem/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk/usr/include"
;;                               "-isystem/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk/System/Library/Frameworks"]
;;                   :resourceDir "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/clang/11.0.0"))))

;; PROJECTILE
;; not working as expected:
;;(setq projectile-project-search-path (doom-files-in "/Volumes/dev" :depth 1 :type 'dirs :full t))

;; can run projectile-discover-projects-in-search-path dynamically after updating this
(setq projectile-project-search-path '(("/Volumes/dev" . 2)))

;; not working as expected
;;(setq projectile-globally-ignored-directories
;;      (append '(".DocumentRevisions-V100/") projectile-globally-ignored-directories))

;;
;; can do this now with build.deps
;;
;; ;; https://www.eigenbahn.com/2020/05/06/fast-clojure-deps-auto-reload
;; (defun prf/cider/send-to-repl (sexp &optional eval ns)
;;   "Send SEXP to Cider Repl. If EVAL is t, evaluate it.
;;    Optionally, we can change namespace by specifying NS."
;;   (cider-switch-to-repl-buffer ns)
;;   (goto-char cider-repl-input-start-mark)
;;   (delete-region (point) (point-max))
;;   (save-excursion
;;     (insert sexp)
;;     (when (equal (char-before) ?\n)
;;       (delete-char -1)))
;;   (when eval
;;     (cider-repl--send-input t)))
;; (defun prf/clj/pomegranate-dep (dep)
;;   "Format a Clojure Pomegranate dependency import for DEP."
;;   (concat
;;    (format
;;     "%s"
;;     ;; NB: this is clojure!
;;     `(use '[cemerick.pomegranate :only (add-dependencies)]))
;;    (s-replace-all
;;     `(("\\." . ".")
;;       ("mydep" . ,dep))
;;     (format
;;      "%S"
;;      ;; NB: this is clojure!
;;      `(add-dependencies :coordinates '[mydep]
;;                         :repositories (merge cemerick.pomegranate.aether/maven-central
;;                                              {"clojars" "https://clojars.org/repo"}))))))
;;
;; (defun prf/cider/inject-pomegranate-dep (&optional dep ns)
;;   "Auto-import DEP in the current Clojure Repl using Pomegranate.
;;    Optionally, we can change namespace by specifying NS."
;;   (interactive)
;;   (setq dep (or dep (read-string "Dep: ")))
;;   (prf/cider/send-to-repl (prf/clj/pomegranate-dep dep) t ns))

;; ~/.emacs.d/.local/straight/repos/sly/contrib/sly-trace-dialog.el
;; (defvar sly-trace-dialog-mode-map
;;     (define-key map (kbd "G") 'sly-trace-dialog-fetch-traces)

;; map this to something else to keep consistent evil bindings
;; across buffers
;; (map!
;;  :after sly-trace-dialog
;;  :map evil-motion-state-map
;;  "G" nil
;;  :map sly-trace-dialog-mode-map
;;  "G" 'sly-trace-dialog-fetch-traces)


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `after!' block, otherwise Doom's defaults may override your settings. E.g.
;;
;;   (after! PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look up their documentation).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `use-package!' for configuring packages
;; - `after!' for running code after a package has loaded
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.
