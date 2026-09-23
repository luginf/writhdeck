# ===========================================================================
# Analysis tools: structure outline, word-occurrence search, repetition
# detection. Optional module -- see ANALYSIS_TOOLS (and the per-target
# MINI_ANALYSIS_TOOLS / JIM_ANALYSIS_TOOLS overrides) in the Makefile.
# ===========================================================================

# --- shared helpers (used by both GUI and TUI) ----------------------------

proc analysis-strip-comments {content} {
    if {!$::cfg_analysis_ignore_comments || $::cached_comment_re eq ""} {
        return $content
    }
    set lines {}
    foreach line [split $content "\n"] {
        if {[regexp -- $::cached_comment_re $line]} {
            lappend lines ""
        } else {
            lappend lines $line
        }
    }
    return [join $lines "\n"]
}

proc analyse-data {fpath} {
    # Returns {total nsec sdata} where sdata is a list of {indent level title words pct}.
    # Returns {} if the file does not exist.
    if {![file exists $fpath]} { return {} }
    set sections [analyse-structure $fpath]
    set total 0
    foreach sec $sections { incr total [lindex $sec 2] }
    set result {}
    foreach sec $sections {
        lassign $sec title level words
        if {$words == 0 && $title eq ""} continue
        set pct [expr {$total > 0 ? round($words * 100.0 / $total) : 0}]
        set indent [string repeat "  " [expr {max(0, $level - 1)}]]
        lappend result [list $indent $level $title $words $pct]
    }
    return [list $total [llength $result] $result]
}

proc analyse-structure {fpath} {
    if {![file exists $fpath]} { return {} }
    set fd [open $fpath r]
    chan configure $fd -encoding utf-8
    set content [read $fd]
    close $fd

    set sections {}
    set cur_title ""
    set cur_level 0
    set cur_words 0

    foreach line [split $content \n] {
        set hl [heading-level $line]
        if {$hl ne ""} {
            lappend sections [list $cur_title $cur_level $cur_words]
            lassign $hl title level
            set cur_title $title
            set cur_level $level
            # The heading line's own words (title text, plus its markers -
            # counted exactly like any other line, same as the plain "Words"
            # count elsewhere) belong to the section it opens, not nowhere -
            # otherwise the sum of all sections' words falls short of the
            # document's real total word count by one heading line's worth
            # of words per heading.
            set cur_words [llength [regexp -all -inline {\S+} $line]]
        } else {
            incr cur_words [llength [regexp -all -inline {\S+} $line]]
        }
    }
    lappend sections [list $cur_title $cur_level $cur_words]
    return $sections
}

# --- sentence length (short / medium / long) -------------------------------
#
# A line is a paragraph: a sentence never spans a line break. Heading and
# comment lines are not prose and are skipped everywhere (report and editor
# highlight alike).

# Lowercase abbreviations whose trailing "." does not end a sentence.
set ::sentence_abbrevs {m mm mme mmes mlle mlles dr pr me mgr st ste mr mrs ms prof sr jr vs cf}

# Words of $seg: whitespace-separated tokens holding at least one letter or
# digit (a lone dialogue dash or punctuation mark is not a word).
proc sentence-count-words {seg} {
    set n 0
    foreach w [regexp -all -inline {\S+} $seg] {
        if {[regexp {[[:alnum:]]} $w]} { incr n }
    }
    return $n
}

# Splits one line into sentences: a list of {start end words} (char offsets,
# end exclusive; sentences without any word are dropped). A sentence ends at
# a run of . ! ? (or an ellipsis) followed by end of line or whitespace,
# unless it is an abbreviation / initial ("M.", "Mme.", "J."), or the text
# goes on with a lowercase letter (dialogue tag "- Vraiment ? dit-il.",
# ellipsis continuation). Closing quotes and brackets stay with their sentence.
proc sentence-split-line {line} {
    set len [string length $line]
    set res {}
    set start 0
    set pos 0
    set closers "\"'»”’)\]*_"
    while {$pos < $len} {
        if {![regexp -indices -start $pos {[.!?…]+} $line m]} break
        lassign $m a b
        set k [expr {$b + 1}]
        set pos $k
        while {$k < $len && [string first [string index $line $k] $closers] >= 0} { incr k }
        if {$k < $len && ![string is space [string index $line $k]]} continue
        if {$b == $a && [string index $line $a] eq "." && $a > 0} {
            if {[regexp {([[:alpha:]]+)$} [string range $line 0 [expr {$a - 1}]] -> tok]} {
                if {[string tolower $tok] in $::sentence_abbrevs \
                        || ([string length $tok] == 1 && [string is upper $tok])} continue
            }
        }
        set nx $k
        while {$nx < $len && [string is space [string index $line $nx]]} { incr nx }
        if {$nx < $len && [string is lower [string index $line $nx]]} continue
        # a closing guillemet / curly quote after a space still belongs here
        if {$nx < $len && $nx > $k && [string index $line $nx] in [list "»" "”"]} {
            set after [expr {$nx + 1}]
            if {$after >= $len || [string is space [string index $line $after]]} {
                set k $after
                set nx $after
                while {$nx < $len && [string is space [string index $line $nx]]} { incr nx }
            }
        }
        set s0 $start
        while {$s0 < $k && [string is space [string index $line $s0]]} { incr s0 }
        set n [sentence-count-words [string range $line $s0 [expr {$k - 1}]]]
        if {$n > 0} { lappend res [list $s0 $k $n] }
        set start $nx
        set pos $nx
    }
    if {$start < $len} {
        set s0 $start
        while {$s0 < $len && [string is space [string index $line $s0]]} { incr s0 }
        set n [sentence-count-words [string range $line $s0 end]]
        if {$n > 0} { lappend res [list $s0 $len $n] }
    }
    return $res
}

# short / medium / long for a sentence of $words words.
proc sentence-class {words short_max long_min} {
    if {$words <= $short_max} { return short }
    if {$words >= $long_min} { return long }
    return medium
}

# Per-chapter sentence-length counts for $content. Returns
# {total rows}: total = {short medium long} for the whole text, rows = a list
# of {level title short medium long}, one per section (same split as
# analyse-structure; an untitled intro without any sentence is omitted).
proc sentence-stats {content short_max long_min} {
    set rows {}
    set tot [dict create short 0 medium 0 long 0]
    set cur [dict create short 0 medium 0 long 0]
    set cur_title ""
    set cur_level 0
    foreach line [split $content "\n"] {
        set hl [heading-level $line]
        if {$hl ne ""} {
            if {$cur_title ne "" || [expr {[dict get $cur short] + [dict get $cur medium] + [dict get $cur long]}] > 0} {
                lappend rows [list $cur_level $cur_title [dict get $cur short] [dict get $cur medium] [dict get $cur long]]
            }
            lassign $hl cur_title cur_level
            set cur [dict create short 0 medium 0 long 0]
            continue
        }
        if {[parse-comment $line]} continue
        foreach s [sentence-split-line $line] {
            set c [sentence-class [lindex $s 2] $short_max $long_min]
            dict incr cur $c
            dict incr tot $c
        }
    }
    if {$cur_title ne "" || [expr {[dict get $cur short] + [dict get $cur medium] + [dict get $cur long]}] > 0} {
        lappend rows [list $cur_level $cur_title [dict get $cur short] [dict get $cur medium] [dict get $cur long]]
    }
    return [list [list [dict get $tot short] [dict get $tot medium] [dict get $tot long]] $rows]
}

# Background colours of the short / medium / long sentence highlight.
proc sentence-colors {} {
    if {$::cfg_dark_mode} { return [list "#1f5133" "#6b5a12" "#6b2130"] }
    return [list "#c7ecc9" "#fbe7a0" "#f5bfc7"]
}

proc sentence-clear-highlight {} {
    foreach t [list .ed.t [primary-ed]] {
        if {![winfo exists $t]} continue
        foreach c {short medium long} { catch {$t tag remove sl_$c 1.0 end} }
    }
}

# Tags every sentence of text widget $t with its class colour. Returns the
# number of sentences marked.
proc sentence-highlight {t short_max long_min} {
    sentence-clear-highlight
    lassign [sentence-colors] c1 c2 c3
    $t tag configure sl_short  -background $c1
    $t tag configure sl_medium -background $c2
    $t tag configure sl_long   -background $c3
    catch {$t tag raise sel}
    array set rng {short {} medium {} long {}}
    set ln 0
    set n 0
    foreach line [split [$t get 1.0 end-1c] "\n"] {
        incr ln
        if {[heading-level $line] ne "" || [parse-comment $line]} continue
        foreach s [sentence-split-line $line] {
            lassign $s a b words
            set c [sentence-class $words $short_max $long_min]
            lappend rng($c) $ln.$a $ln.$b
            incr n
        }
    }
    foreach c {short medium long} {
        if {[llength $rng($c)]} { $t tag add sl_$c {*}$rng($c) }
    }
    return $n
}

proc _cmp_word_count {counts a b} {
    set cmp [expr {[dict get $counts $b] - [dict get $counts $a]}]
    if {$cmp != 0} {return $cmp}
    return [string compare $a $b]
}

# Merges singular/plural pairs ("chemise" + "chemises") into one entry
# "chemise(s)" with the combined count, so they appear as a single occurrence.
proc merge-singular-plural {counts} {
    set skip [dict create]
    foreach word [dict keys $counts] {
        if {[string index $word end] eq "s"} {
            set singular [string range $word 0 end-1]
            if {[dict exists $counts $singular]} {
                dict set skip $word 1
                dict set skip $singular 1
            }
        }
    }
    set merged [dict create]
    foreach word [dict keys $counts] {
        if {[string index $word end] eq "s"} {
            set singular [string range $word 0 end-1]
            if {[dict exists $counts $singular]} {
                dict set merged "${singular}(s)" [expr {[dict get $counts $word] + [dict get $counts $singular]}]
                continue
            }
        }
        if {![dict exists $skip $word]} {
            dict set merged $word [dict get $counts $word]
        }
    }
    return $merged
}

# Counts word occurrences in a chunk of text, merges singular/plural, and
# returns a list of {word count} pairs sorted by count descending. Shared by
# get-word-occurrences (whole file) and get-chapter-occurrences (one chapter
# at a time).
proc word-occurrences-count {content} {
    set counts [dict create]
    foreach word [regexp -all -inline {\w+} [string tolower $content]] {
        if {[string length $word] > 2} {
            dict incr counts $word
        }
    }
    set counts [merge-singular-plural $counts]
    set result {}
    foreach word [lsort -command [list _cmp_word_count $counts] [dict keys $counts]] {
        lappend result [list $word [dict get $counts $word]]
    }
    return $result
}

