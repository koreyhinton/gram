#!/bin/bash

# hit-test: the node under a world point (the old web app's xy2nd, with
# nearest-edge selection from act.svg@0f89672).
#
#   input:   Doc    Doc
#   input:   Index  rstar::RTree<SpatialEntry> (from spatial-index)
#   input:   Pos    Vec2, the point in world units
#   output:  Hit    Option<usize> (declared here), the node's index in
#                   Doc.nodes
#
# The R-tree finds every click box holding the point, edges included. Of
# those, the one whose box has an edge nearest the point wins (minxydist: the
# least of the distances to its left, right, top and bottom), so a click
# inside a small rect drawn in a big one picks the small one, and a shape
# inside a swimlane wins over the lane. On a tie, text wins, as the old
# sortSvgNodes put text first in the array, then the first in document order,
# as xy2nd took the first match. Only the choice is ordered: the document
# keeps its order.

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Index Pos Hit

cat << EOF

    // of the nodes whose click box holds the point: the nearest edge, then
    // text first, then the first in document order
    let ${!hit}: Option<usize> = ${!index}
        .locate_all_at_point([${!pos}.x, ${!pos}.y])
        .map(|entry| {
            let node = &${!doc}.nodes[entry.data];
            let bounds = node.bounds;
            let edge = (${!pos}.x - bounds.x)
                .min(bounds.x + bounds.w - ${!pos}.x)
                .min(${!pos}.y - bounds.y)
                .min(bounds.y + bounds.h - ${!pos}.y);
            (edge, node.tag != "text", entry.data)
        })
        .min_by(|a, b| a.0.total_cmp(&b.0).then(a.1.cmp(&b.1)).then(a.2.cmp(&b.2)))
        .map(|(_, _, id)| id);

EOF
