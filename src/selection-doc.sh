#!/bin/bash

# selection-doc: the selected shapes as a page of their own, for the
# clipboard (Ctrl-C and Ctrl-X; the old manageKeyDownEvent,
# act.svg@e1d6cc2).
#
#   input:   Doc        &Doc, the page
#   input:   Selection  &Selection
#   output:  Clip       Doc (declared here)
#
# The page's root attributes (width, height, viewBox, namespaces), then what's
# selected, with no source, so doc-xml.sh writes a whole svg any program can
# read. A <g> whose shapes are all selected is copied whole: its attributes,
# its nested <g>s and everything else in it, in document order, so nothing in
# it paints over something new. Any other selected shape goes on its own, at
# the top level. They come in selection order, what holds the node being
# edited (the last selected) last: a paste puts the last shape at the mouse.

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Selection Clip

cat << EOF

    // the <g>s whose shapes are all selected
    let mut ${v}picked = vec![false; ${!doc}.nodes.len()];
    for id in ${!selection}.ids.iter().filter(|id| **id < ${!doc}.nodes.len()) {
        ${v}picked[*id] = true;
    }
    let mut ${v}whole: Vec<bool> = ${!doc}.nodes.iter().map(|node| node.tag == "g").collect();
    for (id, node) in ${!doc}.nodes.iter().enumerate() {
        let mut up = node.parent.filter(|_| SHAPE_TAGS.contains(&node.tag.as_str()) && !${v}picked[id]);
        while let Some(at) = up {
            ${v}whole[at] = false;
            up = ${!doc}.nodes[at].parent;
        }
    }
    // what to copy: each shape, or the outermost whole <g> around it, and the
    // place in the selection of the last shape it holds
    let mut ${v}places: Vec<Option<usize>> = vec![None; ${!doc}.nodes.len()];
    for (place, &id) in ${!selection}.ids.iter().enumerate().filter(|(_, id)| **id < ${!doc}.nodes.len()) {
        let mut unit = id;
        let mut up = ${!doc}.nodes[id].parent;
        while let Some(at) = up {
            unit = if ${v}whole[at] { at } else { unit };
            up = ${!doc}.nodes[at].parent;
        }
        ${v}places[unit] = Some(place);
    }
    let mut ${v}units: Vec<(usize, usize)> =
        ${v}places.iter().enumerate().filter_map(|(id, place)| place.map(|place| (place, id))).collect();
    ${v}units.sort_unstable();

    // the selection as a page of its own
    let mut ${!clip} = Doc { root_attrs: ${!doc}.root_attrs.clone(), ..Doc::default() };
    for (_, unit) in ${v}units {
        let base = ${!clip}.nodes.len();
        ${!clip}.nodes.push(Node { parent: None, src: None, ..${!doc}.nodes[unit].clone() });
        // a <g>'s nodes follow it, up to the next one outside it
        let mut at = unit + 1;
        while ${v}whole[unit] && ${!doc}.nodes.get(at).is_some_and(|node| node.parent.is_some_and(|up| up >= unit)) {
            let node = ${!doc}.nodes[at].clone();
            ${!clip}.nodes.push(Node { parent: node.parent.map(|up| up - unit + base), src: None, ..node });
            at += 1;
        }
    }

EOF
