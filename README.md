# PicoRV32 physical design on SKY130A

A standalone RTL-to-GDSII study of [PicoRV32](https://github.com/YosysHQ/picorv32) by Harish Arumugam Ravichandran. The project compares 19 implementations and investigates which timing failures require an architecture change, a more realistic interface model, or a physical edit.

**Key result:** at a 60 MHz target, all 58 reported F01 hold failures started at reset. Replacing one buffer with a delay cell and rerouting removed them. Five subsequent driver substitutions improved slew and capacitance counts without reopening timing.

[Technical report](docs/PicoRV32_SKY130_Report.pdf) · [19-run comparison](reports/experiment_summary.csv) · [ECO audit](reports/G03_structural_eco_audit.log)

![Routed F03 core in KLayout](docs/images/full_layout.png)

## Selected implementation: F03

| Post-route metric | Result |
|---|---:|
| Target period | 16.667 ns |
| Worst setup / hold slack across 9 scenarios | +4.732 ns / +111.495 ps |
| Setup / hold TNS | 0 / 0 ns |
| Cell / core / die area | 0.1290 / 0.2165 / 0.2322 mm² |
| Estimated total power | 18.398 mW |
| Functional instances in structural audit | 9,254 |
| Routed wire length / vias | 406,096 µm / 85,538 |
| Magic DRC / KLayout DRC / Netgen LVS errors | 0 / 0 / 0 |

**Not signoff-clean.** [F03 metrics](reports/F03_metrics.json) still report 2 antenna pins, 296 slew, 745 fanout and 2 capacitance violations. Power is estimated, not measured. The [integration constraints](constraints/picorv32_integration_60MHz.sdc) assume 1–4 ns input delays, −0.3–2 ns output delays and 0.25 ns uncertainty. No physical memory or pad ring is included. The testbench supplies memory.

## Engineering decisions

- **A01–A06: antenna protection.** Heuristic insertion in A03 reduced 24 baseline violating pins to zero at a 15.5% increase in reported cell area. [Area trade-off](docs/figures/03_antenna_tradeoffs.png)
- **B01–C03: automated repair.** Adding 367 hold buffers in C03 improved the worst deficit by only 1.1 ps. The failing input path needed closer inspection.
- **D02 vs E02: counter width.** At 60 MHz, setting `ENABLE_COUNTERS64=0` improved register-to-register setup from −0.128 to +4.627 ns. Overall setup still failed, estimated power increased 13%, and high-half counter reads trapped. [Counter comparison](docs/figures/04_counter_width_optimization.png) · [Power estimates](docs/figures/01_frequency_vs_power.png)
- **F01: interface model.** The previous 8 ns input and 8 ns output assumptions left 0.417 ns for a direct input-to-output path. The new hypothetical budget is a separate scenario, not a measured logic improvement.
- **F02: reset ECO.** Replaced `input34` from `clkbuf_1` to `dlygate4sd2_1`. The worst hold slack improved by 270 ps. [Tcl](scripts/F02_preroute_eco.tcl)
- **F03: driver sizing.** Upsized one NOR4 and four NOR2 cells. Slew violations fell from 314 to 296 and capacitance violations from four to two. [Tcl](scripts/F03_upsize_drivers.tcl) · [Results](docs/figures/06_driver_upsizing_eco.png)
- **F04: targeted diodes.** Two original nets cleared but two different nets failed after rerouting. F03 had fewer slew violations and slightly better slack, so it remains the reference. [Timing comparison](docs/figures/02_timing_progression.png)

![Hold slack and violation counts before and after the reset ECO](docs/figures/05_reset_hold_eco.png)

[Routing detail](docs/images/routing_final.png) · [Upper metal and supply stripes](docs/images/power_grid.png) · [Cell rows](docs/images/standard_cells.png)

## Verification

| Evidence | Observed outcome |
|---|---|
| [RTL counters](reports/G01_counter_verification.log) | Four cases passed: two widths × two high-half CSRs |
| [Gate-level arithmetic](reports/G02_arithmetic_gls.log) | ADD 30, LOAD 30, SUB 10 in 51 cycles |
| [Gate-level counters](reports/G02_counters_gls.log) | Both tests matched the 32-bit RTL markers and trapped at 70 cycles |
| [Structural comparison](reports/G03_structural_eco_audit.log) | Six expected master changes; no changed functional pin connections |

The 64-bit tests reached EBREAK at 88 cycles. The 32-bit runs stopped earlier because of unsupported reads, not faster execution. Directed zero-delay simulations and a structural comparison do not prove formal equivalence, timing simulation coverage or full ISA compliance.

## Reproduce the RTL checks

Run from the repository root with Bash, Icarus Verilog and vvp installed.

```bash
(
  set -e
  mkdir -p results
  iverilog -g2012 -s tb_picorv32 -o results/basic.sim rtl/picorv32.v testbench/tb_picorv32.v
  vvp results/basic.sim
  for width in 1 0; do
    for csr in 3200 3202; do
      iverilog -g2012 -s tb_counters -Ptb_counters.COUNTERS64=$width \
        -Ptb_counters.HIGH_CSR=$csr -o results/counters.sim \
        rtl/picorv32.v testbench/tb_counters.v
      vvp results/counters.sim
    done
  done
)
```

## Regenerate plots and CSV

The script reads the 19 metrics JSON files and rewrites the summary CSV and six PNG/SVG pairs. Frequency labels are mapped from experiment IDs in the script.

```bash
python3 -m venv .venv-plot
.venv-plot/bin/python -m pip install matplotlib
.venv-plot/bin/python scripts/generate_ppa_report.py
```

## Physical implementation dependencies

OpenLane 2.3.10 (Docker), SKY130A, sky130_fd_sc_hd, Yosys, OpenROAD, Magic, KLayout and Netgen. The original implementation ran under Ubuntu 24.04 on WSL2. Start the integration baseline in a fresh run:

```bash
openlane --dockerized --pdk sky130A --scl sky130_fd_sc_hd \
  --run-tag F01_rebuild config_F01.json
```

F01 has expected hold failures. **Running config_F03.json alone cannot replay the ECOs.** The manual flow starts from F01's pre-detailed-route database, applies F02, regenerates global routing, then applies F03 to that checkpoint and repeats routing, extraction and checks. The Tcl scripts assume specific instance names and /work and /pdk mounts. Verify these against any new synthesis run. The report archive does not include the ODB checkpoints, generated initial states or final netlist required for exact replay and gate-level simulation.

## Attribution

The CPU is the upstream PicoRV32 design by Claire Xenia Wolf. Retain the copyright and permission notice in [the RTL](rtl/picorv32.v). Project contributions are configuration experiments, constraints, physical implementation, ECO scripts, directed verification and analysis.
