read_liberty /pdk/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib

read_db /work/eco/F02_reset_repair/preroute_original.odb

set block [ord::get_db_block]

puts "\n===== ORIGINAL RESET BUFFER ====="

set inst [$block findInst input34]

if {$inst == "NULL"} {
    error "Reset buffer not found"
}

set old_master [[$inst getMaster] getName]

puts "Master: $old_master"
puts "Location: [$inst getLocation]"

if {$old_master ne "sky130_fd_sc_hd__clkbuf_1"} {
    error "Unexpected original reset buffer"
}

puts "\n===== APPLY ECO ====="

replace_cell input34 sky130_fd_sc_hd__dlygate4sd2_1

set inst [$block findInst input34]

if {[[$inst getMaster] getName] ne "sky130_fd_sc_hd__dlygate4sd2_1"} {
    error "Replacement failed"
}

puts "\n===== VERIFY CONNECTIONS ====="

set expected [dict create \
    A resetn \
    X net34 \
    VGND VGND \
    VNB VGND \
    VPB VPWR \
    VPWR VPWR]

foreach iterm [$inst getITerms] {
    set pin [[$iterm getMTerm] getName]
    set net [$iterm getNet]

    if {$net == "NULL"} {
        error "Disconnected pin: $pin"
    }

    set net_name [$net getName]
    puts "$pin -> $net_name"

    if {[dict exists $expected $pin]} {
        if {$net_name ne [dict get $expected $pin]} {
            error "Unexpected connection on $pin"
        }
        dict unset expected $pin
    }
}

if {[dict size $expected] != 0} {
    error "Missing expected connections"
}

puts "\n===== REMOVE FILLERS ====="

remove_fillers

# Record locations before legalization
set locations [dict create]

foreach inst [$block getInsts] {
    dict set locations [$inst getName] [$inst getLocation]
}

puts "\n===== LEGALIZE PLACEMENT ====="

detailed_placement -max_displacement {500 100}

check_placement -verbose

puts "\n===== PLACEMENT CHANGES ====="

set moved 0

foreach inst [$block getInsts] {
    set name [$inst getName]
    set old [dict get $locations $name]
    set new [$inst getLocation]

    if {$old ne $new} {
        incr moved

        if {$moved <= 20} {
            puts "$name: $old -> $new"
        }
    }
}

puts "Total moved instances: $moved"

set inst [$block findInst input34]

puts "\n===== FINAL RESET CELL ====="
puts "Master: [[$inst getMaster] getName]"
puts "Location: [$inst getLocation]"
puts "Orientation: [$inst getOrient]"

puts "\n===== EXPORT ECO CHECKPOINT ====="

write_db /work/eco/F02_reset_repair/preroute_eco.odb
write_def /work/eco/F02_reset_repair/preroute_eco.def

write_verilog /work/eco/F02_reset_repair/preroute_eco.nl.v

write_verilog -include_pwr_gnd \
    /work/eco/F02_reset_repair/preroute_eco.pnl.v

puts "\nECO checkpoint generated successfully."

exit
