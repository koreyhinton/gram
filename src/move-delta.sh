#!/bin/bash

# move-delta: how far a drag that moves the selection moves it this frame
# (the old mvMove, act.svg@39009e2: the node keeps its offset from the
# mouse).
#
#   input:         From   Vec2, where the press began, in world units
#   input:         Pos    Vec2, the mouse now, in world units
#   input/output:  Moved  Vec2, how far the drag has moved the selection so
#                         far
#   output:        Delta  Vec2 (declared here), this frame's move
#
# The selection follows the mouse from where it was pressed, by whole world
# units, so a node drawn on whole numbers stays on them.

v=$1
# maps
. ${NSMAP}/bind ${v} From Pos Moved Delta

cat << EOF

    // the mouse's whole-unit distance from the press, less what's moved
    // already (+ 0.0 turns a -0 into 0)
    let ${v}total = (${!pos} - ${!from}).round() + Vec2::ZERO;
    let ${!delta} = ${v}total - ${!moved};
    ${!moved} = ${v}total;

EOF
