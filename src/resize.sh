#!/bin/bash

# resize: a drag on a shape's corner or end, each frame (CT/50: the old
# dwDrawUpdate, act.svg@3232039..@b248857).
#
#   input/output:  Resize     Resize, the corner or end pressed
#                             (resize-start.sh)
#   input:         From       Vec2, where the press began, in world units
#   input:         Pos        Vec2, the mouse now, in world units
#   input/output:  History    History, the page's undo history
#   input/output:  Doc        Doc, the page
#   output:        Selection  Selection (declared by the caller)
#   input:         Nums       Vec<Vec<Vec<f64>>>, the page's numbers now (from
#                             attr-nums, over Doc.nodes)
#   output:        Resized    bool (declared here), the shape changed
#   output:        Shaft      Option<(Vec2, Vec2)> (declared here), an arrow's
#                             new tail and tip, for the caller to write its
#                             points with arrow-head.sh
#
# The corner or end follows the mouse by whole world units:
#   a rect      the opposite corner stays, also when this one is dragged past
#               it: x and y are always the smaller corner
#   a line      the other end stays
#   an arrow    the other end stays; nearly straight comes out straight, as
#               when it's drawn (STRAIGHTEN)
#   a circle    the center stays, and the radius changes by how much further
#               from it the mouse is
# A side, a length or a radius is never under 1. It's all worked out from the
# shape as the drag began, so dragging back gives it back. The shape is
# selected. The first change snapshots the page (as history-push.sh does), so
# one drag undoes as one change.

v=$1
# maps
. ${NSMAP}/bind ${v} Resize From Pos History Doc Selection Nums Resized Shaft

cat << EOF

    // the pressed corner or end to the mouse, the rest where it is
    let ${v}id = ${!resize}.id;
    ${!selection} = Selection { ids: vec![${v}id], group: None };
    let ${v}tag = ${!doc}.nodes[${v}id].tag.clone();
    let ${v}names = match ${v}tag.as_str() {
        "line" => ["x1", "y1", "x2", "y2"],
        "circle" => ["cx", "cy", "r", ""],
        _ => ["x", "y", "width", "height"],
    };
    let mut ${v}now = [0.0f64; 4];
    for ((name, _), attr_nums) in ${!doc}.nodes[${v}id].attrs.iter().zip(${!nums}[${v}id].iter()) {
        if ${v}tag == "polyline" && name == "points" && attr_nums.len() >= 4 {
            ${v}now.copy_from_slice(&attr_nums[..4]);
        }
        if let Some(at) = ${v}names.iter().position(|have| have == name) {
            ${v}now[at] = attr_nums.first().copied().unwrap_or(0.0);
        }
    }
    let ${v}by = (${!pos} - ${!from}).round() + Vec2::ZERO;
    let ${!resized} = ${v}by != ${!resize}.by;
    let mut ${!shaft}: Option<(Vec2, Vec2)> = None;
    if ${!resized} {
        // the shape as it was, and one undo snapshot for the whole drag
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
        let moved = [${v}by.x as f64, ${v}by.y as f64];
        let mut next = start;
        if ${v}tag == "rect" {
            for (axis, low) in [(0, ${!resize}.left), (1, ${!resize}.top)] {
                let (at, size, moved) = (start[axis], start[axis + 2], moved[axis]);
                let (near, far) = if low { (at + moved, at + size) } else { (at, at + size + moved) };
                if moved != 0.0 {
                    next[axis] = near.min(far);
                    next[axis + 2] = (far - near).abs().max(1.0);
                }
            }
        } else if ${v}tag == "circle" {
            let center = vec2(start[0] as f32, start[1] as f32);
            let further = (${!from} + ${v}by).distance(center) - ${!from}.distance(center);
            next[2] = (start[2] + further.round() as f64).max(1.0);
        } else {
            // a line's or an arrow's end, and the one that stays
            let (end, other) = if ${!resize}.left { (0, 2) } else { (2, 0) };
            next[end] += moved[0];
            next[end + 1] += moved[1];
            let level = (next[end + 1] - next[other + 1]).abs() < STRAIGHTEN as f64;
            let upright = (next[end] - next[other]).abs() < STRAIGHTEN as f64;
            if ${v}tag == "polyline" && level != upright {
                let axis = if level { 1 } else { 0 };
                next[end + axis] = next[other + axis];
            }
            if next[..2] == next[2..] {
                next[end] += 1.0;
            }
        }
        if ${v}by == Vec2::ZERO
            && let Some(before) = ${!history}.undo.last()
        {
            // dragged back: the shape exactly as it was
            ${!doc}.nodes[${v}id] = before.nodes[${v}id].clone();
        } else if ${v}tag == "polyline" {
            ${!shaft} = Some((vec2(next[0] as f32, next[1] as f32), vec2(next[2] as f32, next[3] as f32)));
        } else {
            // only what changed is written; a missing number was 0
            for (at, name) in ${v}names.iter().enumerate().filter(|(at, _)| next[*at] != ${v}now[*at]) {
                let text = format!("{}", next[at]);
                let attrs = &mut ${!doc}.nodes[${v}id].attrs;
                match attrs.iter().position(|(have, _)| have == name) {
                    Some(place) => attrs[place].1 = text,
                    None => attrs.push((name.to_string(), text)),
                }
            }
        }
    }

EOF
