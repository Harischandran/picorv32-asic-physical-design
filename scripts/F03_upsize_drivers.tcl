read_liberty /pdk/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib

read_db /work/eco/F03_driver_upsizing/original.odb

set block [ord::get_db_block]

set replacements {
    {_05965_ nor4_2 nor4_4}
    {_06392_ nor2_2 nor2_4}
    {_06458_ nor2_2 nor2_4}
    {_06559_ nor2_2 nor2_4}
    {_08457_ nor2_2 nor2_4}
}

# Preserve the successful reset ECO
set reset_inst [$block findInst input34]

if {$reset_inst == "NULL"} {
    error "Reset instance missing"
}

if {[[$reset_inst getMaster] getName] ne \
    "sky130_fd_sc_hd__dlygate4sd2_1"} {
    error "F02 reset ECO is missing"
}

puts "\n===== F02 RESET ECO PRESERVED ====="

proc pin_connections {inst} {
    set result [dict create]

    foreach iterm [$inst getITerms] {
        set pin [[$iterm getMTerm] getName]
        set net [$iterm getNet]

        if {$net == "NULL"} {
            error "Disconnected pin: $pin"
        }

        dict set result $pin [$net getName]
    }

    return $result
}

puts "\n===== DRIVER UPSIZING ====="

foreach replacement $replacements {
    lassign $replacement name old new

    set inst [$block findInst $name]

    if {$inst == "NULL"} {
        error "Instance not found: $name"
    }

    set old_master [[$inst getMaster] getName]

    if {$old_master ne "sky130_fd_sc_hd__$old"} {
        error "Unexpected original master: $name"
    }

    set before [pin_connections $inst]

    replace_cell $name sky130_fd_sc_hd__$new

    set inst [$block findInst $name]

    if {[[$inst getMaster] getName] ne \
        "sky130_fd_sc_hd__$new"} {
        error "Replacement failed: $name"
    }

    set after [pin_connections $inst]

    if {[dict size $before] != [dict size $after]} {
        error "Pin count changed: $name"
    }

    dict for {pin net} $before {
        if {![dict exists $after $pin]} {
            error "Missing pin: $name/$pin"
        }

        if {[dict get $after $pin] ne $net} {
            error "Connectivity changed: $name/$pin"
        }
    }

    puts "$name: $old -> $new"
    puts "Connectivity preserved."
}

puts "\n===== REMOVE FILLERS ====="

remove_fillers

set locations [dict create]

foreach inst [$block getInsts] {
    dict set locations [$inst getName] [$inst getLocation]
}

puts "\n===== LEGALIZE PLACEMENT ====="

detailed_placement -max_displacement {500 100}

check_placement -verbose

puts "\n===== DISPLACED INSTANCES ====="

set moved 0

foreach inst [$block getInsts] {
    set name [$inst getName]
    set old [dict get $locations $name]
    set new [$inst getLocation]

    if {$old ne $new} {
        incr moved

        if {$moved <= 30} {
            puts "$name: $old -> $new"
        }
    }
}

puts "Total moved instances: $moved"

puts "\n===== EXPORT CHECKPOINT ====="

write_db /work/eco/F03_driver_upsizing/modified.odb

write_def /work/eco/F03_driver_upsizing/modified.def

write_verilog /work/eco/F03_driver_upsizing/modified.nl.v

write_verilog -include_pwr_gnd \
    /work/eco/F03_driver_upsizing/modified.pnl.v

puts "\nF03 driver upsizing completed."

exit
