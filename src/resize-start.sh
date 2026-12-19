#!/bin/bash

# resize-start: the rect a drag from this point resizes, by its corner (CT/50:
# the old vxUnitCoord, act.svg@3232039).
#
#   input:   Doc        Doc
#   input:   Pos        Vec2, the mouse in world units
#   input:   Zoom       f32, the canvas's zoom
#   input:   Hit        Option<usize>, the node under Pos (hit-test.sh)
#   input:   Selection  Selection
#   output:  Resize     Option<Resize> (declared here)
#
# A corner of a rect's click box is grabbed from CORNER_PX screen pixels
# inside it, and half that outside, so a rect select can still start beside a
# shape. On a small rect the reach is at most a third of a side: the middle
# always moves it. (The old app took 24 units either way, which covers a small
# rect.) Of several corners, a selected rect's comes first, then the nearest,
# then the first in document order. A press on a node that isn't a rect is
# that node's, unless the rect is selected. With several nodes selected no
# corner is grabbed: a drag moves them all (TDD TEST 46 presses on one). A rect
# sized in percent, or with no width or height, isn't resized.

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Pos Zoom Hit Selection Resize

cat << EOF

    // the nearest rect corner in reach, a selected rect's first
    let ${v}on_other = ${!hit}.is_some_and(|id| ${!doc}.nodes[id].tag != "rect");
    let mut ${!resize}: Option<Resize> = None;
    let mut ${v}best = (true, f32::MAX);
    let ${v}several = ${!selection}.ids.len() > 1;
    for (id, node) in ${!doc}.nodes.iter().enumerate().filter(|(_, node)| !${v}several && node.tag == "rect") {
        let unselected = !${!selection}.ids.contains(&id);
        let sized = ["width", "height"].iter().all(|size| node.attrs.iter().any(|(name, _)| name == size))
            && !node
                .attrs
                .iter()
                .any(|(name, value)| ["x", "y", "width", "height"].contains(&name.as_str()) && value.contains('%'));
        // how far Pos is inside the box from each side (outside is negative)
        let bounds = node.bounds;
        let (from_left, from_top) = (${!pos}.x - bounds.x, ${!pos}.y - bounds.y);
        let (left, top) = (from_left < bounds.w / 2.0, from_top < bounds.h / 2.0);
        let across = if left { from_left } else { bounds.w - from_left };
        let down = if top { from_top } else { bounds.h - from_top };
        let reach = CORNER_PX / ${!zoom};
        let near = across >= -reach / 2.0
            && across <= reach.min(bounds.w / 3.0)
            && down >= -reach / 2.0
            && down <= reach.min(bounds.h / 3.0);
        let rank = (unselected, vec2(across, down).length());
        if sized && near && !(${v}on_other && unselected) && rank < ${v}best {
            ${v}best = rank;
            ${!resize} = Some(Resize { id, left, top, start: None, by: Vec2::ZERO });
        }
    }

EOF
