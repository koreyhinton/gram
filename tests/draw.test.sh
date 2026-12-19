#!/bin/bash

# Prints the drawing-mode tests as one Rust file (test.sh writes it to
# tests/draw.rs). They follow the old web app's line mode (devbox@ed1a227):
# with key 1 down, a click starts a line and the next click ends it. Then
# devbox@8faf51d: arrows (mode 2), rects (mode 3), selecting a line, and a
# swimlane that loses the click to what's inside it.
#
# The interface these tests fix:
#   add-line.sh  binds Nodes, Pos and From. Pos is the click in world
#       units; From (Option<Vec2>, declared by the caller) is the first
#       click, still waiting for its end. A first click sets From; the
#       second appends <line x1 y1 x2 y2 stroke="black" stroke-width="1"/>
#       (ends rounded to whole numbers, as the browser's clicks were) and
#       clears From. The caller marks the page dirty and rebuilds the
#       click boxes when Nodes grew.
#   arrow-head.sh  binds Tail, Tip and Node: the points of an arrow, its shaft
#       and its head.
#   add-arrow.sh  binds Nodes, Pos, From and Shaft, as add-line.sh. The second click
#       appends <polyline points="x1 y1 x2 y2 a1x a1y x2 y2 a2x a2y"
#       stroke="black" fill="transparent" stroke-width="1"/>. An end within 11
#       of the first click on an axis takes the first click's value there
#       (straight arrows). The head's arms are at 45
#       degrees from the shaft, 10 * sqrt(2) long, rounded to whole numbers.
#   add-rect.sh  binds Nodes, Pos and From, as add-line.sh. The second click
#       appends <rect rx="0" ry="0" x y width height stroke="black"
#       fill="transparent" stroke-width="1"/> between the two clicks, drawn in
#       any direction (x and y the smaller corner).
#   hit-test.sh  of the click boxes holding the point, the one with the
#       nearest edge wins (act.svg@0f89672), so what's inside a swimlane, or
#       any rect, wins over it.
#   add-line.sh and add-rect.sh take Width ("1", or "3" for a fork/join bar)
#       and Radius ("0", or "10" for a rounded rect) (devbox@01c476e).
#   add-node.sh  binds Pos, Mode and Nodes. One click places, centered on it:
#       mode 5 a decision node (a diamond polyline, 7 out each way), mode 6 an
#       initial node (a filled r=10 circle), mode 7 a final node (a filled
#       r=6 dot, then a hollow r=10 ring).
#   add-text.sh  binds Pos, Nodes, Selection, Mode and Open. One click places
#       <text x y fill="black">?</text> 7 left and 3 below it, selects only
#       it, goes back to mode 0 and sets Open (declared here) so the caller
#       opens it in the editor.
#   canvas-press.sh  binds Mouse, Left, Right, Space, Editing, Busy, Click and
#       RightClick. A press counts (Click, RightClick) only right of the tree
#       panel (TREE_W), never with the editor open; Space held makes a left
#       press a pan. The page sheet's edge is no bound: the canvas is
#       infinite (act.svg@1079359, gh-33). A right press does nothing while
#       Busy, a left press or a half-drawn shape (act.svg@1266eb6).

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
export ${v}rects_Nodes=doc.nodes
export ${v}index_Doc=doc
export ${v}index_Index=index
export ${v}hit_Doc=doc
export ${v}hit_Index=index
export ${v}hit_Pos=pos
export ${v}hit_Hit=hit
export ${v}line_Nodes=doc.nodes
export ${v}line_Pos=pos
export ${v}line_From=from
export ${v}line_Width=width
export ${v}rect_Radius=radius
export ${v}arrow_Nodes=doc.nodes
export ${v}arrow_Shaft=shaft
export ${v}head_Tail=tail
export ${v}head_Tip=tip
export ${v}head_Node=arrow
export ${v}arrow_Pos=pos
export ${v}arrow_From=from
export ${v}rect_Nodes=doc.nodes
export ${v}rect_Pos=pos
export ${v}rect_From=from
export ${v}sel_Selection=selection
export ${v}node_Pos=pos
export ${v}node_Mode=mode
export ${v}node_Nodes=doc.nodes
export ${v}text_Pos=pos
export ${v}text_Nodes=doc.nodes
export ${v}text_Selection=selection
export ${v}text_Mode=mode
export ${v}text_Open=open
export ${v}sel_Hit=hit
export ${v}xml_Node=\(\&doc.nodes[id]\)
export ${v}xml_Xml=xml
# a press in a two-click mode, and its drag
export ${v}rsmove_From=press.from
export ${v}rsmove_Pos=mouse
export ${v}rsmove_Zoom=zoom
export ${v}rsmove_Drag=press.drag
export ${v}drel_Press=press
export ${v}drel_From=from
export ${v}drel_Pos=mouse
export ${v}drel_End=end
export ${v}pin_Press=press
export ${v}pin_From=from
export ${v}pin_Nodes=doc.nodes
# the mouse in screen pixels, onto the page (gh-21)
export ${v}world_Canvas=canvas
export ${v}world_Mouse=screen
export ${v}world_World=mouse
# a press on the canvas, not the tree (act.svg@1079359)
export ${v}press_Mouse=screen
export ${v}press_Left=left
export ${v}press_Right=right
export ${v}press_Space=space
export ${v}press_Editing=editing
export ${v}press_Busy=busy
export ${v}press_Click=canvas_click
export ${v}press_RightClick=canvas_right_click

