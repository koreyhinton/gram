#!/bin/bash

# arrow-head: an arrow's points, from its shaft: where gram builds every
# arrowhead (a drawn arrow's, add-arrow.sh; a resized one's, resize.sh).
#
#   input:         Tail  Vec2, where the shaft starts
#   input:         Tip   Vec2, where it points
#   input/output:  Node  Node, the arrow's <polyline>, with a points attribute
#
# Writes points="tail tip arm1 tip arm2": the shaft, then the head's two arms
# (ARROW_ARM long) each drawn out from the tip and back, rounded to whole
# numbers.

v=$1
# maps
. ${NSMAP}/bind ${v} Tail Tip Node

cat << EOF

    // the head's two arms: each ARROW_ARM back along the shaft, turned 45
    // degrees to either side. The first is the one a downward arrow has on
    // its left. (+ 0.0 turns a -0 into 0)
    let ${v}shaft = ${!tip} - ${!tail};
    let ${v}back = if ${v}shaft.length() == 0.0 { Vec2::ZERO } else { -${v}shaft.normalize() * ARROW_ARM };
    let mut ${v}arms: Vec<Vec2> = vec![];
    for degrees in [-45.0f32, 45.0] {
        let (sin, cos) = degrees.to_radians().sin_cos();
        let turned = vec2(${v}back.x * cos - ${v}back.y * sin, ${v}back.x * sin + ${v}back.y * cos);
        ${v}arms.push((${!tip} + turned).round() + Vec2::ZERO);
    }
    let ${v}points = [${!tail}, ${!tip}, ${v}arms[0], ${!tip}, ${v}arms[1]]
        .iter()
        .map(|point| format!("{} {}", point.x, point.y))
        .collect::<Vec<String>>()
        .join(" ");
    for (_, value) in ${!node}.attrs.iter_mut().filter(|(name, _)| name == "points") {
        *value = ${v}points.clone();
    }

EOF
