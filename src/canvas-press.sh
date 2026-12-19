#!/bin/bash

# canvas-press: whether this frame's mouse press is on the canvas, where it
# selects or draws (the old mousedown's bounds check, act.svg@1079359: a
# press outside the drawing adds nothing).
#
#   input:   Mouse       Vec2, the mouse in screen pixels
#   input:   Left        bool, the left button went down this frame
#   input:   Right       bool, the right button went down this frame
#   input:   Space       bool, Space is held (a pan)
#   input:   Editing     bool, the editor is open
#   input:   Busy        bool, a left press is still down, or a shape waits for
#                        its second click
#   output:  Click       bool, a left press that selects or draws
#   output:  RightClick  bool, a right press that selects a group
#
# The canvas is infinite, so the page sheet's edge isn't a bound: a press off
# the sheet still draws. The bound is the tree panel (TREE_W wide), which
# takes its own presses. A press with Space held pans, and while the editor
# is open the canvas is locked. A right press never interrupts a drag or a
# shape being drawn (CT/44, act.svg@1266eb6): it would change the selection
# under it, so it does nothing until they're done.

v=$1
# maps
. ${NSMAP}/bind ${v} Mouse Left Right Space Editing Busy Click RightClick

cat << EOF

    // a press counts on the canvas, not over the tree panel
    let ${v}on_canvas = ${!mouse}.x >= TREE_W && !${!editing};
    let ${!click} = ${!left} && ${v}on_canvas && !${!space};
    let ${!right_click} = ${!right} && ${v}on_canvas && !${!busy};

EOF