# a drag in a two-click mode (the drag helper below)
export ${v}dmove_From=drag_press.from
export ${v}dmove_Pos=drag_mouse
export ${v}dmove_Zoom=drag_zoom
export ${v}dmove_Drag=drag_press.drag
export ${v}dend_Press=drag_press
export ${v}dend_From=from
export ${v}dend_Pos=drag_mouse
export ${v}dend_End=drag_end

# drag <add snippet> <its namespace> <x1> <y1> <x2> <y2>: draws a shape the
# way act.svg@606a68a's issueDrag did (gh-20): the press starts it (the
# snippet's first call), the mouse moves past DRAG_PX, and the release ends
# it there (draw-release.sh, then the snippet again). In a block, so its pos
# doesn't leak; the snippet's From is from, its Pos pos.
export ${v}rsel_Doc=doc
export ${v}rsel_Index=index
export ${v}rsel_From=corner
export ${v}rsel_To=opposite
export ${v}rsel_Selection=selection

# interrupted_draw: a rounded rect dragged from (10, 10) to (100, 100), with a
# right-click on the way, then a left click off the canvas (TDD TEST 54 and
# 55). Needs mut doc and mut from, and radius.
interrupted_draw() {
    cat << DRAW
    let (space, editing) = (false, false);
    {
        let pos = vec2(10.0, 10.0);
DRAW
    ./add-rect.sh ${v}rect_
    cat << DRAW
        let mut drag_press = RectSelect { from: pos, drag: false };
        let drag_zoom = 1.0f32;
        let drag_mouse = vec2(100.0, 100.0);
DRAW
    ./rect-select-move.sh ${v}dmove_
    cat << DRAW
        // the right button goes down with the left still held
        let screen = vec2(TREE_W + 100.0, 100.0);
        let (left, right) = (false, true);
        let busy = from.is_some();
DRAW
    ./canvas-press.sh ${v}press_
    cat << DRAW
        assert!(!canvas_click && !canvas_right_click, "a right-click does nothing mid-draw");
        // the mouse wobbles, then the left button is let go
        let drag_mouse = vec2(80.0, 80.0);
DRAW
    ./rect-select-move.sh ${v}dmove_
    cat << DRAW
        let drag_mouse = vec2(100.0, 100.0);
DRAW
    ./draw-release.sh ${v}dend_
    cat << DRAW
        let pos = drag_end.expect("the drag still ends the shape");
DRAW
    ./add-rect.sh ${v}rect_
    cat << DRAW
        // the left click that closed the browser's menu, outside its drawing
        let screen = vec2(TREE_W - 10.0, 94.0);
        let (left, right) = (true, false);
        let busy = from.is_some();
DRAW
    ./canvas-press.sh ${v}press_
    cat << DRAW
        assert!(!canvas_click);
    }
DRAW
}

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

cat << EOF
// Code generated by tests/draw.test.sh. DO NOT EDIT.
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

// the old web app's example drawing (svgEx in devbox@ed1a227)
const SVG_EX: &str = r#"<svg version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="750" height="750" viewBox="0,0,750,750">
    <circle cx="375" cy="40" r="10" stroke="black" stroke-width="1"/>
    <polyline points="375 52 375 110 365 100 375 110 385 100" stroke="black" fill="transparent" stroke-width="1"/>
    <rect rx="10" ry="10" x="325" y="112" width="100" height="50" stroke="black" fill="transparent" stroke-width="1"/>
    <text x="333" y="134" fill="black">Receive</text>
    <text x="333" y="154" fill="black">Request</text>
