#!/bin/bash

# editor-cursor: the editor command that opens a node with the cursor in its
# text: a new text on its "?" (the old issueClick in mode 9 selected the "?"
# in its textarea, act.svg@7e85b1a; TDD TEST 31), any other node at the start
# of its text, so an edit starts where the words are.
#
#   input:   Editor   &str, the editor command (from editor-pick)
#   input:   Xml      &str, the node as it is written to the file (node-xml)
#   input:   NewText  bool, a text just placed (mode 9), whose "?" to land on
#   output:  Command  String (declared here), the command to run
#
# The "?" is the first one in the node's text (after its start tag), found
# in the text that goes to the file, so attributes written before it (an
# id, say) count. A node with no text (<rect .../>) has no place to go. The
# place's line and column, from 1, go to editors that take them:
# emacs, emacsclient, micro and kak as +line:col, nano as +line,col, and vi,
# vim and nvim as '+call cursor(line, col)'. Any other editor (xdg-open, a
# script) gets the command as it was, since it would take the argument for a
# file. No "?" in a new text, or no text: the command as it was.

v=$1
# maps
. ${NSMAP}/bind ${v} Editor Xml NewText Command

cat << EOF

    // where the node's text starts (none for <rect .../>, whose start tag
    // ends the file), and the place: a new text's "?", else that start
    let ${v}text_at = ${!xml}.find('>').map(|at| at + 1).unwrap_or(${!xml}.len());
    let ${v}mark = if ${!new_text} {
        ${!xml}[${v}text_at..].find('?').map(|at| at + ${v}text_at)
    } else {
        (${v}text_at < ${!xml}.len()).then_some(${v}text_at)
    };
    let mut ${!command}: String = ${!editor}.to_string();
    if let Some(at) = ${v}mark {
        let before = &${!xml}[..at];
        let line = before.matches('\n').count() + 1;
        let column = before.rsplit('\n').next().unwrap_or("").chars().count() + 1;
        // the program, without its folder or arguments
        let program = ${!editor}.split_whitespace().next().unwrap_or("");
        let program = program.rsplit('/').next().unwrap_or(program);
        let place = match program {
            "emacs" | "emacsclient" | "micro" | "kak" => format!("+{}:{}", line, column),
            "nano" => format!("+{},{}", line, column),
            "vi" | "vim" | "nvim" => format!("'+call cursor({}, {})'", line, column),
            _ => String::new(),
        };
        ${!command} = if place.is_empty() { ${!command} } else { format!("{} {}", ${!editor}, place) };
    }

EOF
