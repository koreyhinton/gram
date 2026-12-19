# gram

A diagram editor (activity and UML diagrams) in Rust with macroquad. `gram <folder>` opens a folder, lists its `.svg` files as a tree, draws them natively, and saves back to SVG. Text editing goes to an external editor such as emacs. The Rust source is generated: bash scripts print Rust code, assembled with [orc](https://github.com/koreyhinton/orc) (cloned at `../orc`).

The app is being ported from the old JS/PHP web app by replaying its history commit by commit. `PLAN.md` holds the steps and progress. The old repos are under `history/` (gitignored): `devbox`, `act.svg` (plus `act.svg_v0.*` branch checkouts), `featured`, `gitwebby` and `gram-www`.

## Build and run

```bash
./build.sh   # runs src/main.sh, formats with rustfmt, writes src/main.rs
cargo run -- diagrams     # a folder: its .svg files as a tree
cargo run -- docs/concave-fill.svg   # a file: its folder, with it open
```

- `src/main.rs` is generated and gitignored. Never edit it; edit the `.sh` files and run `./build.sh`.
- `build.sh` keeps the last good `main.rs` if rustfmt fails.
- `main.sh` prints `#![allow(non_snake_case)]` because orc names like `mn_join_Post` aren't snake case.
- `./test.sh` generates `tests/*.test.sh` into `tests/*.rs` (gitignored) and runs `cargo test`. Run `. ./orc-env.sh` before generating one test file by hand.
- `orc-env.sh` pins orc's core version (`0.2.0`), and CI checks out the matching tag (`ref: core/v0.2.0`). A different `../orc` stops the build. Bump both together to move to a newer orc.
- `tests/mutate.sh` checks that the tests fail when a snippet is missing or broken. The full run (CI) also fails on any test that no mutant makes fail: every new test needs a mutant it kills. Locally, run `tests/mutate.sh --changed` (only the mutants your changes against `main` can affect) or `--name <pattern>`, with `--list` to see what would run, not the full run: CI runs every mutant and the pairing check on each PR, split into 4 parallel jobs (`--shard k/4 --killers-out <file>`, every 4th mutant each) and a last job that runs the pairing check on their kill lists (`--pairing <dir>`). Run the full suite locally only when asked, or when a change touches `tests/mutate.sh`'s runner itself. A mutant runs only the test binaries `tests_for` maps its files to (a new snippet runs them all until it gets a line there), so give each new mutant a test in its area's file that kills it, and add the snippet to `tests_for` with the smallest binaries that kill its mutants. Only two mutants are marked `all`, as integration checks: each is caught by a happy-path flow test (`a_node_edit_round_trip_moves_the_selection_together`, `tdd_19_ctrl_s_saves_the_page`) as well as its own.
- `src/models.sh` prints the app's constants and types (Node, Doc, Selection, ...). `main.sh` and the tests both print it, so snippets compile against the same definitions everywhere.

## orc

This app's code is generated with orc. Read [ORC.md](ORC.md) and follow its rules before editing.
@ORC.md

- The `orc-review` skill (`.claude/skills/orc-review/SKILL.md`) reviews the bash against `ORC.md`, orc's rules. Both are unchanged copies of orc's: refresh them by copying from orc, never edit them. Where `ORC.md` and this file differ, this file wins: gram's `build.sh` doesn't run `orc check`, and its CI is `rust.yml`, not `orc.yml`. If `orc` isn't on `PATH`, run `../orc/lib/src/main/bash/com/koreyhinton/cli/orc-check .`. `src/models.sh` holds types and constants only; the one trait impl macroquad needs (`EventHandler` for `KeyEvents`) is in `main.sh`.

## Assembling code with orc

- `src/main.sh` is the app. It prints the program and inlines snippets with backticks: `` ` ./hit-test.sh ${v}hit_ ` ``.
- Snippets (`src/*.sh`) print straight-line Rust that works anywhere it's inlined. Follow orc's rules in `../orc/CLAUDE.md`.
- `v` is the bash namespace variable. `main.sh` sets `v=${1:-mn_}`, and each snippet takes its namespace as `v=$1`.
- Map a snippet's inputs to Rust names in `main.sh` with exports (`export ${v}hit_Nodes=doc.nodes`). Inside the snippet, bind them with `. ${NSMAP}/bind ${v} Nodes Pos` and use them as `${!nodes}`, `${!pos}`.
- Outputs left unmapped get the namespaced name (`mn_join_Post`).
- In `main.sh` (not the tests), when every name a snippet binds would map to a variable made only for that call, skip the exports and give those variables the snippet's namespaced names (`${v}err_Title`, `${v}err_Error` for `page-error.sh`), so the call site shows which snippet they feed. Keep exports for anything else the program uses (`page.canvas`).
- App snippets don't need orc's interface header comment. That's only for reusable snippets added to the orc library.
- If an orc library is used, set its path and version in `orc-env.sh` and run its `models.sh` between heredocs in `main.sh`, so a version mismatch stops the build.

## Don't use `v` as a name

`bind` turns each name into a lowercase shell variable (`Vel` becomes `vel`). A bind name of `V` would create a shell variable `v` and overwrite the namespace, so later `${v}...` names in that snippet would come out wrong.

- Don't bind a name that lowercases to `v`, or to anything else the snippet uses in bash (`priv`, `bind_*`).
- Don't name a Rust variable `v`. Use a descriptive name such as `vel`, so it maps to a bind name that's safe.

## The model and SVG files

- A node is `{ tag, attrs: Vec<(String, String)>, text, bounds }`. Keep attributes as an ordered list, not typed fields, so unknown attributes and the original order survive a save.
- Parse with `quick-xml`. Serialization is hand-written, ported from the JS `nd2xml`/`nds2xml`.
- Selection is shown by recoloring (edit color `#CAFFB5` for the last selected node, `#C0D6FC` for the others). Only the drawing is recolored (`draw-doc.sh`); the node keeps its own color, so anything written to disk or handed to the editor has the real color, never the selection color.
- A node's `parent` is the index of its enclosing element (a `<g>`). Elements with no shape (`<g>`, `<defs>`, `<title>`) stay out of the R-tree and take no clicks.
- Groups: a **right-click** selects every shape inside the nearest `<g>` (`select-group.sh`), the clicked node last; each further right-click goes one `<g>` up, and a left click goes back to single nodes. During a drag or a half-drawn shape a right-click does nothing (`canvas-press.sh`). A group is a selection, nothing more: every action (edit, map, and later move, copy, delete) works on the shapes, never on the `<g>`, and a `<g>` that ends up empty stays in the file. Shapes take a `<g>`'s styles (`INHERITED_ATTRS`) unless they set their own. `transform` isn't drawn; a page that uses it says so. A save writes the nesting back (`doc-xml.sh`), never flattened.
- Clipboard: **Ctrl-C** copies the selection as a whole SVG (`selection-doc.sh`, then `doc-xml.sh`: the page's root attributes, the selected nodes in selection order, the one being edited last), through the same wait as Ctrl-Shift-C. **Ctrl-V** parses the clipboard (`svg-load.sh`), moves it so its last shape's anchor is at the mouse (`paste-at.sh`, then `nudge.sh` on the pasted Doc with a throwaway `History`), and appends it, nesting kept, with its shapes selected (`paste.sh`). **Ctrl-X** copies, then deletes; **Backspace** and **Delete** delete without copying (`delete-selection.sh`: an emptied `<g>` stays, parents are renumbered). Nodes have no ids: the selection is node indexes, and gram never writes an `id` to tell nodes apart.
- Saves are atomic: write `<file>.tmp`, then rename it over the file (`page-save.sh`). **Ctrl-S** saves the open page; **Ctrl-Shift-C** copies its whole SVG to the clipboard, through `arboard` and only once the chord is let go (`copy-ready.sh`): macroquad's built-in UI sets the clipboard to its empty selection on every frame Ctrl+C or Ctrl+X is down, even unused, so any copy gram makes (step 19's Ctrl-C too) must wait the same way. Both write it with `doc-xml.sh`, which gives an untouched file back byte for byte: `svg-load.sh` keeps each node's raw source (`Node.src`) and the text around the root (`Doc.head`, `Doc.tail`); an unchanged node is written from its source, a changed one fresh, a new one (`src: None`) on its own line. A node gram makes gets `src: None`; never edit `src` to change a node.
- The document is drawn on a page sheet on an infinite canvas (pan, zoom, adaptive grid). The sheet is what other SVG viewers show: the root's `viewBox`, else its `width` and `height` at (0, 0), else 750×750 (`page-sheet.sh`); fit (F) frames it. A shape can be drawn anywhere, negative space included, but the HUD warns when any pass the sheet's edge (`page-outside.sh`). Growing the page to fit the drawing is planned in `EMACS_PLAN.md`. The wheel zooms by levels, whole powers of `ZOOM_STEP` (`canvas-update.sh`), so 100%, the SVG's own size, is always a notch or two away, after a fit too. The mouse reaches the page through `mouse-world.sh` (the canvas's offset and zoom), never by hand. An R-tree (`rstar`) indexes node bounds; drawing culls through it but keeps document order. Text hit boxes use the JS per-character widths (`StartEndFrame.FromText`) until `PLAN.md` says otherwise, because tests depend on them.

