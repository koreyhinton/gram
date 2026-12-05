#!/bin/bash

# mouse-world: the point on the page under the mouse, through the canvas's
# pan and zoom (act.svg gh-21, a1a4829: the old app took the mouse at
# clientX - 750 and missed the page's scroll, so a shape drawn or a rect
# selected on a scrolled page landed off the mouse).
#
#   input:   Canvas  Canvas, the page's view
#   input:   Mouse   Vec2, the mouse in screen pixels
#   output:  World   Vec2 (declared here), the same point in page units

v=$1
# maps
. ${NSMAP}/bind ${v} Canvas Mouse World

cat << EOF

    // the canvas shows the page from offset, zoom screen pixels to a unit
    let ${!world}: Vec2 = ${!canvas}.offset + ${!mouse} / ${!canvas}.zoom;

EOF
