#!/bin/bash

# editor-cursor: the editor command that opens a new text with the cursor
# on its "?" (the old issueClick in mode 9 selected the "?" in its
# textarea, act.svg@7e85b1a; TDD TEST 31).
#
#   input:   Editor   &str, the editor command (from editor-pick)
#   input:   Xml      &str, the node as it is written to the file (node-xml)
#   output:  Command  String (declared here), the command to run
#
# The "?" is the first one in the node's text (after its start tag), found
# in the text that goes to the file, so attributes written before it (an
# id, say) count. Its line and column, from 1, go to editors that take them:
# emacs, emacsclient, micro and kak as +line:col, nano as +line,col, and vi,
# vim and nvim as '+call cursor(line, col)'. Any other editor (xdg-open, a
# script) gets the command as it was, since it would take the argument for a
# file. No "?": the command as it was.

v=$1
# maps
. ${NSMAP}/bind ${v} Editor Xml Command

cat << EOF

    // the "?" in the node's text: its line and column, from 1
    let ${v}text_at = ${!xml}.find('>').map(|at| at + 1).unwrap_or(${!xml}.len());
    let ${v}mark = ${!xml}[${v}text_at..].find('?').map(|at| at + ${v}text_at);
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