## External editor

The app has no text-editing widgets. Text editing goes to the user's editor, the way git does.

- Pick the editor from gram's own setting first, then the ones other programs share, then the desktop's (`editor-pick.sh`): `$GRAM_EDITOR`, then `$VISUAL`, then `$EDITOR`, then `gedit --wait` when gedit is on `$PATH` (`--wait` keeps it running until the file is closed, so gram sees a close without a save end the edit), then `xdg-open`, which hands the file off. `emacsclient` is the fast path, but it needs a running Emacs server: open Emacs on its own first and run `M-x server-start`, then start gram with `GRAM_EDITOR=emacsclient`. Without a server, emacsclient exits at once with "can't find socket", and gram shows the failure in its banner. Finish each edit with `C-x #`, which is when emacsclient exits and gram applies the edit. Plain `GRAM_EDITOR=emacs` needs no server but starts a new Emacs for each edit.
- Node edit: **Enter** writes the last selected node's XML to a temp `node.xml` (not `.svg`: one element isn't a whole SVG, and Emacs opens `.svg` in `image-mode`, which shows a broken picture until `C-c C-c`) and spawns the editor with the cursor in the node's text, for editors that take one (`editor-cursor.sh`: `+line:col` and the like; at the text's start, or on a new text node's `?`; a node with no text opens at the top). Never block the frame loop: check `try_wait()` each frame (`editor-poll.sh`). While the editor is open, lock the canvas (no select, keys or edits; pan and zoom still work) and show a banner. **Esc twice** is the way out from gram's side (`edit-escape.sh`): the first Esc warns, a second within 3 seconds stops the editor gram started and drops the edit (a file edit just stops being watched); the hint line says so while an edit is open. An editor that exits within `HANDOFF_SECS` (2 s) with the file unchanged handed it off (`xdg-open` to a desktop text editor, `emacsclient -n`), unless it's one known to run until the file is closed (`editor-waits.sh`: a `--wait`, `-w` or `--block` flag, or emacs, emacsclient without `-n`, vi, vim, nvim, nano; `EditJob.waits`), whose exit always ends the edit: gram then watches `node.xml` and treats the first save that changes it as the editor exiting (`node-edit-check.sh`); Esc stops watching. On exit: unchanged text does nothing. Changed text must parse as exactly one element; then apply it to the node (`node-apply.sh`: update or add attributes, never remove), map it onto the other selected nodes (`map.sh`), deselect all and mark the page dirty. If it fails, the banner shows why: **R** reopens the editor, **Esc** drops the edit.
- Full SVG: no in-app pane. The **edit** button at the end of the open page's tree row opens the page file itself in the editor. gram reloads the page on each save (`file-watch.sh`: modified time or length) and stops when the editor exits. An editor that returns at once (`xdg-open`, `emacsclient -n`) handed the file off, so gram keeps watching until **Esc**. A page with unsaved changes warns first: the file's text replaces them, so a second click within 5 seconds opens it.
- Selection: a left click on the canvas selects or deselects the node under it, and on empty space deselects all; the last selected is the one being edited. A click acts when the button is let go: a press moved more than `DRAG_PX` screen pixels (`rect-select-move.sh`, `Page.rect_select`) is a drag instead, which selects every shape strictly inside its rect (`rect-select.sh`; the first text, else the first rect or circle, last) or, with nodes selected already, deselects them. **Esc** deselects all and drops a drag. **0–9** set the mode, shown in the HUD and, for 1.4 seconds, in a light green bar across the bottom of the canvas (each mode's name, "0 => Select Mode" … "9 => Text Mode"). Two-click modes (1 line and 8 fork/join bar: `add-line.sh` with a `Width`; 2 arrow: `add-arrow.sh`; 3 rect and 4 rounded rect: `add-rect.sh` with a `Radius`): a click starts the shape and the next ends it (`Page.draw_from` holds the first); picking a mode or Esc drops a first click. A drag draws the whole shape: the press that starts it is kept in `Page.rect_select`, and one moved past `DRAG_PX` ends it where it's let go (`draw-release.sh`). One-click modes: 5 decision, 6 initial and 7 final node (`add-node.sh`), and 9 text (`add-text.sh`: places a `?`, selects it, returns to mode 0 and opens it in the editor next frame, as Enter would, with the cursor on the `?` for editors that take one: `editor-cursor.sh`). `add-arrow.sh` builds the arrowhead. Numbers in attributes are read by `attr-nums.sh` (JS `parseFloat`), which `main.sh` runs before `mouse-rects.sh`, `map.sh` and `nudge.sh`. A click picks the shape whose click box has the edge nearest it (`hit-test.sh`, act.svg@0f89672), so a shape inside a rect, or a text inside a shape, wins over it; on a tie, text first, then document order. The **arrow keys** move the selection 1 per press, 20 with **Shift**, held keys repeating (`arrow-delta.sh`, `nudge.sh`: each kind by its own coordinates). A **drag in mode 0 that starts on a node** moves instead of selecting with a rect (`move-start.sh`, decided at the press and kept in `Page.grab`, so no rect select flashes first: `rect-select-shows.sh`; a click leaves the selection as it is): inside a selected node it moves the selection; on a node with no other shape inside it selects that node and moves it; on one with shapes inside (a rect around its labels) it moves the selection if there is one, else selects with a rect. The selection follows the mouse by whole units (`move-delta.sh`, then `nudge.sh`; `Page.moving`), stays selected when let go, and one drag undoes as one. The hint line above the status line (`hud-hints.sh`) says what applies now: with a selection, that Enter edits the `<tag>` being edited, the arrows move, a second click deselects, and Esc deselects all. Keep it up to date as steps add keys and modes.
- Tests set `GRAM_EDITOR` to a script (e.g. `sed -i`) so editor round-trips run without a person, or pass the command straight to `editor-open.sh`.

## Folder tree

`gram <dir>` scans `<dir>` recursively for `.svg` files and shows a collapsible tree. `gram <file.svg>` opens the file's folder with the file open. This replaces the old web app's books, pages, add-page and clone. A new page is a new file in the selected folder, and clone copies a folder.

- The tree lists folders before files, each by name ignoring case. Hidden entries, folders with no `.svg` inside, and symlinked folders are left out.
- Each opened file is a `Page` in the `Workspace` (`src/models.sh`), kept while gram runs, so switching back finds it as it was left. Per-file state (canvas, selection, editor, unsaved changes) goes on the `Page`, never in globals.
- Undo: each `Page` keeps a `History` of whole-`Doc` snapshots (`history-push.sh`, at most `UNDO_LIMIT`) and the page as last loaded or saved (`Page.saved`). **Every change to a page pushes a snapshot first** (a node edit with its map as one, a drawn line, a reload from the file), so any new step that changes a page must push too and test that it undoes. The exception is an arrow-key run: its presses on one selection share one snapshot (`History.nudge`), which any other push, undo or redo ends. A drag that moves the selection uses the same snapshot logic, ending any run at its start and its end, so a drag is one change of its own. Ctrl-Z / Ctrl-Y / Ctrl-Shift-Z step through it (`history-step.sh`), clear the selection and set `dirty` by comparing with `Page.saved`; Ctrl-A selects every shape (`select-all.sh`). Not while the editor is open.
- A file that can't be read or parsed opens as a page showing the error, and gram keeps running.
- The tree takes the mouse over its panel (`TREE_W`); the canvas takes it elsewhere (`canvas-press.sh`), off the page sheet too: the canvas has no edge.

## Native first

The target is a native desktop app. WASM is a nice-to-have: keep process spawning, file watching and filesystem code behind `cfg(not(target_arch = "wasm32"))`, but don't design for the web.

## Replaying history

Follow the method in `PLAN.md` for every step. In short:

- Read the old commit (`git -C history/<repo> show <hash>`) and its `doc/changelog` and `doc/changetask` notes.
- Port its tests first. A JS `TDD TEST N` becomes `#[test] fn tdd_NN_<slug>` in `tests/<area>.test.sh`. Drive input through stubbed macroquad functions, as in a scripted mouse, and assert on the model and the serialized SVG. Subtract the old frame offset `(750, 88)` from the JS `clientX`/`clientY` values.
- A test that changed in a later commit is changed at that later step, not before.
- Each `// TDDTEST N FTR` or `FIX` marker becomes a mutant in `tests/mutate.sh` ("missing" for FTR, "bug" for FIX).
- Web-only work (PHP, login, iframes, URL params, JS bundling) is skipped and noted in the commit body.
- Commit message: `replay <repo>@<hash> (<date>): <subject>`, with a body listing ported tests, skips and deviations. Tick the step in `PLAN.md`.
- Commits are paired with historical commits. The exception is work the browser did for free, such as parsing and drawing SVG. That goes in an unpaired `prep: <what>` commit that does only what the next paired step needs, and it gets its own row in `PLAN.md` first.
- The trunk is linear and keeps every feature in date order, including branches that never merged. If a later step conflicts with an earlier branch-only feature, stop and ask, then record the decision in `PLAN.md`.
