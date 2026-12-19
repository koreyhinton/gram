#!/bin/bash

# delete-selection: the selected shapes leave the page (Ctrl-X after its
# copy, the old manageKeyDownEvent at act.svg@d74e2ad; and Backspace or
# Delete, which leave the clipboard alone).
#
#   input/output:  Doc        Doc, the page
#   input/output:  Selection  Selection, empty after
#
# A <g> they leave empty goes with them, and so does the one around it if
# that empties it too. One with anything left in it stays, as does one that
# was empty already. Every other node keeps its parent (its index moves down
# past the deleted ones).

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Selection

cat << EOF

    // what goes: the selected nodes and the groups they empty. Backwards, so
    // a group is reached after everything inside it.
    let mut ${v}goes = vec![false; ${!doc}.nodes.len()];
    let mut ${v}had_nodes = ${v}goes.clone();
    let mut ${v}has_nodes = ${v}goes.clone();
    for (id, node) in ${!doc}.nodes.iter().enumerate().rev() {
        let emptied = node.tag == "g" && ${v}had_nodes[id] && !${v}has_nodes[id];
        ${v}goes[id] = emptied || ${!selection}.ids.contains(&id);
        if let Some(parent) = node.parent {
            ${v}had_nodes[parent] = true;
            ${v}has_nodes[parent] |= !${v}goes[id];
        }
    }
    // each kept node's new index, then the kept nodes with their parents moved
    let mut ${v}moved_to: Vec<Option<usize>> = vec![];
    let mut ${v}kept = 0usize;
    for goes in ${v}goes {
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
