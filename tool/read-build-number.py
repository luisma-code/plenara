"""Extracted command used by deploy-testflight.sh."""
from storage_paths import configure_storage
configure_storage()
import plistlib
p = '.build/testflight/Plenara.xcarchive/Products/Applications/Plenara.app/Info.plist'
print(plistlib.load(open(p, 'rb'))['CFBundleVersion'])
