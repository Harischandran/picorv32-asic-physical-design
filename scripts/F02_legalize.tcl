read_db /work/eco/F02_reset_repair/modified_unlegalized.odb

set block [ord::get_db_block]

# Record original instance locations
set locations [dict create]

foreach inst [$block getInsts] {
    dict set locations [$inst getName] [$inst getLocation]
}

puts "\n===== BEFORE LEGALIZATION ====="

set inst [$block findInst input34]

puts "Master: [[$inst getMaster] getName]"
puts "Location: [$inst getLocation]"
puts "Orientation: [$inst getOrient]"

puts "\n===== DETAILED PLACEMENT ====="

detailed_placement

puts "\n===== PLACEMENT CHECK ====="

check_placement -verbose

puts "\n===== MOVED INSTANCES ====="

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

set inst [$block findInst input34]

puts "\n===== FINAL RESET CELL ====="
puts "Master: [[$inst getMaster] getName]"
puts "Location: [$inst getLocation]"
puts "Orientation: [$inst getOrient]"

write_db /work/eco/F02_reset_repair/modified_legalized.odb

write_def /work/eco/F02_reset_repair/modified_legalized.def

write_verilog /work/eco/F02_reset_repair/modified.nl.v

puts "\nLegalization completed."
puts "Existing routing must still be revalidated."

exit
