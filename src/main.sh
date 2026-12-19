#!/bin/bash

v=${1:-mn_}
# maps
export ${v}args_Arg=\&arg
export ${v}args_Root=root
export ${v}args_Open=open
export ${v}args_Error=arg_error

export ${v}scan_Root=root.as_path\(\)
export ${v}scan_NewPage=new_page.as_deref\(\)
export ${v}scan_Limit=scan_limit
export ${v}scan_Cut=scan_cut
export ${v}scan_Entries=entries

export ${v}click_Entries=ws.entries
export ${v}click_Collapsed=ws.collapsed
export ${v}click_Scroll=ws.scroll
export ${v}click_Selected=open_path.as_deref\(\)
export ${v}click_Clicked=clicked
export ${v}click_EditFile=edit_file

# a file read from disk (a page opening, a page reloading, a node edit)
export ${v}load_Text=svg_text
export ${v}read_Path=path.as_path\(\)
export ${v}read_NewPage=new_page.as_deref\(\)
export ${v}read_StartSvg=START_SVG
export ${v}read_Text=svg_text
export ${v}read_Error=read_error
export ${v}read_Unsaved=unsaved
export ${v}load_Doc=doc
export ${v}load_Error=load_error
export ${v}nums_Nodes=doc.nodes
export ${v}nums_Nums=nums
export ${v}rects_Nodes=doc.nodes
export ${v}rects_Nums=nums
export ${v}index_Doc=doc
export ${v}index_Index=index

