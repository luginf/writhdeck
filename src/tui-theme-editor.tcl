# --- TUI theme editor (optional module) -------------------------------------
# Lets the user pick tui_color_* values (dark base + light _alt variants) and
# toggle tui_colors/tui_256colors/tui_truecolor from inside the TUI itself,
# instead of hand-editing ~/.writhdeck.ini. Optional all-or-nothing module,
# same pattern as src/analysis.tcl/src/subdirs.tcl (proc-only, safe to load
# unconditionally - TUI_THEME_EDITOR build flag, on by default for
# writhdeck.tcl/writhdeck-cli.tcl, off by default for writhdeck-mini.tcl/
# writhdeck-jim.tcl). Integrates as a third tab ("Theme") in tui-config-dialog
# (src/tui.tcl), which is core/always-present - every reference to this
# module's procs there is guarded with [info procs tui-theme-editor-init] ne
# "", so tui-config-dialog silently falls back to its original two tabs
# (Timer/Misc) when this module is excluded from the build.

# --- color math (hex -> nearest 256-color index / nearest ANSI-16 name) -----
# Standard xterm-256 approximation: 6-level color cube (indices 16-231) plus a
# 24-step greyscale ramp (232-255), picking whichever is closer in RGB space.
# Used both to derive 256/name representations for a GUI-scheme-derived
# preset (only hex is stored per scheme) and to compute 256/hex for the
# built-in "ansi-default" preset (only names are hand-picked there).

proc hex-to-rgb {hex} {
    set hex [string trimleft $hex "#"]
    scan $hex "%2x%2x%2x" r g b
    return [list $r $g $b]
}

proc rgb-256-cube-level {v} {
    set steps {0 95 135 175 215 255}
    set best 0
    set bestd 999999
    for {set i 0} {$i < 6} {incr i} {
        set d [expr {abs($v - [lindex $steps $i])}]
        if {$d < $bestd} { set bestd $d; set best $i }
    }
    return $best
}

proc hex-to-256 {hex} {
    lassign [hex-to-rgb $hex] r g b
    set ri [rgb-256-cube-level $r]
    set gi [rgb-256-cube-level $g]
    set bi [rgb-256-cube-level $b]
    set steps {0 95 135 175 215 255}
    set cr [lindex $steps $ri]
    set cg [lindex $steps $gi]
    set cb [lindex $steps $bi]
    set cube_idx [expr {16 + 36*$ri + 6*$gi + $bi}]
    set cube_err [expr {($r-$cr)*($r-$cr) + ($g-$cg)*($g-$cg) + ($b-$cb)*($b-$cb)}]

    set grey_avg [expr {($r+$g+$b)/3}]
    set gstep [expr {max(0, min(23, round(($grey_avg - 8) / 10.0)))}]
    set gval [expr {8 + $gstep*10}]
    set grey_idx [expr {232 + $gstep}]
    set grey_err [expr {($r-$gval)*($r-$gval) + ($g-$gval)*($g-$gval) + ($b-$gval)*($b-$gval)}]

    return [expr {$cube_err <= $grey_err ? $cube_idx : $grey_idx}]
}

# Reference RGB for the 16 named ANSI colors (typical xterm defaults) - not
# canonical (every terminal theme remaps these), just a reasonable fixed
# table to measure "nearest named color" against.
set ::ansi16_hex [dict create \
    black         "#000000" red           "#cd0000" \
    green         "#00cd00" yellow        "#cdcd00" \
    blue          "#0000ee" magenta       "#cd00cd" \
    cyan          "#00cdcd" white         "#e5e5e5" \
    bright_black  "#7f7f7f" bright_red    "#ff0000" \
    bright_green  "#00ff00" bright_yellow "#ffff00" \
    bright_blue   "#5c5cff" bright_magenta "#ff00ff" \
    bright_cyan   "#00ffff" bright_white  "#ffffff" \
]

