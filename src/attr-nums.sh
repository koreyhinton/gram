#!/bin/bash

# attr-nums: the numbers in each node's attributes, as the old web app read
# them (JS parseFloat).
#
#   input:   Nodes  Vec<Node>, or any list of them
#   output:  Nums   Vec<Vec<Vec<f64>>> (declared here): per node, per
#                   attribute in its order, the numbers it holds
#
# points holds several numbers, split on commas and spaces; any other
# attribute holds one. A number is the longest one at the start of the value,
# after any whitespace, so "10px" is 10 and "1.5e1" is 15. A value with no
# number at the start is 0 (JS gave NaN, or -999 for a missing attribute; see
# PLAN.md's decisions log). Run it before mouse-rects, map and nudge, which
# take Nums, and again after anything changes an attribute.

v=$1
# maps
. ${NSMAP}/bind ${v} Nodes Nums

cat << EOF

    // each attribute's numbers, as JS parseFloat read them
    let mut ${!nums}: Vec<Vec<Vec<f64>>> = vec![];
    for ${v}node in ${!nodes}.iter() {
        let mut node_nums: Vec<Vec<f64>> = vec![];
        for (name, value) in ${v}node.attrs.iter() {
            let parts: Vec<&str> = if name == "points" {
                value
                    .split(|c: char| c == ',' || c.is_whitespace())
                    .filter(|part| !part.is_empty())
                    .collect()
            } else {
                vec![value.as_str()]
            };
            let mut attr_nums: Vec<f64> = vec![];
            for part in parts {
                let text = part.trim_start();
                let bytes = text.as_bytes();
                let mut end = 0usize;
                let mut number_end = 0usize;
                let mut has_digits = false;
                if end < bytes.len() && (bytes[end] == b'+' || bytes[end] == b'-') {
                    end += 1;
                }
                while end < bytes.len() && bytes[end].is_ascii_digit() {
                    end += 1;
                    has_digits = true;
                    number_end = end;
                }
                if end < bytes.len() && bytes[end] == b'.' {
                    end += 1;
                    while end < bytes.len() && bytes[end].is_ascii_digit() {
                        end += 1;
                        has_digits = true;
                        number_end = end;
                    }
                }
                // an exponent only counts with digits after it ("1e" is 1)
                if has_digits && end < bytes.len() && (bytes[end] == b'e' || bytes[end] == b'E') {
                    let mut exp_end = end + 1;
                    if exp_end < bytes.len() && (bytes[exp_end] == b'+' || bytes[exp_end] == b'-') {
                        exp_end += 1;
                    }
                    while exp_end < bytes.len() && bytes[exp_end].is_ascii_digit() {
                        exp_end += 1;
                        number_end = exp_end;
                    }
                }
                attr_nums.push(text[..number_end].parse::<f64>().unwrap_or(0.0));
            }
            node_nums.push(attr_nums);
        }
        ${!nums}.push(node_nums);
    }

EOF
