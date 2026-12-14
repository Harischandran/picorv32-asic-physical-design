from pathlib import Path
import json
import csv
import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[1]
REPORTS = ROOT / "reports"
OUTPUT = ROOT / "docs" / "figures"

OUTPUT.mkdir(parents=True, exist_ok=True)

# --------------------------------------------------
# Load experiment data
# --------------------------------------------------

data = {}

for path in sorted(REPORTS.glob("*metrics.json")):
    name = path.stem.replace("_metrics", "")
    data[name] = json.loads(path.read_text())

print(f"Loaded {len(data)} experiment reports.")

frequencies = {
    "baseline_25MHz": 25,
    "A01": 25, "A02": 25, "A03": 25,
    "A04": 25, "A05": 25, "A06": 25,
    "B01": 25,
    "C01": 25, "C02": 25, "C03": 25,
    "D01": 50, "D02": 60,
    "E01": 50, "E02": 60,
    "F01": 60, "F02": 60,
    "F03": 60, "F04": 60
}

# Metric aliases

metrics = {
    "setup_slack_ns": "timing__setup__ws",
    "hold_slack_ns": "timing__hold__ws",
    "setup_tns_ns": "timing__setup__tns",
    "hold_tns_ns": "timing__hold__tns",
    "r2r_setup_slack_ns": "timing__setup_r2r__ws",
    "r2r_hold_slack_ns": "timing__hold_r2r__ws",
    "setup_violations": "timing__setup_vio__count",
    "hold_violations": "timing__hold_vio__count",
    "instance_count": "design__instance__count",
    "cell_area_um2": "design__instance__area",
    "sequential_cells":
        "design__instance__count__class:sequential_cell",
    "power_W": "power__total",
    "antenna_pins": "antenna__violating__pins",
    "antenna_nets": "antenna__violating__nets",
    "antenna_cells":
        "design__instance__count__class:antenna_cell",
    "slew_violations": "design__max_slew_violation__count",
    "fanout_violations": "design__max_fanout_violation__count",
    "cap_violations": "design__max_cap_violation__count",
    "wirelength_um": "route__wirelength",
    "vias": "route__vias",
    "magic_drc": "magic__drc_error__count",
    "klayout_drc": "klayout__drc_error__count",
    "lvs_errors": "design__lvs_error__count"
}

def value(run, metric):
    return float(data[run][metrics[metric]])

# --------------------------------------------------
# Export complete experiment summary
# --------------------------------------------------

csv_path = REPORTS / "experiment_summary.csv"

fields = [
    "experiment",
    "frequency_MHz",
    *metrics.keys(),
    "power_mW"
]

with csv_path.open("w", newline="") as file:

    writer = csv.DictWriter(file, fieldnames=fields)
    writer.writeheader()

    for run in data:

        row = {
            "experiment": run,
            "frequency_MHz": frequencies.get(run, "")
        }

        for label, key in metrics.items():
            row[label] = data[run].get(key, "")

        power = data[run].get("power__total")

        row["power_mW"] = (
            float(power) * 1000
            if power is not None else ""
        )

        writer.writerow(row)

print("Created:", csv_path)

# --------------------------------------------------
# Plotting configuration
# --------------------------------------------------

BLUE = "#2563EB"
GREEN = "#15803D"
RED = "#DC2626"
ORANGE = "#D97706"
PURPLE = "#7C3AED"
GRAY = "#64748B"

plt.rcParams.update({
    "font.family": "DejaVu Sans",
    "font.size": 11,
    "axes.titlesize": 12,
    "axes.labelsize": 11,
    "figure.titlesize": 15,
    "axes.spines.top": False,
    "axes.spines.right": False,
    "axes.axisbelow": True,
    "figure.facecolor": "white",
    "savefig.facecolor": "white",
    "svg.fonttype": "none"
})

def save(fig, name):

    for extension in ["png", "svg"]:

        path = OUTPUT / f"{name}.{extension}"

        fig.savefig(
            path,
            dpi=300,
            bbox_inches="tight",
            pad_inches=0.25
        )

        print("Saved:", path)

    plt.close(fig)


def bars(ax, labels, values, title, ylabel,
         colors=None, fmt="%.2f"):

    if colors is None:
        colors = [BLUE] * len(labels)

    containers = ax.bar(
        labels, values,
        color=colors,
        width=0.60
    )

    ax.bar_label(
        containers,
        fmt=fmt,
        padding=4,
        fontsize=9
    )

    ax.set_title(title, fontweight="bold")
    ax.set_ylabel(ylabel)
    ax.grid(axis="y", alpha=0.20)
    ax.margins(y=0.23)

    if min(values) < 0:
        ax.axhline(0, color="black", linewidth=0.9)


# --------------------------------------------------
# Figure 1: Frequency versus estimated power
# --------------------------------------------------

fig, ax = plt.subplots(figsize=(8, 5))

for runs, label, color in [
    (["D01", "D02"], "64-bit counters", BLUE),
    (["E01", "E02"], "32-bit counters", ORANGE)
]:

    x = [frequencies[r] for r in runs]

    y = [
        value(r, "power_W") * 1000
        for r in runs
    ]

    ax.plot(
        x, y,
        marker="o",
        linewidth=2,
        markersize=7,
        color=color,
        label=label
    )

    for f, p in zip(x, y):
        ax.annotate(
            f"{p:.2f}",
            (f, p),
            xytext=(0, 10),
            textcoords="offset points",
            ha="center",
            color=color
        )

ax.set_title(
    "Clock Frequency vs Estimated Power",
    fontweight="bold"
)

