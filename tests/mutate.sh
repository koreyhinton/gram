#!/bin/bash

# Mutation tests: checks that the tests fail when the app is broken or
# missing, not just that they pass when it works.
#
# Each mutant is a copy of the repo's scripts with one sed edit to one or
# more files, then the tests are generated and run against that copy:
#   missing   the whole snippet prints nothing, as before it was written (the
#             test-first state). Killed by any failure, a compile error too.
#   bug       one behavior broken. It must still compile, and killed only by
#             a failing test (a compile error is BROKEN: fix the sed).
# A mutant survives (bad) when every test passes. Exits 1 unless every mutant
# is killed.
#
# When a replay step ports a JS test whose code carries a "// TDDTEST N FTR"
# or "FIX" marker, add a mutant here for it: "missing" for FTR, "bug" for FIX.
#
# Mutants are built in target/mutants/crate, a copy of the crate that is kept
# between runs so cargo only recompiles test files a mutant changed. It
# shares the repo's target directory, so the dependencies aren't built twice,
# under its own package name (gram-mutant) so it never touches the real
# crate's test binaries.
#
# A mutant runs only the test binaries tests_for maps its files to (see
# below), and the baseline and the "all" mutants run every one.
#
# Usage: tests/mutate.sh [--changed[=<ref>]] [--name <pattern>] [--list]
#                       [--shard <k>/<n>] [--killers-out <file>]
#        tests/mutate.sh --pairing <dir>
#   (no options)      every mutant, then the pairing check: every test must
#                     kill at least one mutant, or it is reported UNPAIRED and
#                     the run fails. CI runs this split into shards, then
#                     --pairing on what they killed.
#   --changed[=<ref>] only the mutants your changes against <ref> (default
#                     main, committed or not, new files too) can affect: those
#                     on a changed src/ file, those on a snippet a changed
#                     test file inlines, and those added or edited in this
#                     file. A quick local check; run the full suite before a PR.
#   --name <pattern>  only the mutants whose name matches the pattern (an
#                     extended regex, any case).
#   --list            print the mutants the other options pick, and stop.
#   --shard <k>/<n>   only every n-th mutant, starting at mutant k (from 0),
#                     so n runs side by side (CI's jobs) cover every mutant
#                     once.
#   --killers-out <file>  write the names of the tests that killed a mutant
#                     to <file>, one per line, for --pairing.
#   --pairing <dir>   run no mutants: the pairing check alone, on the tests
#                     named in every file in <dir> (the shards' --killers-out
#                     files). Fails if any test is in none of them.
# With --changed, --name or --shard the pairing check is skipped, since most
# mutants don't run.

if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
    echo "Error, script must not be sourced. Run it without sourcing it" >&2
    return 1
fi

RN_CHANGED=""
RN_NAME=""
RN_LIST=0
RN_SHARD=""
RN_KILLERS_OUT=""
RN_PAIRING=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --changed) RN_CHANGED="main" ;;
        --changed=*) RN_CHANGED="${1#--changed=}" ;;
        --name)
            [[ $# -ge 2 ]] || { echo "--name needs a pattern" >&2; exit 2; }
            RN_NAME="$2"
            shift
            ;;
        --name=*) RN_NAME="${1#--name=}" ;;
        --list) RN_LIST=1 ;;
        --shard | --killers-out | --pairing)
            [[ $# -ge 2 ]] || { echo "$1 needs a value" >&2; exit 2; }
            case "$1" in
                --shard) RN_SHARD="$2" ;;
                --killers-out) RN_KILLERS_OUT="$2" ;;
                --pairing) RN_PAIRING="$2" ;;
            esac
            shift
            ;;
        --shard=*) RN_SHARD="${1#--shard=}" ;;
        --killers-out=*) RN_KILLERS_OUT="${1#--killers-out=}" ;;
        --pairing=*) RN_PAIRING="${1#--pairing=}" ;;
        -h | --help)
            sed -n '/^# Usage:/,/^# mutants don.t run\./p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "unknown option: $1 (see --help)" >&2
            exit 2
            ;;
    esac
    shift
done

if [[ -n "${RN_SHARD}" ]] && ! [[ "${RN_SHARD}" =~ ^([0-9]+)/([1-9][0-9]*)$ && ${BASH_REMATCH[1]} -lt ${BASH_REMATCH[2]} ]]; then
    echo "--shard needs <k>/<n> with 0 <= k < n, such as 0/4: ${RN_SHARD}" >&2
    exit 2
fi

# paths given relative to where the script was run from
[[ -n "${RN_KILLERS_OUT}" && "${RN_KILLERS_OUT}" != /* ]] && RN_KILLERS_OUT="${PWD}/${RN_KILLERS_OUT}"
[[ -n "${RN_PAIRING}" && "${RN_PAIRING}" != /* ]] && RN_PAIRING="${PWD}/${RN_PAIRING}"

RN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${RN_DIR}" || exit 1

# pairing_check <killers>: every test must be among <killers> (test names, one
# per line), the tests that made a mutant fail. A test no mutant can fail
# isn't known to catch anything. Kills by a compile error name no test, so
# they don't count here. Prints each unpaired test, and sets RN_UNPAIRED to
# how many there are.
pairing_check() {
    local test_name unpaired=0
    for test_name in $(grep -h -A1 '^#\[test\]' tests/*.test.sh | sed -n 's/^fn \([a-z0-9_]*\)().*/\1/p' | sort -u); do
        if ! grep -qx "${test_name}" <<< "$1"; then
            echo "UNPAIRED  ${test_name}: no mutant makes it fail"
            unpaired=$((unpaired + 1))
        fi
    done
    echo "pairing: ${unpaired} unpaired test(s)"
    RN_UNPAIRED=${unpaired}
}

# --pairing: the shards' kill lists, checked together; no mutants run
if [[ -n "${RN_PAIRING}" ]]; then
    [[ -d "${RN_PAIRING}" ]] || { echo "--pairing: no such directory: ${RN_PAIRING}" >&2; exit 2; }
    pairing_check "$(find "${RN_PAIRING}" -type f -exec cat {} +)"
    [[ ${RN_UNPAIRED} -eq 0 ]]
    exit
fi

. ./orc-env.sh || exit 1

RN_CRATE="${RN_DIR}/target/mutants/crate"
RN_LOGS="$(mktemp -d)"
trap 'rm -rf "${RN_LOGS}"' EXIT
export CARGO_TARGET_DIR="${RN_DIR}/target"

# mutants: a kind (missing or bug), a name, the files to edit (relative to
# the repo, space-separated), and the sed script to apply to each
MT_KINDS=()
MT_NAMES=()
MT_FILES=()
MT_SEDS=()
MT_TESTS=()
mutant() { MT_KINDS+=("$1"); MT_NAMES+=("$2"); MT_FILES+=("$3"); MT_SEDS+=("$4"); MT_TESTS+=("${5:-}"); }

# Which tests run against a mutant. Building every test binary for every
# mutant is slow (a snippet inlined in many test files recompiles them all,
# twice: once broken, once put back), so a mutant runs only the test binaries
# for the files it edits (tests_for below), the smallest ones that catch it.
# A mutant's optional 5th argument names its test binaries instead, or "all":
# every test binary. Those are the integration mutants, caught by the
# happy-path flow tests that play many features together.

# tests_for <file>: the test binaries (tests/<name>.rs) that cover a file
tests_for() {
    case "$1" in
        src/canvas-fit.sh | src/canvas-update.sh) echo canvas ;;
        docs/examples/pins.svg | docs/examples/collab.svg | docs/examples/decision.svg | src/add-arrow.sh | src/add-line.sh | src/add-node.sh | \
            src/add-pin.sh | src/add-rect.sh | src/add-text.sh | src/models.sh) echo draw ;;
        src/draw-doc.sh) echo draw_doc ;;
        src/edit-escape.sh | src/editor-open.sh | src/editor-pick.sh | src/editor-poll.sh | \
            src/file-watch.sh | src/node-edit-check.sh) echo editor ;;
        src/draw-grid.sh) echo grid ;;
        src/select-group.sh | src/transform-note.sh) echo groups ;;
        src/key-presses.sh) echo keys ;;
        src/banner.sh | src/draw-hud.sh | src/draw-page.sh | src/draw-rect-select.sh | \
            src/mode-notice.sh | src/page-sheet.sh | src/page-outside.sh) echo page_hud ;;
        src/copy-ready.sh | src/doc-xml.sh | src/page-save.sh) echo save ;;
        src/selection-doc.sh | src/paste-at.sh | src/paste.sh | src/delete-selection.sh) echo clipboard ;;
        src/editor-cursor.sh | src/editor-waits.sh) echo editor ;;
        src/canvas-press.sh | src/draw-release.sh) echo draw ;;
        src/mouse-world.sh | src/arrow-head.sh) echo draw select ;;
        src/arrow-delta.sh | src/map.sh | src/move-delta.sh | src/move-start.sh | src/rect-select-move.sh | \
            src/rect-select-shows.sh | src/rect-select.sh | src/resize-start.sh | src/resize.sh) echo select ;;
        src/attr-nums.sh) echo svg_load ;;
        src/history-push.sh | src/history-step.sh | src/select-all.sh) echo undo ;;
        src/page-error.sh | src/page-read.sh | src/page-reload.sh | src/tree-click.sh | src/tree-draw.sh | src/tree-scan.sh | \
            src/workspace-args.sh) echo workspace ;;
        src/hit-test.sh | src/node-xml.sh | src/spatial-index.sh) echo draw select ;;
        src/node-apply.sh) echo save select ;;
        src/ctrl-keys.sh) echo clipboard save undo ;;
        src/mouse-rects.sh) echo draw select svg_load ;;
        src/select.sh) echo groups page_hud select ;;
        src/hud-hints.sh) echo page_hud save undo ;;
        src/svg-load.sh) echo save select svg_load ;;
        src/nudge.sh) echo save select undo ;;
        # a file no mutant had yet: every test, until it gets its own line
        *) echo all ;;
    esac
}

# ---- not implemented: each snippet the tests inline ----
for snippet in svg-load spatial-index canvas-update canvas-fit draw-grid draw-page page-sheet page-outside \
    draw-doc draw-hud workspace-args tree-scan tree-click tree-draw page-error \
    editor-pick editor-open editor-poll file-watch mouse-rects hit-test select node-xml \
    node-apply map banner mode-notice hud-hints key-presses select-group transform-note \
    add-line history-push history-step select-all ctrl-keys add-arrow add-rect edit-escape \
    node-edit-check add-node add-text arrow-delta nudge doc-xml page-save copy-ready attr-nums \
    rect-select-move rect-select draw-rect-select selection-doc paste-at paste delete-selection \
    editor-cursor draw-release editor-waits mouse-world canvas-press move-start move-delta \
    rect-select-shows page-read page-reload resize-start resize add-pin arrow-head; do
    mutant missing "${snippet}.sh not written" "src/${snippet}.sh" '/^cat << EOF$/,/^EOF$/d'
done

# ---- loading ----
mutant bug "invalid xml loads without an error" src/svg-load.sh \
    's/^\( *\)\${!error} = Some(format!($/\1let _ = Some(format!(/'
mutant bug "a broken attribute loads without an error" src/svg-load.sh \
    's/\${!error} = Some(format!("invalid attribute in/let _ = Some(format!("invalid attribute in/'
mutant bug "a file without an <svg> root loads without an error" src/svg-load.sh \
    's/    if \${!error}\.is_none() \&\& !\${v}seen_root {/    if false {/'
mutant bug "a file that stops early loads without an error" src/svg-load.sh \
    's/let Some(unclosed) = \${v}open\.last()/let Some(unclosed) = ${v}open.last().filter(|_| false)/' "svg_load"
