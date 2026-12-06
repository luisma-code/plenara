#!/usr/bin/env python3
"""Keep bounded failure evidence external, preserving the original test failure."""
from storage_paths import configure_storage, require_external, BASE
configure_storage()
from pathlib import Path
import json
import subprocess
import sys
from simulator_config import command, settings


def collect(result):
    result = require_external(result)
    destination = BASE / 'logs/native-failures' / result.stem
    destination.mkdir(parents=True, exist_ok=False)
    device, device_set = settings()
    records = []
    predicate = 'process == "Plenara" OR process CONTAINS[c] "DocumentManager" OR subsystem CONTAINS[c] "FileProvider"'
    jobs = [
        ('system-log', command('spawn', device, 'log', 'show', '--last', '30m', '--style', 'compact', '--predicate', predicate), 30),
        ('post-run-screen', command('io', device, 'screenshot', str(destination / 'post-run-screen.png')), 30),
    ]
    for name, arguments, timeout in jobs:
        with (destination / (name + '.stdout.log')).open('wb') as stdout, (destination / (name + '.stderr.log')).open('wb') as stderr:
            try:
                status = subprocess.run(arguments, stdout=stdout, stderr=stderr, timeout=timeout).returncode
                records.append({'operation': name, 'returnCode': status})
            except (OSError, subprocess.TimeoutExpired) as error:
                records.append({'operation': name, 'error': str(error)})
    receipt = {'result': str(result), 'device': device, 'deviceSet': str(device_set), 'operations': records,
               'screenScope': 'Post-run simulator state. The xcresult contains the test-time failure hierarchy and attachments.'}
    (destination / 'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
    print(destination)
    return receipt


if __name__ == '__main__':
    collect(Path(sys.argv[1]))