</svg>"#;

// TDD TEST 2 - MODE TWO MOUSEUP CREATES LINE (key 1, "1 => Line Mode";
// act.svg@606a68a, gh-20: drawn with a drag, no longer two clicks)
#[test]
fn tdd_02_line_mode_mouseup_creates_a_line() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");

    let y_expect = 519.0;
    `drag ./add-line.sh ${v}line_ 25.0 25.0 25.0 y_expect`
    assert_eq!(from, None);
    assert_eq!(doc.nodes.len(), 6);
    let id = 5;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<line x1="25" y1="25" x2="25" y2="519" stroke="black" stroke-width="1"/>"#);
}

#[test]
fn a_drawn_line_can_be_clicked() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    for click in [(25.0, 25.0), (25.0, 519.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-line.sh ${v}line_ `
    }
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `

    let pos = vec2(25.0, 300.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(5));
    // at the top level, not inside anything
    assert_eq!(doc.nodes[5].parent, None);
}

#[test]
fn a_line_ends_on_whole_numbers() {
    // zoomed in, a click lands between world units
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    for click in [(10.4, 20.6), (30.5, 40.49)] {
        let pos = vec2(click.0, click.1);
        ` ./add-line.sh ${v}line_ `
    }
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<line x1="10" y1="21" x2="31" y2="40" stroke="black" stroke-width="1"/>"#);
}

#[test]
fn each_pair_of_clicks_draws_its_own_line() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    for click in [(0.0, 0.0), (10.0, 0.0), (20.0, 5.0), (20.0, 15.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-line.sh ${v}line_ `
    }
    assert_eq!(doc.nodes.len(), 2);
    assert_eq!(from, None);
    let id = 1;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<line x1="20" y1="5" x2="20" y2="15" stroke="black" stroke-width="1"/>"#);
}

// ---- devbox@8faf51d ----

// TDD TEST 3 - MODE 0 CAN CLICK TO SELECT LINE
#[test]
fn tdd_03_mode_0_can_click_to_select_a_line() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    `drag ./add-line.sh ${v}line_ 25.0 25.0 250.0 25.0`
    // TDDTEST3 FIX: the line starts exactly at the press
    assert_eq!(&doc.nodes[5].attrs[..2], &[("x1".to_string(), "25".to_string()), ("y1".to_string(), "25".to_string())]);
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();

    let pos = vec2(50.0, 25.0);
    ` ./hit-test.sh ${v}hit_ `
    ` ./select.sh ${v}sel_ `

    // the line is the node being edited (EDIT_COLOR)
    assert_eq!(selection.ids.last(), Some(&5));
    assert_eq!(doc.nodes[5].tag, "line");
}

// TDD TEST 5 - SWIMLANE SELECT DO NOT PRIORITIZED OVER INNER COMPONENTS
#[test]
fn tdd_05_a_swimlane_loses_the_click_to_a_line_inside_it() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    // rect mode, then line mode, as the old test drew them
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    `drag ./add-rect.sh ${v}rect_ 10.0 10.0 300.0 500.0`
    `drag ./add-line.sh ${v}line_ 15.0 15.0 295.0 15.0`
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    assert_eq!(doc.nodes.len(), 7);

    let pos = vec2(20.0, 15.0);
    ` ./hit-test.sh ${v}hit_ `

    // the line, not the swimlane drawn before it
    assert_eq!(hit, Some(6));
}

#[test]
fn a_rect_that_isnt_a_swimlane_loses_the_click_to_a_line_nearer_its_edge() {
    // 140 by 90: not a swimlane, but since nearest-edge selection (step 26,
    // act.svg@0f89672) the line drawn after it, whose edge is nearer, wins
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    for click in [(10.0, 10.0), (150.0, 100.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-rect.sh ${v}rect_ `
    }
    for click in [(15.0, 15.0), (140.0, 15.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-line.sh ${v}line_ `
    }
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `

    let pos = vec2(20.0, 15.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(1));
}

// TDD TEST 7 - MODE TWO MOUSEUP CREATES ARROW (act.svg@606a68a: a drag)
#[test]
fn tdd_07_mode_2_mouseup_creates_an_arrow() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");

    // a slight offset gets corrected: x 18 -> 15
    `drag ./add-arrow.sh ${v}arrow_ 15.0 15.0 18.0 100.0`
    assert_eq!(from, None);
    assert_eq!(doc.nodes.len(), 1);
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(
        xml,
        r#"<polyline points="15 15 15 100 5 90 15 100 25 90" stroke="black" fill="transparent" stroke-width="1"/>"#
    );
}

#[test]
fn an_arrow_close_to_level_comes_out_level() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    for click in [(10.0, 50.0), (100.0, 60.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-arrow.sh ${v}arrow_ `
        if let Some((tail, tip)) = shaft
            && let Some(arrow) = doc.nodes.last_mut()
        {
            ` ./arrow-head.sh ${v}head_ `
        }
    }
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert!(xml.starts_with(r#"<polyline points="10 50 100 50 "#), "{}", xml);
}

#[test]
fn a_diagonal_arrow_gets_the_same_head() {
    // arms at 45 degrees, 10 * sqrt(2) long, rounded to whole numbers
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    for click in [(0.0, 0.0), (100.0, 50.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-arrow.sh ${v}arrow_ `
        if let Some((tail, tip)) = shaft
            && let Some(arrow) = doc.nodes.last_mut()
        {
            ` ./arrow-head.sh ${v}head_ `
        }
    }
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(
        xml,
        r#"<polyline points="0 0 100 50 87 54 100 50 96 37" stroke="black" fill="transparent" stroke-width="1"/>"#
    );

    // and pointing up and left
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    for click in [(100.0, 100.0), (40.0, 20.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-arrow.sh ${v}arrow_ `
        if let Some((tail, tip)) = shaft
            && let Some(arrow) = doc.nodes.last_mut()
        {
            ` ./arrow-head.sh ${v}head_ `
        }
    }
    let id = 1;
    ` ./node-xml.sh ${v}xml_ `
    assert!(xml.contains(r#"points="100 100 40 20 54 22 40 20 38 34""#), "{}", xml);
}

#[test]
fn rounded_rect_mode_two_clicks_create_a_rect() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "10");

    let pos = vec2(10.0, 20.0);
    ` ./add-rect.sh ${v}rect_ `
    assert_eq!(doc.nodes.len(), 0);
    let pos = vec2(110.4, 70.6);
    ` ./add-rect.sh ${v}rect_ `
    assert_eq!(from, None);
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(
        xml,
        r#"<rect rx="10" ry="10" x="10" y="20" width="100" height="51" stroke="black" fill="transparent" stroke-width="1"/>"#
    );
}

#[test]
fn a_rect_drawn_up_and_left_has_a_positive_size() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    for click in [(300.0, 500.0), (10.0, 10.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-rect.sh ${v}rect_ `
    }
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert!(xml.contains(r#"x="10" y="10" width="290" height="490""#), "{}", xml);
}


// ---- devbox@01c476e: rounded rects, decision, initial and final nodes,
// fork/join bars and text ----

// TDD TEST 8 - MODE FOUR CLICK TWICE CREATES ROUNDED RECT (the old title;
// act.svg@606a68a drew it with a drag)
#[test]
fn tdd_08_mode_4_a_drag_creates_a_rounded_rect() {
    let (h_expect, y1) = (66.0, 30.0);
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "10");
    `drag ./add-rect.sh ${v}rect_ 30.0 y1 90.0 "h_expect + y1"`
    let id = 5;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(
        xml,
        r#"<rect rx="10" ry="10" x="30" y="30" width="60" height="66" stroke="black" fill="transparent" stroke-width="1"/>"#
    );
}

// TDD TEST 10 - MODE FIVE CLICK ONCE PLACES DECISION NODE
#[test]
fn tdd_10_mode_5_click_once_places_a_decision_node() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mode = 5u8;
    let pos = vec2(26.0 + 7.0, 31.0);

    ` ./add-node.sh ${v}node_ `

    assert_eq!(doc.nodes.len(), 1);
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(
        xml,
        r#"<polyline points="26 31 33 24 40 31 33 38 26 31" stroke="black" fill="transparent" stroke-width="1"/>"#
    );
}

// TDD TEST 11 - MODE SIX CLICK ONCE PLACES INITIAL NODE
#[test]
fn tdd_11_mode_6_click_once_places_an_initial_node() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mode = 6u8;
    let pos = vec2(139.0, 40.0);

    ` ./add-node.sh ${v}node_ `

    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<circle cx="139" cy="40" r="10" fill="black" stroke="black" stroke-width="1"/>"#);
}

// TDD TEST 12 - MODE SEVEN CLICK ONCE PLACES FINAL NODE
#[test]
fn tdd_12_mode_7_click_once_places_a_final_node() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mode = 7u8;
    let pos = vec2(80.0, 400.0);

    ` ./add-node.sh ${v}node_ `

    assert_eq!(doc.nodes.len(), 2);
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<circle cx="80" cy="400" r="6" fill="black" stroke="black" stroke-width="1"/>"#);
    let id = 1;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<circle cx="80" cy="400" r="10" fill="transparent" stroke="black" stroke-width="1"/>"#);
}

#[test]
fn a_final_nodes_dot_and_ring_can_each_be_clicked() {
    // the old app put the dot first "in order to allow clicking and
    // selecting both"
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mode = 7u8;
    let pos = vec2(80.0, 400.0);
    ` ./add-node.sh ${v}node_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `

    let pos = vec2(80.0, 400.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(0));
    let pos = vec2(89.0, 400.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(1));
}

#[test]
fn other_modes_place_no_node() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    for mode in [0u8, 1, 4, 9] {
        let pos = vec2(80.0, 400.0);
        ` ./add-node.sh ${v}node_ `
    }
    assert_eq!(doc.nodes.len(), 0);
}

