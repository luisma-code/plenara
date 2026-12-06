"""Extracted command used by deploy-testflight.sh."""
from storage_paths import configure_storage
configure_storage()
import plistlib
plistlib.dump({'method':'app-store-connect','destination':'export','teamID':'7V63BZ39HU',
              'signingStyle':'automatic','manageAppVersionAndBuildNumber':False,
              'uploadSymbols':True},open('.tmp/testflight/ExportOptions.plist','wb'))
