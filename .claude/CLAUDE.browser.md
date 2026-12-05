## Browser shortcuts and status bar

The browser status bar displays shortcuts with bold formatting on the first character:
- `h:help`, `n:new`, `t:scratchpad`, etc. — letter is bold, colon and label follow
- Built using a hardcoded foreach loop inserting pairs of bold key + label text
- Click handler uses `.br.bar.help tag bind` for each shortcut to invoke the command
- Cursor changes to hand2 on hover (Enter/Leave bindings)

Current browser keys (13 total): h (help), n (new), t (scratchpad), f (favorite), s (stats), b (backup), d (delete), r (rename), i (info), c (config), z (reload), / (incremental filter), q (quit).

## Adding a new browser key

6 places to update:
1. `br_help_gui` i18n (EN + FR)
2. `br_help_tui` i18n (EN + FR)
3. Add to the status bar foreach loop in browser frame init (`.br.bar.help`)
4. `bind .br.mid.lst <x>` in the GUI block (for keyboard binding)
5. `switch -- $key` in `tui-browser`
6. BROWSER section of `help-dialog`
7. Browser shortcut tables in `README.md` and `README.fr.md`

## Profile configuration dialog

Accessible via `c` key in browser. Invoked by `profile-config-dialog` proc. **Six tabs, in this order: Profile, Display, Fonts, Schemes, Timer, Misc.** Defined in `src/gui-config.tcl` (optional module — excluded with `make GUI_CONFIG=no`).

- **Profile tab**: Global settings (default profile/scheme/language); per-profile: margin width/height, limit text width (alternative to margins - fixed character column, default 82, see `ed-apply-main-width` in `CLAUDE.editor.md`), word goal, dark mode, line spacing (%), bar height, line numbers, block cursor, blinking cursor
- **Fonts tab**: Per-profile font family (entry + available fonts listbox with scrollbar), font preview label (initialized with current font/size on open and on profile switch), font size spinbox
- **Timer tab**: Type (countdown/stopwatch), duration (spinbox), sound at end (checkbox), alert message (checkbox), show in status bar (checkbox)
- **Misc tab**: Autosave enabled/interval; Behaviour section: documents folder (entry + Browse button), browser file filter (entry, space-separated glob patterns, default `*.txt *.t2t *.md *.ini`), show all files / bypass filter (checkbox, default off), browser on start, watch file, Hemingway mode, split shrink margin, cursor restore, pinned TOC panel
- **Display tab**: Status bar zones (left/center/right entries — per-profile since 2026-09-16, own profile selector in the `statusbar_sec` frame sharing `::profile_config_profile` with the Profile/Fonts tabs, see below); Editor section (heading marker); Markup section (comment/bold/italic/underline/strikethrough markers, Markdown support)
- **Apply button**: Packed before tab content via `pack -before` so it stays visible at top; saves all tabs to globals + `ini-save`, applies theme, then refreshes live in the same process - **no `br-reload`** (see below).

**Apply applies live, no process restart** - `profile-config-dialog`'s Apply button used to call `br-reload` (kill + relaunch the whole process) unconditionally after every change, which is both slow and occasionally fails silently (`br-reload` spawns the replacement via a fire-and-forget backgrounded `exec ... &`, then unconditionally self-exits 200ms later on a timer regardless of whether the new process actually came up - a real process on the other end is never confirmed). Apply now applies everything in-process instead:
- `scheme-apply` + `apply-theme` already recolor every persistent widget (browser, editor, dialogs) live - unchanged.
- Font family/size: `.br.mid.lst` is now also reconfigured (previously only `.ed.t` was, relying on the restart to fix the browser list - a latent gap masked by the restart). `.ed.t`'s own live re-apply (font, line spacing, and margin/limit-width - see `ed-apply-main-width` in `CLAUDE.editor.md`) was itself dead code until 2026-08-12: both guards checked `[info exists ::editor_open]`, a variable that is never set anywhere in the codebase, so the block never ran regardless of whether a file was open. Fixed by checking `[winfo exists .ed.t]` instead (the widget always exists once the GUI has loaded, matching the apparent original intent - cheap to reconfigure even while the browser, not the editor, is currently shown).
- `docs_dir`: `::DOCS_DIR` is recomputed from `::cfg_docs_dir` right in the handler (previously only done once at boot in `common.tcl`), then `br-refresh` picks it up since `br-dirs` reads `::DOCS_DIR` live.
- `autosave_interval`: `autosave-stop` + `autosave-start` reschedule immediately when a file is open, instead of waiting out whatever was left of the old interval.
- Language (`lang`): the browser list itself was never a problem (headers/labels already come from a fresh `[t ...]` call every time `br-refresh` redraws), but the shortcut help bar (`.br.bar.help`) was built once as inline script code at load time with no way to redraw it. It's now `proc br-build-help-bar {}` (same code, just wrapped), called once at load and again - unconditionally, it's cheap - at the end of Apply.
- Apply ends with `br-build-help-bar` + `br-refresh` instead of `br-reload`.

