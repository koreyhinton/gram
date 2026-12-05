#!/bin/bash

# map: carry an edit of one node over to the other selected nodes (the old
# web app's smartMap).
#
#   input:         Before  &Node, the edited node before the edit (cacheNd)
#   input:         After   &Node, the edited node after it
#   input:         Others  &[usize], the other selected nodes (indexes in
#                          Nodes)
#   input:         EditNums  Vec<Vec<Vec<f64>>>, Before's and After's numbers
#                          (from attr-nums, over [Before, After])
#   input:         Nums    Vec<Vec<Vec<f64>>>, Nodes' numbers (from attr-nums)
#   input/output:  Nodes   Vec<Node>
#
# Each node sits at an anchor: x, y for a rect or a text; cx, cy for a
# circle; x1, y1 for a line; the first point for a polyline. The edit's change
# of anchor moves each other node (a polyline moves every point, a line both
# ends), and, between shapes that aren't text, its change of stroke-width is
# added to theirs. A line following an edited line takes each end's own
# change instead (the old line -> line rule), so a stretched line stretches
# the other. Any pair among rect, circle, line, polyline and text maps, the
# same kind included; any other node is left alone. Numbers are read as JS
# parseFloat read them (attr-nums.sh) and written as JS wrote them, and only attributes a
# node already has are changed.

v=$1
# maps
. ${NSMAP}/bind ${v} Before After Others EditNums Nums Nodes

cat << EOF

    // where the edited node sat and how wide its stroke was, before and
    // after: (x, y, stroke-width, and a line's x2, y2)
    let mut ${v}spots: Vec<(f64, f64, f64, f64, f64)> = vec![];
    for (node, node_nums) in [${!before}, ${!after}].into_iter().zip(${!edit_nums}.iter()) {
        let (mut x, mut y, mut stroke_w) = (0.0f64, 0.0f64, 0.0f64);
        let (mut x2, mut y2) = (0.0f64, 0.0f64);
        // each kind's anchor attributes
        let (x_name, y_name) = match node.tag.as_str() {
            "circle" => ("cx", "cy"),
            "line" => ("x1", "y1"),
            _ => ("x", "y"),
        };
        for ((name, _), attr_nums) in node.attrs.iter().zip(node_nums.iter()) {
            let num = attr_nums.first().copied().unwrap_or(0.0);
            if name == x_name {
                x = num;
            }
            if name == y_name {
                y = num;
            }
            if name == "stroke-width" {
                stroke_w = num;
            }
            if name == "x2" {
                x2 = num;
            }
            if name == "y2" {
                y2 = num;
            }
            if name == "points" && node.tag == "polyline" {
                x = num;
                y = attr_nums.get(1).copied().unwrap_or(0.0);
            }
        }
        ${v}spots.push((x, y, stroke_w, x2, y2));
    }
    let ${v}dx = ${v}spots[1].0 - ${v}spots[0].0;
    let ${v}dy = ${v}spots[1].1 - ${v}spots[0].1;
    let ${v}dstroke = ${v}spots[1].2 - ${v}spots[0].2;
    let ${v}dx2 = ${v}spots[1].3 - ${v}spots[0].3;
    let ${v}dy2 = ${v}spots[1].4 - ${v}spots[0].4;

    // move each other selected node by the same change
    let ${v}kinds = ["rect", "circle", "line", "polyline", "text"];
    for &id in ${!others}.iter() {
        let dest = &mut ${!nodes}[id];
        let maps = ${v}kinds.contains(&${!after}.tag.as_str()) && ${v}kinds.contains(&dest.tag.as_str());
        // text has no stroke to widen, either way
        let widens = maps && ${!after}.tag != "text" && dest.tag != "text";
        let (x_name, y_name) = match dest.tag.as_str() {
            "circle" => ("cx", "cy"),
            "line" => ("x1", "y1"),
            _ => ("x", "y"),
        };
        let is_polyline = dest.tag == "polyline";
        let is_line = dest.tag == "line";
        // a line moves its far end with its start, or, following a line, by
        // that line's own far-end change
        let line_to_line = ${!after}.tag == "line" && is_line;
        let (far_dx, far_dy) = if line_to_line { (${v}dx2, ${v}dy2) } else { (${v}dx, ${v}dy) };
        for ((name, value), attr_nums) in dest.attrs.iter_mut().zip(${!nums}[id].iter()) {
            let num = attr_nums.first().copied().unwrap_or(0.0);
            if widens && name == "stroke-width" {
                *value = format!("{}", num + ${v}dstroke);
            }
            if maps && !is_polyline && name == x_name {
                *value = format!("{}", num + ${v}dx);
            }
            if maps && !is_polyline && name == y_name {
                *value = format!("{}", num + ${v}dy);
            }
            if maps && is_line && name == "x2" {
                *value = format!("{}", num + far_dx);
            }
            if maps && is_line && name == "y2" {
                *value = format!("{}", num + far_dy);
            }
            if maps && is_polyline && name == "points" {
                let moved: Vec<String> = attr_nums
                    .iter()
                    .enumerate()
                    .map(|(i, part)| {
                        let shift = if i % 2 == 0 { ${v}dx } else { ${v}dy };
                        format!("{}", part + shift)
                    })
                    .collect();
                *value = moved.join(" ");
            }
        }
    }

EOF
