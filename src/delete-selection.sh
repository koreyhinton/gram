#!/bin/bash

# delete-selection: the selected shapes leave the page (Ctrl-X after its
# copy, the old manageKeyDownEvent at act.svg@d74e2ad; and Backspace or
# Delete, which leave the clipboard alone).
#
#   input/output:  Doc        Doc, the page
#   input/output:  Selection  Selection, empty after
#
# Only the selected nodes go: a <g> they leave empty stays, and every other
# node keeps its parent (its index moves down past the deleted ones).

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Selection

cat << EOF

    // each kept node's new index, then the kept nodes with their parents moved
    let mut ${v}moved_to: Vec<Option<usize>> = vec![];
    let mut ${v}kept = 0usize;
    for id in 0..${!doc}.nodes.len() {
        let goes = ${!selection}.ids.contains(&id);
        ${v}moved_to.push(if goes { None } else { Some(${v}kept) });
        ${v}kept += if goes { 0 } else { 1 };
    }
    let ${v}old_nodes = std::mem::take(&mut ${!doc}.nodes);
    for (id, node) in ${v}old_nodes.into_iter().enumerate() {
        if ${v}moved_to[id].is_some() {
            let parent = node.parent.and_then(|parent| ${v}moved_to[parent]);
            ${!doc}.nodes.push(Node { parent, ..node });
        }
    }
    ${!selection} = Selection::default();

EOF
