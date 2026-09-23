# --- initialization (run after schemes and i18n are loaded) -----------
schemes-init
ini-load
keys-init

# Apply docs_dir from config (must be after ini-load)
if {$::cfg_docs_dir ne ""} {
    set ::DOCS_DIR [file normalize [tilde-expand $::cfg_docs_dir]]
    if {$::DOCS_DIR eq $::DOCS_DIR_DEFAULT} { set ::DOCS_DIR $::DOCS_DIR_DEFAULT }
    file mkdir $::DOCS_DIR
}

# Initialize fonts and theme colors (must be after ini-load to use selected scheme/profile)
set font    [list $::cfg_font_family $::cfg_font_size]
set bar_pady [expr {$::cfg_bar_height > 0 \
    ? min(2, max(0, ($::cfg_bar_height - 6) / 2)) : 0}]
set font_sm  [expr {$::cfg_bar_height > 0 \
    ? [list $::cfg_bar_font_family [expr {-max(6, $::cfg_bar_height - 2*$bar_pady)}]] \
    : [list $::cfg_bar_font_family 10]}]
set ::font_sm $font_sm
lassign [theme-colors] bg fg bg_bar fg_bar bg_sel _ _ _ bg2
set fg_dim  "#676767"
# expose as globals for use in procs
set ::bg     $bg
set ::fg     $fg
set ::bg_bar $bg_bar
set ::fg_bar $fg_bar
set ::bg_sel $bg_sel
set ::bg2    $bg2

# --- utils --------------------------------------------------------------------
proc list-docs {dir} {
    set pairs {}
    set patterns [expr {$::cfg_browser_show_all ? {} : [regexp -all -inline {\S+} $::cfg_browser_filter]}]
    foreach f [glob -nocomplain -directory $dir -tails *] {
        set full [file join $dir $f]
        if {[file isfile $full] && ![string match .* $f]} {
            if {[llength $patterns]} {
                set match 0
                foreach pat $patterns {
                    if {[string match -nocase $pat $f]} { set match 1; break }
                }
                if {!$match} continue
            }
            lappend pairs [list [file mtime $full] $f]
        }
    }
    set result {}
    foreach item [lsort -integer -decreasing -index 0 $pairs] {
        lappend result [lindex $item 1]
    }
    return $result
}

# Incremental browser filter ("/" key in the browser): when non-empty, only
# file/favorite/recent entries whose name contains the string are shown
# (case-insensitive substring, no glob). Shared GUI/TUI.
set ::br_type_filter ""
proc br-filter-match {name} {
    if {$::br_type_filter eq ""} { return 1 }
    return [expr {[string first [string tolower $::br_type_filter] \
                                [string tolower $name]] >= 0}]
}

# Navigation entries for a single directory: ".." (updir) + subfolders (dir)
# + documents (file), in that order. Subfolder listing is skipped when
# src/subdirs.tcl is absent or browser_subdirs is off (optional module, see
# CLAUDE.browser.md); document filtering (browser_filter/browser_show_all) is
# already applied by list-docs. Shared by tui-browser's single-folder nav
# view and tui-open-dialog.
proc nav-dir-entries {dir} {
    set out [list [list updir [file dirname $dir] ".."]]
    if {[info procs list-subdirs] ne "" && $::cfg_browser_subdirs} {
        foreach d [list-subdirs $dir] { lappend out [list dir $dir $d] }
    }
    foreach f [list-docs $dir] { lappend out [list file $dir $f] }
    return $out
}

proc br-dirs {} {
    if {$::DOCS_DIR ne $::DOCS_DIR_DEFAULT} {
        return [list $::DOCS_DIR $::DOCS_DIR_DEFAULT]
    }
    return [list $::DOCS_DIR_DEFAULT]
}

set ::cached_heading_re       ""
set ::cached_comment_re       ""
set ::cached_bold_re          ""
set ::cached_italic_re        ""
set ::cached_underline_re     ""
set ::cached_strikethrough_re ""
set ::cached_bold_mlen          0
set ::cached_italic_mlen        0
set ::cached_underline_mlen     0
set ::cached_strikethrough_mlen 0
set ::hl_line_cache {}
set ::hl_last_count 0

proc heading-re {} {
    set m [regsub -all {[\\^$.|?*+()\[\]{}]} $::cfg_heading_marker {\\&}]
    return "^\\s*${m}\\s*(.+?)\\s*${m}\\s*$"
}

proc parse-comment {line} {
    if {$::cached_comment_re eq ""} { return 0 }
    return [regexp -- $::cached_comment_re $line]
}

