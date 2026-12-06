"""Extracted command used by require-storage.sh."""
from storage_paths import configure_storage
configure_storage()
from pathlib import Path
from storage_paths import BASE, ROOT, require_external
if Path.cwd().resolve() != ROOT:
    raise SystemExit('Use the MacExt Plenara checkout at ' + str(ROOT))
require_external(ROOT / '.git')
for name, leaf in [('.build', 'build'), ('.tmp', 'tmp')]:
    p = Path(name)
    if not p.is_symlink() or p.resolve() != BASE / leaf or not p.is_dir():
        raise SystemExit('Plenara requires its external ' + name + ' link')