mutant bug "a save that doesn't parse blanks the page" src/page-reload.sh \
    's/if \${!error}\.is_some() \&\& \${!page}\.error\.is_none() {/if false {/'
# TDDTEST70 FTR is the mutant above; TDDTEST71 FTR, and the changes of 68 and 69
mutant bug "a good save is refused" src/page-reload.sh \
    's/if \${!error}\.is_some() \&\& \${!page}\.error\.is_none() {/if ${!page}.error.is_none() \&\& !${!page}.doc.nodes.is_empty() {/'
mutant bug "a save doesn't change the page" src/page-reload.sh \
    '/^        \${!page}\.doc = \${!doc};$/d'
# TDDTEST72 FTR
mutant bug "a self-closed element is skipped" src/svg-load.sh \
    '/\${v}element = Some((start\.into_owned(), false));/d' "svg_load"
mutant bug "a kept drawing passes for the file's" src/page-reload.sh \
    '/\.saved = Doc::default();/d'
mutant bug "a reload can't be undone" src/page-reload.sh \
    '/\${!before} = Some(/d'
mutant bug "undo goes back to a page that never opened" src/page-reload.sh \
    's/if \${!page}\.error\.is_none() \&\& \${!doc} != /if ${!doc} != /'
mutant bug "entities are dropped from text" src/svg-load.sh \
    "/\.text\.push('&');/d"
mutant bug "text boxes ignore the character widths" src/mouse-rects.sh \
    "s/'?' | 'A'..='B' | 'M'..='O' | 'R' | 'T' | 'V' => 11.0,/'?' | 'A'..='B' | 'M'..='O' | 'R' | 'T' | 'V' => 8.0,/"
mutant bug "text boxes aren't truncated like parseInt" src/mouse-rects.sh \
    's/min_x = x\.trunc() - 3\.0;/min_x = x - 3.0;/'
mutant bug "a rect box ignores its stroke" src/mouse-rects.sh \
    's/min_x = x - stroke_w;/min_x = x;/'
mutant bug "numbers with units are read as 0" src/attr-nums.sh \
    's/text\[\.\.number_end\]\.parse::<f64>()\.unwrap_or(0\.0)/text.trim().parse::<f64>().unwrap_or(0.0)/'
mutant bug "an exponent is ignored" src/attr-nums.sh \
    's/number_end = exp_end;/exp_end += 0;/'
mutant bug "the root's attributes are lost" src/svg-load.sh \
    '/\.root_attrs = attrs;/d'
mutant bug "a node's parent is lost" src/svg-load.sh \
    's/parent: \${v}open\.last()\.copied()\.flatten(),/parent: None,/'
mutant bug "an end tag doesn't close its element" src/svg-load.sh \
    's/                match \${v}open\.pop() {/                match ${v}open.last().copied() {/'
mutant bug "elements with no shape are clickable" src/spatial-index.sh \
    's/if SHAPE_TAGS\.contains(\&\${v}node\.tag\.as_str()) {/if true {/'
mutant bug "the index skips the first node" src/spatial-index.sh \
    's/\.nodes\.iter()\.enumerate()/.nodes.iter().enumerate().skip(1)/'

# ---- the canvas ----
mutant bug "zoom isn't anchored at the cursor" src/canvas-update.sh \
    '/\.offset = \${v}world_before - /d'
mutant bug "the wheel steps from the zoom, so 100% is out of reach after a fit" src/canvas-update.sh \
    's/(\${v}level + 1e-3)\.floor() + 1\.0/${v}level + 1.0/'
mutant bug "a zoom on a level rounds onto itself" src/canvas-update.sh \
    's/(\${v}level - 1e-3)\.ceil()/${v}level.ceil()/'
mutant bug "zoom isn't clamped" src/canvas-update.sh \
    's/\.clamp(ZOOM_MIN, ZOOM_MAX);/;/'
mutant bug "a pan ignores the zoom" src/canvas-update.sh \
    's/last_mouse) \/ \${!canvas}\.zoom;/last_mouse);/'
mutant bug "a plain left drag pans" src/canvas-update.sh \
    's/(is_key_down(KeyCode::Space) \&\& is_mouse_button_down(MouseButton::Left))/is_mouse_button_down(MouseButton::Left)/'
mutant bug "a new drag jumps from the last mouse position" src/canvas-update.sh \
    's/if \${v}pan_held \&\& \${!canvas}\.panning {/if ${v}pan_held {/'
mutant bug "fit ignores the tree panel" src/canvas-fit.sh \
    's/vec2(\${!left} + (screen_width() - \${!left}) \* 0\.5,/vec2(screen_width() * 0.5,/'
mutant bug "fit doesn't center the page" src/canvas-fit.sh \
    's/\.offset = \${v}sheet\.center()/.offset = ${v}sheet.point()/'

# ---- the grid ----
mutant bug "the grid draws past the view" src/draw-grid.sh \
    's/        while x <= \${v}view\.x + \${v}view\.w {/        while x <= ${v}view.x + ${v}view.w * 3.0 {/'
mutant bug "the minor grid never fades" src/draw-grid.sh \
    's/GRID_MINOR\.a \* \${v}fade/GRID_MINOR.a/'
mutant bug "the minor grid never goes" src/draw-grid.sh \
    's/if \${v}fade > 0\.02 {/if true {/'
mutant bug "grid lines thicken as you zoom in" src/draw-grid.sh \
    's/1\.0 \/ \${!canvas}\.zoom,/1.0,/'
mutant bug "no axes" src/draw-grid.sh \
    's/let is_axis = axes \&\& /let is_axis = false \&\& /'

# ---- drawing ----
mutant bug "polylines fan like convex shapes" src/draw-doc.sh \
    's/if node\.tag != "polyline" {/if true {/'
mutant bug "an ear may hold another point" src/draw-doc.sh \
    's/if !holds_point {/if true {/'
mutant bug "transparent fills are drawn black" src/draw-doc.sh \
    's/paint = Some(None);/paint = None;/'
mutant bug "#rrggbb colors are ignored" src/draw-doc.sh \
    's/} else if hex\.len() == 6 /} else if hex.len() == 99 /'
mutant bug "nothing is culled" src/draw-doc.sh \
    's/\.locate_in_envelope_intersecting(rstar::AABB::from_corners(\${v}view_min, \${v}view_max))/.iter()/'
mutant bug "document order is lost" src/draw-doc.sh \
    '/\${v}ids\.sort_unstable();/d'
mutant bug "dashes are ignored" src/draw-doc.sh \
    's/let dashed = pattern\.iter()\.sum::<f32>() > 0\.0;/let dashed = false;/'
mutant bug "dashes restart at each segment" src/draw-doc.sh \
    's/^\( *\)let len = from\.distance(to);/\1let len = from.distance(to);\n\1dash_i = 0; dash_left = pattern.first().copied().unwrap_or(0.0); dash_on = true;/'
mutant bug "rounded corners are square" src/draw-doc.sh \
    's/if corner_x > 0\.0 \&\& corner_y > 0\.0 {/if false {/'
mutant bug "text shows its entities" src/draw-doc.sh \
    '/\.replace("&amp;", "&")/d'
mutant bug "font-size is ignored" src/draw-doc.sh \
    '/"font-size" => size_spec = /d'
mutant bug "text is rasterized at its world size" src/draw-doc.sh \
    's/let font_step = (screen_px\.log2()/let font_step = (text_size.log2()/'
mutant bug "every zoom level rasterizes its own glyph size" src/draw-doc.sh \
    's/let font_px = 2f32/let font_px = screen_px.min(TEXT_MAX_PX).round() + 0.0 * 2f32/'
mutant bug "glyphs are rasterized smaller than on screen" src/draw-doc.sh \
    's/let font_step = (screen_px\.log2() \* TEXT_PX_STEPS - 1e-3)\.ceil();/let font_step = (screen_px.log2() * TEXT_PX_STEPS).floor();/'
mutant bug "line-through is ignored" src/draw-doc.sh \
    's/let strike = decoration\.contains("line-through");/let strike = false;/'
mutant bug "underline is ignored" src/draw-doc.sh \
    's/let underline = decoration\.contains("underline");/let underline = false;/'
mutant bug "tiny text draws glyphs" src/draw-doc.sh \
    's/if screen_px < TEXT_LOD_PX {/if false {/'
mutant bug "the page border scales with zoom" src/draw-page.sh \
    's/2\.0 \/ \${!canvas}\.zoom/2.0/'
mutant bug "the page is always the 750x750 frame" src/draw-page.sh \
    's/let \${v}sheet: Rect = \${!sheet};/let ${v}sheet = Rect::new(0.0, 0.0, PAGE_W, PAGE_H);/'
mutant bug "fit frames the 750x750 frame, not the file's sheet" src/canvas-fit.sh \
    's/let \${v}sheet: Rect = \${!sheet};/let ${v}sheet = Rect::new(0.0, 0.0, PAGE_W, PAGE_H);/'
mutant bug "the sheet ignores the viewBox" src/page-sheet.sh \
    's/let \${v}view_box: Option<Rect> = \${v}attr("viewBox")/let ${v}view_box: Option<Rect> = None::<String>/'
mutant bug "the sheet ignores width and height" src/page-sheet.sh \
    's/\${v}length("width")\.unwrap_or(PAGE_W)/PAGE_W/'
mutant bug "a viewBox with no size is the sheet" src/page-sheet.sh \
    's/ \&\& nums\[2\] > 0\.0 \&\& nums\[3\] > 0\.0//'
mutant bug "a width that isn't above 0 is the sheet's" src/page-sheet.sh \
    's/\.filter(|n| n\.is_finite() \&\& \*n > 0\.0)/.map(|n| n.abs())/'
mutant bug "shapes outside the page aren't counted" src/page-outside.sh \
    's/\.count();/.count() * 0;/'
mutant bug "a stroke's padding past the edge counts as outside" src/page-outside.sh \
    's/OUTSIDE_SLACK/0.0/g'
mutant bug "a <g> counts as a shape outside the page" src/page-outside.sh \
    '/\.filter(|node| SHAPE_TAGS\.contains/d'
mutant bug "only the top and left edges are checked" src/page-outside.sh \
    '/|| node\.bounds\.right() > /,/|| node\.bounds\.bottom() > /d'
mutant bug "the HUD never warns about shapes outside the page" src/draw-hud.sh \
    's/if \${!outside} > 0 {/if false {/'
mutant bug "the HUD's mouse point ignores the zoom" src/draw-hud.sh \
    's/Vec2::from(mouse_position()) \/ \${!canvas}\.zoom/Vec2::from(mouse_position())/'

# ---- the workspace and the folder tree ----
mutant bug "a folder opens with itself as the open page" src/workspace-args.sh \
    's/^                \${!root} = path;$/                ${!open} = Some(path.clone()); ${!root} = path;/'
mutant bug "a click on a file row doesn't report it" src/tree-click.sh \
    's/            \${!clicked} = Some(entry\.path\.clone());/            let _ = \&entry.path;/'
mutant bug "clicks right of the tree panel act on it" src/tree-click.sh \
    's/let \${v}over = \${v}mouse\.x >= 0\.0 \&\& \${v}mouse\.x < TREE_W;/let ${v}over = ${v}mouse.x >= 0.0;/'
mutant bug "an .svg file opens nothing" src/workspace-args.sh \
    '/\${!open} = Some(path);/d'
mutant bug "any file is accepted" src/workspace-args.sh \
    's/} else if path\.is_file() \&\& is_svg {/} else if path.is_file() {/'
mutant bug "a new page opens nothing" src/workspace-args.sh \
    '/\${!open} = Some(dir\.join(name));/d'
