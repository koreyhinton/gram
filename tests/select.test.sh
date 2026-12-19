#!/bin/bash

# Prints the selection and node edit tests as one Rust file (test.sh writes
# it to tests/select.rs). They follow the old web app's first ActSvg
# (devbox@c702432): click to select, the selection colors, a node out as
# XML, the edit back in, and the edit carried over to the other selected
# nodes; then its text nodes (devbox@8c8c666). A node edit round trip runs a
# real editor process (sed -i). Last, the old app's TDD tests on selecting
# and moving (devbox@ed1a227 on): TDD TEST 0, 1, 4 and 9, and from
# devbox@805fd51 its MoveTester (move_by: move the node being edited by
# x and y, check the other moved with it and no number went NaN), which TDD
# TEST 0, 4, 9 and 15-17 use. gram already has the fixes they check.
#
# The interface these tests fix:
#   hit-test.sh    binds Doc, Index, Pos and Hit. Of the shapes whose click
#       box holds the point, edges included: text first, then the first in
#       document order.
#   select.sh      binds Selection and Hit. A click toggles the node; the
#       last selected is the one being edited; empty space changes nothing.
#   node-xml.sh    binds Node and Xml. <tag a="v" .../>, attributes in order;
#       a text node holds its raw text.
#   node-apply.sh  binds Edited and Target. Replaces the tag (and a text's
#       text); updates or adds each attribute; removes none.
#   map.sh         binds Before, After, Others and Nodes. The edited node's
#       change of anchor (rect and text x/y, circle cx/cy, polyline first
#       point) moves each other selected node, for any pair among rect,
#       circle, polyline and text; its stroke-width change is added between
#       shapes that aren't text. From devbox@8faf51d, lines too: a line's
#       anchor is x1, y1, and a line that follows moves whole (both ends); a
#       line following a line takes each end's own change.
#   arrow-delta.sh  binds Events, Shift and Delta: each arrow press moves 1,
#       or 20 with Shift held (act.svg@39009e2).
#   move-start.sh  binds Doc, Index, From, Hit, Selection and Moving: a drag
#       pressed on a node moves the selection (gh-17). Pressed inside a
#       selected node, the selection as it is; on a node with no other shape
#       inside, that node alone; on one with shapes inside, the selection if
#       there is one, else it selects with a rect, as on empty space.
#   rect-select-shows.sh  binds Mode, Grab and Shows: the rect a drag
#       selects with shows in mode 0 for a press that won't move (Grab, the
#       selection move-start.sh gave at the press, is None).
#   resize-start.sh  binds Doc, Pos, Zoom, Hit, Selection and Resize: the
#       rect or circle whose corner, or the line or arrow whose end, is
#       pressed in select mode (CT/50), before a move is considered.
#   resize.sh      binds Resize, From, Pos, History, Doc, Selection, Nums,
#       Resized and Shaft: that corner or end follows the mouse, the opposite
#       one (or a circle's center) stays. An arrow's new Shaft gets its head
#       from arrow-head.sh.
#   move-delta.sh  binds From, Pos, Moved and Delta: the selection follows
#       the mouse from the press by whole world units.

: "${NSMAP:?set NSMAP (see test.sh)}"

cd "$(dirname "${BASH_SOURCE[0]}")/../src" || exit 1

v=mn_
# maps
export ${v}load_Text=svg_text
export ${v}load_Doc=doc
export ${v}load_Error=error
export ${v}nums_Nodes=doc.nodes
export ${v}nums_Nums=nums
export ${v}rects_Nums=nums
export ${v}enums_Nodes=[\&before,\&after]
export ${v}enums_Nums=edit_nums
export ${v}map_EditNums=edit_nums
export ${v}map_Nums=nums
export ${v}nudge_Nums=nums
export ${v}rects_Nodes=doc.nodes
export ${v}index_Doc=doc
export ${v}index_Index=index
export ${v}hit_Doc=doc
export ${v}hit_Index=index
export ${v}hit_Pos=pos
export ${v}hit_Hit=hit
export ${v}sel_Selection=selection
export ${v}sel_Hit=hit
# a drag that selects with a rect
export ${v}rsmove_From=from
export ${v}rsmove_Pos=to
export ${v}rsmove_Zoom=zoom
export ${v}rsmove_Drag=drag
export ${v}rsel_Doc=doc
export ${v}rsel_Index=index
export ${v}rsel_From=from
export ${v}rsel_To=to
export ${v}rsel_Selection=selection
# the press and the release, from screen pixels onto the page (gh-21)
export ${v}pressw_Canvas=canvas
export ${v}pressw_Mouse=press_at
export ${v}pressw_World=from
export ${v}relw_Canvas=canvas
export ${v}relw_Mouse=release_at
export ${v}relw_World=to
export ${v}xml_Node=\(\&doc.nodes[id]\)
export ${v}xml_Xml=xml
export ${v}apply_Edited=\(\&edited.nodes[0]\)
export ${v}apply_Target=doc.nodes[id]
export ${v}map_Before=\(\&before\)
export ${v}map_After=\(\&after\)
export ${v}map_Others=\(\&others\)
export ${v}map_Nodes=doc.nodes
export ${v}line_Nodes=doc.nodes
export ${v}line_Pos=pos
export ${v}line_From=from
export ${v}rect_Pos=pos
export ${v}rect_From=from
export ${v}rect_Nodes=doc.nodes
export ${v}rect_Radius=radius
export ${v}line_Width=width
# the other drawing modes, for the drawing order permutations (TDD 32)
export ${v}arrow_Pos=pos
export ${v}arrow_From=from
export ${v}arrow_Nodes=doc.nodes
export ${v}arrow_Shaft=shaft
export ${v}head_Tail=tail
export ${v}head_Tip=tip
export ${v}head_Node=arrow
export ${v}node_Pos=pos
export ${v}node_Mode=mode
export ${v}node_Nodes=doc.nodes
export ${v}text_Pos=pos
export ${v}text_Nodes=doc.nodes
export ${v}text_Selection=text_selection
export ${v}text_Mode=mode
export ${v}text_Open=text_open
# the arrow keys
export ${v}arrows_Events=events
export ${v}arrows_Shift=false
export ${v}arrows_Delta=delta
# Shift + an arrow (act.svg@39009e2)
export ${v}sarrows_Events=events
export ${v}sarrows_Shift=true
export ${v}sarrows_Delta=delta
export ${v}nudge_History=history
export ${v}nudge_Doc=doc
export ${v}nudge_Selection=selection
export ${v}nudge_Delta=delta
# the edit's XML, read back
export ${v}eload_Text=edit_text
export ${v}eload_Doc=edited
export ${v}eload_Error=edit_error
# the editor
export ${v}open_Editor=editor
export ${v}open_Path=path.as_path\(\)
export ${v}open_Child=child
export ${v}open_Error=open_error
export ${v}poll_Child=child
export ${v}poll_Exited=exited
export ${v}poll_Failed=failed

# a drag in a two-click mode (the drag helper below)
export ${v}dmove_From=drag_press.from
export ${v}dmove_Pos=drag_mouse
export ${v}dmove_Zoom=drag_zoom
export ${v}dmove_Drag=drag_press.drag
export ${v}dend_Press=drag_press
export ${v}dend_From=from
export ${v}dend_Pos=drag_mouse
export ${v}dend_End=drag_end
# a drag in select mode that moves the selection (gh-17, the move_drag
# helper below)
export ${v}mstart_Doc=doc
export ${v}mstart_Index=index
export ${v}mstart_From=from
export ${v}mstart_Hit=hit
export ${v}mstart_Selection=selection
export ${v}mstart_Moving=moving
export ${v}mdelta_From=from
export ${v}mdelta_Pos=to
export ${v}mdelta_Moved=moved
export ${v}mdelta_Delta=delta
export ${v}mnudge_History=history
export ${v}mnudge_Doc=doc
export ${v}mnudge_Selection=selection
export ${v}mnudge_Delta=delta
export ${v}mnudge_Nums=nums
# the move decided at the press, and whether the rect select shows
export ${v}gstart_Doc=doc
export ${v}gstart_Index=index
export ${v}gstart_From=pos
export ${v}gstart_Hit=hit
export ${v}gstart_Selection=grab
export ${v}gstart_Moving=grab_moves
export ${v}shows_Mode=0u8
export ${v}shows_Grab=press_grab
export ${v}shows_Resize=press_corner
# a drag on a shape's corner or end (CT/50, act.svg@3232039)
export ${v}rstart_Doc=doc
export ${v}rstart_Pos=pos
export ${v}rstart_Zoom=zoom
export ${v}rstart_Hit=hit
export ${v}rstart_Selection=selection
export ${v}rstart_Resize=corner
export ${v}resize_Resize=resizing
export ${v}resize_From=from
export ${v}resize_Pos=to
export ${v}resize_History=history
export ${v}resize_Doc=doc
export ${v}resize_Selection=selection
export ${v}resize_Nums=nums
export ${v}resize_Resized=resized
export ${v}resize_Shaft=shaft
export ${v}shows_Shows=shows

# drag <add snippet> <its namespace> <x1> <y1> <x2> <y2>: draws a shape the
# way act.svg@606a68a's issueDrag did (gh-20): the press starts it (the
# snippet's first call), the mouse moves past DRAG_PX, and the release ends
# it there (draw-release.sh, then the snippet again). In a block, so its pos
# doesn't leak; the snippet's From is from, its Pos pos.
drag() {
    cat << DRAG
    {
        let pos = vec2($3, $4);
DRAG
    "$1" "$2"
    cat << DRAG
        let mut drag_press = RectSelect { from: pos, drag: false };
        let drag_mouse = vec2($5, $6);
        let drag_zoom = 1.0f32;
DRAG
    ./rect-select-move.sh ${v}dmove_
    ./draw-release.sh ${v}dend_
    cat << DRAG
        let pos = drag_end.expect("a drag ends the shape where it's let go");
DRAG
    "$1" "$2"
    # a new arrow gets its head, as in main.sh
    if [[ $1 == ./add-arrow.sh ]]; then
        echo "        if let Some((tail, tip)) = shaft && let Some(arrow) = doc.nodes.last_mut() {"
        ./arrow-head.sh ${v}head_
        echo "        }"
    fi
    echo "    }"
}

# move_drag <x1> <y1> <x2> <y2>: a drag in select mode, as main.sh plays it
# (gh-17): move-start.sh decides at the press whether a drag moves the
# selection, unless it's on a shape's corner or end, which resizes it
# (resize-start.sh, resize.sh); a move follows the mouse there in four
# frames (move-delta.sh, nudge.sh), one undo snapshot in all; else the
# release selects with a rect. Needs doc, index, mut selection and mut
# history; leaves moving, and index rebuilt.
move_drag() {
    cat << MOVE
    let (moving, index) = {
        let from = vec2($1, $2);
        let pos = from;
MOVE
    ./hit-test.sh ${v}hit_
    echo "        let zoom = 1.0f32;"
    ./resize-start.sh ${v}rstart_
    ./move-start.sh ${v}mstart_
    cat << MOVE
        let moving = moving && corner.is_none();
        if let Some(mut resizing) = corner {
            for frame in 1..=4 {
                let to = from.lerp(vec2($3, $4), frame as f32 / 4.0);
MOVE
    ./attr-nums.sh ${v}nums_
    ./resize.sh ${v}resize_
    echo "                if let Some((tail, tip)) = shaft {"
    echo "                    let arrow = &mut doc.nodes[resizing.id];"
    ./arrow-head.sh ${v}head_
    echo "                }"
    cat << MOVE
            }
        } else if moving {
            history.nudge = None;
            let mut moved = Vec2::ZERO;
            for frame in 1..=4 {
                let to = from.lerp(vec2($3, $4), frame as f32 / 4.0);
MOVE
    ./move-delta.sh ${v}mdelta_
    cat << MOVE
                if delta != Vec2::ZERO {
MOVE
    ./attr-nums.sh ${v}nums_
    ./nudge.sh ${v}mnudge_
    cat << MOVE
                }
            }
            history.nudge = None;
        } else {
            let to = vec2($3, $4);
MOVE
    ./rect-select.sh ${v}rsel_
    cat << MOVE
        }
MOVE
    ./attr-nums.sh ${v}nums_
    ./mouse-rects.sh ${v}rects_
    ./spatial-index.sh ${v}index_
    cat << MOVE
        (moving, index)
    };
MOVE
}

cat << EOF
// Code generated by tests/select.test.sh. DO NOT EDIT.
#![allow(non_snake_case)]
// the app's models cover more than these tests use
#![allow(dead_code)]
// a test reads only the outputs it checks
#![allow(unused_variables, unused_assignments, unused_mut)]

use macroquad::prelude::*;

EOF

# the app's constants and types
./models.sh

cat << EOF

// the old web app's example drawing (svgEx in devbox@c702432), whose text
// was still commented out
const SVG_EX: &str = r#"<svg version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="750" height="750" viewBox="0,0,750,750">
    <circle cx="375" cy="40" r="10" stroke="black" stroke-width="1"/>
    <polyline points="375 52 375 110 365 100 375 110 385 100" stroke="black" fill="transparent" stroke-width="1"/>
    <rect rx="10" ry="10" x="325" y="112" width="100" height="50" stroke="black" fill="transparent" stroke-width="1"/>
</svg>"#;

fn attr<'a>(node: &'a Node, name: &str) -> &'a str {
    node.attrs.iter().find(|(have, _)| have == name).map(|(_, value)| value.as_str()).unwrap_or("")
}

