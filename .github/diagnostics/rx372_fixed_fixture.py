#!/usr/bin/env python3
"""Run the original fixed test commands and failure rules on public fixtures.
This does NOT execute the original private soundtrack-integrity precondition
or emit the original FIXED_CHECKS_PASS certification."""
import ast, argparse, json, sys, subprocess
from pathlib import Path
from datetime import datetime, timezone
from types import SimpleNamespace
root=Path("game").resolve()
engine=str(Path(sys.argv[1]).resolve())
report=Path("evidence/fixed-fixture").resolve()
report.mkdir(parents=True,exist_ok=False)
assert subprocess.check_output([engine,"--version"],text=True).startswith("4.7.2.stable.")
source=(root/"tools/check_foundation.py").read_text()
nodes=ast.parse(source).body
shutdown=next(x for x in nodes if isinstance(x,ast.FunctionDef) and x.name=="check_shutdown")
exec(compile(ast.Module(body=[shutdown],type_ignores=[]),"<exact-check-shutdown>","exec"))
commands=[]
args=SimpleNamespace(scope="all")
start=source.index("\ntests = []\n")+1
stop=source.index("\nif report:\n    (report / 'complete.json')",start)
# The original test-list construction, per-route positive witnesses,
# timeouts, shutdown test and fatal checks run without edits.
exec(compile(source[start:stop],"<original-fixed-test-body>","exec"))
(report/"complete-fixture.json").write_text(json.dumps({"scope":"public-fixture regression only","steps":len(commands),"status":"fixture-regression-passed","original_master_integrity":"blocked"},indent=2))
print("PUBLIC_FIXTURE_REGRESSION_PASS; NOT_ORIGINAL_FULL_CERTIFICATE")
