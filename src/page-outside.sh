#!/bin/bash

# page-outside: how many shapes reach outside the page sheet, so are cut off
# or missing in other SVG viewers.
#
#   input:   Nodes    &[Node], with their bounds (mouse-rects.sh)
#   input:   Sheet    Rect (page-sheet.sh)
#   output:  Outside  usize
#
# Bounds are click boxes, padded past the shape (a stroke, text's x - 3), so a
# shape counts only when its box passes an edge by more than OUTSIDE_SLACK.

v=$1
# maps
. ${NSMAP}/bind ${v} Nodes Sheet Outside

cat << EOF

    // the shapes whose click box passes the sheet's edge by more than the slack
    let ${v}inner = Rect::new(
        ${!sheet}.x - OUTSIDE_SLACK,
        ${!sheet}.y - OUTSIDE_SLACK,
        ${!sheet}.w + 2.0 * OUTSIDE_SLACK,
        ${!sheet}.h + 2.0 * OUTSIDE_SLACK,
    );
    let ${!outside}: usize = ${!nodes}
        .iter()
        .filter(|node| SHAPE_TAGS.contains(&node.tag.as_str()))
        .filter(|node| {
            node.bounds.x < ${v}inner.x
                || node.bounds.y < ${v}inner.y
                || node.bounds.right() > ${v}inner.right()
                || node.bounds.bottom() > ${v}inner.bottom()
        })
        .count();

EOF