// ---- hit testing ----

#[test]
fn a_click_finds_the_node_under_it_edges_included() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `

    // the rect's box is 324..426 by 111..163 (padded by its stroke)
    let pos = vec2(324.0, 111.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(2));

    let pos = vec2(323.5, 140.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, None);

    // the circle, from the old app's TDD TEST 0 (378, 41)
    let pos = vec2(378.0, 41.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(0));
}

#[test]
fn a_click_on_a_label_picks_the_label_and_beside_it_the_box() {
    // step 4's svgEx: the labels come after their rect, yet win the click
    let svg_text = r#"<svg><rect x="325" y="112" width="100" height="50" stroke-width="1"/><text x="333" y="134" fill="black">Receive</text><text x="333" y="154" fill="black">Request</text></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `

    // TDD TEST 0's clicks on the two labels
    let pos = vec2(364.0, 129.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(1));
    let pos = vec2(364.0, 151.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(2));

    // TDD TEST 1's click, in the white space right of "Receive": the rect
    let pos = vec2(411.0, 129.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(0));
    // the document keeps its order
    assert_eq!(doc.nodes[0].tag, "rect");
}

#[test]
fn overlapping_boxes_give_the_nearest_edge_then_the_first_in_document_order() {
    // the circle's edge is nearer than the rect's (act.svg@0f89672); two
    // rects with the same box tie, and the first wins
    let svg_text = r#"<svg><rect x="0" y="0" width="100" height="100"/><circle cx="50" cy="50" r="10"/><rect x="200" y="0" width="100" height="100"/><rect x="200" y="0" width="100" height="100"/></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `

    let pos = vec2(50.0, 50.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(1));
    let pos = vec2(250.0, 50.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(2));
}

#[test]
fn a_label_wins_a_tie_with_a_box() {
    // the text's click box (x - 3 to x + 8, y - 17 to y + 4) and the rect's
    // are the same, so their edges tie, and text wins, as the old sorted
    // node array put it first
    let svg_text = r#"<svg><rect x="7" y="13" width="11" height="21"/><text x="10" y="30">a</text></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    assert_eq!(doc.nodes[0].bounds, doc.nodes[1].bounds);

    let pos = vec2(12.0, 20.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(1));
}

#[test]
fn elements_with_no_shape_take_no_clicks() {
    // the g and title have empty boxes at (0, 0)
    let svg_text = r#"<svg><g><rect x="10" y="10" width="5" height="5"/></g><title>t</title></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `

    let pos = vec2(0.0, 0.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, None);

    let pos = vec2(12.0, 12.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(1));
}

// ---- selecting ----

#[test]
fn a_click_selects_and_a_second_click_deselects() {
    let mut selection = Selection::default();

    let hit = Some(0);
    ` ./select.sh ${v}sel_ `
    let hit = Some(2);
    ` ./select.sh ${v}sel_ `
    // the last one selected is the one being edited
    assert_eq!(selection.ids, vec![0, 2]);

    let hit = Some(0);
    ` ./select.sh ${v}sel_ `
    assert_eq!(selection.ids, vec![2]);

    // empty space deselects all (act.svg@ce35ebe)
    let hit: Option<usize> = None;
    ` ./select.sh ${v}sel_ `
    assert_eq!(selection.ids, vec![]);
}

// ---- act.svg@4353b84, @ce35ebe: selecting with a rect ----

// the old web app's example drawing (svgEx in act.svg@ce35ebe)
const RECT_EX: &str = r#"<svg version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="750" height="750" viewBox="0,0,750,750">
    <circle cx="375" cy="39" r="10" fill="black" stroke="black" stroke-width="1"/>
    <polyline points="375 52 375 108 365 98 375 108 385 98" stroke="black" fill="transparent" stroke-width="1"/>
    <rect rx="10" ry="10" x="325" y="112" width="100" height="50" stroke="black" fill="transparent" stroke-width="1"/>
    <text x="333" y="134" fill="black">Receive</text>
    <text x="333" y="154" fill="black">Request</text>
</svg>"#;

// the corners just outside a node's click box
fn around(node: &Node) -> (Vec2, Vec2) {
    let bounds = node.bounds;
    (vec2(bounds.x - 1.0, bounds.y - 1.0), vec2(bounds.x + bounds.w + 1.0, bounds.y + bounds.h + 1.0))
}

// TDD TEST 21 - SELECTS USING RECTANGLE
#[test]
fn tdd_21_a_rect_around_the_action_node_selects_it_and_its_labels() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();

    let (from, to) = around(&doc.nodes[2]);
    ` ./rect-select.sh ${v}rsel_ `

    // the rect and its two texts; the first text is the one Enter edits
    assert_eq!(selection.ids, vec![2, 4, 3]);
}

// TDD TEST 24 - BG-CLICK CANCELS SELECTION
#[test]
fn tdd_24_a_click_on_the_background_cancels_the_selection() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let (from, to) = around(&doc.nodes[2]);
    ` ./rect-select.sh ${v}rsel_ `
    assert_eq!(selection.ids.len(), 3);

    let pos = vec2(10.0, 10.0);
    ` ./hit-test.sh ${v}hit_ `
    ` ./select.sh ${v}sel_ `

    assert_eq!(selection, Selection::default());
}

// TDD TEST 25 - RECTANGULAR SELECTION WORKS IN SWIMLANE
#[test]
fn tdd_25_a_rect_inside_a_swimlane_leaves_the_swimlane_out() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let radius = "10";
    `drag ./add-rect.sh ${v}rect_ 1.0 1.0 749.0 749.0`
    // TDDTEST25 FIX: the drag reaches the page's bottom right
    assert_eq!(&doc.nodes.last().unwrap().attrs[4..6], &[("width".to_string(), "748".to_string()), ("height".to_string(), "748".to_string())]);
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();

    let (from, to) = around(&doc.nodes[2]);
    ` ./rect-select.sh ${v}rsel_ `

    assert_eq!(selection.ids, vec![2, 4, 3]);
}