# the editor
export ${v}pick_Search=std::env::var_os\(\"PATH\"\)
export ${v}pick_Editor=editor
# whether the editor's exit ends the edit, however soon
export ${v}waits_Editor=editor
export ${v}waits_Waits=waits
export ${v}open_Editor=\&editor
export ${v}open_Path=path.as_path\(\)
export ${v}open_Child=child
export ${v}open_Error=open_error
export ${v}poll_Child=job.child
export ${v}poll_Exited=exited
export ${v}poll_Failed=failed
export ${v}watch_Path=job.path.as_path\(\)
export ${v}watch_Stamp=job.stamp
export ${v}watch_Changed=changed
export ${v}check_Path=job.path.as_path\(\)
export ${v}check_Written=job.written.as_str\(\)
export ${v}check_Exited=exited
export ${v}check_Elapsed=elapsed
export ${v}check_Saved=changed
export ${v}check_Watching=job.watching
export ${v}check_Waits=job.waits
export ${v}check_Outcome=outcome

# a node edit: the node out as XML, the edit back in, carried over to the
# other selected nodes, then the page's boxes and R-tree again
export ${v}xml_Node=\(\&page.doc.nodes[edit_id]\)
export ${v}xml_Xml=xml
export ${v}apply_Edited=\(\&doc.nodes[0]\)
export ${v}apply_Target=page.doc.nodes[edit_id]
export ${v}enums_Nodes=[\&before,\&after]
export ${v}enums_Nums=edit_nums
export ${v}map_EditNums=edit_nums
export ${v}map_Nums=nums
export ${v}map_Before=\(\&before\)
export ${v}map_After=\(\&after\)
export ${v}map_Others=\(\&others\)
export ${v}map_Nodes=page.doc.nodes
export ${v}pnums_Nodes=page.doc.nodes
export ${v}pnums_Nums=nums
export ${v}prects_Nodes=page.doc.nodes
export ${v}prects_Nums=nums
export ${v}pindex_Doc=page.doc
export ${v}pindex_Index=index

# a click on the canvas
export ${v}hit_Doc=page.doc
export ${v}hit_Index=page.index
export ${v}hit_Pos=world
export ${v}hit_Hit=hit
export ${v}sel_Selection=page.selection
export ${v}sel_Hit=hit
export ${v}group_Doc=page.doc
export ${v}group_Hit=hit
export ${v}group_Selection=page.selection
# a press on the canvas, not the tree (canvas-press)
export ${v}press_Mouse=mouse
export ${v}press_Editing=editing
export ${v}press_Click=canvas_click
export ${v}press_RightClick=canvas_right_click
# a press in select mode: a click, or a drag that selects with a rect
export ${v}rsmove_From=press.from
export ${v}rsmove_Pos=mouse_world
export ${v}rsmove_Zoom=page.canvas.zoom
export ${v}rsmove_Drag=press.drag
# a drag in select mode that moves the selection (gh-17)
export ${v}mstart_Doc=page.doc
export ${v}mstart_Index=page.index
export ${v}mstart_From=world
export ${v}mstart_Hit=hit
export ${v}mstart_Selection=grab
export ${v}mstart_Moving=grab_moves
# the rect select shows for a press that won't move (rect-select-shows)
export ${v}shows_Mode=ws.mode
export ${v}shows_Grab=page.grab
export ${v}shows_Resize=page.resizing
# a drag on a shape's corner or end resizes it (CT/50)
export ${v}rstart_Doc=page.doc
export ${v}rstart_Pos=world
export ${v}rstart_Zoom=page.canvas.zoom
export ${v}rstart_Hit=hit
export ${v}rstart_Selection=page.selection
export ${v}rstart_Resize=corner
export ${v}resize_Resize=resizing
export ${v}resize_From=press.from
export ${v}resize_Pos=mouse_world
export ${v}resize_History=page.history
export ${v}resize_Doc=page.doc
export ${v}resize_Selection=page.selection
export ${v}resize_Nums=nums
export ${v}resize_Resized=resized
export ${v}resize_Shaft=shaft
export ${v}shows_Shows=shows_rect
export ${v}mdelta_From=press.from
export ${v}mdelta_Pos=mouse_world
export ${v}mdelta_Moved=\(\*moved\)
export ${v}mdelta_Delta=move_delta
export ${v}mnudge_History=page.history
export ${v}mnudge_Doc=page.doc
export ${v}mnudge_Selection=page.selection
export ${v}mnudge_Delta=move_delta
export ${v}mnudge_Nums=nums
export ${v}rsel_Doc=page.doc
export ${v}rsel_Index=page.index
export ${v}rsel_From=press.from
export ${v}rsel_To=mouse_world
export ${v}rsel_Selection=page.selection
export ${v}rsdraw_From=press.from
export ${v}rsdraw_To=to
export ${v}rsdraw_Zoom=page.canvas.zoom
# a click in line mode
export ${v}line_Pos=world
export ${v}line_From=page.draw_from
export ${v}line_Nodes=page.doc.nodes
export ${v}line_Width=line_width
export ${v}arrow_Pos=world
export ${v}arrow_From=page.draw_from
export ${v}arrow_Nodes=page.doc.nodes
export ${v}arrow_Shaft=shaft
# every arrowhead: a new arrow's, or a resized one's
export ${v}head_Tail=tail
export ${v}head_Tip=tip
export ${v}head_Node=arrow
export ${v}rect_Pos=world
export ${v}rect_From=page.draw_from
export ${v}rect_Nodes=page.doc.nodes
export ${v}rect_Radius=rect_radius
# the preview of a shape half drawn: the same snippets, on a page of its own
export ${v}dline_Pos=mouse_world
export ${v}dline_From=draft_from
export ${v}dline_Nodes=doc.nodes
export ${v}dline_Width=line_width
export ${v}darrow_Pos=mouse_world
export ${v}darrow_From=draft_from
export ${v}darrow_Nodes=doc.nodes
export ${v}darrow_Shaft=shaft
export ${v}drect_Pos=mouse_world
export ${v}drect_From=draft_from
export ${v}drect_Nodes=doc.nodes
export ${v}drect_Radius=rect_radius
export ${v}ddraw_Doc=doc
export ${v}ddraw_Index=index
export ${v}ddraw_Canvas=page.canvas
export ${v}ddraw_Font=font.as_ref\(\)
export ${v}ddraw_Selection=draft_selection
# a one-click node, or a new text that opens in the editor
export ${v}node_Pos=world
export ${v}node_Mode=ws.mode
export ${v}node_Nodes=page.doc.nodes
export ${v}text_Pos=world
export ${v}text_Nodes=page.doc.nodes
export ${v}text_Selection=page.selection
export ${v}text_Mode=ws.mode
export ${v}text_Open=open_text
# Esc while the editor is open
export ${v}esc_Now=now
export ${v}esc_WarnedAt=job.warned_at
export ${v}esc_Drop=drop_edit
# Ctrl-S saves the page, Ctrl-Shift-C copies it
export ${v}dxml_Doc=\(\&page.doc\)
export ${v}dxml_Xml=page_xml
export ${v}save_Path=page.path.as_path\(\)
export ${v}save_Xml=\&page_xml
export ${v}save_Error=save_error
export ${v}ready_Pending=copy_pending.is_some\(\)
export ${v}ready_Ctrl=ctrl
export ${v}ready_C=is_key_down\(KeyCode::C\)
export ${v}ready_X=is_key_down\(KeyCode::X\)
export ${v}ready_Ready=copy_ready
# arrow keys: move the selection
export ${v}arrows_Events=key_events.events
export ${v}arrows_Shift=shift
export ${v}arrows_Delta=arrow_delta
export ${v}nudge_History=page.history
export ${v}nudge_Doc=page.doc
export ${v}nudge_Selection=page.selection
export ${v}nudge_Delta=arrow_delta
export ${v}nudge_Nums=nums
# undo: a snapshot before each change, and Ctrl-Z / Ctrl-Y / Ctrl-A
export ${v}push_History=page.history
export ${v}push_Doc=page.doc
# a file edit's save: the page again from its file
export ${v}reload_Page=page
export ${v}reload_Doc=doc
export ${v}reload_Index=index
export ${v}reload_Error=file_error
export ${v}reload_Before=replaced
export ${v}reload_Refused=refused
export ${v}fpush_History=page.history
export ${v}fpush_Doc=replaced
export ${v}step_History=page.history
export ${v}step_Doc=page.doc
export ${v}step_Saved=page.saved
export ${v}step_Back=back
export ${v}step_Dirty=page.dirty
export ${v}step_Stepped=stepped
export ${v}all_Doc=page.doc
export ${v}all_Selection=page.selection
# Ctrl-C, Ctrl-X: the selection as an svg for the clipboard
export ${v}sdoc_Doc=\(\&page.doc\)
export ${v}sdoc_Selection=\(\&page.selection\)
export ${v}sdoc_Clip=clip_doc
export ${v}cxml_Doc=\(\&clip_doc\)
export ${v}cxml_Xml=clip_xml
# Ctrl-X, Backspace, Delete
export ${v}del_Doc=page.doc
export ${v}del_Selection=page.selection
# Ctrl-V: the clipboard's svg, moved to the mouse, onto the page
export ${v}cload_Text=clip_text
export ${v}cload_Doc=pasted
export ${v}cload_Error=paste_error
export ${v}cnums_Nodes=pasted.nodes
export ${v}cnums_Nums=paste_nums
export ${v}pat_Pasted=\(\&pasted\)
export ${v}pat_Nums=paste_nums
export ${v}pat_Pos=paste_pos
export ${v}pat_Delta=paste_delta
export ${v}pnudge_History=paste_history
export ${v}pnudge_Doc=pasted
export ${v}pnudge_Selection=paste_all
export ${v}pnudge_Delta=paste_delta
export ${v}pnudge_Nums=paste_nums
export ${v}paste_Pasted=\(\&pasted\)
export ${v}paste_Doc=page.doc
export ${v}paste_Selection=page.selection
# a new text opens with the cursor on its "?"
export ${v}cur_Editor=editor
export ${v}cur_Xml=xml
export ${v}cur_NewText=open_new_text
export ${v}cur_Command=editor_at
# a drag in a two-click mode draws the whole shape
export ${v}drel_Press=press
export ${v}drel_From=page.draw_from
export ${v}drel_Pos=mouse_world
export ${v}drel_End=draw_end
# a click in rect mode places a pin (CT/58)
export ${v}pin_Press=pin_press
export ${v}pin_From=page.draw_from
export ${v}pin_Nodes=page.doc.nodes
export ${v}ctrl_Presses=presses
export ${v}ctrl_Ctrl=ctrl
export ${v}ctrl_Shift=shift
export ${v}ctrl_Editing=editing
export ${v}ctrl_Action=ctrl_action
export ${v}note_Doc=ws.pages[i].doc
export ${v}note_Note=note

export ${v}fit_Canvas=page.canvas
export ${v}fit_Left=TREE_W
export ${v}fit_Sheet=sheet
export ${v}sheet_Attrs=page.doc.root_attrs
export ${v}sheet_Sheet=sheet
export ${v}pan_Canvas=page.canvas
# the point on the page under the mouse: in the update, then for the draw
export ${v}world_Canvas=page.canvas
export ${v}world_Mouse=mouse
export ${v}world_World=mouse_world
# and where Ctrl-V pastes
export ${v}pworld_Canvas=page.canvas
export ${v}pworld_Mouse=Vec2::from\(mouse_position\(\)\)
export ${v}pworld_World=paste_pos
export ${v}grid_Canvas=page.canvas
export ${v}page_Canvas=page.canvas
export ${v}page_Sheet=sheet
export ${v}draw_Doc=page.doc
export ${v}draw_Index=page.index
export ${v}draw_Canvas=page.canvas
export ${v}draw_Font=font.as_ref\(\)
export ${v}draw_Selection=page.selection
export ${v}hud_Canvas=page.canvas
export ${v}hud_Title=title
export ${v}hud_Hints=hints
export ${v}hud_Outside=outside
export ${v}outside_Nodes=page.doc.nodes
export ${v}outside_Sheet=sheet
export ${v}outside_Outside=outside
export ${v}hints_Doc=page.doc
export ${v}hints_Selection=page.selection
export ${v}hints_Mode=ws.mode
export ${v}hints_Undo=can_undo
export ${v}hints_Dirty=page.dirty
export ${v}hints_Editing=editing
export ${v}hints_Corner=over_corner
export ${v}hints_Hints=hints

export ${v}tree_Entries=ws.entries
export ${v}tree_Collapsed=ws.collapsed
export ${v}tree_Scroll=ws.scroll
export ${v}tree_Pages=ws.pages
export ${v}tree_Selected=selected
export ${v}tree_Font=font.as_ref\(\)
export ${v}banner_Text=\&message
export ${v}notice_Mode=ws.mode
export ${v}keys_Events=key_events.events
export ${v}keys_Lost=lost_releases
export ${v}keys_Presses=presses
export ${v}notice_Since=since

cat << EOF

    #![allow(non_snake_case)]

    use macroquad::prelude::*;
    use std::sync::Mutex;

EOF

# the app's constants and types (Node, Doc, Canvas, Page, Workspace, ...)
./models.sh

cat << EOF

    // macroquad hands each raw key event to this (its EventHandler trait is
    // the only way to see key repeats)
    impl macroquad::miniquad::EventHandler for KeyEvents {
        fn update(&mut self) {}

        fn draw(&mut self) {}

        fn key_down_event(&mut self, key: KeyCode, _mods: macroquad::miniquad::KeyMods, repeat: bool) {
            self.events.push(KeyEvent::Down { key, repeat });
        }

        fn key_up_event(&mut self, key: KeyCode, _mods: macroquad::miniquad::KeyMods) {
            self.events.push(KeyEvent::Up { key });
        }
    }

    const USAGE: &str = "usage: gram [folder | file.svg]";

    // the page gram opens on when it isn't given one
    const START_SVG: &str = include_str!("../assets/start.svg");

    // where gram opens, worked out before the window opens: (the folder
    // whose tree is shown, the page to open first, how many folders to look in)
    static START: Mutex<Option<(std::path::PathBuf, Option<std::path::PathBuf>, usize)>> = Mutex::new(None);

    // Runs before the window opens, so a bad argument is reported without
    // flashing a window. Titles the window after the folder.
    fn window_conf() -> Conf {
        let args: Vec<String> = std::env::args().skip(1).collect();
        // with no argument, the current folder, opened on the start page
        let arg = args.first().cloned().unwrap_or_else(|| ".".to_string());
        if args.len() > 1 || arg == "-h" || arg == "--help" {
            eprintln!("{}", USAGE);
            std::process::exit(2);
        }

        ` ./workspace-args.sh ${v}args_ `

        if let Some(err) = arg_error {
            eprintln!("gram: {}: {}", arg, err);
            std::process::exit(1);
        }
        let folder = root
            .file_name()
            .map(|name| name.to_string_lossy().to_string())
            .unwrap_or_else(|| root.display().to_string());
        let open = if args.is_empty() { Some(std::path::PathBuf::from(START_PATH)) } else { open };
        // a folder that was asked for is searched whole
        let scan_limit = if open.is_none() { usize::MAX } else { SCAN_FOLDERS_MAX };
        *START.lock().unwrap() = Some((root, open, scan_limit));

        Conf {
            window_title: format!("{} - gram", folder),
            window_width: 1280,
            window_height: 900,
            high_dpi: true,
            sample_count: 4,
            ..Default::default()
        }
    }

    #[macroquad::main(window_conf)]
    async fn main() {
        let (root, open, scan_limit) = START.lock().unwrap().take().expect("window_conf sets where gram opens");
        // Liberation Serif: the same metrics as Times New Roman, the serif
        // font the diagrams' text was laid out in
        let font = load_ttf_font_from_bytes(include_bytes!("../assets/LiberationSerif-Regular.ttf")).ok();

        // gram new.svg: a page with no file until it's saved
        let start_path = std::path::PathBuf::from(START_PATH);
        let new_page = open.clone().filter(|path| *path != start_path && !path.exists());

        ` ./tree-scan.sh ${v}scan_ `

        // the page to open first: the one gram was given, else the tree's
        // first file, else the start page
        let mut to_open: Option<std::path::PathBuf> = open
            .or_else(|| entries.iter().find(|entry| !entry.is_dir).map(|entry| entry.path.clone()))
            .or_else(|| Some(start_path.clone()));
        // the start page is always there, above the folder
        let mut entries = entries;
        entries.insert(0, TreeEntry { path: start_path.clone(), name: START_PATH.to_string(), depth: 0, is_dir: false });
        let mut ws = Workspace {
            root,
            entries,
            collapsed: vec![],
            scroll: 0.0,
            pages: vec![],
            open: None,
            mode: 0,
            edit: None,
        };
        // the page whose edit button warned that its unsaved changes would
        // be replaced, and when (a second click within 5 seconds opens it)
        let mut file_warning: Option<(usize, f64)> = None;
        // an edit Esc twice dropped: what it was (a node, or a page's file
        // name) and when, for the banner
        let mut dropped: Option<(EditKind, String, f64)> = None;
        // what a save or a copy did, and when, for the banner
        let mut news: Option<(String, f64)> = scan_cut.then(|| {
            let note = format!(
                "a big folder: the tree shows only its nearest {} folders. To see them all: gram {}",
                SCAN_FOLDERS_MAX,
                ws.root.display()
            );
            (note, get_time())
        });
        // the system clipboard, opened on the first copy and kept open: on
        // X11 the copied text is served from it for as long as gram runs
        #[cfg(not(target_arch = "wasm32"))]
        let mut clipboard: Option<arboard::Clipboard> = None;
        // a copy waiting for the Ctrl chord to be let go (copy-ready.sh):
        // the text, and the page's file name for the banner
        let mut copy_pending: Option<(String, String)> = None;
        // a text just placed in text mode: open it in the editor next frame,
        // as Enter would
        let mut edit_new_text = false;
        // when the mode was last picked: at the start, as the old onStart
        // picked mode 0, so its notice shows first
        let mut mode_picked_at = get_time();
        // the raw key events, for keys whose release can go to the editor
        let input_subscriber = macroquad::input::utils::register_input_subscriber();
        let mut key_events = KeyEvents::default();
        let mut lost_releases: Vec<KeyCode> = vec![];
        let mut shown_cursor = miniquad::CursorIcon::Default;

        loop {
            // this frame's presses of the keys that start or restart an
            // editor (Enter, R): the editor takes the focus while the key is
            // held, so its release can go missing
            key_events.events.clear();
            macroquad::input::utils::repeat_all_miniquad_input(&mut key_events, input_subscriber);

            ` ./key-presses.sh ${v}keys_ `

            let open_path: Option<std::path::PathBuf> = ws.open.map(|i| ws.pages[i].path.clone());
            let editing = ws.edit.is_some();

            // the tree takes its clicks first; a file clicked there opens
            ` ./tree-click.sh ${v}click_ `
            if clicked.is_some() {
                to_open = clicked;
            }

            // open a page: one opened before comes back as it was left; a new
            // one is read, parsed and indexed, keeping any error to show
            if let Some(path) = to_open.take() {
                match ws.pages.iter().position(|page| page.path == path) {
                    Some(i) => ws.open = Some(i),
                    None => {
                        ` ./page-read.sh ${v}read_ `
                        ` ./svg-load.sh ${v}load_ `
                        ` ./attr-nums.sh ${v}nums_ `
                        ` ./mouse-rects.sh ${v}rects_ `
                        ` ./spatial-index.sh ${v}index_ `

                        ws.pages.push(Page {
                            path,
                            // a new page has no save, and no page equals an
                            // empty Doc, so undo can't clear dirty
                            saved: if unsaved { Doc::default() } else { doc.clone() },
                            doc,
                            index,
                            canvas: Canvas {
                                offset: Vec2::ZERO,
                                zoom: 1.0,
                                panning: false,
                                last_mouse: Vec2::from(mouse_position()),
                            },
                            error: read_error.or(load_error),
                            dirty: unsaved,
                            fitted: false,
                            selection: Selection::default(),
                            draw_from: None,
                            rect_select: None,
                            grab: None,
                            moving: None,
                            resizing: None,
                            history: History::default(),
                        });
                        ws.open = Some(ws.pages.len() - 1);
                    }
                }
            }

            // ---- the editor gram started, checked each frame ----
            // a node edit that came back changed: its XML
            let mut edited: Option<String> = None;
            // a file edit saw a save: reload the page
            let mut reload = false;
            // a file edit's editor exited (and didn't just hand the file off)
            let mut finished = false;
            let mut done = false;
            if let Some(job) = ws.edit.as_mut() {
                ` ./editor-poll.sh ${v}poll_ `
                if let Some(reason) = failed.clone() {
                    job.error = Some(reason);
                }
                // a node edit: its file when the editor exits, or, if the
                // editor handed it off (xdg-open), on the first save. The
                // file's stamp is kept every frame so only a later save counts.
                if job.kind == EditKind::Node && job.error.is_none() {
                    ` ./file-watch.sh ${v}watch_ `

                    let elapsed = get_time() - job.started;

                    ` ./node-edit-check.sh ${v}check_ `

                    match outcome {
                        NodeEditOutcome::Wait => {}
                        NodeEditOutcome::Unchanged => done = true,
                        NodeEditOutcome::Apply(text) => edited = Some(text),
                        NodeEditOutcome::Failed(err) => job.error = Some(err),
                    }
                }
                if job.kind == EditKind::File {
                    ` ./file-watch.sh ${v}watch_ `
                    reload = changed;
                    // stop with the editor, unless it handed the file off and
                    // returned at once; then keep watching until Esc
                    finished = exited && (job.waits || get_time() - job.started > HANDOFF_SECS);
                    // a new save is judged afresh
                    if reload && failed.is_none() {
                        job.error = None;
                    }
                }
            }

            // a node edit came back: it must be one element. Apply it to the
            // node being edited, carry it over to the other selected nodes,
            // then deselect all (the old onApplyEdits and onDone).
            if let Some(text) = edited {
                let svg_text = format!("<svg>{}</svg>", text);

                ` ./svg-load.sh ${v}load_ `

                let refused = match load_error {
                    Some(err) => Some(err),
                    None if doc.nodes.len() != 1 => {
                        Some(format!("the edit must be one element; it has {}", doc.nodes.len()))
                    }
                    None => None,
                };
                let job_page = ws.edit.as_ref().map(|job| job.page).unwrap_or(0);
                let before = ws.edit.as_ref().and_then(|job| job.before.clone());
                if let Some(reason) = refused
                    && let Some(job) = ws.edit.as_mut()
                {
                    job.error = Some(reason);
                } else if let Some(before) = before {
                    let page = &mut ws.pages[job_page];
                    if let Some(&edit_id) = page.selection.ids.last() {
                        // the edit and its map undo as one change
                        ` ./history-push.sh ${v}push_ `
                        ` ./node-apply.sh ${v}apply_ `

                        let after = page.doc.nodes[edit_id].clone();
                        let others: Vec<usize> = page.selection.ids[..page.selection.ids.len() - 1].to_vec();

                        ` ./attr-nums.sh ${v}enums_ `
                        ` ./attr-nums.sh ${v}pnums_ `
                        ` ./map.sh ${v}map_ `
                        ` ./attr-nums.sh ${v}pnums_ `
                        ` ./mouse-rects.sh ${v}prects_ `
                        ` ./spatial-index.sh ${v}pindex_ `

                        page.index = index;
                        page.selection = Selection::default();
                        page.dirty = true;
                    }
                    done = true;
                }
            }

            // a file edit saved: the page again, from disk, as it now is. One
            // that doesn't parse leaves the drawing as it was and says why
            if reload && let Some(job_page) = ws.edit.as_ref().map(|job| job.page) {
                let page = &mut ws.pages[job_page];
                let (svg_text, read_error) = match std::fs::read_to_string(&page.path) {
                    Ok(text) => (text, None),
                    Err(err) => (String::new(), Some(err.to_string())),
                };

                ` ./svg-load.sh ${v}load_ `
                ` ./attr-nums.sh ${v}nums_ `
                ` ./mouse-rects.sh ${v}rects_ `
                ` ./spatial-index.sh ${v}index_ `

                let file_error = read_error.or(load_error);

                ` ./page-reload.sh ${v}reload_ `

                // the page from before the reload can be undone back to
                if let Some(replaced) = replaced {
                    ` ./history-push.sh ${v}fpush_ `
                }
                if let Some(reason) = refused
                    && let Some(job) = ws.edit.as_mut()
                {
                    job.error = Some(format!("not reloaded: {}", reason));
                }
            }
            // a file edit ends with its editor, unless there's an error to show
            if finished && ws.edit.as_ref().is_some_and(|job| job.error.is_none()) {
                done = true;
            }
            if done {
                ws.edit = None;
            }

            // ---- keys ----
            // Esc: drop a refused edit or stop watching a file (once its
            // editor is gone); with the editor still open, the first Esc
            // warns and a second soon after drops the edit (stopping the
            // editor gram started); else deselect all (the old Done button)
            if is_key_pressed(KeyCode::Escape) {
                let stop = ws.edit.as_ref().is_some_and(|job| job.child.is_none());
                if stop {
                    ws.edit = None;
                } else if let Some(job) = ws.edit.as_mut() {
                    let now = get_time();

                    ` ./edit-escape.sh ${v}esc_ `

                    if drop_edit {
                        if let Some(mut running) = job.child.take() {
                            let _ = running.kill();
                            let _ = running.wait();
                        }
                        let path = match job.kind {
                            EditKind::Node => &job.path,
                            EditKind::File => &ws.pages[job.page].path,
                        };
                        let what = path.file_name().map(|name| name.to_string_lossy().to_string()).unwrap_or_default();
                        dropped = Some((job.kind, what, now));
                        ws.edit = None;
                    }
                }
                if !editing && let Some(i) = ws.open {
                    ws.pages[i].selection = Selection::default();
                    ws.pages[i].draw_from = None;
                    ws.pages[i].rect_select = None;
                }
            }

            // Ctrl-Z undoes, Ctrl-Y and Ctrl-Shift-Z redo, Ctrl-A selects
            // all (not while the editor is open, nor during a drag)
            let ctrl = is_key_down(KeyCode::LeftControl) || is_key_down(KeyCode::RightControl);
            let shift = is_key_down(KeyCode::LeftShift) || is_key_down(KeyCode::RightShift);
            let ${v}ctrl_Held = ws.open.is_some_and(|i| ws.pages[i].rect_select.is_some());

            ` ./ctrl-keys.sh ${v}ctrl_ `

            if let Some(i) = ws.open
                && ws.pages[i].error.is_none()
            {
                let page = &mut ws.pages[i];
                match ctrl_action {
                    Some(CtrlAction::Undo) | Some(CtrlAction::Redo) => {
                        let back = ctrl_action == Some(CtrlAction::Undo);

                        ` ./history-step.sh ${v}step_ `

                        if stepped {
                            ` ./attr-nums.sh ${v}pnums_ `
                            ` ./mouse-rects.sh ${v}prects_ `
                            ` ./spatial-index.sh ${v}pindex_ `

                            page.index = index;
                            page.selection = Selection::default();
                            page.draw_from = None;
                        }
                    }
                    Some(CtrlAction::SelectAll) => {
                        ` ./select-all.sh ${v}all_ `
                    }
                    Some(CtrlAction::Save) if page.path == start_path => {
                        let note = "the start page isn't saved: copy what you want, then paste it in a page of your own";
                        news = Some((note.to_string(), get_time()));
                    }
                    Some(CtrlAction::Save) => {
                        ` ./doc-xml.sh ${v}dxml_ `
                        ` ./page-save.sh ${v}save_ `

                        let name = page.path.file_name().map(|name| name.to_string_lossy().to_string()).unwrap_or_default();
                        match save_error {
                            None => {
                                page.saved = page.doc.clone();
                                page.dirty = false;
                                news = Some((format!("saved {}", name), get_time()));
                            }
                            Some(err) => news = Some((err, get_time())),
                        }
                    }
                    Some(CtrlAction::CopyPage) => {
                        ` ./doc-xml.sh ${v}dxml_ `

                        let name = page.path.file_name().map(|name| name.to_string_lossy().to_string()).unwrap_or_default();
                        copy_pending = Some((page_xml, name));
                    }
                    // the selection to the clipboard, once the chord is let
                    // go; a cut then takes it off the page
                    Some(CtrlAction::Copy) | Some(CtrlAction::Cut) if !page.selection.ids.is_empty() => {
                        ` ./selection-doc.sh ${v}sdoc_ `
                        ` ./doc-xml.sh ${v}cxml_ `

                        let count = page.selection.ids.len();
                        copy_pending = Some((clip_xml, format!("{} node{}", count, if count == 1 { "" } else { "s" })));
                        if ctrl_action == Some(CtrlAction::Cut) {
                            ` ./history-push.sh ${v}push_ `
                            ` ./delete-selection.sh ${v}del_ `
                            ` ./attr-nums.sh ${v}pnums_ `
                            ` ./mouse-rects.sh ${v}prects_ `
                            ` ./spatial-index.sh ${v}pindex_ `

                            page.index = index;
                            page.dirty = true;
                        }
                    }
                    // Backspace or Delete: off the page, the clipboard left alone
                    Some(CtrlAction::Delete) if !page.selection.ids.is_empty() => {
                        ` ./history-push.sh ${v}push_ `
                        ` ./delete-selection.sh ${v}del_ `
                        ` ./attr-nums.sh ${v}pnums_ `
                        ` ./mouse-rects.sh ${v}prects_ `
                        ` ./spatial-index.sh ${v}pindex_ `

                        page.index = index;
                        page.dirty = true;
                    }
                    // the clipboard's svg onto the page, its last shape at
                    // the mouse, selected
                    Some(CtrlAction::Paste) => {
                        #[cfg(not(target_arch = "wasm32"))]
                        let read: Result<String, String> = {
                            if clipboard.is_none() {
                                clipboard = arboard::Clipboard::new().ok();
                            }
                            match clipboard.as_mut() {
                                Some(board) => board.get_text().map_err(|err| err.to_string()),
                                None => Err("no system clipboard".to_string()),
                            }
                        };
                        #[cfg(target_arch = "wasm32")]
                        let read: Result<String, String> =
                            macroquad::miniquad::window::clipboard_get().ok_or_else(|| "the clipboard is empty".to_string());
                        let clip_text = read.unwrap_or_else(|err| err);

                        ` ./svg-load.sh ${v}cload_ `

                        let shapes = pasted.nodes.iter().filter(|node| SHAPE_TAGS.contains(&node.tag.as_str())).count();
                        if paste_error.is_none() && shapes > 0 {
                            ` ./mouse-world.sh ${v}pworld_ `

                            ` ./attr-nums.sh ${v}cnums_ `
                            ` ./paste-at.sh ${v}pat_ `

                            // move the pasted page on its own, before it joins
                            let mut paste_history = History::default();
                            let paste_all = Selection { ids: (0..pasted.nodes.len()).collect(), group: None };

                            ` ./nudge.sh ${v}pnudge_ `
                            ` ./history-push.sh ${v}push_ `
                            ` ./paste.sh ${v}paste_ `
                            ` ./attr-nums.sh ${v}pnums_ `
                            ` ./mouse-rects.sh ${v}prects_ `
                            ` ./spatial-index.sh ${v}pindex_ `

                            page.index = index;
                            page.dirty = true;
                        } else {
                            news = Some(("nothing to paste: the clipboard holds no svg shapes".to_string(), get_time()));
                        }
                    }
                    _ => {}
                }
            }

            // a page copy goes to the clipboard once the Ctrl chord is let go
            // (macroquad overwrites the clipboard while it is held)
            ` ./copy-ready.sh ${v}ready_ `

            if copy_ready && let Some((text, name)) = copy_pending.take() {
                    #[cfg(not(target_arch = "wasm32"))]
                    let copied: Result<(), String> = {
                        if clipboard.is_none() {
                            clipboard = arboard::Clipboard::new().ok();
                        }
                        match clipboard.as_mut() {
                            Some(board) => board.set_text(text).map_err(|err| err.to_string()),
                            None => Err("no system clipboard".to_string()),
                        }
                    };
                    #[cfg(target_arch = "wasm32")]
                    let copied: Result<(), String> = {
                        macroquad::miniquad::window::clipboard_set(&text);
                        Ok(())
                    };
                    news = Some((
                        match copied {
                            Ok(()) => format!("copied {} to the clipboard", name),
                            Err(err) => format!("couldn't copy {}: {}", name, err),
                        },
                        get_time(),
                    ));
            }

            // the arrow keys move the selection, a held key repeating; a run
            // of presses on one selection undoes as one
            ` ./arrow-delta.sh ${v}arrows_ `

            if !editing
                && arrow_delta != Vec2::ZERO
                && let Some(i) = ws.open
                && ws.pages[i].error.is_none()
                && !ws.pages[i].selection.ids.is_empty()
            {
                let page = &mut ws.pages[i];

                ` ./attr-nums.sh ${v}pnums_ `
                ` ./nudge.sh ${v}nudge_ `
                ` ./attr-nums.sh ${v}pnums_ `
                ` ./mouse-rects.sh ${v}prects_ `
                ` ./spatial-index.sh ${v}pindex_ `

                page.index = index;
                page.dirty = page.doc != page.saved;
            }

            // R: a refused edit goes back to the editor, as it was left
            let reopen = presses.contains(&KeyCode::R)
                && ws.edit.as_ref().is_some_and(|job| job.child.is_none() && job.error.is_some());
            if reopen && let Some(job) = ws.edit.as_mut() {
                let path = job.path.clone();

                ` ./editor-pick.sh ${v}pick_ `
                ` ./editor-waits.sh ${v}waits_ `
                ` ./editor-open.sh ${v}open_ `

                job.child = child;
                job.waits = waits;
                job.error = open_error;
                job.started = get_time();
                job.watching = false;
                lost_releases = get_keys_down().into_iter().collect();
            }

            // 0-9: the mode (0 selects; 1-9 draw: line, arrow, rect,
            // rounded rect, decision, initial, final node, fork/join, text).
            // A new mode drops a first click.
            let digits = [
                KeyCode::Key0, KeyCode::Key1, KeyCode::Key2, KeyCode::Key3, KeyCode::Key4,
                KeyCode::Key5, KeyCode::Key6, KeyCode::Key7, KeyCode::Key8, KeyCode::Key9,
            ];
            for (num, key) in digits.iter().enumerate() {
                if !editing && is_key_pressed(*key) {
                    ws.mode = num as u8;
                    mode_picked_at = get_time();
                    for page in ws.pages.iter_mut() {
                        page.draw_from = None;
                        page.rect_select = None;
                    }
                }
            }

            // Enter: the node being edited (the last selected) goes to the
            // editor as XML in a temp file
            let open_new_text = std::mem::take(&mut edit_new_text);
            let enter = presses.contains(&KeyCode::Enter) || presses.contains(&KeyCode::KpEnter) || open_new_text;
            if enter
                && !editing
                && let Some(job_page) = ws.open
                && let Some(&edit_id) = ws.pages[job_page].selection.ids.last()
            {
                let page = &ws.pages[job_page];

                ` ./node-xml.sh ${v}xml_ `

                let dir = std::env::temp_dir().join(format!("gram-{}", std::process::id()));
                // .xml, not .svg: one element isn't a whole svg, and editors
                // that show .svg as a picture (emacs's image-mode) would show
                // an empty box until switched to text
                let path = dir.join("node.xml");
                let written = std::fs::create_dir_all(&dir).and_then(|_| std::fs::write(&path, &xml));

                ` ./editor-pick.sh ${v}pick_ `

                // the cursor in the node's text: a new text's "?", else the
                // text's start
                ` ./editor-cursor.sh ${v}cur_ `
                let editor = editor_at;

                ` ./editor-waits.sh ${v}waits_ `
                ` ./editor-open.sh ${v}open_ `

                lost_releases = get_keys_down().into_iter().collect();
                ws.edit = Some(EditJob {
                    kind: EditKind::Node,
                    page: job_page,
                    path,
                    child,
                    written: xml,
                    before: Some(page.doc.nodes[edit_id].clone()),
                    stamp: None,
                    error: written.err().map(|err| err.to_string()).or(open_error),
                    started: get_time(),
                    warned_at: None,
                    watching: false,
                    waits,
                });
            }

            // the edit button: the page's own file goes to the editor, and
            // gram reloads the page on each save. A page with unsaved
            // changes warns first, since the file's text replaces them.
            if edit_file
                && !editing
                && let Some(job_page) = ws.open
            {
                let warned = file_warning.is_some_and(|(i, at)| i == job_page && get_time() - at < 5.0);
                if !ws.pages[job_page].path.exists() {
                    news = Some(("there's no file to edit yet: save the page first (Ctrl-S)".to_string(), get_time()));
                } else if ws.pages[job_page].dirty && !warned {
                    file_warning = Some((job_page, get_time()));
                } else {
                    file_warning = None;
                    let path = ws.pages[job_page].path.clone();

                    ` ./editor-pick.sh ${v}pick_ `
                    ` ./editor-waits.sh ${v}waits_ `
                    ` ./editor-open.sh ${v}open_ `

                    lost_releases = get_keys_down().into_iter().collect();
                    let mut job = EditJob {
                        kind: EditKind::File,
                        page: job_page,
                        path,
                        child,
                        written: String::new(),
                        before: None,
                        stamp: None,
                        error: open_error,
                        started: get_time(),
                        warned_at: None,
                        watching: false,
                        waits,
                    };
                    // the first look, so only later saves count
                    {
                        ` ./file-watch.sh ${v}watch_ `

                        let _ = changed;
                    }
                    ws.edit = Some(job);
                }
            }
            let editing = ws.edit.is_some();

            // a left press on the canvas (not the tree, not a pan) selects or
            // draws; a right click on the canvas selects a group
            let mouse = Vec2::from(mouse_position());
            let ${v}press_Left = is_mouse_button_pressed(MouseButton::Left);
            let ${v}press_Right = is_mouse_button_pressed(MouseButton::Right);
            let ${v}press_Space = is_key_down(KeyCode::Space);
            let ${v}press_Busy = ws
                .open
                .is_some_and(|i| ws.pages[i].rect_select.is_some() || ws.pages[i].draw_from.is_some());
            ` ./canvas-press.sh ${v}press_ `

            // the open page's update: its view, and what a click does to it
            if let Some(i) = ws.open {
                let page = &mut ws.pages[i];

                // the page sheet, from the file's root (its viewBox, width
                // and height), as other SVG viewers show it
                ` ./page-sheet.sh ${v}sheet_ `

                // fit once the window has its real size, and on F or Home
                let sized = screen_width() > 0.0 && screen_height() > 0.0;
                if sized && !page.fitted || is_key_pressed(KeyCode::F) || is_key_pressed(KeyCode::Home) {
                    ` ./canvas-fit.sh ${v}fit_ `
                    page.fitted = true;
                }

                // pan and zoom from the canvas, not the tree (a pan that
                // started on the canvas carries on over the tree)
                if mouse_position().0 >= TREE_W || page.canvas.panning {
                    ` ./canvas-update.sh ${v}pan_ `
                }

                // a press starts a click or a rect select; in a drawing mode
                // it starts or ends a shape (1 line, 2 arrow,
                // 3 rect, 4 rounded rect, 8 fork/join bar: two clicks, or a
                // drag; in rect mode a click is a pin) or places one (5 decision, 6 initial, 7 final node,
                // 9 text)
                let two_clicks = [1, 2, 3, 4, 8].contains(&ws.mode);
                let one_click = [5, 6, 7, 9].contains(&ws.mode);
                ` ./mouse-world.sh ${v}world_ `
                // where a shape is drawn to this frame: a click, or the end of
                // a drag that started one
                let mut draw_at: Option<Vec2> = None;
                // a click in rect mode, let go: a pin there
                let mut pin_at: Option<RectSelect> = None;
                if canvas_click && page.error.is_none() && (two_clicks || one_click) {
                    draw_at = Some(mouse_world);
                    // a shape's first press may become a drag that draws it whole
                    if two_clicks && page.draw_from.is_none() {
                        page.rect_select = Some(RectSelect { from: mouse_world, drag: false });
                    }
                } else if canvas_click && page.error.is_none() {
                    page.rect_select = Some(RectSelect { from: mouse_world, drag: false });
                    // whether a drag from here would move (gh-17), decided
                    // now so no rect select shows first; a click leaves the
                    // selection as it is
                    let world = mouse_world;
                    let mut grab = page.selection.clone();

                    ` ./hit-test.sh ${v}hit_ `
                    ` ./move-start.sh ${v}mstart_ `

                    ` ./resize-start.sh ${v}rstart_ `

                    // a corner or an end resizes the shape instead
                    page.resizing = corner;
                    page.grab = (grab_moves && corner.is_none()).then_some(grab);
                }
                // while the button is down, moving far enough makes it a drag
                if editing {
                    page.rect_select = None;
                }
                let mut drag_began = false;
                if let Some(press) = page.rect_select.as_mut() {
                    let was_drag = press.drag;

                    ` ./rect-select-move.sh ${v}rsmove_ `

                    drag_began = press.drag && !was_drag;
                }
                // select mode: a drag from a press that grabbed a selection
                // moves it instead (gh-17); one drag undoes as one
                if drag_began
                    && !two_clicks
                    && !one_click
                    && let Some(grab) = page.grab.clone()
                {
                    page.selection = grab;
                    page.moving = Some(Vec2::ZERO);
                    page.history.nudge = None;
                }
                if let Some(press) = page.rect_select
                    && let Some(moved) = page.moving.as_mut()
                {
                    ` ./move-delta.sh ${v}mdelta_ `

                    if move_delta != Vec2::ZERO {
                        ` ./attr-nums.sh ${v}pnums_ `
                        ` ./nudge.sh ${v}mnudge_ `
                        ` ./attr-nums.sh ${v}pnums_ `
                        ` ./mouse-rects.sh ${v}prects_ `
                        ` ./spatial-index.sh ${v}pindex_ `

                        page.index = index;
                        page.dirty = page.doc != page.saved;
                    }
                }
                // a drag on a corner or an end resizes the shape
                if let Some(press) = page.rect_select
                    && press.drag
                    && let Some(resizing) = page.resizing.as_mut()
                {
                    ` ./attr-nums.sh ${v}pnums_ `
                    ` ./resize.sh ${v}resize_ `

                    if let Some((tail, tip)) = shaft {
                        let arrow = &mut page.doc.nodes[resizing.id];

                        ` ./arrow-head.sh ${v}head_ `
                    }

                    if resized {
                        ` ./attr-nums.sh ${v}pnums_ `
                        ` ./mouse-rects.sh ${v}prects_ `
                        ` ./spatial-index.sh ${v}pindex_ `

                        page.index = index;
                        page.dirty = page.doc != page.saved;
                    }
                }
                // let go: a drag selects the shapes inside its rect (or, in a
                // two-click mode, ends the shape); a click selects or
                // deselects the node under it
                if !is_mouse_button_down(MouseButton::Left)
                    && let Some(press) = page.rect_select.take()
                {
                    if two_clicks {
                        ` ./draw-release.sh ${v}drel_ `

                        draw_at = draw_end;
                        // rect mode has no second click
                        if ws.mode == 3 && !press.drag && page.draw_from.is_some() {
                            draw_at = Some(press.from);
                            pin_at = Some(press);
                        }
                    } else if page.moving.is_some() || (press.drag && page.resizing.is_some()) {
                        // a move or a resize ends where it's let go, the
                        // selection kept
                    } else if press.drag {
                        ` ./rect-select.sh ${v}rsel_ `
                    } else {
                        let world = press.from;

                        ` ./hit-test.sh ${v}hit_ `
                        ` ./select.sh ${v}sel_ `
                    }
                }
                // a move ends with its press (let go, Esc, a new mode, the
                // editor): the next arrow press or drag is its own change
                if page.rect_select.is_none() {
                    page.grab = None;
                    page.resizing = None;
                }
                if page.rect_select.is_none() && page.moving.take().is_some() {
                    page.history.nudge = None;
                }
                if let Some(world) = draw_at {
                    let count = page.doc.nodes.len();
                    // the click that adds a shape: the page before it can be undone back to
                    if one_click || page.draw_from.is_some() {
                        ` ./history-push.sh ${v}push_ `
                    }

                    let line_width = if ws.mode == 8 { "3" } else { "1" };
                    let rect_radius = if ws.mode == 4 { "10" } else { "0" };
                    match ws.mode {
                        1 | 8 => {
                            ` ./add-line.sh ${v}line_ `
                        }
                        2 => {
                            ` ./add-arrow.sh ${v}arrow_ `

                            if let Some((tail, tip)) = shaft
                                && let Some(arrow) = page.doc.nodes.last_mut()
                            {
                                ` ./arrow-head.sh ${v}head_ `
                            }
                        }
                        3 if let Some(pin_press) = pin_at => {
                            ` ./add-pin.sh ${v}pin_ `
                        }
                        3 | 4 => {
                            ` ./add-rect.sh ${v}rect_ `
                        }
                        9 => {
                            ` ./add-text.sh ${v}text_ `

                            edit_new_text = open_text;
                        }
                        _ => {
                            ` ./add-node.sh ${v}node_ `
                        }
                    }

                    if page.doc.nodes.len() > count {
                        ` ./attr-nums.sh ${v}pnums_ `
                        ` ./mouse-rects.sh ${v}prects_ `
                        ` ./spatial-index.sh ${v}pindex_ `

                        page.index = index;
                        page.dirty = true;
                    }
                }
                if canvas_right_click && page.error.is_none() {
                    let world = mouse_world;

                    ` ./hit-test.sh ${v}hit_ `
                    ` ./select-group.sh ${v}group_ `
                }
            }

            // the start page is never saved, so it never has unsaved changes
            if let Some(i) = ws.open
                && ws.pages[i].path == start_path
            {
                ws.pages[i].dirty = false;
            }

            // ---- draw: from here on the frame only reads the model ----
            clear_background(CANVAS_BG);

            let mut cursor = miniquad::CursorIcon::Default;
            if let Some(i) = ws.open {
                let page = &ws.pages[i];
                let ${v}err_Title = page
                    .path
                    .file_name()
                    .map(|name| name.to_string_lossy().to_string())
                    .unwrap_or_default();

                // the point on the page under the mouse, for the previews
                ` ./mouse-world.sh ${v}world_ `
                // the page sheet, drawn and checked for shapes outside it
                ` ./page-sheet.sh ${v}sheet_ `

                // world space: the camera shows the canvas's view, y down like svg
                let view_w = screen_width() / page.canvas.zoom;
                let view_h = screen_height() / page.canvas.zoom;
                set_camera(&Camera2D {
                    target: page.canvas.offset + vec2(view_w, view_h) * 0.5,
                    zoom: vec2(2.0 / view_w, 2.0 / view_h),
                    ..Default::default()
                });

                ` ./draw-grid.sh ${v}grid_ `
                if page.error.is_none() {
                    ` ./draw-page.sh ${v}page_ `
                    ` ./draw-doc.sh ${v}draw_ `
                }
                // a shape half drawn, as it would be placed: the snippets that
                // add it run on a page of its own, up to the mouse, drawn in
                // the selection's color. Rect mode draws a rect only once
                // it's a drag (a click places a pin)
                let drafts = page.error.is_none()
                    && [1, 2, 3, 4, 8].contains(&ws.mode)
                    && (ws.mode != 3 || page.rect_select.is_some_and(|press| press.drag));
                let mut draft_from = page.draw_from.filter(|_| drafts);
                if let Some(from) = draft_from {
                    let mut doc = Doc::default();
                    let line_width = if ws.mode == 8 { "3" } else { "1" };
                    let rect_radius = if ws.mode == 4 { "10" } else { "0" };
                    match ws.mode {
                        1 | 8 => {
                            ` ./add-line.sh ${v}dline_ `
                        }
                        2 => {
                            ` ./add-arrow.sh ${v}darrow_ `

                            if let Some((tail, tip)) = shaft
                                && let Some(arrow) = doc.nodes.last_mut()
                            {
                                ` ./arrow-head.sh ${v}head_ `
                            }
                        }
                        _ => {
                            ` ./add-rect.sh ${v}drect_ `
                        }
                    }

                    ` ./attr-nums.sh ${v}nums_ `
                    ` ./mouse-rects.sh ${v}rects_ `
                    ` ./spatial-index.sh ${v}index_ `

                    // the snippet took the first point, so the shape is there:
                    // selected, but not as the last one, whose color differs
                    if draft_from.is_none() {
                        let draft_selection = Selection { ids: vec![0, usize::MAX], group: None };

                        ` ./draw-doc.sh ${v}ddraw_ `
                    }
                    draw_circle(from.x, from.y, 3.0 / page.canvas.zoom, SEL_COLOR);
                }
                // select mode: the rect being dragged out (in a two-click
                // mode the press is a shape's, and the shape shows instead;
                // a press that grabbed a selection moves it instead)
                ` ./rect-select-shows.sh ${v}shows_ `

                if shows_rect && let Some(press) = page.rect_select {
                    let to = mouse_world;

                    ` ./draw-rect-select.sh ${v}rsdraw_ `
                }

                // the corner or end being dragged, or the one a drag would:
                // the mouse cursor and the hints say so
                let mut corner_now = page.resizing;
                if ws.mode == 0
                    && !editing
                    && page.error.is_none()
                    && page.rect_select.is_none()
                    && mouse_position().0 >= TREE_W
                {
                    let world = mouse_world;

                    ` ./hit-test.sh ${v}hit_ `
                    ` ./resize-start.sh ${v}rstart_ `

                    corner_now = corner;
                }
                let over_corner = corner_now.is_some();
                cursor = match corner_now {
                    // a line's or an arrow's end goes any way
                    Some(corner) if ["line", "polyline"].contains(&page.doc.nodes[corner.id].tag.as_str()) => {
                        miniquad::CursorIcon::Crosshair
                    }
                    Some(corner) if corner.left == corner.top => miniquad::CursorIcon::NWSEResize,
                    Some(_) => miniquad::CursorIcon::NESWResize,
                    None => miniquad::CursorIcon::Default,
                };

                // screen space
                set_default_camera();

                if let Some(${v}err_Error) = page.error.as_deref() {
                    ` ./page-error.sh ${v}err_ `
                }
                // the page's path in the folder, * when it has unsaved changes
                let relative = page.path.strip_prefix(&ws.root).unwrap_or(&page.path);
                let title = format!(
                    "{}{}  |  mode {}",
                    relative.display(),
                    if page.dirty { "*" } else { "" },
                    ws.mode
                );

                let can_undo = !page.history.undo.is_empty();
                ` ./hud-hints.sh ${v}hints_ `
                ` ./page-outside.sh ${v}outside_ `
                ` ./draw-hud.sh ${v}hud_ `
            }

            // the tree, over the canvas
            let selected: Option<&std::path::Path> = ws.open.map(|i| ws.pages[i].path.as_path());

            ` ./tree-draw.sh ${v}tree_ `

            // the banner: what the editor is doing, or a warning
            let file_names: Vec<String> = ws
                .pages
                .iter()
                .map(|page| page.path.file_name().map(|name| name.to_string_lossy().to_string()).unwrap_or_default())
                .collect();
            let mut message = String::new();
            if let Some(job) = ws.edit.as_ref() {
                let tag = job.before.as_ref().map(|node| node.tag.clone()).unwrap_or_default();
                message = match (job.kind, job.child.is_some(), job.error.as_ref()) {
                    (_, true, _) if job.warned_at.is_some_and(|at| get_time() - at < DROP_CONFIRM_SECS) => {
                        "an edit is open in your editor: finish it there (C-x #), or press Esc again to drop it".to_string()
                    }
                    (EditKind::Node, _, Some(err)) => format!("{}  -  R: edit again, Esc: drop the edit", err),
                    (EditKind::File, true, Some(err)) => err.clone(),
                    // the keys first: a parser's error can run off the window
                    (EditKind::File, false, Some(err)) => format!("R: edit again, Esc: close  -  {}", err),
                    (EditKind::Node, false, None) if job.watching => {
                        format!(
                            "watching {} for a save  -  Esc: stop",
                            job.path.file_name().map(|name| name.to_string_lossy().to_string()).unwrap_or_default()
                        )
                    }
                    (EditKind::Node, _, None) => {
                        format!("editing the <{}> in your editor: close it to apply the edit", tag)
                    }
                    (EditKind::File, true, None) => {
                        format!("editing {} in your editor: gram reloads it on each save", file_names[job.page])
                    }
                    (EditKind::File, false, None) => {
                        format!("watching {} for saves  -  Esc: stop", file_names[job.page])
                    }
                };
            }
            // a page with transforms, which gram doesn't draw
            if message.is_empty()
                && let Some(i) = ws.open
            {
                ` ./transform-note.sh ${v}note_ `

                message = note.unwrap_or_default();
            }
            if let Some((what, at)) = news.as_ref()
                && get_time() - at < DROPPED_NOTE_SECS
            {
                message = what.clone();
            }
            if let Some((kind, what, at)) = dropped.as_ref()
                && get_time() - at < DROPPED_NOTE_SECS
            {
                message = match kind {
                    EditKind::Node => format!("edit dropped; your editor may still show {}: close it without saving", what),
                    EditKind::File => format!("stopped watching {}; your editor may still have it open", what),
                };
            }
            if let Some((i, at)) = file_warning
                && get_time() - at < 5.0
            {
                message = format!(
                    "{} has unsaved changes; the file replaces them. Click edit again to open it",
                    file_names[i]
                );
            }
            if !message.is_empty() {
                ` ./banner.sh ${v}banner_ `
            }

            // the mode just picked, for a few seconds
            let since = get_time() - mode_picked_at;

            ` ./mode-notice.sh ${v}notice_ `

            if cursor != shown_cursor {
                miniquad::window::set_mouse_cursor(cursor);
                shown_cursor = cursor;
            }
            next_frame().await
        }
    }

EOF