// TDD TEST 13 - MODE EIGHT CLICK TWICE PLACES JOIN/FORK NODE
#[test]
fn tdd_13_mode_8_two_clicks_place_a_fork_join_bar() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("3", "0");
    for click in [(80.0, 400.0), (150.0, 400.0)] {
        let pos = vec2(click.0, click.1);
        ` ./add-line.sh ${v}line_ `
    }
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<line x1="80" y1="400" x2="150" y2="400" stroke="black" stroke-width="3"/>"#);
}

// TDD TEST 14 - MODE NINE CLICK OPENS (SINGLE-NODE) EDITOR
#[test]
fn tdd_14_mode_9_click_places_a_text_and_opens_it() {
    let svg_text = SVG_EX;
    ` ./svg-load.sh ${v}load_ `
    // something already selected, in text mode
    let mut selection = Selection { ids: vec![0, 2], group: Some(9) };
    let mut mode = 9u8;
    // (declared by add-text.sh; here too, so a missing snippet fails, not breaks the build)
    let mut open = false;

    let pos = vec2(400.0, 80.0);
    ` ./add-text.sh ${v}text_ `

    let id = 5;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<text x="393" y="83" fill="black">?</text>"#);
    // the new text alone is selected, back in select mode, and opens
    assert_eq!(selection, Selection { ids: vec![5], group: None });
    assert_eq!(mode, 0);
    assert!(open);
}

