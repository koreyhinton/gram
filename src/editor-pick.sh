#!/bin/bash

# editor-pick: the editor command, from the environment.
#
#   input:   Search  Option<std::ffi::OsString>, the folders to look for gedit
#                    in, as $PATH lists them (main.sh passes $PATH)
#   output:  Editor  String (declared here), a shell command that takes the
#                    file as its last argument
#
# gram's own setting first, then the ones other programs share (as git
# does): the first of $GRAM_EDITOR, $VISUAL and $EDITOR that is set and not
# blank. A command may carry arguments ("emacsclient -c"). Else the desktop:
# "gedit --wait" when Search holds a gedit (--wait keeps it running until
# the file is closed, so gram sees the edit end), else xdg-open, which hands
# the file off and returns at once. Looked up on each call: a few file
# checks, done only when an edit opens.

v=$1
# maps
. ${NSMAP}/bind ${v} Search Editor

cat << EOF

    // the desktop's editor, when no variable names one: a waited gedit, else xdg-open
    let ${v}gedit = ${!search}
        .as_ref()
        .is_some_and(|folders| std::env::split_paths(folders).any(|folder| folder.join("gedit").is_file()));
    let ${v}desktop = if ${v}gedit { "gedit --wait" } else { "xdg-open" };
    // the editor: \$GRAM_EDITOR, then \$VISUAL, then \$EDITOR, else the desktop's
    let ${!editor}: String = ["GRAM_EDITOR", "VISUAL", "EDITOR"]
        .iter()
        .filter_map(|name| std::env::var(name).ok())
        .find(|value| !value.trim().is_empty())
        .unwrap_or_else(|| ${v}desktop.to_string());

EOF