mutant bug "a missing file of any kind is a new page" src/workspace-args.sh \
    's/ if is_svg \&\& err\.kind()/ if err.kind()/'
mutant bug "a new page needs its folder spelled out" src/workspace-args.sh \
    's/path\.parent()\.filter(|dir| !dir\.as_os_str()\.is_empty())\.unwrap_or(.*);/path.parent().unwrap_or(path);/'
mutant bug "the start page is read from a file" src/page-read.sh \
    's/if \${!path} == std::path::Path::new(START_PATH) {/if false {/'
mutant bug "any missing file is a blank page" src/page-read.sh \
    's/ \&\& \${!new_page} == Some(\${!path}) =>/ =>/'
mutant bug "a new page looks saved" src/page-read.sh \
    '/\${!unsaved} = true;/d'
mutant bug "a new page isn't in the tree" src/tree-scan.sh \
    '/\${v}files\.push(page\.to_path_buf());/d'
mutant bug "a new page is listed twice once it has a file" src/tree-scan.sh \
    's/\&\& !\${v}files\.iter()\.any(|file| file == page)/\&\& true/'
mutant bug "the scan ignores its limit" src/tree-scan.sh \
    's/\${v}to_read\.len()\.min(\${!limit})/${v}to_read.len()/'
mutant bug "a scan cut short doesn't say so" src/tree-scan.sh \
    's/let \${!cut} = .*;/let ${!cut} = false;/'
mutant bug "the start page's row takes edit clicks" src/tree-click.sh \
    's/let on_button = entry\.path\.as_path() != std::path::Path::new(START_PATH)$/let on_button = true/'
mutant bug "the start page shows an edit button" src/tree-draw.sh \
    's/let has_button = is_selected \&\& .*;/let has_button = is_selected;/'
mutant bug "files sort before folders" src/tree-scan.sh \
    's/key\.push((is_file, name\.to_lowercase(), name\.clone()));/key.push((!is_file, name.to_lowercase(), name.clone()));/'
mutant bug "the sort minds case" src/tree-scan.sh \
    's/key\.push((is_file, name\.to_lowercase(), name\.clone()));/key.push((is_file, name.clone(), name.clone()));/'
mutant bug "hidden entries are listed" src/tree-scan.sh \
    "s/let hidden = item\.file_name()\.to_string_lossy()\.starts_with('\.');/let hidden = false;/"
# act.svg@e1fd4b7 (step 16): its test run took in Emacs' leftovers
mutant bug "editor leftovers named like a page are listed" src/tree-scan.sh \
    's/                \.is_some_and(|ext| ext\.to_string_lossy()\.eq_ignore_ascii_case("svg"));/                .is_some() \&\& path.to_string_lossy().contains(".svg");/'
mutant bug "symlinked folders are followed" src/tree-scan.sh \
    's/Ok(kind) => (kind\.is_dir(), kind\.is_symlink()),/Ok(kind) => (item.path().is_dir(), kind.is_symlink()),/'
mutant bug "a folded folder's rows still take clicks" src/tree-click.sh \
    's/if !hidden \&\& entry\.is_dir \&\& \${!collapsed}\.contains(\&entry\.path) {/if false {/'
mutant bug "a folder click reports the folder" src/tree-click.sh \
    's/} else if entry\.is_dir {/} else if false {/'
mutant bug "scrolling isn't clamped" src/tree-click.sh \
    '/\${!scroll} = \${!scroll}\.clamp(/d'
mutant bug "clicks ignore the scroll" src/tree-click.sh \
    's/(\${v}mouse\.y + \${!scroll} - TREE_PAD)/(${v}mouse.y - TREE_PAD)/'
mutant bug "the wheel scrolls the tree from the canvas" src/tree-click.sh \
    's/if \${v}over \&\& \${v}wheel_y != 0\.0 {/if ${v}wheel_y != 0.0 {/'
mutant bug "a folded folder's rows are drawn" src/tree-draw.sh \
    's/if !hidden \&\& folded {/if false {/'
mutant bug "the open page isn't highlighted" src/tree-draw.sh \
    's/let is_selected = \${!selected} == Some(entry\.path\.as_path());/let is_selected = false;/'
mutant bug "the edit button opens the file instead" src/tree-click.sh \
    's/        } else if on_button {/        } else if false {/'
mutant bug "a changed page has no star" src/tree-draw.sh \
    's/} else if page\.is_some_and(|page| page\.dirty) {/} else if false {/'
mutant bug "a failed page isn't red" src/tree-draw.sh \
    's/let color = if page\.is_some_and(|page| page\.error\.is_some()) {/let color = if false {/'
mutant bug "long names run off the panel" src/tree-draw.sh \
    's/while !label\.is_empty()/while false \&\& !label.is_empty()/'
mutant bug "rows are drawn ignoring the scroll" src/tree-draw.sh \
    's/\* TREE_ROW_H - \${!scroll};/* TREE_ROW_H;/'
mutant bug "the error isn't said" src/page-error.sh \
    '/draw_text(\${!error},/d'

# ---- the external editor ----
mutant bug "the editor fallback order is wrong" src/editor-pick.sh \
    's/\["GRAM_EDITOR", "VISUAL", "EDITOR"\]/["GRAM_EDITOR", "EDITOR", "VISUAL"]/'
mutant bug "a blank editor variable is used" src/editor-pick.sh \
    '/\.find(|value| !value\.trim()\.is_empty())/s/!value\.trim()\.is_empty()/true/'
mutant bug "a path with spaces splits" src/editor-open.sh \
    's/format!("{} \\"\\$1\\"", /format!("{} \\$1", /'
mutant bug "a failed editor isn't reported" src/editor-poll.sh \
    's/if !status\.success() {/if false {/'
mutant bug "the editor stays after it exits" src/editor-poll.sh \
    '/^    if \${!exited} {$/,/^    }$/d'
mutant bug "the reload misses a length-only change" src/file-watch.sh \
    's/\.map(|time| (time, meta\.len()))/.map(|time| (time, 0))/'
mutant bug "the watch never takes a new stamp" src/file-watch.sh \
    '/\${!stamp} = \${v}now;/d'

# ---- selecting and editing (step 3) ----
mutant bug "a click misses the box's edge" src/hit-test.sh \
    's/\.locate_all_at_point(\[\${!pos}\.x, \${!pos}\.y\])/.locate_all_at_point([${!pos}.x + 0.5, ${!pos}.y + 0.5])/'
mutant bug "overlaps give the last node, not the first" src/hit-test.sh \
    's/\.then(a\.2\.cmp(\&b\.2))/.then(b.2.cmp(\&a.2))/'
# TDDTEST33 FIX (act.svg@8fcef75): a click on a selected node deselects it
mutant bug "a second click doesn't deselect" src/select.sh \
    's/\${!selection}\.ids\.retain(|other| \*other != id);/let _ = id;/'
mutant bug "a new selection isn't the one being edited" src/select.sh \
    's/\${!selection}\.ids\.push(id);/${!selection}.ids.insert(0, id);/'
mutant bug "the selection colors are swapped" src/draw-doc.sh \
    's/let shown = Some(if last { EDIT_COLOR } else { SEL_COLOR });/let shown = Some(if last { SEL_COLOR } else { EDIT_COLOR });/'
mutant bug "a node with no stroke is recolored" src/draw-doc.sh \
    's/let mut inherited_color_attr: Option<\&str> = None;/let mut inherited_color_attr: Option<\&str> = Some("stroke");/'
mutant bug "node XML loses attribute order" src/node-xml.sh \
    's/for (name, value) in \${!node}\.attrs\.iter() {/for (name, value) in ${!node}.attrs.iter().rev() {/'
mutant bug "an edit removes the attributes it leaves out" src/node-apply.sh \
    's/\${!target}\.tag = \${!edited}\.tag\.clone();/${!target}.tag = ${!edited}.tag.clone(); ${!target}.attrs.clear();/'
mutant bug "an edit keeps the old tag" src/node-apply.sh \
    '/\${!target}\.tag = \${!edited}\.tag\.clone();/d'
mutant bug "map ignores y" src/map.sh \
    's/let \${v}dy = \${v}spots\[1\]\.1 - \${v}spots\[0\]\.1;/let ${v}dy = 0.0f64;/'
# an integration mutant: the happy path from a click to a mapped edit
# (a_node_edit_round_trip_moves_the_selection_together) catches it too
mutant bug "map skips polylines" src/map.sh \
    's/if maps \&\& is_polyline \&\& name == "points" {/if false {/' all
mutant bug "map ignores stroke-width" src/map.sh \
    's/if widens \&\& name == "stroke-width" {/if false {/'
mutant bug "a circle's anchor is read as x, y" src/map.sh \
    '/^            "circle" => ("cx", "cy"),$/d'

# ---- text nodes (step 4) ----
mutant bug "a label loses the click to its box" src/hit-test.sh \
    's/(edge, node\.tag != "text", entry\.data)/(edge, false, entry.data)/'
mutant bug "a selected text isn't recolored" src/draw-doc.sh \
    's/let colors_it = name == "stroke" || (name == "fill" \&\& node\.tag == "text");/let colors_it = name == "stroke";/'
mutant bug "node XML drops a text's text" src/node-xml.sh \
    's/    if \${!node}\.tag == "text" {/    if false {/'
mutant bug "a text edit keeps the old text" src/node-apply.sh \
    's/    if \${!target}\.tag == "text" {/    if false {/'
mutant bug "nodes of the same kind don't follow" src/map.sh \
    's/let maps = \${v}kinds\.contains(\&\${!after}\.tag\.as_str()) \&\& \${v}kinds\.contains(\&dest\.tag\.as_str());/let maps = ${v}kinds.contains(\&${!after}.tag.as_str()) \&\& ${v}kinds.contains(\&dest.tag.as_str()) \&\& ${!after}.tag != dest.tag;/'
mutant bug "text doesn't follow" src/map.sh \
    's/let \${v}kinds = \["rect", "circle", "line", "polyline", "text"\];/let ${v}kinds = ["rect", "circle", "line", "polyline"];/'
mutant bug "text pairs carry the stroke change" src/map.sh \
    's/let widens = maps \&\& \${!after}\.tag != "text" \&\& dest\.tag != "text";/let widens = maps;/'
mutant bug "the mode notice never goes away" src/mode-notice.sh \
    's/    if \${!since} < MODE_NOTICE_SECS {/    if true {/'
# ---- fix draw tests (act.svg@606a68a, step 22, gh-20) ----
# TDDTEST3 FIX: a drawn line starts exactly at the press (the old live line
# began 5 past it)
mutant bug "a line starts 5 past the press" src/add-line.sh \
    's/        None => \${!from} = Some(\${v}at),/        None => ${!from} = Some(${v}at + vec2(5.0, 5.0)),/'
# TDDTEST25 FIX: a drag reaches the page's bottom right (the old mousemove
# stopped following at 700)
mutant bug "a drag stops following at 700" src/draw-release.sh \
    's/{ Some(\${!pos}) }/{ Some(${!pos}.min(vec2(700.0, 700.0))) }/' "draw select"

# ---- node mappings test (act.svg@8fcef75, @05ff419, step 23) ----
# TDDTEST32 FIX: a line's click box spans its ends whichever way it was drawn
mutant bug "a backwards line's click box is empty" src/mouse-rects.sh \
    's/                min_x = x1\.min(x2) - 1\.0;/                min_x = x1 - 1.0;/'
# TDDTEST35 FIX, TDDTEST36 FIX: numbers written as JS wrote them
mutant bug "a drawn line's end is written as 40.0" src/add-line.sh \
    's/("x2"\.to_string(), format!("{}", \${v}at\.x))/("x2".to_string(), format!("{:?}", ${v}at.x))/' "draw select"