#[test]
fn the_swim3_example_opens_with_lanes_that_lose_clicks_to_the_header_line() {
    // the old swim3 template (devbox@01c476e), as docs/examples/swim3.svg
    let svg_text = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/docs/examples/swim3.svg")).unwrap();
    ` ./svg-load.sh ${v}load_ `
    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    assert_eq!(error, None);
    assert_eq!(doc.nodes.len(), 7);

    // the header line runs across all three lanes
    let pos = vec2(100.0, 55.0);
    ` ./hit-test.sh ${v}hit_ `
    assert_eq!(hit, Some(3));
}


// the old Pins (devbox@716c2d6) and Connectors (devbox@c8a9616) templates,
// as docs/examples files: each opens, with every node the template had
#[test]
fn the_pins_connectors_collab_and_decision_examples_open() {
    for (file, want) in [
        ("pins.svg", vec![("text", 8), ("circle", 3), ("rect", 6), ("polyline", 5)]),
        ("connectors.svg", vec![("text", 9), ("circle", 5), ("rect", 2), ("polyline", 4)]),
        // the Collab add-on palette (act.svg@a1a4829, gh-24): its comment
        // isn't a node
        ("collab.svg", vec![("text", 16), ("circle", 1), ("rect", 4), ("line", 4)]),
        // the Decision add-on palette (act.svg@3388b6d, CT/45): questions
        // inside wide, six-sided decision nodes
        ("decision.svg", vec![("text", 18), ("circle", 3), ("rect", 3), ("line", 10), ("polyline", 18)]),
    ] {
        let path = format!("{}/docs/examples/{}", env!("CARGO_MANIFEST_DIR"), file);
        let svg_text = std::fs::read_to_string(&path).unwrap();
        ` ./svg-load.sh ${v}load_ `
        assert_eq!(error, None, "{}", file);
        for &(tag, count) in &want {
            assert_eq!(doc.nodes.iter().filter(|node| node.tag == tag).count(), count, "{} {}", file, tag);
        }
        assert_eq!(doc.nodes.len(), want.iter().map(|(_, count)| count).sum::<usize>(), "{}", file);
    }
    // the connectors' how-to keeps its quotes as text
    let svg_text = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/docs/examples/connectors.svg")).unwrap();
    ` ./svg-load.sh ${v}load_ `
    assert_eq!(doc.nodes[1].text, r#"[6] Initial Node (set attrs to: r="12" fill="transparent")"#);
}

// ---- click-drag drawing (gh-18, act.svg@f7da138, step 19) ----
// A press in a two-click mode starts the shape as a first click does
// (main.sh keeps the press in Page.rect_select). Moved past DRAG_PX screen
// pixels, it's a drag, and letting go ends the shape there (draw-release.sh);
// a press that barely moved is a first click, and the shape waits for its
// second, as before. Step 22 moves the old tests over to drags.

#[test]
fn a_drag_in_line_mode_draws_the_whole_line() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let width = "1";
    let zoom = 1.0f32;
    // the press: the line's start
    let pos = vec2(10.0, 20.0);
    ` ./add-line.sh ${v}line_ `
    let mut press = RectSelect { from: pos, drag: false };
    // the mouse moves, then lets go
    let mouse = vec2(100.4, 60.6);
    ` ./rect-select-move.sh ${v}rsmove_ `
    ` ./draw-release.sh ${v}drel_ `
    assert_eq!(end, Some(mouse));
    let pos = end.unwrap();
    ` ./add-line.sh ${v}line_ `

    assert_eq!(from, None);
    assert_eq!(doc.nodes.len(), 1);
    let ends: Vec<&str> = doc.nodes[0].attrs[..4].iter().map(|(_, value)| value.as_str()).collect();
    assert_eq!(ends, vec!["10", "20", "100", "61"]);
}