proc hex-to-ansi16-name {hex} {
    lassign [hex-to-rgb $hex] r g b
    set best ""
    set bestd 999999999
    foreach name [dict keys $::ansi16_hex] {
        lassign [hex-to-rgb [dict get $::ansi16_hex $name]] rr gg bb
        set d [expr {($r-$rr)*($r-$rr) + ($g-$gg)*($g-$gg) + ($b-$bb)*($b-$bb)}]
        if {$d < $bestd} { set bestd $d; set best $name }
    }
    return $best
}

# --- built-in TUI-native presets ---------------------------------------------
# Each field maps to a dict of {name <ansi16 name> 256 <index> hex <#RRGGBB>}
# so a preset can be applied consistently regardless of which of the 3 color
# modes (named/256/truecolor) is active - see tui-theme-editor-apply-preset.

proc ansi-name-triple {name} {
    if {$name eq ""} { return [dict create name "" 256 "" hex ""] }
    set hex [dict get $::ansi16_hex $name]
    return [dict create name $name 256 [hex-to-256 $hex] hex $hex]
}

proc hex-triple {hex} {
    return [dict create name [hex-to-ansi16-name $hex] 256 [hex-to-256 $hex] hex $hex]
}

set ::tui_theme_defs [dict create]

dict set ::tui_theme_defs ansi-default [dict create \
    heading     [ansi-name-triple red] \
    comment     [ansi-name-triple white] \
    markup      [ansi-name-triple green] \
    bar_fg      [ansi-name-triple black] \
    bar_bg      [ansi-name-triple yellow] \
    sel_bg      [ansi-name-triple ""] \
    fg          [ansi-name-triple ""] \
    bg          [ansi-name-triple ""] \
    heading_alt [ansi-name-triple red] \
    comment_alt [ansi-name-triple blue] \
    markup_alt  [ansi-name-triple green] \
    fg_alt      [ansi-name-triple ""] \
    bg_alt      [ansi-name-triple ""] \
]

# Same numbers as the "warm palette" example in ini-save's INI comments
# (src/config.tcl) - hand-picked 256/hex pairs, with the 16-color "name"
# derived from the hex (a custom warm RGB has no clean named equivalent, so
# nearest-match is the honest answer there). Light (_alt) group reuses
# ansi-default's light names - a dedicated light-mode warm palette wasn't
# designed, and named colors can't represent the fine hue differences a
# truecolor palette like this is meant for anyway.
dict set ::tui_theme_defs ansi-warm [dict create \
    heading     [hex-triple "#ffaf00"] \
    comment     [hex-triple "#af8700"] \
    markup      [hex-triple "#d78700"] \
    bar_fg      [hex-triple "#ffd700"] \
    bar_bg      [hex-triple "#875f00"] \
    sel_bg      [hex-triple "#5f0000"] \
    fg          [hex-triple "#d7c9a7"] \
    bg          [hex-triple "#1c1810"] \
    heading_alt [ansi-name-triple red] \
    comment_alt [ansi-name-triple blue] \
    markup_alt  [ansi-name-triple green] \
    fg_alt      [ansi-name-triple ""] \
    bg_alt      [ansi-name-triple ""] \
]

# --- presets derived from the GUI color schemes (src/schemes/*.tcl) --------
# "Tant qu'a faire" bonus: every GUI scheme already carries hex colors for
# dark+light mode, which map cleanly onto the TUI dark/_alt split - so these
# come for free from ::scheme_defs, no separate data to maintain. bar_fg/
# bar_bg/sel_bg (no _alt in TUI - not mode-dependent there) use the scheme's
# dark-mode color_fg_bar/color_bg_bar/color_bg_sel.

proc tui-theme-gui-scheme-names {} {
    if {![info exists ::scheme_defs]} { return {} }
    return [lsort [dict keys $::scheme_defs]]
}

proc tui-theme-gui-scheme-field-map {} {
    return {
        heading      color_heading      heading_alt color_heading_alt
        comment      color_comment      comment_alt color_comment_alt
        markup       color_markup       markup_alt  color_markup_alt
        bar_fg       color_fg_bar       bar_bg      color_bg_bar
        sel_bg       color_bg_sel       fg          color_fg
        bg           color_bg           fg_alt      color_fg_alt
        bg_alt       color_bg_alt
    }
}

