#!/bin/bash

# page-sheet: the page sheet, in world units, as other SVG viewers show it:
# the root's viewBox, else its width and height at (0, 0), else PAGE_W x
# PAGE_H. A viewBox may start below 0 (a drawing in negative space).
#
#   input:   Attrs  &[(String, String)], the <svg> root's attributes
#   output:  Sheet  Rect
#
# viewBox numbers are split by commas or whitespace; width and height may end
# in px. One that's missing, unreadable, a percent or not above 0 is skipped.

v=$1
# maps
. ${NSMAP}/bind ${v} Attrs Sheet

cat << EOF

    // the root's viewBox, width and height, as numbers where they read as one
    let ${v}attr = |name: &str| {
        ${!attrs}.iter().find(|(k, _)| k == name).map(|(_, value)| value.trim().to_string())
    };
    let ${v}length = |name: &str| {
        ${v}attr(name)
            .and_then(|value| value.trim_end_matches("px").trim().parse::<f32>().ok())
            .filter(|n| n.is_finite() && *n > 0.0)
    };
    let ${v}view_box: Option<Rect> = ${v}attr("viewBox").and_then(|value| {
        let nums: Vec<f32> = value
            .split(|c: char| c == ',' || c.is_whitespace())
            .filter(|part| !part.is_empty())
            .filter_map(|part| part.parse::<f32>().ok())
            .collect();
        (nums.len() == 4 && nums.iter().all(|n| n.is_finite()) && nums[2] > 0.0 && nums[3] > 0.0)
            .then(|| Rect::new(nums[0], nums[1], nums[2], nums[3]))
    });
    let ${!sheet}: Rect = ${v}view_box.unwrap_or_else(|| {
        Rect::new(
            0.0,
            0.0,
            ${v}length("width").unwrap_or(PAGE_W),
            ${v}length("height").unwrap_or(PAGE_H),
        )
    });

EOF
