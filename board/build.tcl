# Builds the design for the real chip, then prints how big and how fast it is.
set here [file dirname [file normalize [info script]]]
set rtl [file join $here .. rtl]
foreach f {twiddle_pkg hann_pkg bar_edges_pkg sample_buffer window fft magnitude bar_groups bar_height bar_motion steady_bars visualiser vga_sync theme_colours bar_display test_sound i2s_audio top_basys3} {
    read_vhdl [file join $rtl $f.vhd]
}
read_xdc [file join $here basys3.xdc]

puts "STEP 1 of 4: turning the VHDL into logic"
synth_design -top top_basys3 -part xc7a35tcpg236-1
puts "STEP 2 of 4: choosing where each piece goes"
opt_design
place_design
phys_opt_design
puts "STEP 3 of 4: connecting the wires"
route_design
puts "STEP 4 of 4: writing the file for the board"
report_utilization -file utilization.txt
report_timing_summary -file timing.txt
report_timing -max_paths 5 -file slowest_paths.txt
write_bitstream -force visualiser.bit

set used [report_utilization -return_string]
foreach {row name} {"Slice LUTs" "Logic (LUTs)" "Slice Registers" "Registers" "Block RAM Tile" "Memory blocks" "DSPs" "Multipliers (DSPs)"} {
    if {[regexp "\\| $row\\*?\\s*\\|\\s*(\[0-9.\]+)\\s*\\|\\s*\[0-9\]+\\s*\\|\\s*(\[0-9\]+)\\s*\\|\\s*(\[<0-9.\]+)" $used - n total percent]} {
        puts "RESULT $name: $n of $total ($percent%)"
    }
}
set path [lindex [get_timing_paths -setup -max_paths 1] 0]
set slack [get_property SLACK $path]
puts "RESULT Time to spare on the slowest path: $slack ns"
puts "RESULT Slowest path: from [get_property STARTPOINT_PIN $path] to [get_property ENDPOINT_PIN $path]"
set hold [get_property SLACK [lindex [get_timing_paths -hold -max_paths 1] 0]]
puts "RESULT Hold time to spare: $hold ns"
if {$slack >= 0 && $hold >= 0} {
    puts "RESULT PASS: it runs at 100 MHz."
} else {
    puts "RESULT FAIL: too slow for 100 MHz."
}