mutant bug "a drawn rect's width is written as 30.0" src/add-rect.sh \
    's/("width"\.to_string(), format!("{}", \${v}size\.x))/("width".to_string(), format!("{:?}", ${v}size.x))/' "draw select"
# TDDTEST37 FIX: a rect select takes lines too
mutant bug "a rect select leaves lines out" src/rect-select.sh \
    's/                bounds\.x > \${v}min\.x$/                ${!doc}.nodes[*id].tag != "line" \&\& bounds.x > ${v}min.x/'

# gh-21 (act.svg@a1a4829): the mouse on a panned, zoomed page
mutant bug "the mouse ignores the pan" src/mouse-world.sh \
    's/= \${!canvas}\.offset + \${!mouse} \/ \${!canvas}\.zoom;/= ${!mouse} \/ ${!canvas}.zoom;/'
mutant bug "the mouse ignores the zoom" src/mouse-world.sh \
    's/= \${!canvas}\.offset + \${!mouse} \/ \${!canvas}\.zoom;/= ${!canvas}.offset + ${!mouse};/'

# act.svg@e4cea0f: a bar at the bottom for 1.4 seconds
mutant bug "the notice stays 3 seconds" src/models.sh \
    's/^const MODE_NOTICE_SECS: f64 = 1\.4;/const MODE_NOTICE_SECS: f64 = 3.0;/' page_hud
mutant bug "the notice sits at the top" src/mode-notice.sh \
    's/        let top = screen_height() - 64\.0 - bar_h;/        let top = 0.0;/'
mutant bug "every mode says Select Mode" src/mode-notice.sh \
    's/        let text = match \${!mode} {/        let text = match 0u8 {/'

# ---- the status line's hints ----
mutant bug "the hints name the first selected, not the one being edited" src/hud-hints.sh \
    's/        \.last()$/        .first()/'
mutant bug "the HUD leaves out the hints" src/draw-hud.sh \
    '/    draw_text(\${!hints}, /d'

# ---- keys after the editor ----
mutant bug "a key after a lost release stays a repeat" src/key-presses.sh \
    's/if !repeat || after_lost_release {/if !repeat {/'
mutant bug "holding a key repeats its press" src/key-presses.sh \
    's/if !repeat || after_lost_release {/if true {/'
mutant bug "a lost key stays lost" src/key-presses.sh \
    '/^                \${!lost}\.retain(|held| \*held != key);$/d'

# ---- the old app's TDD tests (devbox@ed1a227) ----
# TDDTEST0 FIX: the old smartMap moved a rect's label through points, which
# a text doesn't have, so the label stayed put
mutant bug "a rect's edit moves its label through points" src/map.sh \
    's/let is_polyline = dest\.tag == "polyline";/let is_polyline = dest.tag == "polyline" || (dest.tag == "text" \&\& ${!after}.tag == "rect");/'
# TDDTEST1 FIX: the old 12 px a character made a label's box reach past its
# text, so a click beside it took the label, not its box
mutant bug "a label's box is 12 px a character" src/mouse-rects.sh \
    's/                max_x = x\.trunc() + width;/                max_x = x.trunc() + 12.0 * ${v}node.text.chars().count() as f32;/'
# TDDTEST49 FIX: a box that fits the text, not one with room above and below it
mutant bug "a text's box is taller than its text" src/mouse-rects.sh \
    's/min_y = y\.trunc() - 17\.0;/min_y = y.trunc() - 24.0;/'
# TDDTEST2 FTR (line mode) is the missing add-line.sh above
mutant bug "a line's ends aren't rounded" src/add-line.sh \
    's/let \${v}at = \${!pos}\.round() + Vec2::ZERO;/let ${v}at = ${!pos} + Vec2::ZERO;/'
mutant bug "a line's first click stays after it's drawn" src/add-line.sh \
    's/    match \${!from}\.take() {/    match ${!from} {/'
mutant bug "a drawn line goes inside the first node" src/add-line.sh \
    's/                parent: None,/                parent: Some(0),/'
mutant bug "line mode says Coming Soon" src/mode-notice.sh \
    '/            1 => "1 => Line Mode"\.to_string(),/d'
mutant bug "line mode's hints say how to select" src/hud-hints.sh \
    's/        _ if \[1, 2, 4, 8\]\.contains(\&\${!mode}) => format!(/        _ if false => format!(/'

# ---- undo, redo and select all (step 5a) ----
mutant bug "a new change keeps redo" src/history-push.sh \
    '/^    \${!history}\.redo\.clear();$/d'
mutant bug "the history keeps every change" src/history-push.sh \
    's/    if \${!history}\.undo\.len() > UNDO_LIMIT {/    if false {/'
mutant bug "the history drops the newest change" src/history-push.sh \
    's/        \${!history}\.undo\.remove(0);/        ${!history}.undo.pop();/'
mutant bug "undo doesn't keep the page for redo" src/history-step.sh \
    's/                \${v}to\.push(std::mem::replace(\&mut \${!doc}, snapshot));/                let _ = \&${v}to; ${!doc} = snapshot;/'
mutant bug "undo and redo are swapped" src/history-step.sh \
    's/        let (\${v}from, \${v}to) = if \${!back} {/        let (${v}from, ${v}to) = if !${!back} {/'
mutant bug "dirty isn't worked out after a step" src/history-step.sh \
    's/        \${!dirty} = \${!doc} != \${!saved};/        let _ = \&${!saved};/'
mutant bug "nothing to undo still sets dirty" src/history-step.sh \
    's/    if \${!stepped} {/    if true {/'
mutant bug "select all takes elements with no shape" src/select-all.sh \
    's/        \.filter(|(_, node)| SHAPE_TAGS\.contains(\&node\.tag\.as_str()))/        .filter(|_| true)/'
mutant bug "select all keeps the group" src/select-all.sh \
    '/^    \${!selection}\.group = None;$/d'
mutant bug "Ctrl-Shift-Z undoes" src/ctrl-keys.sh \
    '/                KeyCode::Z if \${!shift} => /d'
mutant bug "Ctrl-Y does nothing" src/ctrl-keys.sh \
    '/                KeyCode::Y => /d'
mutant bug "Ctrl-A does nothing" src/ctrl-keys.sh \
    '/                KeyCode::A => /d'
mutant bug "the Ctrl chords work without Ctrl" src/ctrl-keys.sh \
    's/    if \${!ctrl} {/    if true {/'
mutant bug "the hints never say Ctrl-Z" src/hud-hints.sh \
    's/let \${!hints} = if \${!undo} \&\& !\${!editing} {/let ${!hints} = if false {/'

# ---- lines in the map, swimlanes, arrows, rects, Esc twice (devbox@8faf51d, step 6) ----
# TDDTEST3 FTR: lines get a click box
mutant missing "lines have no click box" src/mouse-rects.sh \
    '/^            "line" => {$/,/^            }$/d'
# TDDTEST4 FIX: the line pairs in smartMap
mutant bug "lines are left out of the map" src/map.sh \
    's/let \${v}kinds = \["rect", "circle", "line", "polyline", "text"\];/let ${v}kinds = ["rect", "circle", "polyline", "text"];/'
mutant bug "a line's anchor is read as x, y" src/map.sh \
    '/^            "line" => ("x1", "y1"),$/d'
mutant bug "a line that follows moves only its start" src/map.sh \
    's/            if maps \&\& is_line \&\& name == "x2" {/            if false {/'
mutant bug "a line follows a line by its start" src/map.sh \
    's/let line_to_line = \${!after}\.tag == "line" \&\& is_line;/let line_to_line = false;/'
# TDDTEST5 FTR: a swimlane loses a click to what's inside it, and since
# step 26 (TDDTEST43 FIX) any shape to one whose edge is nearer; TDDTEST47
# FIX: the move picks the same way (move-start.sh takes hit-test's pick)
mutant bug "a click picks the first box, not the nearest edge" src/hit-test.sh \
    's/a\.0\.total_cmp(\&b\.0)\.then(a\.1\.cmp(\&b\.1))/a.1.cmp(\&b.1)/'
mutant bug "a rect drawn up or left keeps its first click as the corner" src/add-rect.sh \
    's/let \${v}corner = start\.min(\${v}at);/let ${v}corner = start;/'
# TDDTEST7 FTR: arrows
# TDDTEST40: an arrow snaps to a right angle
mutant bug "a nearly upright arrow isn't straightened" src/add-arrow.sh \
    's/            if (\${v}at\.x - start\.x)\.abs() < STRAIGHTEN {/            if false {/'
mutant bug "a nearly level arrow isn't straightened" src/add-arrow.sh \
    's/            if (\${v}at\.y - start\.y)\.abs() < STRAIGHTEN {/            if false {/'
# TDDTEST41 FIX: a press outside the drawing adds nothing (the tree panel)
mutant bug "a press over the tree panel draws" src/canvas-press.sh \
    's/let \${v}on_canvas = \${!mouse}\.x >= TREE_W \&\& /let ${v}on_canvas = /'
# TDDTEST54 FIX, TDDTEST55 FIX
mutant bug "a right-click interrupts a shape being drawn" src/canvas-press.sh \
    's/ \&\& !\${!busy};/;/'
mutant bug "arrowhead arms are 10 long" src/models.sh \
    's/^const ARROW_ARM: f32 = 14\.142136;/const ARROW_ARM: f32 = 10.0;/'
mutant bug "the arrowhead's arms are swapped" src/arrow-head.sh \
    's/in \[-45\.0f32, 45\.0\]/in [45.0f32, -45.0]/'
mutant bug "arrow and rect modes say Coming Soon" src/mode-notice.sh \
    '/            [23] => "[23] => [A-Za-z]* Mode"\.to_string(),/d'
mutant bug "arrow mode's hints say how to select" src/hud-hints.sh \
    's/        _ if \[1, 2, 4, 8\]\.contains(\&\${!mode}) => format!(/        _ if [1].contains(\&${!mode}) => format!(/'
# Esc twice drops an open edit
mutant bug "the first Esc drops the edit" src/edit-escape.sh \
    's/    if \${v}confirms {/    if true {/'
mutant bug "a late second Esc still drops the edit" src/edit-escape.sh \
    's/\${!warned_at}\.is_some_and(|at| \${!now} - at < DROP_CONFIRM_SECS)/${!warned_at}.is_some()/'
mutant bug "while editing the hints don't say how to drop the edit" src/hud-hints.sh \
    's/        _ if \${!editing} => /        _ if false => /'
mutant bug "while editing the hints offer undo" src/hud-hints.sh \
    's/let \${!hints} = if \${!undo} \&\& !\${!editing} {/let ${!hints} = if ${!undo} {/'

# ---- rounded rects, one-click nodes, fork/join bars, text (devbox@01c476e, step 7) ----
# TDDTEST8 FTR
mutant bug "a rounded rect has square corners" src/add-rect.sh \
    's/("rx"\.to_string(), \${!radius}\.to_string()),/("rx".to_string(), "0".to_string()),/'
# TDDTEST9 FIX: the old rect -> rect wrote x and y as point lists (NaN)
mutant bug "a rect follows a rect through points" src/map.sh \
    's/        let is_polyline = dest\.tag == "polyline";/        let is_polyline = dest.tag == "polyline" || (dest.tag == "rect" \&\& ${!after}.tag == "rect");/'
# TDDTEST10 FTR
mutant bug "a decision node's diamond is the wrong size" src/models.sh \
    's/^const DECISION_HALF: f32 = 7\.0;/const DECISION_HALF: f32 = 8.0;/'
