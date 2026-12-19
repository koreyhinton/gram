#!/bin/bash

# canvas-update: pan and zoom the canvas from this frame's mouse and keys.
#
#   input/output:  Canvas  Canvas (declared by the caller)
#
# Pan: middle-drag, or Space + left-drag. Zoom: the wheel, keeping the world
# point under the cursor in place. Each notch goes to the next zoom level,
# a power of ZOOM_STEP, so 100% (the SVG's own size) is always one of them;
# a zoom between levels (after a fit) goes to the next level that way.

v=$1
# maps
. ${NSMAP}/bind ${v} Canvas

cat << EOF

    // pan: drag the world along with the mouse
    let ${v}mouse = Vec2::from(mouse_position());
    let ${v}pan_held = is_mouse_button_down(MouseButton::Middle)
        || (is_key_down(KeyCode::Space) && is_mouse_button_down(MouseButton::Left));
    if ${v}pan_held && ${!canvas}.panning {
        ${!canvas}.offset -= (${v}mouse - ${!canvas}.last_mouse) / ${!canvas}.zoom;
    }
    ${!canvas}.panning = ${v}pan_held;
    ${!canvas}.last_mouse = ${v}mouse;

    // zoom a level per wheel notch, anchored at the cursor; the levels are
    // ZOOM_STEP to a whole power, so 1.0 is one, and the small margin keeps
    // a zoom already on a level from rounding onto itself
    let (_, ${v}wheel_y) = mouse_wheel();
    if ${v}wheel_y != 0.0 {
        let ${v}world_before = ${!canvas}.offset + ${v}mouse / ${!canvas}.zoom;
        let ${v}level = ${!canvas}.zoom.ln() / ZOOM_STEP.ln();
        let ${v}next = if ${v}wheel_y > 0.0 {
            (${v}level + 1e-3).floor() + 1.0
        } else {
            (${v}level - 1e-3).ceil() - 1.0
        };
        ${!canvas}.zoom = ZOOM_STEP.powf(${v}next).clamp(ZOOM_MIN, ZOOM_MAX);
        ${!canvas}.offset = ${v}world_before - ${v}mouse / ${!canvas}.zoom;
    }

EOF