// TDD TEST 26 - SWIMLANE CLICK SELECTS SWIMLANE: a press that doesn't move is
// a click, not a rect
#[test]
fn tdd_26_a_click_on_a_swimlane_selects_the_swimlane() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let radius = "10";
    for click in [(1.0, 1.0), (749.0, 749.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-rect.sh ${v}rect_ `
    }
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();

    let (from, to) = (vec2(1.0, 1.0), vec2(1.0, 1.0));
    let zoom = 1.0f32;
    let mut drag = false;
    ` ./rect-select-move.sh ${v}rsmove_ `
    assert!(!drag);
    let pos = from;
    ` ./hit-test.sh ${v}hit_ `
    ` ./select.sh ${v}sel_ `

    assert_eq!(selection.ids, vec![5]);
}

#[test]
fn a_press_is_a_drag_once_it_moves_far_enough_on_screen() {
    let from = vec2(100.0, 100.0);
    let mut drag = false;

    // a shaky click
    let (to, zoom) = (vec2(103.0, 102.0), 1.0f32);
    ` ./rect-select-move.sh ${v}rsmove_ `
    assert!(!drag);
    // the same move is twice as far on screen at 200%
    let zoom = 2.0f32;
    ` ./rect-select-move.sh ${v}rsmove_ `
    assert!(drag);
    // coming back doesn't make it a click again
    let to = from;
    ` ./rect-select-move.sh ${v}rsmove_ `
    assert!(drag);
}

#[test]
fn a_rect_can_be_dragged_from_any_corner() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let (min, max) = around(&doc.nodes[2]);

    for (from, to) in [(max, min), (vec2(min.x, max.y), vec2(max.x, min.y))] {
        let mut selection = Selection::default();
        ` ./rect-select.sh ${v}rsel_ `
        assert_eq!(selection.ids, vec![2, 4, 3]);
    }
}

#[test]
fn a_rect_leaves_out_a_node_it_only_partly_covers_or_just_touches() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let (min, max) = around(&doc.nodes[2]);

    // through the rect's right side: its labels only
    let mut selection = Selection::default();
    let (from, to) = (min, vec2(max.x - 10.0, max.y));
    ` ./rect-select.sh ${v}rsel_ `
    assert_eq!(selection.ids, vec![4, 3]);

    // exactly on the rect's box: not strictly inside
    let mut selection = Selection::default();
    let (from, to) = (min + Vec2::ONE, max - Vec2::ONE);
    ` ./rect-select.sh ${v}rsel_ `
    assert_eq!(selection.ids, vec![4, 3]);
}

#[test]
fn the_node_a_rect_edits_is_never_a_line_when_a_shape_is_inside() {
    let svg_text = r#"<svg><line x1="10" y1="10" x2="20" y2="10"/><circle cx="50" cy="50" r="5"/><polyline points="60 60 70 70"/></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();

    let (from, to) = (vec2(0.0, 0.0), vec2(100.0, 100.0));
    ` ./rect-select.sh ${v}rsel_ `

    assert_eq!(selection.ids, vec![0, 2, 1]);
}

#[test]
fn a_rect_dragged_with_nodes_selected_deselects_them() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection { ids: vec![0], group: None };

    let (from, to) = around(&doc.nodes[2]);
    ` ./rect-select.sh ${v}rsel_ `

    assert_eq!(selection.ids, vec![]);
}

// ---- a node out as XML, and back in ----

#[test]
fn a_node_is_written_with_its_attributes_in_order() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    let id = 2;

    ` ./node-xml.sh ${v}xml_ `

    assert_eq!(
        xml,
        r#"<rect rx="10" ry="10" x="325" y="112" width="100" height="50" stroke="black" fill="transparent" stroke-width="1"/>"#
    );
}

#[test]
fn a_text_node_is_written_with_its_raw_text() {
    let svg_text = r#"<svg><text x="333" y="134" fill="black">A &amp; B</text></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let id = 0;

    ` ./node-xml.sh ${v}xml_ `

    assert_eq!(xml, r#"<text x="333" y="134" fill="black">A &amp; B</text>"#);
}

#[test]
fn a_text_edit_takes_the_new_text() {
    let svg_text = r#"<svg><text x="333" y="134">Receive</text></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let id = 0;
    let edit_text = r#"<svg><text x="333" y="134">Send &lt;all&gt;</text></svg>"#;
    ` ./svg-load.sh ${v}eload_ `

    ` ./node-apply.sh ${v}apply_ `

    assert_eq!(doc.nodes[0].text, "Send &lt;all&gt;");
}

#[test]
fn an_edit_updates_and_adds_attributes_but_never_removes_one() {
    let svg_text = r#"<svg><rect x="1" y="2" data-keep="yes" stroke="black"/></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let id = 0;
    // the edit drops data-keep, changes x and adds fill
    let edit_text = r#"<svg><circle x="9" stroke="black" fill="red"/></svg>"#;
    ` ./svg-load.sh ${v}eload_ `

    ` ./node-apply.sh ${v}apply_ `

    assert_eq!(doc.nodes[0].tag, "circle");
    assert_eq!(
        doc.nodes[0].attrs,
        vec![
            ("x".to_string(), "9".to_string()),
            ("y".to_string(), "2".to_string()),
            ("data-keep".to_string(), "yes".to_string()),
            ("stroke".to_string(), "black".to_string()),
            ("fill".to_string(), "red".to_string()),
        ]
    );
}

// ---- carrying an edit over ----

#[test]
fn an_edit_moves_the_other_selected_nodes_of_other_kinds() {
    // a rect, a circle and a polyline; each in turn is the edited node,
    // moved by (-300, 20) with its stroke 2 wider
    let shapes = [
        (r#"<rect x="325" y="112" stroke-width="1"/>"#, r#"<rect x="25" y="132" stroke-width="3"/>"#),
        (r#"<circle cx="375" cy="40" stroke-width="1"/>"#, r#"<circle cx="75" cy="60" stroke-width="3"/>"#),
        (
            r#"<polyline points="375 52 375 110" stroke-width="1"/>"#,
            r#"<polyline points="75 72 75 130" stroke-width="3"/>"#,
        ),
    ];
    for (edited_i, (old, new)) in shapes.iter().enumerate() {
        let svg_text = format!("<svg>{}{}{}</svg>", shapes[0].0, shapes[1].0, shapes[2].0);
        ` ./svg-load.sh ${v}load_ `
        let before = doc.nodes[edited_i].clone();
        let edit_text = format!("<svg>{}</svg>", new);
        ` ./svg-load.sh ${v}eload_ `
        let after = edited.nodes[0].clone();
        doc.nodes[edited_i] = after.clone();
        let others: Vec<usize> = (0..3).filter(|i| *i != edited_i).collect();

        ` ./attr-nums.sh ${v}enums_ `
        ` ./attr-nums.sh ${v}nums_ `
        ` ./map.sh ${v}map_ `

        let rect = &doc.nodes[0];
        let circle = &doc.nodes[1];
        let polyline = &doc.nodes[2];
        assert_eq!((attr(rect, "x"), attr(rect, "y")), ("25", "132"), "edited {}", edited_i);
        assert_eq!((attr(circle, "cx"), attr(circle, "cy")), ("75", "60"), "edited {}", edited_i);
        assert_eq!(attr(polyline, "points"), "75 72 75 130", "edited {}", edited_i);
        for node in &doc.nodes {
            assert_eq!(attr(node, "stroke-width"), "3", "edited {}: {:?}", edited_i, node);
        }
    }
}

#[test]
fn nodes_of_the_same_kind_follow() {
    // step 4's rect->rect, circle->circle and polyline->polyline, with the
    // stroke-width change (written as act.svg's node-map.js has them)
    let pairs = [
        (r#"<rect x="10" y="10" stroke-width="1"/>"#, r#"<rect x="20" y="15" stroke-width="2"/>"#, r#"<rect x="50" y="50" stroke-width="1"/>"#),
        (r#"<circle cx="10" cy="10" stroke-width="1"/>"#, r#"<circle cx="20" cy="15" stroke-width="2"/>"#, r#"<circle cx="50" cy="50" stroke-width="1"/>"#),
        (r#"<polyline points="10 10 20 20" stroke-width="1"/>"#, r#"<polyline points="20 15 30 25" stroke-width="2"/>"#, r#"<polyline points="50 50 60 60" stroke-width="1"/>"#),
    ];
    for (old, new, other) in pairs {
        let svg_text = format!("<svg>{}{}</svg>", old, other);
        ` ./svg-load.sh ${v}load_ `
        let before = doc.nodes[0].clone();
        let edit_text = format!("<svg>{}</svg>", new);
        ` ./svg-load.sh ${v}eload_ `
        let after = edited.nodes[0].clone();
        doc.nodes[0] = after.clone();
        let others = vec![1usize];

        ` ./attr-nums.sh ${v}enums_ `
        ` ./attr-nums.sh ${v}nums_ `
        ` ./map.sh ${v}map_ `

        let moved = &doc.nodes[1];
        match moved.tag.as_str() {
            "rect" => assert_eq!((attr(moved, "x"), attr(moved, "y")), ("60", "55")),
            "circle" => assert_eq!((attr(moved, "cx"), attr(moved, "cy")), ("60", "55")),
            // both axes: the old polyline->polyline moved y by the x change
            _ => assert_eq!(attr(moved, "points"), "60 55 70 65"),
        }
        assert_eq!(attr(moved, "stroke-width"), "2", "{}", moved.tag);
    }
}

#[test]
fn text_follows_shapes_and_shapes_follow_text_without_their_stroke() {
    // a rect edit moves its label (the old rect->text wrote to points, which
    // a text doesn't have; step 5's TDD TEST 0 fixes it); a label edit moves
    // the rect, polyline and circle, but no stroke changes either way
    let svg_text = r#"<svg><text x="333" y="134" stroke-width="1">Receive</text><rect x="325" y="112" stroke-width="1"/><polyline points="375 52 375 110" stroke-width="1"/><circle cx="375" cy="40" stroke-width="1"/><text x="333" y="154">Request</text></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let before = doc.nodes[1].clone();
    let edit_text = r#"<svg><rect x="25" y="112" stroke-width="3"/></svg>"#;
    ` ./svg-load.sh ${v}eload_ `
    let after = edited.nodes[0].clone();
    doc.nodes[1] = after.clone();
    let others = vec![0usize, 4];
    ` ./attr-nums.sh ${v}enums_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./map.sh ${v}map_ `
    assert_eq!((attr(&doc.nodes[0], "x"), attr(&doc.nodes[0], "y")), ("33", "134"));
    assert_eq!(attr(&doc.nodes[4], "x"), "33");
    // the rect's stroke went 1 -> 3, but a text takes none of that
    assert_eq!(attr(&doc.nodes[0], "stroke-width"), "1");

    let before = doc.nodes[0].clone();
    let edit_text = r#"<svg><text x="43" y="144">Receive</text></svg>"#;
    ` ./svg-load.sh ${v}eload_ `
    let after = edited.nodes[0].clone();
    doc.nodes[0] = after.clone();
    let others = vec![1usize, 2, 3];
    ` ./attr-nums.sh ${v}enums_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./map.sh ${v}map_ `
    assert_eq!((attr(&doc.nodes[1], "x"), attr(&doc.nodes[1], "y")), ("35", "122"));
    assert_eq!(attr(&doc.nodes[2], "points"), "385 62 385 120");
    assert_eq!((attr(&doc.nodes[3], "cx"), attr(&doc.nodes[3], "cy")), ("385", "50"));
    // the rect kept the width its own edit gave it; the others kept theirs
    assert_eq!(attr(&doc.nodes[1], "stroke-width"), "3");
    assert_eq!(attr(&doc.nodes[2], "stroke-width"), "1");
}

#[test]
fn numbers_are_written_back_as_js_wrote_them() {
    // parseFloat reads "10px" as 10; the sum is written as a plain number
    let svg_text = r#"<svg><circle cx="5" cy="5"/><rect x="10px" y="0.1"/></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let before = doc.nodes[0].clone();
    let edit_text = r#"<svg><circle cx="6.5" cy="5.2"/></svg>"#;
    ` ./svg-load.sh ${v}eload_ `
    let after = edited.nodes[0].clone();
    doc.nodes[0] = after.clone();
    let others = vec![1usize];

    ` ./attr-nums.sh ${v}enums_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./map.sh ${v}map_ `

    assert_eq!(attr(&doc.nodes[1], "x"), "11.5");
    // 0.1 + 0.2 as JS (and Rust's shortest form) writes it
    assert_eq!(attr(&doc.nodes[1], "y"), format!("{}", 0.1f64 + (5.2f64 - 5.0)));
}

// ---- the whole node edit, with sed as the editor ----

#[test]
fn a_node_edit_round_trip_moves_the_selection_together() {
    // the old TDD TEST 0's clicks, less the text it didn't have yet
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    for click in [(378.0, 41.0), (376.0, 92.0), (412.0, 113.0)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert_eq!(selection.ids, vec![0, 1, 2]);

    // the edited node (the rect, last selected) out to the editor
    let id = *selection.ids.last().unwrap();
    ` ./node-xml.sh ${v}xml_ `
    let dir = std::env::temp_dir().join(format!("gram-test-{}-node-edit", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let path = dir.join("node.xml");
    std::fs::write(&path, &xml).unwrap();
    let editor = "sed -i s/325/25/";
    ` ./editor-open.sh ${v}open_ `
    let mut polls = 0;
    let mut seen_exit = false;
    while !seen_exit && polls < 500 {
        ` ./editor-poll.sh ${v}poll_ `
        seen_exit = exited;
        if !seen_exit {
            std::thread::sleep(std::time::Duration::from_millis(10));
        }
        polls += 1;
    }
    assert!(seen_exit);

    // back in: one element, applied, then carried over
    let edit_text = format!("<svg>{}</svg>", std::fs::read_to_string(&path).unwrap());
    ` ./svg-load.sh ${v}eload_ `
    assert_eq!(edit_error, None);
    assert_eq!(edited.nodes.len(), 1);
    let before = doc.nodes[id].clone();
    ` ./node-apply.sh ${v}apply_ `
    let after = doc.nodes[id].clone();
    let others: Vec<usize> = selection.ids[..selection.ids.len() - 1].to_vec();
    ` ./attr-nums.sh ${v}enums_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./map.sh ${v}map_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `

    assert_eq!(attr(&doc.nodes[2], "x"), "25");
    assert_eq!(attr(&doc.nodes[0], "cx"), "75");
    assert_eq!(attr(&doc.nodes[1], "points"), "75 52 75 110 65 100 75 110 85 100");
    // the rect's click box moved with it
    assert_eq!(doc.nodes[2].bounds.x, 24.0);
}

// ---- the old app's TDD tests (devbox@ed1a227) ----

// svgEx at devbox@ed1a227, with its labels
const SVG_EX_5: &str = r#"<svg version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="750" height="750" viewBox="0,0,750,750">
    <circle cx="375" cy="40" r="10" stroke="black" stroke-width="1"/>
    <polyline points="375 52 375 110 365 100 375 110 385 100" stroke="black" fill="transparent" stroke-width="1"/>
    <rect rx="10" ry="10" x="325" y="112" width="100" height="50" stroke="black" fill="transparent" stroke-width="1"/>
    <text x="333" y="134" fill="black">Receive</text>
    <text x="333" y="154" fill="black">Request</text>
</svg>"#;

// svgEx at devbox@805fd51: the circle filled, its cy 40 -> 39 (TDDTEST0 FIX)
const SVG_EX_8: &str = r#"<svg version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="750" height="750" viewBox="0,0,750,750">
    <circle cx="375" cy="39" r="10" fill="black" stroke="black" stroke-width="1"/>
    <polyline points="375 52 375 110 365 100 375 110 385 100" stroke="black" fill="transparent" stroke-width="1"/>
    <rect rx="10" ry="10" x="325" y="112" width="100" height="50" stroke="black" fill="transparent" stroke-width="1"/>
    <text x="333" y="134" fill="black">Receive</text>
    <text x="333" y="154" fill="black">Request</text>
</svg>"#;

// svgEx at devbox@8a8a291: the arrow 2 shorter, its head at 108
const SVG_EX_9: &str = r#"<svg version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="750" height="750" viewBox="0,0,750,750">
    <circle cx="375" cy="39" r="10" fill="black" stroke="black" stroke-width="1"/>
    <polyline points="375 52 375 108 365 98 375 108 385 98" stroke="black" fill="transparent" stroke-width="1"/>
    <rect rx="10" ry="10" x="325" y="112" width="100" height="50" stroke="black" fill="transparent" stroke-width="1"/>
    <text x="333" y="134" fill="black">Receive</text>
    <text x="333" y="154" fill="black">Request</text>
</svg>"#;

// ---- the old MoveTester (ActSvgTddMove.js, devbox@805fd51) ----

// the attributes a move edits, x then y: a line's both ends
fn move_names(tag: &str) -> &'static [&'static str] {
    match tag {
        "circle" => &["cx", "cy"],
        "line" => &["x1", "y1", "x2", "y2"],
        _ => &["x", "y"],
    }
}

// a node's coordinates, x then y: every point of a polyline
fn coords(node: &Node) -> Vec<f64> {
    let read = |value: &str| value.parse::<f64>().unwrap_or(f64::NAN);
    if node.tag == "polyline" {
        attr(node, "points").split_whitespace().map(read).collect()
    } else {
        move_names(&node.tag).iter().map(|name| read(attr(node, name))).collect()
    }
}

fn shifted(coords: &[f64], dx: f64, dy: f64) -> Vec<f64> {
    coords.iter().enumerate().map(|(i, c)| c + if i % 2 == 0 { dx } else { dy }).collect()
}

// MoveTester.moveBy then .test: edit the node being edited (the last
// selected) by (dx, dy), as the old test edited its textarea, apply it and
// map it onto the rest of the selection; then deselect all and rebuild the
// click boxes, as the app does. The mover and the movee both moved by
// (dx, dy), and no node holds a number that isn't one.
fn move_by(doc: &mut Doc, selection: &mut Selection, movee: usize, dx: f32, dy: f32) {
    let (dx, dy) = (dx as f64, dy as f64);
    let id = *selection.ids.last().unwrap();
    let (mover_was, movee_was) = (coords(&doc.nodes[id]), coords(&doc.nodes[movee]));
    ` ./node-xml.sh ${v}xml_ `
    let mut edit_text = xml.clone();
    for (i, name) in move_names(&doc.nodes[id].tag).iter().enumerate() {
        let (old, new) = (mover_was[i], shifted(&mover_was, dx, dy)[i]);
        edit_text = edit_text.replacen(&format!(r#" {}="{}""#, name, old), &format!(r#" {}="{}""#, name, new), 1);
    }
    // a polyline moves every point (act.svg@8fcef75's MoveTester)
    if doc.nodes[id].tag == "polyline" {
        let join = |points: &[f64]| points.iter().map(|c| c.to_string()).collect::<Vec<_>>().join(" ");
        let (old, new) = (join(&mover_was), join(&shifted(&mover_was, dx, dy)));
        edit_text = edit_text.replacen(&format!(r#"points="{}""#, old), &format!(r#"points="{}""#, new), 1);
    }
    let edit_text = format!("<svg>{}</svg>", edit_text);
    ` ./svg-load.sh ${v}eload_ `
    let before = doc.nodes[id].clone();
    ` ./node-apply.sh ${v}apply_ `
    let after = doc.nodes[id].clone();
    let others: Vec<usize> = selection.ids[..selection.ids.len() - 1].to_vec();
    ` ./attr-nums.sh ${v}enums_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./map.sh ${v}map_ `
    *selection = Selection::default();
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `

    assert_eq!(coords(&doc.nodes[id]), shifted(&mover_was, dx, dy), "the mover moved");
    assert_eq!(coords(&doc.nodes[movee]), shifted(&movee_was, dx, dy), "the movee moved with it");
    for node in doc.nodes.iter() {
        for (name, value) in node.attrs.iter() {
            for bad in ["NaN", "inf", "undefined", "null"] {
                assert!(!value.contains(bad), "{} {}=\"{}\"", node.tag, name, value);
            }
        }
    }
}

// TDD TEST 0 - RECT MOVE X,Y SHOULD MOVE SUBSELECTED TEXT
#[test]
fn tdd_00_rect_move_x_y_moves_the_selected_text() {
    let svg_text = SVG_EX_8;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    // circle, polyline, both labels, then the rect (the one being edited)
    for click in [(378.0, 41.0), (376.0, 92.0), (364.0, 129.0), (364.0, 151.0), (412.0, 113.0)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert_eq!(selection.ids, vec![0, 1, 3, 4, 2]);

    move_by(&mut doc, &mut selection, 3, -300.0, 1.0);
    let id = 3;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<text x="33" y="135" fill="black">Receive</text>"#);
}

// TDD TEST 1 - CLICK WHITESPACE BEYOND TEXT SHOULD SELECT SURROUNDING RECT
#[test]
fn tdd_01_a_click_beyond_a_label_selects_the_rect_around_it() {
    let svg_text = SVG_EX_5;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();

    let pos = vec2(411.0, 129.0);
    ` ./hit-test.sh ${v}hit_ `
    ` ./select.sh ${v}sel_ `

    // the rect is the one being edited (EDIT_COLOR), not the label
    assert_eq!(selection.ids.last(), Some(&2));
    assert_eq!(selection.ids, vec![2]);
}

#[test]
fn an_edit_that_isnt_one_element_is_refused() {
    let edit_text = r#"<svg><rect x="1"/><rect x="2"/></svg>"#;
    ` ./svg-load.sh ${v}eload_ `
    assert_eq!(edited.nodes.len(), 2);

    let edit_text = r#"<svg><rect x="1"</svg>"#;
    ` ./svg-load.sh ${v}eload_ `
    let edit_error = edit_error.unwrap_or_default();
    assert!(edit_error.starts_with("invalid attribute in <rect>"), "{:?}", edit_error);
}

// ---- lines in the map (devbox@8faf51d) ----

// TDD TEST 4 - MODE 0 CAN MOVE LINE SUBSELECTION
#[test]
fn tdd_04_mode_0_can_move_a_line_subselection() {
    let (y_start, y_move) = (164.0, -33.0);
    let svg_text = SVG_EX_8;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    `drag ./add-line.sh ${v}line_ 250.0 y_start 500.0 y_start`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    // the line (to follow), then the rect (edited)
    for click in [(270.0, y_start), (325.0, 112.0)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert_eq!(selection.ids, vec![5, 2]);

    move_by(&mut doc, &mut selection, 5, 3.0, y_move);
    assert_eq!(attr(&doc.nodes[5], "y1"), (y_start + y_move).to_string());
    assert_eq!(attr(&doc.nodes[5], "y2"), (y_start + y_move).to_string());
}

#[test]
fn lines_follow_the_other_kinds_and_the_other_kinds_follow_lines() {
    // each kind edited, moved by (5, 20) with its stroke 2 wider; the line
    // with it moves whole, and widens unless the edit was a text
    let line = r#"<line x1="10" y1="10" x2="60" y2="40" stroke-width="1"/>"#;
    let shapes = [
        (r#"<rect x="325" y="112" stroke-width="1"/>"#, r#"<rect x="330" y="132" stroke-width="3"/>"#),
        (r#"<circle cx="375" cy="40" stroke-width="1"/>"#, r#"<circle cx="380" cy="60" stroke-width="3"/>"#),
        (r#"<polyline points="375 52 375 110" stroke-width="1"/>"#, r#"<polyline points="380 72 380 130" stroke-width="3"/>"#),
        (r#"<text x="333" y="134" stroke-width="1">a</text>"#, r#"<text x="338" y="154" stroke-width="3">a</text>"#),
    ];
    for (old, new) in shapes {
        let svg_text = format!("<svg>{}{}</svg>", old, line);
        ` ./svg-load.sh ${v}load_ `
        let before = doc.nodes[0].clone();
        let edit_text = format!("<svg>{}</svg>", new);
        ` ./svg-load.sh ${v}eload_ `
        let after = edited.nodes[0].clone();
        doc.nodes[0] = after.clone();
        let others = vec![1usize];

        ` ./attr-nums.sh ${v}enums_ `
        ` ./attr-nums.sh ${v}nums_ `
        ` ./map.sh ${v}map_ `

        let moved = &doc.nodes[1];
        let ends = (attr(moved, "x1"), attr(moved, "y1"), attr(moved, "x2"), attr(moved, "y2"));
        assert_eq!(ends, ("15", "30", "65", "60"), "{}", before.tag);
        let width = if before.tag == "text" { "1" } else { "3" };
        assert_eq!(attr(moved, "stroke-width"), width, "{}", before.tag);
    }

    // a line edited, its start moved by (5, 20): each kind follows its start
    for (old, _) in shapes {
        let svg_text = format!("<svg>{}{}</svg>", line, old);
        ` ./svg-load.sh ${v}load_ `
        let before = doc.nodes[0].clone();
        let edit_text = r#"<svg><line x1="15" y1="30" x2="65" y2="60" stroke-width="3"/></svg>"#;
        ` ./svg-load.sh ${v}eload_ `
        let after = edited.nodes[0].clone();
        doc.nodes[0] = after.clone();
        let others = vec![1usize];

        ` ./attr-nums.sh ${v}enums_ `
        ` ./attr-nums.sh ${v}nums_ `
        ` ./map.sh ${v}map_ `

        let moved = &doc.nodes[1];
        match moved.tag.as_str() {
            "rect" => assert_eq!((attr(moved, "x"), attr(moved, "y")), ("330", "132")),
            "text" => assert_eq!((attr(moved, "x"), attr(moved, "y")), ("338", "154")),
            "circle" => assert_eq!((attr(moved, "cx"), attr(moved, "cy")), ("380", "60")),
            _ => assert_eq!(attr(moved, "points"), "380 72 380 130"),
        }
        let width = if moved.tag == "text" { "1" } else { "3" };
        assert_eq!(attr(moved, "stroke-width"), width, "{}", moved.tag);
    }
}

#[test]
fn a_line_follows_a_line_end_by_end() {
    // the old line -> line rule: each end takes the edited line's change at
    // that end, so a stretched line stretches the other the same way
    let svg_text = r#"<svg><line x1="10" y1="10" x2="60" y2="10" stroke-width="1"/><line x1="100" y1="100" x2="150" y2="100" stroke-width="1"/></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let before = doc.nodes[0].clone();
    let edit_text = r#"<svg><line x1="10" y1="10" x2="80" y2="25" stroke-width="1"/></svg>"#;
    ` ./svg-load.sh ${v}eload_ `
    let after = edited.nodes[0].clone();
    doc.nodes[0] = after.clone();
    let others = vec![1usize];

    ` ./attr-nums.sh ${v}enums_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./map.sh ${v}map_ `

    let moved = &doc.nodes[1];
    let ends = (attr(moved, "x1"), attr(moved, "y1"), attr(moved, "x2"), attr(moved, "y2"));
    assert_eq!(ends, ("100", "100", "170", "115"));
}


// ---- devbox@01c476e ----

// TDD TEST 9 - RECT MOVE X,Y SHOULD MOVE SUBSELECTED RECT
#[test]
fn tdd_09_rect_move_x_y_moves_a_selected_rect() {
    let (rect1_x, rect2_x, mv_x) = (325.0, 30.0, 44.0);
    let svg_text = SVG_EX_8;
    ` ./svg-load.sh ${v}load_ `
    // a rounded rect, drawn in mode 4
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "10");
    for click in [(rect2_x, 30.0), (90.0, 90.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-rect.sh ${v}rect_ `
    }
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    for click in [(rect1_x, 112.0), (rect2_x, 30.0)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert_eq!(selection.ids, vec![2, 5]);

    // the rounded rect by (44, 11)
    move_by(&mut doc, &mut selection, 2, mv_x, 11.0);
    assert_eq!(attr(&doc.nodes[2], "x"), (rect1_x + mv_x).to_string());
    assert_eq!(attr(&doc.nodes[2], "y"), "123");
}

// ---- circle <-> line, a rect moved twice (devbox@805fd51, @8a8a291) ----

// TDD TEST 15 - CIRC MOVE X,Y SHOULD MOVE SUBSELECTED LINE
// WITHOUT UNDEFINED ATTRIBUTES
#[test]
fn tdd_15_circle_move_x_y_moves_a_selected_line() {
    let (line_x, mv_x) = (30.0, 44.0);
    let svg_text = SVG_EX_8;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    `drag ./add-line.sh ${v}line_ line_x 30.0 line_x 90.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    // the line, then the initial node (edited)
    for click in [(line_x, 45.0), (375.0, 40.0)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert_eq!(selection.ids, vec![5, 0]);

    move_by(&mut doc, &mut selection, 5, mv_x, -11.0);
    assert_eq!(attr(&doc.nodes[5], "x1"), (line_x + mv_x).to_string());
    assert_eq!(attr(&doc.nodes[5], "y2"), "79");
}

// TDD TEST 16 - LINE MOVE X,Y SHOULD MOVE SUBSELECTED CIRC
// WITHOUT UNDEFINED ATTRIBUTES
#[test]
fn tdd_16_line_move_x_y_moves_a_selected_circle() {
    let (c_x, line_x, mv_x) = (375.0, 33.0, 44.0);
    let svg_text = SVG_EX_8;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    `drag ./add-line.sh ${v}line_ line_x 30.0 line_x 90.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    // the initial node, then the line (edited)
    for click in [(c_x, 40.0), (line_x, 45.0)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert_eq!(selection.ids, vec![0, 5]);

    // the old test moved it by lineX + mvX
    move_by(&mut doc, &mut selection, 0, line_x + mv_x, -13.0);
    assert_eq!(attr(&doc.nodes[0], "cx"), (c_x + line_x + mv_x).to_string());
    assert_eq!(attr(&doc.nodes[0], "cy"), "26");
}

// TDD TEST 17 - RECT MOVE X,Y TWICE SHOULD MOVE SUBSELECTED ARROW
// WITHOUT ARROW DISAPPEARING
#[test]
fn tdd_17_rect_move_x_y_twice_moves_a_selected_arrow() {
    let svg_text = SVG_EX_9;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    // the arrow, then the rect (edited)
    for click in [(375.0, 52.0), (325.0, 112.0)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert_eq!(selection.ids, vec![1, 2]);
    move_by(&mut doc, &mut selection, 1, 500.0 - 325.0, 500.0 - 112.0);
    assert_eq!(attr(&doc.nodes[1], "points"), "550 440 550 496 540 486 550 496 560 486");

    // the click boxes moved too: the arrow's old spot is empty now
    ` ./spatial-index.sh ${v}index_ `
    let pos = vec2(375.0, 80.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, None);

    // the arrow and the rect where they are now, and again
    for click in [(375.0 + (500.0 - 325.0), 52.0 + (500.0 - 112.0)), (500.0, 500.0)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert_eq!(selection.ids, vec![1, 2]);
    move_by(&mut doc, &mut selection, 1, 400.0 - 500.0, 400.0 - 500.0);
    assert_eq!(attr(&doc.nodes[1], "points"), "450 340 450 396 440 386 450 396 460 386");
}


// ---- arrow-key moves (devbox@11b5deb) ----

// this frame's raw key events: each key pressed, then the same key's
// repeats (held), as miniquad sends them
fn key_downs(keys: &[(KeyCode, bool)]) -> Vec<KeyEvent> {
    keys.iter().map(|&(key, repeat)| KeyEvent::Down { key, repeat }).collect()
}

// TDD TEST 18 - SELECTIONS MOVE BY ARROW KEYS
#[test]
fn tdd_18_selections_move_by_arrow_keys() {
    let svg_text = SVG_EX_9;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    // circle, polyline, both labels, then the rect (selected last)
    for click in [(378.0, 41.0), (376.0, 92.0), (364.0, 129.0), (364.0, 151.0), (412.0, 113.0)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    let (rect_was, text_was) = (coords(&doc.nodes[2]), coords(&doc.nodes[3]));
    let mut history = History::default();

    // left, then up (the old final Enter applied the move; gram's moves are
    // live, and Enter stays the editor)
    for key in [KeyCode::Left, KeyCode::Up] {
        let events = key_downs(&[(key, false)]);
        let mut delta = Vec2::ZERO;
        ` ./arrow-delta.sh ${v}arrows_ `
        ` ./attr-nums.sh ${v}nums_ `
        ` ./nudge.sh ${v}nudge_ `
    }

    assert_eq!(coords(&doc.nodes[2]), shifted(&rect_was, -1.0, -1.0));
    assert_eq!(coords(&doc.nodes[3]), shifted(&text_was, -1.0, -1.0));
    assert_eq!(attr(&doc.nodes[2], "x"), "324");
    assert_eq!(attr(&doc.nodes[3], "y"), "133");
}

#[test]
fn each_arrow_moves_one_its_way_and_a_held_key_repeats() {
    let cases = [
        (vec![(KeyCode::Left, false)], vec2(-1.0, 0.0)),
        (vec![(KeyCode::Right, false)], vec2(1.0, 0.0)),
        (vec![(KeyCode::Up, false)], vec2(0.0, -1.0)),
        (vec![(KeyCode::Down, false)], vec2(0.0, 1.0)),
        // pressed and held: two repeats
        (vec![(KeyCode::Right, false), (KeyCode::Right, true), (KeyCode::Right, true)], vec2(3.0, 0.0)),
        // other keys don't move
        (vec![(KeyCode::A, false), (KeyCode::Enter, false)], Vec2::ZERO),
    ];
    for (keys, want) in cases {
        let events = key_downs(&keys);
        let mut delta = Vec2::ZERO;
        ` ./arrow-delta.sh ${v}arrows_ `
        assert_eq!(delta, want, "{:?}", keys);
    }
}

#[test]
fn every_kind_moves_by_its_own_coordinates() {
    let svg_text = r#"<svg>
        <g stroke="black">
            <circle cx="10" cy="20" r="5"/>
            <line x1="1" y1="2" x2="30" y2="40"/>
            <polyline points="5 6 7 8 9 10"/>
            <text x="50" y="60">a</text>
            <rect x="70" y="80" width="10" height="10"/>
        </g>
    </svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let group_was = doc.nodes[0].clone();
    let mut history = History::default();
    // the group too: it has no coordinates, so it stays as it is
    let selection = Selection { ids: vec![0, 1, 2, 3, 4, 5], group: None };
    let delta = vec2(2.0, -3.0);
    ` ./attr-nums.sh ${v}nums_ `
    ` ./nudge.sh ${v}nudge_ `

    assert_eq!(doc.nodes[0], group_was);
    assert_eq!((attr(&doc.nodes[1], "cx"), attr(&doc.nodes[1], "cy")), ("12", "17"));
    let line = &doc.nodes[2];
    assert_eq!((attr(line, "x1"), attr(line, "y1"), attr(line, "x2"), attr(line, "y2")), ("3", "-1", "32", "37"));
    assert_eq!(attr(&doc.nodes[3], "points"), "7 3 9 5 11 7");
    assert_eq!((attr(&doc.nodes[4], "x"), attr(&doc.nodes[4], "y")), ("52", "57"));
    assert_eq!((attr(&doc.nodes[5], "x"), attr(&doc.nodes[5], "y")), ("72", "77"));
    // the other nodes, and the attributes that aren't coordinates, stay
    assert_eq!(attr(&doc.nodes[1], "r"), "5");
    assert_eq!(attr(&doc.nodes[5], "width"), "10");
}

#[test]
fn unselected_nodes_dont_move() {
    let svg_text = SVG_EX_9;
    ` ./svg-load.sh ${v}load_ `
    let was = doc.clone();
    let mut history = History::default();
    let selection = Selection { ids: vec![2], group: None };
    let delta = vec2(5.0, 5.0);
    ` ./attr-nums.sh ${v}nums_ `
    ` ./nudge.sh ${v}nudge_ `
    for id in [0, 1, 3, 4] {
        assert_eq!(doc.nodes[id], was.nodes[id]);
    }
    assert_eq!(attr(&doc.nodes[2], "x"), "330");
}

// TDD TEST 28 - MOVES NODE THAT OVERLAPS OTHER NODES (act.svg@31af1e4). The
// old app kept the selection as each node's place, so a node drawn over
// another couldn't be told from it; it gave nodes ids instead. gram keeps
// the selection as node indexes, so only the clicked one moves.
#[test]
fn tdd_28_a_node_drawn_over_another_moves_alone() {
    let svg_text = SVG_EX_9;
    ` ./svg-load.sh ${v}load_ `
    // rounded rect mode: one over the action node, then one at the origin
    let (dx, dy, dw, dh) = (325.0, 112.0, 100.0, 50.0);
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "10");
    for click in [(dx, dy), (dx + dw, dy + dh), (0.0, 0.0), (dw, dh)] {
        let pos = vec2(click.0, click.1);
        ` ./add-rect.sh ${v}rect_ `
    }
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    assert_eq!(doc.nodes[5].bounds, doc.nodes[2].bounds);

    // select mode: the circle, then the rect at (dx, dy): the action node,
    // first in document order
    let mut selection = Selection::default();
    for click in [(375.0, 39.0), (dx, dy)] {
        let pos = vec2(click.0, click.1);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert_eq!(selection.ids, vec![0, 2]);

    // to the origin, the circle with it; the rect drawn over it stays
    move_by(&mut doc, &mut selection, 0, -dx, -dy);
    assert_eq!((attr(&doc.nodes[2], "x"), attr(&doc.nodes[2], "y")), ("0", "0"));
    assert_eq!((attr(&doc.nodes[5], "x"), attr(&doc.nodes[5], "y")), ("325", "112"));
}

// gh-21 (act.svg@a1a4829): the rect select on a scrolled page, through the
// pan and zoom
#[test]
fn a_rect_select_on_a_panned_and_zoomed_canvas_selects_what_it_surrounds() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let canvas = Canvas { offset: vec2(-40.0, 60.0), zoom: 0.5, panning: false, last_mouse: Vec2::ZERO };

    // the screen points that show the corners around the action node
    let (around_from, around_to) = around(&doc.nodes[2]);
    let press_at = (around_from - canvas.offset) * canvas.zoom;
    let release_at = (around_to - canvas.offset) * canvas.zoom;
    ` ./mouse-world.sh ${v}pressw_ `
    ` ./mouse-world.sh ${v}relw_ `
    ` ./rect-select.sh ${v}rsel_ `

    assert_eq!(selection.ids, vec![2, 4, 3]);
}
// ---- node mappings test (act.svg@8fcef75, 05ff419; step 23) ----

// the middle of a node's click box: where a click picks it
fn middle(node: &Node) -> Vec2 {
    vec2(node.bounds.x + node.bounds.w / 2.0, node.bounds.y + node.bounds.h / 2.0)
}

// TDD TEST 32 - DRAWING ORDER PERMUTATIONS TEST: each kind drawn as the app
// draws it (a line, a rect or rounded rect, an initial node, an arrow, a
// text), the movee clicked, then the mover; editing the mover's place moves
// both. Each pair gets a page of its own (the old test drew all 25 pairs on
// one page, spaced so they didn't overlap).
#[test]
fn tdd_32_every_kind_drawn_maps_its_move_onto_every_kind() {
    let kinds = ["line", "rect", "circle", "polyline", "text"];
    let mut rounded = false;
    for mover_kind in kinds {
        for movee_kind in kinds {
            let mut doc = Doc::default();
            let mut from: Option<Vec2> = None;
            let width = "1";
            for (kind, x, y) in [(movee_kind, 300.0f32, 300.0f32), (mover_kind, 100.0, 100.0)] {
                rounded = !rounded;
                let radius = if rounded { "0" } else { "10" };
                let mut mode = 0u8;
                if kind == "line" {
                    `drag ./add-line.sh ${v}line_ x y "x + 5.0" "y + 5.0"`
                }
                if kind == "rect" {
                    `drag ./add-rect.sh ${v}rect_ x y "x + 15.0" "y + 15.0"`
                }
                if kind == "circle" {
                    let pos = vec2(x, y);
                    mode = 6;
                    ` ./add-node.sh ${v}node_ `
                }
                if kind == "polyline" {
                    `drag ./add-arrow.sh ${v}arrow_ x y "x + 25.0" "y + 25.0"`
                }
                if kind == "text" {
                    let pos = vec2(x, y);
                    let mut text_selection = Selection::default();
                    ` ./add-text.sh ${v}text_ `
                    assert!(text_open);
                }
                assert_eq!(doc.nodes.last().map(|node| node.tag.as_str()), Some(kind), "{} drawn", kind);
                let _ = mode;
            }
            ` ./attr-nums.sh ${v}nums_ `
            ` ./mouse-rects.sh ${v}rects_ `
            ` ./spatial-index.sh ${v}index_ `
            let mut selection = Selection::default();
            for id in [0usize, 1] {
                let pos = middle(&doc.nodes[id]);
                ` ./hit-test.sh ${v}hit_ `
                assert_eq!(hit, Some(id), "{} -> {}: clicking the {}", mover_kind, movee_kind, doc.nodes[id].tag);
                ` ./select.sh ${v}sel_ `
            }
            move_by(&mut doc, &mut selection, 0, -20.0, 5.0);
        }
    }
}

// TDD TEST 33 - CLICK-SELECT THEN CLICK DESELECTS (on the arrow at 375, 79)
#[test]
fn tdd_33_a_click_selects_and_a_second_deselects() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let pos = vec2(375.0, 79.0);
    for _ in 0..2 {
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
    }
    assert!(selection.ids.is_empty());
}

// TDD TEST 34 - CLICK-SELECT, CLICK-DESELECT, THEN CLICK AGAIN SELECTS
#[test]
fn tdd_34_a_third_click_selects_again() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let pos = vec2(375.0, 79.0);
    // selected, deselected, selected again
    for want in [vec![1], vec![], vec![1]] {
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `
        assert_eq!(selection.ids, want);
    }
}

// TDD TEST 35 - NODE X,Y ATTRIBUTE SHOULD BE A STRING TYPE: a dragged line's
// end is written as JS wrote a number ("40", not "40.0")
#[test]
fn tdd_35_a_dragged_lines_end_is_written_as_a_plain_number() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let width = "1";
    `drag ./add-line.sh ${v}line_ 10.0 10.0 40.0 10.0`
    assert_eq!((attr(&doc.nodes[0], "x2"), attr(&doc.nodes[0], "y2")), ("40", "10"));
}

// TDD TEST 36 - NODE WIDTH,HEIGHT ATTRIBUTE SHOULD BE A STRING TYPE
#[test]
fn tdd_36_a_dragged_rects_size_is_written_as_a_plain_number() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let radius = "0";
    `drag ./add-rect.sh ${v}rect_ 10.0 10.0 40.0 20.0`
    assert_eq!((attr(&doc.nodes[0], "width"), attr(&doc.nodes[0], "height")), ("30", "10"));
}

// TDD TEST 37 - RECTANGULAR SELECTION OF DIAGONAL LINE: it's selected, and
// being the only one, it's the one being edited (drawn in EDIT_COLOR)
#[test]
fn tdd_37_a_rect_around_a_diagonal_line_selects_it() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let width = "1";
    `drag ./add-line.sh ${v}line_ 20.0 200.0 80.0 260.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let (from, to) = (vec2(10.0, 190.0), vec2(90.0, 270.0));
    ` ./rect-select.sh ${v}rsel_ `
    assert_eq!(selection.ids, vec![0]);
}
// TDDTEST32 FIX: a line drawn backwards (up and left) has a click box too
#[test]
fn a_line_drawn_backwards_can_be_clicked() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let width = "1";
    `drag ./add-line.sh ${v}line_ 200.0 200.0 100.0 150.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let pos = vec2(150.0, 175.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(0));
}

// TDD TEST 38 - BACKWARDS RECTANGULAR SELECTION: a drag from the page's
// bottom right corner to its top left selects what's inside
#[test]
fn tdd_38_a_rect_dragged_backwards_selects() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let (from, to) = (vec2(750.0, 750.0), vec2(0.0, 0.0));
    ` ./rect-select.sh ${v}rsel_ `
    assert!(!selection.ids.is_empty());
}
// ---- act.svg@39009e2 and @89f5337: node movement (gh-17, gh-19) ----

// TDD TEST 42 - ARROW KEY MOVE KEEPS SELECTION ACTIVE: click the rect 1 inside
// its bottom right corner (clear of its labels), press Left. gram draws the
// selection from Selection and never caches a color in the node (step 3), so
// the FIX (updateFrames' isSel) has nothing to port: the rect stays selected
// and moves.
#[test]
fn tdd_42_an_arrow_key_move_keeps_the_selection() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();
    let pos = vec2(325.0 + 100.0 - 1.0, 112.0 + 50.0 - 1.0);
    ` ./hit-test.sh ${v}hit_ `
    ` ./select.sh ${v}sel_ `
    assert_eq!(selection.ids, vec![2]);

    let events = key_downs(&[(KeyCode::Left, false)]);
    ` ./arrow-delta.sh ${v}arrows_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./nudge.sh ${v}nudge_ `

    assert_eq!(selection.ids, vec![2]);
    assert_eq!((attr(&doc.nodes[2], "x"), attr(&doc.nodes[2], "y")), ("324", "112"));
}

// TDDTEST18 FTR (act.svg@39009e2, gh-19): Shift + an arrow moves 20
#[test]
fn shift_and_an_arrow_move_twenty() {
    let events = key_downs(&[(KeyCode::Left, false), (KeyCode::Down, false), (KeyCode::Down, true)]);
    ` ./arrow-delta.sh ${v}sarrows_ `
    assert_eq!(delta, vec2(-20.0, 40.0));
}

// gh-17: a drag on a node with nothing inside it selects it and moves it,
// following the mouse by whole units
#[test]
fn a_drag_on_a_node_moves_it() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    // the arrow, down and right 20 (and a bit)
    `move_drag 375.0 80.0 395.4 100.4`

    assert!(moving);
    assert_eq!(selection.ids, vec![1]);
    assert_eq!(attr(&doc.nodes[1], "points"), "395 72 395 130 385 120 395 130 405 120");
    // nothing else moved
    assert_eq!(attr(&doc.nodes[2], "x"), "325");
}

// gh-17: a drag inside a selected node moves the whole selection, each node
// keeping its place to the others, and leaves it selected (TDDTEST33 FIX:
// the old mvClose no longer applied the edits, which deselected)
#[test]
fn a_drag_on_the_selection_moves_all_of_it() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();
    // the rect and its labels
    let (from, to) = (vec2(320.0, 105.0), vec2(430.0, 170.0));
    ` ./rect-select.sh ${v}rsel_ `
    let selected = selection.ids.clone();
    assert_eq!(selected.len(), 3);

    // pressed on a label, moved right 10 and down 20
    `move_drag 340.0 130.0 350.0 150.0`

    assert!(moving);
    assert_eq!(selection.ids, selected);
    assert_eq!((attr(&doc.nodes[2], "x"), attr(&doc.nodes[2], "y")), ("335", "132"));
    assert_eq!((attr(&doc.nodes[3], "x"), attr(&doc.nodes[3], "y")), ("343", "154"));
    assert_eq!((attr(&doc.nodes[4], "x"), attr(&doc.nodes[4], "y")), ("343", "174"));
}

// gh-17: a drag on a rect with its labels inside selects with a rect, so it
// can pick what's inside, when nothing is selected
#[test]
fn a_drag_on_a_rect_around_its_labels_selects_with_a_rect() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    // pressed in the rect's bottom right, clear of the labels, dragged out
    // around the arrow above
    `move_drag 410.0 158.0 360.0 45.0`

    assert!(!moving);
    assert_eq!(selection.ids, vec![1]);
    assert_eq!(attr(&doc.nodes[2], "x"), "325");
}

