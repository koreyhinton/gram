#!/bin/bash

# rect-select: the end of a drag selects the shapes inside its rect (the old
# issueRectSelectClick2, act.svg@4353b84 and @ce35ebe).
#
#   input:         Doc        Doc
#   input:         Index      rstar::RTree<SpatialEntry> (from spatial-index)
#   input:         From       Vec2, one corner, in world units
#   input:         To         Vec2, the opposite corner
#   input/output:  Selection  Selection
#
# Selects every shape whose click box is strictly inside the rect, so a
# swimlane around it isn't. The last one, which Enter edits, is the first
# text, else the first rect or circle (swimlanes last), as the old sorted
# node array gave it; the rest are in document order. With nothing inside,
# or with nodes selected already, it deselects all, as the old app did.

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Index From To Selection

cat << EOF

    // the shapes strictly inside the rect, when nothing was selected before
    let ${v}min = ${!from}.min(${!to});
    let ${v}max = ${!from}.max(${!to});
    let mut ${v}inside: Vec<usize> = if ${!selection}.ids.is_empty() {
        ${!index}
            .locate_in_envelope(rstar::AABB::from_corners([${v}min.x, ${v}min.y], [${v}max.x, ${v}max.y]))
            .map(|entry| entry.data)
            .filter(|id| {
                let bounds = &${!doc}.nodes[*id].bounds;
                bounds.x > ${v}min.x
                    && bounds.y > ${v}min.y
                    && bounds.x + bounds.w < ${v}max.x
                    && bounds.y + bounds.h < ${v}max.y
            })
            .collect()
    } else {
        vec![]
    };
    // document order: the tree returns them in its own order
    ${v}inside.sort_unstable();
    // the one Enter edits goes last
    let ${v}last: Option<usize> = ${v}inside
        .iter()
        .copied()
        .filter(|id| ["text", "rect", "circle"].contains(&${!doc}.nodes[*id].tag.as_str()))
        .min_by_key(|id| {
            let node = &${!doc}.nodes[*id];
            let swimlane = node.tag == "rect" && node.bounds.w > SWIMLANE_W && node.bounds.h > SWIMLANE_H;
            (node.tag != "text", swimlane, *id)
        });
    if let Some(last) = ${v}last {
        ${v}inside.retain(|id| *id != last);
        ${v}inside.push(last);
    }
    ${!selection} = Selection { ids: ${v}inside, group: None };

EOF
