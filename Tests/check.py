"""Read-only checks for the controller addon. Requires Python and lupa.lua51."""
import argparse
import os
from pathlib import Path
import subprocess
import sys

tests = Path(__file__).resolve().parent
source = tests.parent / "AdamController"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--installed", type=Path, help="Compare and test this installed addon directory")
args = parser.parse_args()
addon = args.installed.resolve() if args.installed else source

if args.installed:
    manifest = source / "AdamController.toc"
    modules = [s.strip() for s in manifest.read_text(encoding="utf-8-sig").splitlines()
               if s.strip().endswith(".lua")]
    for name in [manifest.name, *modules]:
        if not (addon/name).is_file() or (addon/name).read_bytes() != (source/name).read_bytes():
            raise SystemExit(f"Installed file missing or different: {addon/name}")
    print(f"PASS: Installed manifest and {len(modules)} Lua modules match source.", flush=True)

env = dict(os.environ, ADAM_ADDON_ROOT=str(addon))

for script in ("test_layout.py", "test_advisor.py"):
    subprocess.run([sys.executable, str(tests/script)], check=True, env=env)
