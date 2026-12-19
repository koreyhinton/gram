#!/bin/bash

# draw-page: the document's white page and its border, in world space.
#
#   input:  Canvas  Canvas (for a border one screen pixel wide)
#   input:  Sheet   Rect, the page sheet (page-sheet.sh)

v=$1
# maps
. ${NSMAP}/bind ${v} Canvas Sheet

cat << EOF

    // the page the diagram is drawn on, as other SVG viewers show it
    let ${v}sheet: Rect = ${!sheet};
    draw_rectangle(${v}sheet.x, ${v}sheet.y, ${v}sheet.w, ${v}sheet.h, PAGE_BG);
    draw_rectangle_lines(${v}sheet.x, ${v}sheet.y, ${v}sheet.w, ${v}sheet.h, 2.0 / ${!canvas}.zoom, PAGE_BORDER);

EOF