# Word count of $content, skipping every line that starts with the comment
# marker (::cfg_comment_marker, "%" by default). Used for the "words, no
# comments" stat in help-dialog / tui-help-dialog.
proc words-no-comments {content} {
    if {$::cached_comment_re eq ""} {
        return [llength [regexp -all -inline {\S+} $content]]
    }
    set n 0
    foreach line [split $content "\n"] {
        if {[parse-comment $line]} continue
        incr n [llength [regexp -all -inline {\S+} $line]]
    }
    return $n
}

# A list item line: begins (after optional leading whitespace) with a bullet
# followed by whitespace (e.g. "- item"). "-" is always recognised; "*" only
# when Markdown support is enabled. Highlighted whole-line in the markup
# colour, like bold/italic spans.
proc parse-list {line} {
    if {[regexp {^\s*-\s} $line]} { return 1 }
    if {$::cfg_markdown_support && [regexp {^\s*\*\s} $line]} { return 1 }
    return 0
}

proc inline-re {marker} {
    if {$marker eq ""} { return "" }
    set m [regsub -all {[\\^$.|?*+()\[\]{}]} $marker {\\&}]
    return "${m}.+?${m}"
}

proc apply-inline {ln line tag re mlen {content_only 0}} {
    set s 0
    set llen [string length $line]
    while {[regexp -start $s -indices -- $re $line m]} {
        lassign $m a b
        set pre  [expr {$a > 0       ? [string index $line [expr {$a-1}]] : ""}]
        set post [expr {$b+1 < $llen ? [string index $line [expr {$b+1}]] : ""}]
        if {($pre  eq "" || ![string is alnum $pre]) &&
            ($post eq "" || ![string is alnum $post]) &&
            ![string is space [string index $line [expr {$a + $mlen}]]] &&
            ![string is space [string index $line [expr {$b - $mlen}]]]} {
            if {$content_only} {
                .ed.t tag add $tag "$ln.[expr {$a+$mlen}]" "$ln.[expr {$b-$mlen+1}]"
            } else {
                .ed.t tag add $tag $ln.$a "$ln.[expr {$b+1}]"
            }
            .ed.t tag add marker $ln.$a "$ln.[expr {$a+$mlen}]"
            .ed.t tag add marker "$ln.[expr {$b-$mlen+1}]" "$ln.[expr {$b+1}]"
        }
        set s [expr {$b+1}]
    }
}

