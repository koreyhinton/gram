#!/bin/bash

# paste: what the clipboard held joins the page, selected (Ctrl-V; the old
# issuePaste, act.svg@e1d6cc2).
#
#   input:         Pasted     &Doc, the clipboard's svg, already moved to the
#                             mouse (paste-at.sh, nudge.sh)
#   input/output:  Doc        Doc, the page
#   input/output:  Selection  Selection
#
# Every pasted node is appended after the page's, as a new node (no
# source), keeping its own nesting: a pasted <g> stays the parent of what it
# held, and a node at the pasted root goes to the page's root. The pasted
# shapes become the selection, in order, so the last one (the node that was
# being edited when they were copied) is the one being edited.

v=$1
# maps
. ${NSMAP}/bind ${v} Pasted Doc Selection

cat << EOF

    // the pasted nodes after the page's, then selected
    let ${v}base = ${!doc}.nodes.len();
    ${!selection}.ids.clear();
    ${!selection}.group = None;
    for (at, node) in ${!pasted}.nodes.iter().enumerate() {
        ${!doc}.nodes.push(Node { parent: node.parent.map(|parent| parent + ${v}base), src: None, ..node.clone() });
        if SHAPE_TAGS.contains(&node.tag.as_str()) {
            ${!selection}.ids.push(${v}base + at);
        }
    }

EOF