# TDDTEST11 FTR
mutant bug "an initial node is hollow" src/add-node.sh \
    's/(INITIAL_R, "black")/(INITIAL_R, "transparent")/'
# TDDTEST12 FTR
mutant bug "a final node has no dot" src/add-node.sh \
    's/(FINAL_DOT_R, "black"), //'
mutant bug "a final node's ring comes before its dot" src/add-node.sh \
    's/(FINAL_DOT_R, "black"), (FINAL_RING_R, "transparent")/(FINAL_RING_R, "transparent"), (FINAL_DOT_R, "black")/'
mutant bug "other modes place a node" src/add-node.sh \
    's/^        _ => \&\[\],$/        _ => \&[(INITIAL_R, "black")],/'
# TDDTEST13 FTR
mutant bug "a fork/join bar is 1 wide" src/add-line.sh \
    's/("stroke-width"\.to_string(), \${!width}\.to_string()),/("stroke-width".to_string(), "1".to_string()),/'
# TDDTEST14 FTR
mutant bug "a new text isn't selected" src/add-text.sh \
    '/^    \${!selection} = Selection { ids: vec!\[\${!nodes}\.len() - 1\], group: None };$/d'
# TDDTEST51 FIX
mutant bug "a new text opens the node before it" src/add-text.sh \
    's/ids: vec!\[\${!nodes}\.len() - 1\]/ids: vec![${!nodes}.len().saturating_sub(2)]/'
mutant bug "text mode stays in text mode" src/add-text.sh \
    '/^    \${!mode} = 0;$/d'
mutant bug "a new text doesn't open in the editor" src/add-text.sh \
    's/^    let \${!open} = true;$/    let ${!open} = false;/'
mutant bug "a new text sits right on the click" src/add-text.sh \
    's/(\${!pos}\.round() + TEXT_OFFSET)/(${!pos}.round())/'
mutant bug "modes 4 to 9 say Coming Soon" src/mode-notice.sh \
    '/            [4-9] => "[4-9] => .* Mode"\.to_string(),/d'
mutant bug "the one-click modes' hints say how to select" src/hud-hints.sh \
    's/        _ if \[5, 6, 7, 9\]\.contains(\&\${!mode}) => format!(/        _ if false => format!(/'
mutant bug "rounded rect and fork/join modes' hints say how to select" src/hud-hints.sh \
    's/        _ if \[1, 2, 4, 8\]\.contains(\&\${!mode}) => format!(/        _ if [1, 2].contains(\&${!mode}) => format!(/'

# ---- circle <-> line, a rect moved twice (devbox@805fd51 and @8a8a291, steps 8 and 9) ----
# TDDTEST15 FIX: the old circle -> line added to the ends as point lists (NaN)
mutant bug "a line following a circle gets NaN ends" src/map.sh \
    's/^\(        let (far_dx, far_dy) = if line_to_line .*\)$/\1 let (far_dx, far_dy) = if ${!after}.tag == "circle" { (f64::NAN, f64::NAN) } else { (far_dx, far_dy) };/'
# TDDTEST16 FIX: the old line -> circle added to cx and cy as point lists (NaN)
mutant bug "a circle following a line gets a NaN center" src/map.sh \
    's/^\(            if maps \&\& !is_polyline \&\& name == x_name {\)$/            if maps \&\& name == "cx" \&\& ${!after}.tag == "line" { *value = "NaN".to_string(); continue; }\n\1/'
# TDDTEST17 FIX: the old setMouseRects grew each box from its last one
mutant bug "click boxes keep their old extent" src/mouse-rects.sh \
    's/^        \${v}node\.bounds = Rect::new(min_x, min_y, max_x - min_x, max_y - min_y);$/        let fresh = Rect::new(min_x, min_y, max_x - min_x, max_y - min_y); ${v}node.bounds = if ${v}node.bounds.w > 0.0 { ${v}node.bounds.combine_with(fresh) } else { fresh };/'

# ---- arrow-key moves (devbox@11b5deb, step 10; live, as gh-19 later made them) ----
# TDDTEST18 FTR
mutant bug "the up arrow moves down" src/arrow-delta.sh \
    's/                KeyCode::Up => vec2(0\.0, -1\.0),/                KeyCode::Up => vec2(0.0, 1.0),/'
mutant bug "a held arrow doesn't repeat" src/arrow-delta.sh \
    's/        if let KeyEvent::Down { key, \.\. } = \*event {/        if let KeyEvent::Down { key, repeat: false } = *event {/'
mutant bug "every arrow press is its own undo" src/nudge.sh \
    's/    if \${!history}\.nudge\.as_ref() != Some(\&\${!selection}\.ids) {/    if true {/'
mutant bug "an arrow run goes on after the selection changes" src/nudge.sh \
    's/    if \${!history}\.nudge\.as_ref() != Some(\&\${!selection}\.ids) {/    if ${!history}.nudge.is_none() {/'
mutant bug "another change doesn't end an arrow run" src/history-push.sh \
    '/^    \${!history}\.nudge = None;$/d'
mutant bug "an undo doesn't end an arrow run" src/history-step.sh \
    '/^    \${!history}\.nudge = None;$/d'
mutant bug "arrows don't move circles" src/nudge.sh \
    '/            "circle" => &\[("cx", true), ("cy", false)\],/d'
mutant bug "arrows move only a line's start" src/nudge.sh \
    's/            "line" => &\[("x1", true), ("y1", false), ("x2", true), ("y2", false)\],/            "line" => \&[("x1", true), ("y1", false)],/'
mutant bug "arrows move a polyline only across" src/nudge.sh \
    's/let shift = if i % 2 == 0 { \${v}dx } else { \${v}dy };/let shift = if i % 2 == 0 { ${v}dx } else { 0.0 };/'
# TDDTEST45 FIX, TDDTEST46 FIX (act.svg@bcea0a4, CT/34): a polyline's y moved
# by the x change, in a drag (nudge.sh) and in an edit's map (map.sh)
mutant bug "a dragged polyline's y moves by the x change" src/nudge.sh \
    's/let shift = if i % 2 == 0 { \${v}dx } else { \${v}dy };/let shift = ${v}dx;/'
mutant bug "a mapped polyline's y moves by the x change" src/map.sh \
    's/let shift = if i % 2 == 0 { \${v}dx } else { \${v}dy };/let shift = ${v}dx;/'
mutant bug "arrows don't move text" src/nudge.sh \
    's/            "rect" | "text" => /            "rect" => /'
mutant bug "arrows move a node's y by the x change" src/nudge.sh \
    's/let shift = if is_x { \${v}dx } else { \${v}dy };/let shift = ${v}dx;/'
mutant bug "the hints don't say the arrows move" src/hud-hints.sh \
    's/, arrows (Shift: by 20) or drag: move//'
# the Pins and Connectors templates (steps 11 and 12), kept as examples
mutant bug "the pins example lost its final node's dot" docs/examples/pins.svg \
    '/<circle cx="696" cy="131" r="6"/d'
# the Collab add-on palette (act.svg@a1a4829, step 21)
mutant bug "the collab example lost its dashed divider" docs/examples/collab.svg \
    '/<line x1="110" y1="140" x2="590" y2="140"/d'
# the Decision add-on palette (act.svg@3388b6d, CT/45)
mutant bug "the decision example lost its first decision node" docs/examples/decision.svg \
    '/<polyline points="279 212 286 195 /d'

# ---- save and copy the page (act.svg@df9a465, step 16) ----
# TDDTEST19 FTR, TDDTEST20 FTR: Ctrl-S and Ctrl-Shift-C
mutant bug "Ctrl-S does nothing" src/ctrl-keys.sh \
    '/                KeyCode::S => /d'
mutant bug "Ctrl-Shift-C does nothing" src/ctrl-keys.sh \
    '/                KeyCode::C if /d'
mutant bug "Ctrl-C alone copies the page" src/ctrl-keys.sh \
    's/                KeyCode::C if \${!shift} => /                KeyCode::C => /'
mutant bug "the hints never say Ctrl-S" src/hud-hints.sh \
    's/let \${!hints} = if \${!dirty} \&\& !\${!editing} {/let ${!hints} = if false {/'
mutant bug "while editing the hints say Ctrl-S" src/hud-hints.sh \
    's/let \${!hints} = if \${!dirty} \&\& !\${!editing} {/let ${!hints} = if ${!dirty} {/'
# macroquad's UI overwrites the clipboard while Ctrl+C or Ctrl+X is held
mutant bug "a copy goes out while Ctrl-C is still held" src/copy-ready.sh \
    's/ \&\& !(\${!ctrl} \&\& (\${!c} || \${!x}));/;/'
mutant bug "a copy waits only for C, not X" src/copy-ready.sh \
    's/(\${!c} || \${!x})/${!c}/'
mutant bug "a copy waits for C and Ctrl both to be let go" src/copy-ready.sh \
    's/!(\${!ctrl} \&\& (\${!c} || \${!x}))/!(${!ctrl} || ${!c} || ${!x})/'
# the old download wrote a data: URI cut at the first '#'
mutant bug "a save stops at the first #" src/page-save.sh \
    's/std::fs::write(\&tmp, \${!xml})/std::fs::write(\&tmp, ${!xml}.split(\x27#\x27).next().unwrap_or(""))/'
mutant bug "a save writes straight into the file" src/page-save.sh \
    's/std::fs::write(\&tmp, \${!xml})\.and_then(|_| std::fs::rename(\&tmp, \${!path}))/std::fs::write(${!path}, ${!xml})/'
mutant bug "a failed save leaves its .tmp behind" src/page-save.sh \
    '/                let _ = std::fs::remove_file(\&tmp);/d'
# writing the page back as the file had it
mutant bug "the prolog before <svg> is lost" src/svg-load.sh \
    's/                \${!doc}\.head = lead + \&\${v}raw;/                ${!doc}.head = ${v}raw.clone();/'
mutant bug "whitespace and comments between tags are lost" src/svg-load.sh \
    's/        if \${v}element\.is_none() \&\& !\${v}is_end {/        if false {/'
mutant bug "a node doesn't remember its text" src/svg-load.sh \
    '/            src\.text = node\.text\.clone();/d'
mutant bug "unchanged start tags are written fresh" src/doc-xml.sh \
    's/            \&\& src\.attrs == node\.attrs/            \&\& false/'
# an integration mutant: the happy path from opening a file to saving an
# edit over it (tdd_19_ctrl_s_saves_the_page) catches it too
mutant bug "a changed node is written as it was" src/doc-xml.sh \
    '/            \&\& src\.attrs == node\.attrs/d' all
mutant bug "an edited text keeps its old text" src/doc-xml.sh \
    's/Some(src) if src\.tag == closing\.tag \&\& src\.text == closing\.text => /Some(src) if src.tag == closing.tag => /'
mutant bug "a renamed group keeps its old end tag" src/doc-xml.sh \
    's/format!("{}<\/{}>", ws, closing\.tag)/src.end.clone()/'
mutant bug "the text before a node is dropped" src/doc-xml.sh \
    's/            Some(src) => src\.lead\.clone(),/            Some(src) => String::new(),/'
mutant bug "groups are flattened" src/doc-xml.sh \
    's/(node\.is_none() || Some(top) != node\.and_then(|node| node\.parent))/true/'
mutant bug "a drawn node gets no line of its own" src/doc-xml.sh \
    's/^            \${!xml}\.push_str(\&lead);$/            if node.src.is_some() { ${!xml}.push_str(\&lead); }/'
mutant bug "a new group closes before what it holds" src/doc-xml.sh \
    's/node\.tag != "text" \&\& \${!doc}\.nodes\.get(i + 1).*$/node.tag != "text"/' "clipboard"
