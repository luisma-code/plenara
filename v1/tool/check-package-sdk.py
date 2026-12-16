"""Extracted command used by deploy-testflight.sh."""
from storage_paths import configure_storage
configure_storage()
import hashlib, json, plistlib, re, shutil, subprocess, sys, tempfile
from pathlib import Path
from zipfile import ZipFile
sdk, ipa = sys.argv[1:]
with ZipFile(ipa) as package:
    prefix = 'Payload/Plenara.app/'
    info = plistlib.loads(package.read(prefix + 'Info.plist'))
    if info['DTSDKName'] != 'iphoneos' + sdk:
        raise SystemExit('SDK mismatch: exported package does not use the selected iPhone SDK.')
    with tempfile.TemporaryDirectory(prefix='iphone-sdk-', dir='.tmp') as scratch:
        binary = Path(scratch) / 'Plenara'
        with package.open(prefix + info['CFBundleExecutable']) as src, binary.open('wb') as dst:
            shutil.copyfileobj(src, dst, 1024 * 1024)
        commands = subprocess.check_output(['xcrun', 'vtool', '-show-build', str(binary)], text=True)
        binary_sdks = re.findall(r'^\s*sdk\s+(\S+)', commands, re.M)
        platforms = re.findall(r'^\s*platform\s+(\S+)', commands, re.M)
        if not binary_sdks or not platforms or any(value != sdk for value in binary_sdks) or any(value != 'IOS' for value in platforms):
            raise SystemExit('SDK mismatch: executable load commands do not match the selected iPhone SDK.')
receipt = {key: info.get(key) for key in ['CFBundleVersion', 'CFBundleShortVersionString', 'CFBundleIdentifier', 'DTSDKName', 'DTXcodeBuild', 'MinimumOSVersion', 'UIDeviceFamily']}
digest = hashlib.sha256()
with open(ipa, 'rb') as src:
    for chunk in iter(lambda: src.read(1024 * 1024), b''):
        digest.update(chunk)
receipt.update({'binarySDKs': binary_sdks, 'ipaSHA256': digest.hexdigest()})
print(json.dumps(receipt, indent=2))
