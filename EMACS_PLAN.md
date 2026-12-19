# Emacs plan

`gram.el`, an Emacs package for the two kinds of buffer gram opens in the editor: the full SVG page (the tree row's **edit** button) and a single node (`node.xml`, from **Enter**). It lives in this repo at `emacs/gram.el`, so a change to gram's CLI or to the node file can change the mode in the same commit. MELPA can build a package from a subfolder (`:files ("emacs/*.el")`), and the folder can be split into its own repo later with `git subtree split` if it ever needs its own releases.

The package has two minor modes, one for each kind of buffer, so each mode's keymap and menu offer only commands that work in that buffer. Both modes' keymaps inherit from `gram-common-map` (`set-keymap-parent`), so a shared key is bound once and works the same in both.

Detection can't use gram's environment: `emacsclient` opens the file in the running Emacs server, which doesn't see the environment gram started emacsclient with. Each mode turns itself on from the buffer's file instead.

Work that needs the whole drawing, such as measuring it, stays in gram, as headless CLI commands. That way the measurements (text per-character widths, stroke padding, inherited `<g>` styles) aren't written a second time in Elisp, where they would drift from gram's. The Emacs commands save the buffer, run `gram`, and revert the buffer. gram reloads the page when the file changes, so the canvas follows.

## Full SVG editing mode (`gram-page-mode`)

- [ ] Create `emacs/gram.el`: the package header, `gram-common-map`, and `gram-page-mode`, a minor mode with its own keymap whose parent is `gram-common-map`.
- [ ] Turn it on for an `.svg` buffer whose root is `<svg>`, from an `nxml-mode` hook. The setup instructions say to map `.svg` to `nxml-mode` in `auto-mode-alist`, since Emacs opens `.svg` in `image-mode` by default. Optionally, gram opens the page with `emacsclient --eval '(progn (find-file "…") (gram-page-mode 1))'` through a setting, so the mode is on only for pages gram opened.
- [ ] gram CLI: `gram --fit-page <file.svg>`. With no window, load the page with gram's own snippets, measure every shape (`mouse-rects.sh`), and set the root's `viewBox`, `width` and `height` to cover them plus a small margin. A negative minimum is kept, since SVG allows it. `width` and `height` equal the `viewBox` size, so 100% in gram is 100% in a browser. Save atomically (`page-save.sh`), and leave the file untouched when nothing is outside. Tests: a drawing past each edge, one in negative space, one already inside (no change), and the untouched round trip.
- [ ] Grow the page from inside gram as well: one key, one undo snapshot, rewriting only the root's three attributes, with the HUD's "outside the page" warning naming the key. The CLI and the key run the same snippet.
- [ ] `gram-fit-page` in Emacs: save the buffer, run `gram --fit-page` on its file, then `revert-buffer`, keeping point. Report gram's error in the echo area when it fails.
- [ ] Maybe: `gram --shift-to-origin <file.svg>` and `gram-shift-to-origin`, which move every shape so the drawing's top-left corner is at the margin, for viewers that mishandle a negative `viewBox`. This rewrites every node, so the diff is noisy; keep it as an extra, not the default fix.
- [ ] ERT tests for the mode's detection and the command wrappers (with a stub `gram`), and a CI job that byte-compiles `gram.el` and runs them.

## Node editing mode (`gram-node-mode`)

- [ ] Create `gram-node-mode` in `emacs/gram.el`: a minor mode with its own keymap whose parent is `gram-common-map`, turned on for a buffer visiting gram's `node.xml`. Its commands come later, once their behavior is decided.
