#!/bin/sh
# sh/Tcl polyglot - backslash continues Tcl comment to next line, hiding shell bootstrap \
exec tclsh "$0" "$@"

# # # # # # # # # # # #
#
#     writhdeck-reconcile.tcl (standalone reconcile-only build)
#
#  ~  Merges two .writhdeck.json state files (see CLAUDE.config.md) ~
#
#     Usage: wish writhdeck-reconcile.tcl fileA fileB
#
#    https://github.com/luginf/writhdeck
#    -----------------------------
#    Copyright (C) 2026 by Luginfo
#
#    BSD Zero Clause License
#
#    Permission to use, copy, modify, and/or distribute this software
#    for any purpose with or without fee is hereby granted.
#
#    THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
#    WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES
#    OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE
#    FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
#    WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION
#    OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
#    OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
#
# # # # # # # # # # # #

set ::version          "v20260729"

if {[info exists ::env(COMP_LINE)] || [info exists ::env(COMP_POINT)]} { exit 0 }

if {[lsearch $::argv "--help"] >= 0 || [lsearch $::argv "-h"] >= 0 || [llength $::argv] != 2} {
    puts "Usage: writhdeck-reconcile.tcl fileA fileB

Merges two .writhdeck.json state files (cursors, favorites, recent, daily
writing stats) side by side and lets you pick, per difference, whether A's
or B's value wins - then writes back whichever of the two files actually
changed. See the \"portable state override\" note in CLAUDE.config.md for
why two files fork in the first place (e.g. the same project edited from
two machines, each with its own launch-directory .writhdeck.json)."
    exit [expr {[llength $::argv] != 2 && [lsearch $::argv "--help"] < 0 && [lsearch $::argv "-h"] < 0}]
}

set ::no_gui 0
if {[catch {package require Tk} err]} {
    puts stderr "writhdeck-reconcile: cannot load Tk: $err"
    exit 1
}

set ::reconcile_mode 1
set ::reconcile_file_a [lindex $::argv 0]
set ::reconcile_file_b [lindex $::argv 1]

set ::HOME_DIR [expr {[info exists ::env(HOME)] ? $::env(HOME) : \
    ([info exists ::env(USERPROFILE)] ? $::env(USERPROFILE) : \
    [expr {![catch {file home} _h] ? $_h : [file normalize ~]}])}]

# Tcl 9 no longer expands ~ in file normalize; this proc handles it explicitly.
proc tilde-expand {path} {
    if {[string index $path 0] ne "~"} { return $path }
    if {$path eq "~" || [string index $path 1] eq "/"} {
        return $::HOME_DIR[string range $path 1 end]
    }
    return $path
}

set ::DOCS_DIR_DEFAULT [file join $::HOME_DIR Documents writhdeck]
set ::DOCS_DIR         $::DOCS_DIR_DEFAULT
set ::INI_FILE         [file join $::DOCS_DIR_DEFAULT "writhdeck.ini"]
set ::FILE_EXT ".txt"
set ::filename        ""
set ::dirty           0
set ::file_readonly   0
