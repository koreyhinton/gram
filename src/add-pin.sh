#!/bin/bash

# add-pin: a click in rect mode (key 3) places a pin, an object node's small
# square (CT/58, planned in act.svg's v0.3 and never built).
#
#   input:         Press  RectSelect, the press let go this frame
#   input/output:  From   Option<Vec2>, the first corner the press set
#                         (add-rect.sh), dropped: the pin is the whole shape
#   input/output:  Nodes  Vec<Node>, the page's nodes
#
# Appends, at the top level, <rect rx="0" ry="0" x y width height
# stroke="black" fill="transparent" stroke-width="1"/>, PIN_SIZE each way
# around where the press began, x and y rounded to whole numbers.

v=$1
# maps
. ${NSMAP}/bind ${v} Press From Nodes

cat << EOF

    // a pin around the click (+ 0.0 turns a -0 into 0)
    ${!from} = None;
    let ${v}corner = (${!press}.from - Vec2::splat(PIN_SIZE / 2.0)).round() + Vec2::ZERO;
    ${!nodes}.push(Node {
        tag: "rect".to_string(),
        attrs: vec![
            ("rx".to_string(), "0".to_string()),
            ("ry".to_string(), "0".to_string()),
            ("x".to_string(), format!("{}", ${v}corner.x)),
            ("y".to_string(), format!("{}", ${v}corner.y)),
            ("width".to_string(), format!("{}", PIN_SIZE)),
            ("height".to_string(), format!("{}", PIN_SIZE)),
            ("stroke".to_string(), "black".to_string()),
            ("fill".to_string(), "transparent".to_string()),
            ("stroke-width".to_string(), "1".to_string()),
        ],
        text: String::new(),
        bounds: Rect::default(),
        parent: None,
        src: None,
    });

EOF
