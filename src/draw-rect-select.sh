#!/bin/bash

# draw-rect-select: the rect being dragged out, in world space (call it with
# the world camera set; the old selMarker, act.svg@4353b84).
#
#   input:  From  Vec2, where the press began, in world units
#   input:  To    Vec2, the mouse now
#   input:  Zoom  f32, the canvas's zoom
#
# A dotted border in RECT_SELECT_COLOR, its dots the same size on screen at
# any zoom. It shows from the press on, before the mouse moves.

v=$1
# maps
. ${NSMAP}/bind ${v} From To Zoom

cat << EOF

    // the rect's four sides, dotted
    let ${v}corners = [
        ${!from},
        vec2(${!to}.x, ${!from}.y),
        ${!to},
        vec2(${!from}.x, ${!to}.y),
        ${!from},
    ];
    let ${v}dot = RECT_SELECT_DOT_PX / ${!zoom};
    for side in ${v}corners.windows(2) {
        let length = side[0].distance(side[1]);
        let dots = (length / (${v}dot * 2.0)).ceil().max(1.0) as usize;
        for i in 0..dots {
            let at = side[0].lerp(side[1], i as f32 / dots as f32) - Vec2::splat(${v}dot / 2.0);
            draw_rectangle(at.x, at.y, ${v}dot, ${v}dot, RECT_SELECT_COLOR);
        }
    }

EOF
