#!/bin/bash

# ctrl-keys: what this frame's Ctrl chord asks for.
#
#   input:   Presses  Vec<KeyCode>, this frame's key presses (key-presses.sh)
#   input:   Ctrl     bool, whether a Ctrl key is down
#   input:   Shift    bool, whether a Shift key is down
#   input:   Editing  bool, the editor is open
#   input:   Held     bool, a left press on the canvas is still down
#   output:  Action   Option<CtrlAction> (declared here)
#
# With Ctrl down: Z undoes, Shift+Z and Y redo, A selects all, S saves,
# Shift+C copies the whole page, C copies the selection, X cuts it and V
# pastes. Backspace or Delete deletes the selection, Ctrl down or not. Any
# other key, or a letter without Ctrl: Action is None. So is every chord
# while the editor is open, whose own keys they are (CT/42, act.svg@6669c7c:
# a paste into the node's text isn't a paste of nodes). While a press is held,
# only a save or a copy counts: a drag keeps its nodes by index (Page.grab),
# so a delete or an undo under it would leave it moving other nodes.

v=$1
# maps
. ${NSMAP}/bind ${v} Presses Ctrl Shift Editing Held Action

cat << EOF

    // a Ctrl chord pressed this frame
    let mut ${!action}: Option<CtrlAction> = None;
    if ${!ctrl} {
        for key in ${!presses}.iter() {
            match key {
                KeyCode::Z if ${!shift} => ${!action} = Some(CtrlAction::Redo),
                KeyCode::Z => ${!action} = Some(CtrlAction::Undo),
                KeyCode::Y => ${!action} = Some(CtrlAction::Redo),
                KeyCode::A => ${!action} = Some(CtrlAction::SelectAll),
                KeyCode::S => ${!action} = Some(CtrlAction::Save),
                KeyCode::C if ${!shift} => ${!action} = Some(CtrlAction::CopyPage),
                KeyCode::C => ${!action} = Some(CtrlAction::Copy),
                KeyCode::X => ${!action} = Some(CtrlAction::Cut),
                KeyCode::V => ${!action} = Some(CtrlAction::Paste),
                _ => {}
            }
        }
    }
    // Backspace and Delete need no Ctrl
    for key in ${!presses}.iter() {
        if matches!(key, KeyCode::Backspace | KeyCode::Delete) {
            ${!action} = Some(CtrlAction::Delete);
        }
    }
    // the editor has the keys while it's open
    if ${!editing} {
        ${!action} = None;
    }
    // a held press keeps the nodes and the selection as they are
    let ${v}reads_only = matches!(
        ${!action},
        Some(CtrlAction::Save) | Some(CtrlAction::CopyPage) | Some(CtrlAction::Copy)
    );
    if ${!held} && !${v}reads_only {
        ${!action} = None;
    }

EOF