`br-reload` itself is unchanged and still used as-is by the `z` key (deliberate full reload/restart, e.g. to pick up an edited script during development) - only the Apply button stopped using it.

Tab switching via `config-tab-switch {w tab}` — `pack forget` all frames, `pack` the active one, update button appearance. Tabs (in display order): `profile`, `display`, `fonts`, `schemes`, `timer`, `misc`.

Per-profile configuration stored in `::cfg_profiles` dict (keys: `font_family`, `font_size`, `margin_width`, `margin_height`, `limit_width_enabled`, `limit_width`, `word_goal`, `dark_mode`, `line_spacing`, `bar_height`, `line_numbers`, `block_cursor_gui`, `blink_cursor`, `status_left`, `status_center`, `status_right`). Values persist via the INI file (`ini-save`/`ini-load`), not `.writhdeck.json` (that file is cursors/favorites/recents/daily-stats state - see `CLAUDE.config.md`).

**Per-profile status bar (added 2026-09-16)** — `status_left`/`status_center`/`status_right` moved from pure globals to the same per-profile pattern as everything else in this dict. The read side (`ini-load`'s generic per-profile `key = value` parsing, and `profile-apply`'s key-mapping table) already handled these three keys before this date - only the GUI editing path and the write side needed work:
- **Widget**: `statusbar_sec` (Display tab) gained its own `fprof` profile selector row (`tk_optionMenu ... ::profile_config_profile`), identical in spirit to the Profile/Fonts tabs' selector - all three option menus share one variable, so changing any of them refreshes all profile-aware fields dialog-wide via the `::profile_config_profile` write trace.
- **Populate on profile switch**: `profile-config-update-profile` (`src/gui-config.tcl`) now also reads `status_left`/`status_center`/`status_right` from `[dict get $::cfg_profiles $profile ...]` (falling back to the global if the profile hasn't set them yet) and repopulates the three entry widgets - same `delete 0 end` + `insert 0 ...` pattern as the font-family entry.
- **Save**: Apply's handler now does `dict set ::cfg_profiles $profile status_left/center/right $status_l/$status_c/$status_r` instead of unconditionally overwriting the globals regardless of which profile was being edited (the pre-2026-09-16 bug - editing any profile's Display tab used to clobber the status bar for every profile at once).
- **TUI top-level mirroring**: same staleness-gap fix as `limit_width_enabled`/`line_numbers` (`CLAUDE.editor.md`) - since the TUI has no profile concept and reads the plain top-level `status_left/center/right` keys `ini-save` writes, the handler sets `::cfg_status_left/center/right` directly, before `ini-save` runs, whenever `$profile eq $def_prof` (the profile about to become the default for the next launch).
- **Live GUI refresh**: if the edited profile is also the one active in the current running session (`is_current_profile`), the existing generic `profile-apply $profile` call already refreshes `::cfg_status_left/center/right` (they were already in its per-profile key table beforehand); a `gui-status-update` call was added right after it so the open editor's bar text updates immediately rather than waiting for the next keystroke-triggered `ed-status`.

Profile values loaded on profile switch via `profile-config-update-profile {w}` — reads each key from the profile dict, falls back to global if absent. Also updates the font preview label.

