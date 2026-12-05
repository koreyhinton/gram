#!/bin/bash

# rect-select-move: whether a press on the canvas has become a drag (the old
# gRectSelectState, Down to Drag, act.svg@ce35ebe).
#
#   input:         From  Vec2, where the press began, in world units
#   input:         Pos   Vec2, the mouse now, in world units
#   input:         Zoom  f32, the canvas's zoom
#   input/output:  Drag  bool, whether the press is a drag
#
# A press moved more than DRAG_PX screen pixels is a drag, and stays one even
# if it comes back. The old app counted any movement; this keeps a slightly
# shaky click a click.

v=$1
# maps
. ${NSMAP}/bind ${v} From Pos Zoom Drag

cat << EOF

    // far enough from where it began, the press is a drag
    ${!drag} = ${!drag} || ${!from}.distance(${!pos}) * ${!zoom} > DRAG_PX;

EOF
