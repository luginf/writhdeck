## Color schemes

Scheme files live in `src/schemes/` — one `.tcl` file per scheme, auto-detected by the Makefile (`AVAILABLE_SCHEMES`). Each file calls `dict set ::scheme_defs NAME { ... }` with 18 color keys:

| Key | Description |
|-----|-------------|
| `color_bg` / `color_bg_alt` | Background (dark / light) |
| `color_fg` / `color_fg_alt` | Text foreground (dark / light) |
| `color_bg_bar` / `color_bg_bar_alt` | Status bar background |
| `color_fg_bar` / `color_fg_bar_alt` | Status bar foreground |
| `color_bg_sel` / `color_bg_sel_alt` | Selection background |
| `color_heading` / `color_heading_alt` | Heading color |
| `color_comment` / `color_comment_alt` | Comment/dim color |
| `color_markup` / `color_markup_alt` | Inline markup color |
| `color_bg2` / `color_bg2_alt` | Editor frame outer background (falls back to `color_bg` if absent) |

**Available schemes and their canonical references:**

| Scheme | Reference | Notes |
|--------|-----------|-------|
| `default` | WrithDeck built-in | Defined in `src/schemes/default.tcl` and written to INI by `ini-save` |
| `solarized` | Ethan Schoonover — ethanschoonover.com/solarized | All base colors canonical; `color_bg_sel` (#004555) is a custom choice |
| `gruvbox` | morhetz — github.com/morhetz/gruvbox | Fully canonical |
| `everforest` | sainnhe — github.com/sainnhepark/everforest | Dark medium variant; comment greys are reasonable approximations |
| `nord` | Arctic Ice Studio — nordtheme.com | Fully canonical (nord0–nord10 palette) |
| `alt01` | WrithDeck built-in | Dark red/bordeaux palette |
| `alt02` | WrithDeck built-in | Warm brown/orange palette (derived from alt01 variant) |
| `retro` | WrithDeck built-in | Dark: phosphor green (#33ff33) on near-black (#0a0a0a); light: black on white |

**RULE — never modify color values without asking the user explicitly.** Color choices are deliberate aesthetic decisions. When working on scheme files, only change what the user has explicitly approved.

**Selection text color** — always pair `-selectbackground $bg_sel` with `-selectforeground $fg` on every Tk Text widget. Without `-selectforeground`, Tk inverts the text color in dark mode, making selected text unreadable. Required on all Text widget creations: `.br.mid.lst`, `.br.bar.help`, `.ed.t`, `.ed.ln`, dialog text widgets (`$w.t` in info/stats/help dialogs), `split-make-pane` peer widgets, `split-ws2-open` independent widget. Also needed in `theme-reload` configure calls (~lines 1303, 1336).

## TUI colors (`[tui_colors]` INI section)

ANSI 16-color palette for TUI/TTY mode. Enabled by default (`tui_colors = yes`).

**Naming (renamed 2026-09-09)**: these keys used to be `tui_col_*` ("col" reads ambiguously as "column" elsewhere in the codebase, e.g. `cx`/line-column concepts). `ini-load` still accepts the old `tui_col_*` names as a deprecated alias for the six keys that predate this rename (`heading`/`comment`/`markup`/`bar_fg`/`bar_bg`/`sel_bg`) so an existing `~/.writhdeck.ini` keeps working — see the `tui_col_heading`/etc. cases right after the `tui_color_*` ones in `ini-load`'s switch (`src/config.tcl`). `ini-save` only ever writes `tui_color_*`, so a saved INI self-migrates on first save. The other keys (`fg`/`bg`/`_alt` variants) were introduced after the rename and have no legacy alias.

**Config keys** (`src/config.tcl` defaults, `[tui_colors]` section in INI):
- `tui_colors` — `yes`/`no` master switch
- `tui_color_heading` — heading lines (`#` marker) → default `red`
- `tui_color_comment` — comment/dim lines (`//`, `>`) → default `white`
- `tui_color_markup` — inline bold/italic markers → default `green`
- `tui_color_bar_fg` / `tui_color_bar_bg` — status bar fg/bg → default `black` / `yellow`
- `tui_color_sel_bg` — selection background (empty = reverse video) → default empty
- `tui_color_fg` / `tui_color_bg` (added 2026-09-09) — base editor text/background color → default empty (terminal's own default, unchanged). The only keys that let you actually override the terminal's background, not just individual elements (headings/comments/markup all still sit *on* whatever background is active). Only really useful combined with `tui_truecolor = yes`, since a named 16-color background is just as theme-dependent as everything else here.
- `tui_color_heading_alt` / `tui_color_comment_alt` / `tui_color_markup_alt` / `tui_color_fg_alt` / `tui_color_bg_alt` — used instead of the base five when `dark_mode = no` (light mode) → default `red` / `blue` / `green` / empty / empty. `bright_black` (the original comment default) frequently renders identically to plain black in light-themed terminal color schemes (VTE-based terminals, xterm), which made comment lines blend into normal text — and, confirmed 2026-09-08 against a real VTE-based dark-background terminal, `bright_black` can be near-invisible in dark mode too (mapped to a very dark gray/teal close to the black background in that terminal's own palette). A gray/brightness-based color is unreliable across terminal palettes in general; hue-based colors are far more reliably kept distinct from both black and white backgrounds. `tui_color_comment` (dark/base) default was changed from `bright_black` to `white` (user's explicit choice, tested against their own dark-background VTE terminal) — note `white` (ANSI 7) is itself commonly the terminal's own default foreground shade (a light gray, not pure white; `bright_white`/15 is the real white), so it risks matching normal text again on terminals where the default fg *is* exactly ANSI white; this default should be revisited if that recurs. `tui_color_comment_alt` (light) is `blue` — plain (non-bright) `blue` is itself a known-bad choice **on a dark background** (historically too dark/low-contrast there), so don't reuse it for the dark-mode default if `white` needs replacing.

**Color names**: `black red green yellow blue magenta cyan white` + `bright_black bright_red bright_green bright_yellow bright_blue bright_magenta bright_cyan bright_white`.

**Implementation** (`src/tui.tcl`):
- `tui-ansi-color {name is_bg}` — converts color name, numeric index, or hex value to ANSI escape. In 16-color mode: `3x`/`9x` fg, `4x`/`10x` bg. In 256-color mode: `38;5;N` fg, `48;5;N` bg. In truecolor mode: `38;2;R;G;B` fg, `48;2;R;G;B` bg. Returns `""` for unknown names.
- `tui-attr heading` / `tui-attr dim-text` / `tui-attr markup-line` — pick the base or `_alt` color based on `cfg_dark_mode`, then emit it when `cfg_tui_colors` is on (bar/sel colors are not mode-dependent, no `_alt` variant)
- `tui-attr sel` — emits `sel_bg` color or falls back to reverse video (`\033[7m`)
- `tui-bar` — uses `bar_fg`/`bar_bg` colors instead of reverse video
- `tui-inline-esc` — same base/`_alt` selection for the `markup` color in inline span escapes; uses `sel_bg` for selection instead of code 7
- When `tui_colors = no`, comment lines fall back to plain SGR faint (`\033[2m`) regardless of `dark_mode` — this attribute is inconsistently rendered across terminals (some ignore it outright), so a real color (the default, on) is the more portable choice for comment visibility.

**Base fg/bg propagation** (`tui-base-attr {}`, added 2026-09-09) — a terminal only paints the background/foreground you last told it to via SGR codes; a plain `\033[0m` reset reverts to *the terminal's own* default colors, not to `tui_color_fg`/`tui_color_bg`. Every place that resets with `\033[0m` therefore re-emits `[tui-base-attr]` (which returns `""`, a no-op, when `tui_color_fg`/`bg` are unset — the pre-2026-09-09 behavior) right after: `tui-attr off`, the `sel` branch's early-return reset, both resets inside `tui-render-inline-seg` (mid-segment style change and end-of-segment), and the initial `\033[2J` in `tui-init` (a terminal's erase/clear fills using whatever background is *currently active*, so the base color must be set *before* clearing, not after, or the first frame flashes the wrong background for one paint). This makes the custom background propagate to blank padding and fill areas too, since virtually every row-drawing code path ends with `tui-attr off` before the next row/padding is written — no per-call-site painting needed. `tui-cleanup` deliberately uses a **plain** `\033[0m` (not `tui-base-attr`) before its own final `\033[2J`, so quitting restores the terminal's actual default colors instead of leaving a forced background tinting the shell after exit.

**256-color mode** (`tui_256colors = yes`): uses `\033[38;5;Nm]` / `\033[48;5;Nm]`. Named colors map to indices 0-15 (same palette, always distinct). Numeric values 0-255 accepted directly in INI (e.g. `tui_color_heading = 214` for orange). Note: `bright_*` in 16-color mode may look identical to the normal variant on some TTY (terminal-palette dependent); 256-color mode guarantees the distinction — but the 16/256-color palette entries themselves (including index 0-15) are still whatever the terminal's own theme maps them to, so a given index/name can still render differently across terminals.

**Truecolor mode** (`tui_truecolor = yes`, added 2026-09-08): uses `\033[38;2;R;G;Bm]` / `\033[48;2;R;G;Bm]` — 24-bit RGB, entirely bypassing the terminal's palette/theme. This is the only mode that gives a color guaranteed to look the same everywhere it's supported, which is what actually fixes "this color is invisible/different on my terminal's theme" complaints instead of just picking a different name and hoping. `tui_color_*` values are given as `#RRGGBB` (or `RRGGBB`, the leading `#` is optional) hex when this is on — `tui-ansi-color` checks for a 6-hex-digit value first, before falling through to the named-color switch, so named colors (`red`, `bright_black`, ...) still resolve to normal 16-color codes even with `tui_truecolor = yes`; only keys actually written as hex use RGB. Needs a truecolor-capable terminal — true of essentially all modern GUI terminal emulators (VTE-based: gnome-terminal/konsole/xfce4-terminal; xterm; kitty; alacritty) but **not** the plain Linux console/VT (fbcon) outside of X, which stays limited to its 16-color palette regardless of this setting — there is no capability detection, so a user on a real VT who sets this will just get raw unrecognized escape codes printed as garbage; document this rather than defaulting it on. `tui_256colors` is ignored for any `tui_color_*` value that resolves as hex once truecolor is on (hex takes priority over the numeric-256 branch), but named/numeric values on other keys still respect it.

**RULE** — `tui-attr dim` (typewriter focus, line numbers, separators) is always dim regardless of color settings. Only `dim-text` (comment marker lines) uses the comment color.

**Activation** — edit `~/.writhdeck.ini` (`tui_colors = yes`) and restart, or use the in-TUI theme editor below (applies live in the same session, no restart). TUI has no `z` reload; a *hand-edited* INI still requires a full restart to pick up.

## TUI theme editor (optional module `src/tui-theme-editor.tcl`)

A third "Theme" tab in `tui-config-dialog` (`c` from the browser or cmd-mode, same dialog as Timer/Misc) lets you set every `tui_color_*` value and the `tui_colors`/`tui_256colors`/`tui_truecolor` toggles from inside the TUI, instead of hand-editing the INI. Optional all-or-nothing module, same pattern as `src/analysis.tcl`/`src/subdirs.tcl` (`TUI_THEME_EDITOR=no` to exclude; off by default in `writhdeck-mini.tcl`/`writhdeck-jim.tcl`, `MINI_TUI_THEME_EDITOR=yes`/`JIM_TUI_THEME_EDITOR=yes` to include) — see `.claude/CLAUDE.build.md`. When excluded, `tui-config-dialog` (`src/tui.tcl`, core/always-present) falls back to its original two tabs; every reference to the module there is guarded with `[info procs tui-theme-editor-init] ne ""`.

**Layout** (`tui-theme-editor-lines`, `theme-editor-field-spec` in the module) — 17 fields, UP/DOWN to navigate, `>` marks the selected row:
- **Presets**: one field, see below.
- **Master**: `tui_colors`/`tui_256colors`/`tui_truecolor` toggles (LEFT/RIGHT/space flips on/off).
- **Dark colors**: `heading`/`comment`/`markup`/`bar_fg`/`bar_bg`/`sel_bg`/`fg`/`bg` (the base five plus the three that have no `_alt` variant - see the table above).
- **Light colors**: `heading_alt`/`comment_alt`/`markup_alt`/`fg_alt`/`bg_alt` (only the five that actually have a light variant).

**Presets** (`theme-editor-preset-list`, `tui-theme-editor-apply-preset`) — since a "look" spans three independent color representations (a 16-color name, a 256-color index, a truecolor hex), hand-tuning all 13 color fields for each mode separately is tedious; the Presets field lets you fill them all in one action instead. LEFT/RIGHT *browses* preset names (no effect yet, just changes what's highlighted); `space` or `ENTER` *applies* the highlighted one, overwriting all 13 color fields (the 3 mode toggles and the preset field itself are untouched). Two preset sources, both listed together:
- **Built-in TUI-native presets** (`::tui_theme_defs`, in the module) — `ansi-default` (the project's current defaults, expressed as ANSI names with their 256/hex equivalents derived from a fixed reference table) and `ansi-warm` (a hand-picked warm palette, same numbers as the commented-out example `ini-save` writes into a fresh INI; its dark colors are truecolor-first, with 256/name derived from the hex). Each field stores an explicit `{name <ansi16> 256 <index> hex <#RRGGBB>}` triple, so applying a preset always finds a value for whichever mode is active.
- **Presets derived from the GUI color schemes** (`src/schemes/*.tcl`, `::scheme_defs`) — one `gui:<scheme name>` entry per scheme actually bundled into the running build (so this list tracks `SCHEMES`/`CLI_SCHEMES` - a CLI build with the default `CLI_SCHEMES="default alt01"` only offers `gui:default`/`gui:alt01`; build with more schemes to get more presets here, e.g. `make CLI_SCHEMES="default alt01 nord solarized ..."`). GUI schemes already carry hex colors for dark and light mode (`color_heading`/`color_heading_alt`/etc.), which map directly onto the TUI dark/`_alt` split - `bar_fg`/`bar_bg`/`sel_bg` (no `_alt` in TUI) use the scheme's dark-mode `color_fg_bar`/`color_bg_bar`/`color_bg_sel`. No separate data to maintain; this is computed on the fly in `tui-theme-value-from-gui-scheme`, not stored.

Applying a preset picks the representation to write - hex (`truecolor` on), else a 256 index (`256colors` on), else a named color - based on the tab's *own in-progress* toggle state at the moment you press space/ENTER, not the currently-saved config; re-applying the same preset after flipping a toggle fills in the right kind of value for the new mode. A hex-only truecolor color with no clean 16-color equivalent gets `hex-to-ansi16-name`'s nearest match (Euclidean RGB distance against a fixed 16-color reference table, `::ansi16_hex`); a 256-color index is the standard "6-level color cube (16-231) + 24-step greyscale ramp (232-255), pick whichever is closer" approximation (`hex-to-256`) used by most terminal color-approximation tools.

**Live preview while browsing** - while the cursor sits on the Presets row (`sel == 0`), every color row below shows a `~` flag and previews the *highlighted* (not applied) preset instead of the real saved fields, updating on every LEFT/RIGHT as you browse - so you see the actual look before committing. `tui-theme-editor-lines` builds this by calling `tui-theme-editor-apply-preset` itself against a throwaway copy of `state` (never the real one held by `tui-config-dialog`'s loop), so the preview is guaranteed to be pixel-for-pixel (well, cell-for-cell) what applying would actually produce, not a separate approximation. Moving off that row (UP/DOWN to a toggle or a color field) drops the `~` flags and reverts every swatch to the real committed values; nothing is written to `::cfg_tui_*`/the INI until space/ENTER on the Presets row itself.

Each color row shows the current value (or `(default)`/`(reverse)` for an empty `fg`/`bg`/`sel_bg`) plus a live preview swatch rendered with the *real* `tui-ansi-color` (`src/tui.tcl`) - not a re-implementation - so the preview is always exactly what the color will actually look like once saved. `tui-ansi-color` reads `::cfg_tui_truecolor`/`::cfg_tui_256colors` as globals; `tui-theme-editor-lines` temporarily borrows them to the tab's own in-progress (unsaved) toggle values for the span of building one frame, then restores the real globals immediately after - safe since nothing else runs in between (single-threaded, no I/O in the gap). Background-type fields (`bar_bg`, `sel_bg`, `bg`, `bg_alt`) preview as a filled block (three spaces with the color as background); foreground-type fields preview as `###` in that color. Per the "no Unicode symbols" rule, the swatch itself is plain ASCII (`###`/spaces) - only the ANSI/truecolor escape codes carry the actual color, exactly as they would in normal use.

**Editing a color value**: LEFT/RIGHT cycles through the 16 named ANSI colors plus an empty "default/reverse" stop (`::theme_editor_color_names`); `h` opens a free-text prompt (`tui-prompt`, same widget the synonym lookup uses) accepting a `#RRGGBB` hex value (only takes visible effect once `truecolor` is on - same rule as hand-editing the INI) or any other raw string the INI itself would accept (a 0-255 numeric index for `256colors` mode, or a color name). Pressing ESC in the prompt cancels without changing the field (checked via `::tui_escaped`, distinct from submitting a genuinely empty string, which clears the field).

**Saving**: `s` (same key as the Timer/Misc tabs) calls `tui-theme-editor-apply` - which writes the tab's in-progress dict straight into the real `::cfg_tui_color_*`/`::cfg_tui_colors`/`::cfg_tui_256colors`/`::cfg_tui_truecolor` globals - right before the dialog's own `ini-save`, so the change is both persisted to the INI *and* live for the rest of the running session (the browser/editor redraw immediately afterward with the new colors, no restart, unlike a hand-edited INI). `q`/ESC cancels the whole dialog (all three tabs) without touching any of the three tabs' in-progress state.

**Known limitation**: the Theme tab lists all 17 fields with no scrolling/paging, which needs about 25 terminal rows to show in full; on a terminal shorter than that the bottom rows (typically some of the Light colors group) are simply cut off rather than reachable via paging - verified harmless (no crash, cursor position stays in range) but a real practical limit on very small terminals/panes.
