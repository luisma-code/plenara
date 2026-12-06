#!/usr/bin/env python3
"""Administrator-only final cutover of already verified shared tool copies.

Run from this checkout with the external Python interpreter through sudo.
Refuse active consumers, changed files, or an unexpected mounted volume.
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import pwd
import re
import subprocess
from storage_paths import BASE, TOOLS, ROOT, RUNTIME, require_volume, require_external


def inventory(root):
    entries = {}
    for folder, dirs, files in os.walk(root, followlinks=False):
        for name in dirs + files:
            path = Path(folder) / name
            mode = path.lstat().st_mode
            key = str(path.relative_to(root))
            if path.is_symlink():
                entries[key] = ['link', os.readlink(path)]
            elif stat.S_ISDIR(mode):
                entries[key] = ['directory', stat.S_IMODE(mode)]
            elif stat.S_ISREG(mode):
                with path.open('rb') as src:
                    digest = hashlib.file_digest(src, 'sha256').hexdigest()
                entries[key] = ['file', path.stat().st_size, stat.S_IMODE(mode), digest]
            else:
                raise RuntimeError('Unsupported tool entry: ' + str(path))
    return entries


def main():
    require_volume()
    if os.geteuid() != 0:
        raise SystemExit('macOS administrator authentication is required to replace protected /Applications copies.')
    evidence = BASE / 'storage-migration/2026-12-05'
    for name, app in [('xcode', 'Xcode.app'), ('chrome', 'Google Chrome.app')]:
        source = Path('/Applications') / app
        destination = TOOLS / app
        require_external(destination)
        if source.is_symlink() and source.resolve() == destination:
            continue
        receipt = evidence / (name + '-copy.json')
        record = json.loads(receipt.read_text())
        if not record['copyVerified'] or not record['consumerVerified']:
            raise SystemExit('Complete the external consumer checks before cutover: ' + app)
        # Any reader may still depend on the bundle. Do not relocate a live app.
        opened = subprocess.run(['/usr/sbin/lsof', '-t', '+D', str(source)], capture_output=True, text=True, timeout=180)
        if opened.returncode not in (0, 1) or opened.stdout.strip():
            raise SystemExit('Close active consumers of ' + str(source) + ' before retrying; nothing moved.')
        expected = json.loads(Path(str(receipt) + '.manifest.json').read_text())
        if inventory(source) != expected or inventory(destination) != expected:
            raise SystemExit('Tool copy changed; nothing removed: ' + app)
        if name == 'chrome':
            # Finder metadata is forbidden by code signing (Apple QA1940).
            # Preserve it privately before removing only these two attributes.
            attributes = subprocess.check_output(['/usr/bin/xattr', '-lrs', str(destination)], text=True)
            rows = re.findall(r'^(.+): (com\.apple\.(?:FinderInfo|ResourceFork)):.*$', attributes, re.M)
            saved = [dict(path=path, key=key, hex=subprocess.check_output(
                ['/usr/bin/xattr', '-pxs', key, path], text=True).strip()) for path, key in rows]
            backup = evidence / 'chrome-original-finder-metadata.json'
            if saved and not backup.exists():
                with backup.open('x') as output:
                    os.chmod(backup, 0o600)
                    json.dump(saved, output)
            for path, key in rows:
                subprocess.run(['/usr/bin/xattr', '-ds', key, path], check=True)
        subprocess.run(['/usr/bin/codesign', '--verify', '--deep', '--strict', str(destination)], check=True)
        previous = source.with_name(source.name + '.internal-before-macext')
        if previous.exists():
            raise SystemExit('An earlier cutover requires inspection: ' + str(previous))
        source.rename(previous)
        try:
            source.symlink_to(destination, target_is_directory=True)
            if name == 'xcode':
                subprocess.run([str(source / 'Contents/Developer/usr/bin/xcodebuild'), '-version'], check=True)
            else:
                user = os.environ.get('SUDO_USER')
                if not user or user == 'root':
                    raise RuntimeError('Run with sudo from a normal administrator account so Chrome can be checked without running it as root.')
                subprocess.run(['/usr/bin/sudo', '-u', user, str(source / 'Contents/MacOS/Google Chrome'), '--version'], check=True)
        except BaseException:
            if source.is_symlink():
                source.unlink()
            previous.rename(source)
            raise
        assert source.resolve() == destination
        shutil.rmtree(previous)
        record.update(internalOriginalRetained=False, reclaimedAllocatedBytes=record['internalAllocatedBytes'])
        receipt.write_text(json.dumps(record, indent=2) + '\n')
        print('Moved protected tool:', app, flush=True)
    operator = pwd.getpwuid(ROOT.stat().st_uid).pw_name
    subprocess.run(['/usr/bin/sudo', '-u', operator, str(RUNTIME / 'python/bin/python3'), '-B',
                    str(ROOT / 'tool/storage_paths.py'), 'install-launcher'], cwd=ROOT, check=True)


if __name__ == '__main__':
    main()
