# GRAM

Diagram tool (wip, being rebuilt as a linux native application)

gram opens a folder of `.svg` diagrams as a tree, draws them natively, and hands text editing to your own editor. It's written in Rust with [macroquad](https://github.com/not-fl3/macroquad), and its source is generated from bash scripts with [orc](https://github.com/koreyhinton/orc).

## Setup

- Rust 1.88 or newer.
- orc cloned next to this repo, at the version gram is pinned to:

  ```bash
  git clone https://github.com/koreyhinton/orc ../orc
  git -C ../orc checkout core/v0.1.0
  ```

## Build and run

```bash
./build.sh                             # generates src/main.rs from src/*.sh
cargo run                              # the start page, with nodes to copy
cargo run -- new.svg                   # a new page; Ctrl-S makes the file
cargo run -- docs                      # a folder: its .svg files as a tree
cargo run -- docs/concave-fill.svg     # a file: its folder, with the file open
cargo run -- docs/groups.svg           # nested <g> groups to try right-click on
```

The start page is always the first row of the tree. Right-click one of its nodes, press Ctrl-C, click your own page and press Ctrl-V. The start page is in the public domain (CC0, `assets/start-LICENSE.txt`), so use its nodes in any diagram. It's never saved.

`gram <folder>` searches the whole folder. With a file, or no argument, gram looks in the nearest 2,000 folders, and says so when there are more.

Run `./build.sh` again after changing any `src/*.sh`. `src/main.rs` is generated: never edit it.

## Editing with Emacs

gram edits text in your editor: `$GRAM_EDITOR`, else `$VISUAL`, else `$EDITOR`, else gedit (run as `gedit --wait`) when it's installed, else `xdg-open`. Set `GRAM_EDITOR` in `~/.profile` or `~/.bashrc` to choose one for gram alone. With Emacs, run the two side by side:

1. Start Emacs on its own and run `M-x server-start`.
2. Start gram, pointed at that Emacs:

   ```bash
   GRAM_EDITOR=emacsclient cargo run -- docs
   ```

3. In gram, select a node and press **Enter**. It opens in Emacs as XML. Edit it and finish with `C-x #` (or kill the buffer with `C-x k`). gram applies the edit when emacsclient returns.

Without `M-x server-start`, emacsclient fails at once with "can't find socket", and gram shows that in its banner. `GRAM_EDITOR=emacs` needs no server, but starts a new Emacs for every edit, which you quit to finish (`C-x C-c`).

With no editor set, gram uses `gedit --wait`: save and close the tab to apply an edit, or close it without saving to drop it. Without gedit, `xdg-open` hands the node to your desktop's text editor and returns at once, so gram can't tell when you close it. It watches the node file instead: save it and gram applies the edit, or press Esc twice to stop watching.

## Using gram

| | |
|---|---|
| click a file in the tree | open it |
| click a folder in the tree | fold or unfold it |
| **edit** button (the open file's row) | open the page's own file in the editor; gram reloads it on each save, or keeps the drawing and says why if the file isn't valid |
| click a node | select it, or deselect it if it's selected; the last one selected (green) is the one Enter edits |
| drag on the canvas | select every shape inside the rect; with nodes selected already, deselect them |
| drag a rect's corner, or a line's or an arrow's end | resize it; the opposite corner or the other end stays. With several shapes selected, the drag moves them instead |
| drag a circle's edge, diagonally from its center | resize it (its top, bottom and sides still move it) |
| click empty space | deselect all |
| right-click a node | select every shape in its `<g>` group; right-click again for the group around that one. Enter then edits the clicked node and moves the rest of the group with it |
| **Enter** | edit the green node in the editor; the change carries over to the other selected nodes |
| **Esc** | deselect all, or drop a refused edit; while an edit is open in the editor, Esc twice drops it |
| **R** | reopen a refused edit in the editor |
| **Arrow keys** | move the selection 1 (hold to keep moving); a run of moves undoes as one |
| **Ctrl-Z** | undo the last change to the page (up to 100) |
| **Ctrl-Y** or **Ctrl-Shift-Z** | redo what was undone |
| **Ctrl-A** | select every shape on the page |
| **Ctrl-S** | save the page over its file (`*` in the tree means unsaved); untouched parts of the file stay byte for byte |
| **Ctrl-Shift-C** | copy the whole page's SVG to the clipboard |
| **Ctrl-C** | copy the selection to the clipboard, as an SVG of its own; a `<g>` group with all its shapes selected stays a group |
| **Ctrl-X** | cut the selection: copy it, then take it off the page |
| **Ctrl-V** | paste the clipboard's SVG, the green node's copy at the mouse and the rest around it, selected |
| **Backspace** or **Delete** | take the selection off the page, with any group that empties, leaving the clipboard as it was |
| **0**–**9** | pick the mode: 0 selects. Two clicks, or a drag, draw: 1 a line, 2 an arrow, 4 a rounded rect, 8 a fork/join bar. 3: a drag draws a rect, and a click places a small square pin. One click places: 5 a decision node, 6 an initial node, 7 a final node, 9 a text (it opens in your editor with the cursor on the `?`, in editors that take one) |
| wheel | zoom about the cursor (over the tree: scroll it) |
| middle-drag, or Space + drag | pan |
| **F** or **Home** | fit the page to the window |

The line above the status bar lists what applies right now. A `*` beside a file means unsaved changes; Ctrl-S saves them.

## Tests

```bash
./test.sh          # generates tests/*.rs from tests/*.test.sh, then cargo test
tests/mutate.sh    # breaks each feature in turn; a test must catch every break,
                   # and every test must catch one (the full run, as CI does)
tests/mutate.sh --changed     # only the mutants your changes against main affect
tests/mutate.sh --name grid   # only mutants whose name matches; add --list to just list them
```

## The port

gram replaces the old JS/PHP web app by replaying its history commit by commit. `PLAN.md` has the steps and progress, and `CLAUDE.md` the lasting rules.
