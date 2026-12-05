#!/bin/bash

# editor-waits: whether an editor command keeps running until the file is
# closed, so its exit means the edit is over, however soon it comes.
#
#   input:   Editor  &str, the editor command (from editor-pick)
#   output:  Waits   bool (declared here)
#
# It waits when it asks to (a --wait, -w or --block flag: gedit --wait, code
# --wait, subl -w, kate --block), or when the program is one that edits in
# place until it's done: emacs, emacsclient (unless -n or --no-wait), vi,
# vim, nvim or nano. Anything else (xdg-open, emacsclient -n, a script) may
# hand the file off and return at once, so node-edit-check.sh and main.sh
# take a quick exit with the file unchanged for a hand-off and keep
# watching for a save (HANDOFF_SECS).

v=$1
# maps
. ${NSMAP}/bind ${v} Editor Waits

cat << EOF

    // the program, without its folder, and its arguments
    let ${v}words: Vec<&str> = ${!editor}.split_whitespace().collect();
    let ${v}program = ${v}words.first().map(|word| word.rsplit('/').next().unwrap_or(word)).unwrap_or("");
    let ${v}asks = ${v}words.iter().skip(1).any(|word| ["--wait", "-w", "--block"].contains(word));
    let ${v}no_wait = ${v}words.iter().skip(1).any(|word| ["-n", "--no-wait"].contains(word));
    let ${v}in_place = ["emacs", "emacsclient", "vi", "vim", "nvim", "nano"].contains(&${v}program);
    let ${!waits} = ${v}asks || (${v}in_place && !${v}no_wait);

EOF
