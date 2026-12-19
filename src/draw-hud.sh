#!/bin/bash

# draw-hud: the status line along the bottom, right of the folder tree, with
# the hints on a line above it, in screen space (call it with the default
# camera).
#
#   input:  Canvas  Canvas
#   input:  Title   &str, the open file's name
#   input:  Hints   &str, what the user can do next (from hud-hints)
#   input:  Outside usize, shapes outside the page sheet (page-outside.sh);
#                   when there are any, a warning line above the hints

v=$1
# maps
. ${NSMAP}/bind ${v} Canvas Title Hints Outside

cat << EOF

    // shapes off the page sheet, which other SVG viewers cut off
    if ${!outside} > 0 {
        draw_text(
            &format!(
                "{} {} outside the page: other SVG viewers won't show {}",
                ${!outside},
                if ${!outside} == 1 { "shape" } else { "shapes" },
                if ${!outside} == 1 { "it" } else { "them" }
            ),
            TREE_W + 12.0,
            screen_height() - 64.0,
            20.0,
            ERROR_TEXT,
        );
    }
    // the hints, then file, zoom and the world point under the mouse
    draw_text(${!hints}, TREE_W + 12.0, screen_height() - 38.0, 20.0, HUD_TEXT);
    let ${v}mouse = ${!canvas}.offset + Vec2::from(mouse_position()) / ${!canvas}.zoom;
    draw_text(
        &format!(
            "{}  |  {:.0}%  |  ({:.0}, {:.0})",
            ${!title},
            ${!canvas}.zoom * 100.0,
            ${v}mouse.x,
            ${v}mouse.y
        ),
        TREE_W + 12.0,
        screen_height() - 12.0,
        20.0,
        HUD_TEXT,
    );

EOF
