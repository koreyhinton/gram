#!/bin/bash

# draw-release: a drag in a two-click mode draws the whole shape (the old
# click-drag drawing, gh-18, act.svg@f7da138).
#
#   input:   Press  RectSelect, the press that started the shape, let go
#                   this frame (rect-select-move.sh decided if it's a drag)
#   input:   From   Option<Vec2>, the shape's first point, waiting for its end
#   input:   Pos    Vec2, where the mouse was let go, in world units
#   output:  End    Option<Vec2> (declared here)
#
# A press that became a drag ends its shape where it was let go: End is
# Pos, for the caller to draw to, as a second click would. A press that
# didn't move far enough is a click: End is None, and the shape waits for
# its second click as before. No first point (Esc or a new mode dropped
# it): None.

v=$1
# maps
. ${NSMAP}/bind ${v} Press From Pos End

cat << EOF

    // a drag ends the shape where it was let go; a click waits for the next
    let ${!end}: Option<Vec2> = if ${!press}.drag && ${!from}.is_some() { Some(${!pos}) } else { None };

EOF
