#!/bin/bash

# doc-xml: a whole page as SVG text, for a save or a copy (the old web app's
# nds2xml, which the old save and copy buttons wrote out, devbox@df9a465).
#
#   input:   Doc  &Doc
#   output:  Xml  String (declared here)
#
# Written back as the file had it: the head (prolog, comments, <svg ...>),
# each node with the raw text before it, its children inside it (a <g> keeps
# its nesting), then the tail (</svg> and what follows). A node read from the
# file whose tag and attributes haven't changed keeps its start tag as
# written, and one whose text hasn't changed its end tag and text, so an
# untouched file comes out byte for byte. A changed node is written fresh,
# its attributes in order (as node-xml.sh does); a node gram made goes on its
# own line, indented like the sibling before it, or one step in from a new
# <g> that holds it. A Doc with no head gets a plain <svg> with its root
# attributes.

v=$1
# maps
. ${NSMAP}/bind ${v} Doc Xml

cat << EOF

    // an empty <svg/> that has nodes now opens up to hold them
    let ${v}reopened = ${!doc}.head.ends_with("/>") && !${!doc}.nodes.is_empty();
    let mut ${!xml} = if ${!doc}.head.is_empty() {
        let mut head = "<svg".to_string();
        for (name, value) in ${!doc}.root_attrs.iter() {
            head.push_str(&format!(" {}=\"{}\"", name, value));
        }
        head.push('>');
        head
    } else if ${v}reopened {
        format!("{}>", ${!doc}.head.trim_end_matches("/>"))
    } else {
        ${!doc}.head.clone()
    };
    let ${v}tail = if ${!doc}.head.is_empty() {
        "\n</svg>\n".to_string()
    } else if ${v}reopened {
        format!("\n</svg>{}", ${!doc}.tail)
    } else {
        ${!doc}.tail.clone()
    };

    // the nodes in order, each container closed once its children are out
    // (the pass after the last node closes the ones still open)
    let mut ${v}open: Vec<usize> = vec![];
    // the raw text written before each node
    let mut ${v}leads: Vec<String> = vec![];
    for i in 0..=${!doc}.nodes.len() {
        let node = ${!doc}.nodes.get(i);
        while let Some(&top) = ${v}open.last()
            && (node.is_none() || Some(top) != node.and_then(|node| node.parent))
        {
            // its text and end tag, as written if unchanged
            let closing = &${!doc}.nodes[top];
            let end = match closing.src.as_ref() {
                Some(src) if src.tag == closing.tag && src.text == closing.text => src.end.clone(),
                Some(src) if closing.tag != "text" => {
                    // a renamed container: its own end tag after its last whitespace
                    let ws = &src.end[..src.end.rfind("</").unwrap_or(0)];
                    format!("{}</{}>", ws, closing.tag)
                }
                // a new <g>: its end tag on its own line, under its start tag
                None if closing.tag != "text" => format!("{}</{}>", ${v}leads[top], closing.tag),
                _ => format!("{}</{}>", closing.text, closing.tag),
            };
            ${!xml}.push_str(&end);
            ${v}open.pop();
        }
        if let Some(node) = node {
            let lead = match node.src.as_ref() {
                Some(src) => src.lead.clone(),
                // a new node: the whitespace before the sibling before it,
                // else a step in from the new <g> around it
                None => ${!doc}.nodes[..i]
                    .iter()
                    .rev()
                    .filter(|sibling| sibling.parent == node.parent)
                    .find_map(|sibling| sibling.src.as_ref().map(|src| src.lead.clone()))
                    .filter(|lead| !lead.is_empty() && lead.trim().is_empty())
                    .or_else(|| {
                        node.parent
                            .filter(|parent| ${!doc}.nodes[*parent].src.is_none())
                            .map(|parent| format!("{}    ", ${v}leads[parent]))
                    })
                    .unwrap_or_else(|| "\n".to_string()),
            };
            ${!xml}.push_str(&lead);
            ${v}leads.push(lead);
            // <a/>, or a node with an end tag (children or text)
            let empty = match node.src.as_ref() {
                Some(src) => src.empty,
                None => {
                    node.tag != "text" && ${!doc}.nodes.get(i + 1).is_none_or(|next| next.parent != Some(i))
                }
            };
            // the start tag, as written if unchanged
            if let Some(src) = node.src.as_ref()
                && src.tag == node.tag
                && src.attrs == node.attrs
            {
                ${!xml}.push_str(&src.start);
            } else {
                ${!xml}.push_str(&format!("<{}", node.tag));
                for (name, value) in node.attrs.iter() {
                    ${!xml}.push_str(&format!(" {}=\"{}\"", name, value));
                }
                ${!xml}.push_str(if empty { "/>" } else { ">" });
            }
            if !empty {
                ${v}open.push(i);
            }
        }
    }
    ${!xml}.push_str(&${v}tail);

EOF
