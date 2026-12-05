#!/bin/bash

# paste-at: how far a paste moves to land at the mouse (the old issuePaste,
# act.svg@e1d6cc2: setPos puts the mover at the mouse and smartMap brings
# the rest along).
#
#   input:   Pasted  &Doc, what the clipboard held
#   input:   Nums    Vec<Vec<Vec<f64>>>, Pasted's numbers (from attr-nums,
#                    over Pasted.nodes)
#   input:   Pos     Vec2, the mouse in world units
#   output:  Delta   Vec2 (declared here)
#
# The mover is the last shape (the node that was being edited when it was
# copied). Delta takes its anchor (x, y for a rect or a text; cx, cy for a
# circle; x1, y1 for a line; the first point of a polyline) to Pos, rounded
# to whole numbers as clicks are. Nothing to move: Delta is zero.

v=$1
# maps
. ${NSMAP}/bind ${v} Pasted Nums Pos Delta

cat << EOF

    // the mover's anchor, then the way to the mouse
    let mut ${v}anchor: Option<Vec2> = None;
    for (node, node_nums) in ${!pasted}.nodes.iter().zip(${!nums}.iter()) {
        let (x_name, y_name) = match node.tag.as_str() {
            "circle" => ("cx", "cy"),
            "line" => ("x1", "y1"),
            "polyline" => ("points", "points"),
            _ => ("x", "y"),
        };
        let (mut x, mut y) = (0.0f64, 0.0f64);
        for ((name, _), attr_nums) in node.attrs.iter().zip(node_nums.iter()) {
            if name == x_name {
                x = attr_nums.first().copied().unwrap_or(0.0);
            }
            if name == y_name {
                y = attr_nums.get(if name == "points" { 1 } else { 0 }).copied().unwrap_or(0.0);
            }
        }
        if SHAPE_TAGS.contains(&node.tag.as_str()) {
            ${v}anchor = Some(vec2(x as f32, y as f32));
        }
    }
    let ${!delta} = match ${v}anchor {
        Some(anchor) => ${!pos}.round() - anchor + Vec2::ZERO,
        None => Vec2::ZERO,
    };

EOF
