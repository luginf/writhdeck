if {!$::no_gui} {
wm title . "Writhdeck Browser"

# wm iconphoto . -default [image create photo -file [file join [file dirname [info script]] writhdeck.png]]
set ::_icon_b64 {iVBORw0KGgoAAAANSUhEUgAAAGAAAABgAQMAAADYVuV7AAAAwXpUWHRSYXcgcHJvZmlsZSB0eXBlIGV4aWYAAHjabVBbDsMgDPvnFDsCJDyS49C1k3aDHX+mSauyzhKOgyUTErbP+xUeA5RyyKVJ1VojkDUrdQiJhr5zinnnHdUt9NN9OA3CFaOyteJGOu7TGWClQ5VLkDzdWGZDs+fLTxBZ4THR0KsHqQcxmZE8oHf/ikq7fmHZ4gyxEwZlmce+9Q3bWwveYaKNE0cwc7UBeJwauEMUcGKsA1qhybl5GBbyb08Hwhfm3FkghSRy6AAAAYVpQ0NQSUNDIHByb2ZpbGUAAHicfZG/S8NAHMVfU2tFKw52EHHIUJ3solIcaxWKUKHUCq06mFz6C5o0JCkujoJrwcEfi1UHF2ddHVwFQfAHiH+AOCm6SInfSwotYjw47sO7e4+7d4DQrDLV7IkDqmYZmWRCzOVXxeArAhhAEL2ISczU59LpFDzH1z18fL2L8izvc3+OQaVgMsAnEseZbljEG8SxTUvnvE8cZmVJIT4nnjTogsSPXJddfuNccljgmWEjm5knDhOLpS6Wu5iVDZV4hjiiqBrlCzmXFc5bnNVqnbXvyV8YKmgry1ynOYYkFrGENETIqKOCKixEadVIMZGh/YSHf9Txp8klk6sCRo4F1KBCcvzgf/C7W7M4PeUmhRJA4MW2P8aB4C7Qatj297Ftt04A/zNwpXX8tSYw+0l6o6NFjoChbeDiuqPJe8DlDjDypEuG5Eh+mkKxCLyf0TflgeFboH/N7a29j9MHIEtdpW6Ag0NgokTZ6x7v7uvu7d8z7f5+AHHScqZUIDF8AAANeGlUWHRYTUw6Y29tLmFkb2JlLnhtcAAAAAAAPD94cGFja2V0IGJlZ2luPSLvu78iIGlkPSJXNU0wTXBDZWhpSHpyZVN6TlRjemtjOWQiPz4KPHg6eG1wbWV0YSB4bWxuczp4PSJhZG9iZTpuczptZXRhLyIgeDp4bXB0az0iWE1QIENvcmUgNC40LjAtRXhpdjIiPgogPHJkZjpSREYgeG1sbnM6cmRmPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5LzAyLzIyLXJkZi1zeW50YXgtbnMjIj4KICA8cmRmOkRlc2NyaXB0aW9uIHJkZjphYm91dD0iIgogICAgeG1sbnM6eG1wTU09Imh0dHA6Ly9ucy5hZG9iZS5jb20veGFwLzEuMC9tbS8iCiAgICB4bWxuczpzdEV2dD0iaHR0cDovL25zLmFkb2JlLmNvbS94YXAvMS4wL3NUeXBlL1Jlc291cmNlRXZlbnQjIgogICAgeG1sbnM6ZGM9Imh0dHA6Ly9wdXJsLm9yZy9kYy9lbGVtZW50cy8xLjEvIgogICAgeG1sbnM6R0lNUD0iaHR0cDovL3d3dy5naW1wLm9yZy94bXAvIgogICAgeG1sbnM6dGlmZj0iaHR0cDovL25zLmFkb2JlLmNvbS90aWZmLzEuMC8iCiAgICB4bWxuczp4bXA9Imh0dHA6Ly9ucy5hZG9iZS5jb20veGFwLzEuMC8iCiAgIHhtcE1NOkRvY3VtZW50SUQ9ImdpbXA6ZG9jaWQ6Z2ltcDplZjBhMzc3Yi0wZDI4LTQwZWEtOTBkMi1kZmZhNDQ2NzdjYmUiCiAgIHhtcE1NOkluc3RhbmNlSUQ9InhtcC5paWQ6YThmNzI2MjItMDY1Yy00NTM2LTlkMTctOTU3ZDZmMWJiODE1IgogICB4bXBNTTpPcmlnaW5hbERvY3VtZW50SUQ9InhtcC5kaWQ6NDY4NjQzNWItMWY0MS00MmQ4LWI2ZDgtZjYyZTEwODhiZDcwIgogICBkYzpGb3JtYXQ9ImltYWdlL3BuZyIKICAgR0lNUDpBUEk9IjIuMCIKICAgR0lNUDpQbGF0Zm9ybT0iTGludXgiCiAgIEdJTVA6VGltZVN0YW1wPSIxNzc4NDg0NTY3NTM1MjEwIgogICBHSU1QOlZlcnNpb249IjIuMTAuMzYiCiAgIHRpZmY6T3JpZW50YXRpb249IjEiCiAgIHhtcDpDcmVhdG9yVG9vbD0iR0lNUCAyLjEwIgogICB4bXA6TWV0YWRhdGFEYXRlPSIyMDI2OjA1OjExVDA5OjI5OjI3KzAyOjAwIgogICB4bXA6TW9kaWZ5RGF0ZT0iMjAyNjowNToxMVQwOToyOToyNyswMjowMCI+CiAgIDx4bXBNTTpIaXN0b3J5PgogICAgPHJkZjpTZXE+CiAgICAgPHJkZjpsaQogICAgICBzdEV2dDphY3Rpb249InNhdmVkIgogICAgICBzdEV2dDpjaGFuZ2VkPSIvIgogICAgICBzdEV2dDppbnN0YW5jZUlEPSJ4bXAuaWlkOjE0Yjc3ZjU1LTBhOTQtNDY1OC1iZDZjLWY0ODVkZjNhOGY0ZSIKICAgICAgc3RFdnQ6c29mdHdhcmVBZ2VudD0iR2ltcCAyLjEwIChMaW51eCkiCiAgICAgIHN0RXZ0OndoZW49IjIwMjYtMDUtMTFUMDk6Mjk6MjcrMDI6MDAiLz4KICAgIDwvcmRmOlNlcT4KICAgPC94bXBNTTpIaXN0b3J5PgogIDwvcmRmOkRlc2NyaXB0aW9uPgogPC9yZGY6UkRGPgo8L3g6eG1wbWV0YT4KICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIAogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIAogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIAogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIAogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIAogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIAogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgCiAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAKICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgIAogICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgCiAgICAgICAgICAgICAgICAgICAgICAgICAgIAo8P3hwYWNrZXQgZW5kPSJ3Ij8+jCyuRQAAAAZQTFRFAAAA////pdmf3QAAAAlwSFlzAAALEwAACxMBAJqcGAAAAAd0SU1FB+oFCwcdGxSsKUAAAAJDSURBVDjLrdSxjtNAEADQ8eXEXRGRSCAhROEUSJTUCMHmToDo+Ag6PoAO1jkKBMWZks7iDyipcOAQKZ0/cCIXoYsDInHO6x1mZmNua0QKy0/ZnZ3dnTGg94P/AwguMFMY/8UB4raFUfTQO8z9AK99hB5kSovKX3TuY+LepiFDFkcLPYYLZkARrAv2AzTBaME44AAusn034GErQdWPeNgvwWpP5iwc9mWOW3PWV4w40ukIR4MOI5ljusDhUBCuUC1xGB0wVInh0hzDpkGwqrJhZh5QngRd2V5eHUJoEYw2L+O86nPuYNC8iJPZgNbUgkk6HdJ2NGzR3tshZdydqHFEeQpuFPoI+DSBdnCl0HtwGTFnXJvZfejscFCaLmXmEJeUgKAgbKs+p7YE2nW2LQe0jEPOwBZYDlW6Ax0nJ+CBnguHN1IiO5zwcbSQ9xZB4OErhN4wTqDFNxnm1rE3fTyOHTZ87ady/RlvDpsMPTzBqOP9U5S87ZpQJ1hQbSR0iGg6GguqGsFinWNB9ZRAg/j+eSZQdCX4sXub0CNYxE+HS0JsBdlZItBAdT+l3RCMQJ3eElBRpCbvXWdUjOZ+eJVDbwl5/Vm9ZawIy7qERwRVMM4Rv2vKbUHYEB7qwlBJAtZrtB/0LKA2AGzWiEeadiqN8RNxRLdjuciR5jwlGC1Iz0+0NBhD/z7mMhfU6tklwpmgiaDrupVbs4Q7FCxsm3bhupXxxVDhlLt2tnw7r7zPhu21oBYqVYtKmeDigzKW2/6nL9IfSdCzoS69vcYAAAAASUVORK5CYII=}
catch {
    wm iconphoto . -default [image create photo -data $::_icon_b64]
}

wm minsize . 500 400

bind Button <FocusIn>  { %W configure -state active }
bind Button <FocusOut> { %W configure -state normal }
bind Button <Return>   { %W invoke }

# --- browser frame ------------------------------------------------------------
frame .br -bg $bg

label .br.title \
    -text " Writhdeck" \
    -bg $bg -fg $fg \
    -font [list [lindex $font 0] 15 bold] \
    -anchor w -pady 10 -padx 4
pack .br.title -fill x

frame .br.mid -bg $bg
text .br.mid.lst \
    -bg $bg -fg $fg -font $font \
    -selectbackground $bg_sel -selectforeground $fg \
    -borderwidth 0 -highlightthickness 0 \
    -yscrollcommand {.br.mid.sb set} -wrap none -state disabled
lassign [theme-colors] _ _ _ _ _ _ c_comment _
set header_font [list [lindex $::font 0] [lindex $::font 1] bold]
.br.mid.lst tag configure header -foreground $c_comment -font $header_font
.br.mid.lst tag configure file -foreground $fg
.br.mid.lst tag configure selected -background $bg_sel -foreground $fg

# Tabstops will be configured dynamically in br-refresh based on actual file names

scrollbar .br.mid.sb -orient vertical -command {.br.mid.lst yview} \
    -bg $bg_bar -troughcolor $bg
pack .br.mid.sb  -side right -fill y
pack .br.mid.lst -fill both  -expand 1
pack .br.mid     -fill both  -expand 1

frame .br.bar -bg $bg_bar
frame .br.bar.left -bg $bg_bar

text .br.bar.help -height 2 -width 90 -bg $bg_bar -fg $fg_bar -font $font_sm \
    -selectbackground $bg_sel -selectforeground $fg_bar \
    -borderwidth 0 -highlightthickness 0 -padx 2 -pady 1 -wrap none -state disabled -cursor arrow
pack .br.bar.help -in .br.bar.left -side top -fill both -expand 0

.br.bar.help tag configure link -foreground $fg_bar
set _hover_bg [lindex [theme-colors] 6]
.br.bar.help tag configure link_hover -background $_hover_bg

# Build help bar with clickable shortcuts - a proc (not inline script code)
# so a language change can rebuild it live (see profile-config-dialog's Apply
# button in gui-config.tcl) without needing a full process restart: this is
# the only persistent widget whose text is fixed at build time instead of
# being recomputed on every redraw (unlike the browser list itself, whose
# headers/labels already come from a fresh [t ...] call each time br-refresh
# runs).
proc br-build-help-bar {} {
    set shortcuts {}
    foreach {char cmd key} {
        h help-dialog br_key_help
        n br-new br_key_new
        t open-scratchpad br_key_scratchpad
        f br-toggle-favorite br_key_fav
        s br-stats br_key_stats
        b br-backup br_key_backup
        d br-delete br_key_delete
        r br-rename br_key_rename
        i br-info-shortcut br_key_info
        / br-filter-begin br_key_filter
    } {
        set label "$char:[t $key]"
        lappend shortcuts [list $label $cmd]
    }
    if {[info procs br-analyse-shortcut] ne ""} {
        lappend shortcuts [list "a:[t br_key_analyse]" "br-analyse-shortcut"]
    }
    if {[info procs word-occurrences-dialog] ne ""} {
        lappend shortcuts [list "w:[t br_key_words]" "word-occurrences-dialog"]
    }
    if {[info procs profile-config-dialog] ne ""} {
        lappend shortcuts [list "c:[t br_key_config]" "profile-config-dialog"]
    }
    foreach {char cmd key} {
        z br-reload br_key_reload
        q quit-app br_key_quit
    } {
        set label "$char:[t $key]"
        lappend shortcuts [list $label $cmd]
    }
    lappend shortcuts [list "$::cfg_lbl_toc:[t br_key_sections]" "toc-dialog"]

    # Populate the help bar with clickable links
    .br.bar.help configure -state normal
    .br.bar.help delete 1.0 end
    set idx 0
    foreach item $shortcuts {
        lassign $item label cmd
        if {$idx == 7} {
            .br.bar.help insert end "\n"
        }
        set start [.br.bar.help index end-1c]
        .br.bar.help insert end "$label  "
        set end [.br.bar.help index end-3c]
        set tag_name "link_$idx"
        .br.bar.help tag add $tag_name $start $end
        .br.bar.help tag bind $tag_name <Enter> [list .br.bar.help tag add link_hover $start $end]
        .br.bar.help tag bind $tag_name <Leave> [list .br.bar.help tag remove link_hover $start $end]
        .br.bar.help tag bind $tag_name <Button-1> [list $cmd]
        .br.bar.help tag bind $tag_name <Motion> [list .br.bar.help configure -cursor hand2]
        incr idx
    }
    .br.bar.help configure -state disabled
}
br-build-help-bar

label .br.bar.cnt -textvariable ::br_status \
    -bg $bg_bar -fg $fg_bar -font $font_sm -anchor e -padx 8 -pady $bar_pady
pack .br.bar.left -side left
pack .br.bar.cnt  -side right
# -before .br.mid: the bar must precede the list in packing order, otherwise
# a large browser font makes the list request more height than the window
# and the packer squeezes the bar out entirely
pack .br.bar -side bottom -fill x -before .br.mid
if {$::cfg_bar_height > 0} {
    .br.bar configure -height [expr {$::cfg_bar_height * 2}]
    pack propagate .br.bar 0
} else {
    pack propagate .br.bar 1
}

# browser state - each entry: {type dir name}  (type = header | file | favorite | recent)
set ::br_entries {}

proc br-refresh {} {
    set prev ""
    # Get current selection from text widget
    set tags [.br.mid.lst tag ranges selected]
    if {[llength $tags]} {
        set idx [lindex $tags 0]
        set line [expr {int($idx)}]
        if {$line > 0 && $line <= [llength $::br_entries]} {
            lassign [lindex $::br_entries [expr {$line - 1}]] type dir name
            if {$type in {file recent favorite}} { set prev "$dir|$name" }
        }
    }

    set ::state_cache_valid 0
    set ::br_entries {}
    set total 0
    set shown {}
    set _subnav [expr {[info procs list-subdirs] ne "" && $::cfg_browser_subdirs}]
    if {$_subnav && $::br_cwd ne ""} {
        # single-folder navigation view (no favorites/recents)
        lappend ::br_entries [list header $::br_cwd ""]
        lappend ::br_entries [list updir [file dirname $::br_cwd] ".."]
        foreach d [list-subdirs $::br_cwd] { lappend ::br_entries [list dir $::br_cwd $d] }
        foreach f [list-docs $::br_cwd] {
            if {![br-filter-match $f]} continue
            lappend ::br_entries [list file $::br_cwd $f]
            incr total
        }
    } else {
        foreach dir [br-dirs] {
            foreach f [list-docs $dir] { lappend shown [file join $dir $f] }
        }
        foreach e [build-extra-entries $shown] {
            if {[lindex $e 0] in {favorite recent} && ![br-filter-match [lindex $e 2]]} continue
            lappend ::br_entries $e
        }
        foreach dir [br-dirs] {
            lappend ::br_entries [list header $dir ""]
            if {$_subnav} {
                foreach d [list-subdirs $dir] { lappend ::br_entries [list dir $dir $d] }
            }
            foreach f [list-docs $dir] {
                if {![br-filter-match $f]} continue
                lappend ::br_entries [list file $dir $f]
                incr total
            }
        }
    }

    # Calculate tab positions based on longest filename
    set max_name_len 0
    foreach e $::br_entries {
        lassign $e type dir name
        if {$type ni {file recent favorite}} continue
        set name_len [string length $name]
        if {$name_len > $max_name_len} { set max_name_len $name_len }
    }

    # Calculate tabstops: 2 spaces indent + max filename length + 2 spaces gap
    set char_width [font measure $::font "W"]
    set tab1 [expr {int((2 + $max_name_len + 2) * $char_width)}]
    set tab2 [expr {int($tab1 + 10 * $char_width)}]
    .br.mid.lst configure -tabs [list $tab1 $tab2] -tabstyle wordprocessor

    .br.mid.lst configure -state normal
    .br.mid.lst delete 1.0 end
    set new_sel -1
    set first_file -1
    set prev_type ""
    array unset ::br_line_to_entry
    set current_line 1
    for {set i 0} {$i < [llength $::br_entries]} {incr i} {
        lassign [lindex $::br_entries $i] type dir name
        if {$type eq "header"} {
            # Add blank line before header (except first)
            if {$prev_type ne ""} {
                .br.mid.lst insert end "\n"
                incr current_line
            }
            set label [expr {$name ne "" ? $name : [string map [list $::HOME_DIR ~] $dir]}]
            .br.mid.lst insert end " $label\n" header
            set ::br_line_to_entry($current_line) $i
            incr current_line
            set prev_type "header"
        } elseif {$type in {dir updir}} {
            set disp [expr {$type eq "updir" ? "../" : "$name/"}]
            .br.mid.lst insert end "  $disp\n" file
            set ::br_line_to_entry($current_line) $i
            incr current_line
            set prev_type "file"
            if {$first_file < 0} { set first_file $i }
        } else {
            set meta [fmt-meta [file join $dir $name]]
            .br.mid.lst insert end "  $name\t$meta\n" file
            set ::br_line_to_entry($current_line) $i
            incr current_line
            set prev_type "file"
            if {$first_file < 0} { set first_file $i }
            if {"$dir|$name" eq $prev} { set new_sel $i }
        }
    }
    .br.mid.lst configure -state disabled

    set s [expr {$total != 1 ? "s" : ""}]
    set ::br_status " [t br_files $total $s] "

    if {$new_sel < 0} { set new_sel $first_file }
    if {$new_sel >= 0} {
        # Find the text line corresponding to this br_entries index
        set text_line ""
        foreach line [array names ::br_line_to_entry] {
            if {$::br_line_to_entry($line) == $new_sel} {
                set text_line $line
                break
            }
        }
        if {$text_line ne ""} {
            .br.mid.lst tag remove selected 1.0 end
            .br.mid.lst tag add selected ${text_line}.0 ${text_line}.end
            .br.mid.lst see ${text_line}.0
        }
    }
}

# returns {type dir name} of selected entry, or {} if none/header
proc br-selected {} {
    set tags [.br.mid.lst tag ranges selected]
    if {![llength $tags]} { return {} }
    set idx [lindex $tags 0]
    set line [expr {int($idx)}]
    # Use the mapping from text line to br_entries index
    if {![info exists ::br_line_to_entry($line)]} { return {} }
    set entry_idx $::br_line_to_entry($line)
    if {$entry_idx < 0 || $entry_idx >= [llength $::br_entries]} { return {} }
    set e [lindex $::br_entries $entry_idx]
    if {[lindex $e 0] ni {file recent favorite}} { return {} }
    return $e
}

# returns the dir of the section containing the current selection
proc br-active-dir {} {
    set tags [.br.mid.lst tag ranges selected]
    set line [expr {[llength $tags] ? int([lindex $tags 0]) : 1}]
    # Use the mapping to get the correct entry index
    if {![info exists ::br_line_to_entry($line)]} {
        set i 0
    } else {
        set i $::br_line_to_entry($line)
    }
    while {$i >= 0} {
        lassign [lindex $::br_entries $i] type dir
        if {$type eq "header"} { return [expr {$dir ne "" ? $dir : $::DOCS_DIR_DEFAULT}] }
        incr i -1
    }
    return $::DOCS_DIR_DEFAULT
}

proc br-open {} {
    if {[info procs list-subdirs] ne ""} {
        set e [br-selected-raw]
        if {[llength $e]} {
            set type [lindex $e 0]
            if {$type eq "dir"}   { br-cwd-enter [file join [lindex $e 1] [lindex $e 2]]; return }
            if {$type eq "updir"} { br-cwd-up; return }
        }
    }
    set e [br-selected]
    if {![llength $e]} return
    show-editor [file join [lindex $e 1] [lindex $e 2]]
}

# raw selected entry (any type), or {} -- used by subfolder navigation
proc br-selected-raw {} {
    set tags [.br.mid.lst tag ranges selected]
    if {![llength $tags]} { return {} }
    set line [expr {int([lindex $tags 0])}]
    if {![info exists ::br_line_to_entry($line)]} { return {} }
    set i $::br_line_to_entry($line)
    if {$i < 0 || $i >= [llength $::br_entries]} { return {} }
    return [lindex $::br_entries $i]
}

# enter a subdirectory (subfolder navigation)
proc br-cwd-enter {dir} {
    set ::br_cwd [file normalize $dir]
    .br.mid.lst tag remove selected 1.0 end
    br-refresh
}

# go up one level; back to the root multi-section view when leaving a root folder
proc br-cwd-up {} {
    if {$::br_cwd eq ""} return
    set parent [file dirname $::br_cwd]
    set ::br_cwd [expr {[br-is-root $parent] ? "" : $parent}]
    .br.mid.lst tag remove selected 1.0 end
    br-refresh
}

proc br-info-shortcut {} {
    set e [br-selected]
    if {[llength $e]} {
        set fpath [file join [lindex $e 1] [lindex $e 2]]
        file-info-dialog $fpath
    }
}

# --- browser dialogs ----------------------------------------------------------
proc input-dialog {title prompt} {
    set w .dlg
    catch {destroy $w}
    toplevel $w
    wm title $w $title
    wm resizable $w 0 0
    wm transient $w .

    label  $w.l   -text $prompt -font $::font_sm -padx 12 -pady 8 -anchor w
    entry  $w.e   -width 28    -font $::font_sm
    frame  $w.f
    button $w.f.ok -text "OK"           -font $::font_sm -command {set ::dlg_val [.dlg.e get]; destroy .dlg}
    button $w.f.cn -text [t dlg_cancel] -font $::font_sm -command {set ::dlg_val ""; destroy .dlg}
    pack $w.f.ok $w.f.cn -side left -padx 4 -pady 6

    pack $w.l -fill x
    pack $w.e -fill x -padx 12
    pack $w.f
    update
    grab $w

    bind $w.e <Return> {set ::dlg_val [.dlg.e get]; destroy .dlg}
    bind $w    <Escape> {set ::dlg_val ""; destroy .dlg}
    focus $w.e

    set ::dlg_val ""
    tkwait window $w
    return $::dlg_val
}

proc info-dialog {msg} {
    set w .idlg
    catch {destroy $w}
    toplevel $w
    wm title $w "Writhdeck"
    wm resizable $w 0 0
    wm transient $w .
    text $w.t -font $::font_sm -padx 16 -pady 12 -wrap word -width 50 -height 3 \
        -relief flat -bg [$w cget -bg] -fg $::fg -bd 0 -highlightthickness 0 -cursor arrow \
        -selectbackground $::bg_sel -selectforeground $::fg
    $w.t insert end $msg
    $w.t configure -state disabled
    button $w.b -text "OK" -font $::font_sm -command [list destroy $w]
    pack $w.t -fill x
    pack $w.b -anchor e -padx 8 -pady 6
    bind $w <Return> [list destroy $w]
    bind $w <Escape> [list destroy $w]
    update
    grab $w
    focus $w.b
    tkwait window $w
}

proc file-info-dialog {fpath} {
    if {![file exists $fpath]} {
        info-dialog "File not found: $fpath"
        return
    }

    set w .fidlg
    catch {destroy $w}
    toplevel $w
    wm title $w "File Info"
    wm transient $w .
    wm minsize $w 450 180

    set size [file size $fpath]
    set mtime [file mtime $fpath]
    set atime [file atime $fpath]
    set mdate [clock format $mtime -format "%Y-%m-%d %H:%M:%S"]
    set adate [clock format $atime -format "%Y-%m-%d %H:%M:%S"]

    set size_str [expr {$size > 1024*1024 ? [format "%.1f MB" [expr {$size / (1024.0*1024)}]] : ($size > 1024 ? [format "%.1f KB" [expr {$size / 1024.0}]] : "$size bytes")}]

    frame $w.info -bg $::bg
    label $w.info.l1 -text "Path:" -font $::font_sm -bg $::bg -fg $::fg -anchor w
    label $w.info.v1 -text "[string map [list $::HOME_DIR ~] $fpath]" -font $::font_sm -bg $::bg -fg $::fg -anchor w -wraplength 350

    label $w.info.l2 -text "Size:" -font $::font_sm -bg $::bg -fg $::fg -anchor w
    label $w.info.v2 -text "$size_str" -font $::font_sm -bg $::bg -fg $::fg -anchor w

    label $w.info.l3 -text "Modified:" -font $::font_sm -bg $::bg -fg $::fg -anchor w
    label $w.info.v3 -text "$mdate" -font $::font_sm -bg $::bg -fg $::fg -anchor w

    label $w.info.l4 -text "Accessed:" -font $::font_sm -bg $::bg -fg $::fg -anchor w
    label $w.info.v4 -text "$adate" -font $::font_sm -bg $::bg -fg $::fg -anchor w

    grid $w.info.l1 -row 0 -column 0 -sticky nw -padx 8 -pady 4
    grid $w.info.v1 -row 0 -column 1 -sticky nw -padx 8 -pady 4
    grid $w.info.l2 -row 1 -column 0 -sticky nw -padx 8 -pady 4
    grid $w.info.v2 -row 1 -column 1 -sticky nw -padx 8 -pady 4
    grid $w.info.l3 -row 2 -column 0 -sticky nw -padx 8 -pady 4
    grid $w.info.v3 -row 2 -column 1 -sticky nw -padx 8 -pady 4
    grid $w.info.l4 -row 3 -column 0 -sticky nw -padx 8 -pady 4
    grid $w.info.v4 -row 3 -column 1 -sticky nw -padx 8 -pady 4

    frame $w.f -bg $::bg
    button $w.f.ok -text "OK" -font $::font_sm -command [list destroy $w]
    button $w.f.stats -text "Stats" -font $::font_sm -command [list file-stats-dialog $fpath]
    pack $w.info -fill both -expand 1 -padx 8 -pady 8
    pack $w.f -fill x -padx 8 -pady 6
    pack $w.f.ok $w.f.stats -side left -padx 4
    if {[info procs word-occurrences-dialog] ne ""} {
        button $w.f.words -text "Word Occurrences" -font $::font_sm -command [list word-occurrences-dialog $fpath]
        pack $w.f.words -side left -padx 4
    }

    bind $w <Return> [list destroy $w]
    bind $w <Escape> [list destroy $w]
    update
    grab $w
    focus $w.f.ok
    tkwait window $w
}

proc file-stats-dialog {fpath} {
    if {![file exists $fpath]} return

    set e [list file [file dirname $fpath] [file tail $fpath]]
    if {[llength $e]} {
        lassign $e _ dir name
        set path [file join $dir $name]
        set key [state-key $path]
        if {!$::state_cache_valid} { state-load }
        if {![dict exists $::daily_data $key] || [dict size [dict get $::daily_data $key]] == 0} {
            info-dialog "No statistics available for this file"
            return
        }
        set fdata [dict get $::daily_data $key]
        set msg "Daily writing stats for: [string map [list $::HOME_DIR ~] $path]\n\n"
        append msg "Date          Words\n"
        append msg "----          -----\n"
        foreach date [lsort -decreasing [dict keys $fdata]] {
            append msg [format "%-14s %5d\n" $date [dict get $fdata $date]]
        }
        info-dialog $msg
    }
}


proc confirm-dialog {msg {default yes}} {
    set w .cdlg
    catch {destroy $w}
    toplevel $w
    wm title $w "Writhdeck"
    wm resizable $w 0 0
    wm transient $w .
    label  $w.l   -text $msg -font $::font_sm -padx 16 -pady 12 -anchor w -wraplength 340
    frame  $w.f
    button $w.f.y -text [t dlg_yes] -font $::font_sm \
        -command {set ::dlg_val yes; destroy .cdlg}
    button $w.f.n -text [t dlg_no]  -font $::font_sm \
        -command {set ::dlg_val no;  destroy .cdlg}
    pack $w.f.y $w.f.n -side left -padx 4 -pady 6
    pack $w.l -fill x
    pack $w.f -anchor e -padx 8
    bind $w <Return> { catch { [focus] invoke } }
    bind $w <Escape> { set ::dlg_val no; destroy .cdlg }
    bind $w y        { set ::dlg_val yes; destroy .cdlg }
    bind $w n        { set ::dlg_val no;  destroy .cdlg }
    update
    grab $w
    if {$default eq "yes"} { focus $w.f.y } else { focus $w.f.n }
    set ::dlg_val no
    tkwait window $w
    return $::dlg_val
}

proc yesnocancel-dialog {msg} {
    set w .yncdlg
    catch {destroy $w}
    toplevel $w
    wm title $w "Writhdeck"
    wm resizable $w 0 0
    wm transient $w .
    label  $w.l   -text $msg -font $::font_sm -padx 16 -pady 12 -anchor w -wraplength 340
    frame  $w.f
    button $w.f.y -text [t dlg_yes]    -font $::font_sm \
        -command {set ::dlg_val yes;    destroy .yncdlg}
    button $w.f.n -text [t dlg_no]     -font $::font_sm \
        -command {set ::dlg_val no;     destroy .yncdlg}
    button $w.f.c -text [t dlg_cancel] -font $::font_sm \
        -command {set ::dlg_val cancel; destroy .yncdlg}
    pack $w.f.y $w.f.n $w.f.c -side left -padx 4 -pady 6
    pack $w.l -fill x
    pack $w.f -anchor e -padx 8
    bind $w <Return> { catch { [focus] invoke } }
    bind $w <Escape> { set ::dlg_val cancel; destroy .yncdlg }
    update
    grab $w
    bind $w y        { set ::dlg_val yes;    destroy .yncdlg }
    bind $w n        { set ::dlg_val no;     destroy .yncdlg }
    after idle [list focus $w.f.y]
    set ::dlg_val cancel
    tkwait window $w
    return $::dlg_val
}

proc br-new {} {
    set dir  [br-active-dir]
    set name [input-dialog "New file" "File name:"]
    set name [string trim $name]
    if {$name eq ""} return
    if {[file extension $name] eq ""} { append name $::FILE_EXT }
    set full [file join $dir $name]
    if {[file exists $full]} {
        info-dialog [t br_exists $name]
        return
    }
    close [open $full w]
    show-editor $full
}

proc br-delete {} {
    set e [br-selected]
    if {![llength $e]} return
    lassign $e _ dir name
    if {[confirm-dialog [t br_delete $name]] eq "yes"} {
        set full [file join $dir $name]
        file delete $full
        recent-remove $full
        br-refresh
    }
}

proc br-rename {} {
    set e [br-selected]
    if {![llength $e]} return
    lassign $e _ dir name
    set new [input-dialog "Rename" "Rename \"$name\" to:"]
    set new [string trim $new]
    if {$new eq ""} return
    if {[file extension $new] eq ""} { append new $::FILE_EXT }
    set new_path [file join $dir $new]
    if {[file exists $new_path]} {
        info-dialog [t br_exists $new]
        return
    }
    set old_path [file join $dir $name]
    file rename $old_path $new_path
    recent-rename $old_path $new_path
    br-refresh
}

proc br-reload {} {
    set exe      [info nameofexecutable]
    set script   $::argv0
    # when compiled (tclexecomp etc.), argv0 IS the binary — don't pass it as a script arg
    set compiled [expr {[file normalize $script] eq [file normalize $exe]}]

    if {$::tcl_platform(platform) eq "windows"} {
        if {$compiled} {
            catch {exec cmd /c "start \"\" \"$exe\"" >@1 2>@1}
        } else {
            catch {exec cmd /c "start \"\" \"$exe\" \"$script\"" >@1 2>@1}
        }
    } else {
        if {$compiled} {
            catch {exec sh -c "exec \"$exe\" >/dev/null 2>&1 &"}
        } else {
            catch {exec sh -c "exec \"$exe\" \"$script\" >/dev/null 2>&1 &"}
        }
    }

    after 200 exit
}

proc br-backup {} {
    set e [br-selected]
    if {![llength $e]} return
    lassign $e _ dir name
    set dst [do-backup $dir $name]
    info-dialog [t br_backed_up $name [string map [list $::HOME_DIR ~] [file dirname $dst]] [file tail $dst]]
}

proc br-toggle-favorite {} {
    set e [br-selected]
    if {![llength $e]} return
    toggle-favorite [file join [lindex $e 1] [lindex $e 2]]
    br-refresh
}

proc br-stats {{path ""}} {
    if {$path eq ""} {
        set e [br-selected]
        if {![llength $e]} return
        set path [file join [lindex $e 1] [lindex $e 2]]
    }
    if {!$::state_cache_valid} { state-load }
    set key [state-key $path]
    if {![dict exists $::daily_data $key] || [dict size [dict get $::daily_data $key]] == 0} {
        info-dialog [t br_stats_no_data]
        return
    }
    set fdata [dict get $::daily_data $key]
    set nrows [dict size $fdata]

    set total_words 0
    set total_chars 0
    if {[file exists $path]} {
        set fd [open $path r]
        chan configure $fd -encoding utf-8
        set content [read $fd]
        close $fd
        set total_words [llength [regexp -all -inline {\S+} $content]]
        set total_chars [string length $content]
    }

    set _dname [expr {$path eq [scratchpad-stats-path] ? "scratchpad" : [file tail $path]}]
    set w .stats
    catch {destroy $w}
    toplevel $w
    wm title $w "[t br_stats_title] - $_dname"
    wm resizable $w 0 0
    wm transient $w .
    text $w.t -font $::font_sm -state normal -bg $::bg -fg $::fg \
        -selectbackground $::bg_sel -selectforeground $::fg \
        -borderwidth 0 -padx 16 -pady 12 -width 36 \
        -height [expr {$nrows + 9}] -cursor arrow
    $w.t tag configure heading -foreground $::fg_bar -font [concat $::font_sm bold]
    $w.t insert end "\n  $_dname\n" heading
    $w.t insert end [format "  %-26s %d\n" [t br_stats_total_words] $total_words]
    $w.t insert end [format "  %-26s %d\n" [t br_stats_total_chars] $total_chars]
    $w.t insert end [format "\n  %-14s %s\n" "Date" "Words"] heading
    set today [clock format [clock seconds] -format "%Y-%m-%d"]
    set grand_total 0
    foreach date [lsort -decreasing [dict keys $fdata]] {
        set n [dict get $fdata $date]
        incr grand_total $n
        set lbl [expr {$date eq $today ? "$date  <- [t br_stats_today]" : $date}]
        $w.t insert end [format "  %-26s %d\n" $lbl $n]
    }
    $w.t insert end "\n"
    $w.t insert end [format "  %-26s %d\n" [t br_stats_total] $grand_total] heading
    $w.t configure -state disabled
    frame $w.btns
    button $w.btns.ok    -text "Close"           -font $::font_sm \
        -command [list after idle [list destroy $w]]
    button $w.btns.clear -text [t br_stats_clear] -font $::font_sm \
        -command [list apply {{w path dname} {
            if {[confirm-dialog [t br_stats_clear_confirm $dname]] eq "yes"} {
                daily-clear $path
                after idle [list destroy $w]
            }
        }} $w $path $_dname]
    pack $w.btns.clear -side left  -padx 8 -pady 8
    pack $w.btns.ok    -side right -padx 8 -pady 8
    pack $w.t    -fill both -expand 1
    pack $w.btns -fill x
    update
    grab $w
    bind $w.t <KeyPress-q> "[list after idle [list destroy $w]]; break"
    bind $w.t <Control-h>  "[list after idle [list destroy $w]]; break"
    bind $w   <Control-h>  [list after idle [list destroy $w]]
    focus $w.t
}

bind .br.mid.lst <Return>      { br-open }
bind .br.mid.lst <Double-1>    { br-open }
bind .br.mid.lst <BackSpace>   { if {[info procs list-subdirs] ne ""} { br-cwd-up } }
bind .br.mid.lst <Left>        { if {[info procs list-subdirs] ne ""} { br-cwd-up; break } }
bind .br.mid.lst <n>           { br-new }
bind .br.mid.lst <t>           { open-scratchpad }
bind .br.mid.lst <f>           { br-toggle-favorite }
bind .br.mid.lst <s>           { br-stats }
bind .br.mid.lst <b>           { br-backup }
bind .br.mid.lst <d>           { br-delete }
bind .br.mid.lst <r>           { br-rename }
bind .br.mid.lst <i>           { set e [br-selected]; if {[llength $e]} { file-info-dialog [file join [lindex $e 1] [lindex $e 2]] } }
if {[info procs analyse-dialog] ne ""} {
    bind .br.mid.lst <a>       { set e [br-selected]; if {[llength $e]} { analyse-dialog [file join [lindex $e 1] [lindex $e 2]] } }
}
if {[info procs word-occurrences-dialog] ne ""} {
    bind .br.mid.lst <w>       { set e [br-selected]; if {[llength $e]} { word-occurrences-dialog [file join [lindex $e 1] [lindex $e 2]] } }
}
if {[info procs profile-config-dialog] ne ""} {
    bind .br.mid.lst <c>       { profile-config-dialog }
}
bind .br.mid.lst <q>           { quit-app }
bind .br.mid.lst <z>           { br-reload }

# --- incremental filter bar ("/" key) ------------------------------------------
# Shows an entry above the status bar; typing filters the file list live
# (via ::br_type_filter, applied in br-refresh). ESC or a second "/" clears
# and closes, Return/arrows give focus back to the list with the filter still
# applied ("/" is never needed as a filter character).
proc br-filter-begin {} {
    catch { destroy .br.filter }
    frame .br.filter -bg $::bg
    label .br.filter.l -text "/" -bg $::bg -fg $::fg -font $::font_sm
    entry .br.filter.e -textvariable ::br_type_filter \
        -bg $::bg -fg $::fg -insertbackground $::fg \
        -relief flat -highlightthickness 0 -font $::font_sm
    pack .br.filter.l -side left -padx {8 2}
    pack .br.filter.e -side left -fill x -expand 1
    # -before .br.mid: keep the filter ahead of the list in packing order so it
    # stays visible even when the list wants more height than the window has
    pack .br.filter -side bottom -fill x -before .br.mid
    bind .br.filter.e <KeyRelease> { br-refresh }
    bind .br.filter.e <Escape>     { br-filter-end; break }
    bind .br.filter.e <slash>      { br-filter-end; break }
    bind .br.filter.e <Return>     { focus .br.mid.lst; break }
    bind .br.filter.e <Up>         { focus .br.mid.lst; break }
    bind .br.filter.e <Down>       { focus .br.mid.lst; break }
    focus .br.filter.e
    .br.filter.e icursor end
}

proc br-filter-end {} {
    set ::br_type_filter ""
    catch { destroy .br.filter }
    br-refresh
    focus .br.mid.lst
}

bind .br.mid.lst <slash>  { if {[winfo exists .br.filter] || $::br_type_filter ne ""} { br-filter-end } else { br-filter-begin }; break }
bind .br.mid.lst <Escape> { if {$::br_type_filter ne ""} { br-filter-end } }

proc br-select-line {line_offset} {
    set tags [.br.mid.lst tag ranges selected]
    set current_line [expr {[llength $tags] ? int([lindex $tags 0]) : 1}]
    set new_line [expr {$current_line + $line_offset}]
    set text_lines [expr {int([.br.mid.lst index end])}]

    # Skip headers and empty lines
    while {$new_line > 0 && $new_line < $text_lines} {
        set line_content [string trim [.br.mid.lst get ${new_line}.0 ${new_line}.end]]
        set line_tags [.br.mid.lst tag names ${new_line}.0]
        # Check if line is empty or is a header
        if {$line_content eq "" || "header" in $line_tags} {
            incr new_line $line_offset
        } else {
            break
        }
    }

    if {$new_line > 0 && $new_line < $text_lines} {
        .br.mid.lst tag remove selected 1.0 end
        .br.mid.lst tag add selected ${new_line}.0 ${new_line}.end
        .br.mid.lst see ${new_line}.0
    }
}

bind .br.mid.lst <Up> {
    br-select-line -1
    break
}
bind .br.mid.lst <Down> {
    br-select-line 1
    break
}

bind .br.mid.lst <Motion> {
    set line [expr {int([.br.mid.lst index @%x,%y])}]
    set line_content [string trim [.br.mid.lst get ${line}.0 ${line}.end]]
    set line_tags [.br.mid.lst tag names ${line}.0]
    # Show hand cursor for files, normal arrow for headers/empty
    if {$line_content ne "" && "header" ni $line_tags} {
        .br.mid.lst configure -cursor hand2
    } else {
        .br.mid.lst configure -cursor arrow
    }
}

bind .br.mid.lst <Button-1> {
    set line [expr {int([.br.mid.lst index @%x,%y])}]
    if {[info exists ::br_line_to_entry($line)]} {
        set entry_idx $::br_line_to_entry($line)
        set e [lindex $::br_entries $entry_idx]
        if {[lindex $e 0] ni {file recent favorite dir updir}} {
            break
        }
        .br.mid.lst tag remove selected 1.0 end
        .br.mid.lst tag add selected ${line}.0 ${line}.end
        focus .br.mid.lst
    }
    break
}

# --- text column width: fixed margins vs. fixed character count --------------
# Two mutually exclusive ways to control how wide .ed.t's text area is:
#   - margin mode (default): cfg_margin_width/height pad the text area, which
#     otherwise stretches to fill the window.
#   - limit-width mode (cfg_limit_width_enabled): the text area instead gets a
#     fixed character count (cfg_limit_width, default 82) via the Text
#     widget's own -width, packed without -fill x so pack's default center
#     anchor centers the fixed-width column in whatever horizontal space is
#     left - empty space grows on both sides instead of a fixed-size margin.
#     cfg_margin_width still sizes the small internal padx (breathing room
#     inside the column, doesn't affect the column's own character count -
#     Tk's Text -width is a content/wrap measurement, padding is added on
#     top of it); vertical spacing (cfg_margin_height) is untouched either way.
# Only used for the single (non-split) editor: split panes and the WS2 pane
# are already sized by the panedwindow sash, not by their own -width (see
# split-pane-padding in src/gui-split.tcl), so a fixed character count isn't
# meaningful there - they keep using margin-based padding unconditionally.
proc ed-limit-width-cols {} {
    if {!$::cfg_limit_width_enabled} { return "" }
    set n $::cfg_limit_width
    if {![string is integer -strict $n] || $n < 10} { set n 82 }
    return $n
}

proc ed-apply-main-width {t} {
    # split view: .ed.t is unmanaged, packing it would add a third pane
    if {[winfo exists .ed.pw]} return
    set cols    [ed-limit-width-cols]
    set _px_in  [expr {$::cfg_margin_width/3}]
    set _py_in  [expr {$::cfg_margin_height/3}]
    set _py_out [expr {$::cfg_margin_height - $_py_in}]
    if {$cols ne ""} {
        catch { $t configure -width $cols -padx $_px_in -pady $_py_in }
        catch { pack $t -fill y -expand 1 -padx 0 -pady $_py_out }
    } else {
        catch { $t configure -width 0 -padx $_px_in -pady $_py_in }
        catch { pack $t -fill both -expand 1 \
            -padx [expr {$::cfg_margin_width - $_px_in}] -pady $_py_out }
    }
}

# --- editor frame -------------------------------------------------------------
frame .ed -bg $bg2

# writhdeck gère son propre copier/coller via le CLIPBOARD (tk_textCopy / ed-paste)
# et n'utilise jamais la sélection primaire X. Sans ceci, la sélection interne
# (surtout en mode "sticky") s'approprie en continu PRIMARY et gèle le clic-milieu
# de TOUT le système. -exportselection 0 (défaut pour tous les widgets Text :
# .ed.t, panes split .ed.pw.*, dialogues) découple la sélection interne de PRIMARY
# sans rien changer au copier/coller de l'app.
option add *Text.exportSelection 0
# Idem pour les Listbox (TOC épinglée, popup TOC, liste des polices...) : la TOC
# épinglée re-sélectionne son entrée à chaque déplacement du curseur, ce qui
# reprenait PRIMARY à chaque frappe (et réveillait les gestionnaires de
# presse-papiers type parcellite, qui relisent PRIMARY à chaque changement).
option add *Listbox.exportSelection 0

text .ed.t \
    -wrap word -font $font \
    -bg $bg -fg $fg \
    -insertbackground $fg \
    -selectbackground $bg_sel -selectforeground $fg \
    -blockcursor 0 \
    -insertwidth [expr {$::cfg_block_cursor_gui ? 0 : 2}] \
    -insertofftime [expr {$::cfg_block_cursor_gui ? 0 : ($::cfg_blink_cursor ? 300 : 0)}] \
    -borderwidth 0 -highlightthickness 0 \
    -undo 1

scrollbar .ed.sb -orient vertical -command {.ed.t yview} \
    -bg $bg_bar -troughcolor $bg

proc ed-yscroll {first last} {
    .ed.sb set $first $last
    catch { .ed.ln yview moveto $first }
    spell-highlight-update
    # The overlay block is placed by absolute coords, so it must follow scroll.
    if {$::cfg_block_cursor_gui} { cursor-schedule }
}
.ed.t configure -yscrollcommand ed-yscroll
after idle apply-line-spacing
# Font of the tags that change the glyph shape (heading/bold/italic). Tk tags
# with their own -font do not follow the widget's -font, so this must be
# re-run whenever family or size changes (Ctrl+/-, profile Apply).
proc ed-font-tags {} {
    foreach {tag style} {heading bold bold bold italic italic} {
        catch { .ed.t tag configure $tag -font [list $::cfg_font_family $::cfg_font_size $style] }
    }
}
.ed.t tag configure heading \
    -foreground $::cfg_color_heading
.ed.t tag configure comment \
    -foreground $::cfg_color_comment
.ed.t tag configure list \
    -foreground $::cfg_color_markup
.ed.t tag configure bold \
    -foreground $::cfg_color_markup
.ed.t tag configure italic \
    -foreground $::cfg_color_markup
ed-font-tags
.ed.t tag configure underline \
    -foreground $::cfg_color_markup \
    -underline 1
.ed.t tag configure strikethrough \
    -foreground $::cfg_color_comment \
    -overstrike 0
.ed.t tag configure marker \
    -foreground $::cfg_color_comment
.ed.t tag raise marker
.ed.t tag configure misspell \
    -underline 1 -underlinefg #ff4040
.ed.t tag raise misspell

frame .ed.bar -bg $bg_bar
label .ed.bar.left   -textvariable ::ed_bar_left \
    -bg $bg_bar -fg $fg_bar -font $font_sm -anchor w -padx 8 -pady $bar_pady
label .ed.bar.msg    -textvariable ::ed_msg \
    -bg $bg_bar -fg $fg_bar -font $font_sm -anchor center -width 10 -pady $bar_pady
label .ed.bar.center -textvariable ::ed_bar_center \
    -bg $bg_bar -fg $fg_bar -font $font_sm -anchor center -pady $bar_pady
label .ed.bar.right  -textvariable ::ed_bar_right \
    -bg $bg_bar -fg $fg_bar -font $font_sm -anchor e -padx 8 -pady $bar_pady
set _helpzone [status-zone-of help_bar]
if {$::cfg_help_bar ne "" && $_helpzone ne ""} {
    set _ha [expr {$_helpzone eq "right" ? "e" : ($_helpzone eq "center" ? "center" : "w")}]
    label .ed.bar.help -text $::cfg_help_bar \
        -bg $bg_bar -fg $fg_bar -font $font_sm -anchor $_ha -padx 8 -pady $bar_pady
    unset _ha
}
pack .ed.bar.left  -side left
if {[winfo exists .ed.bar.help] && [status-zone-of help_bar] eq "left"} {
    pack .ed.bar.help -side left
}
pack .ed.bar.right -side right
if {[winfo exists .ed.bar.help] && [status-zone-of help_bar] eq "right"} {
    pack .ed.bar.help -side right
}
pack .ed.bar.msg   -side right
if {[winfo exists .ed.bar.help] && [status-zone-of help_bar] eq "center"} {
    pack .ed.bar.help -fill x -expand 1
}
pack .ed.bar.center -fill x -expand 1
pack .ed.bar -side bottom -fill x
if {$::cfg_bar_height > 0} {
    .ed.bar configure -height $::cfg_bar_height
    pack propagate .ed.bar 0
}
if {!$::cfg_bar_show} { catch { pack forget .ed.bar } }
unset _helpzone
pack .ed.sb  -side right  -fill y
if {$::cfg_line_numbers} {
    text .ed.ln \
        -width 4 -font $font \
        -bg $bg_bar -fg $fg_dim \
        -selectbackground $bg_sel -selectforeground $fg_dim \
        -state disabled -borderwidth 0 \
        -padx 4 -pady $::cfg_margin_height \
        -highlightthickness 0 -wrap none \
        -cursor arrow
    pack .ed.ln -side left -fill y
}
ed-apply-main-width .ed.t
after idle cursor-setup

# --- search bar (hidden until Ctrl+F) ----------------------------------------
set ::search_term  ""
set ::search_count ""
set ::search_ed    ".ed.t"
set ::search_dir   1     ;# 1 = forward, -1 = backward
set ::toc_ed       ".ed.t"
set ::toc_panel_open 0

frame .ed.sf -bg $bg_bar
label .ed.sf.lbl -text " Find: " -bg $bg_bar -fg $fg_bar -font $font_sm
entry .ed.sf.e   -bg $bg -fg $fg -font $font_sm -insertbackground $fg \
    -relief flat -bd 1 -width 32 -highlightthickness 0
button .ed.sf.prev -text " <- " -bg $bg_bar -fg $fg_bar -font $font_sm \
    -relief flat -command search-prev -padx 2 -takefocus 0
button .ed.sf.next -text " -> " -bg $bg_bar -fg $fg_bar -font $font_sm \
    -relief flat -command search-next -padx 2 -takefocus 0
label .ed.sf.cnt -textvariable ::search_count \
    -bg $bg_bar -fg $fg_bar -font $font_sm -width 14 -anchor w
pack .ed.sf.lbl -side left
pack .ed.sf.e   -side left -padx 4
pack .ed.sf.prev -side left
pack .ed.sf.next -side left
pack .ed.sf.cnt -side left

frame .ed.sf.r -bg $bg_bar
label  .ed.sf.r.lbl -text " Replace: " -bg $bg_bar -fg $fg_bar -font $font_sm
entry  .ed.sf.r.e   -bg $bg -fg $fg -font $font_sm -insertbackground $fg \
    -relief flat -bd 1 -width 32 -highlightthickness 0
button .ed.sf.r.one -text " Replace " -bg $bg_bar -fg $fg_bar -font $font_sm \
    -relief flat -command replace-one -padx 2
button .ed.sf.r.all -text " All " -bg $bg_bar -fg $fg_bar -font $font_sm \
    -relief flat -command replace-all -padx 2
pack .ed.sf.r.lbl -side left
pack .ed.sf.r.e   -side left -padx 4
pack .ed.sf.r.one -side left
pack .ed.sf.r.all -side left

# --- editor status ------------------------------------------------------------
set ::wc_after_id ""
set ::gui_wc 0
set ::gui_cc 0
set ::gui_wc_line_cache  {}
set ::gui_wc_last_nlines 0
set ::ed_bar_left   ""
set ::ed_bar_center ""
set ::ed_bar_right  ""
set ::status_update_pending 0
set ::hl_after_id ""
set ::ln_last_count 0
set ::spell_hl_cache {}
set ::spell_word_cache {}

proc gui-status-state {} {
    set t [active-ed]
    set clk [clock format [clock seconds] -format "%H:%M"]
    if {$::timer_active} { timer-tick }
    if {$::timer_active || $::timer_last_tick != 0} {
        set timer_display $::timer_remaining
    } else {
        set timer_display [expr {$::cfg_timer_type eq "stopwatch" ? 0 : $::cfg_timer_duration * 60}]
    }
    if {[status-zone-of cursor_percent] ne "" || [status-zone-of cursor_chars] ne "" \
            || [status-zone-of cursor_words] ne ""} {
        set _ckey "$t $::ws_n $::filename"
        if {[cstat-due $_ckey]} {
            set _t0 [cstat-now]
            set _text_before [$t get 1.0 insert]
            set cursor_cc [string length $_text_before]
            set cursor_wc [regexp -all {\S+} $_text_before]
            cstat-store $_ckey $_t0 $cursor_cc $cursor_wc
        } else {
            lassign $::cstat_val cursor_cc cursor_wc
            cstat-schedule
        }
        set cursor_pct [expr {$::gui_wc > 0 ? round($cursor_wc * 100.0 / $::gui_wc) : 0}]
    } else {
        set cursor_cc 0; set cursor_wc 0; set cursor_pct 0
    }
    if {$::split_ws2_mode && $t eq ".ed.pw.r.t"} {
        if {$::ws_n == 1} {
            set fn [expr {$::ws2_scratchpad ? "** scratchpad **" : \
                         ($::ws2_filename eq "" ? "\[new\]" : [file tail $::ws2_filename])}]
            set _r_dirty $::ws2_dirty
        } else {
            set fn [expr {$::ws1_scratchpad ? "** scratchpad **" : \
                         ($::ws1_filename eq "" ? "\[new\]" : [file tail $::ws1_filename])}]
            set _r_dirty $::ws1_dirty
        }
        lassign [split [$t index insert] .] ln col
        set total [expr {[lindex [split [$t index end] .] 0] - 1}]
        set _r_ws [expr {$::ws_n == 1 ? 2 : 1}]
        return [dict create fn $fn dirty $_r_dirty sel 0 ln $ln total $total \
                    col [expr {$col+1}] words $::gui_wc chars $::gui_cc \
                    cursor_pct $cursor_pct cursor_cc $cursor_cc cursor_wc $cursor_wc \
                    clock $clk timer $timer_display ws $_r_ws]
    }
    set fn [expr {$::scratchpad ? "** scratchpad **" : \
                 ($::filename eq "" ? "\[new\]" : [file tail $::filename])}]
    lassign [split [$t index insert] .] ln col
    set total [expr {[lindex [split [$t index end] .] 0] - 1}]
    return [dict create fn $fn dirty $::dirty sel 0 ln $ln total $total \
                col [expr {$col+1}] words $::gui_wc chars $::gui_cc \
                cursor_pct $cursor_pct cursor_cc $cursor_cc cursor_wc $cursor_wc \
                clock $clk timer $timer_display ws $::ws_n readonly $::file_readonly]
}

# When the status bar is hidden (cfg_bar_show=0), temporarily show it while in
# modal command mode so the ESC menu remains visible, then hide it again on exit.
# Idempotent: pack/forget only happens on an actual state change (winfo manager
# guard), so it is safe to call on every status update.
proc cmd-mode-bar-sync {} {
    if {$::cfg_bar_show} return
    if {$::gui_cmd_mode} {
        if {[winfo manager .ed.bar] eq ""} {
            if {[catch {pack .ed.bar -side bottom -fill x -before .ed.sb}]} {
                catch { pack .ed.bar -side bottom -fill x }
            }
        }
    } else {
        catch { pack forget .ed.bar }
    }
}

proc gui-status-update {} {
    cmd-mode-bar-sync
    if {$::gui_cmd_mode} {
        set ::ed_bar_left ""
        set ::ed_bar_center "$::cfg_lbl_cmd_mode: exit mode  t/p: timer/pause  b: browser  q: quit  s: stats"
        if {[info procs analyse-dialog] ne ""} {
            append ::ed_bar_center "  w: words  a: analyse"
        }
        if {[info procs synonyms-dialog] ne ""} {
            append ::ed_bar_center "  y: synonyms"
        }
        if {[info procs profile-config-dialog] ne ""} {
            append ::ed_bar_center "  c: config"
        }
        set ::ed_bar_right ""
        return
    }
    set state [gui-status-state]
    set ::ed_bar_left   " [status-build $::cfg_status_left   $state]"
    set ::ed_bar_center [status-build $::cfg_status_center $state]
    set ::ed_bar_right  "[status-build $::cfg_status_right  $state] "
}

proc wc-flush {} {
    if {$::wc_after_id ne ""} { after cancel $::wc_after_id }
    set ::wc_after_id ""
    set t [active-ed]
    set nlines [expr {[lindex [split [$t index end] .] 0] - 1}]
    set ::gui_cc [expr {[$t count -chars 1.0 end] - 1}]
    if {$nlines != $::gui_wc_last_nlines || $::gui_wc_line_cache eq {}} {
        set text [$t get 1.0 end-1c]
        set ::gui_wc 0
        set ::gui_wc_line_cache {}
        set lnum 1
        foreach ln_text [split $text \n] {
            set wc [llength [regexp -all -inline {\S+} $ln_text]]
            dict set ::gui_wc_line_cache $lnum $wc
            incr ::gui_wc $wc
            incr lnum
        }
        set ::gui_wc_last_nlines $nlines
    } else {
        lassign [split [$t index insert] .] cy _
        set ln_text [$t get $cy.0 "$cy.0 lineend"]
        set new_wc [llength [regexp -all -inline {\S+} $ln_text]]
        set old_wc [expr {[dict exists $::gui_wc_line_cache $cy] \
                          ? [dict get $::gui_wc_line_cache $cy] : 0}]
        incr ::gui_wc [expr {$new_wc - $old_wc}]
        dict set ::gui_wc_line_cache $cy $new_wc
    }
    gui-status-update
}

proc ed-status {} {
    if {[status-zone-of words] ne "" || [status-zone-of chars] ne "" || [status-zone-of goal] ne "" \
            || [status-zone-of cursor_percent] ne ""} {
        if {$::wc_after_id ne ""} { after cancel $::wc_after_id }
        set ::wc_after_id [after 400 wc-flush]
    }
    if {$::toc_panel_open && [info procs toc-panel-select-near-cursor] ne ""} {
        toc-panel-select-near-cursor
    }
    cursor-update
    if {!$::status_update_pending} {
        set ::status_update_pending 1
        after idle {
            set ::status_update_pending 0
            gui-status-update
        }
    }
}

proc set-msg {text} {
    if {$::msg_after_id ne ""} { after cancel $::msg_after_id }
    set ::msg $text
    set ::ed_msg $text
    set ::msg_after_id [after 2000 {
        set ::msg_after_id ""
        set ::msg ""
        set ::ed_msg ""
        ed-status
    }]
}

proc clock-tick {} {
    catch { gui-status-update }
    after 30000 clock-tick
}
if {[status-zone-of clock] ne ""} { clock-tick }

# --- block cursor (terminal-style overlay) ------------------------------------
# A single label widget (.ed.t.cur) overlaid on the insert position renders the
# character under the cursor in inverted colours. It is:
#   - sized to exactly one cell wide  -> never widens on a tab, never stretches
#     to the window edge at a wrapped line end (both happen with a Text tag or
#     the native -blockcursor);
#   - aligned to the glyph box (bbox)  -> sits on the text line instead of
#     filling the inter-line spacing, so it does not float half a line high when
#     line spacing is large.
# Placed synchronously for responsiveness, and re-placed at idle / on scroll so
# the coordinates are read after Tk settles any auto-scroll.
set ::cursor_blink_id         ""
set ::cursor_blink_visible    1
set ::cursor_overlay_after_id ""
set ::cursor_click_time  0
set ::cursor_click_pos   ""
set ::cursor_click_count 0

proc cursor-cell-width {} {
    return [font measure [.ed.t cget -font] "0"]
}

# Two earlier approaches tried to keep clicks OFF the overlay (forward the
# event to .ed.t; hide on <Enter>; pre-emptively hide whenever the live
# pointer position matched the cell) - all three are races against Tk/X event
# ordering (observed as "sometimes need several clicks", and, for the
# pointer-position variant, the cursor going invisible whenever the mouse
# happened to sit still on it with nothing left to redraw it). None of that
# is needed: the overlay's position is *by definition* wherever `insert`
# currently is, so a click landing on it can be handled directly, with no
# coordinate math and no dependency on which window X delivered the event to.
#
# `cursor-click-count-update` does its own double/triple-click counting
# (`::cursor_click_time`/`_pos`/`_count`, mirroring what Tk's Text bindings do
# internally but independent of Tk's own *per-window* counter, which is what
# broke when the click landed on a different window than the previous one).
# It is called from BOTH a real click on .ed.t (`<ButtonRelease-1>` below)
# and a click on the overlay (`cursor-overlay-click`), so the two contribute
# to one continuous count: the overlay only ever occupies the exact cell the
# *previous* click just moved `insert` to, so the realistic sequence for an
# actual double-click is "click 1 real on .ed.t, click 2 lands on the
# overlay" - if only overlay clicks incremented the counter, that first real
# click would never count as click #1 and word-select would need three
# clicks instead of two (off-by-one, caught by an isolated Xvfb/send test:
# double-click landed on the overlay selected nothing, triple selected a
# word instead of a line).
proc cursor-click-count-update {pos} {
    set now [clock milliseconds]
    if {$::cursor_click_pos ne "" && [.ed.t compare $pos == $::cursor_click_pos] \
            && ($now - $::cursor_click_time) < 500} {
        incr ::cursor_click_count
        if {$::cursor_click_count > 3} { set ::cursor_click_count 1 }
    } else {
        set ::cursor_click_count 1
    }
    set ::cursor_click_time $now
    set ::cursor_click_pos  $pos
    return $::cursor_click_count
}

# Selection is only ever applied here (for a click landing on the overlay) -
# a real click on .ed.t keeps using Tk's own native single/double/triple-click
# handling untouched; cursor-click-count-update is just fed from both places
# so the shared counter reflects the whole sequence either way.
proc cursor-overlay-click {} {
    set pos [.ed.t index insert]
    set count [cursor-click-count-update $pos]
    focus .ed.t
    switch -- $count {
        1 {
            .ed.t mark set insert $pos
            .ed.t tag remove sel 1.0 end
        }
        2 {
            .ed.t tag remove sel 1.0 end
            .ed.t tag add sel "$pos wordstart" "$pos wordend"
            .ed.t mark set insert "$pos wordstart"
        }
        default {
            .ed.t tag remove sel 1.0 end
            .ed.t tag add sel "$pos linestart" "$pos lineend +1c"
            .ed.t mark set insert "$pos linestart"
        }
    }
    ed-status
}

proc cursor-place {} {
    if {!$::cfg_block_cursor_gui} return
    set pos [.ed.t index insert]
    set bb  [.ed.t bbox $pos]
    if {[llength $bb] != 4} {
        if {[winfo exists .ed.t.cur]} { place forget .ed.t.cur }
        return
    }
    lassign $bb x y w h
    set ch [.ed.t get $pos]
    # Tab / end-of-line / empty have no glyph (or span a whole tab stop / stretch
    # to the window edge): draw a fixed one-cell block instead. A normal char
    # (including plain space) keeps its own glyph width so the block matches it
    # (essential with a proportional font, where one fixed width would not line up).
    if {$ch eq "" || $ch eq "\t" || $ch eq "\n" || $ch eq "\r"} {
        set ch " "
        set w [cursor-cell-width]
    } else {
        # At a soft-wrap point the bbox of the character (typically the space
        # the line breaks on) stretches to the right margin: clamp the block
        # to the glyph's own width.
        set gw [font measure [.ed.t cget -font] $ch]
        if {$gw <= 0} { set gw [cursor-cell-width] }
        if {$w > $gw} { set w $gw }
    }
    # bbox is relative to the widget window (includes the internal padding), but
    # a child placed with -bordermode ignore is positioned from the outer corner
    # too, so the coordinates line up directly. (With the default bordermode the
    # padding would be added twice, shifting the block down/right by padx/pady -
    # pady is about half a line, which looked like a half-line vertical offset.)
    if {![winfo exists .ed.t.cur]} {
        label .ed.t.cur -bd 0 -padx 0 -pady 0 -highlightthickness 0 \
            -takefocus 0 -anchor w
        bind .ed.t.cur <Button-1> { cursor-overlay-click; break }
    }
    .ed.t.cur configure -font [.ed.t cget -font] -bg $::fg -fg $::bg -text $ch
    place .ed.t.cur -in .ed.t -bordermode ignore \
        -x $x -y $y -width $w -height $h
    raise .ed.t.cur
}

# Coalesced idle re-placement: bbox is authoritative only after Tk has applied
# any auto-scroll triggered by the cursor move (which happens at idle).
proc cursor-schedule {} {
    if {$::cursor_overlay_after_id ne ""} { after cancel $::cursor_overlay_after_id }
    set ::cursor_overlay_after_id [after idle {
        set ::cursor_overlay_after_id ""
        catch { cursor-place }
    }]
}

proc cursor-hide {} {
    if {$::cursor_overlay_after_id ne ""} {
        after cancel $::cursor_overlay_after_id; set ::cursor_overlay_after_id ""
    }
    if {[winfo exists .ed.t.cur]} { place forget .ed.t.cur }
}

proc cursor-update {} {
    if {!$::cfg_block_cursor_gui} return
    if {$::cursor_blink_id ne ""} { after cancel $::cursor_blink_id; set ::cursor_blink_id "" }
    set ::cursor_blink_visible 1
    catch { cursor-place }
    cursor-schedule
    if {$::cfg_blink_cursor} { set ::cursor_blink_id [after 600 cursor-blink-tick] }
}

proc cursor-blink-tick {} {
    set ::cursor_blink_id ""
    if {!$::cfg_block_cursor_gui || !$::cfg_blink_cursor} return
    set ::cursor_blink_visible [expr {!$::cursor_blink_visible}]
    catch {
        if {$::cursor_blink_visible} {
            cursor-place
        } elseif {[winfo exists .ed.t.cur]} {
            place forget .ed.t.cur
        }
    }
    set ::cursor_blink_id [after 500 cursor-blink-tick]
}

proc cursor-setup {} {
    if {$::cursor_blink_id ne ""} { after cancel $::cursor_blink_id; set ::cursor_blink_id "" }
    catch {
        if {$::cfg_block_cursor_gui} {
            .ed.t configure -blockcursor 0 -insertwidth 0 -insertofftime 0
            cursor-update
        } else {
            cursor-hide
            .ed.t configure -blockcursor 0 -insertwidth 2 \
                -insertbackground $::fg \
                -insertofftime [expr {$::cfg_blink_cursor ? 300 : 0}]
        }
    }
}

bind .ed.t <KeyRelease>    { ed-status }
bind .ed.t <ButtonRelease> {
    ed-status
    # Feeds cursor-overlay-click's double/triple-click counter: a real click
    # lands here (the overlay only ever covers the single cell the cursor is
    # already at), so it must count towards the same sequence - otherwise the
    # *next* click, which typically lands on the overlay, would wrongly be
    # counted as click #1 of a new sequence instead of #2 of this one. Must
    # be %b == 1 and appended to *this* <ButtonRelease> binding rather than a
    # separate <ButtonRelease-1> one: Tk fires only the single most specific
    # matching pattern per tag/event, so a distinct <ButtonRelease-1> binding
    # would have silently pre-empted this <ButtonRelease> one (which is what
    # calls ed-status / shows the block cursor) for every button-1 release -
    # observed as the block cursor never appearing on click, only on
    # keyboard movement (<KeyRelease> is a separate tag, unaffected).
    if {%b == 1} { cursor-click-count-update [.ed.t index insert] }
}
bind .ed.t <<Modified>> {
    if {[.ed.t edit modified]} { set ::dirty 1; .ed.t edit modified false }
    ed-status
    if {$::hl_after_id ne ""} { after cancel $::hl_after_id }
    set ::hl_after_id [after 300 {
        set ::hl_after_id ""
        highlight-headings
        spell-highlight-update
        ln-update
    }]
}

proc ln-update {} {
    if {![winfo exists .ed.ln]} return
    set last [lindex [split [.ed.t index end] .] 0]
    if {$last != $::ln_last_count} {
        set ::ln_last_count $last
        set digits [string length [expr {$last - 1}]]
        .ed.ln configure -state normal -width [expr {$digits + 1}]
        .ed.ln delete 1.0 end
        set fmt "%${digits}d\n"
        for {set i 1} {$i < $last} {incr i} {
            .ed.ln insert end [format $fmt $i]
        }
        .ed.ln configure -state disabled
    }
    catch { .ed.ln yview moveto [lindex [.ed.t yview] 0] }
}

proc ln-toggle {} {
    if {[winfo exists .ed.ln]} {
        destroy .ed.ln
        set ::cfg_line_numbers 0
        set ::ln_last_count 0
    set ::gui_wc_line_cache {}
    set ::gui_wc_last_nlines 0
    } else {
        set bg_bar [.ed.bar cget -bg]
        set fg_dim [lindex [.ed.bar.left cget -fg] 0]
        text .ed.ln \
            -width 4 -font [.ed.t cget -font] \
            -bg $bg_bar -fg $fg_dim \
            -state disabled -borderwidth 0 \
            -padx 4 -pady [.ed.t cget -pady] \
            -highlightthickness 0 -wrap none \
            -cursor arrow
        if {$::split_mode} {
            # in split mode, defer line numbers until split is closed
        } else {
            pack .ed.ln -side left -fill y -before .ed.t
        }
        set ::cfg_line_numbers 1
        ln-update
    }
}

# --- file I/O -----------------------------------------------------------------
proc ed-update-title {} {
    if {$::split_ws2_mode && [focus] eq ".ed.pw.r.t"} {
        set eff_ws [expr {$::ws_n == 1 ? 2 : 1}]
        if {$::ws_n == 1} { set eff_sp $::ws2_scratchpad; set eff_fn $::ws2_filename
        } else             { set eff_sp $::ws1_scratchpad; set eff_fn $::ws1_filename }
        set ws " \[$eff_ws\]"
        if {$eff_sp} {
            wm title . "Writhdeck - ** scratchpad **$ws"
        } elseif {$eff_fn ne ""} {
            wm title . "Writhdeck - [file tail $eff_fn]$ws"
        } else {
            wm title . "Writhdeck$ws"
        }
        return
    }
    set ws [expr {$::ws_dual_mode ? " \[$::ws_n\]" : ""}]
    if {$::scratchpad} {
        wm title . "Writhdeck - ** scratchpad **$ws"
    } elseif {$::filename ne ""} {
        wm title . "Writhdeck - [file tail $::filename]$ws"
    } else {
        wm title . "Writhdeck$ws"
    }
}

proc load-file {path} {
    set ::filename $path
    set ::file_readonly [expr {[file exists $path] && ![file writable $path]}]
    ed-update-title
    .ed.t configure -undo 0

    .ed.t delete 1.0 end
    if {[file exists $path] && [file size $path] > 0} {
        set fh [open $path r]
        chan configure $fh -encoding utf-8
        .ed.t insert 1.0 [read $fh]
        close $fh
}

    .ed.t edit reset
    .ed.t edit modified false
    if {!$::split_ws2_mode} { catch { .ed.pw.r.t edit reset; .ed.pw.r.t edit modified false } }

    .ed.t configure -undo 1
    .ed.t edit separator

    set ::dirty 0
    set ::ln_last_count 0
    set ::gui_wc_line_cache {}
    set ::gui_wc_last_nlines 0
    set ::file_mtime_known [expr {[file exists $path] ? [file mtime $path] : 0}]
    if {$::watch_after_id ne ""} { after cancel $::watch_after_id }
    set ::watch_after_id [after 2000 watch-file]
    set ::spell_hl_cache {}
    highlight-headings
    spell-highlight-update
    lassign [cursor-get $path] cy cx
    if {[dict exists $::session_headings $path]} {
        set hs [toc-collect]
        set hidx [dict get $::session_headings $path]
        if {$hidx < [llength $hs]} {
            set cy [lindex [lindex $hs $hidx] 0]; set cx 0
        }
    }
    .ed.t mark set insert ${cy}.${cx}
    .ed.t see insert
    catch { .ed.pw.l.t mark set insert ${cy}.${cx}; .ed.pw.l.t see insert }
    ed-status
    if {[status-zone-of words] ne "" || [status-zone-of chars] ne "" || [status-zone-of goal] ne "" \
            || [status-zone-of cursor_percent] ne ""} { wc-flush }
    ln-update
}

proc save-file {} {
    if {$::filename eq ""} { if {$::scratchpad} { save-as }; return }
    if {$::file_readonly} {
        if {[confirm-dialog [format [t ed_save_readonly] [file tail $::filename]]] eq "yes"} { save-as }
        return
    }
    if {[catch {set fh [open $::filename w]} err]} {
        set ::file_readonly 1
        ed-status
        if {[confirm-dialog [format [t ed_save_readonly] [file tail $::filename]]] eq "yes"} { save-as }
        return
    }
    chan configure $fh -encoding utf-8
    puts -nonewline $fh [.ed.t get 1.0 {end - 1 chars}]
    close $fh
    set ::dirty 0
    .ed.t edit modified false
    set ::file_mtime_known [file mtime $::filename]
    lassign [split [[primary-ed] index insert] .] cy cx
    cursor-put $::filename $cy $cx
    daily-update [llength [regexp -all -inline {\S+} [[primary-ed] get 1.0 end-1c]]]
    set-msg [t ed_saved]
}

proc save-as {} {
    set dir [expr {$::filename ne "" ? [file dirname $::filename] : $::DOCS_DIR_DEFAULT}]
    set name [input-dialog "Save as" "Save as:"]
    set name [string trim $name]
    if {$name eq ""} return
    if {[file extension $name] eq ""} { append name $::FILE_EXT }
    set new_path [file join $dir $name]
    if {[file exists $new_path] && $new_path ne $::filename} {
        if {[confirm-dialog "\"$name\" already exists. Overwrite?"] ne "yes"} return
    }
    set ::filename $new_path
    set ::scratchpad 0
    set ::file_readonly 0
    ed-update-title
    save-file
}

# Pack the search/replace frame just above the status bar. When the status bar
# is hidden (cfg_bar_show=0) .ed.bar is not managed, so anchor on .ed.sb instead.
proc search-bar-pack {} {
    if {[winfo exists .ed.pw] && [winfo manager .ed.bar] eq ""} {
        # split view without status bar: the panes would squeeze it out
        pack .ed.sf -before .ed.pw -side bottom -fill x
    } elseif {[winfo manager .ed.bar] ne ""} {
        pack .ed.sf -before .ed.bar -side bottom -fill x
    } elseif {[winfo manager .ed.sb] ne ""} {
        pack .ed.sf -before .ed.sb -side bottom -fill x
    } else {
        pack .ed.sf -side bottom -fill x
    }
}

# Text widget the search bar works on: the pane holding the focus, else the last
# one searched if it still exists (the split may have been closed meanwhile).
# The WS2 right pane is a separate document, so never assume .ed.t.
proc search-target {} {
    set panes [expr {$::split_mode ? {.ed.pw.l.t .ed.pw.r.t} : ".ed.t"}]
    set f [focus]
    if {$f in $panes} {
        set new $f
    } elseif {$::search_ed in $panes} {
        set new $::search_ed
    } else {
        set new [active-ed]
    }
    if {$new ne $::search_ed && $::split_ws2_mode} {
        catch { $::search_ed tag remove found 1.0 end }
    }
    set ::search_ed $new
}

proc search-open {} {
    search-target
    set ::search_dir 1
    if {![winfo ismapped .ed.sf]} {
        search-bar-pack
    }
    catch { pack forget .ed.sf.r }
    .ed.sf.e delete 0 end
    if {$::search_term ne ""} { .ed.sf.e insert 0 $::search_term }
    .ed.sf.e selection range 0 end
    focus .ed.sf.e
}

proc replace-open {} {
    search-target
    set ::search_dir 1
    if {![winfo ismapped .ed.sf]} {
        search-bar-pack
    }
    pack .ed.sf.r -fill x
    .ed.sf.e delete 0 end
    if {$::search_term ne ""} { .ed.sf.e insert 0 $::search_term }
    .ed.sf.e selection range 0 end
    focus .ed.sf.e
}

proc replace-one {} {
    if {$::search_term eq ""} return
    set t [search-target]
    set repl [.ed.sf.r.e get]
    set slen [string length $::search_term]
    set pos [$t search -nocase -exact -- $::search_term [$t index insert] end]
    if {$pos eq ""} { set pos [$t search -nocase -exact -- $::search_term 1.0 end] }
    if {$pos ne ""} {
        $t delete $pos "$pos + ${slen} chars"
        $t insert $pos $repl
        $t mark set insert "$pos + [string length $repl] chars"
        $t see insert
        set ::search_dir 1   ;# never land back inside the replacement
        search-update
    }
}

proc replace-all {} {
    if {$::search_term eq ""} return
    set t [search-target]
    set repl [.ed.sf.r.e get]
    set count 0; set pos 1.0
    while 1 {
        set pos [$t search -nocase -exact -count len -- $::search_term $pos end]
        if {$pos eq ""} break
        $t delete $pos "$pos + $len chars"
        $t insert $pos $repl
        set pos "$pos + [string length $repl] chars"
        incr count
    }
    set-msg "replaced $count occurrence[expr {$count!=1?{s}:{}}]"
    search-update
}

proc search-close {} {
    .ed.t tag remove found 1.0 end
    catch { .ed.pw.r.t tag remove found 1.0 end }
    catch { pack forget .ed.sf }
    if {[catch { focus $::search_ed }]} { focus [active-ed] }
    set ::search_count ""
}

proc search-update {} {
    set t [search-target]
    set term [.ed.sf.e get]
    $t tag remove found 1.0 end
    set ::search_count ""
    if {$term eq ""} return
    set ::search_term $term
    set count 0; set pos 1.0; set len 1
    set cap 500
    while {$count < $cap} {
        set pos [$t search -nocase -forwards -count len -- $term $pos end]
        if {$pos eq ""} break
        $t tag add found $pos "$pos + $len chars"
        incr count; set pos "$pos + $len chars"
    }
    $t tag configure found -background "#5a3a00" -foreground "#ffdd88"
    set capped [expr {$count >= $cap}]
    set plural [expr {$count != 1 ? "s" : ""}]
    set ::search_count " $count match${plural}[expr {$capped ? {+} : {}}]"
    if {$::search_dir < 0} {
        # "+ 1 chars": keep a match starting at the cursor, so that the
        # KeyRelease events following a backward step do not move it again
        set pos [$t search -nocase -backwards -- $term "[$t index insert] + 1 chars" 1.0]
        if {$pos eq ""} { set pos [$t search -nocase -backwards -- $term end 1.0] }
    } else {
        set pos [$t search -nocase -forwards -- $term [$t index insert] end]
        if {$pos eq ""} { set pos [$t search -nocase -forwards -- $term 1.0 end] }
    }
    if {$pos ne ""} { $t mark set insert $pos; $t see insert }
}

proc search-goto {pos} {
    if {$pos eq ""} return
    $::search_ed mark set insert $pos
    $::search_ed see insert
    ed-status
}

proc search-next {} {
    set ::search_dir 1
    if {$::search_term eq ""} return
    set t [search-target]
    set pos [$t search -nocase -forwards -- $::search_term "[$t index insert] + 1 chars" end]
    if {$pos eq ""} { set pos [$t search -nocase -forwards -- $::search_term 1.0 end] }
    search-goto $pos
}

proc search-prev {} {
    set ::search_dir -1
    if {$::search_term eq ""} return
    set t [search-target]
    set pos [$t search -nocase -backwards -- $::search_term [$t index insert] 1.0]
    if {$pos eq ""} { set pos [$t search -nocase -backwards -- $::search_term end 1.0] }
    search-goto $pos
}

# Backward-search key pressed in the text: open the bar if needed, then step back
proc search-back {} {
    if {![winfo ismapped .ed.sf]} { search-open }
    search-prev
}

# Shift+Return: one step back, without changing the direction of Return
proc search-prev-once {} {
    set dir $::search_dir
    search-prev
    set ::search_dir $dir
}

# Return in the search field follows the current direction
proc search-again {} {
    if {$::search_dir < 0} { search-prev } else { search-next }
}

proc close-editor {{force_browser 0}} {
    if {$::dirty} {
        set _label [expr {$::scratchpad ? "scratchpad" : [file tail $::filename]}]
        set r [yesnocancel-dialog [t ed_save_before $_label]]
        if {$r eq "cancel"} return
        if {$r eq "yes"}    { save-file; if {$::dirty} return }
    }
    # without a browser to return to, closing quits: check the other workspace
    if {!$::cfg_browser && !$force_browser && ![ws-check-inactive-dirty]} return
    if {$::filename ne ""} {
        daily-update [llength [regexp -all -inline {\S+} [[primary-ed] get 1.0 end-1c]]]
        lassign [split [[primary-ed] index insert] .] cy cx
        cursor-put $::filename $cy $cx
    }
    set ::session_file ""
    if {$::watch_after_id ne ""} { after cancel $::watch_after_id; set ::watch_after_id "" }
    autosave-stop
    if {[info procs split-close] ne ""} { split-close }
    if {$::ws_n == 2} {
        set ::ws2_filename   $::filename
        set ::ws2_scratchpad $::scratchpad
        set ::ws2_dirty      $::dirty
        set ::ws2_content    [.ed.t get 1.0 end-1c]
        set ::ws2_cursor     [.ed.t index insert]
    }
    set ::filename      ""
    set ::scratchpad    0
    set ::file_readonly 0
    set ::file_mtime_known 0
    set ::dirty     0
    set ::msg       ""
    set ::ed_msg    ""
    wm title . "Writhdeck"
    .ed.t delete 1.0 end
    search-close
    if {$::cfg_browser || $force_browser} { show-browser } else { exit }
}

proc apply-theme {} {
    lassign [theme-colors] bg fg bg_bar fg_bar bg_sel c_heading c_comment c_markup bg2
    set ::bg $bg; set ::fg $fg; set ::bg_bar $bg_bar
    set ::fg_bar $fg_bar; set ::bg_sel $bg_sel; set ::bg2 $bg2
    # browser
    foreach w {.br .br.mid} { catch { $w configure -bg $bg } }
    foreach w {.br.title .br.bar.help .br.bar.cnt} {
        catch { $w configure -bg $bg_bar -fg $fg_bar }
    }
    catch { .br.title configure -bg $bg -fg $fg }
    catch { .br.bar configure -bg $bg_bar }
    catch { .br.bar.help tag configure link_hover -background $c_comment }
    catch { .br.mid.lst configure -bg $bg -fg $fg }
    set header_font [list [lindex $::font 0] [lindex $::font 1] bold]
    catch { .br.mid.lst tag configure header -foreground $c_comment -font $header_font }
    catch { .br.mid.lst tag configure file -foreground $fg }
    catch { .br.mid.lst tag configure selected -background $bg_sel -foreground $fg }
    catch { .br.mid.sb configure -bg $bg_bar -troughcolor $bg }
    # editor
    catch { .ed configure -bg $bg2 }
    catch { .ed.t configure -bg $bg -fg $fg \
                -insertbackground $fg -selectbackground $bg_sel -selectforeground $fg \
                -blockcursor 0 \
                -insertwidth [expr {$::cfg_block_cursor_gui ? 0 : 2}] \
                -insertofftime [expr {$::cfg_block_cursor_gui ? 0 : ($::cfg_blink_cursor ? 300 : 0)}] }
    catch { cursor-setup }
    catch { .ed.t tag configure heading       -foreground $c_heading }
    catch { .ed.t tag configure comment       -foreground $c_comment }
    catch { .ed.t tag configure list          -foreground $c_markup }
    catch { .ed.t tag configure bold          -foreground $c_markup }
    catch { .ed.t tag configure italic        -foreground $c_markup }
    catch { .ed.t tag configure underline     -foreground $c_markup }
    catch { .ed.t tag configure strikethrough -foreground $c_comment }
    catch { .ed.t tag configure marker        -foreground $c_comment }
    catch { .ed.sb configure -bg $bg_bar -troughcolor $bg }
    catch { .ed.bar configure -bg $bg_bar }
    foreach w {.ed.bar.left .ed.bar.center .ed.bar.right .ed.bar.msg .ed.bar.help} {
        catch { $w configure -bg $bg_bar -fg $fg_bar }
    }
    catch { .ed.ln configure -bg $bg_bar -fg $fg_bar }
    # search bar
    catch { .ed.sf configure -bg $bg_bar }
    catch { .ed.sf.lbl configure -bg $bg_bar -fg $fg_bar }
    catch { .ed.sf.e configure -bg $bg -fg $fg -insertbackground $fg }
    catch { .ed.sf.cnt configure -bg $bg_bar -fg $fg_bar }
    catch { .ed.sf.prev configure -bg $bg_bar -fg $fg_bar }
    catch { .ed.sf.next configure -bg $bg_bar -fg $fg_bar }
    catch { .ed.sf.r configure -bg $bg_bar }
    catch { .ed.sf.r.lbl configure -bg $bg_bar -fg $fg_bar }
    catch { .ed.sf.r.e configure -bg $bg -fg $fg -insertbackground $fg }
    catch { .ed.sf.r.one configure -bg $bg_bar -fg $fg_bar }
    catch { .ed.sf.r.all configure -bg $bg_bar -fg $fg_bar }
    # split-view peers
    catch { .ed.pw configure -bg $bg_bar }
    foreach side {l r} {
        catch { .ed.pw.$side configure -bg $bg2 }
        catch { .ed.pw.${side}.t configure -bg $bg -fg $fg \
                    -insertbackground $fg -selectbackground $bg_sel -selectforeground $fg \
                    -highlightbackground $bg -highlightcolor $fg }
        catch { .ed.pw.${side}.sb configure -bg $bg_bar -troughcolor $bg }
        catch { .ed.pw.${side}.t tag configure focus_dim -foreground $c_comment }
    }
    catch { .ed.t tag configure focus_dim -foreground $c_comment }
    if {[info procs toc-panel-theme] ne ""} { toc-panel-theme }
}

# Path to write an unnamed (or read-only) document to; "" = cancelled
proc ask-save-path {dir} {
    set name [string trim [input-dialog "Save as" "Save as:"]]
    if {$name eq ""} { return "" }
    if {[file extension $name] eq ""} { append name $::FILE_EXT }
    set path [file join $dir $name]
    if {[file exists $path] && [confirm-dialog "\"$name\" already exists. Overwrite?"] ne "yes"} { return "" }
    return $path
}

proc ws-check-inactive-dirty {} {
    if {!$::ws_dual_mode} { return 1 }
    # in split view the other workspace lives in the right pane widget
    if {$::split_ws2_mode} { split-ws2-save-state }
    if {$::ws_n == 1} {
        set iws 2;  set ifn $::ws2_filename;  set isp $::ws2_scratchpad
        set idirty $::ws2_dirty;  set icontent $::ws2_content
    } else {
        set iws 1;  set ifn $::ws1_filename;  set isp $::ws1_scratchpad
        set idirty $::ws1_dirty;  set icontent $::ws1_content
    }
    if {!$idirty || ($ifn eq "" && !$isp)} { return 1 }
    set _lbl [expr {$isp ? "scratchpad \[$iws\]" : "[file tail $ifn] \[$iws\]"}]
    set r [yesnocancel-dialog [t ed_save_before $_lbl]]
    if {$r eq "cancel"} { return 0 }
    if {$r eq "yes"} {
        set path $ifn
        if {$path eq "" || ([file exists $path] && ![file writable $path])} {
            set path [ask-save-path [expr {$ifn ne "" ? [file dirname $ifn] : $::DOCS_DIR_DEFAULT}]]
            if {$path eq ""} { return 0 }
        }
        if {[catch {
            set fh [open $path w];  chan configure $fh -encoding utf-8
            puts -nonewline $fh $icontent;  close $fh
        } err]} { set-msg $err; return 0 }
        set ::ws${iws}_dirty 0
        set ::ws${iws}_filename $path
        set ::ws${iws}_scratchpad 0
    }
    return 1
}

proc quit-app {} {
    if {$::dirty && ($::filename ne "" || $::scratchpad)} {
        set _label [expr {$::scratchpad ? "scratchpad" : [file tail $::filename]}]
        set r [yesnocancel-dialog [t ed_save_before $_label]]
        if {$r eq "cancel"} return
        if {$r eq "yes"} { save-file; if {$::dirty} return }
    }
    if {![ws-check-inactive-dirty]} return
    if {$::filename ne ""} {
        daily-update [llength [regexp -all -inline {\S+} [[primary-ed] get 1.0 end-1c]]]
        lassign [split [[primary-ed] index insert] .] cy cx
        cursor-put $::filename $cy $cx
    }
    exit
}

wm protocol . WM_DELETE_WINDOW quit-app

# --- editor bindings ----------------------------------------------------------

proc ed-paste {} {
    # On X11, Tk's default <<Paste>> does not replace the selection.
    # We delete it manually so paste behaves consistently across platforms.
    set t [active-ed]
    if {![catch {::tk::GetSelection $t CLIPBOARD} clip]} {
        $t configure -autoseparators 0
        $t edit separator
        catch { $t delete sel.first sel.last }
        $t insert insert $clip
        $t edit separator
        $t configure -autoseparators 1
    }
}

bind .ed.t <$::cfg_key_save>    { save-file;         break }
bind .ed.t <$::cfg_key_save_as> { save-as;           break }
bind .ed.t <$::cfg_key_close>   { close-editor;      break }
bind .ed.t <$::cfg_key_copy>         { tk_textCopy %W;    break }
bind .ed.t <$::cfg_key_cut>         { tk_textCut  %W;    break }
bind .ed.t <$::cfg_key_paste>        { ed-paste;          break }
bind .ed.t <$::cfg_key_select_all>  { .ed.t tag add sel 1.0 end; break }
bind .ed.t <$::cfg_key_dark_toggle> { toggle-dark-mode;  break }
bind .br.mid.lst <$::cfg_key_dark_toggle> { toggle-dark-mode }

bind .ed.t <$::cfg_key_sticky_sel> { break }
bind .ed.t <Tab>                { .ed.t insert insert "\t"; break }
bind .ed.t <$::cfg_key_goto>       { goto-dialog;    break }
bind .ed.t <$::cfg_key_help>       { help-dialog;    break }
bind .ed.t <$::cfg_key_redo>        { catch {.ed.t edit redo}; ed-status; break }
bind .ed.t <$::cfg_key_typewriter>  { typewriter-toggle; break }
bind .ed.t <KeyRelease>            {+ if {$::typewriter_mode} { typewriter-tick .ed.t } }
bind .ed.t <ButtonRelease>         {+ if {$::typewriter_mode} { typewriter-tick .ed.t } }
foreach _k {Left Right Up Down BackSpace Delete} {
    bind .ed.t <$_k> "if {\$::typewriter_mode && \$::cfg_hemingway_mode} break"
}
bind .ed.t <$::cfg_key_undo> "if {\$::typewriter_mode && \$::cfg_hemingway_mode} break"
bind .ed.t <$::cfg_key_replace> { replace-open;      break }
bind .ed.t <$::cfg_key_find>    { search-open;       break }
bind .ed.t <$::cfg_key_find_prev> { search-back;     break }
bind .ed.t <$::cfg_key_open>    { open-file-dialog;  break }

bind .ed.sf.e <KeyRelease>   { search-update }
bind .ed.sf.e <Return>       { search-again }
bind .ed.sf.e <Shift-Return> { search-prev-once }
bind .ed.sf.e <Escape>       { search-close }
bind .ed.sf.e <$::cfg_key_find>      { search-next; break }
bind .ed.sf.e <$::cfg_key_find_prev> { search-prev; break }
bind .ed.sf.e <Tab>          { focus .ed.sf.r.e; break }

bind .ed.sf.r.e <Return>        { replace-one }
bind .ed.sf.r.e <Control-Return> { replace-all }
bind .ed.sf.r.e <Escape>        { search-close }
bind .ed.sf.r.e <Tab>           { focus .ed.sf.e; break }
bind .br.mid.lst <h>                  { help-dialog }
bind .br.mid.lst <$::cfg_key_help>   { help-dialog }

# Before another file replaces the right (WS2) or main document: offer to save
# it. 0 = keep the current document.
proc open-may-discard {ws2} {
    if {$ws2} {
        set other [expr {$::ws_n == 1 ? 2 : 1}]
        set dirty [set ::ws${other}_dirty]
        set fn    [set ::ws${other}_filename]
    } else {
        set dirty [expr {[winfo ismapped .ed] && $::dirty && ($::filename ne "" || $::scratchpad)}]
        set fn    $::filename
    }
    if {!$dirty} { return 1 }
    set r [yesnocancel-dialog [t ed_save_before [expr {$fn ne "" ? [file tail $fn] : "scratchpad"}]]]
    if {$r eq "cancel"} { return 0 }
    if {$r eq "no"} { return 1 }
    if {$ws2} {
        split-ws2-save
        return [expr {![set ::ws${other}_dirty]}]
    }
    save-file
    return [expr {!$::dirty}]
}

proc open-file-dialog {{initialdir ""}} {
    if {$::split_ws2_mode && [focus] eq ".ed.pw.r.t"} {
        set dir [expr {$::ws2_filename ne "" ? [file dirname $::ws2_filename] : $::DOCS_DIR_DEFAULT}]
        set path [tk_getOpenFile -initialdir $dir \
            -filetypes {{"Text files" {.txt}} {"All files" *}}]
        if {$path ne "" && [open-may-discard 1]} { split-ws2-load-file $path }
        return
    }
    if {$initialdir eq ""} {
        set initialdir [expr {$::filename ne "" ? [file dirname $::filename] : $::DOCS_DIR_DEFAULT}]
    }
    set path [tk_getOpenFile \
        -initialdir $initialdir \
        -filetypes {{"Text files" {.txt}} {"All files" *}}]
    if {$path ne "" && [open-may-discard 0]} { show-editor $path }
}

bind .br.mid.lst <Control-o> {
    set _e [br-selected]
    open-file-dialog [expr {[llength $_e] ? [lindex $_e 1] : $::DOCS_DIR_DEFAULT}]
}

proc toggle-fullscreen {} {
    set ::fullscreen [expr {!$::fullscreen}]
    wm attributes . -fullscreen $::fullscreen
}

bind .ed.t          <$::cfg_key_fullscreen> { toggle-fullscreen; break }
bind .br.mid.lst    <$::cfg_key_fullscreen> { toggle-fullscreen }
if {[info procs split-toggle] ne ""} {
    bind .ed.t      <$::cfg_key_split>       { split-toggle; break }
    bind .ed.t      <$::cfg_key_split_focus> { split-cycle-focus; break }
}
bind .ed.t          <$::cfg_key_workspace>   { workspace-toggle; break }
bind .ed.t          <Button-3>               { editor-context-menu %W %X %Y %x %y; break }

# --- headings & TOC -----------------------------------------------------------
proc highlight-headings {} {
    set last [lindex [split [.ed.t index end] .] 0]
    set full [expr {$last != $::hl_last_count}]
    if {$full} {
        set ::hl_last_count $last
        set ::hl_line_cache {}
        foreach t {heading comment list bold italic underline strikethrough marker} {
            .ed.t tag remove $t 1.0 end
        }
    }
    for {set ln 1} {$ln < $last} {incr ln} {
        set line [.ed.t get $ln.0 "$ln.0 lineend"]
        if {!$full} {
            if {[dict exists $::hl_line_cache $ln] && [dict get $::hl_line_cache $ln] eq $line} continue
            foreach t {heading comment list bold italic underline strikethrough marker} {
                .ed.t tag remove $t $ln.0 "$ln.0 lineend"
            }
        }
        dict set ::hl_line_cache $ln $line
        if {[parse-heading $line] ne ""} {
            .ed.t tag add heading $ln.0 "$ln.0 lineend"
        } elseif {[parse-comment $line]} {
            .ed.t tag add comment $ln.0 "$ln.0 lineend"
        } elseif {[parse-list $line]} {
            .ed.t tag add list $ln.0 "$ln.0 lineend"
        } else {
            if {$::cached_bold_re ne "" && [string first $::cfg_bold_marker $line] >= 0} {
                apply-inline $ln $line bold $::cached_bold_re $::cached_bold_mlen }
            if {$::cached_italic_re ne "" && [string first $::cfg_italic_marker $line] >= 0} {
                apply-inline $ln $line italic $::cached_italic_re $::cached_italic_mlen }
            if {$::cached_underline_re ne "" && [string first $::cfg_underline_marker $line] >= 0} {
                apply-inline $ln $line underline $::cached_underline_re $::cached_underline_mlen 1 }
            if {$::cached_strikethrough_re ne "" && [string first $::cfg_strikethrough_marker $line] >= 0} {
                apply-inline $ln $line strikethrough $::cached_strikethrough_re $::cached_strikethrough_mlen 1 }
        }
    }
    if {$::toc_panel_open} { toc-panel-refresh }
}

# Underlines misspelled words (tag "misspell") in the lines currently
# visible in .ed.t. Per-line cache (::spell_hl_cache) skips lines whose
# text hasn't changed; per-word cache (::spell_word_cache) avoids repeat
# hunspell round-trips for repeated words. Off-screen lines are rechecked
# lazily when scrolled into view (see ed-yscroll).
proc spell-highlight-update {} {
    if {!$::cfg_spell_highlight} return
    if {[info procs spell-dict-resolve] eq ""} return
    set dict [spell-dict-resolve]
    if {$dict eq ""} return
    set pipe [spell-pipe-get $dict]
    if {$pipe eq ""} return

    set t .ed.t
    set first_ln [lindex [split [$t index @0,0] .] 0]
    set last_ln  [lindex [split [$t index @0,[winfo height $t]] .] 0]

    for {set ln $first_ln} {$ln <= $last_ln} {incr ln} {
        set line [$t get $ln.0 "$ln.0 lineend"]
        if {[dict exists $::spell_hl_cache $ln] && [dict get $::spell_hl_cache $ln] eq $line} continue
        dict set ::spell_hl_cache $ln $line
        $t tag remove misspell $ln.0 "$ln.0 lineend"
        if {$::cfg_analysis_ignore_comments && [parse-comment $line]} continue
        set check_line $line
        if {$::cfg_underline_marker ne ""} {
            set check_line [string map [list $::cfg_underline_marker " "] $check_line]
        }
        foreach m [regexp -all -inline -indices {[[:alpha:]]+(?:['-][[:alpha:]]+)*} $check_line] {
            lassign $m a b
            set word [string range $check_line $a $b]
            if {[dict exists $::spell_word_cache $word]} {
                set ok [dict get $::spell_word_cache $word]
            } else {
                if {[catch {spell-check-word $pipe $word} res]} return
                set ok [lindex $res 0]
                dict set ::spell_word_cache $word $ok
            }
            if {!$ok} {
                $t tag add misspell $ln.$a "$ln.[expr {$b+1}]"
            }
        }
    }
}

# Returns {ln wstart wend word suggestions} for the misspelled word at
# @x,y in $t, or "" if that position isn't a misspelled word (or
# spellcheck is unavailable).
proc spell-word-at {t x y} {
    if {[info procs spell-dict-resolve] eq ""} { return "" }
    set idx [$t index @$x,$y]
    set ln  [lindex [split $idx .] 0]
    set col [lindex [split $idx .] 1]
    set line [$t get $ln.0 "$ln.0 lineend"]
    set check_line $line
    if {$::cfg_underline_marker ne ""} {
        set check_line [string map [list $::cfg_underline_marker " "] $check_line]
    }
    set word ""
    foreach m [regexp -all -inline -indices {[[:alpha:]]+(?:['-][[:alpha:]]+)*} $check_line] {
        lassign $m a b
        if {$col >= $a && $col <= $b} {
            set word [string range $check_line $a $b]
            set wstart $a
            set wend $b
            break
        }
    }
    if {$word eq ""} { return "" }

    set dict [spell-dict-resolve]
    if {$dict eq ""} { return "" }
    set pipe [spell-pipe-get $dict]
    if {$pipe eq ""} { return "" }
    if {[catch {spell-check-word $pipe $word} res]} { return "" }
    lassign $res ok sugg
    if {$ok} { return "" }
    return [list $ln $wstart $wend $word $sugg]
}

proc spell-apply-suggestion {t ln wstart wend repl} {
    $t delete $ln.$wstart $ln.[expr {$wend+1}]
    $t insert $ln.$wstart $repl
}

# Session-only toggle of spell-error highlighting from the editor context
# menu (mirrors the web version's "Spell check: on/off"). Not persisted to
# the INI -- the persistent default lives in Settings > Misc.
proc spell-highlight-toggle {t} {
    set ::cfg_spell_highlight [expr {!$::cfg_spell_highlight}]
    set ::spell_hl_cache {}
    if {$::cfg_spell_highlight} {
        spell-highlight-update
    } else {
        $t tag remove misspell 1.0 end
    }
}

# --- markup formatting (right-click context menu) -----------------------------

# Range of lines affected by a formatting command: the lines spanned by the
# current selection, or the line containing the cursor if there is none. A
# selection ending exactly at column 0 of a line does not pull that line in.
proc markup-block-range {t} {
    if {[$t tag ranges sel] ne ""} {
        set s [$t index sel.first]
        set e [$t index sel.last]
    } else {
        set s [$t index insert]
        set e $s
    }
    set start_ln [lindex [split $s .] 0]
    set end_ln   [lindex [split $e .] 0]
    if {$end_ln > $start_ln && [lindex [split $e .] 1] == 0} {
        incr end_ln -1
    }
    return [list $start_ln $end_ln]
}

# Heading level of $line for a marker repeated 1-3 times (0 if none).
proc heading-marker-level {marker line} {
    set mlen [string length $marker]
    if {![string equal -length $mlen $marker $line]} { return 0 }
    set n 1
    while {$n < 3} {
        if {[string equal -length [expr {$mlen*($n+1)}] [string repeat $marker [expr {$n+1}]] $line]} {
            incr n
        } else break
    }
    return $n
}

# Strips leading/trailing heading marker run(s) and surrounding whitespace.
# $mq is the regex-quoted marker (see heading-re in common.tcl).
proc heading-marker-strip {mq line} {
    regsub "^(?:$mq)+\\s*" $line "" line
    regsub "\\s*(?:$mq)+\\s*\$" $line "" line
    return [string trim $line]
}

# Toggles heading level $level on the current line/selection block, using
# cfg_heading_marker repeated $level times (mirrors the web version's
# Editor.applyHeading).
proc apply-heading {t level} {
    set marker $::cfg_heading_marker
    if {$marker eq ""} return
    lassign [markup-block-range $t] start_ln end_ln
    set mq [regsub -all {[\\^$.|?*+()\[\]{}]} $marker {\\&}]
    set prefix [string repeat $marker $level]

    set lines {}
    for {set ln $start_ln} {$ln <= $end_ln} {incr ln} {
        lappend lines [$t get $ln.0 "$ln.0 lineend"]
    }

    set all_at_level 1
    foreach l $lines {
        if {[heading-marker-level $marker $l] != $level} { set all_at_level 0; break }
    }

    set new_lines {}
    foreach l $lines {
        if {$all_at_level} {
            lappend new_lines [heading-marker-strip $mq $l]
        } else {
            if {[heading-marker-level $marker $l] > 0} {
                set content [heading-marker-strip $mq $l]
            } else {
                set content [string trim $l]
            }
            if {$content ne ""} {
                lappend new_lines "$prefix $content $prefix"
            } else {
                lappend new_lines "$prefix  $prefix"
            }
        }
    }

    $t replace $start_ln.0 "$end_ln.0 lineend" [join $new_lines "\n"]
    spell-highlight-update
}

# Toggles a line-level marker (e.g. comment) on the current line/selection
# block, separating it from the content by exactly one space (mirrors the
# web version's Editor.applyLineMarker).
proc apply-line-marker {t marker} {
    if {$marker eq ""} return
    set trimmed [string trimright $marker]
    set tlen [string length $trimmed]
    lassign [markup-block-range $t] start_ln end_ln

    set lines {}
    for {set ln $start_ln} {$ln <= $end_ln} {incr ln} {
        lappend lines [$t get $ln.0 "$ln.0 lineend"]
    }

    set all_marked 1
    foreach l $lines {
        if {![string equal -length $tlen $trimmed $l]} { set all_marked 0; break }
    }

    set new_lines {}
    foreach l $lines {
        if {$all_marked} {
            set rest [string range $l $tlen end]
            if {[string index $rest 0] eq " "} { set rest [string range $rest 1 end] }
            lappend new_lines $rest
        } else {
            if {$l eq ""} {
                lappend new_lines $trimmed
            } else {
                lappend new_lines "$trimmed $l"
            }
        }
    }

    $t replace $start_ln.0 "$end_ln.0 lineend" [join $new_lines "\n"]
    spell-highlight-update
}

# Wraps/unwraps the current selection with an inline marker (bold, italic,
# underline, strikethrough); with no selection, inserts an empty marker
# pair and places the cursor between them (mirrors the web version's
# Editor.applyInlineMarker).
proc apply-inline-marker {t marker} {
    if {$marker eq ""} return
    set mlen [string length $marker]
    if {[$t tag ranges sel] eq ""} {
        set pos [$t index insert]
        $t insert $pos "$marker$marker"
        $t mark set insert "$pos +${mlen}c"
    } else {
        set s [$t index sel.first]
        set e [$t index sel.last]
        set txt [$t get $s $e]
        set tlen [string length $txt]
        set is_wrapped 0
        if {$tlen > $mlen*2 \
                && [string equal -length $mlen $marker $txt] \
                && [string equal $marker [string range $txt [expr {$tlen-$mlen}] end]]} {
            set is_wrapped 1
        }
        if {$is_wrapped} {
            set inner [string range $txt $mlen [expr {$tlen-$mlen-1}]]
            $t replace $s $e $inner
            $t tag add sel $s "$s +[string length $inner]c"
        } else {
            set wrapped "$marker$txt$marker"
            $t replace $s $e $wrapped
            $t tag add sel $s "$s +[string length $wrapped]c"
        }
    }
    spell-highlight-update
}

# Right-click context menu: spelling suggestions for the clicked word (if
# any), formatting (headings, comment, inline markers), cut/copy/paste, and
# a spell-check on/off toggle -- mirrors the web version's editor context
# menu (buildCtxMenu in app.js).
proc editor-context-menu {t X Y x y} {
    # Move the cursor to the click point unless it falls inside the current
    # selection, so formatting/paste act on the clicked line/position.
    set click_idx [$t index @$x,$y]
    set has_sel [expr {[$t tag ranges sel] ne ""}]
    if {$has_sel} {
        if {[$t compare $click_idx < sel.first] || [$t compare $click_idx >= sel.last]} {
            $t tag remove sel 1.0 end
            $t mark set insert $click_idx
            set has_sel 0
        }
    } else {
        $t mark set insert $click_idx
    }

    catch { destroy .ctx_menu }
    menu .ctx_menu -tearoff 0 -bg $::bg_bar -fg $::fg_bar \
        -activebackground $::bg_sel -activeforeground $::fg

    # Empty disabled entry at the top: forces the mouse to move into the
    # menu before any item can be activated, avoiding an accidental click
    # on the same button-3 release that opened the menu.
    .ctx_menu add command -label "" -state disabled

    if {$::cfg_spell_highlight} {
        set winfo [spell-word-at $t $x $y]
        if {$winfo ne ""} {
            lassign $winfo wln wstart wend word sugg
            if {$sugg eq ""} {
                .ctx_menu add command -label [t br_spellcheck_no_suggestions] -state disabled
            } else {
                foreach s $sugg {
                    .ctx_menu add command -label $s \
                        -command [list spell-apply-suggestion $t $wln $wstart $wend $s]
                }
            }
            .ctx_menu add separator
        }
    }

    set sel_state [expr {$has_sel ? "normal" : "disabled"}]

    if {$::cfg_heading_marker ne ""} {
        set hm $::cfg_heading_marker
        .ctx_menu add command -label "$hm H1 $hm" -command [list apply-heading $t 1]
        .ctx_menu add command -label "[string repeat $hm 2] H2 [string repeat $hm 2]" -command [list apply-heading $t 2]
        .ctx_menu add command -label "[string repeat $hm 3] H3 [string repeat $hm 3]" -command [list apply-heading $t 3]
    }
    if {$::cfg_comment_marker ne ""} {
        .ctx_menu add command -label "$::cfg_comment_marker [t ctx_comment]" \
            -command [list apply-line-marker $t $::cfg_comment_marker]
    }
    if {$::cfg_bold_marker ne ""} {
        .ctx_menu add command -label "$::cfg_bold_marker [t ctx_bold]" -state $sel_state \
            -command [list apply-inline-marker $t $::cfg_bold_marker]
    }
    if {$::cfg_italic_marker ne ""} {
        .ctx_menu add command -label "$::cfg_italic_marker [t ctx_italic]" -state $sel_state \
            -command [list apply-inline-marker $t $::cfg_italic_marker]
    }
    if {$::cfg_underline_marker ne ""} {
        .ctx_menu add command -label "$::cfg_underline_marker [t ctx_underline]" -state $sel_state \
            -command [list apply-inline-marker $t $::cfg_underline_marker]
    }
    if {$::cfg_strikethrough_marker ne ""} {
        .ctx_menu add command -label "$::cfg_strikethrough_marker [t ctx_strike]" -state $sel_state \
            -command [list apply-inline-marker $t $::cfg_strikethrough_marker]
    }

    .ctx_menu add separator
    .ctx_menu add command -label [t help_k_cut]   -state $sel_state -command [list tk_textCut $t]
    .ctx_menu add command -label [t help_k_copy]  -state $sel_state -command [list tk_textCopy $t]
    .ctx_menu add command -label [t help_k_paste] -command [list tk_textPaste $t]

    if {[info procs spell-dict-resolve] ne ""} {
        .ctx_menu add separator
        set onoff [expr {$::cfg_spell_highlight ? [t ctx_on] : [t ctx_off]}]
        .ctx_menu add command -label "[t ctx_spellcheck]: $onoff" \
            -command [list spell-highlight-toggle $t]
    }

    tk_popup .ctx_menu $X $Y
}

proc toc-collect {} {
    set t [active-ed]
    set result {}
    if {$t eq ".ed.pw.r.t"} {
        # WS2 right pane — independent widget, no cache, scan directly
        set last [lindex [split [$t index end] .] 0]
        for {set ln 1} {$ln < $last} {incr ln} {
            set line [$t get $ln.0 "$ln.0 lineend"]
            set hl [heading-level $line]
            if {$hl ne ""} { lassign $hl title level; lappend result [list $ln $title $level] }
        }
    } elseif {$::hl_line_cache ne {}} {
        dict for {ln line} $::hl_line_cache {
            set hl [heading-level $line]
            if {$hl ne ""} { lassign $hl title level; lappend result [list $ln $title $level] }
        }
    } else {
        set last [lindex [split [.ed.t index end] .] 0]
        for {set ln 1} {$ln < $last} {incr ln} {
            set line [.ed.t get $ln.0 "$ln.0 lineend"]
            set hl [heading-level $line]
            if {$hl ne ""} { lassign $hl title level; lappend result [list $ln $title $level] }
        }
    }
    return $result
}


proc toc-show {} {
    if {$::cfg_toc_pinned && [info procs toc-panel-toggle] ne ""} {
        toc-panel-toggle
        return
    }
    set ::toc_ed [active-ed]
    if {$::split_ws2_mode && $::toc_ed eq ".ed.pw.r.t"} {
        set ::toc_fn [expr {$::ws_n == 1 ? $::ws2_filename : $::ws1_filename}]
    } else {
        set ::toc_fn $::filename
    }
    set headings [toc-collect]
    if {![llength $headings]} { set-msg [t toc_no_headings]; return }

    set w .toc
    catch {destroy $w}
    toplevel $w
    wm title $w [t toc_title]
    wm resizable $w 1 0
    wm transient $w .

    set h [expr {min([llength $headings], 24)}]
    listbox $w.lst \
        -font $::font -bg $::bg -fg $::cfg_color_heading \
        -selectbackground $::bg_sel -selectforeground $::fg \
        -activestyle none -borderwidth 0 -highlightthickness 0 \
        -width 48 -height $h
    pack $w.lst -fill both -expand 1 -padx 2 -pady 2

    set presel 0
    if {[dict exists $::session_headings $::toc_fn]} {
        set presel [dict get $::session_headings $::toc_fn]
        if {$presel >= [llength $headings]} { set presel 0 }
    } else {
        set curline [lindex [split [$::toc_ed index insert] .] 0]
        set idx 0
        foreach item $headings {
            if {[lindex $item 0] <= $curline} { set presel $idx }
            incr idx
        }
    }
    set lnw [string length [expr {[lindex [split [$::toc_ed index end] .] 0] - 1}]]
    foreach item $headings {
        lassign $item ln title level
        set indent [string repeat "- " [expr {$level - 1}]]
        $w.lst insert end [format "  %${lnw}d   %s%s" $ln $indent $title]
    }
    $w.lst selection set $presel
    $w.lst activate $presel
    $w.lst see $presel

    bind $w.lst <Return>          [list toc-jump $w $headings]
    bind $w.lst <Double-1>        [list toc-jump $w $headings]
    bind $w.lst <ButtonRelease-1> "[list toc-jump $w $headings]; break"
    bind $w     <Escape>          [list destroy $w]
    bind $w     <Control-q>       [list destroy $w]
    bind $w.lst <Control-q>       [list destroy $w]
    bind $w     <$::cfg_key_toc>  [list destroy $w]
    bind $w     <Destroy>  { after idle { catch { focus $::toc_ed } } }
    focus $w.lst
}

proc toc-jump {w headings} {
    set sel [$w.lst curselection]
    if {![llength $sel]} return
    set selIdx [lindex $sel 0]
    lassign [lindex $headings $selIdx] ln title
    dict set ::session_headings $::toc_fn $selIdx
    destroy $w
    set t $::toc_ed
    $t mark set insert $ln.0
    $t see insert
    focus $t
}

bind .ed.t <$::cfg_key_toc>          { toc-show;   break }
if {[info procs toc-panel-toggle] ne ""} {
    bind .ed.t <$::cfg_key_toc_pinned>   { toc-panel-toggle; break }
    bind .ed.t <$::cfg_key_toc_focus>    { toc-panel-focus-toggle; break }
}
bind .br.mid.lst <$::cfg_key_toc>   { br-toc-show; break }
bind .ed.t <$::cfg_key_line_numbers> { ln-toggle;  break }

proc br-toc-show {} {
    set sections {}
    for {set i 0} {$i < [llength $::br_entries]} {incr i} {
        lassign [lindex $::br_entries $i] type dir name
        if {$type eq "header"} {
            set lbl [expr {$name ne "" ? $name : [string map [list $::HOME_DIR ~] $dir]}]
            lappend sections [list $i $lbl]
        }
    }
    if {![llength $sections]} { set-msg [t br_toc_empty]; return }

    set w .brtoc
    catch {destroy $w}
    toplevel $w
    wm title $w [t br_toc_title]
    wm resizable $w 1 0
    wm transient $w .

    set h [expr {min([llength $sections], 12)}]
    listbox $w.lst \
        -font $::font -bg $::bg -fg $::fg_bar \
        -selectbackground $::bg_sel -selectforeground $::fg \
        -activestyle none -borderwidth 0 -highlightthickness 0 \
        -width 40 -height $h
    pack $w.lst -fill both -expand 1 -padx 2 -pady 2

    foreach sec $sections {
        lassign $sec idx lbl
        $w.lst insert end "  $lbl"
    }
    $w.lst selection set 0
    $w.lst activate 0
    $w.lst see 0

    bind $w.lst <Return>          [list br-toc-jump $w $sections]
    bind $w.lst <Double-1>        [list br-toc-jump $w $sections]
    bind $w.lst <ButtonRelease-1> "[list br-toc-jump $w $sections]; break"
    bind $w     <Escape>          [list destroy $w]
    bind $w     <Control-q>       [list destroy $w]
    bind $w.lst <Control-q>       [list destroy $w]
    bind $w     <$::cfg_key_toc>  [list destroy $w]
    bind $w     <Destroy>  { after idle { catch { focus .br.mid.lst } } }
    focus $w.lst
}

proc br-toc-jump {w sections} {
    set sel [$w.lst curselection]
    if {![llength $sel]} return
    lassign [lindex $sections [lindex $sel 0]] idx lbl
    destroy $w
    set line_num [expr {$idx + 1}]
    .br.mid.lst tag remove selected 1.0 end
    .br.mid.lst tag add selected ${line_num}.0 ${line_num}.end
    .br.mid.lst see ${line_num}.0
    focus .br.mid.lst
}

# --- taille de police dynamique -----------------------------------------------
proc apply-line-spacing {} {
    set lh [font metrics [.ed.t cget -font] -linespace]
    set extra [expr {int($lh * ($::cfg_line_spacing - 100) / 100.0)}]
    set sp [expr {max(0, $extra)}]
    .ed.t configure -spacing1 $sp -spacing2 $sp -spacing3 0
    foreach side {l r} {
        catch { .ed.pw.${side}.t configure -spacing1 $sp -spacing2 $sp -spacing3 0 }
    }
}

proc font-resize {delta} {
    set ::cfg_font_size [expr {max(6, min(72, $::cfg_font_size + $delta))}]
    set f [list $::cfg_font_family $::cfg_font_size]
    set ::font $f
    .ed.t configure -font $f
    foreach side {l r} { catch { .ed.pw.${side}.t configure -font $f } }
    ed-font-tags
    apply-line-spacing
}

bind .ed.t <Control-equal>    { font-resize  1; break }
bind .ed.t <Control-plus>    { font-resize  1; break }
bind .ed.t <Control-KP_Add>  { font-resize  1; break }
bind .ed.t <Control-minus>   { font-resize -1; break }
bind .ed.t <Control-KP_Subtract> { font-resize -1; break }
proc gui-handle-esc {} {
    if {!$::gui_cmd_mode} {
        set ::gui_cmd_mode 1
        gui-status-update
    } else {
        # Just exit command mode
        set ::gui_cmd_mode 0
        ed-status
    }
}

proc gui-handle-keypress {key} {
    if {$::gui_cmd_mode} {
        if {$key eq "p" || $key eq "P"} {
            if {$::timer_active} { timer-pause } else { timer-resume }
            set ::gui_cmd_mode 0
            ed-status
            return 1
        } elseif {$key eq "t" || $key eq "T"} {
            if {$::timer_active} { timer-reset } else { timer-start }
            set ::gui_cmd_mode 0
            ed-status
            return 1
        } elseif {$key eq "s" || $key eq "S"} {
            set _wc [llength [regexp -all -inline {\S+} [[primary-ed] get 1.0 end-1c]]]
            if {$::filename ne ""} {
                daily-update $_wc
                br-stats $::filename
            } else {
                br-stats [scratchpad-stats-record [[primary-ed] get 1.0 end-1c] $_wc]
            }
            set ::gui_cmd_mode 0
            ed-status
            return 1
        } elseif {$key eq "w" || $key eq "W"} {
            if {[info procs word-occurrences-dialog] ne ""} {
                set _ap $::filename
                if {$_ap eq ""} { set _ap [scratch-tmpfile [[primary-ed] get 1.0 end-1c]] }
                word-occurrences-dialog $_ap
                if {$::filename eq ""} { catch {file delete $_ap} }
            }
            set ::gui_cmd_mode 0
            ed-status
            return 1
        } elseif {$key eq "a" || $key eq "A"} {
            if {[info procs analyse-dialog] ne ""} {
                set _ap $::filename
                if {$_ap eq ""} { set _ap [scratch-tmpfile [[primary-ed] get 1.0 end-1c]] }
                analyse-dialog $_ap
                if {$::filename eq ""} { catch {file delete $_ap} }
            }
            set ::gui_cmd_mode 0
            ed-status
            return 1
        } elseif {$key eq "y" || $key eq "Y"} {
            if {[info procs synonyms-dialog] ne ""} {
                set _t [active-ed]
                set _word [string trim [$_t get "insert wordstart" "insert wordend"]]
                if {$_word ne ""} { synonyms-dialog $_word }
            }
            set ::gui_cmd_mode 0
            ed-status
            return 1
        } elseif {$key eq "q" || $key eq "Q"} {
            set ::gui_cmd_mode 0
            ed-status
            close-editor
            return 1
        } elseif {$key eq "b" || $key eq "B"} {
            set ::gui_cmd_mode 0
            ed-status
            close-editor 1
            return 1
        } elseif {$key eq "c" || $key eq "C"} {
            if {[info procs profile-config-dialog] ne ""} {
                profile-config-dialog
            }
            set ::gui_cmd_mode 0
            ed-status
            return 1
        }
        # Pour les autres touches non reconnues, reste en mode modal
        return 1
    }
    return 0
}

proc bind-cmd-mode {w} {
    bind $w <$::cfg_key_cmd_mode>  { gui-handle-esc; break }
    bind $w <$::cfg_key_copy>      { tk_textCopy %W; break }
    bind $w <$::cfg_key_cut>       { tk_textCut  %W; break }
    # ::tk::TextInsert (not a raw "insert insert") so a selection under the
    # cursor is deleted first, exactly like Tk's own default <KeyPress>
    # binding - these per-letter bindings pre-empt that default binding
    # (see bind specificity note above <Any-KeyPress>), so outside cmd-mode
    # they must replicate its selection-replace behavior themselves.
    bind $w <p>     { if {![gui-handle-keypress p]} { ::tk::TextInsert %W p; ed-status }; break }
    bind $w <P>     { if {![gui-handle-keypress P]} { ::tk::TextInsert %W P; ed-status }; break }
    bind $w <t>     { if {![gui-handle-keypress t]} { ::tk::TextInsert %W t; ed-status }; break }
    bind $w <T>     { if {![gui-handle-keypress T]} { ::tk::TextInsert %W T; ed-status }; break }
    bind $w <c>     { if {![gui-handle-keypress c]} { ::tk::TextInsert %W c; ed-status }; break }
    bind $w <C>     { if {![gui-handle-keypress C]} { ::tk::TextInsert %W C; ed-status }; break }
    bind $w <b>     { if {![gui-handle-keypress b]} { ::tk::TextInsert %W b; ed-status }; break }
    bind $w <B>     { if {![gui-handle-keypress B]} { ::tk::TextInsert %W B; ed-status }; break }
    bind $w <q>     { if {![gui-handle-keypress q]} { ::tk::TextInsert %W q; ed-status }; break }
    bind $w <Q>     { if {![gui-handle-keypress Q]} { ::tk::TextInsert %W Q; ed-status }; break }
    bind $w <s>     { if {![gui-handle-keypress s]} { ::tk::TextInsert %W s; ed-status }; break }
    bind $w <S>     { if {![gui-handle-keypress S]} { ::tk::TextInsert %W S; ed-status }; break }
    bind $w <w>     { if {![gui-handle-keypress w]} { ::tk::TextInsert %W w; ed-status }; break }
    bind $w <W>     { if {![gui-handle-keypress W]} { ::tk::TextInsert %W W; ed-status }; break }
    bind $w <a>     { if {![gui-handle-keypress a]} { ::tk::TextInsert %W a; ed-status }; break }
    bind $w <A>     { if {![gui-handle-keypress A]} { ::tk::TextInsert %W A; ed-status }; break }
    bind $w <y>     { if {![gui-handle-keypress y]} { ::tk::TextInsert %W y; ed-status }; break }
    bind $w <Y>     { if {![gui-handle-keypress Y]} { ::tk::TextInsert %W Y; ed-status }; break }
    bind $w <Alt-t> { if {!$::gui_cmd_mode} { if {$::timer_active} { timer-pause } else { timer-start }; ed-status }; break }
    bind $w <Any-KeyPress> { if {$::gui_cmd_mode} { set k %K; if {$k ne "Escape"} break } }
}
bind-cmd-mode .ed.t

proc scheme-config-color-keys {dark} {
    if {$dark} {
        return {color_bg color_fg color_bg_bar color_fg_bar color_bg_sel \
                color_heading color_comment color_markup color_bg2}
    } else {
        return {color_bg_alt color_fg_alt color_bg_bar_alt color_fg_bar_alt color_bg_sel_alt \
                color_heading_alt color_comment_alt color_markup_alt color_bg2_alt}
    }
}

proc scheme-config-populate {} {
    set w .profile_config
    if {![winfo exists $w.tab_schemes.colors.row0]} return
    set scheme $::scheme_edit_name
    if {![dict exists $::cfg_schemes $scheme]} return
    set d [dict get $::cfg_schemes $scheme]
    set keys [scheme-config-color-keys $::scheme_edit_dark]
    set i 0
    foreach key $keys {
        set row $w.tab_schemes.colors.row$i
        set val [expr {[dict exists $d $key] ? [dict get $d $key] : ""}]
        $row.ent delete 0 end
        $row.ent insert 0 $val
        catch { $row.swatch configure -bg $val }
        incr i
    }
    if {$::scheme_edit_dark} {
        $w.tab_schemes.dl.dark  configure -fg $::fg     -bg $::bg_sel
        $w.tab_schemes.dl.light configure -fg $::fg_bar -bg $::bg
    } else {
        $w.tab_schemes.dl.dark  configure -fg $::fg_bar -bg $::bg
        $w.tab_schemes.dl.light configure -fg $::fg     -bg $::bg_sel
    }
}

proc scheme-color-pick {row_idx} {
    set w .profile_config
    set row $w.tab_schemes.colors.row$row_idx
    set cur [$row.ent get]
    if {![regexp {^#[0-9a-fA-F]{6}$} $cur]} { set cur "#808080" }
    set new [tk_chooseColor -initialcolor $cur -title "Pick color" -parent $w]
    if {$new eq ""} return
    $row.ent delete 0 end
    $row.ent insert 0 $new
    catch { $row.swatch configure -bg $new }
}

proc scheme-config-save {} {
    set w .profile_config
    set scheme $::scheme_edit_name
    if {$scheme eq ""} return
    set keys [scheme-config-color-keys $::scheme_edit_dark]
    set i 0
    foreach key $keys {
        set row $w.tab_schemes.colors.row$i
        set val [string trim [$row.ent get]]
        if {$val ne ""} { dict set ::cfg_schemes $scheme $key $val }
        incr i
    }
    ini-save
    if {$scheme eq $::cfg_scheme} { scheme-apply $scheme; apply-theme }
}

proc scheme-config-rebuild-selector {} {
    set w .profile_config
    set slist [lsort [dict keys $::cfg_schemes]]

    # Rebuild the Schemes tab selector
    set cur $::scheme_edit_name
    catch {destroy $w.tab_schemes.top.sel_om}
    tk_optionMenu $w.tab_schemes.top.sel_om ::scheme_edit_name {*}$slist
    $w.tab_schemes.top.sel_om configure -bg $::bg_bar -fg $::fg_bar \
        -activebackground $::bg_sel -activeforeground $::fg \
        -borderwidth 1 -highlightthickness 0
    pack $w.tab_schemes.top.sel_om -after $w.tab_schemes.top.sel_lbl \
        -side left -padx {4 0}
    if {$cur ni $slist} { set ::scheme_edit_name [lindex $slist 0] }

    # Also rebuild the Profile tab's "Default color scheme" dropdown
    set cur_def $::profile_config_default_scheme
    catch {destroy $w.tab_profile.global.fscheme.om}
    tk_optionMenu $w.tab_profile.global.fscheme.om ::profile_config_default_scheme {*}$slist
    $w.tab_profile.global.fscheme.om configure -bg $::bg_bar -fg $::fg_bar \
        -activebackground $::bg_sel -activeforeground $::fg -borderwidth 1 -highlightthickness 0
    pack $w.tab_profile.global.fscheme.om -anchor w
    if {$cur_def ni $slist} { set ::profile_config_default_scheme [lindex $slist 0] }
}

proc scheme-config-new {} {
    set name [string trim [input-dialog "New scheme" "Scheme name:"]]
    if {$name eq ""} return
    if {[dict exists $::cfg_schemes $name]} {
        info-dialog "A scheme named \"$name\" already exists."
        return
    }
    set src $::scheme_edit_name
    if {[dict exists $::cfg_schemes $src]} {
        dict set ::cfg_schemes $name [dict get $::cfg_schemes $src]
    } else {
        dict set ::cfg_schemes $name {}
    }
    scheme-config-rebuild-selector
    set ::scheme_edit_name $name
    scheme-config-populate
}

proc scheme-config-delete {} {
    set name $::scheme_edit_name
    if {$name eq "default"} { info-dialog "Cannot delete the default scheme."; return }
    if {[confirm-dialog "Delete scheme \"$name\"?"] ne "yes"} return
    dict unset ::cfg_schemes $name
    ini-save
    set ::scheme_edit_name "default"
    scheme-config-rebuild-selector
    scheme-config-populate
}

proc autosave-stop {} {
    if {$::autosave_schedule_id ne ""} {
        after cancel $::autosave_schedule_id
        set ::autosave_schedule_id ""
    }
}

proc autosave-start {} {
    autosave-stop
    if {!$::cfg_autosave_enabled} return
    set ::autosave_schedule_id [after [expr {max(1, $::cfg_autosave_interval) * 60000}] autosave-tick]
}

proc autosave-tick {} {
    set ::autosave_schedule_id ""
    if {!$::cfg_autosave_enabled} return
    if {$::split_ws2_mode} { split-ws2-save-state }
    do-autosave $::ws_n [[primary-ed] get 1.0 end-1c] $::filename
    if {$::ws_dual_mode} {
        if {$::ws_n == 1} {
            do-autosave 2 $::ws2_content $::ws2_filename
        } else {
            do-autosave 1 $::ws1_content $::ws1_filename
        }
    }
    autosave-start
}

proc timer-alert-gui {} {
    do-beep
    set w .timer_alert
    catch {destroy $w}
    toplevel $w
    wm title $w "Timer Alert"
    wm transient $w .
    wm resizable $w 0 0
    label  $w.l -text "Timer finished!" -font [list [lindex $::font 0] 16 bold] -padx 20 -pady 20 -anchor c -bg $::bg -fg $::fg
    button $w.b -text "OK" -font $::font_sm -command [list destroy $w] -bg $::bg_bar -fg $::fg_bar
    pack $w.l -fill both -expand 1
    pack $w.b -pady 8
    update
    grab $w
    focus $w.b
}

proc help-dialog {} {
    set w .help
    catch {destroy $w}
    toplevel $w
    wm title $w "[t help_k_help] - Writhdeck"
    wm resizable $w 0 0
    wm transient $w .

    set hm $::cfg_heading_marker
    set sections {}
    set height 23
    set _ts [clock seconds]
    lappend sections [t help_writhdeck] [list \
        [t help_version]       $::version \
    ]
    lappend sections [t help_date_time_sect] [list \
        [t help_current_time]  [clock format $_ts -format "%H:%M:%S"] \
        [t help_date]          [clock format $_ts -format "%Y-%m-%d"] \
    ]
    incr height 5
    set _sel_txt ""
    catch { set _sel_txt [[active-ed] get sel.first sel.last] }
    if {$_sel_txt ne ""} {
        set _sel_wc [llength [regexp -all -inline {\S+} $_sel_txt]]
        set _sel_cc [string length $_sel_txt]
        lappend sections [t help_sel_info] [list \
            "Words"  $_sel_wc \
            "Chars"  $_sel_cc \
        ]
        incr height 4
    }
    if {$::filename ne ""} {
        set txt [[primary-ed] get 1.0 end-1c]
        set wc    [llength [regexp -all -inline {\S+} $txt]]
        set chars [string length $txt]
        set wc_nc [words-no-comments $txt]
        set today_wc [daily-today $wc]
        set text_before_cursor [[primary-ed] get 1.0 insert]
        set wc_before [llength [regexp -all -inline {\S+} $text_before_cursor]]
        set cc_before [string length $text_before_cursor]
        set cursor_pct [format "%.2f" [expr {$wc > 0 ? $wc_before * 100.0 / $wc : 0}]]
        set file_entries [list "Words" $wc "Words (no comments)" $wc_nc "Chars" $chars "Cursor position" "$cc_before (${cursor_pct}%)"]
        if {$::cfg_word_goal > 0} {
            lappend file_entries "Today" "+$today_wc / $::cfg_word_goal"
        } else {
            lappend file_entries "Today" "+$today_wc"
        }
        lappend sections [t help_file_info] $file_entries
        incr height 7
    }
    lappend sections \
        [t help_editor_sect] [list \
            [key-label $::cfg_key_save]         [t help_k_save] \
            [key-label $::cfg_key_save_as]      [t help_save_as] \
            [key-label $::cfg_key_close]        [t help_return_browser] \
            [key-label $::cfg_key_find]         [t help_find_next] \
            [key-label $::cfg_key_find_prev]    [t help_find_prev] \
            [key-label $::cfg_key_replace]      [t help_find_replace] \
            [key-label $::cfg_key_open]         [t help_k_open] \
            [key-label $::cfg_key_goto]         [t help_k_goto] \
            [key-label $::cfg_key_undo]         [t help_k_undo] \
            [key-label $::cfg_key_redo]         [t help_k_redo] \
            [key-label $::cfg_key_typewriter]   [t help_k_typewriter] \
            "Ctrl+Up/Dn / Ctrl+Lt/Rt"           [t help_para_word] \
            [key-label $::cfg_key_toc]          [format [t help_toc_marker] "${hm}title${hm}"] \
            [key-label $::cfg_key_fullscreen]   [t help_k_fullscreen] \
            [key-label $::cfg_key_split]        [t help_k_split] \
            [key-label $::cfg_key_split_focus]  [t help_k_split_focus] \
            [key-label $::cfg_key_workspace]    [t help_k_workspace] \
            [key-label $::cfg_key_help]         [t help_k_help] \
        ] \
        [t help_browser_sect] [list \
            [t help_double_click]               [t help_open] \
            "n"                                 [t br_help_new_file] \
            "t"                                 [t br_help_scratchpad] \
            "f"                                 [t br_help_toggle_fav] \
            "s"                                 [t br_help_writing_stats] \
            "b"                                 [t br_help_backup] \
            "i"                                 [t br_help_show_path] \
            "a"                                 [t br_help_analyse] \
            "w"                                 [t br_help_word_occ] \
            "d"                                 [t br_help_delete_file] \
            "r"                                 [t br_help_rename_file] \
            "c"                                 [t br_help_font_settings] \
            "z"                                 [t br_help_reload] \
            "/"                                 [t br_help_filter] \
            [key-label $::cfg_key_toc]          [t br_help_browser_sections] \
            [key-label $::cfg_key_fullscreen]   [t br_help_fullscreen_br] \
            [key-label $::cfg_key_open]         [t br_help_open_file_br] \
            "h / [key-label $::cfg_key_help]"   [t br_help_help] \
            "q"                                 [t br_help_quit_app] \
        ]

    text $w.t \
        -font $::font_sm -state normal \
        -bg $::bg -fg $::fg \
        -selectbackground $::bg_sel -selectforeground $::fg \
        -borderwidth 0 -padx 16 -pady 12 \
        -width 60 -height $height \
        -cursor arrow
    $w.t tag configure heading -foreground $::fg_bar -font [concat $::font_sm bold]
    $w.t tag configure key     -foreground $::fg -font [concat $::font_sm bold]
    $w.t tag configure desc    -foreground $::fg

    foreach {section entries} $sections {
        $w.t insert end "\n $section\n" heading
        foreach {key desc} $entries {
            $w.t insert end [format "  %-20s" $key] key
            $w.t insert end "  $desc\n"             desc
        }
    }
    $w.t configure -state disabled

    button $w.ok -text [t dlg_cancel] -command [list destroy $w]
    pack $w.t  -fill both -expand 1
    catch {
        label $w.logo -image [image create photo -data $::_icon_b64] \
            -bg $::bg -pady 6
        pack $w.logo
    }
    pack $w.ok -pady 8

    update
    grab $w
    bind $w.t <Up>         {%W yview scroll -1 units; break}
    bind $w.t <Down>       {%W yview scroll  1 units; break}
    bind $w.t <Prior>      {%W yview scroll -5 units; break}
    bind $w.t <Next>       {%W yview scroll  5 units; break}
    bind $w.t <KeyPress-q> "[list after idle [list destroy $w]]; break"
    bind $w.t <Control-h>  "[list after idle [list destroy $w]]; break"
    bind $w   <Control-h>  [list after idle [list destroy $w]]
    bind $w.t <Escape>     "[list after idle [list destroy $w]]; break"
    bind $w   <Escape>     [list after idle [list destroy $w]]
    focus $w.t
}

proc active-ed {} {
    if {$::split_mode} {
        set f [focus]
        if {$f eq ".ed.pw.r.t"} { return ".ed.pw.r.t" }
        return ".ed.pw.l.t"
    }
    return ".ed.t"
}

proc typewriter-center {t} {
    set bbox [$t dlineinfo insert]
    if {$bbox eq ""} return
    set ly    [lindex $bbox 1]
    set lh    [lindex $bbox 3]
    set wh    [winfo height $t]
    set delta [expr {int($ly + $lh/2 - $wh/2)}]
    if {abs($delta) < 2} return
    $t yview scroll $delta pixels
}

proc focus-para-update {t} {
    $t tag remove focus_dim 1.0 end
    set blank_before [$t search -backwards -regexp {^\s*$} "insert linestart - 1 char" 1.0]
    set para_start [expr {$blank_before eq "" ? "1.0" : [$t index "$blank_before + 1 line"]}]
    set blank_after [$t search -regexp {^\s*$} "insert lineend + 1 char" end]
    set para_end [expr {$blank_after eq "" ? "end" : [$t index "$blank_after lineend + 1 char"]}]
    if {[$t compare 1.0 < $para_start]} { $t tag add focus_dim 1.0 $para_start }
    if {[$t compare $para_end < end]}   { $t tag add focus_dim $para_end end }
}

proc typewriter-tick {t} {
    if {!$::typewriter_mode} return
    typewriter-center $t
    focus-para-update $t
}

proc typewriter-toggle {} {
    set ::typewriter_mode [expr {!$::typewriter_mode}]
    set c_comment [lindex [theme-colors] 6]
    foreach w [list .ed.t .ed.pw.l.t .ed.pw.r.t] {
        catch { $w tag configure focus_dim -foreground $c_comment }
        if {!$::typewriter_mode} { catch { $w tag remove focus_dim 1.0 end } }
    }
    if {$::cfg_hemingway_mode} {
        set _mw [expr {$::cfg_margin_width  * ($::typewriter_mode ? 2 : 1)}]
        set _mh [expr {$::cfg_margin_height * ($::typewriter_mode ? 2 : 1)}]
        set _sp [expr {$::cfg_split_shrink_margin ? max(1,$::cfg_margin_width/2) : $::cfg_margin_width}]
        set _sp [expr {$_sp * ($::typewriter_mode ? 2 : 1)}]
        if {[winfo exists .ed.pw]} {
            # split view: .ed.t is unmanaged, only the panes change
        } elseif {[ed-limit-width-cols] eq ""} {
            catch { .ed.t configure -padx [expr {$_mw/3}] -pady [expr {$_mh/3}] }
            catch { pack configure .ed.t -padx [expr {$_mw - $_mw/3}] -pady [expr {$_mh - $_mh/3}] }
        } else {
            # Fixed-width column stays fixed regardless of typewriter mode -
            # only the vertical breathing room doubles, like margin mode does.
            catch { .ed.t configure -pady [expr {$_mh/3}] }
            catch { pack configure .ed.t -pady [expr {$_mh - $_mh/3}] }
        }
        if {$::toc_panel_open} { toc-panel-update-margin 1 }
        foreach side {l r} {
            set _sp_in [expr {$_sp/3}]; set _sp_out [expr {$_sp - $_sp/3}]
            catch { .ed.pw.${side}.t configure -padx $_sp_in -pady [expr {$_mh/3}] }
            catch { pack configure .ed.pw.${side}.t -padx $_sp_out -pady [expr {$_mh - $_mh/3}] }
        }
        if {$::cfg_bar_show} {
            if {$::typewriter_mode} {
                catch { pack forget .ed.bar }
            } else {
                set _before [expr {[winfo exists .ed.pw] ? ".ed.pw" : ".ed.sb"}]
                catch { pack .ed.bar -side bottom -fill x -before $_before }
            }
        }
    }
    if {$::typewriter_mode} { typewriter-tick [active-ed] }
}

proc goto-dialog {} {
    set t [active-ed]
    set n [input-dialog [t goto_title] [t goto_prompt]]
    if {[string is integer -strict $n] && $n >= 1} {
        set last [lindex [split [$t index end] .] 0]
        $t mark set insert [expr {min($n, $last - 1)}].0
        $t see insert
        focus $t
    }
}

# --- split view ---------------------------------------------------------------

proc primary-ed {} {
    if {$::split_mode} { return ".ed.pw.l.t" }
    return ".ed.t"
}


proc workspace-toggle {} {
    if {$::split_mode} {
        if {$::split_ws2_mode} { split-cycle-focus } else { split-ws2-open }
        return
    }
    set ::ws_dual_mode 1
    set cur_content [.ed.t get 1.0 end-1c]
    set cur_cursor  [.ed.t index insert]
    if {$::ws_n == 1} {
        set ::ws1_filename   $::filename
        set ::ws1_scratchpad $::scratchpad
        set ::ws1_dirty      $::dirty
        set ::ws1_content    $cur_content
        set ::ws1_cursor     $cur_cursor
        set ::ws1_file_mtime $::file_mtime_known
        set new_fn    $::ws2_filename
        set new_sp    $::ws2_scratchpad
        set new_d     $::ws2_dirty
        set new_c     $::ws2_content
        set new_pos   $::ws2_cursor
        set new_mtime $::ws2_file_mtime
        set ::ws_n 2
    } else {
        set ::ws2_filename   $::filename
        set ::ws2_scratchpad $::scratchpad
        set ::ws2_dirty      $::dirty
        set ::ws2_content    $cur_content
        set ::ws2_cursor     $cur_cursor
        set ::ws2_file_mtime $::file_mtime_known
        set new_fn    $::ws1_filename
        set new_sp    $::ws1_scratchpad
        set new_d     $::ws1_dirty
        set new_c     $::ws1_content
        set new_pos   $::ws1_cursor
        set new_mtime $::ws1_file_mtime
        set ::ws_n 1
    }
    .ed.t configure -undo 0
    .ed.t delete 1.0 end
    if {$new_c ne ""} { .ed.t insert 1.0 $new_c }
    .ed.t edit reset
    .ed.t edit modified false
    .ed.t configure -undo 1
    set ::filename   $new_fn
    set ::scratchpad $new_sp
    set ::dirty      $new_d
    if {$new_d} { .ed.t edit modified true }
    set ::file_mtime_known $new_mtime
    if {$::watch_after_id ne ""} { after cancel $::watch_after_id; set ::watch_after_id "" }
    if {$::filename ne "" && !$::scratchpad} {
        set ::watch_after_id [after 2000 watch-file]
    }
    set ::ln_last_count 0
    set ::gui_wc_line_cache {}
    set ::gui_wc_last_nlines 0
    catch { .ed.t mark set insert $new_pos }
    .ed.t see insert
    ed-update-title
    set ::spell_hl_cache {}
    highlight-headings
    spell-highlight-update
    ed-status
    focus .ed.t
}

# --- frame switching ----------------------------------------------------------
proc watch-file {} {
    set ::watch_after_id ""
    if {$::cfg_watch_file && $::filename ne "" && !$::scratchpad \
            && [file exists $::filename]} {
        set mtime [file mtime $::filename]
        if {$mtime != $::file_mtime_known} {
            set ::file_mtime_known $mtime
            set _key [expr {$::dirty ? "ed_watch_reload_dirty" : "ed_watch_reload"}]
            if {[confirm-dialog [t $_key [file tail $::filename]]] eq "yes"} {
                load-file $::filename
            }
        }
    }
    set ::watch_after_id [after 2000 watch-file]
}

proc show-browser {} {
    pack forget .ed
    pack .br -fill both -expand 1
    br-refresh
    focus .br.mid.lst
}

proc ini-reload {} {
    ini-load
    markers-update
    if {$::cfg_font_family ne "Mono" && \
            [lsearch -exact [font families] $::cfg_font_family] < 0} {
        set ::cfg_font_family "Mono"
    }
    if {$::cfg_bar_font_family ne "Mono" && \
            [lsearch -exact [font families] $::cfg_bar_font_family] < 0} {
        set ::cfg_bar_font_family "Mono"
    }
    set f [list $::cfg_font_family $::cfg_font_size]
    set ::font $f
    set _bpad [expr {$::cfg_bar_height > 0 \
        ? min(2, max(0, ($::cfg_bar_height - 6) / 2)) : 0}]
    set ::font_sm [expr {$::cfg_bar_height > 0 \
        ? [list $::cfg_bar_font_family [expr {-max(6, $::cfg_bar_height - 2*$_bpad)}]] \
        : [list $::cfg_bar_font_family 10]}]
    catch { .ed.t configure -font $f \
        -blockcursor 0 \
        -insertwidth [expr {$::cfg_block_cursor_gui ? 0 : 2}] \
        -insertofftime [expr {$::cfg_block_cursor_gui ? 0 : ($::cfg_blink_cursor ? 300 : 0)}] }
    ed-apply-main-width .ed.t
    if {[info exists ::toc_panel_open] && $::toc_panel_open} { toc-panel-update-margin 1 }
    ed-font-tags
    foreach side {l r} {
        catch { .ed.pw.${side}.t configure -font $f }
    }
    foreach _w {.ed.bar.left .ed.bar.right .ed.bar.msg .ed.bar.center .ed.bar.help
                .ed.sf.lbl .ed.sf.cnt .ed.sf.prev .ed.sf.next .ed.sf.r.lbl .ed.sf.r.one .ed.sf.r.all
                .br.bar.left .br.bar.right} {
        catch { $_w configure -font $::font_sm }
    }
    catch { apply-theme }
    catch { apply-line-spacing }
}

proc open-scratchpad {} {
    pack forget .br
    pack .ed -fill both -expand 1
    ini-reload
    .ed.t configure -undo 0
    .ed.t delete 1.0 end
    .ed.t edit reset
    .ed.t edit modified false
    .ed.t configure -undo 1
    set ::filename  ""
    set ::scratchpad 1
    set ::dirty     0
    set ::ln_last_count 0
    set ::gui_wc_line_cache {}
    set ::gui_wc_last_nlines 0
    ed-update-title
    set ::spell_hl_cache {}
    scratchpad-stats-open [llength [regexp -all -inline {\S+} [[primary-ed] get 1.0 end-1c]]]
    highlight-headings
    spell-highlight-update
    ed-status
    focus .ed.t
}

proc show-editor {path} {
    set ::scratchpad 0
    pack forget .br
    pack .ed -fill both -expand 1
    ini-reload
    load-file $path
    recent-push $path
    set _wc [llength [regexp -all -inline {\S+} [[primary-ed] get 1.0 end-1c]]]
    daily-open $path $_wc
    autosave-start
    focus .ed.t
}

} ;# end if {!$::no_gui}
