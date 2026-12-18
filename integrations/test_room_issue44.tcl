# Door #44 unit checks that do not need a running Xschem window.
# The helpers are copied from room.tcl so tclsh can run them without Tk.

proc room_netlist_recorded_sch {nf} {
  if {$nf eq "" || ![file exists $nf]} {
    return ""
  }
  if {[catch {set fh [open $nf r]}]} {
    return ""
  }
  set recorded ""
  while {[gets $fh line] >= 0} {
    if {[regexp {^\*\* sch_path:\s*(.+)$} $line -> path]} {
      set recorded [string trim $path]
      break
    }
  }
  close $fh
  return $recorded
}

proc room_netlist_matches_sch {nf sch} {
  set recorded [room_netlist_recorded_sch $nf]
  if {$recorded eq "" || $sch eq ""} {
    return 0
  }
  return [string equal [file normalize $recorded] [file normalize $sch]]
}

set roomTcl [file join [file dirname [info script]] room.tcl]
set fh [open $roomTcl r]
set body [read $fh]
close $fh
foreach needle {
  {Door #44: EM lookalikes must go through materialize}
  {room_symbol_has_emmodel}
  {room_netlist_matches_sch}
  {room_install_xschem_netlist_hook}
  {room_after_xschem_netlist}
} {
  if {[string first $needle $body] < 0} {
    puts stderr "FAIL: room.tcl missing $needle"
    exit 1
  }
}

set tmp [file join [pwd] _issue44_netlist_test]
file mkdir $tmp
set schA [file join $tmp A testbench.sch]
set schB [file join $tmp B testbench.sch]
file mkdir [file dirname $schA]
file mkdir [file dirname $schB]
set nf [file join $tmp testbench.spice]
set out [open $nf w]
puts $out "** sch_path: $schB"
puts $out ".include other.spice"
close $out

if {[room_netlist_matches_sch $nf $schA]} {
  puts stderr "FAIL: netlist from project B matched project A"
  exit 1
}
if {![room_netlist_matches_sch $nf $schB]} {
  puts stderr "FAIL: netlist did not match its own sch_path"
  exit 1
}

set pickIdx [string first "proc room_pick_symbol_file" $body]
set emIdx [string first "room_symbol_has_emmodel" $body $pickIdx]
set stockIdx [string first "find_file_first_orig" $body $pickIdx]
if {$pickIdx < 0 || $emIdx < 0 || $stockIdx < 0 || $emIdx > $stockIdx} {
  puts stderr "FAIL: EM materialize must run before cached .sym lookup"
  exit 1
}

puts "PASS Door #44 netlist sch_path and EM materialize order"