proc tui-theme-value-from-gui-scheme {scheme field mode} {
    set map [tui-theme-gui-scheme-field-map]
    if {![dict exists $map $field]} { return "" }
    set key [dict get $map $field]
    if {![dict exists $::scheme_defs $scheme $key]} { return "" }
    set hex [dict get $::scheme_defs $scheme $key]
    switch -- $mode {
        hex  { return $hex }
        256  { return [hex-to-256 $hex] }
        name { return [hex-to-ansi16-name $hex] }
        default { return "" }
    }
}

# Ordered list of {name} preset choices for the "Preset" field: the built-in
# TUI-native ones first, then one "gui:<scheme>" per available GUI scheme.
proc theme-editor-preset-list {} {
    set names [lsort [dict keys $::tui_theme_defs]]
    foreach s [tui-theme-gui-scheme-names] { lappend names "gui:$s" }
    return $names
}

# Copies preset $name's values into every color field of $state, picking the
# name/256/hex representation that matches $state's own (in-progress,
# unsaved) truecolor/c256 toggles - so re-applying the same preset later
# after switching modes fills in the right kind of value for that mode.
# Leaves the toggles and the preset_browse field untouched.
proc tui-theme-editor-apply-preset {state name} {
    set mode [expr {[dict get $state truecolor] ? "hex" \
        : ([dict get $state c256] ? "256" : "name")}]
    set fields {heading comment markup bar_fg bar_bg sel_bg fg bg \
                heading_alt comment_alt markup_alt fg_alt bg_alt}

    if {[string match "gui:*" $name]} {
        set scheme [string range $name 4 end]
        foreach f $fields {
            set v [tui-theme-value-from-gui-scheme $scheme $f $mode]
            dict set state $f $v
        }
    } elseif {[dict exists $::tui_theme_defs $name]} {
        set def [dict get $::tui_theme_defs $name]
        foreach f $fields {
            if {[dict exists $def $f $mode]} {
                dict set state $f [dict get $def $f $mode]
            }
        }
    }
    return $state
}

# --- field list ---------------------------------------------------------
# {type statekey is_bg label}.
# type "preset" -> statekey (preset_browse) holds the currently-highlighted
#   (not yet applied) preset name; LEFT/RIGHT browse, SPACE/ENTER applies.
# type "toggle" -> statekey is a boolean field, label unused (translated
#   in-line in tui-theme-editor-lines instead, only 3 of them).
# type "color"  -> statekey is a tui_color_* field (dark base or _alt light
#   variant); is_bg picks whether the live preview swatch is rendered as a
#   foreground glyph ("###") or a filled background block ("   "); label is
#   the raw INI key name, shown as-is (untranslated, like a scheme/font-family
#   name) rather than adding 13 more translated field labels for what are
#   already the literal config key names documented in CLAUDE.themes.md.
proc theme-editor-field-spec {} {
    return {
        {preset preset_browse 0 ""}
        {toggle colors    0 ""}
        {toggle c256      0 ""}
        {toggle truecolor 0 ""}
        {color  heading      0 heading}
        {color  comment      0 comment}
        {color  markup       0 markup}
        {color  bar_fg       0 bar_fg}
        {color  bar_bg       1 bar_bg}
        {color  sel_bg       1 sel_bg}
        {color  fg           0 fg}
        {color  bg           1 bg}
        {color  heading_alt  0 heading_alt}
        {color  comment_alt  0 comment_alt}
        {color  markup_alt   0 markup_alt}
        {color  fg_alt       0 fg_alt}
        {color  bg_alt       1 bg_alt}
    }
}

# Cycle order for LEFT/RIGHT on a color field ("" = terminal default /
# reverse video, depending on the field - see tui-theme-editor-lines).
set ::theme_editor_color_names {
    "" black red green yellow blue magenta cyan white
    bright_black bright_red bright_green bright_yellow
    bright_blue bright_magenta bright_cyan bright_white
}

proc tui-theme-editor-field-count {} {
    return [llength [theme-editor-field-spec]]
}