#[test]
fn a_drag_in_rect_mode_draws_the_whole_rect() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let radius = "0";
    let zoom = 2.0f32;
    let pos = vec2(50.0, 40.0);
    ` ./add-rect.sh ${v}rect_ `
    let mut press = RectSelect { from: pos, drag: false };
    // dragged up and left
    let mouse = vec2(20.0, 10.0);
    ` ./rect-select-move.sh ${v}rsmove_ `
    ` ./draw-release.sh ${v}drel_ `
    let pos = end.unwrap();
    ` ./add-rect.sh ${v}rect_ `

    assert_eq!(doc.nodes.len(), 1);
    let box_attrs: Vec<&str> = doc.nodes[0].attrs[2..6].iter().map(|(_, value)| value.as_str()).collect();
    assert_eq!(box_attrs, vec!["20", "10", "30", "30"]);
}

// ---- a click in rect mode places a pin (CT/58, step 35a) ----

// a press in rect mode at pos, moved to mouse and let go there, as main.sh
// plays it
fn rect_mode_press(pos: Vec2, mouse: Vec2, zoom: f32) -> Doc {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let radius = "0";
    ` ./add-rect.sh ${v}rect_ `
    let mut press = RectSelect { from: pos, drag: false };
    ` ./rect-select-move.sh ${v}rsmove_ `
    ` ./draw-release.sh ${v}drel_ `
    if let Some(pos) = end {
        ` ./add-rect.sh ${v}rect_ `
    } else {
        ` ./add-pin.sh ${v}pin_ `
    }
    // no first corner waits for another click
    assert_eq!(from, None);
    doc
}

#[test]
fn a_click_in_rect_mode_places_a_pin_around_it() {
    let doc = rect_mode_press(vec2(100.0, 50.4), vec2(100.0, 50.4), 1.0);
    assert_eq!(doc.nodes.len(), 1);
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(
        xml,
        r#"<rect rx="0" ry="0" x="93" y="43" width="15" height="15" stroke="black" fill="transparent" stroke-width="1"/>"#
    );
}

