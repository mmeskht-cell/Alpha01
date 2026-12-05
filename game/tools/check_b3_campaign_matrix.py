#!/usr/bin/env python3
"""Replay real seven-day campaign commands across deterministic seeds."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess

from run_validation import FATAL, positive

GAME = Path(__file__).resolve().parents[1]
CATALOG = "b3_campaign_catalog_test"
REQUIRED = {f"CS{i:02d}" for i in range(1, 25)}
PHASES = ("visible", "offers", "bought", "sold")
LEGACY = {"HY05", "F3R01", "BAT02", "TL04", "EL06", "F3S01", "R001", "R003", "WAT02", "GE03"}


def run_witness(args, script, route, label, marker, key, seed=None, timeout=180):
    log = args.out / f"{label}.log"
    command = [str(args.godot), "--headless", "--path", str(GAME), "--script",
               f"res://tests/{script}.gd", "--", route]
    if seed is not None:
        command.append(str(seed))
    env = dict(os.environ, XDG_DATA_HOME=str(args.out / "data" / label),
               XDG_CONFIG_HOME=str(args.out / "config" / label))
    with log.open("w", encoding="utf-8") as output:
        result = subprocess.run(command, env=env, stdout=output, stderr=subprocess.STDOUT, timeout=timeout)
    contents = log.read_text(encoding="utf-8", errors="replace")
    witness = re.search(rf"^{key} (.+)$", contents, re.M)
    if result.returncode or not witness or not re.search(marker, contents, re.M) or FATAL.search(contents):
        raise SystemExit(f"Invalid or failed witness for {label}: {log}")
    return json.loads(witness[1])


def catalog_witness(args, route, label, key, seed=None, timeout=180):
    return run_witness(args, CATALOG, route, label, positive("B3_CAMPAIGN_CATALOG"), key, seed, timeout)


def week(args, route, label, key, seed, version=None):
    row = catalog_witness(args, route, f"{label}-{seed}", key, seed)
    if row["seed"] != seed or len(row["daily"]) != 7:
        raise SystemExit(f"Incomplete {route} week for seed {seed}")
    if version is not None and row.get("planner_version") != version:
        raise SystemExit(f"Unexpected {route} planner for seed {seed}")
    return row


def save(args, name, data):
    (args.out / f"{name}.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--first-seed", type=int, default=101)
    parser.add_argument("--max-seeds", type=int, default=64, choices=range(12, 129), metavar="12..128")
    args = parser.parse_args()
    args.godot = args.godot.resolve(strict=True)
    args.out = args.out.resolve()
    args.out.mkdir(parents=True, exist_ok=False)
    covered = {phase: set() for phase in PHASES}
    reports = []
    for seed in range(args.first_seed, args.first_seed + args.max_seeds):
        row = week(args, "week", "seed", "B3_CATALOG_WEEK_JSON", seed)
        reports.append(row)
        for phase in PHASES:
            covered[phase].update(row[phase])
        if len(reports) >= 12 and all(REQUIRED <= items for items in covered.values()):
            break
    missing = {phase: sorted(REQUIRED - items) for phase, items in covered.items()}
    save(args, "coverage", {"weeks": reports, "coverage": {p: sorted(items) for p, items in covered.items()},
                            "missing": missing})
    if any(missing.values()):
        raise SystemExit(f"Actual visit/trade coverage incomplete: {missing}")
    print(f"Full integrated catalog turnover across {len(reports)} real first weeks.")

    for route, key, version in (
        ("mixed", "B3_MIXED_WEEK_JSON", None),
        ("week_v2", "B3_CATALOG_WEEK_JSON", 2),
        ("mixed_v2", "B3_MIXED_WEEK_JSON", 2),
        ("mixed_v3", "B3_MIXED_WEEK_JSON", 3),
    ):
        label = "planner-v2" if route == "week_v2" else route.replace("_", "-")
        rows = [week(args, route, label, key, seed, version)
                for seed in range(args.first_seed, args.first_seed + 3)]
        if route == "mixed":
            mixed = rows
            witnessed = {side: {entry["item"] for row in rows for entry in row[side]} & LEGACY
                         for side in ("bought", "sold")}
            save(args, "mixed-coverage", {"weeks": mixed,
                 "legacy_witnessed": {side: sorted(ids) for side, ids in witnessed.items()},
                 "legacy_not_witnessed": {side: sorted(LEGACY - ids) for side, ids in witnessed.items()}})
        elif route == "week_v2":
            save(args, "planner-v2-comparison", {"v1": reports[:3], "v2": rows})
        elif route == "mixed_v2":
            mixed_v2 = rows
            save(args, "planner-mixed-comparison", {"v1": mixed, "v2": mixed_v2})
        else:
            save(args, "planner-retry-comparison", {"v1": mixed, "v2": mixed_v2, "v3": rows})
        print(f"{route}: {len(rows)} actual same-seed weeks recorded.")

    composite = run_witness(args, "scenarios/b3_f3_composite_lineage_test", "integrated_route",
                            "integrated-composite", positive("B3_F3_COMPOSITE_PART integrated_route"),
                            "B3_INTEGRATED_COMPOSITE_WITNESS", timeout=300)
    save(args, "integrated-composite", composite)
    print("Integrated campaign composite purchase, replacement, repair, resale and return witnessed.")
    save(args, "retry-witness", catalog_witness(args, "retry", "retry-witness", "B3_CATALOG_RETRY_JSON", timeout=300))
    print("v3 same-seed mixed comparison and actual retry settlement witnessed.")


if __name__ == "__main__":
    main()
