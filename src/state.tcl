set ::msg             ""
set ::ed_msg          ""
set ::msg_after_id    ""
set ::scratchpad      0
set ::file_mtime_known 0
set ::watch_after_id  ""
set ::session_headings {}
set ::gui_cmd_mode    0
set ::tui_cmd_mode    0
set ::tui_cmd_idx     0

file mkdir $::DOCS_DIR_DEFAULT
set ::STATE_FILE [file join $::DOCS_DIR_DEFAULT ".writhdeck.json"]
# >>> DOS-ONLY (stripped from non-DOS builds by the Makefile - see CLAUDE.build.md)
if {$::tcl_platform(os) eq "msdosdjgpp"} {
    set ::STATE_FILE [file join $::DOCS_DIR_DEFAULT "WDECK.JSN"]
}
# <<< DOS-ONLY
# Portable override, same logic as ini-load (src/config.tcl): if the
# LAUNCH directory ([pwd], not where the script lives) already has a
# state file of that name, it entirely replaces the default one
# (cursors, favorites, recent, daily stats) - full substitution, not a
# merge. Reuses [file tail $::STATE_FILE] so it also matches WDECK.JSN
# on DOS without a separate candidate list.
set _local_state [file join [pwd] [file tail $::STATE_FILE]]
if {[file exists $_local_state]} { set ::STATE_FILE $_local_state }
unset _local_state
set ::cursor_cache      {}
set ::favorites_list    {}
set ::recent_list       {}
set ::daily_data        {}
set ::session_file        ""
set ::session_baseline    -1
set ::session_max_today   0
set ::state_cache_valid   0

# --- state persistence (.writhdeck.json) --------------------------------------
# Format: {"cursors":{"path":[cy,cx],...},"favorites":[...],"recent":[...],"daily":["path\tdate\tN",...]}
proc state-parse-array {raw key} {
    set ri [string first "\"$key\"" $raw]
    if {$ri < 0} { return {} }
    set ai [string first "\[" $raw $ri]
    set ae [string first "\]" $raw [expr {$ai + 1}]]
    if {$ai < 0 || $ae < 0} { return {} }
    set sub [string range $raw [expr {$ai + 1}] [expr {$ae - 1}]]
    set result {}
    set re {"((?:[^"\\]|\\.)*)"}
    set start 0
    while {[regexp -start $start -indices $re $sub match item]} {
        set item_text [string range $sub {*}$item]
        lappend result $item_text
        set end [lindex $match 1]
        set start [expr {$end + 1}]
    }
    return $result
}