proc parse-heading {line} {
    if {[regexp $::cached_heading_re $line -> title]} { return [string trim $title] }
    if {$::cfg_markdown_support && \
            [regexp {^\s*(#{1,6})\s+(.+)$} $line -> _ title]} { return [string trim $title] }
    return ""
}

proc heading-level {line} {
    set m    [regsub -all {[\\^$.|?*+()\[\]{}]} $::cfg_heading_marker {\\&}]
    set mlen [string length $::cfg_heading_marker]
    if {$mlen > 0} {
        set re "^\\s*((?:${m})+)\\s*(.+?)\\s*(?:${m})+\\s*\$"
        if {[regexp $re $line -> markers title]} {
            return [list [string trim $title] [expr {[string length $markers] / $mlen}]]
        }
    }
    if {$::cfg_markdown_support && \
            [regexp {^\s*(#{1,6})\s+(.+)$} $line -> hashes title]} {
        return [list [string trim $title] [string length $hashes]]
    }
    return ""
}

proc markers-update {} {
    set ::cached_heading_re [heading-re]
    if {$::cfg_comment_marker ne ""} {
        set m [regsub -all {[\\^$.|?*+()\[\]{}]} $::cfg_comment_marker {\\&}]
        set ::cached_comment_re "^${m}"
    } else {
        set ::cached_comment_re ""
    }
    set ::cached_bold_re          [inline-re $::cfg_bold_marker]
    set ::cached_italic_re        [inline-re $::cfg_italic_marker]
    set ::cached_underline_re     [inline-re $::cfg_underline_marker]
    set ::cached_strikethrough_re [inline-re $::cfg_strikethrough_marker]
    set ::cached_bold_mlen          [string length $::cfg_bold_marker]
    set ::cached_italic_mlen        [string length $::cfg_italic_marker]
    set ::cached_underline_mlen     [string length $::cfg_underline_marker]
    set ::cached_strikethrough_mlen [string length $::cfg_strikethrough_marker]
    set ::hl_line_cache {}
    set ::hl_last_count 0
}

proc fmt-meta {path} {
    set sz [file size $path]
    set sz_str [expr {$sz < 1024 ? "${sz}B" : "[expr {$sz/1024}]K"}]
    set mt [clock format [file mtime $path] -format "%d %b %H:%M"]
    return "$sz_str\t$mt"
}

proc status-zone-of {tok} {
    if {[lsearch -exact $::cfg_status_left   $tok] >= 0} { return left }
    if {[lsearch -exact $::cfg_status_center $tok] >= 0} { return center }
    if {[lsearch -exact $::cfg_status_right  $tok] >= 0} { return right }
    return ""
}

# --- throttled cursor stats (cursor_percent / cursor_chars / cursor_words) -----
# Each of these needs the character and word counts of the text between the start
# of the document and the cursor: a full scan of everything above the cursor. Doing
# that on every keystroke (GUI) or on every 50 ms tick (TUI, timer/autosave) makes
# slow machines crawl on long documents, and a percentage does not need to be real
# time. So the scan runs at most once per ::cfg_cursor_stats_interval seconds
# (stretched to 10x the measured scan cost, so a slow machine self-limits to ~10%
# CPU), the cached {cc wc} pair is served in between, and callers arrange one
# trailing refresh (GUI: cstat-schedule; TUI: ::cstat_stale makes the input loop
# wake up) so a stale value never stays on screen once the cursor stops moving.
# The cache is keyed (document + editor): a different document is scanned at once.
set ::cstat_at    0       ;# ms clock of the last scan, 0 = never
set ::cstat_cost  0       ;# ms the last scan took
set ::cstat_key   ""
set ::cstat_val   {0 0}   ;# {cc wc} as of the last scan
set ::cstat_stale 0       ;# TUI: 1 = last call served the cache, wake up soon
set ::cstat_after_id ""   ;# GUI: pending trailing refresh

proc cstat-now {} {
    if {[catch {clock milliseconds} ms]} { set ms [expr {[clock seconds] * 1000}] }
    return $ms
}

proc cstat-wait {} {
    return [expr {max($::cfg_cursor_stats_interval * 1000, $::cstat_cost * 10)}]
}

# 1 when the cached values are unusable/too old for `key` and a scan is due.
proc cstat-due {key} {
    if {$::cfg_cursor_stats_interval <= 0 || $key ne $::cstat_key || $::cstat_at == 0} { return 1 }
    return [expr {[cstat-now] - $::cstat_at >= [cstat-wait]}]
}

# Record a scan that started at $t0 (from cstat-now) and gave $cc chars / $wc words.
proc cstat-store {key t0 cc wc} {
    set ::cstat_key $key
    set ::cstat_val [list $cc $wc]
    set ::cstat_at  [cstat-now]
    set ::cstat_cost [expr {$::cstat_at - $t0}]
    set ::cstat_stale 0
}

# GUI trailing refresh: re-run the status update once the cache has expired.
proc cstat-schedule {} {
    if {$::cstat_after_id ne ""} return
    set ms [expr {[cstat-wait] - ([cstat-now] - $::cstat_at)}]
    if {$ms < 50} { set ms 50 }
    set ::cstat_after_id [after $ms {
        set ::cstat_after_id ""
        if {[info procs gui-status-update] ne ""} { gui-status-update }
    }]
}

proc status-build {tokens state} {
    set fn    [dict get $state fn]
    set dirty [dict get $state dirty]
    set sel   [dict get $state sel]
    set ln    [dict get $state ln]
    set total [dict get $state total]
    set col   [dict get $state col]
    set words [dict get $state words]
    set chars [dict get $state chars]
    set clk   [dict get $state clock]
    set timer [dict get $state timer]
    set rdonly [expr {[dict exists $state readonly] ? [dict get $state readonly] : 0}]
    set cursor_pct [expr {[dict exists $state cursor_pct] ? [dict get $state cursor_pct] : 0}]
    set cursor_cc  [expr {[dict exists $state cursor_cc]  ? [dict get $state cursor_cc]  : 0}]
    set cursor_wc  [expr {[dict exists $state cursor_wc]  ? [dict get $state cursor_wc]  : 0}]
    set result ""
    foreach tok $tokens {
        switch -- $tok {
            workspace { if {$::ws_dual_mode} {
                set _wsn [expr {[dict exists $state ws] ? [dict get $state ws] : $::ws_n}]
                append result "\[$_wsn\] "
            } }
            filename {
                append result $fn
                if {$rdonly} { append result " \[[t ed_readonly]\]" }
            }
            dirty    { if {$dirty}      { append result " \[+\]" } }
            sel      { if {$sel}        { append result " \[sel\]" } }
            ln       { append result [format "  Ln %d/%d" $ln $total] }
            col      { append result [format "  Col %-3d" $col] }
            words    { append result "  ${words}w" }
            chars    { append result "  ${chars}c" }
            cursor_percent { append result [format "  %d%%" $cursor_pct] }
            cursor_chars   { append result "  ${cursor_cc}c" }
            cursor_words   { append result "  ${cursor_wc}w" }
            goal     { if {$::cfg_word_goal > 0} { append result [format "  %d/%d" [daily-today $words] $::cfg_word_goal] } }
            clock    { append result "  $clk" }
            timer    { if {$::cfg_chrono_show} {
                set _m [expr {$timer / 60}]
                set _s [expr {$timer % 60}]
                if {$::timer_active} {
                    append result [format " \[%d'%02d\"]" $_m $_s]
                } else {
                    append result [format "  %d'%02d\"" $_m $_s]
                }
            } }
            space    { append result " " }
            help_bar {}
            default  { append result $tok }
        }
    }
    return $result
}

markers-update

proc build-extra-entries {shown} {
    if {!$::state_cache_valid} { state-load }
    set result {}
    set vfav {}
    foreach p $::favorites_list { if {[file isfile $p]} { lappend vfav $p } }
    if {[llength $vfav]} {
        lappend result [list header "" [t br_favorites]]
        foreach p $vfav { lappend result [list favorite [file dirname $p] [file tail $p]] }
    }
    set vrec {}
    foreach p $::recent_list { if {[file isfile $p]} { lappend vrec $p } }
    if {[llength $vrec]} {
        lappend result [list header "" [t br_recent]]
        foreach p $vrec { lappend result [list recent [file dirname $p] [file tail $p]] }
    }
    return $result
}

proc do-beep {} {
    catch {
        exec sh -c {ffplay -f lavfi -i "sine=frequency=440:duration=0.3" -nodisp -autoexit -loglevel quiet 2>/dev/null; sleep 0.4; ffplay -f lavfi -i "sine=frequency=440:duration=0.3" -nodisp -autoexit -loglevel quiet 2>/dev/null} &
    }
}

proc do-backup {dir name} {
    set bdir [file join $::DOCS_DIR backups]
    file mkdir $bdir
    set ts  [clock format [clock seconds] -format "%Y-%m-%dT%Hh%Mm%S"]
    set dst [file join $bdir "[file rootname $name]_${ts}[file extension $name]"]
    set src [file join $dir $name]
    if {[file type $src] eq "link"} { set src [file normalize $src] }
    file copy -force $src $dst
    return $dst
}

proc do-autosave {ws_n content filepath} {
    if {!$::cfg_autosave_enabled} return
    set dir [file normalize [tilde-expand "~/Documents/writhdeck"]]
    file mkdir $dir
    set fn  [expr {$ws_n == 1 ? "autosave_ws01.txt" : "autosave_ws02.txt"}]
    set dst [file join $dir $fn]
    set ts  [clock format [clock seconds] -format "%Y-%m-%d %H:%M:%S"]
    if {$filepath eq ""} {
        set header "scratchpad"
    } else {
        set folder [string map [list $::HOME_DIR ~] [file dirname $filepath]]
        set header "$folder/[file tail $filepath]"
    }
    set fh [open $dst w]
    chan configure $fh -encoding utf-8
    puts $fh $header
    puts $fh $ts
    puts $fh ""
    puts $fh "-------------------------"
    puts -nonewline $fh $content
    close $fh
    set ::autosave_last_time [clock seconds]
}

proc scratch-tmpfile {content} {
    set p [file join $::HOME_DIR .writhdeck_scratch_analyse.txt]
    set fd [open $p w]
    chan configure $fd -encoding utf-8
    puts -nonewline $fd $content
    close $fd
    return $p
}

# Stable virtual path used to track daily writing stats for the scratchpad
# (which has no real filename). Also the file the live buffer is snapshotted
# to, so the stats dialog can compute total words/chars off-disk.
proc scratchpad-stats-path {} {
    return [file normalize [file join $::HOME_DIR .writhdeck_scratchpad.txt]]
}

# Open a daily-stats session for the scratchpad. Call when the scratchpad
# is (re)entered, with the buffer's current word count, so the baseline is
# captured before the user starts writing.
proc scratchpad-stats-open {wc} {
    daily-open [scratchpad-stats-path] $wc
}

# Snapshot the scratchpad buffer to its stats file and record today's word
# count, so the stats dialog works without the text ever being saved to a
# real document. Returns the stats path. $wc is the current word count.
# Assumes scratchpad-stats-open was called on scratchpad entry.
proc scratchpad-stats-record {content wc} {
    set p [scratchpad-stats-path]
    catch {
        set fd [open $p w]
        chan configure $fd -encoding utf-8
        puts -nonewline $fd $content
        close $fd
    }
    if {$::session_file ne $p} { scratchpad-stats-open $wc }
    daily-update $wc
    return $p
}

proc toggle-favorite {path} {
    set path [file normalize $path]
    if {!$::state_cache_valid} { state-load }
    set idx [lsearch -exact $::favorites_list $path]
    if {$idx >= 0} {
        set ::favorites_list [lreplace $::favorites_list $idx $idx]
    } else {
        lappend ::favorites_list $path
    }
    state-save
}
