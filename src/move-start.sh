#!/bin/bash

# move-start: whether a drag in select mode moves the selection instead of
# selecting with a rect (gh-17, click-drag to move nodes: the old
# mvCanSelectAndMove and mvCanMove, act.svg@39009e2). Decided once, when the
# press becomes a drag, at the point it was pressed.
#
#   input:         Doc        Doc
#   input:         Index      rstar::RTree<SpatialEntry> (from spatial-index)
#   input:         From       Vec2, where the press began, in world units
#   input:         Hit        Option<usize>, the node under From (hit-test)
#   input/output:  Selection  Selection
#   output:        Moving     bool (declared here), the drag moves the
#                             selection
#
# A press on no node selects with a rect. A press inside a selected node's
# click box moves the selection as it is. A press on a node with no other
# shape inside its click box selects just that node and moves it. A press on
# a node with shapes inside (a rect around its labels) leaves the drag to the
# rect select, so it can pick what's inside, unless something is selected,
# which it then moves, as mvCanMove did.

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Index From Hit Selection Moving

cat << EOF

    // pressed inside a selected node: move the selection as it is
    let ${v}on_selected = ${!selection}.ids.iter().any(|&id| {
        let bounds = &${!doc}.nodes[id].bounds;
        ${!from}.x >= bounds.x
            && ${!from}.x <= bounds.x + bounds.w
            && ${!from}.y >= bounds.y
            && ${!from}.y <= bounds.y + bounds.h
    });
    // the pressed node, when no other shape is inside its click box
    let ${v}alone: Option<usize> = ${!hit}.filter(|&hit| {
        let bounds = &${!doc}.nodes[hit].bounds;
        ${!index}
            .locate_in_envelope(rstar::AABB::from_corners(
                [bounds.x, bounds.y],
                [bounds.x + bounds.w, bounds.y + bounds.h],
            ))
            .all(|entry| entry.data == hit)
    });
    let mut ${!moving} = ${!hit}.is_some() && (${v}on_selected || !${!selection}.ids.is_empty());
    if ${!hit}.is_some() && !${v}on_selected && let Some(alone) = ${v}alone {
        ${!selection} = Selection { ids: vec![alone], group: None };
        ${!moving} = true;
    }

EOF