// gh-17 (mvCanMove): with something selected, a drag on a rect with shapes
// inside moves the selection
#[test]
fn a_drag_on_a_rect_around_its_labels_moves_the_selection() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection { ids: vec![0], group: None };
    let mut history = History::default();

    `move_drag 410.0 158.0 420.0 158.0`

    assert!(moving);
    assert_eq!(selection.ids, vec![0]);
    assert_eq!(attr(&doc.nodes[0], "cx"), "385");
    assert_eq!(attr(&doc.nodes[2], "x"), "325");
}

// gh-17: a drag on empty space selects with a rect, never moves, even with
// something selected (which it deselects, as a rect select does)
#[test]
fn a_drag_on_empty_space_selects_with_a_rect() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection { ids: vec![0], group: None };
    let mut history = History::default();

    `move_drag 100.0 600.0 200.0 650.0`

    assert!(!moving);
    assert!(selection.ids.is_empty());
    assert_eq!(attr(&doc.nodes[0], "cx"), "375");
}

// a drag's move undoes as one change, however many frames it took
#[test]
fn a_drag_move_undoes_as_one() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let before = doc.clone();
    let mut selection = Selection::default();
    let mut history = History::default();

    `move_drag 375.0 80.0 415.0 80.0`

    assert_eq!(history.undo, vec![before]);
    // the next arrow press is a change of its own
    assert_eq!(history.nudge, None);
}
// gh-17: the move is decided at the press, so a press that will move shows
// no rect select first, and a click leaves the selection as it is
#[test]
fn a_press_that_will_move_shows_no_rect_select() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let cases = [
        // on the arrow (nothing inside it): it will move
        (vec2(375.0, 80.0), Selection::default(), false),
        // on empty space: a rect select
        (vec2(100.0, 600.0), Selection::default(), true),
        // on the rect around its labels: a rect select
        (vec2(410.0, 158.0), Selection::default(), true),
        // ... unless something is selected, which it will move
        (vec2(410.0, 158.0), Selection { ids: vec![0], group: None }, false),
        // on its corner, which it will resize by
        (vec2(425.0, 162.0), Selection::default(), false),
    ];
    for (pos, selection, want) in cases {
        ` ./hit-test.sh ${v}hit_ `
        let mut grab = selection.clone();
        ` ./move-start.sh ${v}gstart_ `
        let zoom = 1.0f32;
        ` ./resize-start.sh ${v}rstart_ `
        let press_corner = corner;
        let press_grab = (grab_moves && corner.is_none()).then_some(grab);
        ` ./rect-select-shows.sh ${v}shows_ `
        assert_eq!(shows, want, "pressed at {:?}", pos);
    }
}
// ---- act.svg@0f89672 and @0aea5c6: nearest-edge selection ----

