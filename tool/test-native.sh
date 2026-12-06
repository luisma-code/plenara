#!/usr/bin/env bash
set -euo pipefail
cd "$(/usr/bin/dirname "${BASH_SOURCE[0]}")/.."
source tool/require-storage.sh
# A failed rebuild must not leave a prior native success looking current.
rm -f .tmp/latest-native-result.txt .tmp/native-summary.json .tmp/native-test-context.json .tmp/native-build.log .tmp/native-tests.log
rm -rf .tmp/native-build-result.xcresult
PLENARA_SIMULATOR_CONFIGURATION=$(python3 tool/simulator_config.py)
eval "$PLENARA_SIMULATOR_CONFIGURATION"
simctl() { xcrun simctl --set "$SIMULATOR_SET" "$@"; }
python3 tool/check-simulator-storage.py "$SIMULATOR_ID" "$SIMULATOR_SET"
mkdir -p .tmp .build
simctl bootstatus "$SIMULATOR_ID" -b > .tmp/simulator-boot.log
(cd ios && "$PLENARA_XCODEGEN" generate --cache-path "$PLENARA_XCODEGEN_CACHE")
xcodebuild -project ios/Plenara.xcodeproj -scheme Plenara -configuration Release -sdk iphonesimulator \
  -DVTSimulatorSetLocation="$SIMULATOR_SET" -destination "platform=iOS Simulator,id=$SIMULATOR_ID" -derivedDataPath .build/simulator \
  -resultBundlePath .tmp/native-build-result.xcresult \
  CODE_SIGNING_ALLOWED=NO ENABLE_TESTABILITY=YES ONLY_ACTIVE_ARCH=YES build-for-testing > .tmp/native-build.log 2>&1
simctl install "$SIMULATOR_ID" .build/simulator/Build/Products/Release-iphonesimulator/Plenara.app
# A fresh runner prevents a previous UI test executable from surviving an update.
RUNNER_ID=com.plenara.plenaraApp.UITests.xctrunner
simctl terminate "$SIMULATOR_ID" "$RUNNER_ID" >/dev/null 2>&1 || true
simctl uninstall "$SIMULATOR_ID" "$RUNNER_ID" >/dev/null 2>&1 || true
simctl install "$SIMULATOR_ID" .build/simulator/Build/Products/Release-iphonesimulator/PlenaraUITests-Runner.app
if [ "${PLENARA_CONTACTS_DENIED:-0}" = 1 ]; then
  simctl privacy "$SIMULATOR_ID" revoke contacts com.plenara.plenaraApp
else
  simctl privacy "$SIMULATOR_ID" grant contacts com.plenara.plenaraApp
fi
# Recheck after compilation too: another project may have started meanwhile.
python3 -u tool/wait-for-verification-slot.py
python3 tool/watch-memory.py "$SIMULATOR_ID" &
WATCH_PID=$!
cleanup() { simctl terminate "$SIMULATOR_ID" "$RUNNER_ID" >/dev/null 2>&1 || true; simctl terminate "$SIMULATOR_ID" com.plenara.plenaraApp >/dev/null 2>&1 || true; kill "$WATCH_PID" >/dev/null 2>&1 || true; wait "$WATCH_PID" 2>/dev/null || true; }
trap cleanup EXIT
SDK_VERSION=$(xcrun --sdk iphonesimulator --show-sdk-version)
TEST_MANIFEST=".build/simulator/Build/Products/Plenara_iphonesimulator${SDK_VERSION}-$(uname -m).xctestrun"
python3 tool/record-native-context.py "$TEST_MANIFEST"
RESULT=".build/native-$(date +%Y%m%d-%H%M%S).xcresult"
TEST_STATUS=0
xcodebuild -xctestrun "$TEST_MANIFEST" -configuration Release -sdk iphonesimulator \
  -DVTSimulatorSetLocation="$SIMULATOR_SET" -destination "platform=iOS Simulator,id=$SIMULATOR_ID" -derivedDataPath .build/simulator \
  -parallel-testing-enabled NO -resultBundlePath "$RESULT" -collect-test-diagnostics never CODE_SIGNING_ALLOWED=NO \
  test-without-building "$@" > .tmp/native-tests.log 2>&1 || TEST_STATUS=$?
if [ "$TEST_STATUS" -ne 0 ]; then
  # Xcode's automatic collector launches a shim without our cache override.
  # Keep xcresult failure attachments and collect bounded extra evidence ourselves.
  python3 tool/collect-simulator-failure.py "$RESULT" || echo 'Extra simulator evidence could not be collected; inspect the original test log.' >&2
  exit "$TEST_STATUS"
fi
xcrun xcresulttool get test-results summary --path "$RESULT" > .tmp/native-summary.json
python3 tool/check-native-result.py
kill -0 "$WATCH_PID" 2>/dev/null || { echo 'The simulator memory guard stopped or failed.' >&2; exit 1; }
printf '%s\n' "$RESULT" > .tmp/latest-native-result.txt
printf 'Native Release checks passed. Results: %s\n' "$RESULT"