mutant bug "what a new group holds isn't indented" src/doc-xml.sh \
    's/format!("{}    ", \${v}leads\[parent\])/${v}leads[parent].clone()/' "clipboard"
mutant bug "a new group ends on its last shape's line" src/doc-xml.sh \
    '/                None if closing\.tag != "text" => /d' "clipboard"
mutant bug "an empty <svg/> isn't opened up for new nodes" src/doc-xml.sh \
    's/    let \${v}reopened = .*;/    let ${v}reopened = false;/'
mutant bug "the end of the file is dropped" src/doc-xml.sh \
    '/^    \${!xml}\.push_str(\&\${v}tail);$/d'

# ---- a node edit handed to an editor that returns at once (xdg-open) ----
mutant bug "a hand-off editor ends the edit at once" src/node-edit-check.sh \
    's/            Ok(_) if !\${!watching} \&\& (\${!waits} || \${!elapsed} >= HANDOFF_SECS) => /            Ok(_) if !${!watching} => /'
mutant bug "a slow editor that changed nothing keeps the edit open" src/node-edit-check.sh \
    '/            Ok(_) if !\${!watching} \&\& (\${!waits} || \${!elapsed} >= HANDOFF_SECS) => /d'
mutant bug "a waiting editor closed at once is taken for a hand-off" src/node-edit-check.sh \
    's/(\${!waits} || \${!elapsed} >= HANDOFF_SECS)/(${!elapsed} >= HANDOFF_SECS)/'
mutant bug "a save after a hand-off isn't read" src/node-edit-check.sh \
    's/ || (\${!watching} \&\& \${!saved});/;/'
mutant bug "the file is read while the editor is still open" src/node-edit-check.sh \
    's/(\${!exited} \&\& !\${!watching})/(!${!watching})/'
mutant bug "a save that leaves the file as written is applied" src/node-edit-check.sh \
    's/            Ok(text) if text != \${!written} => /            Ok(text) => /'
mutant bug "an unreadable node file is ignored" src/node-edit-check.sh \
    's/            Err(err) => \${!outcome} = NodeEditOutcome::Failed(err\.to_string()),/            Err(_) => {}/'

# ---- rect select (act.svg@4353b84 and @ce35ebe, steps 17 and 18) ----
# TDDTEST21 FTR
mutant bug "a rect selects nothing" src/rect-select.sh \
    's/    if let Some(last) = \${v}last {/    ${v}inside.clear();\n    if let Some(last) = ${v}last {/'
# TDDTEST22 FTR
mutant bug "a rect select shows only once it has a size" src/draw-rect-select.sh \
    's/\.ceil()\.max(1\.0) as usize/.ceil() as usize/'
# TDDTEST23 FTR
mutant bug "a rect select doesn't grow with the mouse" src/draw-rect-select.sh \
    's/let \${v}size = (\${!to} - \${!from})\.abs();/let ${v}size = Vec2::ZERO;/'
# TDDTEST39 FIX
mutant bug "a backwards rect select shows from the press" src/draw-rect-select.sh \
    's/let \${v}corner = \${!from}\.min(\${!to});/let ${v}corner = ${!from};/'
# TDDTEST24 FIX
mutant bug "a click on empty space keeps the selection" src/select.sh \
    's/    if \${!hit}\.is_none() {/    if false {/'
# TDDTEST25 FIX
mutant bug "a rect selects the swimlane around it" src/rect-select.sh \
    's/\.locate_in_envelope(/.locate_in_envelope_intersecting(/; s/^                let bounds = .*;$/&\n                if bounds.w > SWIMLANE_W { return true; }/'
# TDDTEST26 FIX
mutant bug "a press that doesn't move is a drag" src/rect-select-move.sh \
    's/ > DRAG_PX;/ >= 0.0;/'
mutant bug "a press is a drag by world distance" src/rect-select-move.sh \
    's/ \* \${!zoom} > DRAG_PX/ > DRAG_PX/'
mutant bug "a drag that comes back is a click" src/rect-select-move.sh \
    's/\${!drag} = \${!drag} || /${!drag} = /'
# TDDTEST50 FIX: the old app clicked each shape it found, and the click on one
# of two overlapping rects landed on the other
mutant bug "a rect takes only one of two overlapping shapes" src/rect-select.sh \
    's/^    \${v}inside\.sort_unstable();$/&\n    ${v}inside.dedup_by(|b, a| ${!doc}.nodes[*a].bounds.overlaps(\&${!doc}.nodes[*b].bounds));/'
# TDDTEST38: a rect dragged backwards
mutant bug "a rect works only from its top left corner" src/rect-select.sh \
    's/let \${v}min = \${!from}\.min(\${!to});/let ${v}min = ${!from};/; s/let \${v}max = \${!from}\.max(\${!to});/let ${v}max = ${!to};/'
mutant bug "a rect takes a node it only touches" src/rect-select.sh \
    's/bounds\.x > \${v}min\.x$/bounds.x >= ${v}min.x/; s/bounds\.y > \${v}min\.y$/bounds.y >= ${v}min.y/; s/bounds\.w < \${v}max\.x$/bounds.w <= ${v}max.x/; s/bounds\.h < \${v}max\.y$/bounds.h <= ${v}max.y/'
mutant bug "a rect edits a line" src/rect-select.sh \
    's/        \.filter(|id| \["text", "rect", "circle"\]\.contains(.*))$/        .filter(|id| *id < usize::MAX)/'
mutant bug "a rect with nodes selected selects anyway" src/rect-select.sh \
    's/= if \${!selection}\.ids\.is_empty() {/= if true {/'
mutant bug "the hints don't say a drag selects" src/hud-hints.sh \
    "s/drag: move a shape, resize it by a corner or an end, or select what's inside, //"
mutant bug "a node's attributes are dropped at load" src/svg-load.sh \
    's/^                    Ok(attr) => attrs\.push((/                    Ok(attr) if attr.key.as_ref() == b"id" => {}\n                    Ok(attr) => attrs.push((/'

# ---- node movement (act.svg@39009e2 and @89f5337, step 25) ----
# TDDTEST18 FTR: Shift + an arrow moves 20
mutant bug "Shift + an arrow moves 1" src/arrow-delta.sh \
    's/let \${v}step = if \${!shift} { SHIFT_NUDGE } else { 1\.0 };/let ${v}step = 1.0;/'
# gh-17: click-drag to move nodes
# TDDTEST48 FIX: where the drag began decides, not what it crosses
mutant bug "a drag on empty space moves the selection" src/move-start.sh \
    's/let mut \${!moving} = \${!hit}\.is_some() \&\& /let mut ${!moving} = /'
mutant bug "a drag on a selected node selects just that node" src/move-start.sh \
    's/let \${v}on_selected = \${!selection}\.ids\.iter()/let ${v}on_selected = false \&\& ${!selection}.ids.iter()/'
mutant bug "a drag on a lone node selects with a rect" src/move-start.sh \
    's/    if \${!hit}\.is_some() \&\& !\${v}on_selected \&\& let Some(alone) = \${v}alone {/    if false \&\& let Some(alone) = ${v}alone {/'
mutant bug "a drag on a rect around its labels moves the rect" src/move-start.sh \
    's/\.all(|entry| entry\.data == hit)/.all(|_| true)/'
mutant bug "a drag on a rect around its labels leaves the selection" src/move-start.sh \
    's/(\${v}on_selected || !\${!selection}\.ids\.is_empty())/${v}on_selected/'
mutant bug "a drag moves the whole way again each frame" src/move-delta.sh \
    's/let \${!delta} = \${v}total - \${!moved};/let ${!delta} = ${v}total;/'
mutant bug "a drag moves by fractions" src/move-delta.sh \
    's/let \${v}total = (\${!pos} - \${!from})\.round() + Vec2::ZERO;/let ${v}total = ${!pos} - ${!from};/'
mutant bug "a press that will move shows the rect select first" src/rect-select-shows.sh \
    's/ \&\& \${!grab}\.is_none()//'
mutant bug "a press that will resize shows the rect select first" src/rect-select-shows.sh \
    's/ \&\& \${!resize}\.is_none();/;/'

# ---- pins (CT/58, step 35a) ----
mutant bug "a pin hangs from the click" src/add-pin.sh \
    's| - Vec2::splat(PIN_SIZE / 2\.0))|)|'
mutant bug "a pin leaves a rect's first corner waiting" src/add-pin.sh \
    '/    \${!from} = None;/d'
mutant bug "the hints don't say a click places a pin" src/hud-hints.sh \
    's/click: place a pin, //' "page_hud"

# ---- resizing by a corner or an end (TDDTEST56 FTR) ----
mutant bug "the hints don't say a corner resizes" src/hud-hints.sh \
    '/        _ if \${!corner} => /d' "page_hud"
mutant bug "a corner's reach ignores the zoom" src/resize-start.sh \
    's|CORNER_PX / \${!zoom};|CORNER_PX;|'
mutant bug "a small rect is all corners" src/resize-start.sh \
    's/\${v}reach\.min(bounds\.[wh] \/ 3\.0)/${v}reach/g'
mutant bug "a corner isn't grabbed from outside" src/resize-start.sh \
    's/>= -\${v}reach \/ 2\.0/>= 0.0/'
mutant bug "a selected rect's corner isn't first" src/resize-start.sh \
    's/(unselected, far)/(true, far)/g'
mutant bug "the first corner in reach wins, not the nearest" src/resize-start.sh \
    's/vec2(across, down)\.length()/0.0/'
mutant bug "a corner takes a press on another shape" src/resize-start.sh \
    's/if !on_other \&\& /if /'
mutant bug "a rect sized in percent is resized" src/resize-start.sh \
    "s/trim_end_matches(\"px\")/trim_end_matches(['p', 'x', '%'])/"
mutant bug "a resize moves the opposite corner" src/resize.sh \
    's/(at + moved, at + size)/(at + moved, at + size + moved)/'
mutant bug "a corner dragged past the other gives a negative size" src/resize.sh \
    's/(far - near)\.abs()\.max(1\.0)/(far - near)/'
mutant bug "a resize grows from the size it has now" src/resize.sh \
    's/let start = \*\${!resize}\.start\.get_or_insert(\${v}now);/${!resize}.start = Some(${v}now); let start = ${v}now;/'
mutant bug "a resize isn't by whole units" src/resize.sh \
    's/let \${v}by = (\${!pos} - \${!from})\.round()/let ${v}by = (${!pos} - ${!from})/'
mutant bug "a resize can't be undone" src/resize.sh \
    '/\.undo\.push(/d'
mutant bug "a resized rect isn't selected" src/resize.sh \
    '/\${!selection} = Selection { ids: /d'
mutant bug "a corner resizes one of several selected" src/resize-start.sh \
    's/ids\.len() > 1;/ids.len() > 99;/'
mutant bug "a resize doesn't write a missing x" src/resize.sh \
    's/None => attrs\.push((name\.to_string(), text)),/None => {}/'
# TDDTEST57 FIX
mutant bug "a line's end resizes its other end" src/resize.sh \
    's/if \${!resize}\.left { (0, 2) } else { (2, 0) }/if ${!resize}.left { (2, 0) } else { (0, 2) }/'
# TDDTEST58 FTR
mutant bug "arrows aren't resized" src/resize-start.sh \
    's/let is_arrow = /let is_arrow = false \&\& /'
# TDDTEST75 FTR
mutant bug "circles aren't resized" src/resize-start.sh \
    's/if node\.tag == "circle" \&\& at/if false \&\& at/'
mutant bug "every polyline is taken for an arrow" src/resize-start.sh \
    's/ \&\& at\.len() == 10 \&\& at\[2\.\.4\] == at\[6\.\.8\];/ \&\& at.len() >= 4;/'
