
# --- TUI mode -----------------------------------------------------------------

set ::tui_stty ""

# Mouse event detail (set by tui-getch, consumed by callers) - press/drag/
# release/wheelup/wheeldown, 0-based row/col. Mirrors the ::tui_rep_jump /
# ::tui_open_pick pattern used elsewhere for out-of-band data on a token
# return: tui-getch returns the literal string MOUSE, callers read these.
set ::tui_mouse_type ""
set ::tui_mouse_btn  0
set ::tui_mouse_row  0
set ::tui_mouse_col  0

proc tui-reverse-video {on} {
    puts -nonewline [expr {$on ? "\033\[?5h" : "\033\[?5l"}]
    flush stdout
}

proc tui-init {} {
    catch { set ::tui_stty [exec stty -g <@stdin] }
    catch { exec stty raw -echo <@stdin }
    chan configure stdin  -blocking 1 -translation binary -buffering none
    chan configure stdout -encoding utf-8 -buffering full
    puts -nonewline "\033\[?25l[tui-base-attr]\033\[2J\033\[?2004h"
    set _cq [expr {$::cfg_block_cursor_console \
        ? ($::cfg_blink_cursor ? 1 : 2) \
        : ($::cfg_blink_cursor ? 5 : 6)}]
    puts -nonewline "\033\[${_cq} q"
    unset _cq
    tui-reverse-video [expr {!$::cfg_dark_mode}]
    # Mode 1002 (button-event tracking): press/release plus motion only while
    # a button is held - enough for click-drag selection without flooding
    # events on plain mouse movement (mode 1003 would). SGR (1006) encoding
    # for coordinates beyond the 223-column/row limit of the legacy encoding.
    if {$::cfg_tui_mouse} { puts -nonewline "\033\[?1002h\033\[?1006h" }
}

proc tui-cleanup {} {
    # plain \033[0m (not tui-base-attr) so the final clear erases using the
    # terminal's OWN default colors, not a custom tui_color_fg/bg left active -
    # otherwise a forced background would still tint the shell after quitting.
    if {$::cfg_tui_mouse} { puts -nonewline "\033\[?1006l\033\[?1002l" }
    puts -nonewline "\033\[0m\033\[0 q\033\[?5l\033\[?2004l\033\[?25h\033\[2J\033\[H"
    flush stdout
    if {$::tui_stty ne ""} { catch {exec stty $::tui_stty <@stdin}
    } else                 { catch {exec stty sane <@stdin} }
}

set ::tui_size_cache {24 80}
set ::tui_size_n     14

proc tui-size {} {
    if {[incr ::tui_size_n] >= 15} {
        set ::tui_size_n 0
        if {![catch {scan [exec stty size <@stdin] "%d %d" r c}]} {
            set ::tui_size_cache [list $r $c]
        }
    }
    return $::tui_size_cache
}

proc tui-move {row col} { puts -nonewline "\033\[[expr {$row+1}];[expr {$col+1}]H" }

# Returns ANSI color escape for a named, numeric, or hex color.
# name: color name (black..white, bright_*), numeric 0-255 (in 256-color mode),
#       or #RRGGBB / RRGGBB hex (in truecolor mode — bypasses the terminal's own
#       palette entirely, so the exact RGB shown does not depend on its theme).
# is_bg: 1 for background, 0 for foreground.  Returns "" for unknown/empty.
# In 16-color mode: fg=30-37/90-97, bg=40-47/100-107.
# In 256-color mode (cfg_tui_256colors): fg=38;5;N, bg=48;5;N — brights always distinct.
# In truecolor mode (cfg_tui_truecolor): fg=38;2;R;G;B, bg=48;2;R;G;B.
proc tui-ansi-color {name is_bg} {
    if {$::cfg_tui_truecolor} {
        set hex [string trimleft $name "#"]
        if {[regexp {^[0-9A-Fa-f]{6}$} $hex]} {
            scan $hex "%2x%2x%2x" r g b
            return "\033\[[expr {$is_bg ? 48 : 38}];2;${r};${g};${b}m"
        }
    }
    switch [string tolower [string map {- _ " " _} $name]] {
        black          { set n 0 }
        red            { set n 1 }
        green          { set n 2 }
        yellow         { set n 3 }
        blue           { set n 4 }
        magenta        { set n 5 }
        cyan           { set n 6 }
        white          { set n 7 }
        bright_black - gray - grey { set n 8 }
        bright_red     { set n 9 }
        bright_green   { set n 10 }
        bright_yellow  { set n 11 }
        bright_blue    { set n 12 }
        bright_magenta { set n 13 }
        bright_cyan    { set n 14 }
        bright_white   { set n 15 }
        default {
            if {$::cfg_tui_256colors && [string is integer -strict $name] \
                    && $name >= 0 && $name <= 255} {
                set n $name
            } else { return "" }
        }
    }
    if {$::cfg_tui_256colors} {
        return "\033\[[expr {$is_bg ? 48 : 38}];5;${n}m"
    }
    set base [expr {$is_bg ? 40 : 30}]
    if {$n < 8} { return "\033\[[expr {$base + $n}]m" }
    return "\033\[[expr {$base + 60 + $n - 8}]m"
}

# Returns the escape for the configured base editor fg/bg (tui_color_fg/bg,
# _alt in light mode), or "" if neither is set - the terminal's own default
# colors, unchanged. Re-applied after every full "\033[0m" reset so a custom
# base color survives resets instead of reverting to the terminal's theme;
# also used before screen-clearing escapes so erased cells pick it up too
# (a terminal erases using whatever background is currently active).
proc tui-base-attr {} {
    if {!$::cfg_tui_colors} { return "" }
    set fg [expr {$::cfg_dark_mode ? $::cfg_tui_color_fg : $::cfg_tui_color_fg_alt}]
    set bg [expr {$::cfg_dark_mode ? $::cfg_tui_color_bg : $::cfg_tui_color_bg_alt}]
    set esc ""
    if {$fg ne ""} { append esc [tui-ansi-color $fg 0] }
    if {$bg ne ""} { append esc [tui-ansi-color $bg 1] }
    return $esc
}

proc tui-attr {a} {
    switch $a {
        bold     { puts -nonewline "\033\[1m" }
        heading  {
            set _col [expr {$::cfg_dark_mode ? $::cfg_tui_color_heading : $::cfg_tui_color_heading_alt}]
            if {$::cfg_tui_colors && $_col ne ""} {
                set _c [tui-ansi-color $_col 0]
                puts -nonewline "\033\[1m${_c}"
            } else {
                puts -nonewline "\033\[1m"
            }
        }
        dim-text {
            set _col [expr {$::cfg_dark_mode ? $::cfg_tui_color_comment : $::cfg_tui_color_comment_alt}]
            if {$::cfg_tui_colors && $_col ne ""} {
                set _c [tui-ansi-color $_col 0]
                if {$_c ne ""} { puts -nonewline $_c } else { puts -nonewline "\033\[2m" }
            } else {
                puts -nonewline "\033\[2m"
            }
        }
        markup-line {
            set _col [expr {$::cfg_dark_mode ? $::cfg_tui_color_markup : $::cfg_tui_color_markup_alt}]
            if {$::cfg_tui_colors && $_col ne ""} {
                set _c [tui-ansi-color $_col 0]
                if {$_c ne ""} { puts -nonewline $_c }
            }
        }
        dim      { puts -nonewline "\033\[2m" }
        underline { puts -nonewline "\033\[4m" }
        reverse  { puts -nonewline "\033\[7m" }
        sel {
            if {$::cfg_tui_colors && $::cfg_tui_color_sel_bg ne ""} {
                set _c [tui-ansi-color $::cfg_tui_color_sel_bg 1]
                if {$_c ne ""} { puts -nonewline "\033\[0m[tui-base-attr]${_c}"; return }
            }
            # In light mode (DECSCNM active), code 7 double-inverts back to normal appearance.
            # Add underline (code 4) as a mode-independent visible indicator.
            puts -nonewline [expr {$::cfg_dark_mode ? "\033\[7m" : "\033\[7;4m"}]
        }
        off      { puts -nonewline "\033\[0m[tui-base-attr]" }
    }
}

proc tui-parse-inline-spans {line} {
    set spans {}
    set llen [string length $line]
    foreach {tag re mlen marker} [list \
            bold          $::cached_bold_re          $::cached_bold_mlen          $::cfg_bold_marker \
            italic        $::cached_italic_re        $::cached_italic_mlen        $::cfg_italic_marker \
            underline     $::cached_underline_re     $::cached_underline_mlen     $::cfg_underline_marker \
            strikethrough $::cached_strikethrough_re $::cached_strikethrough_mlen $::cfg_strikethrough_marker] {
        if {$re eq "" || [string first $marker $line] < 0} continue
        set s 0
        while {[regexp -start $s -indices -- $re $line m]} {
            lassign $m a b
            set pre  [expr {$a > 0       ? [string index $line [expr {$a-1}]] : ""}]
            set post [expr {$b+1 < $llen ? [string index $line [expr {$b+1}]] : ""}]
            if {($pre eq "" || ![string is alnum $pre]) &&
                ($post eq "" || ![string is alnum $post]) &&
                ![string is space [string index $line [expr {$a+$mlen}]]] &&
                ![string is space [string index $line [expr {$b-$mlen}]]]} {
                lappend spans [list $a          [expr {$a+$mlen-1}]  marker]
                lappend spans [list [expr {$a+$mlen}] [expr {$b-$mlen}] $tag]
                lappend spans [list [expr {$b-$mlen+1}] $b            marker]
            }
            set s [expr {$b+1}]
        }
    }
    return $spans
}

proc tui-inline-esc {style in_sel} {
    set codes {}
    set color_esc ""
    set sel_esc   ""
    switch $style {
        bold          { lappend codes 1 }
        italic        { lappend codes 3 }
        underline     { lappend codes 4 }
        strikethrough -
        marker        { lappend codes 2 }
    }
    set _mcol [expr {$::cfg_dark_mode ? $::cfg_tui_color_markup : $::cfg_tui_color_markup_alt}]
    if {$::cfg_tui_colors && $_mcol ne "" && $style ne ""} {
        set color_esc [tui-ansi-color $_mcol 0]
    }
    if {$in_sel} {
        if {$::cfg_tui_colors && $::cfg_tui_color_sel_bg ne ""} {
            set sel_esc [tui-ansi-color $::cfg_tui_color_sel_bg 1]
        } else {
            lappend codes 7
            if {!$::cfg_dark_mode} { lappend codes 4 }
        }
    }
    if {$codes eq {} && $color_esc eq "" && $sel_esc eq ""} { return "" }
    set esc [expr {$codes ne {} ? "\033\[[join $codes {;}]m" : ""}]
    return "${esc}${color_esc}${sel_esc}"
}

proc tui-render-inline-seg {seg scol spans sf st} {
    set slen [string length $seg]
    set char_style [lrepeat $slen ""]
    foreach sp $spans {
        lassign $sp sa sb stype
        for {set k [expr {max(0, $sa-$scol)}]} {$k <= [expr {min($slen-1, $sb-$scol)}]} {incr k} {
            if {[lindex $char_style $k] eq ""} { lset char_style $k $stype }
        }
    }
    set result ""
    set prev_esc ""
    for {set k 0} {$k < $slen} {incr k} {
        set in_sel [expr {$sf >= 0 && $k >= $sf && $k < $st}]
        set esc [tui-inline-esc [lindex $char_style $k] $in_sel]
        if {$esc ne $prev_esc} {
            if {$prev_esc ne ""} { append result "\033\[0m[tui-base-attr]" }
            if {$esc ne ""} { append result $esc }
            set prev_esc $esc
        }
        append result [string index $seg $k]
    }
    if {$prev_esc ne ""} { append result "\033\[0m[tui-base-attr]" }
    puts -nonewline $result
}

proc tui-fill {row text cols} {
    tui-move $row 0
    set text [string range $text 0 [expr {$cols-1}]]
    puts -nonewline "${text}[string repeat { } [expr {$cols - [string length $text]}]]"
}

proc tui-bar {row left right cols {center ""}} {
    if {$::cfg_tui_colors && ($::cfg_tui_color_bar_bg ne "" || $::cfg_tui_color_bar_fg ne "")} {
        puts -nonewline "\033\[0m"
        puts -nonewline [tui-ansi-color $::cfg_tui_color_bar_bg 1]
        puts -nonewline [tui-ansi-color $::cfg_tui_color_bar_fg 0]
    } else {
        tui-attr reverse
    }
    set llen [string length $left]
    set rlen [string length $right]
    set clen [string length $center]
    if {$clen > 0} {
        set cstart [expr {($cols - $clen) / 2}]
        set gap1   [expr {max(0, $cstart - $llen)}]
        set gap2   [expr {max(0, $cols - $llen - $gap1 - $clen - $rlen)}]
        set txt "${left}[string repeat { } $gap1]${center}[string repeat { } $gap2]${right}"
    } else {
        set gap [expr {max(0, $cols - $llen - $rlen)}]
        set txt "${left}[string repeat { } $gap]${right}"
    }
    tui-fill $row $txt $cols
    tui-attr off
}

proc tui-help {row text cols {zone left}} {
    tui-attr dim
    switch $zone {
        right  {
            set pad [expr {max(0, $cols - [string length $text] - 1)}]
            tui-fill $row "[string repeat { } $pad]$text " $cols
        }
        center {
            set pad [expr {max(0, ($cols - [string length $text]) / 2)}]
            tui-fill $row "[string repeat { } $pad]$text" $cols
        }
        default { tui-fill $row " $text" $cols }
    }
    tui-attr off
}

proc tui-help-dialog {rows cols wc cc {sel_wc -1} {sel_cc -1} {wc_nc -1} {cursor_pct -1} {cc_before -1}} {
    set lbl_save   $::cfg_lbl_save;   set lbl_close  $::cfg_lbl_close
    set lbl_undo   $::cfg_lbl_undo;   set lbl_selall $::cfg_lbl_sel_all
    set lbl_sticky $::cfg_lbl_sticky; set lbl_copy   $::cfg_lbl_copy
    set lbl_find   $::cfg_lbl_find;   set lbl_cut    [key-label $::cfg_key_cut]
    set lbl_repl   $::cfg_lbl_replace; set lbl_paste $::cfg_lbl_paste
    set lbl_goto   $::cfg_lbl_goto;   set lbl_lnum   $::cfg_lbl_line_nums
    set lbl_open   $::cfg_lbl_open;   set lbl_toc    $::cfg_lbl_toc
    set lbl_help   $::cfg_lbl_help
    set lbl_redo   $::cfg_lbl_redo;   set lbl_tw     $::cfg_lbl_typewriter
    set _ts [clock seconds]
    set _e ""
    # two-column line: key(10) + action(19) | key(10) + action
    set f2 "  %-10s %-19s%-10s %s"
    # Each entry: {text inv} - inv=1 renders in reverse video
    set lines [list \
        [list "  WrithDeck" 1] \
        [list "  $::version" 0] \
        [list "" 0] \
        [list "  [t help_date_time]" 1] \
        [list [format "  [t help_cur_time]" \
            [clock format $_ts -format "%H:%M:%S"] \
            [clock format $_ts -format "%Y-%m-%d"]] 0] \
        [list "" 0] \
    ]
    if {$sel_wc >= 0} {
        lappend lines [list "  [t help_sel_info]" 1]
        lappend lines [list [format "  [t help_words_chars]" $sel_wc $sel_cc] 0]
        lappend lines [list "" 0]
    }
    set hm $::cfg_heading_marker
    set fb "  %-14s %s"
    if {$wc > 0} {
        set _today_wc [daily-today $wc]
        set _goal_str [expr {$::cfg_word_goal > 0 ? " / $::cfg_word_goal" : ""}]
        lappend lines \
            [list "  [t help_file_info]" 1] \
            [list [format "  [t help_words_chars]" $wc $cc] 0]
        if {$wc_nc >= 0} {
            lappend lines [list [format "  [t help_words_no_comments]" $wc_nc] 0]
        }
        if {$cursor_pct >= 0} {
            lappend lines [list [format "  [t help_cursor_pct]" $cc_before $cursor_pct] 0]
        }
        lappend lines \
            [list "  [t br_stats_today]: +${_today_wc}${_goal_str}" 0] \
            [list "" 0]
    }
    lappend lines \
        [list "  EDITOR" 1] \
        [list "" 0] \
        [list [format $f2 $lbl_save   [t help_k_save]    $lbl_undo   [t help_k_undo]]    0] \
        [list [format $f2 $_e         $_e                $lbl_redo   [t help_k_redo]]    0] \
        [list [format $f2 $lbl_close  [t help_k_close]   $lbl_selall [t help_k_sel_all]] 0] \
        [list [format $f2 $lbl_sticky [t help_k_sticky]  $lbl_copy   [t help_k_copy]]   0] \
        [list [format $f2 $lbl_find   [t help_k_find]    $lbl_cut    [t help_k_cut]]    0] \
        [list [format $f2 $::cfg_lbl_find_prev [t help_k_find_prev] $_e $_e]          0] \
        [list [format $f2 $lbl_repl   [t help_k_replace] $lbl_paste  [t help_k_paste]]  0] \
        [list [format $f2 $lbl_goto   [t help_k_goto]    $lbl_lnum   [t help_k_lnum]]   0] \
        [list [format $f2 $lbl_open   [t help_k_open]    $lbl_tw     [t help_k_typewriter]] 0] \
        [list "" 0] \
        [list [format "  %-16s %s" [t help_k_ctrl_arrows] ""] 0] \
        [list [format "  %-16s %s" $lbl_toc  [t help_k_toc]]  0] \
        [list [format "  %-16s %s" $::cfg_lbl_workspace [t help_k_workspace]] 0] \
        [list [format "  %-16s %s" $lbl_help [t help_k_help]] 0] \
        [list "" 0] \
        [list "  BROWSER" 1] \
        [list "" 0] \
        [list [format $fb "Enter"          "Open file"]                0] \
        [list [format $fb "n"              "New file"]                 0] \
        [list [format $fb "t"              "Scratchpad"]               0] \
        [list [format $fb "f"              "Toggle favorite"]          0] \
        [list [format $fb "b"              "Backup (backups/ folder)"] 0] \
        [list [format $fb "i"              "Show full path"]           0] \
        [list [format $fb "d"              "Delete"]                   0] \
        [list [format $fb "r"              "Rename"]                   0] \
        [list [format $fb $lbl_toc         "Browser sections"]         0] \
        [list [format $fb $lbl_open        "Open any file"]            0] \
        [list [format $fb "h / $lbl_help"  "Help"]                     0] \
        [list [format $fb "q / Ctrl+Q"     "Quit"]                     0] \
        [list "" 0]
    set h [llength $lines]
    set w 60
    set left   [expr {max(0, ($cols - $w) / 2)}]
    set usable [expr {$rows - 2}]
    set scroll 0

    puts -nonewline "\033\[2J\033\[H"; flush stdout

    while 1 {
        set max_scroll [expr {max(0, $h - $usable)}]
        puts -nonewline "\033\[H"
        for {set i 0} {$i < $usable} {incr i} {
            set li [expr {$scroll + $i}]
            set row_y [expr {$i + 1}]
            if {$li < $h} {
                tui-move $row_y $left
                lassign [lindex $lines $li] txt inv
                if {$inv} { tui-attr reverse }
                puts -nonewline "[string range $txt 0 [expr {$w-1}]]\033\[K"
                if {$inv} { tui-attr off }
            } else {
                tui-move $row_y 0; puts -nonewline "\033\[K"
            }
        }
        set hint [expr {$max_scroll > 0 ? "  Up/Dn scroll   q / Ctrl+H  close" : "  q / Ctrl+H  close"}]
        tui-bar [expr {$rows-1}] $hint "" $cols
        flush stdout
        set key [tui-getch]
        if {$key eq "q" || $key eq $::cfg_tui_help || $key eq "ESC"} break
        if {$key eq "UP"   && $scroll > 0}            { incr scroll -1 }
        if {$key eq "DOWN" && $scroll < $max_scroll}  { incr scroll  1 }
    }
}

