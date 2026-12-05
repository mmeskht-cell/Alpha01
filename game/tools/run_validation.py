#!/usr/bin/env python3
"""Run the current RX regression matrix and bind its evidence to the checkout."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from itertools import product
import json
import os
from pathlib import Path
import re
import shlex
import signal
import struct
import subprocess
import sys
import time

GAME = Path(__file__).resolve().parents[1]
REPO = GAME.parent
PROFILES = tuple(product(("720", "1080"), ("ko", "en")))
SHARDS = ("fixed", "domain", "campaign", "surface-main", "surface-lab",
          *(f"window-{height}-{locale}" for height, locale in PROFILES))
FOCUSED_SHARDS = ("fixed", "window-720-ko", "window-1080-en")
FATAL = re.compile(
    r"SCRIPT ERROR:|Parse Error:|SHADER ERROR:|Shader compilation failed|^ERROR:|^FAIL:"
    r"|ObjectDB instances were leaked|Leaked instance:|resources still in use at exit|Orphan StringName:",
    re.M,
)
LAB_SERVICE = "rx3_lab_service_terms rx3_lab_service_preview rx3_lab_service_completed"
LAB_CAPTURES = (
    "rx3_lab_title " + " ".join(f"rx3_lab_intro_{i}" for i in range(5))
    + " rx3_lab_counter rx3_lab_surface_pair rx3_lab_guide_estimate rx3_lab_counteroffer"
    + " rx3_lab_agreement rx3_lab_stock_preview rx3_lab_day_receipt " + LAB_SERVICE
)
WORK_CAPTURES = (
    "rx33_work_assembled rx33_work_collision rx33_work_detach_preview"
    " rx33_work_cancelled rx33_work_detached rx33_work_attach_preview rx33_work_refitted"
)
CORE_CAPTURES = {
    "main": "rx33_counter_pair rx33_counter_notes rx341_spoken_before_price rx33_counter_attached"
            " rx33_counter_reply rx33_counter_agreement",
    "lab": "rx33_counter_pair rx33_counter_notes rx33_counter_attached rx33_counter_reply"
           " rx33_counter_agreement " + LAB_SERVICE,
    "work": WORK_CAPTURES,
    "work-resale": WORK_CAPTURES + " rx34_work_cost rx34_work_resale_quote rx35_work_resale_close rx36_trade_notes",
    "documents": "rx33_pledge_due rx33_pledge_returned",
    "quick-main": "rx34_quick_desk rx34_quick_reply",
    "quick-lab": "rx34_quick_desk rx34_quick_reply",
    "speech-save": "rx341_spoken_restored",
    "window-main": "rx35_closed_window_guide",
    "window-lab": "rx35_closed_window_guide",
}
CORE = "b3_rx33_core_product_window"
CORE_MARKER = "B3_RX33_CORE_PRODUCT_WINDOW"
MATERIALS = {"metal", "plastic", "paper", "fabric", "glass"}


@dataclass(frozen=True)
class Case:
    name: str
    entry: str
    marker: str = ""
    args: tuple = ()
    timeout: int = 600
    window: bool = False
    verbose: bool = False
    receipt: str = ""
    require_tree: bool = False
    captures: tuple = ()
    minimum_png: int = 0
    dimensions: tuple = ()


def positive(marker):
    return rf"^{re.escape(marker)}: [1-9][0-9]* checks, 0 failures$"


def scene_pngs(names):
    return tuple(name + ".png" for name in names.split())


def rendered(name, script, marker, height, locale, *tail, captures="", timeout=600, **options):
    return Case(
        name, script, positive(marker), ("{out}", height, locale, "100", *tail), timeout,
        window=True, captures=scene_pngs(captures), **options,
    )


def window_cases(height, locale, focused):
    for mode, captures in CORE_CAPTURES.items():
        if focused and mode not in ("main", "work", "documents"):
            continue
        yield rendered("core-" + mode, CORE, CORE_MARKER, height, locale, mode, captures=captures)
    if focused:
        return
    for host in ("main", "lab"):
        captures = "rx32_surface_pair rx32_private_assessment rx32_stock_preview rx32_close_receipt"
        if host == "lab":
            captures += " " + LAB_SERVICE
        yield rendered("reading-" + host, "b3_rx32_product_reading_window",
                       "B3_RX32_PRODUCT_READING_WINDOW", height, locale, host, captures=captures, timeout=300)
    yield rendered("lab-product", "b3_rx3_lab_product_window", "B3_RX3_LAB_PRODUCT_WINDOW",
                   height, locale, captures=LAB_CAPTURES, timeout=300)
    if (height, locale) in (("720", "ko"), ("1080", "en")):
        yield rendered("lab-active-av", "b3_rx3_lab_product_window", "B3_RX3_LAB_PRODUCT_WINDOW",
                       height, locale, "active-av", captures=LAB_CAPTURES, timeout=300, verbose=True)
    profiles = (
        ("slots", "b3_stable_s2_window", "B3_STABLE_S2_WINDOW", "b3_stable_s2_window.json", ()),
        ("document-gaze", "b3_rx374_document_gaze_window", "B3_RX374_DOCUMENT_GAZE_WINDOW: verify", "rx374_witness.json", ("verify",)),
        ("guide", "b3_rx375_guide_foundation_window", "B3_RX375_GUIDE_FOUNDATION_WINDOW", "rx375_witness.json", ("verify",)),
    )
    for label, script, marker, receipt, mode in profiles:
        case = rendered(label, script, marker, height, locale, "{sha}", "{tree}", *mode,
                        receipt=receipt, require_tree=True)
        if label == "document-gaze":
            case = Case(case.name, case.entry, r"^B3_RX374_DOCUMENT_GAZE_WINDOW: verify [1-9][0-9]* checks, 0 failures$",
                        case.args, window=True, receipt=receipt, require_tree=True)
        yield case
    for motion in ("normal", "reduced"):
        yield rendered("profile-" + motion, "b3_stable_s3_profile_window", "B3_STABLE_S3_PROFILE",
                       height, locale, "{sha}", "{tree}", motion,
                       receipt="b3_stable_s3_profile.json", require_tree=True)
    for label, script, marker in (
        ("card-price", "b3_rx37_card_price_window", "B3_RX37_CARD_PRICE_WINDOW"),
        ("card-deck", "b3_rx371_deck_window", "B3_RX371_DECK_WINDOW"),
        ("card-dialogue", "b3_rx372_card_dialogue_window", "B3_RX372_CARD_DIALOGUE_WINDOW"),
        ("card-document", "b3_rx373_document_window", "B3_RX373_DOCUMENT_WINDOW"),
    ):
        identity = ("{sha}", "{tree}") if label == "card-document" else ("{sha}",)
        yield rendered(label, script, marker, height, locale, *identity, minimum_png=1)


def domain_cases():
    for name, script, marker, receipt, require_tree, timeout in (
        ("slots", "b3_stable_s2_slots_test", "B3_STABLE_S2_SLOTS", True, True, 600),
        ("campaign", "b3_stable_s2_campaign_test", "B3_STABLE_S2_CAMPAIGN", True, True, 1200),
        ("card-price", "b3_rx37_card_price_test", "B3_RX37_CARD_PRICE", True, False, 1200),
        ("card-deck", "b3_rx371_deck_authority_test", "B3_RX371_DECK_AUTHORITY", True, False, 1200),
        ("card-dialogue", "b3_rx372_card_dialogue_test", "B3_RX372_CARD_DIALOGUE", True, False, 1200),
        ("document", "b3_rx373_document_test", "B3_RX373_DOCUMENT", True, True, 1200),
        ("experiment", "b3_rx2_experiment_test", "B3_RX2_EXPERIMENT", False, False, 1200),
        ("art", "b3_rx31_art_contract", "B3_RX31_ART_CONTRACT", False, False, 180),
        ("pa-f1-references", "b3_pa_f1_reference_test", "B3_PA_F1_REFERENCE", False, False, 180),
        ("42day-cross-system", "scenarios/alpha_cross_system_42day_test", "ALPHA_CROSS_SYSTEM_42DAY", False, False, 180),
        ("42day-traffic", "scenarios/alpha42_traffic_capacity_test", "ALPHA42_TRAFFIC_CAPACITY", False, False, 120),
    ):
        args = ("{out}/report.json", "{sha}") if receipt else ()
        if require_tree:
            args += ("{tree}",)
        yield Case(name, script, positive(marker), args, timeout,
                   receipt="report.json" if receipt else "", require_tree=require_tree)
    yield Case("disclosure", "scenarios/alpha_b3_direct_disclosure_test",
               r"^ALPHA_B3_DIRECT_DISCLOSURE_CHECKS=[1-9][0-9]* failures=0$")
    yield Case("choice", "b3_rx36_choice_witness", args=("{out}/choice.json", "{sha}"),
               timeout=1200, receipt="choice.json")
    yield Case("turnover", "check_b3_campaign_matrix.py", r"^Full integrated catalog turnover across [1-9][0-9]* real first weeks\.$",
               ("--godot", "{engine}", "--out", "{out}/matrix"), 5400, receipt="matrix/coverage.json")
    for host, seed in product(("main", "lab"), (101, 104, 105, 108, 112)):
        yield Case(f"week-{host}-{seed}", "b3_rx33_week_projection", r"^RX33_WEEK_DAY 7 ",
                   ("{out}/week.json", "{sha}", host, str(seed)), 300, receipt="week.json")


def campaign_cases():
    for height, route in product(("720", "1080"), ("menu", "food", "essentials", "hardware", "sealed")):
        screenshot = "campaign_continued" if route == "menu" else "campaign_resold_*"
        yield Case(f"{route}-{height}", "b3_campaign_product_window", positive("B3_CAMPAIGN_PRODUCT_WINDOW"),
                   ("{out}", height, route), 300, window=True, captures=(f"{screenshot}_{height}.png",))
    yield Case("guide-capture", "b3_rx375_guide_foundation_window",
               r"^B3_RX374_DOCUMENT_GAZE_WINDOW: capture [1-9][0-9]* checks, 0 failures$",
               ("{out}", "720", "ko", "100", "{sha}", "{tree}", "capture"), 180,
               window=True, receipt="rx374_witness.json", require_tree=True, minimum_png=18, dimensions=(1280, 720))


def surface_cases(host, coverage):
    observed = json.loads(coverage.read_text())[host]["actual_observed"]
    if {key.split("/")[0] for key in observed} != MATERIALS:
        raise ValueError(f"Missing material families for {host}")
    for key in sorted(observed):
        family, grade = key.split("/")
        stem = f"rx33_sample-{host}_{family}_g{grade}"
        yield Case(key.replace("/", "-"), CORE, positive(CORE_MARKER),
                   ("{out}", "1080", "en", "100", f"sample-{host}", str(coverage), family, grade, "{sha}"),
                   120, window=True, receipt=stem + ".json",
                   captures=(*(f"{stem}_v{i}.png" for i in range(4)), "rx33_blind_*.png"))


def git(*args):
    return subprocess.check_output(["git", "-C", str(REPO), *args], text=True, timeout=30).strip()


def write_json(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate_receipt(case, folder, identity):
    if not case.receipt:
        return
    data = json.loads((folder / case.receipt).read_text())
    if case.receipt == "fixed/complete.json":
        require(data.get("status") == "passed" and data.get("steps", 0) > 0, "missing fixed completion")
    elif case.receipt == "matrix/coverage.json":
        require(len(data["weeks"]) >= 12 and not any(data["missing"].values()), "incomplete catalog turnover")
    elif case.receipt == "week.json":
        require(data["sha"] == identity["checkout"] and data["host"] == case.args[-2]
                and data["seed"] == int(case.args[-1]) and [row["day"] for row in data["days"]] == list(range(1, 8)),
                "incomplete or unrelated week")
    elif case.receipt == "coverage.json":
        require(case.args[-1] in data, "missing requested surface host")
    elif case.receipt.startswith("rx33_sample-"):
        require(data.get("sha", data.get("checkout")) == identity["checkout"], "unrelated surface sample")
    else:
        require(data["checkout"] == identity["checkout"], "unrelated checkout receipt")
        if case.require_tree:
            require(data["game_tree"] == identity["game_tree"], "unrelated game tree receipt")
        if case.receipt == "choice.json":
            require(all(isinstance(data.get(key), dict) and data[key] for key in
                        ("ordinary", "work", "pledge", "repair_order", "commission")), "missing choice comparison")
        else:
            require(data["checks"] > 0 and data["failures"] == 0, "receipt has no passing checks")


def validate_captures(case, folder):
    pngs = sorted(path for path in folder.glob("*.png") if path.is_file())
    require(len(pngs) >= case.minimum_png, "too few rendered PNGs")
    for pattern in case.captures:
        require(any(path.match(pattern) for path in pngs), f"missing screenshot {pattern}")
    for path in pngs:
        with path.open("rb") as stream:
            header = stream.read(24)
        require(len(header) == 24 and header.startswith(b"\x89PNG\r\n\x1a\n") and path.stat().st_size > 64,
                f"invalid image {path.name}")
        if case.dimensions:
            require(struct.unpack(">II", header[16:24]) == case.dimensions, f"wrong dimensions: {path.name}")


def execute(command, env, output, timeout):
    # A rendered probe wraps both Xvfb and Godot. Stop the whole group if
    # the bounded test expires, including a subprocess managed by a runner.
    with subprocess.Popen(command, env=env, stdout=output, stderr=subprocess.STDOUT,
                          start_new_session=True) as process:
        try:
            return process.wait(timeout=timeout)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            process.wait()
            raise


def run_case(case, context, directory):
    folder = directory / case.name
    folder.mkdir(parents=True)
    values = dict(out=str(folder), sha=context["checkout"], tree=context["game_tree"], engine=context["engine"])
    args = [item.format(**values) for item in case.args]
    if case.entry.endswith(".py"):
        command = [sys.executable, str(GAME / "tools" / case.entry), *args]
    else:
        command = [context["engine"], "--path", str(GAME)]
        command += ["--audio-driver", "Dummy"] if case.window else ["--headless"]
        if case.verbose:
            command.append("--verbose")
        command += ["--script", f"res://tests/{case.entry}.gd"]
        if args:
            command += ["--", *args]
        if case.window:
            command = context["window_launcher"] + command
    env = dict(os.environ, XDG_DATA_HOME=str(folder / "data"), XDG_CONFIG_HOME=str(folder / "config"),
               XDG_CACHE_HOME=str(folder / "cache"), LIBGL_ALWAYS_SOFTWARE="1")
    start = time.monotonic()
    log = folder / "run.log"
    record = {"checkout": values["sha"], "game_tree": values["tree"], "case": case.name, "command": command}
    try:
        with log.open("w", encoding="utf-8") as output:
            code = execute(command, env, output, case.timeout)
        record["exit_code"] = code
        contents = log.read_text(encoding="utf-8", errors="replace")
        fatal = FATAL.search(contents)
        require(code == 0, f"command exited {code}")
        require(not fatal, f"fatal output: {fatal[0] if fatal else ''}")
        require(not case.marker or re.search(case.marker, contents, re.M), "missing positive witness")
        validate_receipt(case, folder, context)
        validate_captures(case, folder)
        record["status"] = "passed"
    except (OSError, ValueError, KeyError, TypeError, subprocess.TimeoutExpired) as exc:
        record.update(status="failed", error=str(exc))
    record["seconds"] = round(time.monotonic() - start, 3)
    write_json(folder / "result.json", record)
    print(f"{record['status'].upper()} {directory.name}/{case.name} {record['seconds']}s"
          + (" " + record["error"] if "error" in record else ""), flush=True)
    return record


def prepare(context, directory):
    directory.mkdir()
    env = dict(os.environ, XDG_DATA_HOME=str(directory / "data"), XDG_CONFIG_HOME=str(directory / "config"))
    commands = {
        "scope": [sys.executable, str(GAME / "tools/select_ci_scope.py"), "--self-test"],
        "assets": [sys.executable, str(GAME / "tools/prepare_runtime_assets.py")],
        "locale": [sys.executable, str(GAME / "tools/localization.py")],
        "import": [context["engine"], "--headless", "--editor", "--path", str(GAME), "--import", "--quit"],
    }
    for name, command in commands.items():
        log = directory / f"{name}.log"
        with log.open("w", encoding="utf-8") as output:
            code = execute(command, env, output, 240)
        require(code == 0 and not FATAL.search(log.read_text(errors="replace")), f"setup failed: {log}")
    require(not git("status", "--porcelain", "--untracked-files=no", "--", "game"), "game changed during import")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--list-shards", choices=("focused", "full"))
    parser.add_argument("--godot", type=Path)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--scope", choices=("focused", "full"), default="full")
    parser.add_argument("--shard", choices=SHARDS, action="append")
    parser.add_argument("--jobs", type=int, default=1)
    parser.add_argument("--window-launcher", default="xvfb-run -a -s '-screen 0 1920x1080x24'")
    parser.add_argument("--case", type=str, action="append", help="Run selected case names for diagnostics")
    args = parser.parse_args()
    focused = args.scope == "focused"
    if args.list_shards:
        print(json.dumps(FOCUSED_SHARDS if args.list_shards == "focused" else SHARDS))
        return 0
    if args.godot is None or args.out is None:
        parser.error("--godot and --out are required unless listing shards")
    allowed_shards = FOCUSED_SHARDS if focused else SHARDS
    shards = args.shard or allowed_shards
    if args.jobs < 1 or len(set(shards)) != len(shards) or not set(shards) <= set(allowed_shards):
        parser.error("invalid job count or shard selection for this scope")
    require(not git("status", "--porcelain", "--untracked-files=no", "--", "game", ".github/workflows"),
            "commit candidate game and workflow changes before validation")
    engine = str(args.godot.resolve(strict=True))
    version = subprocess.check_output([engine, "--version"], text=True, timeout=15).strip()
    require(version.startswith("4.7.2.stable."), f"Wrong engine: {version}")
    context = dict(checkout=git("rev-parse", "HEAD"), game_tree=git("rev-parse", "HEAD:game"),
                   engine=engine, version=version, window_launcher=shlex.split(args.window_launcher))
    directory = args.out.resolve()
    directory.mkdir(parents=True, exist_ok=False)
    write_json(directory / "identity.json", dict(context, scope=args.scope, shards=shards, selected_cases=args.case))
    prepare(context, directory / "setup")
    pending = []
    results = []
    for shard in shards:
        group = directory / shard
        if shard == "fixed":
            scope = "gate1" if focused else "all"
            cases = [Case("foundation", "check_foundation.py", rf"^FIXED_CHECKS_PASS scope={scope}$",
                          ("--godot", "{engine}", "--scope", scope, "--prepared", "--report-dir", "{out}/fixed"),
                          5400, receipt="fixed/complete.json")]
        elif shard == "domain":
            cases = domain_cases()
        elif shard == "campaign":
            cases = campaign_cases()
        elif shard.startswith("surface-"):
            host = shard.removeprefix("surface-")
            if args.case and not any(name == "coverage" or re.fullmatch(r"[a-z]+-\d+", name) for name in args.case):
                continue
            case = Case("coverage", "b3_rx33_surface_witness", r"^RX33_SURFACE_COVERAGE " + host + " ",
                        ("{out}/coverage.json", host), 2400, receipt="coverage.json")
            result = run_case(case, context, group)
            results.append(result)
            if result["status"] != "passed":
                continue
            cases = surface_cases(host, group / "coverage/coverage.json")
        else:
            _, height, locale = shard.split("-")
            cases = window_cases(height, locale, focused)
        pending.extend((case, group) for case in cases if not args.case or case.name in args.case)
    require(pending or results, "no candidate cases selected")
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results.extend(pool.map(lambda job: run_case(job[0], context, job[1]), pending))
    require(git("rev-parse", "HEAD") == context["checkout"] and not git("status", "--porcelain", "--untracked-files=no", "--", "game"),
            "candidate changed during validation")
    failed = [result for result in results if result["status"] != "passed"]
    write_json(directory / "summary.json", {"scope": args.scope, "checkout": context["checkout"],
               "game_tree": context["game_tree"], "passed": len(results) - len(failed), "failed": failed})
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