// TDD TEST 43 - SELECTS INNER RECTANGLE: a small rect drawn inside a bigger
// one drawn first; a click 1 inside the small one's corner picks it
#[test]
fn tdd_43_a_click_selects_the_inner_rect() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let radius = "0";
    `drag ./add-rect.sh ${v}rect_ 200.0 200.0 400.0 400.0`
    `drag ./add-rect.sh ${v}rect_ 250.0 250.0 300.0 300.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();

    let pos = vec2(251.0, 251.0);
    ` ./hit-test.sh ${v}hit_ `
    ` ./select.sh ${v}sel_ `

    assert_eq!(selection.ids, vec![1]);
    assert_eq!(attr(&doc.nodes[1], "x"), "250");
}

// TDD TEST 44 - SELECTS INNER ELEMENT OF RECTANGLE PERMUTATIONS: inside a big
// rect, each kind drawn as the app draws it (line, arrow and rect dragged 13
// down and right, the initial node and text clicked), 26 apart; a click on
// its box's top left corner (FromEl's start) picks it, not the big rect
#[test]
fn tdd_44_a_click_selects_each_kind_inside_a_rect() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    `drag ./add-rect.sh ${v}rect_ 1.0 1.0 400.0 400.0`

    let (mut x, mut y) = (3.0f32, 3.0f32);
    for kind in ["line", "polyline", "rect", "circle", "text"] {
        let mut mode = 0u8;
        if kind == "line" {
            `drag ./add-line.sh ${v}line_ x y "x + 13.0" "y + 13.0"`
        }
        if kind == "polyline" {
            `drag ./add-arrow.sh ${v}arrow_ x y "x + 13.0" "y + 13.0"`
        }
        if kind == "rect" {
            `drag ./add-rect.sh ${v}rect_ x y "x + 13.0" "y + 13.0"`
        }
        if kind == "circle" {
            let pos = vec2(x, y);
            mode = 6;
            ` ./add-node.sh ${v}node_ `
            // the initial node is r=10 around the click
            x -= 10.0;
            y -= 10.0;
        }
        if kind == "text" {
            let pos = vec2(x, y);
            let mut text_selection = Selection::default();
            ` ./add-text.sh ${v}text_ `
            // the text goes 7 left of the click and 3 below it
            x -= 7.0;
            y += 3.0;
        }
        let _ = mode;
        let drawn = doc.nodes.len() - 1;
        assert_eq!(doc.nodes[drawn].tag, kind);
        ` ./attr-nums.sh ${v}nums_ `
        ` ./mouse-rects.sh ${v}rects_ `
        ` ./spatial-index.sh ${v}index_ `
        let mut selection = Selection::default();

        let pos = vec2(x, y);
        ` ./hit-test.sh ${v}hit_ `
        ` ./select.sh ${v}sel_ `

        assert_eq!(selection.ids, vec![drawn], "{} at {:?}", kind, pos);
        x += 26.0;
        y += 26.0;
    }
}
// ---- act.svg@bcea0a4: a drag moves the subselection uniformly (CT/34) ----

// TDD TEST 45 - DRAGGING FORK WITH TWO POLYLINES SHOULD KEEP POSITION: a fork
// bar and the two arrows under it, all selected, dragged down 40 by the bar;
// no arrow ends up above it (the old smartMap moved a polyline's y by the x
// change)
#[test]
fn tdd_45_a_dragged_fork_keeps_its_arrows_below_it() {
    let svg_text = r#"<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" version="1.1" width="750" height="750" viewBox="0,0,750,750">
    <line x1="228" y1="410" x2="406" y2="409" stroke="black" stroke-width="3"/>
    <polyline points="256 424 256 493 246 483 256 493 266 483" stroke="black" fill="transparent" stroke-width="1"/>
    <polyline points="377 429 377 496 367 486 377 496 387 486" stroke="black" fill="transparent" stroke-width="1"/>
</svg>"#;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();
    let (from, to) = (vec2(0.0, 0.0), vec2(750.0, 750.0));
    ` ./rect-select.sh ${v}rsel_ `
    assert_eq!(selection.ids.len(), 3);
    let was: Vec<Vec<f64>> = doc.nodes.iter().map(coords).collect();

    // from the middle of the fork, since act.svg@3d2c9c4: its end resizes it
    `move_drag 325.0 410.0 325.0 450.0`

    assert!(moving);
    for (id, node) in doc.nodes.iter().enumerate() {
        assert_eq!(coords(node), shifted(&was[id], 0.0, 40.0), "<{}>", node.tag);
    }
    for arrow in &doc.nodes[1..] {
        assert!(coords(arrow)[1] >= 450.0, "{}", attr(arrow, "points"));
    }
}

// TDD TEST 46 - MOVEE NODE KEEPS SAME OFFSET TO MOVER NODE WHEN DRAGGED: for
// every pair of kinds, a mover with four movees 50 away (north, south, west,
// east), each drawn as the app draws it, all selected with a rect and
// dragged 90 right and 90 down by the mover; each keeps its offset to the
// mover. A page per pair, where the old test spaced them along a 16750-wide
// page.
#[test]
fn tdd_46_every_kind_dragged_keeps_its_offset_to_every_kind() {
    let kinds = ["line", "rect", "circle", "polyline", "text"];
    let mut rounded = false;
    for mover_kind in kinds {
        for movee_kind in kinds {
            let mut doc = Doc::default();
            let mut from: Option<Vec2> = None;
            let width = "1";
            let (mx, my) = (300.0f32, 300.0f32);
            let mut spots = vec![(mover_kind, mx, my)];
            for (ox, oy) in [(0.0, -50.0), (0.0, 50.0), (-50.0, 0.0), (50.0, 0.0)] {
                spots.push((movee_kind, mx + ox, my + oy));
            }
            for (kind, x, y) in spots {
                rounded = !rounded;
                let radius = if rounded { "0" } else { "10" };
                let mut mode = 0u8;
                if kind == "line" {
                    `drag ./add-line.sh ${v}line_ x y "x + 5.0" "y + 5.0"`
                }
                if kind == "rect" {
                    `drag ./add-rect.sh ${v}rect_ x y "x + 15.0" "y + 15.0"`
                }
                if kind == "circle" {
                    let pos = vec2(x, y);
                    mode = 6;
                    ` ./add-node.sh ${v}node_ `
                }
                if kind == "polyline" {
                    `drag ./add-arrow.sh ${v}arrow_ x y "x + 25.0" "y + 25.0"`
                }
                if kind == "text" {
                    let pos = vec2(x, y);
                    let mut text_selection = Selection::default();
                    ` ./add-text.sh ${v}text_ `
                }
                assert_eq!(doc.nodes.last().map(|node| node.tag.as_str()), Some(kind), "{} drawn", kind);
                let _ = mode;
            }
            ` ./attr-nums.sh ${v}nums_ `
            ` ./mouse-rects.sh ${v}rects_ `
            ` ./spatial-index.sh ${v}index_ `
            let mut selection = Selection::default();
            let mut history = History::default();
            let (from, to) = (vec2(0.0, 0.0), vec2(1000.0, 1000.0));
            ` ./rect-select.sh ${v}rsel_ `
            assert_eq!(selection.ids.len(), 5, "{} -> {}", mover_kind, movee_kind);
            let was: Vec<Vec<f64>> = doc.nodes.iter().map(coords).collect();

            // pressed where the mover was drawn
            `move_drag mx my "mx + 90.0" "my + 90.0"`

            assert!(moving, "{} -> {}", mover_kind, movee_kind);
            for (id, node) in doc.nodes.iter().enumerate() {
                assert_eq!(coords(node), shifted(&was[id], 90.0, 90.0), "{} -> {}: <{}> {}", mover_kind, movee_kind, node.tag, id);
            }
        }
    }
}
// ---- act.svg@4fb7de7: move an inner selected rect (CT/35) ----

// TDD TEST 47 - DRAGGING SELECTED EMPTY RECT INSIDE RECT MOVES INNER RECT: the
// recorded session, less the frame offset (750, 88): the example cut away
// (here, an empty page), a big rect dragged out and an empty one inside it,
// then in mode 0 a click on the inner rect and a drag from the same spot.
// The inner rect moves; the outer one stays.
#[test]
fn tdd_47_a_drag_on_a_selected_inner_rect_moves_it() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let radius = "0";
    `drag ./add-rect.sh ${v}rect_ 54.0 44.0 221.0 537.0`
    `drag ./add-rect.sh ${v}rect_ 103.0 196.0 183.0 325.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    let pos = vec2(139.0, 272.0);
    ` ./hit-test.sh ${v}hit_ `
    ` ./select.sh ${v}sel_ `
    assert_eq!(selection.ids, vec![1]);

    `move_drag 139.0 272.0 141.0 338.0`

    assert!(moving);
    assert_eq!((attr(&doc.nodes[1], "x"), attr(&doc.nodes[1], "y")), ("105", "262"));
    assert_eq!((attr(&doc.nodes[0], "x"), attr(&doc.nodes[0], "y")), ("54", "44"));
}

