"""Extracted command used by precheck.sh."""
from storage_paths import configure_storage
configure_storage()
import tarfile, hashlib, json
from pathlib import Path
base=Path('archive/2026-10-16-reset')
manifest=json.loads((base/'manifest.json').read_text())
assert len(manifest)==926, 'Archive manifest must contain all 926 original tracked files'
with tarfile.open(base/'plenara-before-reset.tar.gz') as src:
    assert set(src.getnames())=={item['path'] for item in manifest}, 'Archive membership mismatch'
    for item in manifest:
        assert hashlib.sha256(src.extractfile(item['path']).read()).hexdigest()==item['sha256'], 'Archive bytes changed: '+item['path']
for retired in ['app','v0','planning','.agents','.codex','.github','WORK-CAPSULE.md']:
    assert not Path(retired).exists(), 'Retired project content active at root: '+retired
print('PASS: 926 archived files verified; old app, CI, and project guidance inert')
