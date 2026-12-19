#!/bin/bash

# resize: a drag on a rect's corner, each frame (CT/50: the old dwDrawUpdate,
# act.svg@3232039).
#
#   input/output:  Resize     Resize, the corner pressed (resize-start.sh)
#   input:         From       Vec2, where the press began, in world units
#   input:         Pos        Vec2, the mouse now, in world units
#   input/output:  History    History, the page's undo history
#   input/output:  Doc        Doc, the page
#   output:        Selection  Selection (declared by the caller)
#   input:         Nums       Vec<Vec<Vec<f64>>>, the page's numbers now (from
#                             attr-nums, over Doc.nodes)
#   output:        Resized    bool (declared here), the rect changed
#
# The corner follows the mouse by whole world units and the opposite one
# stays, also when the corner is dragged past it: x and y are always the
# smaller corner, and a side is never under 1. It's worked out from the rect
# as the drag began, so dragging back gives it back. The rect is
# selected. The first change snapshots the page (as history-push.sh does), so one
# drag undoes as one change.

v=$1
# maps
. ${NSMAP}/bind ${v} Resize From Pos History Doc Selection Nums Resized

cat << EOF

    // the pressed corner to the mouse, the opposite one where it is
    let ${v}id = ${!resize}.id;
    ${!selection} = Selection { ids: vec![${v}id], group: None };
    let ${v}names = ["x", "y", "width", "height"];
    let mut ${v}now = [0.0f64; 4];
    for ((name, _), attr_nums) in ${!doc}.nodes[${v}id].attrs.iter().zip(${!nums}[${v}id].iter()) {
        if let Some(at) = ${v}names.iter().position(|have| have == name) {
            ${v}now[at] = attr_nums.first().copied().unwrap_or(0.0);
        }
    }
    let ${v}by = (${!pos} - ${!from}).round() + Vec2::ZERO;
    let ${!resized} = ${v}by != ${!resize}.by;
    if ${!resized} {
        // the rect as it was, and one undo snapshot for the whole drag
        if ${!resize}.start.is_none() {
            ${!history}.undo.push(${!doc}.clone());
            if ${!history}.undo.len() > UNDO_LIMIT {
                ${!history}.undo.remove(0);
            }
            ${!history}.redo.clear();
            ${!history}.nudge = None;
        }
        let start = *${!resize}.start.get_or_insert(${v}now);
        ${!resize}.by = ${v}by;
        let mut next = start;
        for (axis, (moved, low)) in [(${v}by.x as f64, ${!resize}.left), (${v}by.y as f64, ${!resize}.top)].into_iter().enumerate() {
            let (at, size) = (start[axis], start[axis + 2]);
            let (near, far) = if low { (at + moved, at + size) } else { (at, at + size + moved) };
            if moved != 0.0 {
                next[axis] = near.min(far);
                next[axis + 2] = (far - near).abs().max(1.0);
            }
        }
        // only what changed is written; a missing x or y was 0
        for (at, name) in ${v}names.iter().enumerate().filter(|(at, _)| next[*at] != ${v}now[*at]) {
            let text = format!("{}", next[at]);
            let attrs = &mut ${!doc}.nodes[${v}id].attrs;
            match attrs.iter().position(|(have, _)| have == name) {
                Some(place) => attrs[place].1 = text,
                None => attrs.push((name.to_string(), text)),
            }
        }
    }

EOF
