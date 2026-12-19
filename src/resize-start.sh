#!/bin/bash

# resize-start: the shape a drag from this point resizes, and by which corner
# or end (CT/50: the old vxUnitCoord, act.svg@3232039..@b248857).
#
#   input:   Doc        Doc
#   input:   Pos        Vec2, the mouse in world units
#   input:   Zoom       f32, the canvas's zoom
#   input:   Hit        Option<usize>, the node under Pos (hit-test.sh)
#   input:   Selection  Selection
#   output:  Resize     Option<Resize> (declared here)
#
# What's grabbed, from CORNER_PX screen pixels away:
#   a rect       a corner of its click box, from half as far outside it, so a
#                rect select can still start beside a shape
#   a line       either end
#   an arrow     either end of its shaft: a polyline as gram draws one
#                (arrow-head.sh). Other polylines aren't resized
#   a circle     where its edge is diagonal from its center, so its top,
#                bottom and sides, where arrows end, still move it
# On a small shape the reach is at most a third of a side, the length or the
# radius: the middle always moves it. (The old app took 24 units either way,
# which covers a small shape, and all of a circle.) Of several in reach, a
# selected shape's comes first, then the nearest, then the first in document
# order. A press on a text or a circle is that node's, unless the other shape
# is selected. With several nodes selected nothing is grabbed: a drag moves
# them all (TDD TEST 46 presses on a corner). A shape with a number gram can't
# use (50%), or a rect or circle with no size, isn't resized.

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Pos Zoom Hit Selection Resize

cat << EOF

    // the nearest corner or end in reach, a selected shape's first
    let ${v}reach = CORNER_PX / ${!zoom};
    let ${v}several = ${!selection}.ids.len() > 1;
    let mut ${!resize}: Option<Resize> = None;
    let mut ${v}best = (true, f32::MAX);
    for (id, node) in ${!doc}.nodes.iter().enumerate().filter(|(_, node)| {
        !${v}several
            && ${!pos}.x >= node.bounds.x - ${v}reach
            && ${!pos}.x <= node.bounds.x + node.bounds.w + ${v}reach
            && ${!pos}.y >= node.bounds.y - ${v}reach
            && ${!pos}.y <= node.bounds.y + node.bounds.h + ${v}reach
    }) {
        // the shape's numbers, None if one can't be used; a missing place is 0
        let names: &[&str] = match node.tag.as_str() {
            "rect" => &["x", "y", "width", "height"],
            "line" => &["x1", "y1", "x2", "y2"],
            "circle" => &["cx", "cy", "r"],
            "polyline" => &["points"],
            _ => &[],
        };
        let mut texts: Vec<&str> = vec![];
        for name in names {
            let value = node.attrs.iter().find(|(have, _)| have == name).map(|(_, value)| value.as_str());
            let missing = if ["width", "height", "r"].contains(name) { "none" } else { "0" };
            texts.extend(
                value
                    .unwrap_or(missing)
                    .split(|c: char| c == ',' || c.is_whitespace())
                    .filter(|text| !text.is_empty()),
            );
        }
        let numbers: Option<Vec<f32>> =
            texts.iter().map(|text| text.trim_end_matches("px").parse::<f32>().ok()).collect();
        let at = numbers.unwrap_or_default();

        // its corners or ends in reach: left or first, top or first, how far
        let mut near: Vec<(bool, bool, f32)> = vec![];
        let is_arrow = node.tag == "polyline" && at.len() == 10 && at[2..4] == at[6..8];
        if node.tag == "rect" && at.len() == 4 {
            // how far Pos is inside the box from each side (outside is negative)
            let bounds = node.bounds;
            let (from_left, from_top) = (${!pos}.x - bounds.x, ${!pos}.y - bounds.y);
            let (left, top) = (from_left < bounds.w / 2.0, from_top < bounds.h / 2.0);
            let across = if left { from_left } else { bounds.w - from_left };
            let down = if top { from_top } else { bounds.h - from_top };
            if across >= -${v}reach / 2.0
                && across <= ${v}reach.min(bounds.w / 3.0)
                && down >= -${v}reach / 2.0
                && down <= ${v}reach.min(bounds.h / 3.0)
            {
                near.push((left, top, vec2(across, down).length()));
            }
        }
        if (node.tag == "line" && at.len() == 4) || is_arrow {
            let ends = [vec2(at[0], at[1]), vec2(at[2], at[3])];
            let most = ${v}reach.min(ends[0].distance(ends[1]) / 3.0);
            for (first, end) in [(true, ends[0]), (false, ends[1])] {
                let far = ${!pos}.distance(end);
                if far <= most {
                    near.push((first, first, far));
                }
            }
        }
        if node.tag == "circle" && at.len() == 3 {
            let diagonal = at[2] * std::f32::consts::FRAC_1_SQRT_2;
            let (left, top) = (${!pos}.x < at[0], ${!pos}.y < at[1]);
            let edge = vec2(
                if left { at[0] - diagonal } else { at[0] + diagonal },
                if top { at[1] - diagonal } else { at[1] + diagonal },
            );
            let far = ${!pos}.distance(edge);
            if far <= ${v}reach.min(at[2] / 3.0) {
                near.push((left, top, far));
            }
        }

        let unselected = !${!selection}.ids.contains(&id);
        let on_other = unselected
            && ${!hit}.is_some_and(|hit| hit != id && ["text", "circle"].contains(&${!doc}.nodes[hit].tag.as_str()));
        for (left, top, far) in near {
            if !on_other && (unselected, far) < ${v}best {
                ${v}best = (unselected, far);
                ${!resize} = Some(Resize { id, left, top, start: None, by: Vec2::ZERO });
            }
        }
    }

EOF