mutant bug "a short line is all ends" src/resize-start.sh \
    's/\${v}reach\.min(ends\[0\]\.distance(ends\[1\]) \/ 3\.0)/${v}reach/'
mutant bug "a circle is resized from anywhere on it" src/resize-start.sh \
    's/if far <= \${v}reach\.min(at\[2\] \/ 3\.0) {/if far <= at[2] {/'
mutant bug "a resized arrow isn't straightened" src/resize.sh \
    's/ \&\& level != upright {/ \&\& false {/'
mutant bug "a line can be dragged down to nothing" src/resize.sh \
    's/            if next\[\.\.2\] == next\[2\.\.\] {/            if false {/'
mutant bug "a circle's radius can go negative" src/resize.sh \
    's/(start\[2\] + further\.round() as f64)\.max(1\.0)/start[2] + further.round() as f64/'
mutant bug "a resize dragged back keeps the new head" src/resize.sh \
    's/        if \${v}by == Vec2::ZERO$/        if false/'

# ---- <g> groups ----
mutant bug "a right-click outside any group selects the clicked node" src/select-group.sh \
    's/^    if let Some(group) = \${v}target {$/    if ${v}target.is_none() { ${!selection}.ids = ${!hit}.into_iter().collect(); } if let Some(group) = ${v}target {/'
mutant bug "a right-click doesn't go up from the selected group" src/select-group.sh \
    's/let mut \${v}from: Option<usize> = if \${v}inside_group {/let mut ${v}from: Option<usize> = if false {/'
mutant bug "empty space doesn't count as inside the group" src/select-group.sh \
    's/\${v}inside_group = \${v}inside_group || \${!hit}\.is_none();/let _ = 0;/'
mutant bug "a group's nested shapes are left out" src/select-group.sh \
    's/                inside = inside || at == group;/                inside = inside || (at == group \&\& node.parent == Some(group));/'
mutant bug "the clicked node isn't the one edited" src/select-group.sh \
    's/if inside \&\& SHAPE_TAGS\.contains(\&node\.tag\.as_str()) \&\& Some(id) != \${v}base {/if inside \&\& SHAPE_TAGS.contains(\&node.tag.as_str()) {/'
mutant bug "a group selection takes non-shapes" src/select-group.sh \
    's/if inside \&\& SHAPE_TAGS\.contains(\&node\.tag\.as_str()) \&\& Some(id) != \${v}base {/if inside \&\& Some(id) != ${v}base {/'
mutant bug "the group isn't remembered" src/select-group.sh \
    's/\${!selection}\.group = Some(group);/let _ = group;/'
mutant bug "a left click keeps the group" src/select.sh \
    's/\${!selection}\.group = None;/let _ = 0;/'
mutant bug "groups pass down no styles" src/draw-doc.sh \
    's/if INHERITED_ATTRS\.contains(\&name\.as_str()) {/if false {/'
mutant bug "a group's styles beat the node's own" src/draw-doc.sh \
    's/        for (name, value) in node\.attrs\.iter() {$/        for (name, value) in node.attrs.iter().filter(|_| false) {/'
mutant bug "a group's stroke beats a text's own fill for the selection color" src/draw-doc.sh \
    's/\&\& let Some(attr) = own_color_attr\.or(inherited_color_attr)/\&\& let Some(attr) = inherited_color_attr.or(own_color_attr)/'
mutant bug "transforms go unnoticed" src/transform-note.sh \
    's/let \${!note}: Option<String> = if \${v}transformed > 0 {/let ${!note}: Option<String> = if false {/'

# ---- the desktop's editor: a waited gedit, else xdg-open ----
mutant bug "a --wait flag isn't seen" src/editor-waits.sh \
    's/\["--wait", "-w", "--block"\]/["-w", "--block"]/'
mutant bug "emacsclient -n is taken to wait" src/editor-waits.sh \
    's/(\${v}in_place \&\& !\${v}no_wait)/${v}in_place/'
mutant bug "vim isn't known to wait" src/editor-waits.sh \
    's/"vi", "vim", "nvim", "nano"/"vi", "nvim", "nano"/'
mutant bug "gedit is never picked" src/editor-pick.sh \
    's/let \${v}desktop = if \${v}gedit {/let ${v}desktop = if false {/'
mutant bug "gedit isn't waited for" src/editor-pick.sh \
    's/{ "gedit --wait" }/{ "gedit" }/'
mutant bug "gedit comes before the variables" src/editor-pick.sh \
    's/        \.find(|value| !value\.trim()\.is_empty())/        .find(|value| !value.trim().is_empty() \&\& !${v}gedit)/'

# ---- node management (act.svg@31af1e4 .. @f7da138, step 19) ----
# TDDTEST28 FIX: the old app knew a node by its place, so a node drawn over
# another moved with it
mutant bug "map moves every node in the edited node's place" src/map.sh \
    's/^    for \&id in \${!others}\.iter() {$/    for id in (0..${!nodes}.len()).filter(|\&at| ${!others}.contains(\&at) || (${!nodes}[at].bounds == ${!before}.bounds \&\& ${!nodes}[at].attrs != ${!after}.attrs)).collect::<Vec<usize>>() {/'
# TDDTEST29 FTR: copy and paste (the missing selection-doc, paste-at and paste above)
mutant bug "Ctrl-C does nothing" src/ctrl-keys.sh \
    '/                KeyCode::C => \${!action} = Some(CtrlAction::Copy),/d'
mutant bug "Ctrl-V does nothing" src/ctrl-keys.sh \
    '/                KeyCode::V => \${!action} = Some(CtrlAction::Paste),/d'
# TDDTEST53 FIX
mutant bug "the Ctrl chords work while the editor is open" src/ctrl-keys.sh \
    's/    if \${!editing} {/    if false {/'
mutant bug "a key changes the shapes under a drag" src/ctrl-keys.sh \
    's/    if \${!held} \&\& !\${v}reads_only {/    if false {/'
mutant bug "a save or a copy waits for a drag to end" src/ctrl-keys.sh \
    's/    if \${!held} \&\& !\${v}reads_only {/    if ${!held} {/'
mutant bug "a paste lands where it was copied" src/paste-at.sh \
    's/        Some(anchor) => \${!pos}\.round() - anchor + Vec2::ZERO,/        Some(anchor) => Vec2::ZERO * anchor,/'
mutant bug "a paste lands its first shape at the mouse" src/paste-at.sh \
    's/        if SHAPE_TAGS\.contains(\&node\.tag\.as_str()) {/        if ${v}anchor.is_none() \&\& SHAPE_TAGS.contains(\&node.tag.as_str()) {/'
mutant bug "a clipboard with no shapes still moves" src/paste-at.sh \
    's/        None => Vec2::ZERO,/        None => ${!pos}.round(),/'
mutant bug "a paste isn't selected" src/paste.sh \
    '/            \${!selection}\.ids\.push(\${v}base + at);/d'
mutant bug "a pasted group loses what it held" src/paste.sh \
    's/Node { parent: node\.parent\.map(|parent| parent + \${v}base), src: None,/Node { parent: None, src: None,/'
mutant bug "a pasted node keeps its clipboard source" src/paste.sh \
    's/Node { parent: node\.parent\.map(|parent| parent + \${v}base), src: None,/Node { parent: node.parent.map(|parent| parent + ${v}base),/'
mutant bug "a copy of part of a group takes it all" src/selection-doc.sh \
    '/            \${v}whole\[at\] = false;/d'
mutant bug "a copied group loses its <g>" src/selection-doc.sh \
    's/map(|node| node\.tag == "g")/map(|_| false)/'
mutant bug "a nested group is copied out of the one around it" src/selection-doc.sh \
    's/unit = if \${v}whole\[at\] { at } else { unit };/unit = if ${v}whole[at] \&\& unit == id { at } else { unit };/'
mutant bug "a copy isn't in selection order" src/selection-doc.sh \
    '/    \${v}units\.sort_unstable();/d'
mutant bug "a copied group's shapes lose their place in it" src/selection-doc.sh \
    's/up - unit + base/base/'
mutant bug "a copy keeps the page's source" src/selection-doc.sh \
    's/Node { parent: None, src: None, \.\.\${!doc}/Node { parent: None, ..${!doc}/'
# TDDTEST30 FTR: cut deletes (and the missing delete-selection above)
mutant bug "Ctrl-X does nothing" src/ctrl-keys.sh \
    '/                KeyCode::X => \${!action} = Some(CtrlAction::Cut),/d'
mutant bug "a delete leaves the other nodes' parents where they were" src/delete-selection.sh \
    's/            let parent = node\.parent\.and_then(|parent| \${v}moved_to\[parent\]);/            let parent = node.parent;/'
mutant bug "a delete leaves the groups it empties" src/delete-selection.sh \
    's/emptied || \${!selection}/${!selection}/'
mutant bug "a delete leaves the group around one it empties" src/delete-selection.sh \
    's/|= !\${v}goes\[id\];/|= !${!selection}.ids.contains(\&id);/'
mutant bug "a delete takes a group with shapes left" src/delete-selection.sh \
    's/ \&\& !\${v}has_nodes\[id\];/;/'
mutant bug "a delete takes a group that was empty before" src/delete-selection.sh \
    's/ \&\& \${v}had_nodes\[id\]//'
mutant bug "a delete takes an emptied element that isn't a <g>" src/delete-selection.sh \
    's/node\.tag == "g" \&\& //'
mutant bug "a delete keeps the selection" src/delete-selection.sh \
    '/^    \${!selection} = Selection::default();$/d'
mutant bug "Backspace needs Ctrl" src/ctrl-keys.sh \
    's/        if matches!(key, KeyCode::Backspace | KeyCode::Delete) {/        if ${!ctrl} \&\& matches!(key, KeyCode::Backspace | KeyCode::Delete) {/'
mutant bug "Delete doesn't delete" src/ctrl-keys.sh \
    's/matches!(key, KeyCode::Backspace | KeyCode::Delete)/matches!(key, KeyCode::Backspace)/'
# TDDTEST31 FIX: the old app found the "?" before the node's id was written
mutant bug "the cursor lands just before the ?" src/editor-cursor.sh \
    's/let column = before\.rsplit(.\\n.)\.next()\.unwrap_or("")\.chars()\.count() + 1;/let column = before.rsplit(\x27\\n\x27).next().unwrap_or("").chars().count();/'
mutant bug "the cursor counts a ? in an attribute" src/editor-cursor.sh \
    's/let \${v}text_at = \${!xml}\.find(.>.)\.map(|at| at + 1)\.unwrap_or(\${!xml}\.len());/let ${v}text_at = 0usize;/'
mutant bug "an edit opens with the cursor at the file's start, not the text's" src/editor-cursor.sh \
    's/(\${v}text_at < \${!xml}\.len())\.then_some(\${v}text_at)/None/'
mutant bug "an edit opens with the cursor on the text's ?" src/editor-cursor.sh \
    's/let \${v}mark = if \${!new_text} {/let ${v}mark = if true {/'
mutant bug "a node with no text gets a cursor past its end" src/editor-cursor.sh \
    's/(\${v}text_at < \${!xml}\.len())\.then_some/(${v}text_at <= ${!xml}.len()).then_some/'
mutant bug "the cursor's line is always the first" src/editor-cursor.sh \
    's/let line = before\.matches(.\\n.)\.count() + 1;/let line = 1;/'
mutant bug "every editor gets +line:col" src/editor-cursor.sh \
    's/            _ => String::new(),/            _ => format!("+{}:{}", line, column),/'
mutant bug "nano gets emacs' +line:col" src/editor-cursor.sh \
    's/"nano" => format!("+{},{}", line, column),/"nano" => format!("+{}:{}", line, column),/'
