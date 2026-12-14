read_db /work/eco/F02_reset_repair/original.odb

set block [ord::get_db_block]

puts "\n===== DESIGN ====="
puts "Block: [$block getName]"

set inst [$block findInst input34]

if {$inst == "NULL"} {
    error "input34 not found"
}

set master [$inst getMaster]

puts "\n===== RESET BUFFER ====="
puts "Instance: [$inst getName]"
puts "Master: [$master getName]"
puts "Location: [$inst getLocation]"
puts "Orientation: [$inst getOrient]"
puts "Placement: [$inst getPlacementStatus]"

puts "\n===== PIN CONNECTIONS ====="

foreach iterm [$inst getITerms] {
    set mterm [$iterm getMTerm]
    set net [$iterm getNet]

    if {$net != "NULL"} {
        puts "[$mterm getName] -> [$net getName]"
    } else {
        puts "[$mterm getName] -> UNCONNECTED"
    }
}

puts "\n===== AVAILABLE DELAY MASTERS ====="

set db [ord::get_db]

foreach lib [$db getLibs] {
    foreach master [$lib getMasters] {
        set name [$master getName]

        if {[string match "*dlygate*" $name]} {
            puts "$name width=[$master getWidth] height=[$master getHeight]"
        }
    }
}

puts "\nInspection complete."
exit