proc get-word-occurrences {fpath} {
    if {[catch {
        set fh [open $fpath r]; chan configure $fh -encoding utf-8
        set content [read $fh]
        close $fh
    }]} {
        return [list]
    }
    return [word-occurrences-count [analysis-strip-comments $content]]
}

# Splits the file into chapters the same way analyse-structure does (content
# before the first heading, then one chunk per heading), and runs
# word-occurrences-count on each chunk's text. Returns a list of
# {title level word_data} triples, skipping only the leading untitled chunk
# when it has no words (same rule as analyse-data).
proc get-chapter-occurrences {fpath} {
    if {[catch {
        set fh [open $fpath r]; chan configure $fh -encoding utf-8
        set content [read $fh]
        close $fh
    }]} {
        return [list]
    }
    set content [analysis-strip-comments $content]

    set chapters {}
    set cur_title ""
    set cur_level 0
    set cur_lines {}
    foreach line [split $content "\n"] {
        set hl [heading-level $line]
        if {$hl ne ""} {
            lappend chapters [list $cur_title $cur_level [join $cur_lines "\n"]]
            lassign $hl cur_title cur_level
            set cur_lines {}
        } else {
            lappend cur_lines $line
        }
    }
    lappend chapters [list $cur_title $cur_level [join $cur_lines "\n"]]

    set result {}
    foreach ch $chapters {
        lassign $ch title level chtext
        set wd [word-occurrences-count $chtext]
        if {[llength $wd] == 0 && $title eq ""} continue
        lappend result [list $title $level $wd]
    }
    return $result
}

# Common short words excluded from repetition detection to reduce noise.
# Falls back to the English list for languages without their own entry.
set ::repetition_stopwords [dict create \
    en {about above after again against all also although always among and another any anyone anything are around because been before being between both but cannot could did does doing down during each either else enough even ever every for from further had has have having here how however into its itself just like more most much must never not now off once only onto other our ours out over own same several should since some such than that the their theirs them then there these they this those through thus too toward under until upon very was well were what when where which while who whom whose why will with within without would your yours} \
    fr {alors après aussi autre autres avant avec bien car cela celle celles celui ces cette ceux chaque chez comme dans depuis des donc dont déjà elle elles encore entre est été étaient était être faire fait ici ils les lequel leur leurs lorsque là même non notre nos nous où oui par parce pas peu plus pour pourquoi quand que quel quelle quelles quels quelque quelques qui quoi sans ses seulement son sont sous suis sur toute toutes tous tout très trop une vers voici voilà votre vos vous} \
]

proc repetition-stopwords {} {
    if {[dict exists $::repetition_stopwords $::cfg_lang]} {
        return [dict get $::repetition_stopwords $::cfg_lang]
    }
    return [dict get $::repetition_stopwords en]
}

proc repetition-lemma {word} {
    if {[string length $word] > 3} {
        set last [string index $word end]
        if {$last eq "s" || $last eq "x"} {
            return [string range $word 0 end-1]
        }
    }
    return $word
}

# Two-tier repetition scan: level 1 = same word/lemma repeated within
# ::cfg_repetition_scope words; level 2 (optional, ::cfg_repetition_hidden) =
# one word hidden as a substring of another (e.g. "tour" in "alentours").
# Returns {level1 level2}, each a list of {word1 line1 word2 line2 distance}.
proc find-repetitions {fpath} {
    set scope   $::cfg_repetition_scope
    set min_len $::cfg_repetition_min_len
    set stop    [repetition-stopwords]

    if {[catch {
        set fh [open $fpath r]; chan configure $fh -encoding utf-8
        set content [read $fh]
        close $fh
    }]} {
        return [list {} {}]
    }
    set content [analysis-strip-comments $content]

    set occurrences {}
    set index 0
    set line_no 1
    array set line_rank {}
    foreach line [split $content "\n"] {
        foreach word [regexp -all -inline {\w+} [string tolower $line]] {
            if {[string length $word] > 2 && [lsearch -exact $stop $word] < 0} {
                set rank_key "$line_no,$word"
                if {![info exists line_rank($rank_key)]} { set line_rank($rank_key) 0 }
                incr line_rank($rank_key)
                lappend occurrences [list $word [repetition-lemma $word] $line_no $index $line_rank($rank_key)]
            }
            incr index
        }
        incr line_no
    }

    set by_lemma [dict create]
    foreach occ $occurrences {
        lassign $occ word lemma line idx rank
        dict lappend by_lemma $lemma $occ
    }
    set level1 {}
    foreach lemma [dict keys $by_lemma] {
        set occs [dict get $by_lemma $lemma]
        for {set i 1} {$i < [llength $occs]} {incr i} {
            lassign [lindex $occs [expr {$i-1}]] word1 lemma1 line1 idx1 rank1
            lassign [lindex $occs $i]              word2 lemma2 line2 idx2 rank2
            set gap [expr {$idx2 - $idx1}]
            if {$gap <= $scope} {
                lappend level1 [list $word1 $line1 $word2 $line2 $gap $rank1 $rank2]
            }
        }
    }
    set level1 [lsort -integer -index 1 $level1]

    set level2 {}
    if {$::cfg_repetition_hidden} {
        set long_occs {}
        foreach occ $occurrences {
            lassign $occ word lemma line idx rank
            if {[string length $word] >= $min_len} {
                lappend long_occs $occ
            }
        }
        set n [llength $long_occs]
        for {set i 0} {$i < $n} {incr i} {
            lassign [lindex $long_occs $i] wordA lemmaA lineA idxA rankA
            for {set j [expr {$i+1}]} {$j < $n} {incr j} {
                lassign [lindex $long_occs $j] wordB lemmaB lineB idxB rankB
                set gap [expr {$idxB - $idxA}]
                if {$gap > $scope} break
                if {$lemmaA eq $lemmaB} continue
                if {[string first $wordA $wordB] >= 0 || [string first $wordB $wordA] >= 0} {
                    lappend level2 [list $wordA $lineA $wordB $lineB $gap $rankA $rankB]
                }
            }
        }
        set level2 [lsort -integer -index 1 $level2]
    }

    return [list $level1 $level2]
}

# --- spellcheck --------------------------------------------------------------
# On-demand spellcheck via a persistent "hunspell -a" pipe. Computed lazily,
# only when the user opens the Spelling tool from Structure Analysis.

# Maps a WrithDeck UI language code to a hunspell dictionary name.
proc spell-dict-for-lang {lang} {
    switch -- $lang {
        en { return "en_US" }
        fr { return "fr_FR" }
        de { return "de_DE" }
        es { return "es_ES" }
        no { return "nb_NO" }
        ko { return "" }
        default { return "en_US" }
    }
}

# Returns the hunspell dictionary name to use: ::cfg_spell_lang if set
# (raw hunspell dict name, e.g. "fr_BE"), else derived from ::cfg_lang.
proc spell-dict-resolve {} {
    if {$::cfg_spell_lang ne ""} { return $::cfg_spell_lang }
    return [spell-dict-for-lang $::cfg_lang]
}

# Lazily opens (or reuses) a persistent "hunspell -a -d $dict" pipe. Returns
# "" if hunspell or the dictionary is unavailable. Reopens if the cached pipe
# was for a different dictionary or has died.
proc spell-pipe-get {dict} {
    if {$dict eq ""} { return "" }
    if {[info exists ::spell_pipe] && $::spell_pipe ne ""} {
        if {$::spell_pipe_dict eq $dict && ![eof $::spell_pipe]} {
            return $::spell_pipe
        }
        catch { close $::spell_pipe }
        unset ::spell_pipe
    }
    if {[catch {
        set pipe [open "|hunspell -a -d $dict" r+]
        chan configure $pipe -encoding utf-8 -buffering line
        gets $pipe
        if {[eof $pipe]} { error "hunspell unavailable" }
    }]} {
        catch { close $pipe }
        return ""
    }
    set ::spell_pipe $pipe
    set ::spell_pipe_dict $dict
    return $pipe
}

# Sends one word to the hunspell pipe and reads its reply. hunspell -a
# replies to each word with one result line followed by a blank line.
# Returns {1 {}} if correct, {0 {sugg1 sugg2 ...}} if not (suggestions may be
# empty). On pipe failure, closes/unsets ::spell_pipe and re-raises so the
# caller can abort the scan gracefully.
proc spell-check-word {pipe word} {
    if {[catch {
        puts $pipe $word
        flush $pipe
        set result [gets $pipe]
        if {[eof $pipe]} { error "hunspell pipe closed" }
        gets $pipe
    } err]} {
        catch { close $pipe }
        catch { unset ::spell_pipe }
        error $err
    }
    switch -- [string index $result 0] {
        "*" - "+" - "-" { return [list 1 {}] }
        "&" {
            set colon [string first ":" $result]
            if {$colon < 0} { return [list 0 {}] }
            set sugg {}
            foreach s [split [string range $result [expr {$colon+1}] end] ","] {
                set s [string trim $s]
                if {$s ne ""} { lappend sugg $s }
            }
            return [list 0 $sugg]
        }
        default { return [list 0 {}] }
    }
}

# Removes markup markers built from word characters (only cfg_underline_marker
# qualifies; the others are non-word and naturally excluded by the word regex
# used in spell-check-document).
proc spell-strip-markup {content} {
    if {$::cfg_underline_marker ne ""} {
        set content [string map [list $::cfg_underline_marker " "] $content]
    }
    return $content
}