#[test]
fn a_shaky_click_is_still_a_pin_and_a_drag_a_rect() {
    let sides = |doc: &Doc| doc.nodes[0].attrs[2..6].iter().map(|(_, value)| value.clone()).collect::<Vec<String>>();
    // 2 across and 1 down, under DRAG_PX: where it was pressed
    let doc = rect_mode_press(vec2(100.0, 50.0), vec2(102.0, 51.0), 1.0);
    assert_eq!(sides(&doc), vec!["93", "43", "15", "15"]);
    // the same on the page but zoomed in, so further on the screen
    let doc = rect_mode_press(vec2(100.0, 50.0), vec2(102.0, 51.0), 4.0);
    assert_eq!(sides(&doc), vec!["100", "50", "2", "1"]);
    let doc = rect_mode_press(vec2(100.0, 50.0), vec2(130.0, 90.0), 1.0);
    assert_eq!(sides(&doc), vec!["100", "50", "30", "40"]);
}

#[test]
fn a_press_that_barely_moves_is_still_the_first_of_two_clicks() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let width = "1";
    let zoom = 1.0f32;
    let pos = vec2(10.0, 20.0);
    ` ./add-line.sh ${v}line_ `
    let mut press = RectSelect { from: pos, drag: false };
    // a shaky click: 2 across and 1 down, under DRAG_PX
    let mouse = vec2(12.0, 21.0);
    ` ./rect-select-move.sh ${v}rsmove_ `
    ` ./draw-release.sh ${v}drel_ `
    assert_eq!(end, None);
    assert_eq!(from, Some(vec2(10.0, 20.0)));
    assert!(doc.nodes.is_empty());

    // the second click ends it
    let pos = vec2(50.0, 20.0);
    ` ./add-line.sh ${v}line_ `
    assert_eq!(doc.nodes.len(), 1);
    assert_eq!(doc.nodes[0].attrs[2].1, "50");
}

#[test]
fn a_drag_after_its_first_point_was_dropped_draws_nothing() {
    // Esc or a new mode dropped the first point mid-drag
    let from: Option<Vec2> = None;
    let press = RectSelect { from: vec2(10.0, 20.0), drag: true };
    let mouse = vec2(100.0, 60.0);
    ` ./draw-release.sh ${v}drel_ `
    assert_eq!(end, None);
}

// gh-21 (act.svg@a1a4829): drawing on a scrolled page landed off the mouse,
// since the old app read the mouse as clientX - 750 without the scroll. In
// gram the page is panned and zoomed instead (mouse-world.sh).
#[test]
fn a_drag_on_a_panned_and_zoomed_canvas_draws_under_the_mouse() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let width = "1";
    let canvas = Canvas { offset: vec2(200.0, 100.0), zoom: 2.0, panning: false, last_mouse: Vec2::ZERO };
    let zoom = canvas.zoom;

    // pressed at screen (300, 200): page (350, 200)
    let screen = vec2(300.0, 200.0);
    ` ./mouse-world.sh ${v}world_ `
    assert_eq!(mouse, vec2(350.0, 200.0));
    let pos = mouse;
    ` ./add-line.sh ${v}line_ `
    let mut press = RectSelect { from: pos, drag: false };

    // let go at screen (500, 400): page (450, 300)
    let screen = vec2(500.0, 400.0);
    ` ./mouse-world.sh ${v}world_ `
    ` ./rect-select-move.sh ${v}rsmove_ `
    ` ./draw-release.sh ${v}drel_ `
    let pos = end.unwrap();
    ` ./add-line.sh ${v}line_ `

    let ends: Vec<&str> = doc.nodes[0].attrs[..4].iter().map(|(_, value)| value.as_str()).collect();
    assert_eq!(ends, vec!["350", "200", "450", "300"]);
}
// TDD TEST 40 - POLYLINE SNAPS TO RIGHT-ANGLE (act.svg@62df140: x 4 is
// within 11 of the press's 1, so the arrow comes out upright)
#[test]
fn tdd_40_an_arrow_snaps_to_a_right_angle() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    `drag ./add-arrow.sh ${v}arrow_ 1.0 1.0 4.0 40.0`
    let points = &doc.nodes[0].attrs[0].1;
    assert!(points.starts_with("1 1 1 40 "), "{}", points);
}

