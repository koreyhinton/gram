#!/bin/bash

# page-read: the SVG text of a page being opened.
#
#   input:   Path      &std::path::Path, the page (START_PATH: the start page)
#   input:   NewPage   Option<&std::path::Path>, the page gram was asked to
#                      make: gram new.svg, with no such file yet
#   input:   StartSvg  &str, the start page's SVG, built into gram
#   output:  Text      String (declared here), empty when it can't be read
#   output:  Error     Option<String> (declared here), why it can't be read
#   output:  Unsaved   bool (declared here), true for a blank new page, which
#                      has no file until it's saved
#
# Only NewPage may be missing: any other file that's gone is an error. If its
# file has turned up since gram started, that's read like any other.

v=$1
# maps
. ${NSMAP}/bind ${v} Path NewPage StartSvg Text Error Unsaved

cat << EOF

    // the start page, the file, or a blank page for a new one
    let mut ${!unsaved} = false;
    let (${!text}, ${!error}): (String, Option<String>) = if ${!path} == std::path::Path::new(START_PATH) {
        (${!start_svg}.to_string(), None)
    } else {
        match std::fs::read_to_string(${!path}) {
            Ok(text) => (text, None),
            Err(err) if err.kind() == std::io::ErrorKind::NotFound && ${!new_page} == Some(${!path}) => {
                ${!unsaved} = true;
                (BLANK_PAGE.to_string(), None)
            }
            Err(err) => (String::new(), Some(err.to_string())),
        }
    };

EOF
