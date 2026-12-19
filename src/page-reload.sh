#!/bin/bash

# page-reload: a page whose file was saved in the editor, as the file now is
# (the old xeEditor's backgroundUpdate, act.svg@2d7f062).
#
#   input/output:  Page     Page
#   input:         Doc      Doc, the file as parsed now (svg-load.sh)
#   input:         Index    rstar::RTree<SpatialEntry>, its click boxes
#   input:         Error    Option<String>, why it couldn't be read or parsed
#   output:        Before   Option<Doc> (declared here), the page it replaced,
#                           for the caller to push onto the undo history
#   output:        Refused  Option<String> (declared here), why the page was
#                           kept as it was
#
# A file that can't be read or parsed changes nothing on the page: the
# drawing stays until a later save is good, and Refused says why. The page is
# then dirty whatever it holds, since it isn't what the file says. A page that
# had no drawing to keep (it opened with an error) shows the new error.
# Otherwise the page becomes the file, with nothing selected and no unsaved
# changes.

v=$1
# maps
. ${NSMAP}/bind ${v} Page Doc Index Error Before Refused

cat << EOF

    // the file onto the page, unless it's broken and there's a drawing to keep
    let mut ${!before}: Option<Doc> = None;
    let mut ${!refused}: Option<String> = None;
    if ${!error}.is_some() && ${!page}.error.is_none() {
        ${!refused} = ${!error};
        // no page equals an empty Doc, so undo can't clear dirty either
        ${!page}.saved = Doc::default();
        ${!page}.dirty = true;
    } else {
        if ${!page}.error.is_none() && ${!doc} != ${!page}.doc {
            ${!before} = Some(${!page}.doc.clone());
        }
        ${!page}.saved = ${!doc}.clone();
        ${!page}.doc = ${!doc};
        ${!page}.index = ${!index};
        ${!page}.error = ${!error};
        ${!page}.selection = Selection::default();
        ${!page}.draw_from = None;
        ${!page}.rect_select = None;
        ${!page}.dirty = false;
    }

EOF
