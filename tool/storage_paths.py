"""MacExt storage boundary shared by Plenara's command-line tools."""
import json
import os
from pathlib import Path
import plistlib
import shlex
import subprocess
import sys
import tempfile

VOLUME = Path('/Volumes/MacExt')
VOLUME_UUID = '2B4972AC-6571-4862-9042-46B7AB6006A2'
DATA = VOLUME / 'DeveloperData'
BASE = DATA / 'projects/plenara'
ROOT = BASE / 'workspace/plenara'
TOOLS = DATA / 'shared/tools'
RUNTIME = TOOLS / 'codex-runtimes/codex-primary-runtime/dependencies'
AUTH_KEY = DATA / 'credentials/appstoreconnect/private_keys/AuthKey_AQMT4FFHKW.p8'
LAUNCHER = Path.home() / 'Documents/code/plenara.sh'
SHARED_DATA_LINKS = [
    '.cache/codex-runtimes', '.appstoreconnect',
    'Library/Caches/com.apple.dt.Xcode', 'Library/Caches/com.apple.dt.xcodebuild',
    'Library/Caches/swift-frontend', 'Library/Caches/org.swift.swiftpm',
    'Library/Caches/ms-playwright', 'Library/Developer/CoreSimulator/Caches',
    'Library/Caches/com.apple.python', 'Library/Caches/Homebrew', 'Library/Logs/Homebrew',
    'Library/Logs/CoreSimulator', 'Library/Developer/Xcode/DerivedData',
    'Library/Developer/Xcode/iOS DeviceSupport',
]


class StorageError(RuntimeError):
    pass


def require_volume(path=VOLUME):
    try:
        result = subprocess.run(['/usr/sbin/diskutil', 'info', '-plist', str(path)], capture_output=True, timeout=30)
    except (OSError, subprocess.TimeoutExpired) as error:
        raise StorageError('Cannot verify MacExt; no internal fallback is allowed.') from error
    try:
        info = plistlib.loads(result.stdout) if result.returncode == 0 else {}
    except plistlib.InvalidFileException:
        info = {}
    if info.get('VolumeUUID') != VOLUME_UUID:
        raise StorageError('Plenara requires the mounted MacExt drive with UUID ' + VOLUME_UUID + '; no internal fallback is allowed.')


def require_external(path):
    resolved = Path(path).resolve()
    if DATA not in resolved.parents:
        raise StorageError('Plenara data must resolve under MacExt: ' + str(path))
    return resolved


def configure_storage():
    require_volume()
    require_external(Path.cwd())
    require_external(Path(__file__))
    for name in SHARED_DATA_LINKS:
        require_external(Path.home() / name)
    values = {
        'TMPDIR': str(BASE / 'tmp/system-tmp'),
        'xcrun_db': str(DATA / 'Caches/xcrun/plenara_db'),
        'PYTHONPYCACHEPREFIX': str(BASE / 'tmp/python-cache'),
        'PYTHONPATH': str(ROOT / 'tool'),
        'DEVELOPER_DIR': str(TOOLS / 'Xcode.app/Contents/Developer'),
        'NODE_PATH': str(RUNTIME / 'node/node_modules'),
        'PLENARA_NODE_MODULES': str(RUNTIME / 'node/node_modules'),
        'PLENARA_RUNTIME_ROOT': str(RUNTIME),
        'PLENARA_XCODEGEN': str(TOOLS / 'xcodegen/bin/xcodegen'),
        'PLENARA_XCODEGEN_CACHE': str(BASE / 'tmp/xcodegen-cache.json'),
        'PLENARA_AUTH_KEY_PATH': str(AUTH_KEY),
        'PLENARA_CHROME': str(TOOLS / 'Google Chrome.app/Contents/MacOS/Google Chrome'),
        'PLAYWRIGHT_BROWSERS_PATH': str(DATA / 'Caches/ms-playwright'),
        'XDG_CACHE_HOME': str(DATA / 'Caches'),
        'PIP_CACHE_DIR': str(DATA / 'Caches/pip'),
        'UV_CACHE_DIR': str(DATA / 'Caches/uv'),
        'npm_config_cache': str(DATA / 'Caches/npm'),
        'HOMEBREW_CACHE': str(DATA / 'Caches/Homebrew'),
        'HOMEBREW_LOGS': str(DATA / 'Logs/Homebrew'),
        'HOMEBREW_TEMP': str(DATA / 'tmp/homebrew'),
        'PATH': str(RUNTIME / 'python/bin') + os.pathsep + str(RUNTIME / 'node/bin') + os.pathsep + os.environ.get('PATH', '/usr/bin:/bin:/usr/sbin:/sbin'),
    }
    for name in ['TMPDIR', 'PYTHONPYCACHEPREFIX', 'PLAYWRIGHT_BROWSERS_PATH', 'XDG_CACHE_HOME', 'PIP_CACHE_DIR', 'UV_CACHE_DIR', 'npm_config_cache', 'HOMEBREW_CACHE', 'HOMEBREW_LOGS', 'HOMEBREW_TEMP']:
        path = Path(values[name]); require_external(path); path.mkdir(parents=True, exist_ok=True)
    require_external(values['xcrun_db']).parent.mkdir(parents=True, exist_ok=True)
    for name in ['DEVELOPER_DIR', 'PLENARA_NODE_MODULES', 'PLENARA_RUNTIME_ROOT', 'PLENARA_XCODEGEN', 'PLENARA_CHROME']:
        path = Path(values[name]); require_external(path)
        if not path.exists():
            raise StorageError('Required Plenara tool is missing on MacExt: ' + str(path))
    os.environ.update(values)
    tempfile.tempdir = values['TMPDIR']
    sys.pycache_prefix = values['PYTHONPYCACHEPREFIX']
    return values


