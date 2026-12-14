read_liberty /pdk/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib

read_db /work/eco/F02_reset_repair/original.odb

set block [ord::get_db_block]
set inst [$block findInst input34]

if {$inst == "NULL"} {
    error "Reset buffer not found"
}

set old_master [[$inst getMaster] getName]

puts "\n===== BEFORE ECO ====="
puts "Instance: [$inst getName]"
puts "Master: $old_master"
puts "Location: [$inst getLocation]"

if {$old_master ne "sky130_fd_sc_hd__clkbuf_1"} {
    error "Unexpected original cell"
}

# Replace the reset buffer
replace_cell input34 sky130_fd_sc_hd__dlygate4sd2_1

set inst [$block findInst input34]
set new_master [[$inst getMaster] getName]

puts "\n===== AFTER ECO ====="
puts "Instance: [$inst getName]"
puts "Master: $new_master"

if {$new_master ne "sky130_fd_sc_hd__dlygate4sd2_1"} {
    error "Cell replacement failed"
}

puts "\n===== VERIFY PIN CONNECTIONS ====="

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
    error "Missing expected pins: $expected"
}

# Save intermediate ECO database
write_db /work/eco/F02_reset_repair/modified_unlegalized.odb

puts "\nECO replacement completed."
puts "Placement and routing are NOT yet validated."

exit
