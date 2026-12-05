#!/bin/bash

# selection-doc: the selected shapes as a page of their own, for the
# clipboard (Ctrl-C and Ctrl-X; the old manageKeyDownEvent,
# act.svg@e1d6cc2).
#
#   input:   Doc        &Doc, the page
#   input:   Selection  &Selection
#   output:  Clip       Doc (declared here)
#
# The page's root attributes (width, height, viewBox, namespaces), then each
# selected node in selection order, so the node being edited (the last
# selected) comes last: a paste puts that one at the mouse. Each is at the
# top level, with no source, so doc-xml.sh writes a whole svg any program
# can read, one node a line.

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Selection Clip

cat << EOF

    // the selection as a page of its own
    let ${!clip} = Doc {
        root_attrs: ${!doc}.root_attrs.clone(),
        nodes: ${!selection}
            .ids
            .iter()
            .filter_map(|id| ${!doc}.nodes.get(*id))
            .map(|node| Node { parent: None, src: None, ..node.clone() })
            .collect(),
        head: String::new(),
        tail: String::new(),
    };

EOF