# Snapshots the current tui_color_* globals into a plain dict. Nothing is
# written back to ::cfg_tui_* until tui-theme-editor-apply runs (on save) -
# mirrors how tui-config-dialog's other tabs keep local copies of
# timer_dur/autosave_int etc. and only commit them on 's'. preset_browse
# starts on the first available preset name (purely a UI cursor - browsing
# it has no effect until SPACE/ENTER applies it).
proc tui-theme-editor-init {} {
    set presets [theme-editor-preset-list]
    return [dict create \
        preset_browse [expr {[llength $presets] ? [lindex $presets 0] : ""}] \
        colors      $::cfg_tui_colors \
        c256        $::cfg_tui_256colors \
        truecolor   $::cfg_tui_truecolor \
        heading     $::cfg_tui_color_heading \
        comment     $::cfg_tui_color_comment \
        markup      $::cfg_tui_color_markup \
        bar_fg      $::cfg_tui_color_bar_fg \
        bar_bg      $::cfg_tui_color_bar_bg \
        sel_bg      $::cfg_tui_color_sel_bg \
        fg          $::cfg_tui_color_fg \
        bg          $::cfg_tui_color_bg \
        heading_alt $::cfg_tui_color_heading_alt \
        comment_alt $::cfg_tui_color_comment_alt \
        markup_alt  $::cfg_tui_color_markup_alt \
        fg_alt      $::cfg_tui_color_fg_alt \
        bg_alt      $::cfg_tui_color_bg_alt \
    ]
}

proc tui-theme-editor-apply {state} {
    set ::cfg_tui_colors            [dict get $state colors]
    set ::cfg_tui_256colors         [dict get $state c256]
    set ::cfg_tui_truecolor         [dict get $state truecolor]
    set ::cfg_tui_color_heading     [dict get $state heading]
    set ::cfg_tui_color_comment     [dict get $state comment]
    set ::cfg_tui_color_markup      [dict get $state markup]
    set ::cfg_tui_color_bar_fg      [dict get $state bar_fg]
    set ::cfg_tui_color_bar_bg      [dict get $state bar_bg]
    set ::cfg_tui_color_sel_bg      [dict get $state sel_bg]
    set ::cfg_tui_color_fg          [dict get $state fg]
    set ::cfg_tui_color_bg          [dict get $state bg]
    set ::cfg_tui_color_heading_alt [dict get $state heading_alt]
    set ::cfg_tui_color_comment_alt [dict get $state comment_alt]
    set ::cfg_tui_color_markup_alt  [dict get $state markup_alt]
    set ::cfg_tui_color_fg_alt      [dict get $state fg_alt]
    set ::cfg_tui_color_bg_alt      [dict get $state bg_alt]
}

# Applies one keypress ($key: LEFT, RIGHT, " ", ENTER, or "h") to the field
# currently selected ($sel, matching theme-editor-field-spec's order) and
# returns the updated state dict. $rows/$cols are only used for the "h"
# (free-text hex/name entry) prompt.
proc tui-theme-editor-key {state sel key rows cols} {
    set spec [lindex [theme-editor-field-spec] $sel]
    lassign $spec type statekey is_bg label

    if {$type eq "toggle"} {
        if {$key eq "LEFT" || $key eq "RIGHT" || $key eq " "} {
            dict set state $statekey [expr {![dict get $state $statekey]}]
        }
        return $state
    }

    if {$type eq "preset"} {
        set presets [theme-editor-preset-list]
        set n [llength $presets]
        if {$n == 0} { return $state }
        set idx [lsearch -exact $presets [dict get $state $statekey]]
        if {$idx < 0} { set idx 0 }
        if {$key eq "LEFT"} {
            dict set state $statekey [lindex $presets [expr {($idx - 1 + $n) % $n}]]
        } elseif {$key eq "RIGHT"} {
            dict set state $statekey [lindex $presets [expr {($idx + 1) % $n}]]
        } elseif {$key eq " " || $key eq "ENTER"} {
            set state [tui-theme-editor-apply-preset $state [dict get $state $statekey]]
        }
        return $state
    }

    # type "color"
    if {$key eq "h"} {
        set entered [string trim [tui-prompt "[t theme_hex_prompt] " $rows $cols]]
        if {!$::tui_escaped} { dict set state $statekey $entered }
        return $state
    }

    set names $::theme_editor_color_names
    set n [llength $names]
    set idx [lsearch -exact $names [dict get $state $statekey]]
    if {$idx < 0} { set idx 0 }
    if {$key eq "LEFT"} {
        dict set state $statekey [lindex $names [expr {($idx - 1 + $n) % $n}]]
    } elseif {$key eq "RIGHT" || $key eq " "} {
        dict set state $statekey [lindex $names [expr {($idx + 1) % $n}]]
    }
    return $state
}

