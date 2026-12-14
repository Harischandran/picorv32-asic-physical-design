puts "\n===== ECO COMMANDS ====="

foreach cmd {
    replace_cell
    insert_buffer
    repair_timing
    detailed_placement
    check_placement
    global_route
    detailed_route
    write_db
    write_def
    write_verilog
    check_antennas
} {
    puts "\n--- $cmd ---"

    if {[llength [info commands $cmd]]} {
        catch {help $cmd}
    } else {
        puts "Command unavailable"
    }
}

exit