**Creating a new profile (added 2026-09-16)** — "New..." button next to the Profile tab's profile selector (`profile-config-new-profile {w}`, `src/gui-config.tcl`): prompts for a name via `input-dialog`, validates it against `^\w+$` (profile names become raw `[name]` INI section headers, and `ini-load` matches those with `\w+` - see `CLAUDE.config.md`'s INI parser section; anything else, e.g. a space, would silently fail to parse as a section on the next launch and leak its keys into whichever profile precedes it in the file) and rejects an already-existing name via `info-dialog`, both localized (`profile_config_new_profile_invalid`/`_exists`, the latter with `%s`). On success: `dict set ::cfg_profiles $name {}` (an empty per-profile dict - every field falls back to whatever is currently active globally, so the new profile starts as a snapshot of current settings the moment Apply is next pressed), `profile-config-rebuild-profile-menus $w` rebuilds all four profile dropdowns (`tk_optionMenu` builds its menu once at creation time, so a dict key added at runtime doesn't otherwise appear in them) from `[lsort [dict keys $::cfg_profiles]]`, then `set ::profile_config_profile $name` selects it - which fires the existing write trace into `profile-config-update-profile` exactly as switching the dropdown by hand would, populating every tab's fields (including Display's per-profile status bar, see above) from the fallback-to-global values. Nothing is written to disk until Apply; canceling the dialog after creating a profile leaves it in `::cfg_profiles` for the rest of the running session (reappears in the dropdown if the dialog is reopened) but it never reaches the INI, so it's gone on the next launch - a deliberate simplification (no separate "staged" profile list) rather than a bug, and no different in spirit from any other unsaved field in this dialog.

Key implementation details:
- Both Profile tab and Fonts tab have a profile selector linked to the same `::profile_config_profile` variable (as of 2026-09-16 the Display tab's `statusbar_sec` also has one, sharing the same variable - see the per-profile status bar note above)
- Font preview (`$w.tab_fonts.preview`) updated in `profile-config-update-profile` and on listbox select / entry KeyRelease / spinbox command
- `-command` option on font size spinbox to trigger preview updates on button clicks
- `profile-config-update-profile` called on initial load and on profile dropdown change (via trace)
- Markup marker entries use `marker-val` on load (shows empty string for disabled markers) and on save
- docs_dir Browse button uses `tk_chooseDirectory`, stores path with `~` substitution for HOME
- Dialog created inside a toplevel window, destroyed after user closes
- `c` shortcut and `bind .br.mid.lst <c>` guarded with `[info procs profile-config-dialog] ne ""` — absent when `GUI_CONFIG=no`

**TUI config dialog** (`tui-config-dialog`) — same two functional tabs (Timer, Misc); TAB key switches tabs; `\033[2J` on tab switch to clear stale lines from previous tab; UP/DOWN navigate fields, LEFT/RIGHT/SPACE adjust values, `s` saves, `q` cancels.

## Browser entry types (`::br_entries`)

| Type       | Notes                                                                                                |
| ---------- | ---------------------------------------------------------------------------------------------------- |
| `header`   | Section separator. `dir=""` → label = `name` field (Favorites, Recents). `dir≠""` → abbreviated path |
| `file`     | File in a watched folder                                                                             |
| `favorite` | Pinned file (any folder)                                                                             |
| `recent`   | Recent file outside watched folders (deduplicated)                                                   |

Section order: `DOCS_DIR_DEFAULT` → `DOCS_DIR` (if custom) → Favorites → Recents.
`br-active-dir` walks up to the nearest `header`; if `dir=""` returns `DOCS_DIR_DEFAULT`.

## Browser file filter

`list-docs {dir}` (`src/common.tcl`, shared GUI/TUI) filters the main directory listing by `::cfg_browser_filter` — a space-separated list of glob patterns (default `*.txt *.t2t *.md *.ini`), matched case-insensitively against the filename via `string match`. Empty filter = show everything. `::cfg_browser_show_all` (default off) bypasses the filter entirely regardless of `cfg_browser_filter`.

Both settings are editable on the Misc tab (`ffilter` entry, immediately followed by the standalone `fshowall` checkbox right below it, then the `fsubdirs` checkbox for `browser_subdirs`). Note: favorites/recents (`build-extra-entries`) are **not** filtered — only the main directory listing.

## Incremental filter ("/" key)

Live substring filter on top of the extension filter above. Shared state: `::br_type_filter` + `br-filter-match {name}` (`src/common.tcl`) — case-insensitive `string first` (no glob), empty = match all. Applied to `file`/`favorite`/`recent` entries in `br-refresh` (GUI) and the `tui-browser` entry-building loop; `dir`/`updir`/`header` entries are never filtered. Not persisted (transient, reset on restart).

- **GUI**: `/` calls `br-filter-begin` — packs a `.br.filter` frame (label `/` + entry bound to `::br_type_filter`) above the status bar, `<KeyRelease>` triggers `br-refresh`. ESC or a second `/` (in the entry or in the list) calls `br-filter-end` (clears + destroys + refocuses list) — `/` is never needed as a filter character; the list `<slash>` binding toggles (`br-filter-end` if `.br.filter` exists or filter active, else `br-filter-begin`). Return/Up/Down refocus the list keeping the filter (bar stays visible as indicator). Also a clickable `/:filter` shortcut in the help bar (`br_key_filter`).
- **TUI**: `/` sets the local `fmode` flag in `tui-browser`; while set, printable keys append to `::br_type_filter`, BACKSPACE deletes (exits when empty), ENTER keeps the filter and returns to normal keys, ESC or `/` clears and exits; UP/DOWN/HOME/END fall through to navigation. Bottom-left bar shows `/text` (+ trailing `_` while typing). ESC or `/` with a filter active (outside fmode) clears it (`/` with no filter re-enters fmode).
- i18n keys: `br_key_filter`, `br_help_filter` (GUI-only block); `/:filter` added to `br_help_tui`/`br_help_gui` in all 6 languages.

## Subfolder navigation (optional module `src/subdirs.tcl`)

Explorer-style browsing of subdirectories inside the document folders. Optional all-or-nothing module (`SUBDIRS_NAV` build flag, excluded by default from `writhdeck-mini.tcl`/`writhdeck-jim.tcl`, same pattern as analysis); every call site is guarded with `[info procs list-subdirs] ne ""`. Also gated at runtime by `::cfg_browser_subdirs` (`browser_subdirs` in `[behaviour]`, default `yes`).

- **Module exports**: `list-subdirs {dir}` (immediate subdirs, tails, sorted, hidden dirs + `backups` skipped), `br-is-root {dir}` (is `dir` one of `br-dirs`?), and the state var `::br_cwd` (`""` = normal multi-section root view; a path = single-folder navigation view of that dir).
- **`nav-dir-entries {dir}`** (`src/common.tcl`, not this module - always present, degrades gracefully to a flat file listing when `src/subdirs.tcl` is absent or `browser_subdirs` is off) — builds the `{updir/dir/file}` entry list for one directory: `..` + `list-subdirs` (if available) + `list-docs`. Factors out exactly what `tui-browser`'s single-folder nav view (`br_cwd != ""`) needs; also used standalone by `tui-open-dialog` (the Ctrl+O floating file picker, see **TUI "open file" dialog** in `CLAUDE.tui.md`), which has no multi-section root view of its own.
- **Two new `::br_entries` types**: `dir` (`{dir parentdir subname}`, rendered `subname/`) and `updir` (`{updir parentdir ".."}`, rendered `../`). Both are selectable but excluded from `br-selected` (file ops never act on them).
- **Root view** (`br_cwd == ""`): Favorites/Recents as before, then under each `br-dirs` header the subfolders (`dir` entries) followed by files. **Nav view** (`br_cwd != ""`): single header + `..` + subfolders + files, no Favorites/Recents.
- **GUI** (`gui.tcl`): `br-open` routes `dir`→`br-cwd-enter`, `updir`→`br-cwd-up`; `br-selected-raw` returns the raw entry. Up-level bound on `<BackSpace>` and `<Left>`. New files (`br-new` via `br-active-dir`) land in the current folder (header dir = `br_cwd`).
- **TUI** (`tui-browser`): local `cwd` var (not the global), `_subnav` flag, `fidx` includes dir/updir, ENTER navigates, `BACKSPACE`/`LEFT` go up, file ops (i/f/s/b/d/r) guarded by `$ctype in {file recent favorite}`. Bottom bar shows `cwd` when navigating.

## Pinned TOC panel — F11 vs Shift+Ctrl+F11

`cfg_key_toc` (default `F11`) opens the TOC: as a floating popup (`toc-show`) normally, or toggles the pinned side panel (`toc-panel-toggle`) when `cfg_toc_pinned` is on. `cfg_key_toc_pinned` (default `Control-Shift-F11`) always toggles the pinned panel via `toc-panel-toggle`, regardless of `cfg_toc_pinned` — letting users open the panel once even while in popup mode.

`toc-panel-toggle` calls `toc-panel-open`/`toc-panel-close` based on `::toc_panel_open`. Bound (GUI only, not in `writhdeck-cli.tcl`) on: `.ed.t` (main editor), each `split-make-pane` peer, the WS2 pane (`.ed.pw.r.t`), and `.ed.toc.lst` (closes the panel from inside it).

All `toc-panel-*` procs live in the optional module `src/gui-toc-panel.tcl` (`GUI_TOC_PANEL=no` to exclude); every binding/call site is guarded with `[info procs toc-panel-toggle] ne ""` or gated by `::toc_panel_open` (see CLAUDE.md **Generated file structure**).

**Current-chapter highlight tracks cursor moves, not just edits (2026-08-23)** — `toc-panel-select-near-cursor` (selects the listbox entry whose heading line is <= the cursor's, i.e. the chapter currently being written) already existed but was only reachable via `toc-panel-refresh`, itself only called at the end of `highlight-headings` — so the highlight went stale on pure cursor movement (arrow keys, clicks) that didn't also edit text. Fixed by adding a call in `ed-status` (`src/gui.tcl`, runs on every cursor-move event, not just text changes), guarded with `[info procs toc-panel-select-near-cursor] ne "" ` and `$::toc_panel_open`. **Must stay cheap - it runs twice per keystroke** (fix 2026-12-05): it used to call `toc-collect` (re-parses every line, ~8 ms on a 90k-word file) plus an unconditional listbox `selection set` (claims X PRIMARY - a clipboard manager like parcellite then re-reads it every time). That pushed a keystroke to ~36 ms, past the X autorepeat interval (33 ms): events never stopped arriving, Tk never reached idle, and a held key (Delete/BackSpace/letter) showed nothing until release - only with the panel open. Now it reads `::toc_panel_headings` (cached by `toc-panel-fill`, i.e. on open and in `toc-panel-refresh` at the end of the debounced `highlight-headings`), only touches the listbox when `curselection` differs, and `option add *Listbox.exportSelection 0` (`src/gui.tcl`, next to the `*Text` one) keeps listboxes off PRIMARY. Back to ~1 ms/key. Xvfb shows the CPU part (`time {event generate ...; update}`) but not the PRIMARY/clipboard-manager part.

## GUI-specific patterns

**Browser bottom widgets need pack-order priority** — `.br.bar` and `.br.filter` are packed with `-before .br.mid` so they precede the list in packing order. The list Text widget requests 24 lines of height; with a large browser font that exceeds the window, and Tk's packer squeezes the *last*-packed slaves out first — without `-before`, the bottom bar and filter disappear entirely. Keep `-before .br.mid` on any new widget packed under the list.

**Help dialog close** — use `after idle [list destroy $w]; break` on keyboard bindings inside the Text widget; plain `destroy` triggers `<<TkTextBackspace>>` on the already-destroyed widget. `help-dialog` (`src/gui.tcl`) closes on `q`, `Ctrl+H` (retyping the open key toggles it closed), and, since 2026-08-23, **`Escape`** too (`bind $w.t <Escape>` / `bind $w <Escape>`, same idle-destroy pattern, added alongside the existing bindings rather than replacing any of them) — its "File info" section (shown only when `$::filename ne ""`) also gained a "Words (no comments)" row via `words-no-comments` (see `CLAUDE.tui.md`'s `tui-help-dialog` entry for the shared helper and the TUI side of the same change).

**`grab $w` after `update`** — in Toplevel dialogs, `grab $w` must be called only after `update` and after all widgets are packed. Calling it immediately after `toplevel $w` (before any widgets exist) fails with "grab failed: window not viewable".

**Repetitions dialog opens centered on the current line (2026-08-23)** — `repetitions-dialog {fpath}` (`src/analysis.tcl`) tracks each row's own line number inside `$w.f.t` as it inserts them (`[lindex [split [$w.f.t index end-1c] .] 0]` right before each row's `insert`, into `_rowlines`), resolves the editor's current cursor line via `repetitions-current-line {fpath}` (0 if `fpath` isn't the file currently open in `.ed` — e.g. invoked from the browser's `a` key on an unopened file — no centering in that case), then picks the row whose source line1 is numerically closest and centers it with the new generic helper `dlg-text-center-line {t line}` (computes visible line count from `winfo height`/`font metrics -linespace`, `$t yview` to `line - visible/2`). **Must run after `update`/packing, not via `after idle` scheduled earlier in the proc** — an `after idle` queued during content-building fires *before* the pack calls' own geometry idle callback (same FIFO idle-queue ordering issue), so `winfo height` there reads a too-small/unrealized size and under-scrolls; the actual `dlg-text-center-line` call is made explicitly right after the proc's own `update`, before `grab`. Verified centering is correct on both proportions: a short list where the target sits near the end (Tk's `yview` clamps rather than leaving blank trailing space — same "less than perfectly centered but the row is genuinely at the bottom of the visible content" outcome web's native `scrollIntoView({block:'center'})` also produces there) and a long list (721 rows) where the target is genuinely mid-list (~55% scroll position for a cursor at ~50% of the document). TUI equivalent: `tui-repetitions-dialog`'s `curline` param, see `CLAUDE.tui.md`.

**`quit-app`** — only prompts to save if `$::filename ne "" || $::scratchpad`.

**`open-file-dialog`** — uses `[file dirname $::filename]` as `initialdir` when a file is open, otherwise `DOCS_DIR_DEFAULT`.
