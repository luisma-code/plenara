"""Extracted command used by test-native.sh."""
from storage_paths import configure_storage, BASE
configure_storage()
from pathlib import Path
import sys, os
root = Path(sys.argv[2]) / sys.argv[1] / 'data'
resolved = root.resolve()
base = BASE
profile = root.parent.resolve()
if base not in profile.parents:
    raise SystemExit('Plenara simulator profile must be on MacExt: ' + str(profile))
if not root.is_dir():
    raise SystemExit('Plenara simulator data is missing: ' + str(resolved))
if base not in resolved.parents:
    raise SystemExit('Plenara simulator data must be on MacExt; no internal-storage exception or fallback: ' + str(resolved))
