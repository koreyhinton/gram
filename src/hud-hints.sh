#!/bin/bash

# hud-hints: the keys and clicks that apply right now, for the status line.
#
#   input:   Doc        Doc
#   input:   Selection  Selection
#   input:   Mode       u8, the mode (0-9)
#   input:   Undo       bool, whether the page has a change to undo
#   input:   Dirty      bool, whether the page has unsaved changes
#   input:   Editing    bool, whether an edit is open in the editor
#   input:   Corner     bool, whether a drag from here resizes a shape
#                       (resize-start.sh)
#   output:  Hints      String (declared here)
#
# Over a shape's corner or end: that a drag resizes it. With nothing selected: how to
# pan, zoom, fit, select, move or resize a shape or select with a drag, select a group and paste.
# With a selection: that Enter edits the node being edited (the last one
# selected, named by its tag), that the arrow keys (20 with Shift) and a drag
# move the selection, that Ctrl-C and Ctrl-X copy and cut it and Backspace
# deletes it, that a second click deselects a node, and that Esc or a click on empty space deselects
# all. With a group selected: that Enter moves the group and a right-click
# goes to the group above. In rect mode (3): that a click places a pin
# and a drag draws a rect. In a two-click mode (1 line, 2 arrow, 4 rounded
# rect, 8 fork/join bar): that two clicks or a drag draw one; in a one-click mode (5 decision, 6 initial, 7 final node, 9 text): that a
# click places one; either way, how to get back to select mode. With
# something to undo, they end with ", Ctrl-Z: undo", and with unsaved
# changes, ", Ctrl-S: save". While an edit is open in
# the editor, only how to finish or drop it (the canvas is locked).

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Selection Mode Undo Dirty Editing Corner Hints

cat << EOF

    // what the user can do next
    let ${v}editing_tag: Option<&str> = ${!selection}
        .ids
        .last()
        .and_then(|id| ${!doc}.nodes.get(*id))
        .map(|node| node.tag.as_str());
    let ${!hints} = match (${v}editing_tag, ${!selection}.group) {
        _ if ${!editing} => "finish the edit in your editor, or Esc twice: drop it".to_string(),
        _ if ${!corner} => "drag: resize the shape from here".to_string(),
        _ if ${!mode} == 3 => {
            "click: place a pin, drag: draw a rect, 0: select mode, wheel: zoom, middle-drag or space+drag: pan, F: fit"
                .to_string()
        }
        _ if [1, 2, 4, 8].contains(&${!mode}) => format!(
            "click twice or drag: draw {}, Esc: drop the first click, 0: select mode, wheel: zoom, middle-drag or space+drag: pan, F: fit",
            match ${!mode} {
                1 => "a line",
                2 => "an arrow",
                4 => "a rounded rect",
                _ => "a fork/join bar",
            }
        ),
        _ if [5, 6, 7, 9].contains(&${!mode}) => format!(
            "click: place {}, 0: select mode, wheel: zoom, middle-drag or space+drag: pan, F: fit",
            match ${!mode} {
                5 => "a decision node",
                6 => "an initial node",
                7 => "a final node",
                _ => "a text (it opens in your editor)",
            }
        ),
        (Some(tag), Some(_)) => format!(
            "Enter: edit the <{}> (the group moves with it), arrows (Shift: by 20) or drag: move, Ctrl-C/Ctrl-X: copy/cut, Backspace: delete, right-click: the group above, Esc or an empty click: deselect all",
            tag
        ),
        (Some(tag), None) => format!(
            "Enter: edit the <{}>, arrows (Shift: by 20) or drag: move, Ctrl-C/Ctrl-X: copy/cut, Backspace: delete, click again: deselect, right-click: its group, Esc or an empty click: deselect all",
            tag
        ),
        (None, _) => {
            "click: select, drag: move a shape, resize it by a corner or an end, or select what's inside, right-click: its group, Ctrl-V: paste, wheel: zoom, middle-drag or space+drag: pan, F: fit"
                .to_string()
        }
    };
    // undo, once there is something to undo (not while editing: it's locked)
    let ${!hints} = if ${!undo} && !${!editing} { format!("{}, Ctrl-Z: undo", ${!hints}) } else { ${!hints} };
    // save, once there is something to save
    let ${!hints} = if ${!dirty} && !${!editing} { format!("{}, Ctrl-S: save", ${!hints}) } else { ${!hints} };

EOF