// ---- act.svg@78cb2bb, @faa10f3: drags from outside, text bounds ----

// TDD TEST 48 - DRAGGING FROM OUTSIDE DESELECTS RECT (CT/37). The drag starts
// beside the selected rect and crosses it: where it began decides, so the
// rect stays put and is deselected.
#[test]
fn tdd_48_a_drag_from_outside_deselects_the_rect() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    let pos = vec2(412.0, 142.0);
    ` ./hit-test.sh ${v}hit_ `
    ` ./select.sh ${v}sel_ `
    assert_eq!(selection.ids, vec![2]);

    `move_drag 457.0 117.0 307.0 172.0`

    assert!(!moving);
    assert!(selection.ids.is_empty());
    assert_eq!((attr(&doc.nodes[2], "x"), attr(&doc.nodes[2], "y")), ("325", "112"));
}

// TDD TEST 49 - BOUNDING CLICK-RECT FOR TEXT DIRECTLY SURROUNDS TEXT (CT/38).
// A "?" placed by a click at (50, 262). The old box here was 9.7 px a
// character; gram has the per-character widths that replaced it, and takes
// the later form of the test, which allows them 5 px (gram-www's test/tdd.js).
#[test]
fn tdd_49_a_texts_click_box_fits_the_text() {
    let svg_text = r#"<svg><text x="43" y="265" fill="black">?</text><text x="43" y="215" fill="black">ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz</text></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `

    let small = doc.nodes[0].bounds;
    for (have, want) in [(small.x, 42.0), (small.right(), 52.0), (small.y, 252.0), (small.bottom(), 269.0)] {
        assert!((have - want).abs() < 5.0, "{} isn't close to {}: {:?}", have, want, small);
    }
    // long text has no more room after it than the old fix gave it
    let long = doc.nodes[1].bounds;
    assert!(long.right() <= 43.0 + 9.7 * 52.0, "{:?}", long);
}

