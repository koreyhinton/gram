#!/bin/bash

# mode-notice: the mode just picked, in a bar across the bottom of the canvas
# (from the tree panel to the right edge, just above the hint line) for a
# moment, in screen space (call it with the default camera).
#
#   input:  Mode   u8, the mode (0-9)
#   input:  Since  f64, seconds since the mode was picked
#
# each mode's name: "0 => Select Mode", "1 => Line Mode", "2 => Arrow Mode",
# "3 => Rect Mode", "4 => Rounded Rect Mode", "5 => Decision Node Mode",
# "6 => Initial Node Mode", "7 => Final Node Mode", "8 => Fork/Join Node
# Mode", "9 => Text Mode" (the old notifyTextArr), NOTICE_TEXT on NOTICE_BG,
# for MODE_NOTICE_SECS.

v=$1
# maps
. ${NSMAP}/bind ${v} Mode Since

cat << EOF

    // the mode's notice, while it's fresh
    if ${!since} < MODE_NOTICE_SECS {
        let text = match ${!mode} {
            0 => "0 => Select Mode".to_string(),
            1 => "1 => Line Mode".to_string(),
            2 => "2 => Arrow Mode".to_string(),
            3 => "3 => Rect Mode".to_string(),
            4 => "4 => Rounded Rect Mode".to_string(),
            5 => "5 => Decision Node Mode".to_string(),
            6 => "6 => Initial Node Mode".to_string(),
            7 => "7 => Final Node Mode".to_string(),
            8 => "8 => Fork/Join Node Mode".to_string(),
            9 => "9 => Text Mode".to_string(),
            other => format!("{} => Coming Soon", other),
        };
        // the bar: the text with 6 px around it, above the hint line
        let bar_h = NOTICE_PX as f32 + 12.0;
        let top = screen_height() - 64.0 - bar_h;
        draw_rectangle(TREE_W, top, screen_width() - TREE_W, bar_h, NOTICE_BG);
        draw_text(&text, TREE_W + 12.0, top + bar_h - 9.0, NOTICE_PX as f32, NOTICE_TEXT);
    }

EOF
