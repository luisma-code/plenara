#!/usr/bin/env bash
# Explicit TestFlight upload. Does not launch or install on a physical phone.
set -euo pipefail
cd "$(/usr/bin/dirname "${BASH_SOURCE[0]}")/.."
source tool/require-storage.sh
python3 tool/test_distribution_logs.py
KEY_PATH="$PLENARA_AUTH_KEY_PATH"
mkdir -p .tmp/testflight .build/testflight-candidate
# A prior upload receipt must not appear to describe the current run.
rm -f .tmp/testflight/archive.log .tmp/testflight/export.log .tmp/testflight/validate.log .tmp/testflight/upload.log .tmp/testflight/package.json
rm -rf .tmp/testflight/archive-result.xcresult .tmp/testflight/export-result.xcresult
python3 tool/testflight.py status
(cd ios && "$PLENARA_XCODEGEN" generate --cache-path "$PLENARA_XCODEGEN_CACHE")
xcodebuild -project ios/Plenara.xcodeproj -scheme Plenara -configuration Release \
  -destination 'generic/platform=iOS' -archivePath .build/testflight-candidate/Plenara.xcarchive \
  -derivedDataPath .build/testflight-derived -allowProvisioningUpdates \
  -resultBundlePath .tmp/testflight/archive-result.xcresult \
  -authenticationKeyPath "$KEY_PATH" -authenticationKeyID AQMT4FFHKW \
  -authenticationKeyIssuerID 12ee92f1-bd97-4747-bc50-87c476d9eb9b \
  archive > .tmp/testflight/archive.log 2>&1
python3 tool/write-export-options.py
xcodebuild -exportArchive -archivePath .build/testflight-candidate/Plenara.xcarchive \
  -exportPath .build/testflight-candidate/export -exportOptionsPlist .tmp/testflight/ExportOptions.plist \
  -IDEDistributionLogDirectory="$PWD/.tmp/testflight/distribution-source" \
  -IDEDistributionDirectory="$PWD/.tmp/testflight/distribution-work" \
  -resultBundlePath .tmp/testflight/export-result.xcresult \
  -allowProvisioningUpdates -authenticationKeyPath "$KEY_PATH" \
  -authenticationKeyID AQMT4FFHKW \
  -authenticationKeyIssuerID 12ee92f1-bd97-4747-bc50-87c476d9eb9b \
  > .tmp/testflight/export.log 2>&1
# Verify the exporter used its explicit external logging location.
python3 tool/retain-distribution-logs.py .tmp/testflight/export.log > .tmp/testflight/distribution-logs.json
SDK_VERSION=$(xcrun --sdk iphoneos --show-sdk-version)
python3 tool/check-package-sdk.py "$SDK_VERSION" .build/testflight-candidate/export/Plenara.ipa > .tmp/testflight/package.json
xcrun altool --validate-app --type ios -f .build/testflight-candidate/export/Plenara.ipa \
  --apiKey AQMT4FFHKW --apiIssuer 12ee92f1-bd97-4747-bc50-87c476d9eb9b \
  > .tmp/testflight/validate.log 2>&1
# Apple accepted the candidate package. Replace the previous local usable build.
if [ -e .build/testflight-replaced ]; then echo 'A previous build replacement needs inspection.' >&2; exit 1; fi
if [ -d .build/testflight ]; then mv .build/testflight .build/testflight-replaced; fi
mv .build/testflight-candidate .build/testflight
rm -rf .build/testflight-replaced
xcrun altool --upload-app --type ios -f .build/testflight/export/Plenara.ipa \
  --apiKey AQMT4FFHKW --apiIssuer 12ee92f1-bd97-4747-bc50-87c476d9eb9b \
  > .tmp/testflight/upload.log 2>&1
BUILD_NUMBER=$(python3 tool/read-build-number.py
)
python3 tool/testflight.py release "$BUILD_NUMBER"
