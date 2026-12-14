read_liberty /pdk/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib

read_db /work/eco/F04_antenna_repair/original.odb

set block [ord::get_db_block]

# Use an existing antenna diode as a template
set donor [$block findInst ANTENNA__06165__A1]

if {$donor == "NULL"} {
    error "Reference diode not found"
}

set master [$donor getMaster]

puts "\n===== DIODE MASTER ====="
puts [$master getName]

set targets {
    {_05197_ A1 F04_ANTENNA_001}
    {_06165_ A1 F04_ANTENNA_002}
}

puts "\n===== TARGETED DIODE INSERTION ====="

foreach target $targets {

    lassign $target sink_name sink_pin diode_name

    set sink [$block findInst $sink_name]

    if {$sink == "NULL"} {
        error "Missing sink: $sink_name"
    }

    set sink_iterm [$sink findITerm $sink_pin]

    if {$sink_iterm == "NULL"} {
        error "Missing pin: $sink_name/$sink_pin"
    }

    set net [$sink_iterm getNet]

    if {$net == "NULL"} {
        error "Target pin is disconnected"
    }

    set diode [odb::dbInst_create \
        $block $master $diode_name]

    if {$diode == "NULL"} {
        error "Diode creation failed"
    }

    foreach iterm [$diode getITerms] {

        set pin [[$iterm getMTerm] getName]

        if {$pin eq "DIODE"} {
            $iterm connect $net
        } else {
            set reference [$donor findITerm $pin]

            if {$reference == "NULL"} {
                error "Reference pin missing: $pin"
            }

            set reference_net [$reference getNet]

            if {$reference_net == "NULL"} {
                error "Reference pin disconnected: $pin"
            }

            $iterm connect $reference_net
        }

        puts "$diode_name/$pin -> [[$iterm getNet] getName]"
    }

    # Initial location near the affected receiver
    lassign [$sink getLocation] x y

    $diode setOrient [$sink getOrient]
    $diode setLocation $x $y
    $diode setPlacementStatus PLACED

    puts "Inserted $diode_name on [$net getName]"
}

puts "\n===== LEGALIZE PLACEMENT ====="

remove_fillers

detailed_placement -max_displacement {500 100}

check_placement -verbose

puts "\n===== FINAL DIODE LOCATIONS ====="

foreach target $targets {

    lassign $target sink_name sink_pin diode_name

    set diode [$block findInst $diode_name]

    puts "$diode_name: [$diode getLocation]"

    foreach iterm [$diode getITerms] {
        set pin [[$iterm getMTerm] getName]
        set net [$iterm getNet]

        if {$net == "NULL"} {
            error "Disconnected diode pin: $pin"
        }

        puts "$pin -> [$net getName]"
    }
}

puts "\n===== EXPORT ECO CHECKPOINT ====="

write_db /work/eco/F04_antenna_repair/modified.odb

write_def /work/eco/F04_antenna_repair/modified.def

write_verilog /work/eco/F04_antenna_repair/modified.nl.v

write_verilog -include_pwr_gnd /work/eco/F04_antenna_repair/modified.pnl.v

puts "\nF04 antenna ECO completed."

exit
