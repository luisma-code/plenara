#!/usr/bin/env python3
"""Exercise real mounted, wrong-volume, missing-volume and temporary-file paths."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import storage_paths
from storage_paths import configure_storage, require_volume, require_external, StorageError, BASE, ROOT, LAUNCHER

configure_storage()


class StorageTests(unittest.TestCase):
    def test_failed_launcher_replacement_keeps_existing_source(self):
        with tempfile.TemporaryDirectory() as directory:
            parent = Path(directory)
            launcher = parent / 'launcher.sh'
            original = b'#!/bin/bash\nexit 0\n'
            launcher.write_bytes(original)
            parent.chmod(0o555)
            try:
                with patch.object(storage_paths, 'LAUNCHER', launcher):
                    with self.assertRaisesRegex(StorageError, 'existing source was not changed'):
                        storage_paths.install_launcher()
                self.assertEqual(launcher.read_bytes(), original)
            finally:
                parent.chmod(0o755)

    def test_mounted_volume_and_actual_temporary_file(self):
        require_volume()
        with tempfile.NamedTemporaryFile() as file:
            self.assertTrue(Path(file.name).resolve().is_relative_to(BASE))
        self.assertTrue(ROOT.resolve().is_relative_to(BASE))

    def test_missing_volume_fails_without_creating_a_path(self):
        path = Path('/Volumes/Plenara-missing-storage-control')
        self.assertFalse(path.exists())
        with self.assertRaisesRegex(StorageError, 'no internal fallback'):
            require_volume(path)
        self.assertFalse(path.exists())

    def test_system_drive_is_rejected(self):
        with self.assertRaises(StorageError):
            require_volume(Path('/'))
        with self.assertRaises(StorageError):
            require_external(Path.home() / 'Library/Caches')

    def test_source_launcher_reports_missing_drive(self):
        result = subprocess.run([str(LAUNCHER), '--check-volume', '/Volumes/Plenara-missing-storage-control'], capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('requires the mounted MacExt', result.stderr)

    def test_launcher_bootstraps_with_an_unavailable_initial_temp_directory(self):
        result = subprocess.check_output([
            str(LAUNCHER), 'python3', '-B', '-c',
            'import tempfile; f=tempfile.NamedTemporaryFile(); print(f.name); f.close()',
        ], env=os.environ | {'TMPDIR': '/Volumes/Plenara-missing-storage-control'}, text=True)
        self.assertTrue(Path(result.strip()).is_relative_to(BASE))
        self.assertFalse(Path('/Volumes/Plenara-missing-storage-control').exists())

    def test_actual_xcrun_cache_is_external(self):
        selected = subprocess.check_output(['/usr/bin/xcrun', '--show-cache-path'], text=True).strip()
        self.assertEqual(Path(selected).resolve(), Path(os.environ['xcrun_db']).resolve())
        require_external(selected)


if __name__ == '__main__':
    unittest.main()
