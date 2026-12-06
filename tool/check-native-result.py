"""Extracted command used by test-native.sh."""
from storage_paths import configure_storage
configure_storage()
import json
summary = json.load(open('.tmp/native-summary.json'))
assert summary['passedTests'] > 0, 'No native tests executed; check test selection and installed runner'
assert summary['failedTests'] == 0 and summary['result'] == 'Passed', 'Native result did not pass'