def install_launcher():
    require_volume()
    # This source-only entry point remains readable when MacExt is absent.
    # Constants are generated from this module, not maintained independently.
    source = '''#!/bin/bash
set -euo pipefail
volume=/Volumes/MacExt
expected=__UUID__
check_volume() {
  local actual
  actual=$(/usr/sbin/diskutil info -plist "$1" 2>/dev/null | /usr/bin/plutil -extract VolumeUUID raw -o - - 2>/dev/null) || actual=''
  if [ "$actual" != "$expected" ]; then
    echo 'Plenara requires the mounted MacExt drive (__UUID__); no internal fallback is allowed.' >&2
    return 1
  fi
}
if [ "${1:-}" = --check-volume ]; then check_volume "$2"; exit; fi
check_volume "$volume"
export DEVELOPER_DIR=__DEVELOPER__
cd __ROOT__
if [ "${1:-}" = --environment ]; then
  exec __PYTHON__ -B tool/storage_paths.py shell
fi
exec __PYTHON__ -B tool/storage_paths.py run "$@"
'''.replace('__UUID__', VOLUME_UUID).replace('__DEVELOPER__', shlex.quote(str(TOOLS / 'Xcode.app/Contents/Developer'))).replace('__ROOT__', shlex.quote(str(ROOT))).replace('__PYTHON__', shlex.quote(str(RUNTIME / 'python/bin/python3')))
    if LAUNCHER.is_symlink() or not LAUNCHER.exists() or LAUNCHER.read_text() != source:
        # This replacement is executable source, in the source-only directory.
        # Never truncate the working entry point before its replacement is durable.
        replacement = LAUNCHER.with_name(LAUNCHER.stem + '.next.sh')
        created = False
        try:
            with replacement.open('x') as destination:
                created = True
                destination.write(source)
                destination.flush()
                os.fsync(destination.fileno())
            replacement.chmod(0o755)
            replacement.replace(LAUNCHER)
        except OSError as error:
            if created:
                try:
                    replacement.unlink(missing_ok=True)
                except OSError:
                    pass
            raise StorageError('Could not replace the source launcher; existing source was not changed: ' + str(error)) from error
    elif LAUNCHER.stat().st_mode & 0o777 != 0o755:
        LAUNCHER.chmod(0o755)
    return str(LAUNCHER)


if __name__ == '__main__':
    try:
        mode = sys.argv[1]
        if mode == 'install-launcher':
            print(install_launcher())
        else:
            values = configure_storage()
            if mode == 'shell':
                for key, value in values.items():
                    print('export ' + key + '=' + shlex.quote(value))
            elif mode == 'environment':
                print(json.dumps(values))
            elif mode == 'run' and len(sys.argv) > 2:
                os.execvpe(sys.argv[2], sys.argv[2:], os.environ)
            else:
                raise StorageError('Use shell, environment, install-launcher, or run COMMAND.')
    except StorageError as error:
        raise SystemExit(str(error))