// TDD TEST 41 - OUT OF BOUNDS DRAW DOES NOT ADD NEW NODE (act.svg@1079359,
// gh-33). The JS pressed at x 800, past the browser's 750-wide frame. gram's
// canvas has no edge, so the bound is the tree panel: a press over it draws
// nothing, and a press off the page sheet still draws.
#[test]
fn tdd_41_a_press_over_the_tree_draws_nothing() {
    let svg_text = r#"<svg></svg>"#;
    ` ./svg-load.sh ${v}load_ `
    let mut from: Option<Vec2> = None;
    let (width, radius) = ("1", "0");
    let (left, right, space, editing) = (true, false, false, false);
    let busy = false;

    // over the tree panel
    let screen = vec2(TREE_W - 10.0, 100.0);
    ` ./canvas-press.sh ${v}press_ `
    if canvas_click {
        `drag ./add-line.sh ${v}line_ 800.0 100.0 600.0 100.0`
    }
    assert_eq!(doc.nodes.len(), 0);

    // on the canvas, at x 800, right of the page sheet
    let screen = vec2(TREE_W + 10.0, 100.0);
    ` ./canvas-press.sh ${v}press_ `
    if canvas_click {
        `drag ./add-line.sh ${v}line_ 800.0 100.0 600.0 100.0`
    }
    assert_eq!(doc.nodes.len(), 1);
}

// ---- act.svg@6669c7c, @1266eb6: a text by an arrow, right-clicks ----

// TDD TEST 51 - CLICK TO PLACE TEXT SHOULD OPEN TEXT WINDOW NOT POLYLINE
// (CT/41). The old app clicked the new text's left edge to open it, where an
// arrow beside it took the click; gram selects the node it just made.
#[test]
fn tdd_51_a_text_placed_by_an_arrow_opens_the_text() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let mode = 5u8;
    let pos = vec2(105.0, 101.0);
    ` ./add-node.sh ${v}node_ `
    `drag ./add-arrow.sh ${v}arrow_ 107.0 113.0 111.0 150.0`
    assert_eq!(doc.nodes.last().unwrap().tag, "polyline");

    let mut selection = Selection::default();
    let mut mode = 9u8;
    let pos = vec2(124.0, 130.0);
    ` ./add-text.sh ${v}text_ `

    assert!(open);
    assert_eq!(mode, 0);
    let id = *selection.ids.last().expect("the new text is selected");
    ` ./node-xml.sh ${v}xml_ `
    assert_eq!(xml, r#"<text x="117" y="133" fill="black">?</text>"#);
}

// TDD TEST 54 - RIGHT-CLICK INTERRUPTING RECT DRAW THEN LEFT-CLICK DISMISS
// DOESN'T CREATE A NEW RECT WITH NEGATIVE WIDTH (OR HEIGHT) (CT/44)
#[test]
fn tdd_54_a_right_click_mid_draw_leaves_one_whole_rect() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let radius = "10";
    `interrupted_draw`

    assert_eq!(doc.nodes.len(), 1);
    let id = 0;
    ` ./node-xml.sh ${v}xml_ `
    assert!(xml.contains(r#"width="90" height="90""#), "{}", xml);

    // with the rect done, a right-click on the canvas counts again
    let screen = vec2(TREE_W + 50.0, 50.0);
    let (left, right) = (false, true);
    let busy = from.is_some();
    ` ./canvas-press.sh ${v}press_ `
    assert!(canvas_right_click);
}

// TDD TEST 55 - RIGHT-CLICK INTERRUPTING RECT DRAW THEN LEFT-CLICK DISMISS
// AND THEN TRY TO SELECT ORIGINAL RECTANGLE SHOULD RESULT IN A SELECTION
#[test]
fn tdd_55_a_rect_drawn_through_a_right_click_can_be_selected() {
    let mut doc = Doc::default();
    let mut from: Option<Vec2> = None;
    let radius = "10";
    `interrupted_draw`

    ` ./attr-nums.sh ${v}nums_ `
    ` ./mouse-rects.sh ${v}rects_ `
    ` ./spatial-index.sh ${v}index_ `
    let mut selection = Selection::default();
    let (corner, opposite) = (vec2(0.0, 0.0), vec2(750.0, 750.0));
    ` ./rect-select.sh ${v}rsel_ `
    assert_eq!(doc.nodes.len(), 1);
    assert_eq!(selection.ids, vec![0]);
}
EOF
