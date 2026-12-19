#!/bin/bash

# rect-select-shows: whether the rect a drag selects with is drawn for the
# press now down.
#
#   input:   Mode   u8, the mode (0-9)
#   input:   Grab   Option<Selection>, the selection a drag from this press
#                   would move (move-start.sh, decided at the press)
#   input:   Resize Option<Resize>, the corner a drag from this press would
#                   resize (resize-start.sh, decided at the press)
#   output:  Shows  bool (declared here)
#
# Only in select mode (in a two-click mode the press is a shape's, and the
# shape shows instead), and only for a press that won't move the selection
# or resize a rect.
# The move is decided at the press, so a drag on a node never flashes the
# rect before it moves; on empty space the rect shows from the press on.

v=$1
# maps
. ${NSMAP}/bind ${v} Mode Grab Resize Shows

cat << EOF

    // select mode, and a press that won't move or resize anything
    let ${!shows} = ${!mode} == 0 && ${!grab}.is_none() && ${!resize}.is_none();

EOF