# Scans $fpath for misspelled words. Returns a list of {word line suggestions}
# for every occurrence of every misspelled word, in line order. Returns {} if
# the document is clean or the spell checker is unavailable.
proc spell-check-document {fpath} {
    set pipe [spell-pipe-get [spell-dict-resolve]]
    if {$pipe eq ""} { return {} }

    if {[catch {
        set fh [open $fpath r]; chan configure $fh -encoding utf-8
        set content [read $fh]
        close $fh
    }]} {
        return {}
    }
    set content [analysis-strip-comments $content]
    set content [spell-strip-markup $content]

    set cache [dict create]
    set results {}
    set line_no 1
    foreach line [split $content "\n"] {
        foreach word [regexp -all -inline {[[:alpha:]]+(?:['-][[:alpha:]]+)*} $line] {
            if {![dict exists $cache $word]} {
                if {[catch {spell-check-word $pipe $word} res]} { return $results }
                dict set cache $word $res
            }
            lassign [dict get $cache $word] ok sugg
            if {!$ok} { lappend results [list $word $line_no $sugg] }
        }
        incr line_no
    }
    return $results
}

# --- synonyms (mythes thesaurus) --------------------------------------------
# On-demand synonym lookup via the Mythes thesaurus data files used by
# LibreOffice (Debian/Ubuntu packages: mythes-fr, mythes-en-us, mythes-de,
# mythes-es, mythes-no...). No CLI binary exists for mythes (unlike hunspell),
# so the .dat/.idx files are read and parsed directly in Tcl. Dictionary
# naming matches hunspell's exactly (e.g. "fr_FR"), so spell-dict-resolve is
# reused as-is.

# Directories searched for th_<dict>_v2.dat / .idx, in order.
proc thes-candidate-dirs {} {
    return {/usr/share/mythes /usr/share/hunspell /usr/local/share/mythes /opt/homebrew/share/mythes}
}

# Returns {dat idx} paths for $dict, or {} if not installed.
proc thes-files-resolve {dict} {
    if {$dict eq ""} { return {} }
    foreach dir [thes-candidate-dirs] {
        set dat [file join $dir "th_${dict}_v2.dat"]
        set idx [file join $dir "th_${dict}_v2.idx"]
        if {[file readable $dat] && [file readable $idx]} { return [list $dat $idx] }
    }
    return {}
}

# True if a thesaurus is available for the resolved spell-check language.
proc thes-available {} {
    return [expr {[thes-files-resolve [spell-dict-resolve]] ne {}}]
}

# Lazily loads and caches the full word|offset index as a list of raw lines
# (the .idx file is already sorted in plain Tcl string order, verified
# against the Debian mythes-fr/-en-us/-de/-es/-no packages, which makes a
# binary search over the cached lines both correct and fast without needing
# to hold a parsed dict of ~200k entries in memory).
proc thes-idx-load {idxpath} {
    if {[info exists ::thes_idx_cache($idxpath)]} { return $::thes_idx_cache($idxpath) }
    set lines {}
    catch {
        set fh [open $idxpath r]; chan configure $fh -encoding utf-8
        gets $fh; gets $fh
        while {[gets $fh line] >= 0} {
            if {$line ne ""} { lappend lines $line }
        }
        close $fh
    }
    set ::thes_idx_cache($idxpath) $lines
    return $lines
}

# Binary search for $word in the cached idx lines. Returns the byte offset
# into the matching .dat file as a string, or "" if not found.
proc thes-idx-find {lines word} {
    set lo 0
    set hi [expr {[llength $lines] - 1}]
    while {$lo <= $hi} {
        set mid [expr {($lo + $hi) / 2}]
        set line [lindex $lines $mid]
        set bar [string first "|" $line]
        set cmp [string compare $word [string range $line 0 [expr {$bar - 1}]]]
        if {$cmp == 0} { return [string range $line [expr {$bar + 1}] end] }
        if {$cmp < 0} { set hi [expr {$mid - 1}] } else { set lo [expr {$mid + 1}] }
    }
    return ""
}

# Reads one entry at $offset in $datpath. Returns a list of {category
# {syn1 syn2 ...}} pairs (one per sense), or {} on read failure.
proc thes-dat-entry {datpath offset} {
    set entries {}
    catch {
        set fh [open $datpath r]; chan configure $fh -encoding utf-8
        seek $fh $offset
        gets $fh header
        set n [string range $header [expr {[string first "|" $header] + 1}] end]
        for {set i 0} {$i < $n} {incr i} {
            if {[gets $fh l] < 0} break
            set parts [split $l "|"]
            lappend entries [list [string trim [lindex $parts 0] "()"] [lrange $parts 1 end]]
        }
        close $fh
    }
    return $entries
}

# Looks up synonyms for $word. Returns a list of {category {syn1 syn2 ...}}
# pairs (possibly {} if the word isn't in the thesaurus); caller must check
# thes-available first to distinguish "no thesaurus" from "no synonyms".
# Falls back to a lowercase match (thesaurus entries are lowercase, e.g. a
# capitalised word at the start of a sentence would otherwise miss).
proc thes-lookup {word} {
    lassign [thes-files-resolve [spell-dict-resolve]] dat idx
    if {$dat eq ""} { return {} }
    set lines [thes-idx-load $idx]
    set off [thes-idx-find $lines $word]
    if {$off eq "" && $word ne [string tolower $word]} {
        set off [thes-idx-find $lines [string tolower $word]]
    }
    if {$off eq ""} { return {} }
    return [thes-dat-entry $dat $off]
}

# Returns the word touching column $cx (0-based) in $line, using the same
# word pattern as spell-check-document, or "" if none. Shared by the TUI
# editor's word-under-cursor synonym lookup.
proc tui-word-at {line cx} {
    foreach m [regexp -all -inline -indices {[[:alpha:]]+(?:['-][[:alpha:]]+)*} $line] {
        lassign $m s e
        if {($cx >= $s && $cx <= $e) || ($cx - 1 >= $s && $cx - 1 <= $e)} {
            return [string range $line $s $e]
        }
    }
    return ""
}

# --- GUI dialogs -----------------------------------------------------------

proc br-analyse-shortcut {} {
    set e [br-selected]
    if {[llength $e]} {
        set fpath [file join [lindex $e 1] [lindex $e 2]]
        analyse-dialog $fpath
    }
}

# Analysis tools launcher - a small chooser dialog listing Structure,
# Repetitions, Word Occurrences, Sentence Length, Spelling and Synonyms. Picking one destroys
# the menu (releasing its grab) before opening the chosen tool, so only ever
# one analysis dialog is on screen and grabbing at a time - previously
# Structure (.adlg) stayed open underneath whichever tool was launched from
# its button row, and since .adlg still held the grab, the new tool window
# could end up stacked behind it instead of in front.
proc analyse-menu-open {w which fpath} {
    catch {destroy $w}
    switch -- $which {
        structure   { analyse-structure-dialog $fpath }
        repetitions { repetitions-dialog $fpath }
        occurrences { word-occurrences-dialog $fpath }
        chapters    { chapter-occurrences-dialog $fpath }
        sentences   { sentence-dialog $fpath }
        spelling    { spellcheck-dialog $fpath }
        synonyms    { synonyms-prompt }
    }
}

proc analyse-dialog {fpath} {
    if {![file exists $fpath]} { info-dialog "File not found: $fpath"; return }

    set w .amenu
    catch {destroy $w}
    toplevel $w
    wm title $w [t br_analyse_menu_title]
    wm resizable $w 0 0
    wm transient $w .

    label $w.hdr -text "[file tail $fpath]" -font [list [lindex $::font 0] [lindex $::font 1] bold] \
        -bg $::bg_bar -fg $::fg_bar -anchor w -padx 10 -pady 5
    pack $w.hdr -fill x

    frame $w.btns -bg $::bg
    button $w.btns.structure -text [t br_analyse_title]      -font $::font_sm -anchor w \
        -command [list analyse-menu-open $w structure   $fpath]
    button $w.btns.rep       -text [t br_repetitions_title]  -font $::font_sm -anchor w \
        -command [list analyse-menu-open $w repetitions $fpath]
    button $w.btns.occ       -text [t br_word_occ_title]     -font $::font_sm -anchor w \
        -command [list analyse-menu-open $w occurrences $fpath]
    button $w.btns.chap      -text [t br_chapter_occ_title]  -font $::font_sm -anchor w \
        -command [list analyse-menu-open $w chapters    $fpath]
    button $w.btns.sent      -text [t br_sentences_title]    -font $::font_sm -anchor w \
        -command [list analyse-menu-open $w sentences   $fpath]
    button $w.btns.spell     -text [t br_spellcheck_title]   -font $::font_sm -anchor w \
        -command [list analyse-menu-open $w spelling    $fpath]
    button $w.btns.syn       -text [t br_synonyms_title]     -font $::font_sm -anchor w \
        -command [list analyse-menu-open $w synonyms    $fpath]
    pack $w.btns.structure $w.btns.rep $w.btns.occ $w.btns.chap $w.btns.sent $w.btns.spell $w.btns.syn \
        -fill x -padx 10 -pady 4

    button $w.cancel -text [t dlg_cancel] -font $::font_sm -command [list destroy $w]
    pack $w.cancel -side bottom -anchor e -padx 8 -pady 6
    pack $w.btns -fill both -expand 1 -padx 2 -pady 2

    bind $w <Escape> [list destroy $w]
    update
    grab $w
    focus $w.btns.structure
    tkwait window $w
}

proc analyse-structure-dialog {fpath} {
    set data [analyse-data $fpath]
    if {$data eq {}} { info-dialog "File not found: $fpath"; return }
    lassign $data total nsec sdata

    set w .adlg
    catch {destroy $w}
    toplevel $w
    wm title $w [t br_analyse_title]
    wm geometry $w 520x420
    wm transient $w .

    label $w.hdr -text "[file tail $fpath]" -font [list [lindex $::font 0] [lindex $::font 1] bold] \
        -bg $::bg_bar -fg $::fg_bar -anchor w -padx 10 -pady 5

    frame $w.f -bg $::bg
    text $w.f.t -font $::font_sm -bg $::bg -fg $::fg -bd 0 -highlightthickness 0 \
        -yscrollcommand [list $w.f.sb set] -wrap none -width 66 -height 22 \
        -selectbackground $::bg_sel -selectforeground $::fg -cursor arrow -padx 10 -pady 6
    scrollbar $w.f.sb -orient vertical -command [list $w.f.t yview]

    $w.f.t tag configure heading_tag -foreground $::cfg_color_heading
    $w.f.t tag configure bar_tag     -foreground $::cfg_color_heading
    $w.f.t tag configure dim_tag     -foreground $::fg_bar

    $w.f.t configure -state normal
    if {$total == 0} {
        $w.f.t insert end "\n  [t br_analyse_empty]\n" dim_tag
    } else {
        set max_bar 28
        foreach row $sdata {
            lassign $row indent level title words pct
            set bar [string repeat "|" [expr {max(1, round($pct * $max_bar / 100.0))}]]
            set lbl [expr {$title eq "" ? [t br_analyse_intro] : $title}]
            set lvl_str [expr {$level > 0 ? "H$level " : "    "}]
            $w.f.t insert end "\n${indent}${lvl_str}" dim_tag
            $w.f.t insert end "${lbl}\n" heading_tag
            $w.f.t insert end "${indent}    ${bar} " bar_tag
            $w.f.t insert end "${words}w (${pct}%)\n" dim_tag
        }
        $w.f.t insert end "\n  [t br_analyse_total $total $nsec]\n" dim_tag
    }
    $w.f.t configure -state disabled

    pack $w.f.sb -side right -fill y
    pack $w.f.t  -side left  -fill both -expand 1

    frame $w.btns
    button $w.btns.ok    -text "OK" -font $::font_sm -command [list destroy $w]
    pack $w.btns.ok    -side right -padx 8 -pady 6

    pack $w.hdr  -fill x
    pack $w.btns -side bottom -fill x
    pack $w.f    -fill both -expand 1 -padx 2 -pady 2

    bind $w <Return> [list destroy $w]
    bind $w <Escape> [list destroy $w]
    update
    grab $w
    focus $w.btns.ok
    tkwait window $w
}

# True when $fpath is what the editor currently shows (a scratchpad reaches
# the analysis tools through a temp file, hence the empty ::filename case).
proc sentence-file-is-open {fpath} {
    if {![winfo exists .ed] || ![winfo ismapped .ed]} { return 0 }
    return [expr {$::filename eq "" || [file normalize $fpath] eq [file normalize $::filename]}]
}

# Text to analyse: the live editor text when the file is open (so unsaved
# edits count), the file on disk otherwise.
proc sentence-content {fpath} {
    if {[sentence-file-is-open $fpath]} { return [[primary-ed] get 1.0 end-1c] }
    if {![file exists $fpath]} { return "" }
    set fd [open $fpath r]
    chan configure $fd -encoding utf-8
    set content [read $fd]
    close $fd
    return $content
}

# Reads the two threshold spinboxes (::sl_short_max / ::sl_long_min), fixes
# invalid values (long must stay above short), persists them when changed.
proc sentence-thresholds-apply {} {
    set s $::sl_short_max
    set l $::sl_long_min
    if {![string is integer -strict $s] || $s < 1} { set s $::cfg_sentence_short_max }
    if {![string is integer -strict $l] || $l < 2} { set l $::cfg_sentence_long_min }
    if {$l <= $s} { set l [expr {$s + 1}] }
    set ::sl_short_max $s
    set ::sl_long_min  $l
    if {$s != $::cfg_sentence_short_max || $l != $::cfg_sentence_long_min} {
        set ::cfg_sentence_short_max $s
        set ::cfg_sentence_long_min  $l
        catch ini-save
    }
}

proc sentence-report-row {t head counts} {
    lassign $counts ns nm nl
    set n [expr {$ns + $nm + $nl}]
    $t insert end "\n$head\n" heading_tag
    if {$n == 0} {
        $t insert end "    [t br_sentences_empty]\n" dim_tag
        return
    }
    $t insert end "    "
    foreach {cls cnt} [list short $ns medium $nm long $nl] {
        set pct [expr {round($cnt * 100.0 / $n)}]
        $t insert end [format " %s %d%% (%d) " [t br_sentences_lbl_$cls] $pct $cnt] sl_$cls
        $t insert end "  "
    }
    $t insert end "[t br_sentences_count $n]\n" dim_tag
}

# (Re)computes the per-chapter report and refreshes the legend.
proc sentence-report-fill {w fpath} {
    sentence-thresholds-apply
    set s $::cfg_sentence_short_max
    set l $::cfg_sentence_long_min
    $w.leg.short configure -text [t br_sentences_short $s]
    if {$l - $s >= 2} {
        $w.leg.medium configure -text [t br_sentences_medium [expr {$s + 1}] [expr {$l - 1}]]
    } else {
        $w.leg.medium configure -text "[t br_sentences_lbl_medium]: -"
    }
    $w.leg.long configure -text [t br_sentences_long $l]

    lassign [sentence-stats [sentence-content $fpath] $s $l] tot rows
    set t $w.f.t
    $t configure -state normal
    $t delete 1.0 end
    if {[expr {[lindex $tot 0] + [lindex $tot 1] + [lindex $tot 2]}] == 0} {
        $t insert end "\n  [t br_sentences_empty]\n" dim_tag
    } else {
        foreach row $rows {
            lassign $row level title ns nm nl
            set indent [string repeat "  " [expr {max(0, $level - 1)}]]
            set lvl_str [expr {$level > 0 ? "H$level " : "    "}]
            set lbl [expr {$title eq "" ? [t br_analyse_intro] : $title}]
            sentence-report-row $t "${indent}${lvl_str}${lbl}" [list $ns $nm $nl]
        }
        sentence-report-row $t "[t br_sentences_total]" $tot
    }
    $t configure -state disabled
}

proc sentence-do-highlight {w fpath} {
    sentence-report-fill $w $fpath
    if {![sentence-file-is-open $fpath]} { show-editor $fpath }
    set t [primary-ed]
    sentence-highlight $t $::cfg_sentence_short_max $::cfg_sentence_long_min
    set ::gui_cmd_mode 0
    ed-status
    if {[winfo exists $w]} { raise $w }
    focus -force $t
}

# Sentence-length tool: thresholds, per-chapter short/medium/long
# percentages, and a temporary colour highlight of the three classes in the
# editor. Not modal (no grab), so the text stays editable while it is open;
# the highlight stays until "Clear highlight" (or until the file is reloaded).
# Opened on the file being edited it highlights at once.
proc sentence-dialog {fpath} {
    if {![file exists $fpath] && ![sentence-file-is-open $fpath]} {
        info-dialog "File not found: $fpath"
        return
    }
    set ::sl_short_max $::cfg_sentence_short_max
    set ::sl_long_min  $::cfg_sentence_long_min

    set w .sldlg
    catch {destroy $w}
    toplevel $w
    wm title $w [t br_sentences_title]
    wm geometry $w 640x480
    wm transient $w .

    label $w.hdr -text "[file tail $fpath]" -font [list [lindex $::font 0] [lindex $::font 1] bold] \
        -bg $::bg_bar -fg $::fg_bar -anchor w -padx 10 -pady 5

    frame $w.thr -bg $::bg
    label $w.thr.l1 -text [t br_sentences_short_max] -font $::font_sm -bg $::bg -fg $::fg -anchor w
    spinbox $w.thr.s1 -from 1 -to 999 -width 4 -textvariable ::sl_short_max -font $::font_sm
    label $w.thr.l2 -text [t br_sentences_long_min] -font $::font_sm -bg $::bg -fg $::fg -anchor w
    spinbox $w.thr.s2 -from 2 -to 1000 -width 4 -textvariable ::sl_long_min -font $::font_sm
    button $w.thr.go -text [t br_sentences_recompute] -font $::font_sm \
        -command [list sentence-report-fill $w $fpath]
    grid $w.thr.l1 -row 0 -column 0 -sticky w -padx 6 -pady 2
    grid $w.thr.s1 -row 0 -column 1 -padx 4
    grid $w.thr.l2 -row 1 -column 0 -sticky w -padx 6 -pady 2
    grid $w.thr.s2 -row 1 -column 1 -padx 4
    grid $w.thr.go -row 0 -column 2 -rowspan 2 -padx 10
    foreach sb [list $w.thr.s1 $w.thr.s2] {
        bind $sb <Return> [list sentence-report-fill $w $fpath]
    }

    lassign [sentence-colors] c1 c2 c3
    frame $w.leg -bg $::bg
    foreach {cls col} [list short $c1 medium $c2 long $c3] {
        label $w.leg.$cls -font $::font_sm -bg $col -fg $::fg -padx 6 -pady 2
        pack $w.leg.$cls -side left -padx 6
    }

    frame $w.f -bg $::bg
    text $w.f.t -font $::font_sm -bg $::bg -fg $::fg -bd 0 -highlightthickness 0 \
        -yscrollcommand [list $w.f.sb set] -wrap word -width 66 -height 16 \
        -selectbackground $::bg_sel -selectforeground $::fg -cursor arrow -padx 10 -pady 6
    scrollbar $w.f.sb -orient vertical -command [list $w.f.t yview]
    $w.f.t tag configure heading_tag -foreground $::cfg_color_heading
    $w.f.t tag configure dim_tag     -foreground $::fg_bar
    $w.f.t tag configure sl_short    -background $c1
    $w.f.t tag configure sl_medium   -background $c2
    $w.f.t tag configure sl_long     -background $c3
    pack $w.f.sb -side right -fill y
    pack $w.f.t  -side left  -fill both -expand 1

    frame $w.btns
    button $w.btns.hl    -text [t br_sentences_highlight] -font $::font_sm \
        -command [list sentence-do-highlight $w $fpath]
    button $w.btns.clear -text [t br_sentences_clear] -font $::font_sm \
        -command sentence-clear-highlight
    button $w.btns.ok    -text "OK" -font $::font_sm -command [list destroy $w]
    pack $w.btns.ok    -side right -padx 8 -pady 6
    pack $w.btns.clear -side right -padx 4 -pady 6
    pack $w.btns.hl    -side right -padx 4 -pady 6

    pack $w.hdr  -fill x
    pack $w.thr  -fill x -pady 4
    pack $w.leg  -fill x -pady 2
    pack $w.btns -side bottom -fill x
    pack $w.f    -fill both -expand 1 -padx 2 -pady 2

    bind $w <Escape> [list destroy $w]
    update
    # Opened on the file being edited: mark it right away (same as the web
    # version); from the browser only the report is shown until "Highlight".
    if {[sentence-file-is-open $fpath]} {
        sentence-do-highlight $w $fpath
    } else {
        sentence-report-fill $w $fpath
        if {[winfo exists $w.thr.s1]} { focus $w.thr.s1 }
    }
}

# Current cursor line in the editor, if $fpath is the file currently open
# there (0 otherwise - no known cursor position, e.g. invoked from the
# browser on a file that isn't open).
proc repetitions-current-line {fpath} {
    if {[winfo ismapped .ed] && $::filename ne "" \
            && [file normalize $fpath] eq [file normalize $::filename]} {
        return [lindex [split [[primary-ed] index insert] .] 0]
    }
    return 0
}

# Scrolls text widget $t so that its line $line is centered in the visible
# area (falls back to a plain "see" if the widget geometry isn't known yet).
proc dlg-text-center-line {t line} {
    if {![winfo exists $t]} return
    update idletasks
    set lh [font metrics [$t cget -font] -linespace]
    if {$lh <= 0} { $t see $line.0; return }
    set visible [expr {max(1, [winfo height $t] / $lh)}]
    set top [expr {max(1, $line - $visible / 2)}]
    $t yview ${top}.0
}

proc repetitions-dialog {fpath} {
    if {![file exists $fpath]} return
    lassign [find-repetitions $fpath] level1 level2
    set _curline [repetitions-current-line $fpath]

    set w .rpdlg
    catch {destroy $w}
    toplevel $w
    wm title $w [t br_repetitions_title]
    wm geometry $w 520x420
    wm transient $w .

    label $w.hdr -text "[file tail $fpath]" -font [list [lindex $::font 0] [lindex $::font 1] bold] \
        -bg $::bg_bar -fg $::fg_bar -anchor w -padx 10 -pady 5

    frame $w.f -bg $::bg
    text $w.f.t -font $::font_sm -bg $::bg -fg $::fg -bd 0 -highlightthickness 0 \
        -yscrollcommand [list $w.f.sb set] -wrap none -width 66 -height 22 \
        -selectbackground $::bg_sel -selectforeground $::fg -cursor arrow -padx 10 -pady 6
    scrollbar $w.f.sb -orient vertical -command [list $w.f.t yview]

    $w.f.t tag configure heading_tag -foreground $::cfg_color_heading
    $w.f.t tag configure dim_tag     -foreground $::fg_bar

    set _rn 0
    set _rowlines {}
    $w.f.t configure -state normal
    if {[llength $level1] == 0} {
        $w.f.t insert end "\n  [t br_repetitions_empty]\n" dim_tag
    } else {
        $w.f.t insert end "\n  [t br_repetitions_level1]\n" heading_tag
        foreach row $level1 {
            lassign $row word1 line1 word2 line2 gap rank1 rank2
            set _tag "rephit$_rn"; incr _rn
            lappend _rowlines [list [lindex [split [$w.f.t index end-1c] .] 0] $line1]
            $w.f.t insert end "  \"$word1\" ([t br_repetitions_line $line1])  ->  \"$word2\" ([t br_repetitions_line $line2])   [t br_repetitions_distance $gap]\n" [list dim_tag $_tag]
            $w.f.t tag bind $_tag <Button-1> "[list repetitions-jump $fpath $line1 $word1 $rank1 $line2 $word2 $rank2]; break"
            $w.f.t tag bind $_tag <Enter> [list $w.f.t configure -cursor hand2]
            $w.f.t tag bind $_tag <Leave> [list $w.f.t configure -cursor arrow]
        }
    }
    if {$::cfg_repetition_hidden} {
        if {[llength $level2] > 0} {
            $w.f.t insert end "\n  [t br_repetitions_level2]\n" heading_tag
            foreach row $level2 {
                lassign $row word1 line1 word2 line2 gap rank1 rank2
                set _tag "rephit$_rn"; incr _rn
                lappend _rowlines [list [lindex [split [$w.f.t index end-1c] .] 0] $line1]
                $w.f.t insert end "  \"$word1\" ([t br_repetitions_line $line1])  ->  \"$word2\" ([t br_repetitions_line $line2])   [t br_repetitions_distance $gap]\n" [list dim_tag $_tag]
                $w.f.t tag bind $_tag <Button-1> "[list repetitions-jump $fpath $line1 $word1 $rank1 $line2 $word2 $rank2]; break"
                $w.f.t tag bind $_tag <Enter> [list $w.f.t configure -cursor hand2]
                $w.f.t tag bind $_tag <Leave> [list $w.f.t configure -cursor arrow]
            }
        }
    } else {
        $w.f.t insert end "\n  [t br_repetitions_hidden_off]\n" dim_tag
    }
    $w.f.t configure -state disabled

    # Row nearest the editor's current line (if known), so the repetition
    # list opens already centered on where the user is writing instead of
    # always at the top. Resolved here (geometry not final yet); actually
    # centered further down, once the window is packed and realized.
    set _best_dl ""
    if {$_curline > 0 && [llength $_rowlines]} {
        set _best_diff ""
        foreach _r $_rowlines {
            lassign $_r _dl _sl
            set _diff [expr {abs($_sl - $_curline)}]
            if {$_best_diff eq "" || $_diff < $_best_diff} { set _best_diff $_diff; set _best_dl $_dl }
        }
    }

    pack $w.f.sb -side right -fill y
    pack $w.f.t  -side left  -fill both -expand 1

    button $w.ok -text "OK" -font $::font_sm -command [list destroy $w]

    pack $w.hdr -fill x
    pack $w.ok  -side bottom -anchor e -padx 8 -pady 6
    pack $w.f   -fill both -expand 1 -padx 2 -pady 2

    bind $w <Return> [list destroy $w]
    bind $w <Escape> [list destroy $w]
    bind $w <Destroy> [list repetitions-clear-highlight]
    update
    if {![winfo exists $w]} return
    if {$_best_dl ne ""} { dlg-text-center-line $w.f.t $_best_dl }
    catch {grab $w}
    focus $w.ok
    tkwait window $w
}

# Removes the repetition highlight from the editor (called when the
# Repetitions dialog closes).
proc repetitions-clear-highlight {} {
    catch { [primary-ed] tag remove repfound 1.0 end }
}

# Selects the $occurrence'th match (1-based) of $word on $line in $t (if
# found) using the repfound highlight tag. $occurrence lets two repetitions of
# the same word on the same line (e.g. "pouvait ... pouvait" both on line 4)
# each get their own occurrence highlighted instead of both searches landing
# on the first match.
proc repetitions-highlight-word {t line word {occurrence 1}} {
    set last [lindex [split [$t index end] .] 0]
    if {$line < 1 || $line >= $last} return
    set start "${line}.0"
    set pos ""
    for {set i 0} {$i < $occurrence} {incr i} {
        set pos [$t search -nocase -- $word $start "${line}.end"]
        if {$pos eq ""} { return }
        set start "$pos + [string length $word] chars"
    }
    $t tag add repfound $pos "$pos + [string length $word] chars"
}

# Jumps to the first occurrence of a repetition in the editor, highlighting
# both repeated words, and makes the editor editable so the repetition can be
# fixed right away. Releases the Repetitions dialog's own grab (it would
# otherwise keep blocking the editor) but leaves the dialog open so the user
# can click through several rows without reopening it.
proc repetitions-jump {fpath line1 word1 rank1 line2 word2 rank2} {
    catch {grab release .rpdlg}

    if {[file normalize $fpath] ne [file normalize $::filename] || ![winfo ismapped .ed]} {
        show-editor $fpath
    }

    set t [primary-ed]
    $t tag remove repfound 1.0 end
    $t tag configure repfound -background "#5a3a00" -foreground "#ffdd88"
    repetitions-highlight-word $t $line1 $word1 $rank1
    repetitions-highlight-word $t $line2 $word2 $rank2

    $t mark set insert "${line1}.0"
    $t see insert
    focus -force $t

    set ::gui_cmd_mode 0
    ed-status

    # Text's built-in <1> class binding (tk::TextButton1) runs after our tag
    # binding and unconditionally calls "focus" on .rpdlg.f.t, stealing focus
    # back; re-claim it once this event has fully finished processing.
    after idle [list focus -force $t]
}

proc spellcheck-dialog {fpath} {
    if {![file exists $fpath]} return

    set dict [spell-dict-resolve]
    set pipe [spell-pipe-get $dict]
    if {$pipe eq ""} {
        info-dialog [format [t br_spellcheck_unavailable] $dict]
        return
    }

    set w .spdlg
    catch {destroy $w}
    toplevel $w
    wm title $w [t br_spellcheck_title]
    wm geometry $w 520x420
    wm transient $w .

    label $w.hdr -text "[file tail $fpath]" -font [list [lindex $::font 0] [lindex $::font 1] bold] \
        -bg $::bg_bar -fg $::fg_bar -anchor w -padx 10 -pady 5
    pack $w.hdr -fill x

    label $w.wait -text "[t br_spellcheck_checking]" -bg $::bg -fg $::fg
    pack $w.wait -fill both -expand 1
    update

    set results [spell-check-document $fpath]
    if {![winfo exists $w]} { return }
    destroy $w.wait

    frame $w.f -bg $::bg
    text $w.f.t -font $::font_sm -bg $::bg -fg $::fg -bd 0 -highlightthickness 0 \
        -yscrollcommand [list $w.f.sb set] -wrap none -width 66 -height 22 \
        -selectbackground $::bg_sel -selectforeground $::fg -cursor arrow -padx 10 -pady 6
    scrollbar $w.f.sb -orient vertical -command [list $w.f.t yview]

    $w.f.t tag configure dim_tag -foreground $::fg_bar

    set _rn 0
    $w.f.t configure -state normal
    if {[llength $results] == 0} {
        $w.f.t insert end "\n  [t br_spellcheck_empty]\n" dim_tag
    } else {
        $w.f.t insert end "\n" dim_tag
        foreach row $results {
            lassign $row word line sugg
            set _tag "rephit$_rn"; incr _rn
            if {[llength $sugg]} {
                set sugg_txt [t br_spellcheck_suggestions [join $sugg ", "]]
            } else {
                set sugg_txt [t br_spellcheck_no_suggestions]
            }
            $w.f.t insert end "  \"$word\" ([t br_repetitions_line $line])   $sugg_txt\n" [list dim_tag $_tag]
            $w.f.t tag bind $_tag <Button-1> "[list spellcheck-jump $fpath $line $word]; break"
            $w.f.t tag bind $_tag <Enter> [list $w.f.t configure -cursor hand2]
            $w.f.t tag bind $_tag <Leave> [list $w.f.t configure -cursor arrow]
        }
    }
    $w.f.t configure -state disabled

    pack $w.f.sb -side right -fill y
    pack $w.f.t  -side left  -fill both -expand 1

    button $w.ok -text "OK" -font $::font_sm -command [list destroy $w]

    pack $w.ok  -side bottom -anchor e -padx 8 -pady 6
    pack $w.f   -fill both -expand 1 -padx 2 -pady 2

    bind $w <Return> [list destroy $w]
    bind $w <Escape> [list destroy $w]
    bind $w <Destroy> [list repetitions-clear-highlight]
    update
    if {![winfo exists $w]} { return }
    grab $w
    focus $w.ok
    tkwait window $w
}

# Single-word sibling of repetitions-jump: jumps to and highlights one
# misspelled word, leaving the Spelling dialog open for further clicks.
proc spellcheck-jump {fpath line word} {
    catch {grab release .spdlg}

    if {[file normalize $fpath] ne [file normalize $::filename] || ![winfo ismapped .ed]} {
        show-editor $fpath
    }

    set t [primary-ed]
    $t tag remove repfound 1.0 end
    $t tag configure repfound -background "#5a3a00" -foreground "#ffdd88"
    repetitions-highlight-word $t $line $word

    $t mark set insert "${line}.0"
    $t see insert
    focus -force $t

    set ::gui_cmd_mode 0
    ed-status

    after idle [list focus -force $t]
}

# Displays synonyms for $word. Clicking a listed synonym re-runs this same
# dialog for that word (browsing the thesaurus), so the click handler is
# deferred with "after idle" to avoid destroying the window mid-callback.
proc synonyms-dialog {word} {
    if {![thes-available]} {
        info-dialog [format [t br_synonyms_unavailable] [spell-dict-resolve]]
        return
    }
    set entries [thes-lookup $word]

    set w .syndlg
    catch {destroy $w}
    toplevel $w
    wm title $w [t br_synonyms_title]
    wm geometry $w 420x380
    wm transient $w .

    label $w.hdr -text $word -font [list [lindex $::font 0] [lindex $::font 1] bold] \
        -bg $::bg_bar -fg $::fg_bar -anchor w -padx 10 -pady 5

    frame $w.f -bg $::bg
    text $w.f.t -font $::font_sm -bg $::bg -fg $::fg -bd 0 -highlightthickness 0 \
        -yscrollcommand [list $w.f.sb set] -wrap word -width 50 -height 20 \
        -selectbackground $::bg_sel -selectforeground $::fg -cursor arrow -padx 10 -pady 6
    scrollbar $w.f.sb -orient vertical -command [list $w.f.t yview]

    $w.f.t tag configure heading_tag -foreground $::cfg_color_heading
    $w.f.t tag configure dim_tag     -foreground $::fg_bar

    set _rn 0
    $w.f.t configure -state normal
    if {[llength $entries] == 0} {
        $w.f.t insert end "\n  [t br_synonyms_empty]\n" dim_tag
    } else {
        foreach entry $entries {
            lassign $entry cat syns
            $w.f.t insert end "\n  ($cat)\n" heading_tag
            foreach syn $syns {
                set _tag "synhit$_rn"; incr _rn
                $w.f.t insert end "    $syn\n" [list dim_tag $_tag]
                $w.f.t tag bind $_tag <Button-1> [list after idle [list synonyms-dialog $syn]]
                $w.f.t tag bind $_tag <Enter> [list $w.f.t configure -cursor hand2]
                $w.f.t tag bind $_tag <Leave> [list $w.f.t configure -cursor arrow]
            }
        }
    }
    $w.f.t configure -state disabled

    pack $w.f.sb -side right -fill y
    pack $w.f.t  -side left  -fill both -expand 1

    button $w.ok -text "OK" -font $::font_sm -command [list destroy $w]

    pack $w.hdr -fill x
    pack $w.ok  -side bottom -anchor e -padx 8 -pady 6
    pack $w.f   -fill both -expand 1 -padx 2 -pady 2

    bind $w <Return> [list destroy $w]
    bind $w <Escape> [list destroy $w]
    update
    if {![winfo exists $w]} return
    catch {grab $w}
    focus $w.ok
    tkwait window $w
}

# Prompts for a word (typed manually, e.g. from the Structure Analysis
# dialog) and opens synonyms-dialog for it - unless a single word (no
# whitespace) is already selected in the editor, in which case that word is
# used directly and the prompt is skipped entirely. A multi-word selection
# is left alone (falls back to prompting), same as its TUI counterpart
# (tui-sel-single-word).
proc synonyms-prompt {} {
    set word ""
    catch {
        set _sel [[active-ed] get sel.first sel.last]
        if {$_sel ne "" && ![regexp {\s} $_sel]} { set word $_sel }
    }
    if {$word eq ""} {
        set word [string trim [input-dialog [t br_synonyms_title] [t br_synonyms_prompt]]]
    }
    if {$word ne ""} { synonyms-dialog $word }
}

# Re-fills $w.f.lb from $data (a {word count} pair list) and rebuilds
# ::wodlg_order, the parallel list of words in listbox-index order that
# wodlg-search scans (avoids re-parsing the fixed-width formatted lines).
proc wodlg-populate {w data} {
    set ::wodlg_order {}
    $w.f.lb delete 0 end
    foreach pair $data {
        lassign $pair word count
        $w.f.lb insert end [format "%-30s %6d" $word $count]
        lappend ::wodlg_order $word
    }
}

proc wodlg-sort {w mode} {
    set ::wodlg_sort $mode
    if {$mode eq "alpha"} {
        wodlg-populate $w [lsort -index 0 $::wodlg_data]
    } else {
        wodlg-populate $w $::wodlg_data
    }
    $w.top.bycount configure -relief [expr {$mode eq "count" ? "sunken" : "raised"}]
    $w.top.byalpha configure -relief [expr {$mode eq "alpha" ? "sunken" : "raised"}]
}

# Jumps to and selects the first word starting with (or, failing that,
# containing) the current search text. Works in either sort mode, but reads
# naturally as a type-ahead jump once sorted alphabetically.
proc wodlg-search {w} {
    set needle [string tolower [string trim $::wodlg_search]]
    if {$needle eq ""} return
    set fallback -1
    set idx 0
    foreach word $::wodlg_order {
        set pos [string first $needle $word]
        if {$pos == 0} {
            $w.f.lb selection clear 0 end
            $w.f.lb selection set $idx
            $w.f.lb see $idx
            return
        }
        if {$pos > 0 && $fallback < 0} { set fallback $idx }
        incr idx
    }
    if {$fallback >= 0} {
        $w.f.lb selection clear 0 end
        $w.f.lb selection set $fallback
        $w.f.lb see $fallback
    }
}

proc word-occurrences-dialog {fpath} {
    if {![file exists $fpath]} return

    set word_data [get-word-occurrences $fpath]
    if {[llength $word_data] == 0} {
        info-dialog [t br_word_occ_empty]
        return
    }
    set ::wodlg_data $word_data
    set ::wodlg_search ""

    set w .wodlg
    catch {destroy $w}
    toplevel $w
    wm title $w [t br_word_occ_title]
    wm geometry $w 420x520
    wm transient $w .

    label $w.hdr -text "[file tail $fpath]" -font [list [lindex $::font 0] [lindex $::font 1] bold] \
        -bg $::bg_bar -fg $::fg_bar -anchor w -padx 10 -pady 5
    pack $w.hdr -fill x

    frame $w.top -bg $::bg
    label $w.top.lbl -text [t br_word_occ_search] -font $::font_sm -bg $::bg -fg $::fg
    entry $w.top.search -textvariable ::wodlg_search -font $::font_sm
    button $w.top.bycount -text [t br_word_occ_by_count] -font $::font_sm \
        -command [list wodlg-sort $w count]
    button $w.top.byalpha -text [t br_word_occ_by_alpha] -font $::font_sm \
        -command [list wodlg-sort $w alpha]
    pack $w.top.lbl    -side left -padx {8 2} -pady 6
    pack $w.top.search -side left -fill x -expand 1 -padx 2 -pady 6
    pack $w.top.byalpha -side right -padx {2 8} -pady 6
    pack $w.top.bycount -side right -padx 2 -pady 6
    pack $w.top -fill x

    frame $w.f -bg $::bg
    listbox $w.f.lb -font $::font_sm -bg $::bg -fg $::fg \
        -yscrollcommand [list $w.f.sb set] -width 50 -height 20 \
        -selectbackground $::bg_sel -selectforeground $::fg
    scrollbar $w.f.sb -orient vertical -command [list $w.f.lb yview]
    pack $w.f.sb -side right -fill y
    pack $w.f.lb -side left -fill both -expand 1
    pack $w.f -fill both -expand 1 -padx 8 -pady 4

    wodlg-sort $w count

    bind $w.top.search <KeyRelease> [list wodlg-search $w]

    frame $w.btns
    button $w.btns.ok -text "OK" -font $::font_sm -command [list destroy $w]
    pack $w.btns.ok -padx 8 -pady 6
    pack $w.btns -fill x

    bind $w <Escape> [list destroy $w]
    update
    grab $w
    focus $w.top.search
}

# --- chapter-occurrences side panel (F11, same key as the editor's TOC) ----
# A lightweight, dialog-local sibling of the pinned TOC panel (gui-toc-panel.tcl):
# same right-side layout and listbox styling, but scoped to $w and backed by
# ::chodlg_chapters (built once in chapter-occurrences-dialog) instead of
# toc-collect/the live editor. Kept self-contained rather than reusing the
# real toc-panel-* procs since those are hardwired to .ed.t/.ed.toc.

proc chodlg-toc-fill {w} {
    set lst $w.side.lst
    $lst delete 0 end
    foreach item $::chodlg_chapters {
        lassign $item title level line
        set indent [string repeat "  " [expr {max(0, $level - 1)}]]
        set lbl [expr {$title eq "" ? [t br_analyse_intro] : $title}]
        $lst insert end " ${indent}${lbl}"
    }
}

proc chodlg-toc-jump {w} {
    set sel [$w.side.lst curselection]
    if {![llength $sel]} return
    set idx [lindex $sel 0]
    if {$idx >= [llength $::chodlg_chapters]} return
    lassign [lindex $::chodlg_chapters $idx] title level line
    dlg-text-center-line $w.f.t $line
}

proc chodlg-toc-open {w} {
    if {[winfo exists $w.side]} return
    frame $w.side -bg $::bg_bar -bd 0 -width 180
    pack propagate $w.side 0

    frame $w.side.sep -bg $::fg_bar -width 5 -cursor sb_h_double_arrow
    pack $w.side.sep -side left -fill y
    bind $w.side.sep <ButtonPress-1> "
        set ::_chodlg_drag_x %X
        set ::_chodlg_drag_w \[winfo width $w.side\]
    "
    bind $w.side.sep <B1-Motion> \
        "$w.side configure -width \[expr {max(80, min(400, \$::_chodlg_drag_w - (%X - \$::_chodlg_drag_x)))}\]"

    frame $w.side.inner -bg $::bg_bar
    pack $w.side.inner -fill both -expand 1
    label $w.side.inner.hdr -text [t toc_title] -bg $::bg_bar -fg $::fg_bar \
        -font $::font_sm -anchor w -padx 6 -pady 4
    pack $w.side.inner.hdr -side top -fill x

    scrollbar $w.side.sb -orient vertical -command [list $w.side.lst yview] \
        -bg $::bg_bar -troughcolor $::bg
    listbox $w.side.lst -font $::font_sm -bg $::bg -fg $::cfg_color_heading \
        -selectbackground $::bg_sel -selectforeground $::fg \
        -activestyle none -borderwidth 0 -highlightthickness 0 \
        -relief flat -width 0 -height 0 -yscrollcommand [list $w.side.sb set]
    pack $w.side.sb  -in $w.side.inner -side right -fill y
    pack $w.side.lst -in $w.side.inner -fill both -expand 1

    # -before (not -after) $w.f: pack carves slices in list order, and $w.f
    # (packed earlier with -fill both -expand 1) already claims the entire
    # remaining cavity once it's processed - inserting $w.side after it in
    # the order leaves it 0 cavity to carve from (winfo ismapped 0, 1x1).
    # Inserting it before $w.f makes $w.side's fixed-width slice get carved
    # from the full cavity first, and $w.f then only fills what's left.
    pack $w.side -side right -fill y -before $w.f

    bind $w.side.lst <ButtonRelease-1> [list chodlg-toc-jump $w]
    bind $w.side.lst <Return> "[list chodlg-toc-jump $w]; break"

    chodlg-toc-fill $w
    focus $w.side.lst
}

proc chodlg-toc-close {w} {
    catch { destroy $w.side }
    catch { focus $w.f.t }
}

proc chodlg-toc-toggle {w} {
    if {[winfo exists $w.side]} { chodlg-toc-close $w } else { chodlg-toc-open $w }
}

proc chapter-occurrences-dialog {fpath} {
    if {![file exists $fpath]} return
    set chapters [get-chapter-occurrences $fpath]
    if {[llength $chapters] == 0} { info-dialog [t br_analyse_empty]; return }

    set w .chodlg
    catch {destroy $w}
    toplevel $w
    wm title $w [t br_chapter_occ_title]
    wm geometry $w 520x420
    wm transient $w .

    label $w.hdr -text "[file tail $fpath]" -font [list [lindex $::font 0] [lindex $::font 1] bold] \
        -bg $::bg_bar -fg $::fg_bar -anchor w -padx 10 -pady 5
    pack $w.hdr -fill x

    frame $w.f -bg $::bg
    text $w.f.t -font $::font_sm -bg $::bg -fg $::fg -bd 0 -highlightthickness 0 \
        -yscrollcommand [list $w.f.sb set] -wrap none -width 66 -height 22 \
        -selectbackground $::bg_sel -selectforeground $::fg -cursor arrow -padx 10 -pady 6
    scrollbar $w.f.sb -orient vertical -command [list $w.f.t yview]

    $w.f.t tag configure heading_tag -foreground $::cfg_color_heading
    $w.f.t tag configure dim_tag     -foreground $::fg_bar

    set ::chodlg_chapters {}
    $w.f.t configure -state normal
    foreach ch $chapters {
        lassign $ch title level wd
        set lbl [expr {$title eq "" ? [t br_analyse_intro] : $title}]
        set line [lindex [split [$w.f.t index end-1c] .] 0]
        lappend ::chodlg_chapters [list $title $level $line]
        $w.f.t insert end "\n${lbl}\n" heading_tag
        if {[llength $wd] == 0} {
            $w.f.t insert end "  [t br_analyse_empty]\n" dim_tag
        } else {
            foreach pair $wd {
                lassign $pair word count
                $w.f.t insert end [format "  %-28s %6d\n" $word $count] dim_tag
            }
        }
    }
    $w.f.t configure -state disabled

    pack $w.f.sb -side right -fill y
    pack $w.f.t  -side left  -fill both -expand 1
    pack $w.f    -fill both -expand 1 -padx 2 -pady 2

    frame $w.btns
    button $w.btns.ok -text "OK" -font $::font_sm -command [list destroy $w]
    pack $w.btns.ok -side right -padx 8 -pady 6
    pack $w.btns -side bottom -fill x

    bind $w <$::cfg_key_toc> [list chodlg-toc-toggle $w]
    bind $w <Return> [list destroy $w]
    bind $w <Escape> [list destroy $w]
    update
    grab $w
    focus $w.btns.ok
    tkwait window $w
}

# --- TUI dialogs -----------------------------------------------------------

proc tui-word-occurrences {fpath rows cols} {
    if {![file exists $fpath]} return

    set word_data [get-word-occurrences $fpath]
    if {[llength $word_data] == 0} {
        tui-info-dialog [t br_stats_no_data] $rows $cols
        return
    }

    catch {
        set all_lines [list [list "  Word Occurrences" 1] [list "" 0] \
            [list [format "  %-30s %s" "Word" "Count"] 1]]
        foreach pair $word_data {
            lassign $pair word count
            lappend all_lines [list [format "  %-30s %6d" $word $count] 0]
        }

        set _usable [expr {$rows-4}]
        set _total [llength $all_lines]
        set _scroll 0
        set _w [expr {min(50, $cols-4)}]
        set _left [expr {max(0,($cols-$_w)/2)}]
        set _top  [expr {max(0,($rows-$_usable)/2)}]

        puts -nonewline "\033\[2J\033\[H"; flush stdout

        while 1 {
            set _max_scroll [expr {max(0, $_total - $_usable)}]
            if {$_scroll > $_max_scroll} { set _scroll $_max_scroll }
            if {$_scroll < 0} { set _scroll 0 }

            puts -nonewline "\033\[H"
            for {set _i 0} {$_i < $_usable} {incr _i} {
                set _idx [expr {$_scroll + $_i}]
                if {$_idx < $_total} {
                    tui-move [expr {$_top+$_i}] $_left
                    lassign [lindex $all_lines $_idx] _txt _inv
                    if {$_inv} { tui-attr reverse }
                    puts -nonewline "[string range $_txt 0 [expr {$_w-1}]]\033\[K"
                    if {$_inv} { tui-attr off }
                } else {
                    tui-move [expr {$_top+$_i}] $_left
                    puts -nonewline "\033\[K"
                }
            }
            tui-bar [expr {$rows-1}] "  UP/DOWN scroll  q close" "" $cols
            flush stdout

            set _k ""; while {$_k eq ""} { set _k [tui-getch] }
            switch -- $_k {
                q { break }
                UP - k { incr _scroll -1 }
                DOWN - j { incr _scroll 1 }
                HOME { set _scroll 0 }
                END { set _scroll [expr {max(0, $_total - $_usable)}] }
                default {
                    if {$_k eq $::cfg_tui_help} { break }
                }
            }
        }
    }
}

proc tui-analyse-dialog {fpath rows cols {curline 0} {presel ""}} {
    set data [analyse-data $fpath]
    if {$data eq {}} return
    lassign $data total nsec sdata
    set ::tui_rep_jump ""

    set all_lines {}
    lappend all_lines [list "  [t br_analyse_title] -- [file tail $fpath]" 1]
    lappend all_lines [list "" 0]

    if {$total == 0} {
        lappend all_lines [list "  [t br_analyse_empty]" 0]
    } else {
        set max_bar 25
        foreach row $sdata {
            lassign $row indent level title words pct
            set bar [string repeat "|" [expr {max(1, round($pct * $max_bar / 100.0))}]]
            set lbl [expr {$title eq "" ? [t br_analyse_intro] : $title}]
            set lvl_str [expr {$level > 0 ? "H$level" : "   "}]
            lappend all_lines [list "${indent}  ${lvl_str} ${lbl}" 1]
            lappend all_lines [list "${indent}      ${bar} ${words}w (${pct}%)" 0]
            lappend all_lines [list "" 0]
        }
        lappend all_lines [list "  [t br_analyse_total $total $nsec]" 0]
    }

    set _usable [expr {$rows - 4}]
    set _total  [llength $all_lines]
    set _scroll 0

    puts -nonewline "\033\[2J\033\[H"; flush stdout

    while 1 {
        set _max_scroll [expr {max(0, $_total - $_usable)}]
        if {$_scroll > $_max_scroll} { set _scroll $_max_scroll }
        if {$_scroll < 0}           { set _scroll 0 }

        puts -nonewline "\033\[H"
        for {set _i 0} {$_i < $_usable} {incr _i} {
            set _idx [expr {$_scroll + $_i}]
            if {$_idx < $_total} {
                tui-move $_i 0
                lassign [lindex $all_lines $_idx] _txt _inv
                if {$_inv} { tui-attr reverse }
                puts -nonewline "[string range $_txt 0 [expr {$cols - 1}]]\033\[K"
                if {$_inv} { tui-attr off }
            } else {
                tui-move $_i 0
                puts -nonewline "\033\[K"
            }
        }
        tui-bar [expr {$rows - 1}] "  UP/DOWN scroll  r:repetitions  w:words  o:spelling  y:synonyms  q close" "" $cols
        flush stdout

        set _k ""; while {$_k eq ""} { set _k [tui-getch] }
        switch -- $_k {
            q       { break }
            r       { tui-repetitions-dialog $fpath $rows $cols $curline
                      if {$::tui_rep_jump ne ""} { break } }
            w       { tui-word-occurrences $fpath $rows $cols
                      puts -nonewline "\033\[2J\033\[H"; flush stdout }
            o       { tui-spellcheck-dialog $fpath $rows $cols
                      if {$::tui_rep_jump ne ""} { break }
                      puts -nonewline "\033\[2J\033\[H"; flush stdout }
            y       { set _word $presel
                      if {$_word eq ""} {
                          set _word [string trim [tui-prompt [t br_synonyms_prompt] $rows $cols]]
                          puts -nonewline "\033\[2J\033\[H"; flush stdout
                      }
                      if {$_word ne ""} {
                          tui-synonyms-dialog $_word $rows $cols
                          puts -nonewline "\033\[2J\033\[H"; flush stdout
                      } }
            UP - k  { incr _scroll -1 }
            DOWN - j { incr _scroll 1 }
            HOME    { set _scroll 0 }
            END     { set _scroll [expr {max(0, $_total - $_usable)}] }
            default { if {$_k eq $::cfg_tui_help} { break } }
        }
    }
}

proc tui-repetitions-dialog {fpath rows cols {curline 0}} {
    lassign [find-repetitions $fpath] level1 level2

    # Each entry: {text inv jumpline} - jumpline is the target line number
    # for ENTER on this row, or "" for headings/non-selectable rows.
    set all_lines {}
    lappend all_lines [list "  [t br_repetitions_title] -- [file tail $fpath]" 1 ""]
    lappend all_lines [list "" 0 ""]

    if {[llength $level1] == 0} {
        lappend all_lines [list "  [t br_repetitions_empty]" 0 ""]
    } else {
        lappend all_lines [list "  [t br_repetitions_level1]" 1 ""]
        foreach row $level1 {
            lassign $row word1 line1 word2 line2 gap
            lappend all_lines [list "  \"$word1\" ([t br_repetitions_line $line1])  ->  \"$word2\" ([t br_repetitions_line $line2])   [t br_repetitions_distance $gap]" 0 $line1]
        }
    }

    if {$::cfg_repetition_hidden} {
        if {[llength $level2] > 0} {
            lappend all_lines [list "" 0 ""]
            lappend all_lines [list "  [t br_repetitions_level2]" 1 ""]
            foreach row $level2 {
                lassign $row word1 line1 word2 line2 gap
                lappend all_lines [list "  \"$word1\" ([t br_repetitions_line $line1])  ->  \"$word2\" ([t br_repetitions_line $line2])   [t br_repetitions_distance $gap]" 0 $line1]
            }
        }
    } else {
        lappend all_lines [list "" 0 ""]
        lappend all_lines [list "  [t br_repetitions_hidden_off]" 0 ""]
    }

    set _usable [expr {$rows - 4}]
    set _total  [llength $all_lines]
    set _scroll 0

    # Selectable (jumpable) row nearest the editor's current line, if known
    # (falls back to the first selectable row otherwise) - so the dialog
    # opens already showing where the user is writing.
    set _cur -1
    set _bestdiff ""
    for {set _i 0} {$_i < $_total} {incr _i} {
        set _jl [lindex [lindex $all_lines $_i] 2]
        if {$_jl eq ""} continue
        if {$_cur < 0} { set _cur $_i }
        if {$curline > 0} {
            set _diff [expr {abs($_jl - $curline)}]
            if {$_bestdiff eq "" || $_diff < $_bestdiff} { set _bestdiff $_diff; set _cur $_i }
        }
    }
    if {$_cur >= 0} { set _scroll [expr {max(0, $_cur - $_usable / 2)}] }

    puts -nonewline "\033\[2J\033\[H"; flush stdout

    while 1 {
        if {$_cur >= 0} {
            if {$_cur < $_scroll}             { set _scroll $_cur }
            if {$_cur >= $_scroll + $_usable} { set _scroll [expr {$_cur - $_usable + 1}] }
        }
        set _max_scroll [expr {max(0, $_total - $_usable)}]
        if {$_scroll > $_max_scroll} { set _scroll $_max_scroll }
        if {$_scroll < 0}            { set _scroll 0 }

        puts -nonewline "\033\[H"
        for {set _i 0} {$_i < $_usable} {incr _i} {
            set _idx [expr {$_scroll + $_i}]
            if {$_idx < $_total} {
                tui-move $_i 0
                lassign [lindex $all_lines $_idx] _txt _inv _jl
                if {$_idx == $_cur} { tui-attr sel } elseif {$_inv} { tui-attr reverse }
                puts -nonewline "[string range $_txt 0 [expr {$cols - 1}]]\033\[K"
                if {$_idx == $_cur || $_inv} { tui-attr off }
            } else {
                tui-move $_i 0
                puts -nonewline "\033\[K"
            }
        }
        if {$_cur >= 0} {
            tui-bar [expr {$rows - 1}] "  UP/DOWN select  ENTER jump  q close" "" $cols
        } else {
            tui-bar [expr {$rows - 1}] "  UP/DOWN scroll  q close" "" $cols
        }
        flush stdout

        set _k ""; while {$_k eq ""} { set _k [tui-getch] }
        switch -- $_k {
            q { break }
            ENTER {
                if {$_cur >= 0} {
                    set ::tui_rep_jump [lindex [lindex $all_lines $_cur] 2]
                    break
                }
            }
            UP - k {
                if {$_cur >= 0} {
                    for {set _i [expr {$_cur - 1}]} {$_i >= 0} {incr _i -1} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { incr _scroll -1 }
            }
            DOWN - j {
                if {$_cur >= 0} {
                    for {set _i [expr {$_cur + 1}]} {$_i < $_total} {incr _i} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { incr _scroll 1 }
            }
            HOME {
                if {$_cur >= 0} {
                    for {set _i 0} {$_i < $_total} {incr _i} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { set _scroll 0 }
            }
            END {
                if {$_cur >= 0} {
                    for {set _i [expr {$_total - 1}]} {$_i >= 0} {incr _i -1} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { set _scroll [expr {max(0, $_total - $_usable)}] }
            }
            default { if {$_k eq $::cfg_tui_help} { break } }
        }
    }
}

proc tui-spellcheck-dialog {fpath rows cols} {
    set dict [spell-dict-resolve]
    set pipe [spell-pipe-get $dict]
    if {$pipe eq ""} {
        tui-info-dialog [format [t br_spellcheck_unavailable] $dict] $rows $cols
        return
    }

    set _msg "  [t br_spellcheck_checking]  "
    puts -nonewline "\033\[2J\033\[H"
    tui-move [expr {$rows/2}] [expr {max(0, ($cols - [string length $_msg])/2)}]
    tui-attr reverse
    puts -nonewline $_msg
    tui-attr off
    flush stdout

    set results [spell-check-document $fpath]

    # Each entry: {text inv jumpline} - jumpline is the target line number
    # for ENTER on this row, or "" for headings/non-selectable rows.
    set all_lines {}
    lappend all_lines [list "  [t br_spellcheck_title] -- [file tail $fpath]" 1 ""]
    lappend all_lines [list "" 0 ""]

    if {[llength $results] == 0} {
        lappend all_lines [list "  [t br_spellcheck_empty]" 0 ""]
    } else {
        foreach row $results {
            lassign $row word line sugg
            if {[llength $sugg]} {
                set sugg_txt [t br_spellcheck_suggestions [join $sugg ", "]]
            } else {
                set sugg_txt [t br_spellcheck_no_suggestions]
            }
            lappend all_lines [list "  \"$word\" ([t br_repetitions_line $line])   $sugg_txt" 0 $line]
        }
    }

    set _usable [expr {$rows - 4}]
    set _total  [llength $all_lines]
    set _scroll 0

    # first selectable (jumpable) row, if any
    set _cur -1
    for {set _i 0} {$_i < $_total} {incr _i} {
        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
    }

    puts -nonewline "\033\[2J\033\[H"; flush stdout

    while 1 {
        if {$_cur >= 0} {
            if {$_cur < $_scroll}             { set _scroll $_cur }
            if {$_cur >= $_scroll + $_usable} { set _scroll [expr {$_cur - $_usable + 1}] }
        }
        set _max_scroll [expr {max(0, $_total - $_usable)}]
        if {$_scroll > $_max_scroll} { set _scroll $_max_scroll }
        if {$_scroll < 0}            { set _scroll 0 }

        puts -nonewline "\033\[H"
        for {set _i 0} {$_i < $_usable} {incr _i} {
            set _idx [expr {$_scroll + $_i}]
            if {$_idx < $_total} {
                tui-move $_i 0
                lassign [lindex $all_lines $_idx] _txt _inv _jl
                if {$_idx == $_cur} { tui-attr sel } elseif {$_inv} { tui-attr reverse }
                puts -nonewline "[string range $_txt 0 [expr {$cols - 1}]]\033\[K"
                if {$_idx == $_cur || $_inv} { tui-attr off }
            } else {
                tui-move $_i 0
                puts -nonewline "\033\[K"
            }
        }
        if {$_cur >= 0} {
            tui-bar [expr {$rows - 1}] "  UP/DOWN select  ENTER jump  q close" "" $cols
        } else {
            tui-bar [expr {$rows - 1}] "  UP/DOWN scroll  q close" "" $cols
        }
        flush stdout

        set _k ""; while {$_k eq ""} { set _k [tui-getch] }
        switch -- $_k {
            q { break }
            ENTER {
                if {$_cur >= 0} {
                    set ::tui_rep_jump [lindex [lindex $all_lines $_cur] 2]
                    break
                }
            }
            UP - k {
                if {$_cur >= 0} {
                    for {set _i [expr {$_cur - 1}]} {$_i >= 0} {incr _i -1} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { incr _scroll -1 }
            }
            DOWN - j {
                if {$_cur >= 0} {
                    for {set _i [expr {$_cur + 1}]} {$_i < $_total} {incr _i} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { incr _scroll 1 }
            }
            HOME {
                if {$_cur >= 0} {
                    for {set _i 0} {$_i < $_total} {incr _i} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { set _scroll 0 }
            }
            END {
                if {$_cur >= 0} {
                    for {set _i [expr {$_total - 1}]} {$_i >= 0} {incr _i -1} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { set _scroll [expr {max(0, $_total - $_usable)}] }
            }
            default { if {$_k eq $::cfg_tui_help} { break } }
        }
    }
}

# TUI counterpart of synonyms-dialog. ENTER on a listed synonym re-invokes
# this proc for that word (browsing the thesaurus), mirroring the GUI's
# click-through; the recursive call returns to this level on "q".
proc tui-synonyms-dialog {word rows cols} {
    if {![thes-available]} {
        tui-info-dialog [format [t br_synonyms_unavailable] [spell-dict-resolve]] $rows $cols
        return
    }
    set entries [thes-lookup $word]

    # Each entry: {text inv jumpword} - jumpword is the synonym to look up
    # next on ENTER, or "" for headings/non-selectable rows.
    set all_lines {}
    lappend all_lines [list "  [t br_synonyms_title] -- $word" 1 ""]
    lappend all_lines [list "" 0 ""]

    if {[llength $entries] == 0} {
        lappend all_lines [list "  [t br_synonyms_empty]" 0 ""]
    } else {
        foreach entry $entries {
            lassign $entry cat syns
            lappend all_lines [list "  ($cat)" 1 ""]
            foreach syn $syns {
                lappend all_lines [list "    $syn" 0 $syn]
            }
            lappend all_lines [list "" 0 ""]
        }
    }

    set _usable [expr {$rows - 4}]
    set _total  [llength $all_lines]
    set _scroll 0

    set _cur -1
    for {set _i 0} {$_i < $_total} {incr _i} {
        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
    }

    puts -nonewline "\033\[2J\033\[H"; flush stdout

    while 1 {
        if {$_cur >= 0} {
            if {$_cur < $_scroll}             { set _scroll $_cur }
            if {$_cur >= $_scroll + $_usable} { set _scroll [expr {$_cur - $_usable + 1}] }
        }
        set _max_scroll [expr {max(0, $_total - $_usable)}]
        if {$_scroll > $_max_scroll} { set _scroll $_max_scroll }
        if {$_scroll < 0}            { set _scroll 0 }

        puts -nonewline "\033\[H"
        for {set _i 0} {$_i < $_usable} {incr _i} {
            set _idx [expr {$_scroll + $_i}]
            if {$_idx < $_total} {
                tui-move $_i 0
                lassign [lindex $all_lines $_idx] _txt _inv _jw
                if {$_idx == $_cur} { tui-attr sel } elseif {$_inv} { tui-attr reverse }
                puts -nonewline "[string range $_txt 0 [expr {$cols - 1}]]\033\[K"
                if {$_idx == $_cur || $_inv} { tui-attr off }
            } else {
                tui-move $_i 0
                puts -nonewline "\033\[K"
            }
        }
        if {$_cur >= 0} {
            tui-bar [expr {$rows - 1}] "  UP/DOWN select  ENTER look up  q close" "" $cols
        } else {
            tui-bar [expr {$rows - 1}] "  UP/DOWN scroll  q close" "" $cols
        }
        flush stdout

        set _k ""; while {$_k eq ""} { set _k [tui-getch] }
        switch -- $_k {
            q { break }
            ENTER {
                if {$_cur >= 0} {
                    tui-synonyms-dialog [lindex [lindex $all_lines $_cur] 2] $rows $cols
                    puts -nonewline "\033\[2J\033\[H"; flush stdout
                }
            }
            UP - k {
                if {$_cur >= 0} {
                    for {set _i [expr {$_cur - 1}]} {$_i >= 0} {incr _i -1} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { incr _scroll -1 }
            }
            DOWN - j {
                if {$_cur >= 0} {
                    for {set _i [expr {$_cur + 1}]} {$_i < $_total} {incr _i} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { incr _scroll 1 }
            }
            HOME {
                if {$_cur >= 0} {
                    for {set _i 0} {$_i < $_total} {incr _i} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { set _scroll 0 }
            }
            END {
                if {$_cur >= 0} {
                    for {set _i [expr {$_total - 1}]} {$_i >= 0} {incr _i -1} {
                        if {[lindex [lindex $all_lines $_i] 2] ne ""} { set _cur $_i; break }
                    }
                } else { set _scroll [expr {max(0, $_total - $_usable)}] }
            }
            default { if {$_k eq $::cfg_tui_help} { break } }
        }
    }
}