# state-file-parse / state-file-write operate on an arbitrary path and return/take
# a plain dict {cursors {...} favorites {...} recent {...} daily {...}} - no global
# state touched. state-load/state-save (below) are thin wrappers around ::STATE_FILE;
# the reconciliation tool (src/gui-reconcile.tcl) calls these directly to load/merge
# two state files side by side without disturbing the live app's caches.
proc state-file-parse {path} {
    set cursors {}
    set favorites {}
    set recent {}
    set daily {}
    if {[file exists $path]} {
        set fh [open $path r]; chan configure $fh -encoding utf-8
        set raw [read $fh]; close $fh
        set ci [string first "\"cursors\"" $raw]
        if {$ci >= 0} {
            set ob [string first "\{" $raw $ci]
            set cb [string first "\}" $raw [expr {$ob + 1}]]
            if {$ob >= 0 && $cb >= 0} {
                set sub [string range $raw [expr {$ob + 1}] [expr {$cb - 1}]]
                set re {"((?:[^"\\]|\\.)*)"\s*:\s*\[(\d+)\s*,\s*(\d+)\]}
                set start 0
                while {[regexp -start $start $re $sub -> key cy cx]} {
                    set idx [string first "\"$key\"" $sub $start]
                    set start [expr {$idx + [string length $key] + 2}]
                    set key [string map [list {\\} "\\" {\"} "\""] $key]
                    dict set cursors $key [list [expr {int($cy)}] [expr {int($cx)}]]
                }
            }
        }
        foreach p [state-parse-array $raw "favorites"] {
            lappend favorites [file normalize [string map [list {\\} "\\" {\"} "\""] $p]]
        }
        foreach p [state-parse-array $raw "recent"] {
            lappend recent [file normalize [string map [list {\\} "\\" {\"} "\""] $p]]
        }
        # cursors/daily keys are re-canonicalized here for legacy/hand-edited data - but
        # ONLY as a full path (file normalize): in "name" key mode (see state-key below)
        # a stored key is already a bare filename, and running it through
        # [file normalize] would wrongly resolve it against the current working
        # directory instead of leaving it alone.
        set new_cursors {}
        dict for {k v} $cursors {
            set nk [expr {$::cfg_cursor_key_mode eq "name" ? $k : [file normalize $k]}]
            dict set new_cursors $nk $v
        }
        set cursors $new_cursors
        foreach item [state-parse-array $raw "daily"] {
            set item [string map [list {\\} "\\" {\"} "\"" {\t} "\t"] $item]
            set parts [split $item "\t"]
            if {[llength $parts] >= 3} {
                set fp0 [lindex $parts 0]
                set fp [expr {$::cfg_cursor_key_mode eq "name" ? $fp0 : [file normalize $fp0]}]
                if {![dict exists $daily $fp]} { dict set daily $fp {} }
                for {set i 1} {$i + 1 < [llength $parts]} {incr i 2} {
                    set date [lindex $parts $i]
                    set cnt  [lindex $parts [expr {$i + 1}]]
                    dict set daily $fp $date [expr {int($cnt)}]
                }
            }
        }
    }
    return [dict create cursors $cursors favorites $favorites recent $recent daily $daily]
}

proc state-file-write {path data} {
    set cp {}
    dict for {k v} [dict get $data cursors] {
        set ke [string map {\\ \\\\ \" \\\"} $k]
        lappend cp "\"$ke\":\[[lindex $v 0],[lindex $v 1]\]"
    }
    set fp {}
    foreach p [dict get $data favorites] { lappend fp "\"[string map {\\ \\\\ \" \\\"} $p]\"" }
    set rp {}
    foreach p [dict get $data recent]    { lappend rp "\"[string map {\\ \\\\ \" \\\"} $p]\"" }
    set dp {}
    dict for {fpath fdata} [dict get $data daily] {
        set entry [string map {\\ \\\\ \" \\\"} $fpath]
        dict for {date cnt} $fdata {
            append entry "\\t${date}\\t${cnt}"
        }
        lappend dp "\"${entry}\""
    }
    set fh [open $path w]; chan configure $fh -encoding utf-8
    puts $fh "\{"
    if {[llength $cp]} {
        puts $fh "\"cursors\":\{\n[join $cp ",\n"]\n\},"
    } else {
        puts $fh "\"cursors\":\{\},"
    }
    if {[llength $fp]} {
        puts $fh "\"favorites\":\[\n[join $fp ",\n"]\n\],"
    } else {
        puts $fh "\"favorites\":\[\],"
    }
    if {[llength $rp]} {
        puts $fh "\"recent\":\[\n[join $rp ",\n"]\n\],"
    } else {
        puts $fh "\"recent\":\[\],"
    }
    if {[llength $dp]} {
        puts $fh "\"daily\":\[\n[join $dp ",\n"]\n\]"
    } else {
        puts $fh "\"daily\":\[\]"
    }
    puts $fh "\}"
    close $fh
}

proc state-load {} {
    set data [state-file-parse $::STATE_FILE]
    set ::cursor_cache   [dict get $data cursors]
    set ::favorites_list [dict get $data favorites]
    set ::recent_list    [dict get $data recent]
    set ::daily_data     [dict get $data daily]
    set ::state_cache_valid 1
    daily-cleanup
}

proc state-save {} {
    state-file-write $::STATE_FILE [dict create \
        cursors   $::cursor_cache \
        favorites $::favorites_list \
        recent    $::recent_list \
        daily     $::daily_data]
}


# cfg_cursor_key_mode ("path", default, or "name"): the key used to persist a cursor
# position or daily word-count entry for a file. "path" is the note's normalized
# absolute path, unchanged historical behaviour - a moved/renamed note loses its saved
# position/stats. "name" is the bare filename only (file tail), ignoring its folder -
# survives a move/rename into another folder, at the cost of two different notes
# sharing a filename in different folders then sharing one saved position/history.
proc state-key {filepath} {
    set filepath [file normalize $filepath]
    if {$::cfg_cursor_key_mode eq "name"} { return [file tail $filepath] }
    return $filepath
}

proc cursor-get {filepath} {
    if {!$::cfg_cursor_restore} { return {1 0} }
    set key [state-key $filepath]
    if {!$::state_cache_valid} { state-load }
    if {[dict exists $::cursor_cache $key]} {
        lassign [dict get $::cursor_cache $key] cy cx
        return [list [expr {$cy + 1}] $cx]
    }
    return {1 0}
}

proc cursor-put {filepath cy cx} {
    if {!$::cfg_cursor_restore} return
    set key [state-key $filepath]
    if {!$::state_cache_valid} { state-load }
    dict set ::cursor_cache $key [list [expr {$cy - 1}] $cx]
    state-save
}
