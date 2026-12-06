"""Extracted command used by test-native.sh."""
from storage_paths import configure_storage
configure_storage()
import hashlib,json,plistlib,sys
from pathlib import Path
manifest=Path(sys.argv[1]); data=plistlib.load(manifest.open('rb')); products=manifest.parent.resolve()
records={}
for name,info in data.items():
    if not isinstance(info,dict) or 'TestHostPath' not in info: continue
    host=Path(info['TestHostPath'].replace('__TESTROOT__',str(products)))
    bundle=Path(info['TestBundlePath'].replace('__TESTHOST__',str(host)))
    assert host.parent==products/'Release-iphonesimulator' and host.is_dir(), 'Unexpected native test product'
    executable=plistlib.load((bundle/'Info.plist').open('rb'))['CFBundleExecutable']
    records[name]={'host':str(host),'bundle':str(bundle),'binarySHA256':hashlib.sha256((bundle/executable).read_bytes()).hexdigest()}
assert set(records)=={'PlenaraTests','PlenaraUITests'}, 'Both current test products must be present'
Path('.tmp/native-test-context.json').write_text(json.dumps({'manifest':str(manifest),'manifestSHA256':hashlib.sha256(manifest.read_bytes()).hexdigest(),'targets':records},indent=2)+'\n')