mutant bug "vim gets no cursor" src/editor-cursor.sh \
    '/            "vi" | "vim" | "nvim" => /d'
# gh-18: click-drag drawing
mutant bug "a click ends its shape where it was let go" src/draw-release.sh \
    's/if \${!press}\.drag \&\& \${!from}\.is_some()/if ${!from}.is_some()/'
mutant bug "a drag doesn't end its shape" src/draw-release.sh \
    's/{ Some(\${!pos}) } else { None }/{ None } else { None }/'
mutant bug "a drag ends a shape whose first point was dropped" src/draw-release.sh \
    's/if \${!press}\.drag \&\& \${!from}\.is_some()/if ${!press}.drag/'
mutant bug "the hints don't say a drag draws" src/hud-hints.sh \
    's/"click twice or drag: draw {}, /"click twice: draw {}, /'
mutant bug "the hints don't say how to copy, cut and delete" src/hud-hints.sh \
    's/or drag: move, Ctrl-C\/Ctrl-X: copy\/cut, Backspace: delete, click again/or drag: move, click again/'
mutant bug "the hints don't say Ctrl-V pastes" src/hud-hints.sh \
    's/its group, Ctrl-V: paste, wheel/its group, wheel/'

# copy <from> <to>: the repo's scripts and crate files the tests need
copy_repo() {
    mkdir -p "$2/src" "$2/tests"
    cp "$1"/*.sh "$1/Cargo.toml" "$1/Cargo.lock" "$2/"
    # its own package name, so its builds never overwrite the real crate's in
    # the shared target directory (same name, same version, same hashes)
    sed -i 's/^name = "gram"$/name = "gram-mutant"/' "$2/Cargo.toml"
    # a workspace of its own: it sits inside the repo (target/mutants), so
    # cargo would otherwise take the repo's Cargo.toml for its workspace, and
    # that fails to load where src/main.rs isn't generated (CI's shards)
    printf '\n[workspace]\n' >> "$2/Cargo.toml"
    rm -f "$2/src/"*.sh
    cp "$1/src/"*.sh "$2/src/"
    cp "$1/tests/"*.test.sh "$2/tests/"
    # the example diagrams some tests open (docs/examples)
    rm -rf "$2/docs"
    cp -r "$1/docs" "$2/docs"
    # cargo needs the bin target to exist; the tests don't compile it
    [[ -f "$2/src/main.rs" ]] || echo 'fn main() {}' > "$2/src/main.rs"
}

# run_tests <log> <tests>: generate the given test binaries' files into the
# mutant crate (rewriting a file only if it changed, so cargo skips the
# rest) and run them. <tests> is "all" (every test binary) or test binary
# names (tests/<name>.rs).
run_tests() {
    local f name out args=()
    for f in "${RN_CRATE}/tests/"*.test.sh; do
        name=$(basename "${f}" .test.sh)
        name="${name//-/_}"
        if [[ "$2" != all ]] && ! [[ " $2 " == *" ${name} "* ]]; then
            continue
        fi
        out="${RN_CRATE}/tests/${name}.rs"
        "${f}" > "${out}.new" 2>> "$1" || return 3
        if cmp -s "${out}.new" "${out}"; then rm "${out}.new"; else mv "${out}.new" "${out}"; fi
    done
    if [[ "$2" == all ]]; then
        args=(--test '*')
    else
        for name in $2; do args+=(--test "${name}"); done
    fi
    (cd "${RN_CRATE}" && cargo test "${args[@]}" --no-run -q) >> "$1" 2>&1 || return 2
    (cd "${RN_CRATE}" && cargo test "${args[@]}" --no-fail-fast -q) >> "$1" 2>&1 || return 1
    return 0
}

# mutant_tests <i>: the tests to run against mutant i
mutant_tests() {
    local file names=""
    if [[ -n "${MT_TESTS[$1]}" ]]; then
        echo "${MT_TESTS[$1]}"
        return
    fi
    for file in ${MT_FILES[$1]}; do
        names+=" $(tests_for "${file}")"
    done
    echo "${names}" | tr ' ' '\n' | grep -v '^$' | sort -u | paste -sd ' '
}

# ---- which mutants run ----
RN_SELECTED=("${!MT_NAMES[@]}")
if [[ -n "${RN_CHANGED}" ]]; then
    git rev-parse --verify -q "${RN_CHANGED}" > /dev/null || {
        echo "--changed: no such ref: ${RN_CHANGED}" >&2
        exit 2
    }
    # files changed against the ref (committed, staged or not), and new ones
    rn_files=$( (git diff --name-only "${RN_CHANGED}" -- && git ls-files --others --exclude-standard) | sort -u)
    # the files a mutant can touch: changed snippets, and the snippets each
    # changed test file inlines
    rn_touched=$(echo "${rn_files}" | grep -E '^src/.*\.sh$')
    for test_file in $(echo "${rn_files}" | grep -E '^tests/.*\.test\.sh$'); do
        [[ -f "${test_file}" ]] || continue
        rn_touched+=$'\n'$(grep -o '` \./[a-z0-9-]*\.sh' "${test_file}" | sed 's/^` \.\//src\//' | sort -u)
    done
    # mutants added or edited in this file, by name, and the snippets added to
    # the "not written" list
    rn_new_names=""
    if echo "${rn_files}" | grep -qx 'tests/mutate.sh'; then
        rn_added=$(git diff "${RN_CHANGED}" -- tests/mutate.sh | grep '^+' | grep -v '^+++')
        rn_new_names=$(echo "${rn_added}" | sed -n 's/^+mutant [a-z]* "\([^"]*\)".*/\1/p')
        # the "not written" list's lines: only snippet names, maybe with the
        # loop's "for snippet in" or "; do", or a trailing backslash
        for snippet in $(echo "${rn_added}" | grep -E '^\+( *for snippet in)? *[a-z0-9 -]+( \\|; do)?$' |
            sed -e 's/^+//' -e 's/for snippet in//' -e 's/; do$//' -e 's/\\$//'); do
            [[ -f "src/${snippet}.sh" ]] && rn_new_names+=$'\n'"${snippet}.sh not written"
        done
    fi
    RN_SELECTED=()
    for i in "${!MT_NAMES[@]}"; do
        hit=0
        for file in ${MT_FILES[$i]}; do
            echo "${rn_touched}" | grep -qx "${file}" && hit=1
        done
        echo "${rn_new_names}" | grep -qxF -- "${MT_NAMES[$i]}" && hit=1
        [[ ${hit} -eq 1 ]] && RN_SELECTED+=("${i}")
    done
fi
if [[ -n "${RN_NAME}" ]]; then
    rn_kept=()
    for i in "${RN_SELECTED[@]}"; do
        echo "${MT_NAMES[$i]}" | grep -qiE -- "${RN_NAME}" && rn_kept+=("${i}")
    done
    RN_SELECTED=("${rn_kept[@]}")
fi
if [[ -n "${RN_SHARD}" ]]; then
    rn_kept=()
    for i in "${RN_SELECTED[@]}"; do
        [[ $((i % ${RN_SHARD#*/})) -eq ${RN_SHARD%/*} ]] && rn_kept+=("${i}")
    done
    RN_SELECTED=("${rn_kept[@]}")
fi
if [[ ${RN_LIST} -eq 1 ]]; then
    for i in "${RN_SELECTED[@]}"; do
        printf '%-8s %s  (%s: %s)\n' "${MT_KINDS[$i]}" "${MT_NAMES[$i]}" "${MT_FILES[$i]}" "$(mutant_tests "${i}")"
    done
    echo "${#RN_SELECTED[@]} of ${#MT_NAMES[@]} mutants"
    exit 0
fi
# the kill list starts empty, so a shard with nothing to run still leaves one
[[ -n "${RN_KILLERS_OUT}" ]] && : > "${RN_KILLERS_OUT}"
RN_FILTERED=0
[[ -n "${RN_CHANGED}${RN_NAME}${RN_SHARD}" ]] && RN_FILTERED=1
if [[ ${RN_FILTERED} -eq 1 ]]; then
    echo "running ${#RN_SELECTED[@]} of ${#MT_NAMES[@]} mutants${RN_CHANGED:+ (changed against ${RN_CHANGED})}${RN_NAME:+ (name matching ${RN_NAME})}${RN_SHARD:+ (shard ${RN_SHARD})}"
    if [[ ${#RN_SELECTED[@]} -eq 0 ]]; then
        echo "no mutants to run"
        exit 0
    fi
fi

# the real code must pass first, or every mutant would look killed
copy_repo "${RN_DIR}" "${RN_CRATE}"
run_tests "${RN_LOGS}/baseline.log" all
if [[ $? -ne 0 ]]; then
    cat "${RN_LOGS}/baseline.log" >&2
    echo "baseline: the unmutated app fails its tests, fix that first" >&2
    exit 1
fi
echo "baseline: passes"

RN_BAD=0
RN_KILLERS=""
for i in "${RN_SELECTED[@]}"; do
    kind="${MT_KINDS[$i]}"
    name="${MT_NAMES[$i]}"
    log="${RN_LOGS}/mutant-${i}.log"
    copy_repo "${RN_DIR}" "${RN_CRATE}"

    changed=0
    for file in ${MT_FILES[$i]}; do
        sed -i "${MT_SEDS[$i]}" "${RN_CRATE}/${file}"
        cmp -s "${RN_DIR}/${file}" "${RN_CRATE}/${file}" || changed=1
    done
    # a sed that no longer matches would test the real code
    if [[ ${changed} -eq 0 ]]; then
        echo "STALE     ${name}: its sed no longer changes ${MT_FILES[$i]}"
        RN_BAD=$((RN_BAD + 1))
        continue
    fi

    run_tests "${log}" "$(mutant_tests "${i}")"
    ec=$?
    # cargo prints "---- <test> stdout ----" before each failing test's output
    killers=$(sed -n 's/^---- \([a-z0-9_]*\) stdout ----$/\1/p' "${log}" | sort -u | paste -sd ',' | sed 's/,/, /g')
    RN_KILLERS+=$'\n'$(sed -n 's/^---- \([a-z0-9_]*\) stdout ----$/\1/p' "${log}")
    if [[ ${ec} -eq 1 ]]; then
        echo "killed    ${name}"
        echo "              by: ${killers}"
    elif [[ ${ec} -eq 2 && ${kind} == missing ]]; then
        echo "killed    ${name}"
        echo "              by: compile error (tests can't build without it)"
    elif [[ ${ec} -eq 0 ]]; then
        echo "SURVIVED  ${name}: no test caught it"
        RN_BAD=$((RN_BAD + 1))
    else
        echo "BROKEN    ${name}: the mutant doesn't build or generate"
        grep -E '^error' "${log}" | head -5 | sed 's/^/              /'
        RN_BAD=$((RN_BAD + 1))
    fi
done

# leave the crate as the real code, for the next run's baseline
copy_repo "${RN_DIR}" "${RN_CRATE}"

echo "${#RN_SELECTED[@]} mutants, $((${#RN_SELECTED[@]} - RN_BAD)) killed, ${RN_BAD} not"

# the tests that killed a mutant, for a later --pairing
[[ -n "${RN_KILLERS_OUT}" ]] && echo "${RN_KILLERS}" | grep -v '^$' | sort -u > "${RN_KILLERS_OUT}"

# ---- pairing: every test kills at least one mutant (full runs only) ----
if [[ ${RN_FILTERED} -eq 0 ]]; then
    pairing_check "${RN_KILLERS}"
    RN_BAD=$((RN_BAD + RN_UNPAIRED))
fi
[[ ${RN_BAD} -eq 0 ]]
