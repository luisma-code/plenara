#!/usr/bin/env bash
# Quality gate for native Plenara and its retained design reference.
set -euo pipefail
cd "$(/usr/bin/dirname "${BASH_SOURCE[0]}")/.."
source tool/require-storage.sh
rm -f .tmp/latest-full-native-result.txt .tmp/latest-denied-native-result.txt
python3 tool/check-archive.py
NODE="$PLENARA_RUNTIME_ROOT/node/bin/node"
[ -x "$NODE" ] || { echo 'Plenara requires its Node runtime on MacExt; no internal fallback.' >&2; exit 1; }
"$NODE" tool/check-design.cjs "$@"
python3 tool/test_storage_paths.py
python3 tool/test_distribution_logs.py
python3 tool/test_testflight.py
python3 tool/test_calibrate_workflows.py
bash tool/test-native.sh
cp .tmp/latest-native-result.txt .tmp/latest-full-native-result.txt
cp .tmp/native-memory.csv .tmp/full-native-memory.csv
PLENARA_CONTACTS_DENIED=1 bash tool/test-native.sh -only-testing:PlenaraUITests/PlenaraUITests/testNativeContactPickerImportAndRepeat
cp .tmp/latest-native-result.txt .tmp/latest-denied-native-result.txt