// TDD TEST 50 - DRAGGING FROM OUTSIDE LARGE SLIGHTLY OVERLAPPING SMALL RECT
// SELECTS BOTH RECTS (CT/39)
#[test]
fn tdd_50_a_rect_select_takes_two_overlapping_rects() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let radius = "0";
    `drag ./add-rect.sh ${v}rect_ 106.0 94.0 245.0 116.0`
    `drag ./add-rect.sh ${v}rect_ 106.0 115.0 401.0 656.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    `move_drag 0.0 0.0 750.0 750.0`

    assert!(!moving);
    // both, the small one last: it's the one Enter edits
    assert_eq!(selection.ids, vec![1, 0]);
}

// ---- act.svg@5ee0b47..@51b0eae: resizing a rect by its corner (CT/50) ----

// a rect's x, y, width and height
fn rect_of(node: &Node) -> [&str; 4] {
    [attr(node, "x"), attr(node, "y"), attr(node, "width"), attr(node, "height")]
}

// the corner a press at pos grabs: the rect, and whether it's a left and a top
// one
fn corner_at(svg_text: &str, pos: Vec2, zoom: f32, selected: &[usize]) -> Option<(usize, bool, bool)> {
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let selection = Selection { ids: selected.to_vec(), group: None };
    ` ./hit-test.sh ${v}hit_ `
    ` ./resize-start.sh ${v}rstart_ `
    corner.map(|corner| (corner.id, corner.left, corner.top))
}

// TDD TEST 56 - DRAG RECT @ VERTICES RESIZES
#[test]
fn tdd_56_a_drag_on_a_rects_corner_resizes_it() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let radius = "0";
    `drag ./add-rect.sh ${v}rect_ 300.0 300.0 400.0 400.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    // the bottom right corner
    `move_drag 400.0 400.0 600.0 600.0`
    assert_eq!(rect_of(&doc.nodes[0]), ["300", "300", "300", "300"]);
    assert_eq!(selection.ids, vec![0]);

    // the top right one
    `move_drag 600.0 300.0 400.0 400.0`
    assert_eq!(rect_of(&doc.nodes[0]), ["300", "400", "100", "200"]);

    // the bottom left one
    `move_drag 300.0 600.0 200.0 500.0`
    assert_eq!(rect_of(&doc.nodes[0]), ["200", "400", "200", "100"]);

    // the top left one
    `move_drag 200.0 400.0 100.0 300.0`
    assert_eq!(rect_of(&doc.nodes[0]), ["100", "300", "300", "200"]);

    // each drag is one change to undo
    assert_eq!(history.undo.len(), 4);
    assert_eq!(rect_of(&history.undo[3].nodes[0]), ["200", "400", "200", "100"]);
}

