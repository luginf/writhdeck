# --- state file reconciliation (optional module) ---------------------------------
# Optional GUI module (GUI_RECONCILE build flag, same pattern as gui-config.tcl):
# loaded before gui.tcl, wrapped in if {!$::no_gui}. Merges two .writhdeck.json
# files (e.g. forked across two machines because of the portable state override,
# see CLAUDE.config.md) back together: cursors, daily stats, favorites and recent
# are diffed side by side and reviewed like a meld, one row per difference, before
# anything is written back to disk. Reached via `--reconcile fileA fileB`
# (src/boot.tcl), and also buildable as a standalone tool (see CLAUDE.build.md).
if {!$::no_gui} {

    # --- pure diff/merge logic (no widgets, no globals touched) -----------------

    proc reconcile-under-root {path root} {
        set path [file normalize $path]
        set root [file normalize $root]
        if {$path eq $root} { return 1 }
        set prefix "$root[file separator]"
        set plen [string length $prefix]
        return [expr {[string length $path] > $plen && [string range $path 0 [expr {$plen - 1}]] eq $prefix}]
    }

    # One row per differing cursor entry. Both sides present and different ->
    # default resolution is whichever file has the newer mtime; only one side
    # has the entry -> that side is the default (propagates to the other).
    proc reconcile-diff-cursors {dataA dataB mtimeA mtimeB} {
        set curA [dict get $dataA cursors]
        set curB [dict get $dataB cursors]
        set paths {}
        foreach k [dict keys $curA] { dict set paths $k 1 }
        foreach k [dict keys $curB] { dict set paths $k 1 }
        set rows {}
        foreach p [lsort [dict keys $paths]] {
            set inA [dict exists $curA $p]
            set inB [dict exists $curB $p]
            set vA [expr {$inA ? [dict get $curA $p] : ""}]
            set vB [expr {$inB ? [dict get $curB $p] : ""}]
            if {$inA && $inB && $vA eq $vB} continue
            if {$inA && $inB} {
                set default [expr {$mtimeB > $mtimeA ? "B" : "A"}]
            } else {
                set default [expr {$inA ? "A" : "B"}]
            }
            lappend rows [dict create type cursor path $p date "" valA $vA valB $vB action $default]
        }
        return $rows
    }

    # Emits one daily-stats row for a (pathA,pathB,date) triple - pathA/pathB
    # are equal for a normal exact-path match, different for a by-filename
    # match. Shared by both branches of reconcile-diff-daily below.
    proc reconcile-diff-daily-rows {ddA ddB pathA pathB} {
        set rows {}
        set dates {}
        foreach d [dict keys $ddA] { dict set dates $d 1 }
        foreach d [dict keys $ddB] { dict set dates $d 1 }
        foreach d [lsort [dict keys $dates]] {
            set cA [expr {[dict exists $ddA $d] ? [dict get $ddA $d] : 0}]
            set cB [expr {[dict exists $ddB $d] ? [dict get $ddB $d] : 0}]
            if {$cA == $cB} continue
            set default [expr {$cB > $cA ? "B" : "A"}]
            lappend rows [dict create type daily path $pathA pathB $pathB date $d valA $cA valB $cB action $default]
        }
        return $rows
    }

    # One row per (path,date) with a differing word count. Default resolution
    # is the larger count - same high-water-mark spirit as daily-cleanup.
    #
    # `byname` (opt-in, see reconcile-dialog): a path recorded through two
    # different sync roots (different mount point, symlink vs real path...)
    # never looks like the same key to the plain per-path match below, so it
    # shows up as two unrelated "only in A" / "only in B" entries instead of
    # one real diff. When on, paths whose *basename* is unique on both sides
    # are matched to each other first (pathA kept for A, pathB for B - never
    # unified into a single key, since renaming isn't the intent here) and
    # excluded from the per-path pass; ambiguous basenames (0 or 2+ matches
    # on either side) are left to the per-path pass untouched.
    proc reconcile-diff-daily {dataA dataB {byname 0}} {
        set dA [dict get $dataA daily]
        set dB [dict get $dataB daily]
        set rows {}
        set matchedA {}
        set matchedB {}

        if {$byname} {
            set bynameA {}
            set bynameB {}
            foreach p [dict keys $dA] { dict lappend bynameA [file tail $p] $p }
            foreach p [dict keys $dB] { dict lappend bynameB [file tail $p] $p }
            foreach name [lsort [dict keys $bynameA]] {
                if {![dict exists $bynameB $name]} continue
                set candA [dict get $bynameA $name]
                set candB [dict get $bynameB $name]
                if {[llength $candA] != 1 || [llength $candB] != 1} continue
                set pA [lindex $candA 0]
                set pB [lindex $candB 0]
                if {$pA eq $pB} continue
                dict set matchedA $pA 1
                dict set matchedB $pB 1
                lappend rows {*}[reconcile-diff-daily-rows [dict get $dA $pA] [dict get $dB $pB] $pA $pB]
            }
        }

        set paths {}
        foreach k [dict keys $dA] { if {![dict exists $matchedA $k]} { dict set paths $k 1 } }
        foreach k [dict keys $dB] { if {![dict exists $matchedB $k]} { dict set paths $k 1 } }
        foreach p [lsort [dict keys $paths]] {
            set ddA [expr {[dict exists $dA $p] ? [dict get $dA $p] : {}}]
            set ddB [expr {[dict exists $dB $p] ? [dict get $dB $p] : {}}]
            lappend rows {*}[reconcile-diff-daily-rows $ddA $ddB $p $p]
        }
        return $rows
    }

    # One row per path present on only one side of a favorites/recent list.
    # Default resolution propagates presence to the other side (union).
    proc reconcile-diff-list {dataA dataB key} {
        set setA [dict get $dataA $key]
        set setB [dict get $dataB $key]
        set all {}
        foreach p $setA { dict set all $p 1 }
        foreach p $setB { dict set all $p 1 }
        set rows {}
        foreach p [lsort [dict keys $all]] {
            set inA [expr {[lsearch -exact $setA $p] >= 0}]
            set inB [expr {[lsearch -exact $setB $p] >= 0}]
            if {$inA && $inB} continue
            set default [expr {$inA ? "A" : "B"}]
            lappend rows [dict create type $key path $p date "" valA $inA valB $inB action $default]
        }
        return $rows
    }

    # Applies every non-SKIP row's chosen side onto both in-memory copies -
    # the resolved value is always one of the two existing values, never
    # invented, so a side that already holds it is left untouched by design.
    # Picking the side whose value is "absent" (empty cursor, count of 0,
    # not-present in a list) removes the entry from both copies instead of
    # writing a hollow placeholder - this is what makes "Utiliser B" on a
    # cursor/favorite that only exists in A behave as "converge on B",
    # not a silent no-op or (for cursors) a corrupt [,] entry on disk.
    proc reconcile-apply {dataA dataB rows} {
        set mergedA $dataA
        set mergedB $dataB
        foreach row $rows {
            set act [dict get $row action]
            if {$act eq "SKIP"} continue
            set p [dict get $row path]
            switch -- [dict get $row type] {
                cursor {
                    set val [expr {$act eq "A" ? [dict get $row valA] : [dict get $row valB]}]
                    foreach side {mergedA mergedB} {
                        upvar 0 $side dd
                        if {$val eq ""} {
                            catch { dict unset dd cursors $p }
                        } else {
                            dict set dd cursors $p $val
                        }
                    }
                }
                daily {
                    set d [dict get $row date]
                    set val [expr {$act eq "A" ? [dict get $row valA] : [dict get $row valB]}]
                    # pathB differs from path (=pathA) only for a by-filename
                    # match (see reconcile-diff-daily) - each side is written
                    # under its own key, never unified into a single path.
                    set pB [expr {[dict exists $row pathB] ? [dict get $row pathB] : $p}]
                    if {$val == 0} {
                        catch { dict unset mergedA daily $p $d }
                        catch { dict unset mergedB daily $pB $d }
                    } else {
                        dict set mergedA daily $p $d $val
                        dict set mergedB daily $pB $d $val
                    }
                }
                favorites - recent {
                    set key [dict get $row type]
                    set resolved [expr {$act eq "A" ? [dict get $row valA] : [dict get $row valB]}]
                    foreach side {mergedA mergedB} {
                        upvar 0 $side dd
                        set lst [dict get $dd $key]
                        set idx [lsearch -exact $lst $p]
                        if {$resolved && $idx < 0} {
                            dict set dd $key [linsert $lst end $p]
                        } elseif {!$resolved && $idx >= 0} {
                            dict set dd $key [lreplace $lst $idx $idx]
                        }
                    }
                }
            }
        }
        return [list $mergedA $mergedB]
    }

    # Writes back only the file(s) whose merged content actually differs from
    # what was loaded - a session that resolves everything toward B never
    # touches file A, and vice versa. Returns the list of paths written.
    proc reconcile-save {pathA pathB dataA dataB mergedA mergedB} {
        set changed {}
        if {$mergedA ne $dataA} { state-file-write $pathA $mergedA; lappend changed $pathA }
        if {$mergedB ne $dataB} { state-file-write $pathB $mergedB; lappend changed $pathB }
        return $changed
    }

    # --- dialog (widgets) --------------------------------------------------------

    # `file normalize` resolves symlinks, so a path recorded through a
    # symlinked folder shows up reconstituted to its real location - hard to
    # recognize at a glance. When ::reconcile_relative_var is on and the path
    # sits under ::reconcile_root (same root used by the cwd filter above),
    # display it relative to that root instead of the fully resolved path.
    proc reconcile-display-path {path} {
        if {!$::reconcile_relative_var} { return $path }
        set root [file normalize $::reconcile_root]
        set norm [file normalize $path]
        if {$norm eq $root} { return "." }
        set prefix "$root[file separator]"
        set plen [string length $prefix]
        if {[string length $norm] > $plen && [string range $norm 0 [expr {$plen - 1}]] eq $prefix} {
            return [string range $norm $plen end]
        }
        return $path
    }

    proc reconcile-row-text {row} {
        set path [reconcile-display-path [dict get $row path]]
        set act  [dict get $row action]
        set mark [expr {$act eq "A" ? "A" : ($act eq "B" ? "B" : "-")}]
        switch -- [dict get $row type] {
            cursor {
                lassign [dict get $row valA] ay ax
                lassign [dict get $row valB] by bx
                set da [expr {$ay eq "" ? "-" : "$ay,$ax"}]
                set db [expr {$by eq "" ? "-" : "$by,$bx"}]
                return [format {[%s] %-50s  A:%-8s  B:%-8s} $mark $path $da $db]
            }
            daily {
                set rawB [dict get $row pathB]
                if {$rawB ne [dict get $row path]} {
                    set pathB [reconcile-display-path $rawB]
                    return [format {[%s] %-40s (B: %s) %-11s  A:%-6s  B:%-6s} $mark $path $pathB \
                        [dict get $row date] [dict get $row valA] [dict get $row valB]]
                }
                return [format {[%s] %-40s %-11s  A:%-6s  B:%-6s} $mark $path [dict get $row date] \
                    [dict get $row valA] [dict get $row valB]]
            }
            favorites - recent {
                set where [expr {[dict get $row valA] ? [t reconcile_present_a_only] : [t reconcile_present_b_only]}]
                return [format {[%s] %-50s  %s} $mark $path $where]
            }
        }
    }

    # Section visibility: cursors/daily stats/favorites/recent are each
    # gated by their own checkbox (see reconcile-dialog) - unchecked means
    # "leave this side alone", so reconcile-on-apply skips those rows
    # entirely rather than silently applying their default action.
    proc reconcile-section-enabled {ids_var} {
        switch -- $ids_var {
            reconcile_ids_cursor { return $::reconcile_show_cursors }
            reconcile_ids_daily  { return $::reconcile_show_stats }
            reconcile_ids_fav    { return $::reconcile_show_favorites }
            reconcile_ids_recent { return $::reconcile_show_recent }
            default { return 1 }
        }
    }

    proc reconcile-rebuild {lst} {
        $lst delete 0 end
        array unset ::reconcile_index
        set filter $::reconcile_filter_var
        set root   $::reconcile_root
        set shown 0
        foreach {label ids_var} [list \
            [t reconcile_section_cursors]   reconcile_ids_cursor \
            [t reconcile_section_daily]     reconcile_ids_daily \
            [t reconcile_section_favorites] reconcile_ids_fav \
            [t reconcile_section_recent]    reconcile_ids_recent \
        ] {
            if {![reconcile-section-enabled $ids_var]} continue
            set ids [set ::$ids_var]
            set shown_ids {}
            foreach id $ids {
                set row $::reconcile_row($id)
                if {$filter && ![reconcile-under-root [dict get $row path] $root]} continue
                lappend shown_ids $id
            }
            if {![llength $shown_ids]} continue
            $lst insert end "== $label =="
            foreach id $shown_ids {
                set i [$lst index end]
                $lst insert end [reconcile-row-text $::reconcile_row($id)]
                set ::reconcile_index($i) $id
                incr shown
            }
        }
        if {!$shown} { $lst insert end "  [t reconcile_no_diff]" }
    }

    # Unlike the show/hide checkboxes above (pure display filters over rows
    # already diffed once in reconcile-dialog), toggling "match by filename"
    # changes which rows exist in the first place, so the daily section has
    # to be re-diffed from scratch - any in-progress A/B/Skip choices on
    # daily rows are lost, cursors/favorites/recent are untouched.
    proc reconcile-rebuild-daily {lst} {
        foreach id $::reconcile_ids_daily { catch { unset ::reconcile_row($id) } }
        set ::reconcile_ids_daily {}
        foreach row [reconcile-diff-daily $::reconcile_dataA $::reconcile_dataB $::reconcile_daily_byname] {
            set id $::reconcile_next_id
            incr ::reconcile_next_id
            set ::reconcile_row($id) $row
            lappend ::reconcile_ids_daily $id
        }
        reconcile-rebuild $lst
    }

    proc reconcile-set-action {lst action} {
        foreach i [$lst curselection] {
            if {[info exists ::reconcile_index($i)]} {
                set id $::reconcile_index($i)
                dict set ::reconcile_row($id) action $action
            }
        }
        reconcile-rebuild $lst
    }

    proc reconcile-close {w} {
        catch { destroy $w }
        if {[info exists ::reconcile_mode] && $::reconcile_mode} { exit 0 }
    }

    proc reconcile-type-enabled {type} {
        switch -- $type {
            cursor    { return $::reconcile_show_cursors }
            daily     { return $::reconcile_show_stats }
            favorites { return $::reconcile_show_favorites }
            recent    { return $::reconcile_show_recent }
            default   { return 1 }
        }
    }

    proc reconcile-on-apply {w pathA pathB dataA dataB} {
        set rows {}
        foreach id [lsort -integer [array names ::reconcile_row]] {
            set row $::reconcile_row($id)
            if {![reconcile-type-enabled [dict get $row type]]} continue
            lappend rows $row
        }
        lassign [reconcile-apply $dataA $dataB $rows] mergedA mergedB
        set changed [reconcile-save $pathA $pathB $dataA $dataB $mergedA $mergedB]
        if {[llength $changed]} {
            tk_messageBox -icon info -message [format [t reconcile_summary_updated] [join $changed ", "]]
        } else {
            tk_messageBox -icon info -message [t reconcile_summary_none]
        }
        reconcile-close $w
    }

    proc reconcile-dialog {pathA pathB} {
        set pathA [file normalize [tilde-expand $pathA]]
        set pathB [file normalize [tilde-expand $pathB]]
        foreach p [list $pathA $pathB] {
            if {![file exists $p]} {
                tk_messageBox -icon error -message [format [t reconcile_missing_file] $p]
                return
            }
        }
        set dataA [state-file-parse $pathA]
        set dataB [state-file-parse $pathB]
        set mtimeA [file mtime $pathA]
        set mtimeB [file mtime $pathB]
        # Kept as globals so reconcile-rebuild-daily can re-diff the daily
        # section on its own, without needing the full dialog setup again.
        set ::reconcile_dataA $dataA
        set ::reconcile_dataB $dataB

        array unset ::reconcile_row
        set ::reconcile_ids_cursor {}
        set ::reconcile_ids_daily  {}
        set ::reconcile_ids_fav    {}
        set ::reconcile_ids_recent {}
        set nid 0
        foreach row [reconcile-diff-cursors $dataA $dataB $mtimeA $mtimeB] {
            set ::reconcile_row($nid) $row; lappend ::reconcile_ids_cursor $nid; incr nid
        }
        foreach row [reconcile-diff-daily $dataA $dataB] {
            set ::reconcile_row($nid) $row; lappend ::reconcile_ids_daily $nid; incr nid
        }
        foreach row [reconcile-diff-list $dataA $dataB favorites] {
            set ::reconcile_row($nid) $row; lappend ::reconcile_ids_fav $nid; incr nid
        }
        foreach row [reconcile-diff-list $dataA $dataB recent] {
            set ::reconcile_row($nid) $row; lappend ::reconcile_ids_recent $nid; incr nid
        }
        set ::reconcile_next_id $nid

        set ::reconcile_filter_var   0
        set ::reconcile_root [pwd]
        set ::reconcile_relative_var 0
        set ::reconcile_show_stats     1
        set ::reconcile_show_cursors   0
        set ::reconcile_show_favorites 1
        set ::reconcile_show_recent    0
        set ::reconcile_daily_byname   0

        set w .reconcile
        catch { destroy $w }
        toplevel $w -bg $::bg
        wm title $w [t reconcile_title]
        wm geometry $w 760x520
        # No `wm transient $w .` here: reconcile mode withdraws `.` (there is
        # no browser to come back to), and a transient window whose master is
        # withdrawn stays stuck at a 1x1 size on at least some window managers
        # (reproduced headless under Xvfb with no WM at all).
        wm protocol $w WM_DELETE_WINDOW [list reconcile-close $w]

        frame $w.top -bg $::bg
        pack $w.top -fill x -padx 8 -pady 6
        label $w.top.la -text "[t reconcile_file_a] $pathA" -font $::font_sm -bg $::bg -fg $::fg -anchor w
        label $w.top.lb -text "[t reconcile_file_b] $pathB" -font $::font_sm -bg $::bg -fg $::fg -anchor w
        pack $w.top.la $w.top.lb -fill x
        checkbutton $w.top.filter -text [t reconcile_filter_cwd] -font $::font_sm \
            -bg $::bg -fg $::fg -selectcolor $::bg_bar -variable ::reconcile_filter_var \
            -command [list reconcile-rebuild $w.mid.lst]
        pack $w.top.filter -anchor w -pady {4 0}
        checkbutton $w.top.relative -text [t reconcile_show_relative] -font $::font_sm \
            -bg $::bg -fg $::fg -selectcolor $::bg_bar -variable ::reconcile_relative_var \
            -command [list reconcile-rebuild $w.mid.lst]
        pack $w.top.relative -anchor w

        frame $w.top.sections -bg $::bg
        pack $w.top.sections -anchor w -pady {2 0}
        checkbutton $w.top.sections.stats -text [t reconcile_show_stats] -font $::font_sm \
            -bg $::bg -fg $::fg -selectcolor $::bg_bar -variable ::reconcile_show_stats \
            -command [list reconcile-rebuild $w.mid.lst]
        checkbutton $w.top.sections.cursors -text [t reconcile_show_cursors] -font $::font_sm \
            -bg $::bg -fg $::fg -selectcolor $::bg_bar -variable ::reconcile_show_cursors \
            -command [list reconcile-rebuild $w.mid.lst]
        checkbutton $w.top.sections.favorites -text [t reconcile_show_favorites] -font $::font_sm \
            -bg $::bg -fg $::fg -selectcolor $::bg_bar -variable ::reconcile_show_favorites \
            -command [list reconcile-rebuild $w.mid.lst]
        checkbutton $w.top.sections.recent -text [t reconcile_show_recent] -font $::font_sm \
            -bg $::bg -fg $::fg -selectcolor $::bg_bar -variable ::reconcile_show_recent \
            -command [list reconcile-rebuild $w.mid.lst]
        pack $w.top.sections.stats $w.top.sections.cursors $w.top.sections.favorites \
            $w.top.sections.recent -side left -padx {0 10}

        checkbutton $w.top.byname -text [t reconcile_daily_byname] -font $::font_sm \
            -bg $::bg -fg $::fg -selectcolor $::bg_bar -variable ::reconcile_daily_byname \
            -command [list reconcile-rebuild-daily $w.mid.lst]
        pack $w.top.byname -anchor w

        frame $w.mid -bg $::bg
        pack $w.mid -fill both -expand 1 -padx 8 -pady 4
        listbox $w.mid.lst -font $::font_sm -selectmode extended -bg $::bg_bar -fg $::fg \
            -yscrollcommand [list $w.mid.sb set]
        scrollbar $w.mid.sb -orient vertical -command [list $w.mid.lst yview]
        pack $w.mid.sb -side right -fill y
        pack $w.mid.lst -side left -fill both -expand 1

        frame $w.act -bg $::bg
        pack $w.act -fill x -padx 8 -pady 4
        button $w.act.a    -text [t reconcile_use_a] -font $::font_sm \
            -command [list reconcile-set-action $w.mid.lst A]
        button $w.act.b    -text [t reconcile_use_b] -font $::font_sm \
            -command [list reconcile-set-action $w.mid.lst B]
        button $w.act.skip -text [t reconcile_skip]  -font $::font_sm \
            -command [list reconcile-set-action $w.mid.lst SKIP]
        pack $w.act.a $w.act.b $w.act.skip -side left -padx 2

        frame $w.btm -bg $::bg
        pack $w.btm -fill x -padx 8 -pady 8
        button $w.btm.apply -text [t profile_config_apply]  -font $::font_sm \
            -command [list reconcile-on-apply $w $pathA $pathB $dataA $dataB]
        button $w.btm.close -text [t profile_config_cancel] -font $::font_sm \
            -command [list reconcile-close $w]
        pack $w.btm.close $w.btm.apply -side right -padx 4

        reconcile-rebuild $w.mid.lst
        update
        grab $w
        bind $w.mid.lst <KeyPress-q> "[list reconcile-close $w]; break"
        bind $w <Control-h> [list reconcile-close $w]
        focus $w.mid.lst
    }

}