ax.set_xlabel("Target clock frequency (MHz)")
ax.set_ylabel("Estimated total power (mW)")
ax.set_xticks([50, 60])
ax.margins(x=0.15, y=0.22)
ax.legend()
ax.grid(alpha=0.20)

save(fig, "01_frequency_vs_power")

# --------------------------------------------------
# Figure 2: Timing progression through manual ECOs
# --------------------------------------------------

runs = ["F01", "F02", "F03", "F04"]

fig, axes = plt.subplots(
    1, 2, figsize=(11, 5),
    layout="constrained"
)

fig.suptitle(
    "Post-Route Timing Progression at 60 MHz",
    fontweight="bold"
)

bars(
    axes[0],
    runs,
    [value(r, "setup_slack_ns") for r in runs],
    "Setup worst slack",
    "Slack (ns)",
    [GRAY, BLUE, GREEN, PURPLE],
    "%.3f"
)

hold = [value(r, "hold_slack_ns") for r in runs]

bars(
    axes[1],
    runs,
    hold,
    "Hold worst slack",
    "Slack (ns)",
    [RED if x < 0 else GREEN for x in hold],
    "%.3f"
)

save(fig, "02_timing_progression")

# --------------------------------------------------
# Figure 3: Antenna repair experiments
# --------------------------------------------------

runs = [
    "baseline_25MHz",
    "A01", "A02", "A03",
    "A04", "A05", "A06"
]

labels = [
    "Baseline", "A01", "A02",
    "A03", "A04", "A05", "A06"
]

antenna = [value(r, "antenna_pins") for r in runs]

area = [
    value(r, "cell_area_um2") / 1e6
    for r in runs
]

fig, axes = plt.subplots(
    2, 1, figsize=(10, 8),
    layout="constrained"
)

fig.suptitle(
    "Antenna Repair and Area Trade-offs at 25 MHz",
    fontweight="bold"
)

bars(
    axes[0],
    labels,
    antenna,
    "Remaining antenna pin violations",
    "Violating pins",
    [GREEN if x == 0 else RED for x in antenna],
    "%.0f"
)

bars(
    axes[1],
    labels,
    area,
    "Reported standard-cell area",
    "Area (mm²)",
    [GRAY, BLUE, BLUE, GREEN, BLUE, BLUE, BLUE],
    "%.4f"
)

save(fig, "03_antenna_tradeoffs")

# --------------------------------------------------
# Figure 4: Microarchitectural counter optimization
# --------------------------------------------------

runs = ["D02", "E02"]
labels = ["64-bit", "32-bit"]

fig, axes = plt.subplots(
    2, 2, figsize=(11, 8),
    layout="constrained"
)

fig.suptitle(
    "Performance Counter Width Optimization at 60 MHz",
    fontweight="bold"
)

bars(
    axes[0, 0],
    labels,
    [value(r, "r2r_setup_slack_ns") for r in runs],
    "Register-to-register setup slack",
    "Slack (ns)",
    [RED, GREEN],
    "%.3f"
)

bars(
    axes[0, 1],
    labels,
    [value(r, "sequential_cells") for r in runs],
    "Sequential standard cells",
    "Cell count",
    [GRAY, BLUE],
    "%.0f"
)

bars(
    axes[1, 0],
    labels,
    [value(r, "cell_area_um2") / 1e6 for r in runs],
    "Reported standard-cell area",
    "Area (mm²)",
    [GRAY, BLUE],
    "%.4f"
)

bars(
    axes[1, 1],
    labels,
    [value(r, "power_W") * 1000 for r in runs],
    "Estimated total power",
    "Power (mW)",
    [GRAY, ORANGE],
    "%.2f"
)

save(fig, "04_counter_width_optimization")

# --------------------------------------------------
# Figure 5: Manual reset timing ECO
# --------------------------------------------------

runs = ["F01", "F02"]
labels = ["Before ECO", "After ECO"]

fig, axes = plt.subplots(
    1, 2, figsize=(10, 5),
    layout="constrained"
)

fig.suptitle(
    "Manual Reset-Path Hold Timing Repair",
    fontweight="bold"
)

bars(
    axes[0],
    labels,
    [value(r, "hold_slack_ns") * 1000 for r in runs],
    "Worst hold slack",
    "Slack (ps)",
    [RED, GREEN],
    "%.1f"
)

bars(
    axes[1],
    labels,
    [value(r, "hold_violations") for r in runs],
    "Hold timing violations",
    "Violations",
    [RED, GREEN],
    "%.0f"
)

save(fig, "05_reset_hold_eco")

# --------------------------------------------------
# Figure 6: Manual driver upsizing
# --------------------------------------------------

runs = ["F02", "F03"]
labels = ["Before upsizing", "After upsizing"]

fig, axes = plt.subplots(
    2, 2, figsize=(11, 8),
    layout="constrained"
)

fig.suptitle(
    "Electrical Design-Rule Optimization at 60 MHz",
    fontweight="bold"
)

for ax, metric, title, ylabel, fmt in [

    (axes[0, 0],
     "slew_violations",
     "Maximum slew violations",
     "Violations", "%.0f"),

    (axes[0, 1],
     "cap_violations",
     "Maximum capacitance violations",
     "Violations", "%.0f"),

    (axes[1, 0],
     "fanout_violations",
     "Maximum fanout violations",
     "Violations", "%.0f"),

    (axes[1, 1],
     "setup_slack_ns",
     "Setup worst slack",
     "Slack (ns)", "%.3f")

]:

    bars(
        ax,
        labels,
        [value(r, metric) for r in runs],
        title,
        ylabel,
        [GRAY, BLUE],
        fmt
    )

save(fig, "06_driver_upsizing_eco")

print("\nPPA report generation completed.")