# Renders the Theme tab's content lines (section headers + one row per
# field, '>' marking $sel), with a live ANSI/truecolor preview swatch on
# each color row computed via the real tui-ansi-color - reusing it (rather
# than duplicating its name/hex/256 resolution logic here) means the preview
# always matches the real renderer exactly. tui-ansi-color reads
# ::cfg_tui_truecolor/::cfg_tui_256colors as globals, so those are borrowed
# to the in-progress (unsaved) truecolor/c256 toggle values for the span of
# this call and restored immediately after - safe because nothing else runs
# between the two assignments (single-threaded, no I/O in between).
# While the cursor sits on the Presets row ($sel == 0), the color rows below
# preview the *highlighted* (not yet applied) preset instead of the actual
# saved fields - moving off that row (to edit a field, or a toggle) goes
# back to showing the real, committed values. This reuses
# tui-theme-editor-apply-preset itself (against a throwaway copy of $state,
# never the real one) rather than a separate lookup path, so the preview is
# guaranteed to show exactly what applying would actually produce.
proc tui-theme-editor-lines {state sel} {
    set specs [theme-editor-field-spec]

    set save_true $::cfg_tui_truecolor
    set save_256  $::cfg_tui_256colors
    set ::cfg_tui_truecolor [dict get $state truecolor]
    set ::cfg_tui_256colors [dict get $state c256]

    set previewing [expr {$sel == 0}]
    set display_state $state
    if {$previewing} {
        set display_state [tui-theme-editor-apply-preset $state [dict get $state preset_browse]]
    }

    set lines {}
    for {set i 0} {$i < [llength $specs]} {incr i} {
        if {$i == 0}  { lappend lines "  [t theme_preset_section]" }
        if {$i == 1}  { lappend lines ""; lappend lines "  [t theme_master_section]" }
        if {$i == 4}  { lappend lines ""; lappend lines "  [t theme_dark_section]" }
        if {$i == 12} { lappend lines ""; lappend lines "  [t theme_light_section]" }
        lassign [lindex $specs $i] type statekey is_bg label
        set mark [expr {$i == $sel ? ">" : " "}]

        if {$type eq "preset"} {
            set val [dict get $state $statekey]
            lappend lines [format "  %s %-22s (%s)" $mark $val [t theme_preset_apply_hint]]
            continue
        }

        if {$type eq "toggle"} {
            set val [dict get $state $statekey]
            switch -- $statekey {
                colors    { set lbl [t theme_colors_enabled] }
                c256      { set lbl [t theme_256_enabled] }
                truecolor { set lbl [t theme_truecolor_enabled] }
            }
            set txt [expr {$val ? "on" : "off"}]
            lappend lines [format "  %s %-22s \[%s\]" $mark $lbl $txt]
            continue
        }

        set val [dict get $display_state $statekey]
        if {$val eq ""} {
            set val_txt [expr {$statekey eq "sel_bg" ? "(reverse)" : "(default)"}]
        } else {
            set val_txt $val
        }
        set esc [tui-ansi-color $val $is_bg]
        set swatch [expr {$is_bg ? "${esc}   \033\[0m" : "${esc}###\033\[0m"}]
        set flag [expr {$previewing ? "~" : " "}]
        lappend lines [format "  %s%s%-11s %-14s %s" $mark $flag $label $val_txt $swatch]
    }

    set ::cfg_tui_truecolor $save_true
    set ::cfg_tui_256colors $save_256
    return $lines
}
