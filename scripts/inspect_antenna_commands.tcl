foreach cmd {
    repair_antennas
    check_antennas
    global_route
    detailed_route
    repair_design
    replace_cell
    read_guides
    write_guides
} {
    puts "\n===== $cmd ====="

    if {[llength [info commands $cmd]]} {
        catch {help $cmd}
    } else {
        puts "Unavailable"
    }
}

exit