proc tui-getch {{timeout -1}} {
    set _block 0
    if {$timeout < 0} {
        if {$::timer_active && $::cfg_chrono_show} {
            set timeout 50
        } else {
            set _block 1
            set timeout 0
        }
    }
    chan configure stdin -blocking 0
    set raw [read stdin 1]
    chan configure stdin -blocking 1
    if {$raw eq ""} {
        if {$timeout > 0} {
            after $timeout
            chan configure stdin -blocking 0
            set raw [read stdin 1]
            chan configure stdin -blocking 1
        } elseif {$_block} {
            set raw [read stdin 1]
        }
        if {$raw eq ""} { return "" }
    }
    scan $raw %c b
    if {$b == 27} {
        # Read escape sequence byte by byte
        set seq ""
        chan configure stdin -blocking 0; set ch [read stdin 1]; chan configure stdin -blocking 1
        if {$ch eq ""} { return ESC }
        append seq $ch
        switch -- $ch {
            O {
                # SS3 sequence (xterm F1-F4): read one more byte
                chan configure stdin -blocking 0; set ch2 [read stdin 1]; chan configure stdin -blocking 1
                if {$ch2 ne ""} { append seq $ch2 }
            }
            {[} {
                # CSI sequence: read until letter or ~
                while {[string length $seq] < 20} {
                    chan configure stdin -blocking 0; set ch [read stdin 1]; chan configure stdin -blocking 1
                    if {$ch eq ""} break
                    append seq $ch
                    if {[regexp {[A-Za-z~]} $ch]} break
                }
            }
        }
        # bracketed paste: \x1b[200~ ... pasted text ... \x1b[201~
        if {[string range $seq 0 4] eq "\[200~"} {
            set pasted [string range $seq 5 end]
            while 1 {
                set ch [read stdin 1]
                if {$ch eq ""} break
                append pasted $ch
                if {[string range $pasted end-5 end] eq "\x1b\[201~"} {
                    set pasted [string range $pasted 0 end-6]
                    break
                }
            }
            return "PASTE:$pasted"
        }
        # SGR mouse report: ESC [ < Cb ; Cx ; Cy (M|m) - Cb bit 32 (0x20) set
        # marks a drag (motion while a button is held, mode 1002); bits 64/65
        # in the low 2 bits together with the 64 flag mark the wheel; M/m
        # marks press/release. Coordinates are 1-based - convert to 0-based.
        if {[regexp {^\[<(\d+);(\d+);(\d+)([Mm])$} $seq -> cb cx_ cy_ pr]} {
            set ::tui_mouse_col [expr {$cx_ - 1}]
            set ::tui_mouse_row [expr {$cy_ - 1}]
            set ::tui_mouse_btn [expr {$cb & 3}]
            if {$cb & 64} {
                set ::tui_mouse_type [expr {($cb & 1) ? "wheeldown" : "wheelup"}]
            } elseif {$cb & 32} {
                set ::tui_mouse_type "drag"
            } else {
                set ::tui_mouse_type [expr {$pr eq "M" ? "press" : "release"}]
            }
            return MOUSE
        }
        # Ctrl+Shift+letter, only reported by terminals using extended key
        # encodings (CSI u, or xterm modifyOtherKeys); others send Ctrl+letter
        if {[regexp {^\[(\d+);6u$} $seq -> code] || [regexp {^\[27;6;(\d+)~$} $seq -> code]} {
            if {($code >= 65 && $code <= 90) || ($code >= 97 && $code <= 122)} {
                return "CTRL-SHIFT-[string toupper [format %c $code]]"
            }
        }
        switch -exact -- "\x1b$seq" {
            "\x1b\[A"     { return UP    }  "\x1b\[B"     { return DOWN  }
            "\x1b\[C"     { return RIGHT }  "\x1b\[D"     { return LEFT  }
            "\x1b\[H"     { return HOME  }  "\x1b\[F"     { return END   }
            "\x1b\[1~"    { return HOME  }  "\x1b\[4~"    { return END   }
            "\x1b\[3~"    { return DC    }  "\x1b\[5~"    { return PPAGE }
            "\x1b\[6~"    { return NPAGE }
            "\x1b\[11~"   { return F1    }  "\x1b\[12~"   { return F2    }
            "\x1b\[13~"   { return F3    }  "\x1b\[14~"   { return F4    }
            "\x1b\[15~"   { return F5    }  "\x1b\[17~"   { return F6    }
            "\x1b\[18~"   { return F7    }  "\x1b\[19~"   { return F8    }
            "\x1b\[20~"   { return F9    }  "\x1b\[21~"   { return F10   }
            "\x1b\[23~"   { return F11   }  "\x1b\[24~"   { return F12   }
            "\x1bOA"      { return UP    }  "\x1bOB"      { return DOWN  }
            "\x1bOC"      { return RIGHT }  "\x1bOD"      { return LEFT  }
            "\x1bOH"      { return HOME  }  "\x1bOF"      { return END   }
            "\x1bOP"      { return F1    }  "\x1bOQ"      { return F2    }
            "\x1bOR"      { return F3    }  "\x1bOS"      { return F4    }
            "\x1b\[\[A"   { return F1    }  "\x1b\[\[B"   { return F2    }
            "\x1b\[\[C"   { return F3    }  "\x1b\[\[D"   { return F4    }
            "\x1b\[\[E"   { return F5    }
            "\x1b\[1;2A"  { return SHIFT-UP    }
            "\x1b\[1;2B"  { return SHIFT-DOWN  }
            "\x1b\[1;2C"  { return SHIFT-RIGHT }
            "\x1b\[1;2D"  { return SHIFT-LEFT  }
            "\x1b\[1;2H"  { return SHIFT-HOME  }
            "\x1b\[1;2F"  { return SHIFT-END   }
            "\x1b\[7;2~"  { return SHIFT-HOME  }
            "\x1b\[8;2~"  { return SHIFT-END   }
            "\x1b\[a"     { return SHIFT-UP    }
            "\x1b\[b"     { return SHIFT-DOWN  }
            "\x1b\[c"     { return SHIFT-RIGHT }
            "\x1b\[d"     { return SHIFT-LEFT  }
            "\x1b\[1;5A"  { return CTRL-UP    }
            "\x1b\[1;5B"  { return CTRL-DOWN  }
            "\x1b\[1;5C"  { return CTRL-RIGHT }
            "\x1b\[1;5D"  { return CTRL-LEFT  }
            "\x1b\[5A"    { return CTRL-UP    }
            "\x1b\[5B"    { return CTRL-DOWN  }
            "\x1b\[5C"    { return CTRL-RIGHT }
            "\x1b\[5D"    { return CTRL-LEFT  }
            "\x1b\[1;3A"  { return CTRL-UP    }
            "\x1b\[1;3B"  { return CTRL-DOWN  }
            "\x1b\[1;3C"  { return CTRL-RIGHT }
            "\x1b\[1;3D"  { return CTRL-LEFT  }
            "\x1bb"       { return CTRL-LEFT  }
            "\x1bf"       { return CTRL-RIGHT }
            "\x1bt"       { return ALT-t }
            "\x1bT"       { return ALT-T }
        }
        return ESC
    }
    # UTF-8 multi-byte
    if {$b >= 0xC0 && $b < 0xE0} {
        return [encoding convertfrom utf-8 "${raw}[read stdin 1]"]
    } elseif {$b >= 0xE0 && $b < 0xF0} {
        return [encoding convertfrom utf-8 "${raw}[read stdin 2]"]
    } elseif {$b >= 0xF0} {
        return [encoding convertfrom utf-8 "${raw}[read stdin 3]"]
    }
    if {$b == 127} { return BACKSPACE }
    if {$b == 13  || $b == 10} { return ENTER }
    if {$b == 9}               { return TAB }
    # >>> DOS-ONLY (stripped from non-DOS builds by the Makefile - see CLAUDE.build.md)
    # DOS extended keys: null byte followed by BIOS scan code.
    # On DOS, 0x08 is also the Backspace key (same byte as Ctrl-H); remap it.
    if {$::tcl_platform(os) eq "msdosdjgpp"} {
        if {$b == 8} { return BACKSPACE }
        if {$b == 0} {
            set sc [read stdin 1]
            if {$sc eq ""} { return "" }
            scan $sc %c sc_b
            switch -- $sc_b {
                72 { return UP    }  80 { return DOWN  }
                75 { return LEFT  }  77 { return RIGHT }
                71 { return HOME  }  79 { return END   }
                73 { return PPAGE }  81 { return NPAGE }
                83 { return DC    }
                59 { return F1    }  60 { return F2    }
                61 { return F3    }  62 { return F4    }
                63 { return F5    }  64 { return F6    }
                65 { return F7    }  66 { return F8    }
                67 { return F9    }  68 { return F10   }
                133 { return F11  }  134 { return F12  }
                default { return "" }
            }
        }
    }
    # <<< DOS-ONLY
    return [format %c $b]
}

# -- Search --------------------------------------------------------------------

# Next occurrence of term (case-insensitive) after (dir 1) or before (dir -1)
# the cursor, wrapping around the document. cy is 1-based. Returns {cy cx}, or
# {} when the term is absent.
proc tui-find-pos {lines term cy cx dir} {
    set term [string tolower $term]
    set n [llength $lines]
    # n+1 passes: the cursor line is visited again after wrapping
    for {set i 0} {$i <= $n} {incr i} {
        set li [expr {($cy - 1 + $dir * $i + $n) % $n + 1}]
        set l  [string tolower [lindex $lines [expr {$li - 1}]]]
        if {$dir > 0} {
            set idx [string first $term $l [expr {$i == 0 ? $cx + 1 : 0}]]
        } else {
            # last match starting before the cursor (first pass) or anywhere
            set limit [expr {$i == 0 ? $cx : [string length $l]}]
            set idx -1
            set p [string first $term $l]
            while {$p >= 0 && $p < $limit} {
                set idx $p
                set p [string first $term $l [expr {$p + 1}]]
            }
        }
        if {$idx >= 0} { return [list $li $idx] }
    }
    return {}
}

# -- Word wrap -----------------------------------------------------------------

proc tui-wrap-line {line width} {
    set len [string length $line]
    if {$width <= 0} { return [list [list 0 $len]] }
    if {$len == 0}   { return [list [list 0 0]] }
    set segs {}; set pos 0
    while {$pos < $len} {
        if {$len - $pos <= $width} { lappend segs [list $pos $len]; break }
        set ce [expr {$pos + $width}]
        set sub [string range $line $pos [expr {$ce-1}]]
        set lsp -1
        for {set i [expr {[string length $sub]-1}]} {$i >= 0} {incr i -1} {
            if {[string index $sub $i] eq " "} { set lsp $i; break }
        }
        if {$lsp > 0} {
            set ba [expr {$pos+$lsp}]; lappend segs [list $pos $ba]; set pos [expr {$ba+1}]
        } else { lappend segs [list $pos $ce]; set pos $ce }
    }
    return $segs
}

proc tui-build-layout {lines width cacheVar} {
    upvar 1 $cacheVar cache
    set vrows {}; set ish {}; set isd {}
    set new_cache [lrepeat [llength $lines] ""]
    set li 0
    foreach line $lines {
        set entry [lindex $cache $li]
        if {$entry ne "" && [lindex $entry 4] == $width && [lindex $entry 0] eq $line} {
            set segs  [lindex $entry 1]
            set is_h  [lindex $entry 2]
            set is_d  [lindex $entry 3]
            set spans [lindex $entry 5]          ;# may be empty on first pass
            lset new_cache $li [list $line $segs $is_h $is_d $width $spans]
        } else {
            set segs [tui-wrap-line $line $width]
            set is_h [expr {[parse-heading $line] ne ""}]
            set is_d [parse-comment $line]
            lset new_cache $li [list $line $segs $is_h $is_d $width {}]  ;# spans lazy
        }
        set lnum [expr {$li + 1}]
        foreach seg $segs {
            lappend vrows [list $lnum [lindex $seg 0] [lindex $seg 1]]
        }
        lappend ish $is_h
        lappend isd $is_d
        incr li
    }
    set cache $new_cache
    return [list $vrows $ish $isd]
}

proc tui-patch-vrows {dl} {
    upvar 1 lines lines vrows vrows ish_cache ish_cache isd_cache isd_cache \
            layout_cache layout_cache tw tw dirty_line dirty_line
    set idx [expr {$dl - 1}]
    set line [lindex $lines $idx]
    set old_entry [lindex $layout_cache $idx]
    if {$old_entry eq "" || [lindex $old_entry 4] != $tw} { return 0 }
    if {[lindex $old_entry 0] eq $line} { set dirty_line -1; return 1 }
    set old_nrows [llength [lindex $old_entry 1]]
    set new_segs  [tui-wrap-line $line $tw]
    set is_h      [expr {[parse-heading $line] ne ""}]
    set is_d      [parse-comment $line]
    set spans     [tui-parse-inline-spans $line]
    # binary search for first vrow belonging to line dl
    set n [llength $vrows]; set lo 0; set hi [expr {$n-1}]; set vs -1
    while {$lo <= $hi} {
        set mid [expr {($lo+$hi)/2}]
        if {[lindex [lindex $vrows $mid] 0] < $dl} { set lo [expr {$mid+1}] } \
        else { set vs $mid; set hi [expr {$mid-1}] }
    }
    if {$vs < 0} { return 0 }
    set new_entries {}
    foreach seg $new_segs { lappend new_entries [list $dl [lindex $seg 0] [lindex $seg 1]] }
    set vrows [lreplace $vrows $vs [expr {$vs+$old_nrows-1}] {*}$new_entries]
    lset layout_cache $idx [list $line $new_segs $is_h $is_d $tw $spans]
    lset ish_cache $idx $is_h
    lset isd_cache $idx $is_d
    set dirty_line -1
    return 1
}

# Raw column (within $rl) of a click at expanded display column $dcol inside
# visual segment [$scol,$ecol) - the reverse of the raw->expanded mapping the
# draw loop uses for selection highlighting (tabs expand to 4 display cells).
proc tui-mouse-hit-col {rl scol ecol dcol} {
    set vcol 0
    for {set i $scol} {$i < $ecol} {incr i} {
        set w [expr {[string index $rl $i] eq "\t" ? 4 : 1}]
        if {$vcol + $w > $dcol} { return $i }
        incr vcol $w
    }
    return $ecol
}

proc tui-l2v {vrows cy cx} {
    set n [llength $vrows]
    if {$n == 0} { return {0 0} }
    # binary search: find first vrow with li >= cy
    set lo 0; set hi [expr {$n - 1}]
    while {$lo < $hi} {
        set mid [expr {($lo + $hi) / 2}]
        if {[lindex [lindex $vrows $mid] 0] < $cy} { set lo [expr {$mid + 1}] } \
        else { set hi $mid }
    }
    for {set vi $lo} {$vi < $n} {incr vi} {
        lassign [lindex $vrows $vi] li scol ecol
        if {$li > $cy} break
        if {$li == $cy && $scol <= $cx && $cx <= $ecol} {
            set nx [expr {$vi+1}]
            if {$cx == $ecol && $ecol > $scol && $nx < $n \
                    && [lindex [lindex $vrows $nx] 0] == $li \
                    && [lindex [lindex $vrows $nx] 1] <= $cx} continue
            return [list $vi [expr {$cx - $scol}]]
        }
    }
    lassign [lindex $vrows [expr {$n-1}]] li scol ecol
    return [list [expr {$n-1}] [expr {max(0, min($cx-$scol, $ecol-$scol))}]]
}

proc tui-v2l {vrows vi scx} {
    set n [llength $vrows]
    if {$n == 0} { return {1 0} }
    set vi [expr {max(0, min($vi, $n-1))}]
    lassign [lindex $vrows $vi] li scol ecol
    return [list $li [expr {$scol + max(0, min($scx, $ecol-$scol))}]]
}

# -- TUI helpers ---------------------------------------------------------------

# dirVar (optional) turns the prompt into a search field: the caller's variable
# holds the direction (1 forward, -1 backward), Up/Down change it, and the two
# search keys validate the prompt in their own direction.
proc tui-prompt {label rows cols {dirVar ""}} {
    if {$dirVar ne ""} { upvar 1 $dirVar dir }
    set buf ""
    set ::tui_escaped 0
    # On DOS cooked mode, the triggering key (e.g. 'n') was sent with a
    # trailing CR+LF that still sits in stdin.  Skip all leading ENTERs until
    # the first real keystroke so the prompt doesn't close immediately.
    # ESC still cancels at any point.
    set skip_leading_enters 0
    # >>> DOS-ONLY (stripped from non-DOS builds by the Makefile - see CLAUDE.build.md)
    set skip_leading_enters [expr {$::tcl_platform(os) eq "msdosdjgpp"}]
    # <<< DOS-ONLY
    while 1 {
        set d " $label$buf"
        if {$dirVar ne ""} {
            set d " $label [expr {$dir < 0 ? {<-} : {->}}] (Up/Down): $buf"
        }
        tui-bar [expr {$rows-1}] $d "" $cols
        puts -nonewline "\033\[?25h"; tui-move [expr {$rows-1}] [string length $d]; flush stdout
        set k [tui-getch]; puts -nonewline "\033\[?25l"
        if {$skip_leading_enters} {
            if {$k eq "ENTER"} { continue }
            set skip_leading_enters 0
        }
        if {$dirVar ne ""} {
            if {$k eq $::cfg_tui_find}      { set dir 1;  return $buf }
            if {$k eq $::cfg_tui_find_prev} { set dir -1; return $buf }
            if {$k eq "UP"}   { set dir -1; continue }
            if {$k eq "DOWN"} { set dir 1;  continue }
            # other control tokens must not end up in the search term
            if {[string length $k] > 1 && [regexp {^[A-Z][A-Z0-9:-]+} $k]
                    && $k ni {ESC ENTER BACKSPACE MOUSE}} continue
        }
        switch -- $k {
            ESC       { set ::tui_escaped 1; return "" }
            ENTER     { return $buf }
            BACKSPACE { set buf [string range $buf 0 end-1] }
            MOUSE     { }
            default   { if {[string length $k] == 1 || [string length $k] > 1} { append buf $k } }
        }
    }
}

proc tui-confirm {msg rows cols} {
    if {$::cfg_console_center_alert} {
        set line "  $msg (y/n)  "
        set w [string length $line]
        set row [expr {$rows / 2}]
        set lcol [expr {max(0, ($cols - $w) / 2)}]
        foreach r [list [expr {$row-1}] $row [expr {$row+1}]] {
            tui-move $r 0; puts -nonewline "\033\[2K"
        }
        tui-move $row $lcol
        tui-attr reverse; puts -nonewline $line; tui-attr off
    } else {
        tui-bar [expr {$rows-1}] " $msg (y/n)" "" $cols
    }
    flush stdout
    while 1 {
        set k [tui-getch]
        if {$k in {y Y}} { return 1 }
        if {$k in {n N ESC}} { return 0 }
    }
}

proc tui-yesnocancel {msg rows cols} {
    if {$::cfg_console_center_alert} {
        set line "  $msg  "
        set w [string length $line]
        set row [expr {$rows / 2}]
        set lcol [expr {max(0, ($cols - $w) / 2)}]
        foreach r [list [expr {$row-1}] $row [expr {$row+1}]] {
            tui-move $r 0; puts -nonewline "\033\[2K"
        }
        tui-move $row $lcol
        tui-attr reverse; puts -nonewline $line; tui-attr off
    } else {
        tui-bar [expr {$rows-1}] " $msg" "" $cols
    }
    flush stdout
    while 1 {
        set k [tui-getch]
        if {$k in {y Y o O}} { return yes }
        if {$k in {n N}}     { return no }
        if {$k in {c C ESC}} { return cancel }
    }
}

proc tui-active-dir {entries cfi} {
    set i [expr {$cfi >= 0 ? $cfi : 0}]
    while {$i >= 0} {
        lassign [lindex $entries $i] type dir
        if {$type eq "header"} { return [expr {$dir ne "" ? $dir : $::DOCS_DIR_DEFAULT}] }
        incr i -1
    }
    return $::DOCS_DIR_DEFAULT
}

# -- Clipboard ----------------------------------------------------------------

set ::tui_clipboard ""

proc tui-copy {text} {
    set ::tui_clipboard $text
    foreach cmd {
        {xclip -selection clipboard}
        {xsel --clipboard --input}
        {wl-copy}
    } {
        if {![catch { set fh [open "| $cmd" w]; puts -nonewline $fh $text; close $fh }]} return
    }
}

proc tui-paste {} {
    foreach cmd {
        {xclip -selection clipboard -o}
        {xsel --clipboard --output}
        {wl-paste --no-newline}
    } {
        if {![catch {set r [exec {*}$cmd]}]} { return $r }
    }
    return $::tui_clipboard
}

# -- Selection helpers ---------------------------------------------------------

proc tui-sel-range {anchor cy cx} {
    if {$anchor eq ""} { return {} }
    lassign $anchor aly alx
    if {$aly < $cy || ($aly == $cy && $alx <= $cx)} {
        return [list $aly $alx $cy $cx]
    }
    return [list $cy $cx $aly $alx]
}

proc tui-sel-text {lines anchor cy cx} {
    set r [tui-sel-range $anchor $cy $cx]
    if {$r eq {}} { return "" }
    lassign $r sly scx ely ecx
    set out {}
    for {set li $sly} {$li <= $ely} {incr li} {
        set l [lindex $lines [expr {$li-1}]]
        if {$li == $sly && $li == $ely} {
            lappend out [string range $l $scx [expr {$ecx-1}]]
        } elseif {$li == $sly} {
            lappend out [string range $l $scx end]
        } elseif {$li == $ely} {
            lappend out [string range $l 0 [expr {$ecx-1}]]
        } else {
            lappend out $l
        }
    }
    return [join $out "\n"]
}

# The selected text if it is exactly one word (no whitespace, single line),
# else "" - used to pre-fill the synonym search when a single word is
# selected; a multi-word selection deliberately falls back to prompting
# (see the synonyms 'y' case in tui-analyse-dialog).
proc tui-sel-single-word {lines sel_anchor cy cx} {
    if {$sel_anchor eq ""} { return "" }
    set txt [tui-sel-text $lines $sel_anchor $cy $cx]
    if {$txt eq "" || [regexp {\s} $txt]} { return "" }
    return $txt
}

proc tui-sel-delete {lines anchor cy cx} {
    set r [tui-sel-range $anchor $cy $cx]
    if {$r eq {}} { return [list $lines $cy $cx] }
    lassign $r sly scx ely ecx
    set pre  [string range [lindex $lines [expr {$sly-1}]] 0 [expr {$scx-1}]]
    set post [string range [lindex $lines [expr {$ely-1}]] $ecx end]
    set new  [lreplace $lines [expr {$sly-1}] [expr {$ely-1}] "${pre}${post}"]
    return [list $new $sly $scx]
}

# -- TUI Browser ---------------------------------------------------------------

proc tui-push-undo {} {
    upvar 1 undo_stack undo_stack redo_stack redo_stack lines lines cy cy cx cx
    lappend undo_stack [list $lines $cy $cx]
    if {[llength $undo_stack] > 100} { set undo_stack [lrange $undo_stack end-99 end] }
    set redo_stack {}
}

proc tui-mark-dirty {} {
    upvar 1 dirty dirty wc_dirty wc_dirty wrap_dirty wrap_dirty dirty_line dirty_line
    set dirty 1; set wc_dirty 1; set wrap_dirty 1; set dirty_line -1
}

proc tui-mark-line-dirty {} {
    upvar 1 dirty dirty wc_dirty wc_dirty wrap_dirty wrap_dirty dirty_line dirty_line \
            cy cy wc_cached wc_cached cc_cached cc_cached layout_cache layout_cache lines lines
    set dirty 1
    if {!$wrap_dirty} { set dirty_line $cy }
    if {!$wc_dirty} {
        set idx [expr {$cy - 1}]
        set old_entry [lindex $layout_cache $idx]
        if {$old_entry ne ""} {
            set old_line [lindex $old_entry 0]
            set new_line [lindex $lines $idx]
            incr wc_cached [expr {[llength [regexp -all -inline {\S+} $new_line]] \
                                 - [llength [regexp -all -inline {\S+} $old_line]]}]
            incr cc_cached [expr {[string length $new_line] - [string length $old_line]}]
        } else { set wc_dirty 1 }
    }
}

proc tui-compute-wc {} {
    upvar 1 lines lines wc_cached wc_cached cc_cached cc_cached wc_dirty wc_dirty
    set wc_cached 0; set cc_cached 0
    foreach l $lines {
        incr wc_cached [llength [regexp -all -inline {\S+} $l]]
        incr cc_cached [string length $l]
    }
    set wc_dirty 0
}

# Raw text from the start of the document up to (cy,cx), shared by
# tui-words-before-cursor and the help dialog's chars-before-cursor stat.
proc tui-text-before-cursor {lines cy cx} {
    set text ""
    if {$cy > 1} { append text [join [lrange $lines 0 [expr {$cy-2}]] "\n"] "\n" }
    append text [string range [lindex $lines [expr {$cy-1}]] 0 [expr {$cx-1}]]
    return $text
}

# Word count from the start of the document up to (cy,cx), counted the same
# way as tui-compute-wc (raw \S+ split, no comment-stripping) so a
# words-before/total-words percentage is meaningful.
proc tui-words-before-cursor {lines cy cx} {
    return [llength [regexp -all -inline {\S+} [tui-text-before-cursor $lines $cy $cx]]]
}

# {pct cc wc} for the cursor_percent/cursor_chars/cursor_words status bar
# tokens - pct is words-before/total-words (0 for an empty document), same
# basis as the ctrl+h help dialog's cursor position stat.
#
# Throttled (see cstat-due in common.tcl): the scan of everything above the cursor
# runs at most every ::cfg_cursor_stats_interval seconds, `key` (document) tells the
# cache when to start over, and ::cstat_stale asks the input loop to wake up so the
# value is refreshed once the interval has elapsed even if no key is pressed.
proc tui-cursor-stats {lines cy cx wc_total {key ""}} {
    if {[cstat-due $key]} {
        set t0 [cstat-now]
        set text [tui-text-before-cursor $lines $cy $cx]
        set cc [string length $text]
        set wc [regexp -all {\S+} $text]
        cstat-store $key $t0 $cc $wc
    } else {
        lassign $::cstat_val cc wc
        set ::cstat_stale 1
    }
    set pct [expr {$wc_total > 0 ? round($wc * 100.0 / $wc_total) : 0}]
    return [list $pct $cc $wc]
}

proc tui-browser {} {
    set sel 0; set scroll 0; set msg ""
    set cwd ""
    set fmode 0    ;# incremental filter typing mode ("/" key)
    set prev_rows -1; set prev_cols -1
    while 1 {
        set ::tui_size_n 14
        lassign [tui-size] rows cols
        if {$rows != $prev_rows || $cols != $prev_cols} {
            set prev_rows $rows; set prev_cols $cols
        }
        # build entries
        set _subnav [expr {[info procs list-subdirs] ne "" && $::cfg_browser_subdirs}]
        set entries {}; set fcount 0
        set shown {}
        if {$_subnav && $cwd ne ""} {
            lappend entries [list header $cwd ""]
            foreach e [nav-dir-entries $cwd] {
                lassign $e etype edir ename
                if {$etype eq "file"} {
                    if {![br-filter-match $ename]} continue
                    incr fcount
                }
                lappend entries $e
            }
        } else {
            foreach dir [br-dirs] {
                foreach f [list-docs $dir] { lappend shown [file join $dir $f] }
            }
            foreach e [build-extra-entries $shown] {
                if {[lindex $e 0] in {favorite recent} && ![br-filter-match [lindex $e 2]]} continue
                lappend entries $e
            }
            foreach dir [br-dirs] {
                lappend entries [list header $dir ""]
                if {$_subnav} {
                    foreach d [list-subdirs $dir] { lappend entries [list dir $dir $d] }
                }
                foreach f [list-docs $dir] {
                    if {![br-filter-match $f]} continue
                    lappend entries [list file $dir $f]
                    incr fcount
                }
            }
        }
        set fidx {}
        for {set i 0} {$i < [llength $entries]} {incr i} {
            if {[lindex [lindex $entries $i] 0] in {file recent favorite dir updir}} { lappend fidx $i }
        }
        set nf [llength $fidx]
        if {$nf > 0} { set sel [expr {max(0, min($sel, $nf-1))}] }

        tui-attr bold; tui-fill 0 " Writhdeck" $cols; tui-attr off
        set usable [expr {$rows - 3}]

        if {$nf == 0} {
            set m [t br_no_docs]
            tui-move [expr {$rows/2}] [expr {max(0, ($cols-[string length $m])/2)}]
            puts -nonewline $m
        } else {
            set sel_ei [lindex $fidx $sel]
            if {$sel_ei < $scroll}             { set scroll $sel_ei }
            if {$sel_ei >= $scroll + $usable}  { set scroll [expr {$sel_ei - $usable + 1}] }
            if {$scroll < 0} { set scroll 0 }
            set row 1; set ei 0
            foreach entry $entries {
                if {$ei < $scroll} { incr ei; continue }
                if {$row >= $rows-2} break
                lassign $entry type dir name
                if {$type eq "header"} {
                    set lbl [expr {$name ne "" ? $name : [string map [list $::HOME_DIR ~] $dir]}]
                    tui-attr dim; tui-fill $row " $lbl" $cols; tui-attr off
                } elseif {$type in {dir updir}} {
                    set fi [lsearch $fidx $ei]; set issel [expr {$fi == $sel}]
                    set disp [expr {$type eq "updir" ? ".." : "$name/"}]
                    set pfx  [expr {$issel ? " \u00bb " : "   "}]
                    if {$issel} { tui-attr reverse }
                    tui-fill $row [string range "${pfx}${disp}" 0 [expr {$cols-1}]] $cols
                    if {$issel} { tui-attr off }
                } else {
                    set fi [lsearch $fidx $ei]; set issel [expr {$fi == $sel}]
                    set fp [file join $dir $name]
                    set sz [file size $fp]
                    set ss [expr {$sz < 1024 ? "${sz}B" : "[expr {$sz/1024}]K"}]
                    set mt [clock format [file mtime $fp] -format "%b %d %H:%M"]
                    set meta [format "%6s  %s" $ss $mt]
                    set maxn [expr {$cols - 3 - [string length $meta] - 1}]
                    set dn   [string range $name 0 [expr {max(0,$maxn-1)}]]
                    set gap  [string repeat " " [expr {max(0,$cols-3-[string length $dn]-[string length $meta])}]]
                    set pfx  [expr {$issel ? " \u00bb " : "   "}]
                    if {$issel} { tui-attr reverse }
                    tui-fill $row [string range "${pfx}${dn}${gap}${meta}" 0 [expr {$cols-1}]] $cols
                    if {$issel} { tui-attr off }
                }
                incr row; incr ei
            }
            while {$row < $rows-2} { tui-move $row 0; puts -nonewline "\033\[K"; incr row }
        }
        set plu [expr {$fcount != 1 ? "s" : ""}]
        if {$::cfg_help_bar ne ""} { tui-help [expr {$rows-2}] [format [t br_help_tui] [t br_key_help] $::cfg_lbl_toc] $cols }
        set clk [expr {[status-zone-of clock] ne "" ? "  [clock format [clock seconds] -format {%H:%M}]" : ""}]
        set _barpath [expr {$_subnav && $cwd ne "" ? $cwd : $::DOCS_DIR_DEFAULT}]
        if {$fmode || $::br_type_filter ne ""} {
            set _fl " /$::br_type_filter"
            if {$fmode} { append _fl "_" }
            tui-bar [expr {$rows-1}] $_fl " [t br_files $fcount $plu]${clk} " $cols
            set msg ""
        } elseif {$msg ne ""} { tui-bar [expr {$rows-1}] " $msg" "${clk} " $cols; set msg ""
        } else { tui-bar [expr {$rows-1}] " [string map [list $::HOME_DIR ~] $_barpath]" \
                         " [t br_files $fcount $plu]${clk} " $cols }
        flush stdout

        set key [tui-getch]
        # incremental filter typing mode: printable keys edit ::br_type_filter,
        # ENTER keeps the filter and returns to normal keys, ESC or a second
        # "/" clears it ("/" is never needed as a filter character);
        # UP/DOWN/HOME/END fall through so the selection can move while typing
        if {$fmode} {
            if {$key eq "ESC" || $key eq "/"} { set ::br_type_filter ""; set fmode 0; set sel 0; continue }
            if {$key eq "ENTER"} { set fmode 0; continue }
            if {$key eq "BACKSPACE"} {
                if {$::br_type_filter eq ""} { set fmode 0 } else {
                    set ::br_type_filter [string range $::br_type_filter 0 end-1]
                }
                set sel 0; continue
            }
            if {[string length $key] == 1 && $key >= " "} {
                append ::br_type_filter $key
                set sel 0; continue
            }
        } elseif {$key eq "/"} {
            if {$::br_type_filter ne ""} {
                set ::br_type_filter ""; set sel 0
            } else {
                set fmode 1
            }
            continue
        } elseif {$key eq "ESC" && $::br_type_filter ne ""} {
            set ::br_type_filter ""; set sel 0; continue
        }
        set cfi [expr {$nf > 0 ? [lindex $fidx $sel] : -1}]
        set ctype [expr {$cfi >= 0 ? [lindex [lindex $entries $cfi] 0] : ""}]
        if {$key eq $::cfg_tui_open} {
            set _picked [tui-open-dialog $rows $cols [tui-active-dir $entries $cfi]]
            if {$_picked ne ""} { return $_picked }
            continue
        }
        switch -- $key {
            q - "\x11" {
                lassign [tui-size] rows cols
                if {[tui-ws-check-inactive-dirty $rows $cols]} { return "" }
            }
            UP - k  { if {$sel > 0} { incr sel -1 } }
            DOWN - j { if {$sel < $nf-1} { incr sel 1 } }
            HOME    { set sel 0 }
            END     { set sel [expr {max(0,$nf-1)}] }
            BACKSPACE - LEFT {
                if {$_subnav && $cwd ne ""} {
                    set _p [file dirname $cwd]
                    set cwd [expr {[br-is-root $_p] ? "" : $_p}]
                    set sel 0; set scroll 0
                }
            }
            ENTER {
                if {$cfi >= 0} {
                    lassign [lindex $entries $cfi] _t dir name
                    if {$_t eq "dir"} {
                        set cwd [file normalize [file join $dir $name]]; set sel 0; set scroll 0
                    } elseif {$_t eq "updir"} {
                        set _p [file dirname $cwd]
                        set cwd [expr {[br-is-root $_p] ? "" : $_p}]; set sel 0; set scroll 0
                    } else {
                        return [file join $dir $name]
                    }
                }
            }
            n {
                set dir [tui-active-dir $entries $cfi]
                set name [string trim [tui-prompt "new file: " $rows $cols]]
                if {$name ne ""} {
                    if {[file extension $name] eq ""} { append name $::FILE_EXT }
                    set fp [file join $dir $name]
                    if {[file exists $fp]} { set msg [t br_exists $name]
                    } else { close [open $fp w]; return $fp }
                }
            }
            t { return "__scratchpad__" }
            h {
                tui-help-dialog $rows $cols 0 0
            }
            i {
                if {$cfi >= 0 && $ctype in {file recent favorite}} {
                    lassign [lindex $entries $cfi] _ dir name
                    tui-info-dialog [file join $dir $name] $rows $cols
                }
            }
            f {
                if {$cfi >= 0 && $ctype in {file recent favorite}} {
                    lassign [lindex $entries $cfi] _ dir name
                    set _path [file join $dir $name]
                    set _was_fav [expr {$_path in $::favorites_list}]
                    toggle-favorite $_path
                    set msg [t [expr {$_was_fav ? "br_fav_removed" : "br_fav_added"}] $name]
                }
            }
            s {
                if {$cfi >= 0 && $ctype in {file recent favorite}} {
                    lassign [lindex $entries $cfi] _ dir name
                    set _path [file join $dir $name]
                    set _r [tui-stats-dialog $_path $rows $cols]
                    if {$_r ne ""} { set msg $_r }
                }
            }
            b {
                if {$cfi >= 0 && $ctype in {file recent favorite}} {
                    lassign [lindex $entries $cfi] _ dir name
                    set dst [do-backup $dir $name]
                    set msg [t br_backed_up $name [string map [list $::HOME_DIR ~] [file dirname $dst]] [file tail $dst]]
                }
            }
            d {
                if {$cfi >= 0 && $ctype in {file recent favorite}} {
                    lassign [lindex $entries $cfi] _ dir name
                    if {[tui-confirm [t br_delete $name] $rows $cols]} {
                        set full [file join $dir $name]
                        file delete $full
                        recent-remove $full
                        set msg [t br_deleted $name]; if {$sel > 0} { incr sel -1 }
                    }
                }
            }
            r {
                if {$cfi >= 0 && $ctype in {file recent favorite}} {
                    lassign [lindex $entries $cfi] _ dir name
                    set new [string trim [tui-prompt "rename '$name' to: " $rows $cols]]
                    if {$new ne ""} {
                        if {[file extension $new] eq ""} { append new $::FILE_EXT }
                        set np [file join $dir $new]
                        if {[file exists $np]} { set msg [t br_exists $new]
                        } else {
                            set old_path [file join $dir $name]
                            file rename $old_path $np
                            recent-rename $old_path $np
                            set msg [t br_renamed $new]
                        }
                    }
                }
            }
            w {
                if {$cfi >= 0 && [info procs tui-word-occurrences] ne ""} {
                    lassign [lindex $entries $cfi] _ dir name
                    set _path [file join $dir $name]
                    if {[file isfile $_path]} {
                        tui-word-occurrences $_path $rows $cols
                    }
                }
            }
            a {
                if {$cfi >= 0 && [info procs tui-analyse-dialog] ne ""} {
                    lassign [lindex $entries $cfi] _ dir name
                    set _path [file join $dir $name]
                    if {[file isfile $_path]} {
                        tui-analyse-dialog $_path $rows $cols
                        if {$::tui_rep_jump ne ""} {
                            cursor-put $_path $::tui_rep_jump 0
                            return $_path
                        }
                    }
                }
            }
            c {
                tui-config-dialog $rows $cols
            }
        }
        if {$key eq $::cfg_tui_help && $key ne "h"} {
            tui-help-dialog $rows $cols 0 0
        }
        if {$key eq $::cfg_tui_toc} {
            set _secs {}
            for {set _i 0} {$_i < [llength $entries]} {incr _i} {
                lassign [lindex $entries $_i] _t _d _n
                if {$_t eq "header"} {
                    set _lbl [expr {$_n ne "" ? $_n : [string map [list $::HOME_DIR ~] $_d]}]
                    lappend _secs [list $_i $_lbl]
                }
            }
            if {[llength $_secs] > 0} {
                set _ns [llength $_secs]; set _sel 0; set _scroll 0
                set _usable [expr {$rows-3}]
                while 1 {
                    if {$_sel < $_scroll}             { set _scroll $_sel }
                    if {$_sel >= $_scroll + $_usable} { set _scroll [expr {$_sel - $_usable + 1}] }
                    tui-attr bold; tui-fill 0 " [t br_toc_title]" $cols; tui-attr off
                    for {set _i 0} {$_i < $_usable} {incr _i} {
                        set _idx [expr {$_scroll+$_i}]
                        if {$_idx >= $_ns} {
                            tui-move [expr {$_i+1}] 0; puts -nonewline "\033\[K"
                            continue
                        }
                        set _line [format "  %s" [lindex [lindex $_secs $_idx] 1]]
                        if {$_idx == $_sel} { tui-attr reverse }
                        tui-fill [expr {$_i+1}] [string range $_line 0 [expr {$cols-1}]] $cols
                        if {$_idx == $_sel} { tui-attr off }
                    }
                    tui-help [expr {$rows-2}] [t br_toc_bar] $cols
                    tui-bar  [expr {$rows-1}] "" "" $cols
                    flush stdout
                    set _key [tui-getch]
                    switch -- $_key {
                        ESC - "\x11" - q { break }
                        UP - k   { if {$_sel > 0}      { incr _sel -1 } }
                        DOWN - j { if {$_sel < $_ns-1} { incr _sel  1 } }
                        HOME     { set _sel 0 }
                        END      { set _sel [expr {$_ns-1}] }
                        ENTER {
                            set _hi [lindex [lindex $_secs $_sel] 0]
                            for {set _j 0} {$_j < [llength $fidx]} {incr _j} {
                                if {[lindex $fidx $_j] > $_hi} { set sel $_j; break }
                            }
                            break
                        }
                    }
                }
                puts -nonewline "\033\[2J"
            }
        }
        if {$key eq $::cfg_tui_open} {
            set _dir [expr {$cfi >= 0 ? [lindex [lindex $entries $cfi] 1] : $::DOCS_DIR_DEFAULT}]
            set _lbl [string map [list $::HOME_DIR ~] $_dir]
            set _in  [string trim [tui-prompt "open \[${_lbl}/\]: " $rows $cols]]
            if {$_in ne "" && !$::tui_escaped} {
                set _fp [expr {[file pathtype $_in] eq "absolute" ? $_in : [file join $_dir $_in]}]
                if {[file isfile $_fp]} { return $_fp } else { set msg "not found: $_in" }
            }
        }
    }
}

# -- TUI TOC -------------------------------------------------------------------

proc tui-toc {lines rows cols {cy 1} {filepath ""}} {
    set headings {}; set ln 1
    foreach line $lines {
        set hl [heading-level $line]
        if {$hl ne ""} {
            lassign $hl t level
            lappend headings [list $ln $t $level]
        }
        incr ln
    }
    if {![llength $headings]} { return {} }
    set sel 0
    if {$filepath ne "" && [dict exists $::session_headings $filepath]} {
        set sel [dict get $::session_headings $filepath]
        if {$sel >= [llength $headings]} { set sel 0 }
    } else {
        set idx 0
        foreach h $headings {
            if {[lindex $h 0] <= $cy} { set sel $idx }
            incr idx
        }
    }
    set scroll 0
    while 1 {
        set usable [expr {$rows-3}]
        if {$sel < $scroll}            { set scroll $sel }
        if {$sel >= $scroll + $usable} { set scroll [expr {$sel - $usable + 1}] }
        tui-attr bold; tui-fill 0 " [t toc_title]" $cols; tui-attr off
        for {set i 0} {$i < $usable} {incr i} {
            set idx [expr {$scroll+$i}]
            if {$idx >= [llength $headings]} {
                tui-move [expr {$i+1}] 0; puts -nonewline "\033\[K"
                continue
            }
            lassign [lindex $headings $idx] ln title level
            set indent [string repeat "- " [expr {$level - 1}]]
            set line [format "  %4d   %s%s" $ln $indent $title]
            if {$idx == $sel} { tui-attr reverse }
            tui-fill [expr {$i+1}] [string range $line 0 [expr {$cols-1}]] $cols
            if {$idx == $sel} { tui-attr off }
        }
        set nh [llength $headings]; set plu [expr {$nh != 1 ? "s" : ""}]
        tui-help [expr {$rows-2}] [t toc_jump_bar] $cols
        tui-bar  [expr {$rows-1}] " [t toc_headings $nh $plu]" "" $cols
        flush stdout
        switch -- [tui-getch] {
            ESC - "\x11" { return {} }
            UP - k   { if {$sel > 0} { incr sel -1 } }
            DOWN - j { if {$sel < $nh-1} { incr sel 1 } }
            HOME     { set sel 0 }
            END      { set sel [expr {$nh-1}] }
            ENTER    { if {$filepath ne ""} { dict set ::session_headings $filepath $sel }
                       return [lindex $headings $sel] }
        }
    }
}

# Floating "open file" picker, drawn as a bordered box over the editor's
# current screen content (does not clear it) - the caller is responsible for
# a full clear + forced redraw once this returns, to erase the box (same
# pattern already used after s/w/a/y in tui-editor's command mode). Navigates
# the filesystem freely from $start (default ::DOCS_DIR_DEFAULT), reusing
# nav-dir-entries (src/common.tcl). Returns an absolute file path, or ""
# if cancelled (ESC/q).
proc tui-open-dialog {rows cols {start ""}} {
    set dir [file normalize [expr {$start ne "" ? $start : $::DOCS_DIR_DEFAULT}]]
    set bw [expr {max(20, min(56, $cols-4))}]
    if {$bw > $cols} { set bw $cols }
    set bh [expr {max(6, min(18, $rows-4))}]
    if {$bh > $rows} { set bh $rows }
    set top    [expr {max(0, ($rows-$bh)/2)}]
    set left   [expr {max(0, ($cols-$bw)/2)}]
    set usable [expr {$bh-2}]
    set sel 0; set scroll 0
    while 1 {
        set entries [nav-dir-entries $dir]
        set n [llength $entries]
        set sel [expr {max(0,min($sel,$n-1))}]
        if {$sel < $scroll}            { set scroll $sel }
        if {$sel >= $scroll + $usable} { set scroll [expr {$sel - $usable + 1}] }
        if {$scroll < 0} { set scroll 0 }

        set disp  [string map [list $::HOME_DIR ~] $dir]
        set avail [expr {$bw-4}]
        if {[string length $disp] > $avail} {
            set disp "...[string range $disp [expr {[string length $disp]-$avail+3}] end]"
        }
        set title " $disp "
        set fill [expr {$bw-2-[string length $title]}]
        if {$fill < 0} { set title [string range $title 0 [expr {$bw-3}]]; set fill 0 }
        tui-move $top $left
        puts -nonewline "\u250c$title[string repeat \u2500 $fill]\u2510"

        for {set i 0} {$i < $usable} {incr i} {
            set idx [expr {$scroll+$i}]
            tui-move [expr {$top+1+$i}] $left
            puts -nonewline "\u2502"
            if {$idx < $n} {
                lassign [lindex $entries $idx] etype edir ename
                set edisp [expr {$etype eq "updir" ? ".." : ($etype eq "dir" ? "${ename}/" : $ename)}]
                set row " [string range $edisp 0 [expr {$bw-4}]]"
                append row [string repeat " " [expr {max(0,$bw-2-[string length $row])}]]
                if {$idx == $sel} { tui-attr reverse }
                puts -nonewline $row
                if {$idx == $sel} { tui-attr off }
            } else {
                puts -nonewline [string repeat " " [expr {$bw-2}]]
            }
            puts -nonewline "\u2502"
        }
        tui-move [expr {$top+$bh-1}] $left
        puts -nonewline "\u2514[string repeat \u2500 [expr {$bw-2}]]\u2518"
        tui-bar [expr {$rows-1}] "  ENTER open   BACKSPACE up   ESC cancel" "" $cols
        flush stdout

        set key [tui-getch]
        switch -- $key {
            ESC - q  { return "" }
            UP - k   { if {$sel > 0} { incr sel -1 } }
            DOWN - j { if {$sel < $n-1} { incr sel 1 } }
            HOME     { set sel 0 }
            END      { set sel [expr {max(0,$n-1)}] }
            BACKSPACE - LEFT {
                set dir [file dirname $dir]; set sel 0; set scroll 0
            }
            ENTER {
                lassign [lindex $entries $sel] etype edir ename
                if {$etype eq "updir"} {
                    set dir [file dirname $dir]; set sel 0; set scroll 0
                } elseif {$etype eq "dir"} {
                    set dir [file normalize [file join $edir $ename]]; set sel 0; set scroll 0
                } else {
                    return [file join $edir $ename]
                }
            }
        }
    }
}

proc tui-save-file {filepath lines} {
    set fh [open $filepath w]; chan configure $fh -encoding utf-8
    puts -nonewline $fh "[join $lines \n]\n"; close $fh
}

# {readonly mtime} of a document path ("" = scratchpad)
proc tui-file-state {fp} {
    if {$fp eq "" || ![file exists $fp]} { return {0 0} }
    return [list [expr {![file writable $fp]}] [file mtime $fp]]
}

# -- TUI Editor ----------------------------------------------------------------

proc tui-cmd-menu {} {
    set m {{t timer} {p pause} {b browser} {q quit} {s stats}}
    if {[info procs tui-analyse-dialog] ne ""} { lappend m {w words} {a analyse} }
    if {[info procs tui-synonyms-dialog] ne ""} { lappend m {y synonyms} }
    return $m
}

proc tui-cmd-message {idx} {
    set parts {}
    set i 0
    foreach item [tui-cmd-menu] {
        lassign $item k label
        set txt "$k:$label"
        if {$i == $idx} { set txt "\[$txt\]" }
        lappend parts $txt
        incr i
    }
    return "$::cfg_lbl_cmd_mode: exit mode  [join $parts {  }]"
}

proc tui-scratchpad-save {rows cols linesVar filepathVar dirtyVar} {
    upvar 1 $linesVar lines $filepathVar filepath $dirtyVar dirty
    lassign [tui-size] rows cols
    set name [string trim [tui-prompt "save as: " $rows $cols]]
    if {$name eq ""} return
    if {[file extension $name] eq ""} { append name $::FILE_EXT }
    set fp [file join $::DOCS_DIR_DEFAULT $name]
    if {[file exists $fp]} {
        if {![tui-confirm "\"$name\" exists. Overwrite?" $rows $cols]} return
    }
    set filepath $fp
    tui-save-file $filepath $lines
    set dirty 0
}

proc tui-editor {filepath {init_state {}}} {
    # -- load ------------------------------------------------------------------
    set lines {}
    if {[dict size $init_state] > 0} {
        set lines [dict get $init_state lines]
        set cy    [dict get $init_state cy]
        set cx    [dict get $init_state cx]
        set dirty [dict get $init_state dirty]
    } else {
        if {$filepath ne "" && [file exists $filepath] && [file size $filepath] > 0} {
            set fh [open $filepath r]; chan configure $fh -encoding utf-8
            set content [read $fh]; close $fh
            foreach line [split $content "\n"] { lappend lines $line }
            if {[llength $lines] > 1 && [lindex $lines end] eq ""} {
                set lines [lrange $lines 0 end-1]
            }
        }
        if {[llength $lines] == 0} { set lines [list ""] }
        if {$filepath ne ""} {
            recent-push $filepath
            set _wc [llength [regexp -all -inline {\S+} [join $lines "\n"]]]
            daily-open $filepath $_wc
        } else {
            scratchpad-stats-open [llength [regexp -all -inline {\S+} [join $lines "\n"]]]
        }
        set dirty 0
    }
    set readonly [expr {$filepath ne "" && [file exists $filepath] && ![file writable $filepath]}]

    # -- cursor restore --------------------------------------------------------
    if {[dict size $init_state] == 0} {
    if {$filepath eq ""} { set cy 1; set cx 0 } else { lassign [cursor-get $filepath] cy cx }
    if {[dict exists $::session_headings $filepath]} {
        set hidx [dict get $::session_headings $filepath]
        set hi 0; set ln 1
        foreach tline $lines {
            if {[parse-heading $tline] ne ""} {
                if {$hi == $hidx} { set cy $ln; set cx 0; break }
                incr hi
            }
            incr ln
        }
    }
    }
    set cy [expr {max(1, min($cy, [llength $lines]))}]
    set cx [expr {max(0, min($cx, [string length [lindex $lines [expr {$cy-1}]]]))}]

    set scroll_y 0
    set toc_jumped 0
    if {[dict size $init_state] == 0} { set dirty 0 }
    set message ""; set msg_time 0; set sticky -1
    set undo_stack {}
    set redo_stack {}
    set file_mtime_known [expr {$filepath ne "" && [file exists $filepath] \
        ? [file mtime $filepath] : 0}]
    set sel_anchor ""
    set sel_sticky  0
    set mouse_press_pos ""
    if {![info exists ::tui_search]}  { set ::tui_search  "" }
    if {![info exists ::tui_replace]} { set ::tui_replace "" }

    # push-undo: call before any destructive edit
    set wc_dirty 1; set wrap_dirty 1; set wc_cached 0; set cc_cached 0
    set vrows {}; set prev_tw -1
    set ish_cache {}; set isd_cache {}
    set layout_cache {}
    set prev_rows -1; set prev_cols -1
    set dirty_line -1
    set ::autosave_last_time [clock seconds]
    set split 0; set split_ws2_mode 0; set split_focus 1
    set split_r_lines [list ""]; set split_r_cy 1; set split_r_cx 0
    set split_r_scroll 0; set split_r_dirty 0; set split_r_fp ""
    set split_r_vrows {}; set split_r_ish {}; set split_r_isd {}
    set split_r_layout {}; set split_r_prev_tw -1; set split_r_wrap_dirty 1
    set split_r_undo {}; set split_r_redo {}; set split_r_readonly 0; set split_r_mtime 0
    # puts the two panes' state back where the draw code expects it
    set _unswap {
            if {$_fswap == 2} {
                foreach {_v _r} {lines split_r_lines  dirty split_r_dirty  filepath split_r_fp
                        undo_stack split_r_undo  redo_stack split_r_redo
                        readonly split_r_readonly  file_mtime_known split_r_mtime} {
                    set _tmp [set $_v]; set $_v [set $_r]; set $_r $_tmp
                }
            }
            foreach {_v _r} {cy split_r_cy  cx split_r_cx  vrows split_r_vrows  ish_cache split_r_ish  isd_cache split_r_isd  scroll_y split_r_scroll  layout_cache split_r_layout  tw tw_r} {
                set _tmp [set $_v]; set $_v [set $_r]; set $_r $_tmp
            }
            if {$_fswap == 2} { set wc_dirty 1 }
            if {$_fswap == 2 && $wrap_dirty}  { set split_r_wrap_dirty 1; set wrap_dirty 0 }
            if {$_fswap == 2 && $dirty_line > 0} { set split_r_wrap_dirty 1; set dirty_line -1 }
            if {$_fswap == 1 && $wrap_dirty}  { set split_r_wrap_dirty 1 }
    }
    set _skip_draw 0
    set _last_bar_l ""; set _last_bar_c ""; set _last_bar_r ""

    while 1 {
        set ::tui_size_n 14
        lassign [tui-size] rows cols
        if {$rows != $prev_rows || $cols != $prev_cols} {
            set prev_rows $rows; set prev_cols $cols
            set wrap_dirty 1
        }

        # -- autosave ----------------------------------------------------------
        if {$::cfg_autosave_enabled} {
            set _now [clock seconds]
            set _ivl [expr {$::cfg_autosave_interval < 1 ? 1 : $::cfg_autosave_interval}]
            if {$_now - $::autosave_last_time >= $_ivl * 60} {
                do-autosave $::ws_n [join $lines "\n"] $filepath
            }
        }

        # -- layout ------------------------------------------------------------
        set _hm   [expr {$::typewriter_mode && $::cfg_hemingway_mode ? 2 : 1}]
        set roff  [expr {$::cfg_console_margin_rows * $_hm}]
        set marg  [expr {$::cfg_console_margin_cols * $_hm}]
        set ln_w  [expr {$::cfg_line_numbers ? [string length [llength $lines]] + 2 : 0}]
        # limit_width mode (GUI equivalent: ed-apply-main-width, CLAUDE.editor.md):
        # fixed character column instead of margin-based width, centered in
        # whatever horizontal space remains after the line-number gutter.
        # lmarg (left margin before line numbers/text) replaces marg for this
        # row only - unlike marg, it is not mirrored on the right (there is no
        # separate "right margin" var; the row-fill below computes whatever's
        # left directly from coff instead of algebraically re-deriving it from
        # marg, so it doesn't matter that lmarg and the implied right gap
        # differ). Split view is excluded, same as the GUI: pane width is
        # already fixed by the split itself, not by margins.
        if {$::cfg_limit_width_enabled && !$split} {
            set _lwn [expr {([string is integer -strict $::cfg_limit_width] \
                              && $::cfg_limit_width >= 10) ? $::cfg_limit_width : 82}]
            set _avail [expr {max(1, $cols - $ln_w - 1)}]   ;# -1 for scroll indicator
            set tw     [expr {max(1, min($_lwn, $_avail))}]
            set lmarg  [expr {max(0, ($_avail - $tw) / 2)}]
            set coff   [expr {$lmarg + $ln_w}]
        } else {
            set lmarg $marg
            set coff  [expr {$marg + $ln_w}]
            set tw    [expr {max(1, $cols - $coff - $marg - 1)}]   ;# -1 for scroll indicator
        }
        set _hm_bar [expr {$::typewriter_mode && $::cfg_hemingway_mode}]
        set th    [expr {max(1, $rows - ($::typewriter_mode && $::cfg_hemingway_mode ? 0 : 2) - 2*$roff)}]
        if {$split} {
            set half  [expr {($cols - 1) / 2}]
            set tw    [expr {max(1, $half - $coff - $marg)}]
            set rcoff [expr {$half + 1 + $marg}]
            set tw_r  [expr {max(1, $cols - $rcoff - $marg)}]
        }

        set cy [expr {max(1, min($cy, [llength $lines]))}]
        set cx [expr {max(0, min($cx, [string length [lindex $lines [expr {$cy-1}]]]))}]

        set _need_draw [expr {$wrap_dirty || $tw != $prev_tw || $dirty_line > 0}]
        if {$wrap_dirty || $tw != $prev_tw} {
            lassign [tui-build-layout $lines $tw layout_cache] vrows ish_cache isd_cache
            set prev_tw $tw; set wrap_dirty 0; set dirty_line -1
            if {$split && !$split_ws2_mode} { set split_r_wrap_dirty 1 }
        } elseif {$dirty_line > 0} {
            if {![tui-patch-vrows $dirty_line]} {
                lassign [tui-build-layout $lines $tw layout_cache] vrows ish_cache isd_cache
                set dirty_line -1
                if {$split && !$split_ws2_mode} { set split_r_wrap_dirty 1 }
            } elseif {$split && !$split_ws2_mode} {
                set split_r_wrap_dirty 1
            }
        }
        if {$split && ($split_r_wrap_dirty || $tw_r != $split_r_prev_tw)} {
            set _rsrc [expr {$split_ws2_mode ? $split_r_lines : $lines}]
            lassign [tui-build-layout $_rsrc $tw_r split_r_layout] \
                split_r_vrows split_r_ish split_r_isd
            set split_r_prev_tw $tw_r; set split_r_wrap_dirty 0
        }
        lassign [tui-l2v $vrows $cy $cx] vi scx
        if {$vi < [llength $vrows]} {
            lassign [lindex $vrows $vi] _vi_li _vi_scol _vi_ecol
            set vis_scx [string length [string map [list "\t" "    "] \
                [string range [lindex $lines [expr {$cy-1}]] $_vi_scol [expr {$cx-1}]]]]
        } else { set vis_scx $scx }
        set split_r_vi 0; set split_r_scx 0; set vis_split_r_scx 0
        if {$split} {
            lassign [tui-l2v $split_r_vrows $split_r_cy $split_r_cx] split_r_vi split_r_scx
            if {$split_r_vi < [llength $split_r_vrows]} {
                lassign [lindex $split_r_vrows $split_r_vi] _sri_li _sri_scol _sri_ecol
                set _rsrc_fc [expr {$split_ws2_mode ? $split_r_lines : $lines}]
                set vis_split_r_scx [string length [string map [list "\t" "    "] \
                    [string range [lindex $_rsrc_fc [expr {$split_r_cy-1}]] $_sri_scol [expr {$split_r_cx-1}]]]]
            } else { set vis_split_r_scx $split_r_scx }
        }

        set _cth [expr {$split ? $th - 1 : $th}]
        if {$toc_jumped} { set scroll_y $vi; set toc_jumped 0 } elseif {$::typewriter_mode} {
            set scroll_y [expr {$vi - $_cth/2}]
        } else {
            if {$vi < $scroll_y}          { set scroll_y $vi }
            if {$vi >= $scroll_y + $_cth} { set scroll_y [expr {$vi - $_cth + 1}] }
        }
        set scroll_y [expr {max(0, min($scroll_y, max(0, [llength $vrows] - $_cth)))}]
        if {$split} {
            set _rv [lindex [tui-l2v $split_r_vrows $split_r_cy $split_r_cx] 0]
            if {$_rv < $split_r_scroll}              { set split_r_scroll $_rv }
            if {$_rv >= $split_r_scroll + $_cth}     { set split_r_scroll [expr {$_rv - $_cth + 1}] }
            set split_r_scroll [expr {max(0, min($split_r_scroll, max(0, [llength $split_r_vrows] - $_cth)))}]
        }

        # -- draw (skipped on timer/autosave ticks when content unchanged) -----
        set _do_draw [expr {$_need_draw || !$_skip_draw}]; set _skip_draw 0
        if {$_do_draw} {
        puts -nonewline "\033\[?25l"
        set sel_r [tui-sel-range $sel_anchor $cy $cx]
        if {$sel_r ne {}} { lassign $sel_r _sly _scx_s _ely _ecx_s }

        # typewriter focus: paragraph boundaries (source line numbers)
        if {$::typewriter_mode} {
            set _para_s $cy; set _para_e $cy
            set _nl [llength $lines]
            while {$_para_s > 1 && [string trim [lindex $lines [expr {$_para_s-2}]]] ne ""} { incr _para_s -1 }
            while {$_para_e < $_nl && [string trim [lindex $lines $_para_e]] ne ""} { incr _para_e }
        }

        if {$split} {
            set _l_fn [expr {$filepath eq "" ? "scratchpad" : [file tail $filepath]}]
            tui-move $roff 0
            tui-attr reverse
            puts -nonewline [format "%-*s" $half " \[$::ws_n\] $_l_fn"]
            tui-attr off
        }
        for {set i [expr {$split ? 1 : 0}]} {$i < $th} {incr i} {
            set vi2 [expr {$scroll_y + $i - ($split ? 1 : 0)}]
            set srow [expr {$i + $roff}]
            tui-move $srow 0
            if {$vi2 >= [llength $vrows]} {
                puts -nonewline [string repeat { } [expr {$split ? $half : $cols}]]
                continue
            }
            lassign [lindex $vrows $vi2] li scol ecol
            set _rl [lindex $lines [expr {$li-1}]]
            set seg [string map [list "\t" "    "] [string range $_rl $scol [expr {$ecol-1}]]]
            set ish [lindex $ish_cache [expr {$li-1}]]
            set isd [lindex $isd_cache [expr {$li-1}]]
            set isl [expr {!$ish && !$isd && [parse-list $_rl]}]
            set seg_len [string length $seg]

            # left margin + line number - written inline from col 0 (no tui-move within line)
            if {$ln_w > 0 && $scol == 0} {
                tui-attr dim
                puts -nonewline "[string repeat { } $lmarg][format "%[expr {$ln_w-1}]d " $li]"
                tui-attr off
            } else {
                puts -nonewline [string repeat { } $coff]
            }

            # text (with selection highlight) - cursor now at col $coff
            # sf/st are expanded-column offsets within seg (tabs already expanded to 4 spaces)
            set sf -1; set st -1
            if {$sel_r ne {}} {
                # Helper: raw col c → expanded col within seg (from scol)
                set _xc_s [expr {$_scx_s <= $scol ? 0 : [string length [string map [list "\t" "    "] [string range $_rl $scol [expr {$_scx_s-1}]]]]}]
                set _xc_e [expr {$_ecx_s <= $scol ? 0 : [string length [string map [list "\t" "    "] [string range $_rl $scol [expr {$_ecx_s-1}]]]]}]
                if      {$li > $_sly && $li < $_ely}   { set sf 0;    set st $seg_len } \
                elseif  {$li == $_sly && $li == $_ely} { set sf $_xc_s; set st [expr {min($seg_len,$_xc_e)}] } \
                elseif  {$li == $_sly}                 { set sf $_xc_s; set st $seg_len } \
                elseif  {$li == $_ely}                 { set sf 0;    set st [expr {min($seg_len,$_xc_e)}] }
                if {$sf >= 0 && $sf >= $st} { set sf -1 }
            }
            set _tw_dim [expr {$::typewriter_mode && ($li < $_para_s || $li > $_para_e)}]
            if {$_tw_dim} {
                tui-attr dim
                if {$sf >= 0} {
                    puts -nonewline [string range $seg 0 [expr {$sf-1}]]
                    tui-attr sel; puts -nonewline [string range $seg $sf [expr {$st-1}]]; tui-attr off
                    tui-attr dim; puts -nonewline [string range $seg $st end]
                } else {
                    puts -nonewline $seg
                }
                tui-attr off
            } elseif {$ish || $isd || $isl} {
                set _a [expr {$ish ? "heading" : ($isd ? "dim-text" : "markup-line")}]
                if {$sf >= 0} {
                    if {$sf > 0} { tui-attr $_a; puts -nonewline [string range $seg 0 [expr {$sf-1}]]; tui-attr off }
                    tui-attr sel; puts -nonewline [string range $seg $sf [expr {$st-1}]]; tui-attr off
                    if {$st < $seg_len} { tui-attr $_a; puts -nonewline [string range $seg $st end]; tui-attr off }
                } else {
                    tui-attr $_a; puts -nonewline $seg; tui-attr off
                }
            } else {
                set _lc_entry [lindex $layout_cache [expr {$li-1}]]
                set _spans [lindex $_lc_entry 5]
                if {$_spans eq {}} {
                    set _spans [tui-parse-inline-spans $_rl]
                    lset layout_cache [expr {$li-1}] [lreplace $_lc_entry 5 5 $_spans]
                }
                tui-render-inline-seg $seg $scol $_spans $sf $st
            }
            # right padding - fill to end of line with spaces (no \033[K).
            # Computed directly from coff/cols (or half, in split view) rather
            # than algebraically re-deriving it from tw+marg (tw - seg_len +
            # marg + ...), which only cancels back out to the right amount
            # when tw itself was computed as cols - coff - marg - ... - true
            # in margin mode, but not in limit_width mode, where tw and coff
            # follow a different formula (see the layout section above).
            tui-attr off
            set _rowlim [expr {$split ? $half : $cols}]
            puts -nonewline [string repeat { } [expr {$_rowlim - $coff - $seg_len - ($split ? 0 : 1)}]]
        }

        # -- scroll indicator --------------------------------------------------
        set nvrows [llength $vrows]
        if {!$split && $nvrows > $th} {
            set bar_h [expr {max(1, int(double($th) * $th / $nvrows))}]
            set bar_p [expr {int(double($scroll_y) * ($th - $bar_h) / ($nvrows - $th))}]
            for {set i 0} {$i < $th} {incr i} {
                tui-move [expr {$i + $roff}] [expr {$cols - 1}]
                if {$i >= $bar_p && $i < $bar_p + $bar_h} {
                    puts -nonewline "\u2590"
                } else {
                    tui-attr dim; puts -nonewline "\u2502"; tui-attr off
                }
            }
        }
        if {$split} {
            # divider
            for {set i 0} {$i < $th} {incr i} {
                tui-move [expr {$i + $roff}] $half
                tui-attr dim; puts -nonewline "|"; tui-attr off
            }
            # right pane
            set _r_fn [expr {$split_r_fp eq "" ? "scratchpad" : [file tail $split_r_fp]}]
            set _r_ws [expr {$::ws_n == 1 ? 2 : 1}]
            tui-move $roff $rcoff
            tui-attr reverse
            puts -nonewline [string range " \[$_r_ws\] $_r_fn" 0 [expr {$tw_r - 1}]]
            tui-attr off; puts -nonewline "\033\[K"
            set _rsrc_lines [expr {$split_ws2_mode ? $split_r_lines : $lines}]
            for {set i 1} {$i < $th} {incr i} {
                set row_y [expr {$i + $roff}]
                set vr [expr {$split_r_scroll + $i - 1}]
                tui-move $row_y $rcoff
                if {$vr < [llength $split_r_vrows]} {
                    lassign [lindex $split_r_vrows $vr] li scol ecol
                    set rseg [string range [lindex $_rsrc_lines [expr {$li-1}]] $scol [expr {$ecol-1}]]
                    set rish [lindex $split_r_ish [expr {$li-1}]]
                    set risd [lindex $split_r_isd [expr {$li-1}]]
                    set risl [expr {!$rish && !$risd && [parse-list [lindex $_rsrc_lines [expr {$li-1}]]]}]
                    if {$rish} { tui-attr heading } elseif {$risd} { tui-attr dim } elseif {$risl} { tui-attr markup-line }
                    puts -nonewline "[string range $rseg 0 [expr {$tw_r-1}]]\033\[K"
                    if {$rish || $risd || $risl} { tui-attr off }
                } else {
                    puts -nonewline "\033\[K"
                }
            }
        }

        # -- bars --------------------------------------------------------------
        if {$_hm_bar} {
            tui-move [expr {$rows-2}] 0; puts -nonewline "\033\[K"
            tui-move [expr {$rows-1}] 0; puts -nonewline "\033\[K"
        } else {
            set sel_info [expr {$sel_r ne {} ? " \[sel\]" : ""}]
            set sel_hint [expr {$sel_anchor ne "" ? "$::cfg_lbl_sticky cancel-sel" : "$::cfg_lbl_sticky sel"}]
            set _hzone [status-zone-of help_bar]
            if {$::cfg_help_bar ne "" && $_hzone ne ""} { tui-help [expr {$rows-2}] $::cfg_help_bar $cols $_hzone }
            if {$wc_dirty && ([status-zone-of words] ne "" || [status-zone-of chars] ne "" \
                    || [status-zone-of goal] ne "" || [status-zone-of cursor_percent] ne "")} {
                tui-compute-wc
            }
            timer-tick
            if {$::timer_active || $::timer_last_tick != 0} {
                set timer_display $::timer_remaining
            } else {
                set timer_display [expr {$::cfg_timer_type eq "stopwatch" ? 0 : $::cfg_timer_duration * 60}]
            }
            set ::cstat_stale 0
            if {[status-zone-of cursor_percent] ne "" || [status-zone-of cursor_chars] ne "" \
                    || [status-zone-of cursor_words] ne ""} {
                lassign [tui-cursor-stats $lines $cy $cx $wc_cached "$filepath $::ws_n"] _cur_pct _cur_cc _cur_wc
            } else {
                set _cur_pct 0; set _cur_cc 0; set _cur_wc 0
            }
            set tui_state [dict create \
                fn    [expr {$filepath eq "" ? "** scratchpad **" : [file tail $filepath]}] \
                dirty $dirty \
                sel   [expr {$sel_anchor ne ""}] \
                ln    $cy  total [llength $lines] \
                col   [expr {$cx+1}] \
                words $wc_cached \
                chars $cc_cached \
                cursor_pct $_cur_pct cursor_cc $_cur_cc cursor_wc $_cur_wc \
                clock [clock format [clock seconds] -format "%H:%M"] \
                timer $timer_display \
                ws    $::ws_n \
                readonly $readonly]
            if {$::tui_cmd_mode} {
                set bar_left " $message"
                set bar_center ""
                set bar_right ""
            } else {
                set bar_left   " [status-build $::cfg_status_left   $tui_state]"
                set bar_center [status-build $::cfg_status_center $tui_state]
                set bar_right  "[status-build $::cfg_status_right  $tui_state] "
                if {$::cfg_key_error ne "" && $message eq ""} { set message "key conflict: $::cfg_key_error"; set msg_time [clock seconds] }
                if {$message ne "" && [clock seconds] - $msg_time < 4} { set bar_left " $message" }
            }
            tui-bar [expr {$rows-1}] $bar_left $bar_right $cols $bar_center
            set _last_bar_l $bar_left; set _last_bar_c $bar_center; set _last_bar_r $bar_right
        }

        if {$split && $split_focus == 2 && [llength $split_r_vrows] > 0} {
            tui-move [expr {$split_r_vi - $split_r_scroll + $roff + 1}] [expr {$vis_split_r_scx + $rcoff}]
        } else {
            tui-move [expr {$vi - $scroll_y + $roff + ($split ? 1 : 0)}] [expr {$vis_scx + $coff}]
        }
        puts -nonewline "\033\[?25h"; flush stdout
        } ;# _do_draw

        set _gt [expr {($::timer_active && $::cfg_chrono_show) || $::cfg_autosave_enabled ? 50 : -1}]
        # A cursor_* status value served from the throttle cache is stale: wake up
        # periodically (cheap, no scan until the interval has elapsed) to refresh it.
        if {$::cstat_stale && $_gt < 0} { set _gt 250 }
        set key [tui-getch $_gt]
        set rst       1
        set clear_sel 1

        # Fast path for timer ticks: skip full redraw, update status bar only
        if {$key eq "" && !$wrap_dirty && $dirty_line < 0} {
            if {!$_hm_bar} {
                timer-tick
                set _td [expr {($::timer_active || $::timer_last_tick != 0) ? $::timer_remaining : ($::cfg_timer_type eq "stopwatch" ? 0 : $::cfg_timer_duration * 60)}]
                if {[status-zone-of cursor_percent] ne "" || [status-zone-of cursor_chars] ne "" \
                        || [status-zone-of cursor_words] ne ""} {
                    lassign [tui-cursor-stats $lines $cy $cx $wc_cached "$filepath $::ws_n"] _cur_pct _cur_cc _cur_wc
                } else {
                    set _cur_pct 0; set _cur_cc 0; set _cur_wc 0
                }
                set _ts [dict create \
                    fn    [expr {$filepath eq "" ? "** scratchpad **" : [file tail $filepath]}] \
                    dirty $dirty sel [expr {$sel_anchor ne ""}] \
                    ln $cy total [llength $lines] col [expr {$cx+1}] \
                    words $wc_cached chars $cc_cached \
                    cursor_pct $_cur_pct cursor_cc $_cur_cc cursor_wc $_cur_wc \
                    clock [clock format [clock seconds] -format "%H:%M"] \
                    timer $_td ws $::ws_n readonly $readonly]
                if {$::tui_cmd_mode} {
                    set _bl " $message"; set _bc ""; set _br ""
                } else {
                    set _bl " [status-build $::cfg_status_left $_ts]"
                    set _bc [status-build $::cfg_status_center $_ts]
                    set _br "[status-build $::cfg_status_right $_ts] "
                    if {$message ne "" && [clock seconds] - $msg_time < 4} { set _bl " $message" }
                }
                if {$_bl ne $_last_bar_l || $_bc ne $_last_bar_c || $_br ne $_last_bar_r} {
                    set _last_bar_l $_bl; set _last_bar_c $_bc; set _last_bar_r $_br
                    puts -nonewline "\033\[s"
                    tui-bar [expr {$rows-1}] $_bl $_br $cols $_bc
                    puts -nonewline "\033\[u"; flush stdout
                }
            }
            set _skip_draw 1
            continue
        }

        # -- external modification check ---------------------------------------
        if {$::cfg_watch_file && $filepath ne "" && [file exists $filepath]} {
            set _mtime [file mtime $filepath]
            if {$_mtime != $file_mtime_known} {
                set file_mtime_known $_mtime
                set _wkey [expr {$dirty ? "ed_watch_reload_dirty" : "ed_watch_reload"}]
                if {[tui-confirm [t $_wkey [file tail $filepath]] $rows $cols]} {
                    set lines {}
                    if {[file size $filepath] > 0} {
                        set fh [open $filepath r]; chan configure $fh -encoding utf-8
                        foreach line [split [read $fh] "\n"] { lappend lines $line }
                        close $fh
                        if {[llength $lines] > 1 && [lindex $lines end] eq ""} {
                            set lines [lrange $lines 0 end-1]
                        }
                    }
                    if {[llength $lines] == 0} { set lines [list ""] }
                    set cy 1; set cx 0; set scroll_y 0
                    set undo_stack {}; set redo_stack {}
                    set dirty 0; set wrap_dirty 1
                }
            }
        }

        # split focus==2: swap navigation context (and content for ws2 mode) so key handling targets right pane
        set _fswap 0
        if {$split && $split_focus == 2} {
            if {$split_ws2_mode} {
                foreach {_v _r} {lines split_r_lines  dirty split_r_dirty  filepath split_r_fp
                        undo_stack split_r_undo  redo_stack split_r_redo
                        readonly split_r_readonly  file_mtime_known split_r_mtime} {
                    set _tmp [set $_v]; set $_v [set $_r]; set $_r $_tmp
                }
            }
            foreach {_v _r} {cy split_r_cy  cx split_r_cx  vrows split_r_vrows  ish_cache split_r_ish  isd_cache split_r_isd  scroll_y split_r_scroll  layout_cache split_r_layout  tw tw_r} {
                set _tmp [set $_v]; set $_v [set $_r]; set $_r $_tmp
            }
            set vi $split_r_vi; set scx $split_r_scx
            set _fswap [expr {$split_ws2_mode ? 2 : 1}]
        }

        # modal command mode: arrows drive the bottom menu instead of the cursor
        if {$::tui_cmd_mode} {
            switch -- $key {
                LEFT {
                    set _cm [tui-cmd-menu]
                    set ::tui_cmd_idx [expr {($::tui_cmd_idx - 1 + [llength $_cm]) % [llength $_cm]}]
                    set message [tui-cmd-message $::tui_cmd_idx]; set msg_time [clock seconds]
                    set key ""; set rst 0; set clear_sel 0
                }
                RIGHT {
                    set _cm [tui-cmd-menu]
                    set ::tui_cmd_idx [expr {($::tui_cmd_idx + 1) % [llength $_cm]}]
                    set message [tui-cmd-message $::tui_cmd_idx]; set msg_time [clock seconds]
                    set key ""; set rst 0; set clear_sel 0
                }
                ENTER {
                    set key [lindex [lindex [tui-cmd-menu] $::tui_cmd_idx] 0]
                }
                UP - DOWN - SHIFT-UP - SHIFT-DOWN - SHIFT-LEFT - SHIFT-RIGHT - SHIFT-HOME - SHIFT-END - CTRL-UP - CTRL-DOWN - CTRL-LEFT - CTRL-RIGHT - HOME - END - PPAGE - NPAGE - BACKSPACE - DC - TAB - MOUSE {
                    set key ""; set rst 0; set clear_sel 0
                }
            }
        }

        # Closing, returning to the browser or opening a file checks the current
        # document, then the "inactive" one: with the WS2 pane focused, give the
        # left document its place back first, or it would never be checked.
        if {$_fswap == 2 && ($key eq $::cfg_tui_close || $key eq $::cfg_tui_open
                || ($::tui_cmd_mode && ($key eq "q" || $key eq "b")))} {
            eval $_unswap
            set _fswap 0
        }
        switch -- $key {
            MOUSE {
                set clear_sel 0
                if {$::tui_mouse_type in {wheelup wheeldown}} {
                    # Scroll here is purely cursor-driven (same as PPAGE/NPAGE
                    # below, no independent view offset exists) - moving the
                    # cursor is what keeps scroll_y from snapping back to it
                    # on the next iteration.
                    if {$sticky<0} {set sticky $scx}
                    set _dv [expr {$::tui_mouse_type eq "wheelup" ? -3 : 3}]
                    lassign [tui-v2l $vrows [expr {max(0,min([llength $vrows]-1,$vi+$_dv))}] $sticky] cy cx
                    set rst 0
                } elseif {!$split && $::tui_mouse_btn == 0} {
                    set _mi [expr {$::tui_mouse_row - $roff}]
                    if {$_mi >= 0 && $_mi < $th} {
                        set _mvi [expr {$scroll_y + $_mi}]
                        if {$_mvi >= 0 && $_mvi < [llength $vrows]} {
                            lassign [lindex $vrows $_mvi] _mli _mscol _mecol
                            set _mdcol [expr {max(0, $::tui_mouse_col - $coff)}]
                            set _mcx [tui-mouse-hit-col [lindex $lines [expr {$_mli-1}]] $_mscol $_mecol $_mdcol]
                            switch -- $::tui_mouse_type {
                                press {
                                    set cy $_mli; set cx $_mcx
                                    set mouse_press_pos [list $_mli $_mcx]
                                    set sel_anchor ""; set sel_sticky 0
                                }
                                drag {
                                    if {$mouse_press_pos ne ""} {
                                        set cy $_mli; set cx $_mcx
                                        if {$sel_anchor eq ""} { set sel_anchor $mouse_press_pos }
                                    }
                                }
                                release {
                                    if {$mouse_press_pos ne ""} {
                                        set cy $_mli; set cx $_mcx
                                        if {$sel_anchor ne "" && $sel_anchor eq [list $cy $cx]} {
                                            set sel_anchor ""
                                        }
                                    }
                                    set mouse_press_pos ""
                                }
                            }
                        }
                    }
                }
            }
            UP {
                if {$::typewriter_mode && $::cfg_hemingway_mode} {}  \
                elseif {$vi > 0} { if {$sticky<0} {set sticky $scx}; lassign [tui-v2l $vrows [expr {$vi-1}] $sticky] cy cx }
                set rst 0
                if {$sel_sticky} { if {$sel_anchor eq ""} { set sel_anchor [list $cy $cx] }; set clear_sel 0 }
            }
            DOWN {
                if {$::typewriter_mode && $::cfg_hemingway_mode} {}  \
                elseif {$vi < [llength $vrows]-1} { if {$sticky<0} {set sticky $scx}; lassign [tui-v2l $vrows [expr {$vi+1}] $sticky] cy cx }
                set rst 0
                if {$sel_sticky} { if {$sel_anchor eq ""} { set sel_anchor [list $cy $cx] }; set clear_sel 0 }
            }
            SHIFT-UP {
                if {!($::typewriter_mode && $::cfg_hemingway_mode)} {
                    set sel_sticky 0
                    if {$sel_anchor eq ""} { set sel_anchor [list $cy $cx] }
                    if {$vi > 0} { if {$sticky<0} {set sticky $scx}; lassign [tui-v2l $vrows [expr {$vi-1}] $sticky] cy cx }
                    set rst 0; set clear_sel 0
                }
            }
            SHIFT-DOWN {
                if {!($::typewriter_mode && $::cfg_hemingway_mode)} {
                    set sel_sticky 0
                    if {$sel_anchor eq ""} { set sel_anchor [list $cy $cx] }
                    if {$vi < [llength $vrows]-1} { if {$sticky<0} {set sticky $scx}; lassign [tui-v2l $vrows [expr {$vi+1}] $sticky] cy cx }
                    set rst 0; set clear_sel 0
                }
            }
            SHIFT-LEFT {
                if {!($::typewriter_mode && $::cfg_hemingway_mode)} {
                    set sel_sticky 0
                    if {$sel_anchor eq ""} { set sel_anchor [list $cy $cx] }
                    if {$cx > 0} { incr cx -1 } elseif {$cy > 1} { incr cy -1; set cx [string length [lindex $lines [expr {$cy-1}]]] }
                    set clear_sel 0
                }
            }
            SHIFT-RIGHT {
                if {!($::typewriter_mode && $::cfg_hemingway_mode)} {
                    set sel_sticky 0
                    if {$sel_anchor eq ""} { set sel_anchor [list $cy $cx] }
                    if {$cx < [string length [lindex $lines [expr {$cy-1}]]]} { incr cx
                    } elseif {$cy < [llength $lines]} { incr cy; set cx 0 }
                    set clear_sel 0
                }
            }
            SHIFT-HOME {
                if {!($::typewriter_mode && $::cfg_hemingway_mode)} {
                    set sel_sticky 0
                    if {$sel_anchor eq ""} { set sel_anchor [list $cy $cx] }
                    set cx [lindex [lindex $vrows $vi] 1]
                    set clear_sel 0
                }
            }
            SHIFT-END {
                if {!($::typewriter_mode && $::cfg_hemingway_mode)} {
                    set sel_sticky 0
                    if {$sel_anchor eq ""} { set sel_anchor [list $cy $cx] }
                    set cx [lindex [lindex $vrows $vi] 2]
                    set clear_sel 0
                }
            }
            LEFT {
                if {$::typewriter_mode && $::cfg_hemingway_mode} {} elseif {$sel_sticky} {
                    if {$cx > 0} { incr cx -1 } elseif {$cy > 1} { incr cy -1; set cx [string length [lindex $lines [expr {$cy-1}]]] }
                    set clear_sel 0
                } elseif {$sel_anchor ne ""} {
                    lassign [tui-sel-range $sel_anchor $cy $cx] cy cx
                } elseif {$cx > 0} { incr cx -1
                } elseif {$cy > 1} { incr cy -1; set cx [string length [lindex $lines [expr {$cy-1}]]] }
            }
            RIGHT {
                if {$::typewriter_mode && $::cfg_hemingway_mode} {} elseif {$sel_sticky} {
                    if {$cx < [string length [lindex $lines [expr {$cy-1}]]]} { incr cx
                    } elseif {$cy < [llength $lines]} { incr cy; set cx 0 }
                    set clear_sel 0
                } elseif {$sel_anchor ne ""} {
                    lassign [tui-sel-range $sel_anchor $cy $cx] sly scx_ ely ecx_
                    set cy $ely; set cx $ecx_
                } elseif {$cx < [string length [lindex $lines [expr {$cy-1}]]]} { incr cx
                } elseif {$cy < [llength $lines]} { incr cy; set cx 0 }
            }
            CTRL-UP {
                set r [expr {$cy - 1}]
                while {$r > 1 && [string trim [lindex $lines [expr {$r-1}]]] eq ""} { incr r -1 }
                while {$r > 1 && [string trim [lindex $lines [expr {$r-2}]]] ne ""} { incr r -1 }
                set cy [expr {max(1,$r)}]; set cx 0; set rst 0
            }
            CTRL-DOWN {
                set r $cy; set _nl [llength $lines]
                while {$r <= $_nl && [string trim [lindex $lines [expr {$r-1}]]] ne ""} { incr r }
                while {$r <= $_nl && [string trim [lindex $lines [expr {$r-1}]]] eq ""} { incr r }
                set cy [expr {min($_nl,$r)}]; set cx 0; set rst 0
            }
            CTRL-LEFT {
                if {$cx == 0 && $cy > 1} {
                    incr cy -1; set cx [string length [lindex $lines [expr {$cy-1}]]]
                }
                set l [lindex $lines [expr {$cy-1}]]
                while {$cx > 0 && [string index $l [expr {$cx-1}]] eq " "} { incr cx -1 }
                while {$cx > 0 && [string index $l [expr {$cx-1}]] ne " "} { incr cx -1 }
                set rst 0
            }
            CTRL-RIGHT {
                set l [lindex $lines [expr {$cy-1}]]; set _nl [llength $lines]
                set len [string length $l]
                while {$cx < $len && [string index $l $cx] ne " "} { incr cx }
                while {$cx < $len && [string index $l $cx] eq " "}  { incr cx }
                if {$cx >= $len && $cy < $_nl} { incr cy; set cx 0 }
                set rst 0
            }
            HOME { set cx [lindex [lindex $vrows $vi] 1] }
            END  { set cx [lindex [lindex $vrows $vi] 2] }
            PPAGE {
                if {$sticky<0} {set sticky $scx}
                lassign [tui-v2l $vrows [expr {max(0,$vi-$th)}] $sticky] cy cx; set rst 0
            }
            NPAGE {
                if {$sticky<0} {set sticky $scx}
                lassign [tui-v2l $vrows [expr {min([llength $vrows]-1,$vi+$th)}] $sticky] cy cx; set rst 0
            }
            BACKSPACE {
                if {!($::typewriter_mode && $::cfg_hemingway_mode)} {
                    tui-push-undo
                    if {$sel_anchor ne ""} {
                        lassign [tui-sel-delete $lines $sel_anchor $cy $cx] lines cy cx; tui-mark-dirty
                    } elseif {$cx > 0} {
                        set l [lindex $lines [expr {$cy-1}]]
                        lset lines [expr {$cy-1}] "[string range $l 0 [expr {$cx-2}]][string range $l $cx end]"
                        incr cx -1; tui-mark-line-dirty
                    } elseif {$cy > 1} {
                        set cx [string length [lindex $lines [expr {$cy-2}]]]
                        lset lines [expr {$cy-2}] "[lindex $lines [expr {$cy-2}]][lindex $lines [expr {$cy-1}]]"
                        set lines [lreplace $lines [expr {$cy-1}] [expr {$cy-1}]]
                        incr cy -1; tui-mark-dirty
                    }
                }
            }
            DC {
                if {!($::typewriter_mode && $::cfg_hemingway_mode)} {
                    tui-push-undo
                    if {$sel_anchor ne ""} {
                        lassign [tui-sel-delete $lines $sel_anchor $cy $cx] lines cy cx; tui-mark-dirty
                    } else {
                        set l [lindex $lines [expr {$cy-1}]]
                        if {$cx < [string length $l]} {
                            lset lines [expr {$cy-1}] "[string range $l 0 [expr {$cx-1}]][string range $l [expr {$cx+1}] end]"
                            tui-mark-line-dirty
                        } elseif {$cy < [llength $lines]} {
                            lset lines [expr {$cy-1}] "${l}[lindex $lines $cy]"
                            set lines [lreplace $lines $cy $cy]; tui-mark-dirty
                        }
                    }
                }
            }
            ENTER {
                tui-push-undo
                if {$sel_anchor ne ""} { lassign [tui-sel-delete $lines $sel_anchor $cy $cx] lines cy cx; tui-mark-dirty }
                set l [lindex $lines [expr {$cy-1}]]
                set lines [linsert [lreplace $lines [expr {$cy-1}] [expr {$cy-1}] \
                    [string range $l 0 [expr {$cx-1}]]] $cy [string range $l $cx end]]
                incr cy; set cx 0; tui-mark-dirty
                # >>> DOS-ONLY (stripped from non-DOS builds by the Makefile - see CLAUDE.build.md)
                if {$::tcl_platform(os) eq "msdosdjgpp"} {
                    puts -nonewline "\033\[2J\033\[H"
                }
                # <<< DOS-ONLY
            }
            TAB {
                tui-push-undo
                if {$sel_anchor ne ""} { lassign [tui-sel-delete $lines $sel_anchor $cy $cx] lines cy cx; tui-mark-dirty }
                set l [lindex $lines [expr {$cy-1}]]
                lset lines [expr {$cy-1}] "[string range $l 0 [expr {$cx-1}]]\t[string range $l $cx end]"
                incr cx 1; tui-mark-line-dirty
            }
            default {
                set c [scan $key %c]
                if {$key eq $::cfg_tui_save} {
                    if {$filepath eq ""} {
                        tui-scratchpad-save $rows $cols lines filepath dirty
                        if {$filepath ne ""} {
                            set file_mtime_known [file mtime $filepath]
                            set message [t ed_saved]; set msg_time [clock seconds]
                        }
                    } elseif {$readonly} {
                        if {[tui-confirm [format [t ed_save_readonly] [file tail $filepath]] $rows $cols]} {
                            set _dir [file dirname $filepath]
                            set _name [string trim [tui-prompt "[t help_save_as]: " $rows $cols]]
                            if {$_name ne ""} {
                                if {[file extension $_name] eq ""} { append _name $::FILE_EXT }
                                set _fp [file join $_dir $_name]
                                if {![file exists $_fp] || [tui-confirm "\"[file tail $_fp]\" exists. Overwrite?" $rows $cols]} {
                                    tui-save-file $_fp $lines
                                    set filepath $_fp; set readonly 0
                                    set file_mtime_known [file mtime $filepath]
                                    recent-push $filepath
                                    set dirty 0; set message [t ed_saved]; set msg_time [clock seconds]
                                }
                            }
                        }
                    } else {
                        tui-save-file $filepath $lines
                        if {$wc_dirty} { tui-compute-wc }
                        if {$_fswap != 2} { daily-update $wc_cached }
                        set file_mtime_known [file mtime $filepath]
                        cursor-put $filepath $cy $cx
                        set dirty 0; set message [t ed_saved]; set msg_time [clock seconds]
                    }
                    set clear_sel 0
                } elseif {$::tui_cmd_mode} {
                    # In command mode
                    if {$key eq $::cfg_tui_cmd_mode} {
                        set ::tui_cmd_mode 0
                        set message ""
                        set msg_time [clock seconds]
                        set clear_sel 0
                    } elseif {$key eq "p"} {
                        # Pause if running, resume from saved value if paused
                        if {$::timer_active} { timer-pause } else { timer-resume }
                        set ::tui_cmd_mode 0
                        set message ""
                        set msg_time [clock seconds]
                        set clear_sel 0
                    } elseif {$key eq "t"} {
                        # Start if inactive, reset if active
                        if {$::timer_active} { timer-reset } else { timer-start }
                        set ::tui_cmd_mode 0
                        set message ""
                        set msg_time [clock seconds]
                        set clear_sel 0
                    } elseif {$key eq "q"} {
                        # Quit/close file, exit command mode first
                        set ::tui_cmd_mode 0
                        set _rsl [expr {$_fswap==2 ? $lines : $split_r_lines}]
                        set _rsd [expr {$_fswap==2 ? $dirty : $split_r_dirty}]
                        set _rsf [expr {$_fswap==2 ? $filepath : $split_r_fp}]
                        tui-split-save-right [expr {$split && $split_ws2_mode}] $::ws_n $_rsl $_rsd $_rsf
                        lassign [tui-size] rows cols
                        if {$dirty} {
                            if {$readonly} {
                                if {![tui-confirm [t ed_save_readonly_quit] $rows $cols]} {
                                    set clear_sel 0
                                } else {
                                    if {$filepath ne ""} { daily-update $wc_cached; cursor-put $filepath $cy $cx }
                                    if {![tui-ws-check-inactive-dirty $rows $cols]} { set clear_sel 0 } else {
                                        set ::session_file ""; return
                                    }
                                }
                            } else {
                                set r [tui-yesnocancel [t ed_save_before_tui] $rows $cols]
                                if {$r eq "cancel"} {
                                    set clear_sel 0
                                } else {
                                    if {$r eq "yes"} {
                                        if {$filepath eq ""} {
                                            tui-scratchpad-save $rows $cols lines filepath dirty
                                        } else {
                                            tui-save-file $filepath $lines
                                            set dirty 0
                                        }
                                    }
                                    if {!$dirty && $filepath ne ""} { set file_mtime_known [file mtime $filepath] }
                                    if {$filepath ne ""} { daily-update $wc_cached; cursor-put $filepath $cy $cx }
                                    if {($r eq "yes" && $dirty) || ![tui-ws-check-inactive-dirty $rows $cols]} { set clear_sel 0 } else {
                                        set ::session_file ""; return
                                    }
                                }
                            }
                        } else {
                            if {$filepath ne ""} { daily-update $wc_cached; cursor-put $filepath $cy $cx }
                            if {![tui-ws-check-inactive-dirty $rows $cols]} { set clear_sel 0 } else {
                                set ::session_file ""; return
                            }
                        }
                    } elseif {$key eq "s"} {
                        lassign [tui-size] rows cols
                        if {$wc_dirty} { tui-compute-wc }
                        if {$filepath ne ""} {
                            if {$_fswap != 2} { daily-update $wc_cached }
                            set _r [tui-stats-dialog $filepath $rows $cols]
                            if {$_r ne ""} { set message $_r; set msg_time [clock seconds] }
                        } else {
                            set _sp [scratchpad-stats-record [join $lines "\n"] $wc_cached]
                            set _r [tui-stats-dialog $_sp $rows $cols]
                            if {$_r ne ""} { set message $_r; set msg_time [clock seconds] }
                        }
                        set ::tui_cmd_mode 0
                        puts -nonewline "\033\[2J\033\[H"; flush stdout
                        set wrap_dirty 1
                        set clear_sel 0
                    } elseif {$key eq "w"} {
                        lassign [tui-size] rows cols
                        if {[info procs tui-word-occurrences] ne ""} {
                            set _ap $filepath
                            if {$_ap eq ""} { set _ap [scratch-tmpfile [join $lines "\n"]] }
                            tui-word-occurrences $_ap $rows $cols
                            if {$filepath eq ""} { catch {file delete $_ap} }
                        }
                        set ::tui_cmd_mode 0
                        set message ""
                        puts -nonewline "\033\[2J\033\[H"; flush stdout
                        set wrap_dirty 1
                        set clear_sel 0
                    } elseif {$key eq "a"} {
                        lassign [tui-size] rows cols
                        if {[info procs tui-analyse-dialog] ne ""} {
                            set _ap $filepath
                            if {$_ap eq ""} { set _ap [scratch-tmpfile [join $lines "\n"]] }
                            tui-analyse-dialog $_ap $rows $cols $cy [tui-sel-single-word $lines $sel_anchor $cy $cx]
                            if {$filepath eq ""} { catch {file delete $_ap} }
                            if {$::tui_rep_jump ne ""} {
                                set cy [expr {min($::tui_rep_jump, [llength $lines])}]; set cx 0
                            }
                        }
                        set ::tui_cmd_mode 0
                        set message ""
                        puts -nonewline "\033\[2J\033\[H"; flush stdout
                        set wrap_dirty 1
                        set clear_sel 0
                    } elseif {$key eq "y"} {
                        lassign [tui-size] rows cols
                        if {[info procs tui-synonyms-dialog] ne ""} {
                            set _word [tui-word-at [lindex $lines [expr {$cy-1}]] $cx]
                            if {$_word ne ""} { tui-synonyms-dialog $_word $rows $cols }
                        }
                        set ::tui_cmd_mode 0
                        set message ""
                        puts -nonewline "\033\[2J\033\[H"; flush stdout
                        set wrap_dirty 1
                        set clear_sel 0
                    } elseif {$key eq "b"} {
                        set ::tui_cmd_mode 0
                        set _rsl [expr {$_fswap==2 ? $lines : $split_r_lines}]
                        set _rsd [expr {$_fswap==2 ? $dirty : $split_r_dirty}]
                        set _rsf [expr {$_fswap==2 ? $filepath : $split_r_fp}]
                        tui-split-save-right [expr {$split && $split_ws2_mode}] $::ws_n $_rsl $_rsd $_rsf
                        lassign [tui-size] rows cols
                        if {$dirty} {
                            if {$readonly} {
                                if {![tui-confirm [t ed_save_readonly_quit] $rows $cols]} {
                                    set clear_sel 0
                                } else {
                                    if {$filepath ne ""} { daily-update $wc_cached; cursor-put $filepath $cy $cx }
                                    if {![tui-ws-check-inactive-dirty $rows $cols]} { set clear_sel 0 } else {
                                        set ::session_file ""; return
                                    }
                                }
                            } else {
                                set r [tui-yesnocancel [t ed_save_before_tui] $rows $cols]
                                if {$r eq "cancel"} {
                                    set clear_sel 0
                                } else {
                                    if {$r eq "yes"} {
                                        if {$filepath eq ""} {
                                            tui-scratchpad-save $rows $cols lines filepath dirty
                                        } else {
                                            tui-save-file $filepath $lines
                                            set dirty 0
                                        }
                                    }
                                    if {!$dirty && $filepath ne ""} { set file_mtime_known [file mtime $filepath] }
                                    if {$filepath ne ""} { daily-update $wc_cached; cursor-put $filepath $cy $cx }
                                    if {($r eq "yes" && $dirty) || ![tui-ws-check-inactive-dirty $rows $cols]} { set clear_sel 0 } else {
                                        set ::session_file ""; return
                                    }
                                }
                            }
                        } else {
                            if {$filepath ne ""} { daily-update $wc_cached; cursor-put $filepath $cy $cx }
                            if {![tui-ws-check-inactive-dirty $rows $cols]} { set clear_sel 0 } else {
                                set ::session_file ""; return
                            }
                        }
                    } elseif {$key ne ""} {
                        # Any non-empty key exits command mode
                        set ::tui_cmd_mode 0
                        set message ""
                        set msg_time [clock seconds]
                        set clear_sel 0
                    }
                } elseif {$key eq $::cfg_tui_cmd_mode} {
                    set ::tui_cmd_mode 1
                    set ::tui_cmd_idx 0
                    set message [tui-cmd-message $::tui_cmd_idx]
                    set msg_time [clock seconds]
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_close} {
                    set _rsl [expr {$_fswap==2 ? $lines : $split_r_lines}]
                    set _rsd [expr {$_fswap==2 ? $dirty : $split_r_dirty}]
                    set _rsf [expr {$_fswap==2 ? $filepath : $split_r_fp}]
                    tui-split-save-right [expr {$split && $split_ws2_mode}] $::ws_n $_rsl $_rsd $_rsf
                    lassign [tui-size] rows cols
                    if {$dirty} {
                        if {$readonly} {
                            if {![tui-confirm [t ed_save_readonly_quit] $rows $cols]} {
                                set clear_sel 0
                            } else {
                                if {$filepath ne ""} { daily-update $wc_cached; cursor-put $filepath $cy $cx }
                                if {![tui-ws-check-inactive-dirty $rows $cols]} { set clear_sel 0 } else {
                                    set ::session_file ""; return
                                }
                            }
                        } else {
                            set r [tui-yesnocancel [t ed_save_before_tui] $rows $cols]
                            if {$r eq "cancel"} {
                                set clear_sel 0
                            } else {
                                if {$r eq "yes"} {
                                    if {$filepath eq ""} {
                                        tui-scratchpad-save $rows $cols lines filepath dirty
                                    } else {
                                        tui-save-file $filepath $lines
                                        set dirty 0
                                    }
                                }
                                if {!$dirty && $filepath ne ""} { set file_mtime_known [file mtime $filepath] }
                                if {$filepath ne ""} { daily-update $wc_cached; cursor-put $filepath $cy $cx }
                                if {($r eq "yes" && $dirty) || ![tui-ws-check-inactive-dirty $rows $cols]} { set clear_sel 0 } else {
                                    set ::session_file ""; return
                                }
                            }
                        }
                    } else {
                        if {$filepath ne ""} { daily-update $wc_cached; cursor-put $filepath $cy $cx }
                        if {![tui-ws-check-inactive-dirty $rows $cols]} { set clear_sel 0 } else {
                            set ::session_file ""; return
                        }
                    }
                } elseif {$key eq $::cfg_tui_open} {
                    lassign [tui-size] rows cols
                    set _start [expr {$filepath ne "" ? [file dirname $filepath] : ""}]
                    set _picked [tui-open-dialog $rows $cols $_start]
                    puts -nonewline "\033\[2J\033\[H"; flush stdout
                    set wrap_dirty 1
                    if {$_picked ne "" && $dirty && ($filepath eq "" || $readonly)} {
                        set r [tui-yesnocancel [t ed_save_before_tui] $rows $cols]
                        if {$r eq "yes"} { tui-scratchpad-save $rows $cols lines filepath dirty }
                        if {$r eq "cancel" || ($r eq "yes" && $dirty)} {
                            set _picked ""
                        } elseif {$r eq "yes"} {
                            set readonly 0
                        }
                    }
                    if {$_picked eq ""} {
                        set clear_sel 0
                    } else {
                        set _rsl [expr {$_fswap==2 ? $lines : $split_r_lines}]
                        set _rsd [expr {$_fswap==2 ? $dirty : $split_r_dirty}]
                        set _rsf [expr {$_fswap==2 ? $filepath : $split_r_fp}]
                        tui-split-save-right [expr {$split && $split_ws2_mode}] $::ws_n $_rsl $_rsd $_rsf
                        if {$filepath ne "" && !$readonly} { tui-save-file $filepath $lines; daily-update $wc_cached; cursor-put $filepath $cy $cx }
                        set ::session_file ""; set dirty 0
                        set ::tui_open_pick $_picked
                        return "__open__"
                    }
                } elseif {$key eq $::cfg_tui_undo} {
                    if {!($::typewriter_mode && $::cfg_hemingway_mode) && [llength $undo_stack] > 0} {
                        lappend redo_stack [list $lines $cy $cx]
                        lassign [lindex $undo_stack end] lines cy cx
                        set undo_stack [lrange $undo_stack 0 end-1]; tui-mark-dirty
                    }
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_redo} {
                    if {[llength $redo_stack] > 0} {
                        lappend undo_stack [list $lines $cy $cx]
                        lassign [lindex $redo_stack end] lines cy cx
                        set redo_stack [lrange $redo_stack 0 end-1]; tui-mark-dirty
                    }
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_sticky_sel} {
                    if {$sel_sticky} {
                        set sel_sticky 0; set sel_anchor ""
                    } else {
                        set sel_sticky 1; set sel_anchor [list $cy $cx]
                    }
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_select_all} {
                    set sel_anchor [list 1 0]
                    set cy [llength $lines]; set cx [string length [lindex $lines end]]
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_copy} {
                    set txt [tui-sel-text $lines $sel_anchor $cy $cx]
                    if {$txt ne ""} { tui-copy $txt; set message "copied"; set msg_time [clock seconds] }
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_cut} {
                    set txt [tui-sel-text $lines $sel_anchor $cy $cx]
                    if {$txt ne ""} {
                        tui-push-undo; tui-copy $txt
                        lassign [tui-sel-delete $lines $sel_anchor $cy $cx] lines cy cx
                        tui-mark-dirty; set message "cut"; set msg_time [clock seconds]
                    }
                } elseif {$key eq $::cfg_tui_paste || [string match "PASTE:*" $key]} {
                    if {[string match "PASTE:*" $key]} {
                        set txt [string range $key 6 end]
                    } else {
                        set txt [tui-paste]
                    }
                    if {$txt ne ""} {
                        tui-push-undo
                        if {$sel_anchor ne ""} { lassign [tui-sel-delete $lines $sel_anchor $cy $cx] lines cy cx }
                        set plines [split $txt "\n"]
                        set l [lindex $lines [expr {$cy-1}]]
                        set pre [string range $l 0 [expr {$cx-1}]]
                        set post [string range $l $cx end]
                        if {[llength $plines] == 1} {
                            lset lines [expr {$cy-1}] "${pre}${txt}${post}"
                            incr cx [string length $txt]
                        } else {
                            set nl [list "${pre}[lindex $plines 0]"]
                            foreach pl [lrange $plines 1 end-1] { lappend nl $pl }
                            lappend nl "[lindex $plines end]${post}"
                            set lines [lreplace $lines [expr {$cy-1}] [expr {$cy-1}] {*}$nl]
                            incr cy [expr {[llength $plines]-1}]
                            set cx [string length [lindex $plines end]]
                        }
                        tui-mark-dirty
                    }
                } elseif {$key eq $::cfg_tui_find || $key eq $::cfg_tui_find_prev} {
                    lassign [tui-size] rows cols
                    set dir [expr {$key eq $::cfg_tui_find ? 1 : -1}]
                    set term [string trim [tui-prompt "find" $rows $cols dir]]
                    if {!$::tui_escaped} {
                        if {$term ne ""} { set ::tui_search $term }
                        if {$::tui_search ne ""} {
                            set pos [tui-find-pos $lines $::tui_search $cy $cx $dir]
                            if {[llength $pos]} {
                                lassign $pos cy cx
                            } else { set message "not found: $::tui_search"; set msg_time [clock seconds] }
                        }
                    }
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_replace} {
                    lassign [tui-size] rows cols
                    set term [string trim [tui-prompt "find: " $rows $cols]]
                    if {$term ne ""} { set ::tui_search $term }
                    if {$::tui_search ne ""} {
                        set repl [tui-prompt "replace with (ESC=cancel): " $rows $cols]
                        if {!$::tui_escaped} {
                            set count 0; set new_lines {}
                            foreach l $lines {
                                set out ""; set pos 0
                                while 1 {
                                    set idx [string first [string tolower $::tui_search] [string tolower $l] $pos]
                                    if {$idx < 0} { append out [string range $l $pos end]; break }
                                    append out [string range $l $pos [expr {$idx-1}]]$repl
                                    set pos [expr {$idx + [string length $::tui_search]}]; incr count
                                }
                                lappend new_lines $out
                            }
                            if {$count > 0} {
                                tui-push-undo; set lines $new_lines; tui-mark-dirty
                                set message "replaced $count occurrence[expr {$count!=1?{s}:{}}]"
                                set msg_time [clock seconds]
                                set cy [expr {max(1, min($cy, [llength $lines]))}]
                                set cx [expr {max(0, min($cx, [string length [lindex $lines [expr {$cy-1}]]]))}]
                            } else { set message "not found: $::tui_search"; set msg_time [clock seconds] }
                        }
                    }
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_goto} {
                    lassign [tui-size] rows cols
                    set num [tui-prompt "go to line: " $rows $cols]
                    if {[string is integer -strict $num] && $num >= 1} {
                        set cy [expr {min($num, [llength $lines])}]; set cx 0
                    }
                } elseif {$key eq $::cfg_tui_toc} {
                    lassign [tui-size] rows cols
                    set target [tui-toc $lines $rows $cols $cy $filepath]
                    puts -nonewline "\033\[2J"
                    if {[llength $target] >= 2} {
                        set cy [lindex $target 0]; set cx 0
                        set toc_jumped 1
                    }
                } elseif {$key eq $::cfg_tui_dark_toggle} {
                    set ::cfg_dark_mode [expr {!$::cfg_dark_mode}]
                    tui-reverse-video [expr {!$::cfg_dark_mode}]
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_typewriter} {
                    set ::typewriter_mode [expr {!$::typewriter_mode}]
                    set wrap_dirty 1; puts -nonewline "\033\[2J"
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_line_nums} {
                    set ::cfg_line_numbers [expr {$::cfg_line_numbers ? 0 : 1}]
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_help} {
                    lassign [tui-size] rows cols
                    if {$wc_dirty} { tui-compute-wc }
                    set _sel_wc -1; set _sel_cc -1
                    if {$sel_anchor ne ""} {
                        set _stxt [tui-sel-text $lines $sel_anchor $cy $cx]
                        set _sel_wc [llength [regexp -all -inline {\S+} $_stxt]]
                        set _sel_cc [string length $_stxt]
                    }
                    set _text_before_cursor [tui-text-before-cursor $lines $cy $cx]
                    set _cc_before [string length $_text_before_cursor]
                    set _cursor_pct [format "%.2f" [expr {$wc_cached > 0 \
                        ? [llength [regexp -all -inline {\S+} $_text_before_cursor]] \
                            * 100.0 / $wc_cached : 0}]]
                    tui-help-dialog $rows $cols $wc_cached $cc_cached $_sel_wc $_sel_cc \
                        [words-no-comments [join $lines "\n"]] $_cursor_pct $_cc_before
                    puts -nonewline "\033\[2J\033\[H"; flush stdout
                    set wrap_dirty 1
                    set clear_sel 0
                } elseif {$key eq "ALT-t"} {
                    if {$::timer_active} { timer-pause } else { timer-start }
                    set clear_sel 0
                } elseif {$key eq "ALT-T"} {
                    timer-reset
                    set clear_sel 0
                } elseif {$key eq $::cfg_tui_workspace} {
                    if {$split && $split_ws2_mode == 0} {
                        # F10 in same-file split: load WS2 into right pane
                        set ::ws_dual_mode 1
                        if {$::ws_n == 1} {
                            set split_r_fp $::ws2_filename; set split_r_dirty $::ws2_dirty; set _c $::ws2_content
                        } else {
                            set split_r_fp $::ws1_filename; set split_r_dirty $::ws1_dirty; set _c $::ws1_content
                        }
                        set split_r_lines [expr {$_c ne "" ? [split $_c "\n"] : [list ""]}]
                        set split_r_undo {}; set split_r_redo {}
                        lassign [tui-file-state $split_r_fp] split_r_readonly split_r_mtime
                        if {$_fswap} {
                            set cy 1; set cx 0; set scroll_y 0
                        } else {
                            set split_r_cy 1; set split_r_cx 0; set split_r_scroll 0
                        }
                        set split_r_wrap_dirty 1; set split_r_layout {}
                        set split_ws2_mode 1; set split_focus 1
                        set wrap_dirty 1; set prev_tw -1
                        puts -nonewline "\033\[2J"; flush stdout
                        set clear_sel 1
                    } elseif {$split && $split_ws2_mode == 1} {
                        # F10 in WS2 split: cycle focus (like F4)
                        set split_focus [expr {$split_focus == 1 ? 2 : 1}]
                        set clear_sel 1
                    } else {
                        # No split: normal workspace toggle
                        tui-split-save-right [expr {$split && $split_ws2_mode}] $::ws_n $split_r_lines $split_r_dirty $split_r_fp
                        if {$filepath ne ""} { cursor-put $filepath $cy $cx }
                        set ::tui_ws_save [dict create \
                            filepath $filepath lines $lines cy $cy cx $cx dirty $dirty]
                        set ::session_file ""; return "__ws_toggle__"
                    }
                } elseif {$key eq $::cfg_tui_split} {
                    if {$split} {
                        # Close split
                        if {$split_ws2_mode} {
                            set _rsl [expr {$_fswap==2 ? $lines : $split_r_lines}]
                            set _rsd [expr {$_fswap==2 ? $dirty : $split_r_dirty}]
                            set _rsf [expr {$_fswap==2 ? $filepath : $split_r_fp}]
                            tui-split-save-right 1 $::ws_n $_rsl $_rsd $_rsf
                        }
                        set split 0; set split_ws2_mode 0; set split_focus 1
                        set wrap_dirty 1; set prev_tw -1
                    } else {
                        # Open split: same-file by default
                        set split_r_cy $cy; set split_r_cx $cx; set split_r_scroll $scroll_y
                        set split_r_dirty 0; set split_r_fp $filepath
                        set split_r_lines $lines
                        set split_r_wrap_dirty 1; set split_r_layout {}
                        set split_ws2_mode 0; set split_focus 1
                        set split 1; set wrap_dirty 1; set prev_tw -1
                        # Like GUI: if WS2 was activated, load it into right pane immediately
                        if {$::ws_dual_mode} {
                            if {$::ws_n == 1} {
                                set split_r_fp $::ws2_filename
                                set split_r_dirty $::ws2_dirty
                                set _c $::ws2_content
                            } else {
                                set split_r_fp $::ws1_filename
                                set split_r_dirty $::ws1_dirty
                                set _c $::ws1_content
                            }
                            set split_r_lines [expr {$_c ne "" ? [split $_c "\n"] : [list ""]}]
                            set split_r_undo {}; set split_r_redo {}
                            lassign [tui-file-state $split_r_fp] split_r_readonly split_r_mtime
                            set split_r_cy 1; set split_r_cx 0; set split_r_scroll 0
                            set split_r_wrap_dirty 1; set split_r_layout {}
                            set split_ws2_mode 1
                        }
                    }
                    puts -nonewline "\033\[2J"; flush stdout
                    set clear_sel [expr {$split ? 0 : 1}]
                } elseif {$split && $key eq $::cfg_tui_split_focus} {
                    # F4: toggle focus between left and right pane
                    set split_focus [expr {$split_focus == 1 ? 2 : 1}]
                    set clear_sel 1
                } elseif {[regexp {^F[0-9]+$} $key]} {                          ;# ignore unknown F-keys
                    set clear_sel 0
                } elseif {$key eq ""} {                                          ;# timer tick, no key pressed
                    set clear_sel 0
                } elseif {[string length $key] == 1 && ($c eq "" || $c >= 32)} {
                    tui-push-undo
                    if {$sel_anchor ne ""} { lassign [tui-sel-delete $lines $sel_anchor $cy $cx] lines cy cx; tui-mark-dirty }
                    set l [lindex $lines [expr {$cy-1}]]
                    lset lines [expr {$cy-1}] "[string range $l 0 [expr {$cx-1}]]${key}[string range $l $cx end]"
                    incr cx [string length $key]; tui-mark-line-dirty
                }
            }
        }
        if {$_fswap} {
            eval $_unswap
        }
        if {$rst}       { set sticky -1 }
        if {$clear_sel} { set sel_anchor ""; set sel_sticky 0 }
    }
}

proc tui-info-dialog {text rows cols} {
    set _disp [string map [list $::HOME_DIR ~] $text]
    set _w [expr {min([string length $_disp] + 4, $cols)}]
    set _row [expr {$rows / 2}]
    set _lcol [expr {max(0, ($cols - $_w) / 2)}]
    puts -nonewline "\033\[2J\033\[H"
    foreach _r [list [expr {$_row-1}] [expr {$_row+1}]] {
        tui-move $_r 0; puts -nonewline "\033\[K"
    }
    tui-move $_row $_lcol
    tui-attr reverse
    puts -nonewline [string range "  $_disp  " 0 [expr {$_w-1}]]
    tui-attr off
    tui-bar [expr {$rows-1}] "  q / any key  close" "" $cols
    flush stdout
    set _k ""; while {$_k eq ""} { set _k [tui-getch] }
}

proc tui-stats-dialog {filepath rows cols} {
    if {!$::state_cache_valid} { state-load }
    set name [expr {$filepath eq [scratchpad-stats-path] ? "scratchpad" : [file tail $filepath]}]
    set _key [state-key $filepath]
    if {![dict exists $::daily_data $_key] || [dict size [dict get $::daily_data $_key]] == 0} {
        return [t br_stats_no_data]
    }
    set _fdata [dict get $::daily_data $_key]
    set _today [clock format [clock seconds] -format "%Y-%m-%d"]
    set _lines [list [list "  [t br_stats_title] - $name" 1] [list "" 0] \
        [list [format "  %-14s %s" "Date" "Words"] 1]]
    set _grand_total 0
    foreach _date [lsort -decreasing [dict keys $_fdata]] {
        set _n [dict get $_fdata $_date]
        incr _grand_total $_n
        set _lbl [expr {$_date eq $_today ? "$_date  <- [t br_stats_today]" : $_date}]
        lappend _lines [list [format "  %-28s %d" $_lbl $_n] 0]
    }
    lappend _lines [list "" 0]
    lappend _lines [list [format "  %-28s %d" [t br_stats_total] $_grand_total] 1]
    lappend _lines [list "" 0]
    set _h [llength $_lines]; set _w 46
    set _left [expr {max(0,($cols-$_w)/2)}]
    set _top  [expr {max(0,($rows-$_h)/2)}]
    puts -nonewline "\033\[2J\033\[H"
    for {set _i 0} {$_i < $_h} {incr _i} {
        tui-move [expr {$_top+$_i}] $_left
        lassign [lindex $_lines $_i] _txt _inv
        if {$_inv} { tui-attr reverse }
        puts -nonewline "[string range $_txt 0 [expr {$_w-1}]]\033\[K"
        if {$_inv} { tui-attr off }
    }
    tui-bar [expr {$rows-1}] "  c [t br_stats_clear]   q / Ctrl+H  close" "" $cols
    flush stdout
    while 1 {
        set _k ""; while {$_k eq ""} { set _k [tui-getch] }
        if {$_k eq "q" || $_k eq $::cfg_tui_help} break
        if {$_k eq "c"} {
            if {[tui-confirm [t br_stats_clear_confirm $name] $rows $cols]} {
                daily-clear $filepath
            }
            break
        }
    }
    return ""
}

proc tui-timer-alert {} {
    lassign [tui-size] rows cols
    while 1 {
        puts -nonewline "\033\[2J"
        set lines {}
        set empty_lines [expr {($rows - 3) / 2}]
        for {set i 0} {$i < $empty_lines} {incr i} { lappend lines "" }
        lappend lines ""
        lappend lines [string repeat " " [expr {($cols - 16) / 2}]] "TIMER FINISHED!"
        lappend lines ""
        for {set i 0} {$i < $empty_lines} {incr i} { lappend lines "" }

        for {set _i 0} {$_i < [llength $lines]} {incr _i} {
            tui-move $_i 0
            puts -nonewline [string range [lindex $lines $_i] 0 [expr {$cols-1}]]
            puts -nonewline "\033\[K"
        }
        tui-bar [expr {$rows-1}] "Press any key to continue" "" $cols
        flush stdout

        set key [tui-getch]
        if {$key ne ""} break
    }
    puts -nonewline "\033\[2J"
}

proc tui-config-dialog {rows cols} {
    catch {
        set timer_dur  $::cfg_timer_duration
        set timer_snd  $::cfg_timer_sound
        set timer_alrt $::cfg_timer_alert
        set timer_typ  $::cfg_timer_type
        set autosave_en  $::cfg_autosave_enabled
        set autosave_int $::cfg_autosave_interval
        set mouse_en     $::cfg_tui_mouse
        set tab 0
        set sel 0
        set max_timer 4
        set max_misc  3

        # Theme tab (src/tui-theme-editor.tcl) is an optional module - every
        # reference to it below is guarded by $_has_theme so this dialog
        # falls back to its original two tabs when the module is excluded
        # from the build (TUI_THEME_EDITOR=no).
        set _has_theme [expr {[info procs tui-theme-editor-init] ne ""}]
        set ntabs [expr {$_has_theme ? 3 : 2}]
        set max_theme 0
        if {$_has_theme} {
            set theme_state [tui-theme-editor-init]
            set max_theme [tui-theme-editor-field-count]
        }

        puts -nonewline "\033\[2J\033\[H"; flush stdout

        while 1 {
            puts -nonewline "\033\[H"

            set _tab0 [expr {$tab == 0 ? "\033\[7m [t config_tab_timer] \033\[m" : " [t config_tab_timer] "}]
            set _tab1 [expr {$tab == 1 ? "\033\[7m [t config_tab_misc] \033\[m"  : " [t config_tab_misc] "}]

            set _hdr "  Config  $_tab0  $_tab1"
            if {$_has_theme} {
                set _tab2 [expr {$tab == 2 ? "\033\[7m [t config_tab_theme] \033\[m" : " [t config_tab_theme] "}]
                append _hdr "  $_tab2"
            }
            append _hdr "   (TAB to switch)"

            set _lines {}
            lappend _lines $_hdr
            lappend _lines ""

            if {$tab == 0} {
                lappend _lines "  [t timer_section]"
                set _dur_mark  [expr {$sel == 0 ? ">" : " "}]
                lappend _lines "  $_dur_mark [t timer_duration] ${timer_dur}'00\""
                set _type_mark [expr {$sel == 1 ? ">" : " "}]
                lappend _lines "  $_type_mark [t timer_type] $timer_typ"
                set _snd_mark  [expr {$sel == 2 ? ">" : " "}]
                set _snd_txt   [expr {$timer_snd  ? "on" : "off"}]
                lappend _lines "  $_snd_mark [t timer_sound] \[$_snd_txt\]"
                set _alrt_mark [expr {$sel == 3 ? ">" : " "}]
                set _alrt_txt  [expr {$timer_alrt ? "on" : "off"}]
                lappend _lines "  $_alrt_mark [t timer_alert] \[$_alrt_txt\]"
            } elseif {$tab == 1} {
                lappend _lines "  [t autosave_section]"
                set _aen_mark  [expr {$sel == 0 ? ">" : " "}]
                set _aen_txt   [expr {$autosave_en ? "on" : "off"}]
                lappend _lines "  $_aen_mark [t autosave_enabled] \[$_aen_txt\]"
                set _aint_mark [expr {$sel == 1 ? ">" : " "}]
                lappend _lines "  $_aint_mark [t autosave_interval] $autosave_int"
                set _mouse_mark [expr {$sel == 2 ? ">" : " "}]
                set _mouse_txt  [expr {$mouse_en ? "on" : "off"}]
                lappend _lines "  $_mouse_mark [t tui_mouse_enabled] \[$_mouse_txt\]"
            } else {
                foreach _l [tui-theme-editor-lines $theme_state $sel] { lappend _lines $_l }
            }
            lappend _lines ""

            for {set _i 0} {$_i < [llength $_lines]} {incr _i} {
                tui-move $_i 0
                puts -nonewline [string range [lindex $_lines $_i] 0 [expr {$cols-1}]]
                puts -nonewline "\033\[K"
            }

            set hint "TAB: switch tab  UP/DOWN: nav  LEFT/RIGHT: adjust"
            if {$_has_theme} { append hint "  h:hex" }
            append hint "  s:save  q:cancel"
            tui-bar [expr {$rows-1}] $hint "" $cols
            flush stdout

            set max_fields [expr {$tab == 0 ? $max_timer : ($tab == 1 ? $max_misc : $max_theme)}]
            set key [tui-getch]
            switch -- $key {
                TAB {
                    set tab [expr {($tab + 1) % $ntabs}]
                    set sel 0
                    puts -nonewline "\033\[2J"
                }
                UP - k { if {$sel > 0} { incr sel -1 } }
                DOWN - j { if {$sel < [expr {$max_fields-1}]} { incr sel 1 } }
                LEFT {
                    if {$tab == 0} {
                        if {$sel == 0 && $timer_dur > 1}  { incr timer_dur -1 }
                        if {$sel == 1} { set timer_typ [expr {$timer_typ eq "countdown" ? "stopwatch" : "countdown"}] }
                        if {$sel == 2} { set timer_snd  [expr {!$timer_snd}] }
                        if {$sel == 3} { set timer_alrt [expr {!$timer_alrt}] }
                    } elseif {$tab == 1} {
                        if {$sel == 0} { set autosave_en [expr {!$autosave_en}] }
                        if {$sel == 1 && $autosave_int > 1} { incr autosave_int -1 }
                        if {$sel == 2} { set mouse_en [expr {!$mouse_en}] }
                    } else {
                        set theme_state [tui-theme-editor-key $theme_state $sel LEFT $rows $cols]
                    }
                }
                RIGHT {
                    if {$tab == 0} {
                        if {$sel == 0 && $timer_dur < 120} { incr timer_dur }
                        if {$sel == 1} { set timer_typ [expr {$timer_typ eq "countdown" ? "stopwatch" : "countdown"}] }
                        if {$sel == 2} { set timer_snd  [expr {!$timer_snd}] }
                        if {$sel == 3} { set timer_alrt [expr {!$timer_alrt}] }
                    } elseif {$tab == 1} {
                        if {$sel == 0} { set autosave_en [expr {!$autosave_en}] }
                        if {$sel == 1 && $autosave_int < 60} { incr autosave_int }
                        if {$sel == 2} { set mouse_en [expr {!$mouse_en}] }
                    } else {
                        set theme_state [tui-theme-editor-key $theme_state $sel RIGHT $rows $cols]
                    }
                }
                " " {
                    if {$tab == 0} {
                        if {$sel == 1} { set timer_typ [expr {$timer_typ eq "countdown" ? "stopwatch" : "countdown"}] }
                        if {$sel == 2} { set timer_snd  [expr {!$timer_snd}] }
                        if {$sel == 3} { set timer_alrt [expr {!$timer_alrt}] }
                    } elseif {$tab == 1} {
                        if {$sel == 0} { set autosave_en [expr {!$autosave_en}] }
                        if {$sel == 2} { set mouse_en [expr {!$mouse_en}] }
                    } else {
                        set theme_state [tui-theme-editor-key $theme_state $sel " " $rows $cols]
                    }
                }
                h {
                    if {$tab == 2 && $_has_theme} {
                        set theme_state [tui-theme-editor-key $theme_state $sel h $rows $cols]
                    }
                }
                ENTER {
                    if {$tab == 2 && $_has_theme} {
                        set theme_state [tui-theme-editor-key $theme_state $sel ENTER $rows $cols]
                    }
                }
                s {
                    set ::cfg_timer_duration  $timer_dur
                    set ::cfg_timer_type      $timer_typ
                    set ::cfg_timer_sound     $timer_snd
                    set ::cfg_timer_alert     $timer_alrt
                    set ::cfg_autosave_enabled  $autosave_en
                    set ::cfg_autosave_interval $autosave_int
                    set ::cfg_tui_mouse $mouse_en
                    # Apply live (same escape sequences as tui-init/tui-cleanup) -
                    # a running session shouldn't need a restart to see this take
                    # effect, unlike a hand-edited INI.
                    if {$mouse_en} { puts -nonewline "\033\[?1002h\033\[?1006h" } \
                    else            { puts -nonewline "\033\[?1006l\033\[?1002l" }
                    if {$_has_theme} { tui-theme-editor-apply $theme_state }
                    ini-save
                    break
                }
                q - "\x1B" { break }
            }
        }
    }
}

proc tui-split-save-right {split ws_n r_lines r_dirty r_fp} {
    if {!$split} return
    set iws [expr {$ws_n == 1 ? 2 : 1}]
    set ::ws${iws}_content    [join $r_lines "\n"]
    set ::ws${iws}_dirty      $r_dirty
    set ::ws${iws}_filename   $r_fp
    set ::ws${iws}_scratchpad [expr {$r_fp eq ""}]
    # tui-ws-run reloads the other workspace from ::tui_ws_bg on F10
    if {[info exists ::tui_ws_bg]} {
        set cy 1; set cx 0
        if {[dict get $::tui_ws_bg filepath] eq $r_fp} {
            set cy [dict get $::tui_ws_bg cy]; set cx [dict get $::tui_ws_bg cx]
        }
        set ::tui_ws_bg [dict create filepath $r_fp lines $r_lines cy $cy cx $cx dirty $r_dirty]
    }
}

proc tui-ws-check-inactive-dirty {rows cols} {
    if {!$::ws_dual_mode} { return 1 }
    if {$::ws_n == 1} {
        set iws 2;  set ifn $::ws2_filename;  set isp $::ws2_scratchpad
        set idirty $::ws2_dirty;  set icontent $::ws2_content
    } else {
        set iws 1;  set ifn $::ws1_filename;  set isp $::ws1_scratchpad
        set idirty $::ws1_dirty;  set icontent $::ws1_content
    }
    if {!$idirty || ($ifn eq "" && !$isp)} { return 1 }
    set _name [expr {$isp ? "scratchpad \[$iws\]" : "[file tail $ifn] \[$iws\]"}]
    set r [tui-yesnocancel "$_name: [t ed_save_before_tui]" $rows $cols]
    if {$r eq "cancel"} { return 0 }
    if {$r eq "yes"} {
        if {$ifn eq "" || ([file exists $ifn] && ![file writable $ifn])} {
            set ilines [split $icontent "\n"]; set ifp ""; set unsaved 1
            tui-scratchpad-save $rows $cols ilines ifp unsaved
            if {$unsaved} { return 0 }
        } else {
            tui-save-file $ifn [split $icontent "\n"]
        }
        set ::ws${iws}_dirty 0
    }
    return 1
}

proc tui-ws-run {fp} {
    set ::tui_ws_bg [dict create filepath "" lines [list ""] cy 1 cx 0 dirty 0]
    set ::ws_n 1
    set ret [tui-editor $fp]
    while {$ret eq "__ws_toggle__" || $ret eq "__open__"} {
        if {$ret eq "__ws_toggle__"} {
            set ::ws_dual_mode 1
            set saved $::tui_ws_save
            set next  $::tui_ws_bg
            set ::tui_ws_bg $saved
            set ::ws_n [expr {$::ws_n == 1 ? 2 : 1}]
            # Sync ws1/ws2 globals so split view can read correct inactive-workspace state
            if {$::ws_n == 2} {
                set ::ws1_filename   [dict get $saved filepath]
                set ::ws1_content    [join [dict get $saved lines] "\n"]
                set ::ws1_dirty      [dict get $saved dirty]
                set ::ws1_scratchpad [expr {[dict get $saved filepath] eq ""}]
            } else {
                set ::ws2_filename   [dict get $saved filepath]
                set ::ws2_content    [join [dict get $saved lines] "\n"]
                set ::ws2_dirty      [dict get $saved dirty]
                set ::ws2_scratchpad [expr {[dict get $saved filepath] eq ""}]
            }
            puts -nonewline "\033\[2J"; flush stdout
            set next_fp [dict get $next filepath]
            set ret [tui-editor $next_fp $next]
        } else {
            set new_fp $::tui_open_pick
            puts -nonewline "\033\[2J"; flush stdout
            set ret [tui-editor $new_fp]
        }
    }
    set ::ws_n 1
}

proc tui-main {} {
    if {$::tcl_platform(platform) eq "windows"} {
        puts stderr "writhdeck: TUI mode is not supported on Windows"
        exit 1
    }
    set _stty_fail [catch {exec stty -g <@stdin}]
    # >>> DOS-ONLY (stripped from non-DOS builds by the Makefile - see CLAUDE.build.md)
    # DOS has no stty; never treat it as 'not a terminal'.
    if {$::tcl_platform(os) eq "msdosdjgpp"} { set _stty_fail 0 }
    # <<< DOS-ONLY
    if {$_stty_fail} {
        puts stderr "writhdeck: not a terminal"
        exit 1
    }
    tui-init
    set ok [catch {
        if {$::argc > 0} {
            set fp [lindex $::argv 0]
            if {![file exists $fp]} { close [open $fp w] }
            tui-ws-run $fp
        }
        if {$::cfg_browser || $::argc == 0} {
            while 1 {
                set fp [tui-browser]
                if {$fp eq ""} break
                puts -nonewline "\033\[2J"; flush stdout
                if {$fp eq "__scratchpad__"} { tui-ws-run "" } else { tui-ws-run $fp }
            }
        }
    } err info]
    tui-cleanup
    if {$ok} { puts stderr $err }
}

