# --- Development mode: auto-load modules if run directly from src/ ---
if {![info exists ::version]} {
    set srcdir [file dirname [info script]]
    foreach m {boot-reconcile state config common gui-reconcile} {
        source [file join $srcdir $m.tcl]
    }
}

# --- reconcile-only entry point (always GUI, never TUI) ---
wm withdraw .
reconcile-dialog $::reconcile_file_a $::reconcile_file_b