#[test]
fn a_corner_is_grabbed_from_a_few_screen_pixels_away() {
    let svg_text = r#"<svg><rect x="100" y="100" width="200" height="100"/></svg>"#;
    // 8 pixels inside, 4 outside, whatever the zoom
    assert_eq!(corner_at(svg_text, vec2(292.5, 192.5), 1.0, &[]), Some((0, false, false)));
    assert_eq!(corner_at(svg_text, vec2(291.0, 195.0), 1.0, &[]), None);
    assert_eq!(corner_at(svg_text, vec2(295.0, 191.0), 1.0, &[]), None);
    assert_eq!(corner_at(svg_text, vec2(97.0, 97.0), 1.0, &[]), Some((0, true, true)));
    assert_eq!(corner_at(svg_text, vec2(95.0, 100.0), 1.0, &[]), None);
    assert_eq!(corner_at(svg_text, vec2(292.5, 192.5), 2.0, &[]), None);
    assert_eq!(corner_at(svg_text, vec2(285.0, 185.0), 0.5, &[]), Some((0, false, false)));
    // the middle of a small rect still moves it
    let small = r#"<svg><rect x="100" y="100" width="12" height="12"/></svg>"#;
    assert_eq!(corner_at(small, vec2(106.0, 106.0), 1.0, &[]), None);
    assert_eq!(corner_at(small, vec2(111.0, 101.0), 1.0, &[]), Some((0, false, true)));
}

#[test]
fn a_selected_rects_corner_is_grabbed_first_then_the_nearest() {
    // two rects that share a corner, nearly; a circle over the first's other
    // one; and a rect sized in percent
    let svg_text = r#"<svg><rect x="0" y="0" width="100" height="100"/><rect x="102" y="102" width="100" height="100"/><circle cx="0" cy="100" r="5"/><rect x="300" y="0" width="50%" height="50"/></svg>"#;
    assert_eq!(corner_at(svg_text, vec2(100.0, 100.0), 1.0, &[]), Some((0, false, false)));
    assert_eq!(corner_at(svg_text, vec2(102.0, 102.0), 1.0, &[]), Some((1, true, true)));
    assert_eq!(corner_at(svg_text, vec2(100.0, 100.0), 1.0, &[1]), Some((1, true, true)));
    // the circle takes the press, unless the rect is selected
    assert_eq!(corner_at(svg_text, vec2(-2.0, 102.0), 1.0, &[]), None);
    assert_eq!(corner_at(svg_text, vec2(-2.0, 102.0), 1.0, &[0]), Some((0, true, false)));
    assert_eq!(corner_at(svg_text, vec2(300.0, 0.0), 1.0, &[]), None);
    // with several selected, a drag moves them instead
    assert_eq!(corner_at(svg_text, vec2(100.0, 100.0), 1.0, &[0, 1]), None);
}

#[test]
fn a_corner_dragged_past_the_opposite_one_turns_the_rect_over() {
    let svg_text = r#"<svg><rect y="100.5" width="50" height="40"/><text x="5" y="120">a</text></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    // another node selected: the rect is, once it's resized
    let mut selection = Selection { ids: vec![1], group: None };
    let mut history = History::default();

    // its missing x was 0; the label in it stays
    `move_drag 50.0 140.5 -20.0 140.5`
    assert_eq!(rect_of(&doc.nodes[0]), ["-20", "100.5", "20", "40"]);
    assert_eq!(attr(&doc.nodes[1], "x"), "5");
    assert_eq!(selection.ids, vec![0]);

    // onto the opposite corner: still a rect you can see
    `move_drag -20.0 100.5 0.0 140.5`
    assert_eq!(rect_of(&doc.nodes[0]), ["0", "140.5", "1", "1"]);
}

#[test]
fn a_corner_dragged_back_gives_the_rect_back() {
    let svg_text = r#"<svg><rect x="10.1" y="20.2" width="50.3" height="40.4"/></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let before = doc.clone();
    let mut selection = Selection::default();
    let mut history = History::default();
    let mut resizing = Resize { id: 0, left: true, top: false, start: None, by: Vec2::ZERO };
    let from = vec2(10.0, 60.0);
    for to in [vec2(10.2, 60.0), vec2(90.0, -7.0), from] {
        ` ./attr-nums.sh ${v}nums_ `
        ` ./resize.sh ${v}resize_ `
        // under a whole unit, nothing changes yet
        assert_eq!(resized, to.x != 10.2);
    }
    assert_eq!(doc, before);
}

// ---- act.svg@8f10aca..@b248857: resizing lines, arrows and circles ----

// a line's x1, y1, x2 and y2
fn ends_of(node: &Node) -> [&str; 4] {
    [attr(node, "x1"), attr(node, "y1"), attr(node, "x2"), attr(node, "y2")]
}

// TDD TEST 57 - DRAG LINE @ VERTICES RESIZES: drawn to the right, then to the
// left
#[test]
fn tdd_57_a_drag_on_a_lines_end_resizes_it() {
    for (x1, x2, want) in [(20.0f32, 60.0f32, ["10", "20", "80", "20"]), (60.0, 20.0, ["80", "20", "10", "20"])] {
        let mut doc = Doc::default();
        let mut from: Option<Vec2> = None;
        let width = "1";
        `drag ./add-line.sh ${v}line_ x1 20.0 x2 20.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

        `move_drag 60.0 20.0 80.0 20.0`
        `move_drag 20.0 20.0 10.0 20.0`
        assert_eq!(ends_of(&doc.nodes[0]), want);
        assert_eq!(history.undo.len(), 2);
    }
}

// TDD TEST 58 - DRAG ARROW @ VERTICES RESIZES
#[test]
fn tdd_58_a_drag_on_an_arrows_end_resizes_it_with_its_head() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    `drag ./add-arrow.sh ${v}arrow_ 20.0 20.0 60.0 20.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    `move_drag 60.0 20.0 80.0 20.0`
    assert_eq!(attr(&doc.nodes[0], "points"), "20 20 80 20 70 30 80 20 70 10");
    `move_drag 20.0 20.0 10.0 20.0`
    assert_eq!(attr(&doc.nodes[0], "points"), "10 20 80 20 70 30 80 20 70 10");

    // the tip dragged below the tail, nearly upright: it comes out upright,
    // the head pointing down
    `move_drag 80.0 20.0 15.0 90.0`
    assert_eq!(attr(&doc.nodes[0], "points"), "10 20 10 90 0 80 10 90 20 80");
}

// TDD TEST 73 - DRAG ON NON-ID RECT VERTEX RESIZES: the example's own rect,
// which has no id. gram never needs one
#[test]
fn tdd_73_a_rect_without_an_id_is_resized() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    `move_drag 325.0 112.0 5.0 5.0`
    assert_eq!(rect_of(&doc.nodes[2]), ["5", "5", "420", "157"]);
    assert_eq!(attr(&doc.nodes[2], "id"), "");
}

// TDD TEST 74 - MOVE-DRAG OVER ANOTHER ELEMENT'S VERTEX DOES NOT RESIZE: a
// label dragged out of its rect, over the rect's corner
#[test]
fn tdd_74_a_move_over_a_rects_corner_does_not_resize_it() {
    let svg_text = RECT_EX;
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    // a quarter of the way is the corner, 425 162: the drag's first frame
    `move_drag 333.0 134.0 701.0 246.0`
    assert!(moving);
    assert_eq!(rect_of(&doc.nodes[2]), ["325", "112", "100", "50"]);
    assert_eq!((attr(&doc.nodes[3], "x"), attr(&doc.nodes[3], "y")), ("701", "246"));
}

// TDD TEST 75 - CIRCLE SHOULD RESIZE
#[test]
fn tdd_75_a_drag_on_a_circles_edge_resizes_it() {
    let mut doc = Doc::default();
    let pos = vec2(10.0, 10.0);
    let mode = 6u8;
    ` ./add-node.sh ${v}node_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let mut history = History::default();

    `move_drag 16.0 16.0 400.0 400.0`
    assert_eq!((attr(&doc.nodes[0], "cx"), attr(&doc.nodes[0], "cy")), ("10", "10"));
    assert_eq!(attr(&doc.nodes[0], "r"), "553");

    // in past the center: still a circle you can see
    `move_drag 403.0 403.0 11.0 11.0`
    assert_eq!(attr(&doc.nodes[0], "r"), "1");
}

#[test]
fn the_middle_of_a_line_and_the_top_of_a_circle_still_move_them() {
    let line = r#"<svg><line x1="10" y1="10" x2="100" y2="10"/><line x1="200" y1="10" x2="209" y2="10"/></svg>"#;
    // 8 pixels from an end, and less on a short line
    assert_eq!(corner_at(line, vec2(17.0, 10.0), 1.0, &[]), Some((0, true, true)));
    assert_eq!(corner_at(line, vec2(19.0, 10.0), 1.0, &[]), None);
    assert_eq!(corner_at(line, vec2(17.0, 10.0), 2.0, &[]), None);
    assert_eq!(corner_at(line, vec2(206.0, 10.0), 1.0, &[]), Some((1, false, false)));
    assert_eq!(corner_at(line, vec2(204.5, 10.0), 1.0, &[]), None);
    // a circle by its diagonals only, where no arrow ends
    let circle = r#"<svg><circle cx="100" cy="100" r="50"/></svg>"#;
    assert_eq!(corner_at(circle, vec2(135.0, 65.0), 1.0, &[]), Some((0, false, true)));
    assert_eq!(corner_at(circle, vec2(100.0, 50.0), 1.0, &[]), None);
    assert_eq!(corner_at(circle, vec2(150.0, 100.0), 1.0, &[]), None);
}

#[test]
fn only_an_arrow_as_gram_draws_it_is_resized_among_polylines() {
    // an arrow whose tip touches a rect, a decision node, and a bent line
    let svg_text = r#"<svg><rect x="100" y="50" width="80" height="60"/><polyline points="20 80 100 80 90 90 100 80 90 70"/><polyline points="300 80 320 60 340 80 320 100 300 80"/><polyline points="400 10 400 50 450 50"/></svg>"#;
    assert_eq!(corner_at(svg_text, vec2(102.0, 80.0), 1.0, &[]), Some((1, false, false)));
    assert_eq!(corner_at(svg_text, vec2(300.0, 80.0), 1.0, &[]), None);
    assert_eq!(corner_at(svg_text, vec2(400.0, 10.0), 1.0, &[]), None);
}

#[test]
fn an_arrows_end_dragged_back_gives_its_own_head_back() {
    // a head gram wouldn't draw
    let svg_text = r#"<svg><polyline points="20,20 90,25 80,20 90,25 80,30"/></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let before = doc.clone();
    let mut selection = Selection::default();
    let mut history = History::default();
    let mut resizing = Resize { id: 0, left: false, top: false, start: None, by: Vec2::ZERO };
    let from = vec2(90.0, 25.0);
    for (to, want) in [(vec2(120.0, 80.0), "20 20 120 80"), (vec2(20.0, 20.0), "20 20 21 20"), (from, "")] {
        ` ./attr-nums.sh ${v}nums_ `
        ` ./resize.sh ${v}resize_ `
        assert!(resized);
        if let Some((tail, tip)) = shaft {
            let arrow = &mut doc.nodes[0];
            ` ./arrow-head.sh ${v}head_ `
        }
        // never drawn down to nothing
        assert!(attr(&doc.nodes[0], "points").starts_with(want), "{}", attr(&doc.nodes[0], "points"));
    }
    assert_eq!(doc, before);
}
EOF
