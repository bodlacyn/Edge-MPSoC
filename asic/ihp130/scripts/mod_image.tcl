# =============================================================================
# Layout image with the cells coloured by module (or_modules.tcl in this folder),
# without routing, power grid and names. Run from asic/ihp130.
#
# Needs or_modules.tcl in the same folder (fixed colour per module).
#
# 1. In the OpenROAD GUI (layout already open, or nothing open yet):
#      source docs/mbmv2027/mod_image.tcl
#    Uses the open layout (else loads checkpoint $CKPT, default 8_drt), colours
#    the modules, saves the image and keeps the GUI open.
# 2. Without a screen (command line), the GUI exits at the end:
#      QT_QPA_PLATFORM=offscreen BUILD_DIR=<run> CKPT=8_drt OUT_PNG=<png> \
#      openroad -gui -no_splash docs/mbmv2027/mod_image.tcl
#
# Image: $OUT_PNG, default build/pnr/reports/modules.png
# =============================================================================
set batch [info exists ::env(OUT_PNG)]
# or_modules.tcl next to this script (fixed colour per module)
set mod_dir [file dirname [file normalize [info script]]]
if {[catch {
   source scripts/or_setup.tcl                     ;# paths only, loads nothing
   if {[ord::get_db_block] eq "NULL"} {
      load_checkpoint [env_or CKPT 8_drt]
   }
   source $mod_dir/or_modules.tcl                  ;# colours + module table
   # only the cells: no routing, no power grid, no names
   gui::set_display_controls "Layers/*" visible false
   gui::set_display_controls "Nets/*" visible false
   gui::set_display_controls "Instances/*" visible true
   gui::set_display_controls "Misc/Instances/Names" visible false
   gui::set_display_controls "Misc/Instances/Pins" visible false
   set blk [ord::get_db_block]; set die [$blk getDieArea]; set u [$blk getDbUnitsPerMicron]
   set img_area [list [expr {[$die xMin]/double($u)}] [expr {[$die yMin]/double($u)}] \
                      [expr {[$die xMax]/double($u)}] [expr {[$die yMax]/double($u)}]]
   set img [env_or OUT_PNG "$pnr_dir/reports/modules.png"]
   save_image -area $img_area -width 1600 $img
   puts "Module image: $img"
} err]} { puts "ERROR: $err" }
# command line: always exit (the GUI would otherwise wait for input)
if {$batch} { exit }
