"""Failure handling for release save QA; no Godot process or player saves are used."""
import contextlib
import importlib.util
import io
from pathlib import Path
import subprocess
import struct
import tempfile
import unittest
import zipfile
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]


class SaveHarnessFailures(unittest.TestCase):
    def setUp(self):
        (ROOT / 'build').mkdir(exist_ok=True)
        self.temporary = tempfile.TemporaryDirectory(dir=ROOT / 'build')
        self.addCleanup(self.temporary.cleanup)
        spec = importlib.util.spec_from_file_location('playtest', ROOT / 'tools/build_playtest.py')
        self.module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.module)
        self.module.BUILD = Path(self.temporary.name)
        self.module.QA_OUTPUT = self.module.BUILD / 'qa-export'
        self.module.QA_OUTPUT.mkdir()
        (self.module.QA_OUTPUT / self.module.QA_EXE).write_bytes(b'not executed')

    def run_failure(self, callback, exception=RuntimeError):
        with patch.object(self.module.subprocess, 'run', side_effect=callback):
            with contextlib.redirect_stdout(io.StringIO()), self.assertRaises(exception):
                self.module.verify_saves()

    def test_brimstone_dependency_is_present_in_both_export_sources(self):
        self.assertIn('brimstone_skill', self.module.TESTS)
        self.assertIn('brimstone_development', self.module.TESTS)
        self.assertIn('brimstone_transition', self.module.TESTS)
        self.assertIn('gameplay_polish', self.module.TESTS)
        self.assertIn('combat_improvements', self.module.TESTS)
        self.assertIn('debug_campaign_parity', self.module.TESTS)
        self.assertIn('nm_readability', self.module.TESTS)
        self.assertIn('survival_retry_shop', self.module.TESTS)
        self.assertIn('macedonia', self.module.TESTS)
        self.assertIn('debug_level_select', self.module.TESTS)
        self.assertIn('combat_charge', self.module.TESTS)
        self.assertIn('macedonia_cities', self.module.TESTS)
        self.module.SOURCE = self.module.BUILD / 'source'
        self.module.OUTPUT = self.module.BUILD / 'release'
        self.module.QA_SOURCE = self.module.BUILD / 'save-qa-source'
        self.module.QA_OUTPUT = self.module.BUILD / 'save-qa-output'
        self.module.prepare()
        self.module.prepare_save_qa()
        for folder in (self.module.SOURCE, self.module.QA_SOURCE):
            self.assertEqual((ROOT / 'brimstone.gd').read_bytes(), (folder / 'brimstone.gd').read_bytes())
            for dependency in ('combat_progression.gd', 'debug_level_select.gd', 'campaign_geography.gd', 'campaign_geography_data.gd', 'horde_enemy_atlas.res', 'macedonia.gd', 'macedonia_scenery.gd', 'macedonia_flow.gd', 'macedonia_combat.gd', 'macedonia_map_data.gd'):
                self.assertEqual((ROOT / dependency).read_bytes(), (folder / dependency).read_bytes())
            self.assertIn('const MAX_LEVEL := 71', (folder / 'main.gd').read_text(encoding='utf-8'))
        self.assertTrue((self.module.OUTPUT / 'MAP_CREDITS.md').is_file())

    def test_normal_game_exit_zero_is_not_a_test_pass(self):
        def normal_game(command, **kwargs):
            Path(command[command.index('--log-file') + 1]).write_text('Godot Engine v4.7.2.stable\n')
            return subprocess.CompletedProcess(command, 0, b'normal menu', b'')
        self.run_failure(normal_game)
        self.assertIn('Godot Engine', (self.module.BUILD / 'playtest-exported-save-all.log').read_text())

    def test_package_includes_geographic_attribution(self):
        self.module.OUTPUT = self.module.BUILD / 'package'
        self.module.OUTPUT.mkdir()
        self.module.ZIP = self.module.BUILD / 'package.zip'
        executable = bytearray(256)
        executable[:2] = b'MZ'
        struct.pack_into('<I', executable, 0x3c, 128)
        executable[128:132] = b'PE\0\0'
        struct.pack_into('<H', executable, 132, 0x8664)
        (self.module.OUTPUT / self.module.EXE).write_bytes(executable)
        credits = (ROOT / 'docs/CAMPAIGN_GEOGRAPHY.md').read_bytes()
        (self.module.OUTPUT / 'MAP_CREDITS.md').write_bytes(credits)
        with contextlib.redirect_stdout(io.StringIO()):
            self.module.package()
        with zipfile.ZipFile(self.module.ZIP) as archive:
            self.assertEqual(archive.read('MAP_CREDITS.md'), credits)

    def test_timeout_retains_engine_log_and_partial_output(self):
        def timeout(command, **kwargs):
            self.assertEqual(kwargs['timeout'], 120)
            Path(command[command.index('--log-file') + 1]).write_text('CAMPAIGN SAVE QA BEGIN: phase=all\n')
            raise subprocess.TimeoutExpired(command, 120, output=b'partial stdout', stderr=b'partial stderr')
        self.run_failure(timeout)
        run = next((self.module.BUILD / 'playtest-save-qa-runs').iterdir())
        self.assertEqual((run / 'all-stdout.log').read_bytes(), b'partial stdout')
        self.assertEqual((run / 'all-stderr.log').read_bytes(), b'partial stderr')
        self.assertIn('BEGIN', (self.module.BUILD / 'playtest-exported-save-all.log').read_text())

    def test_wrong_phase_completion_is_rejected(self):
        def wrong_phase(command, **kwargs):
            Path(command[command.index('--log-file') + 1]).write_text(
                'CAMPAIGN SAVE QA BEGIN: phase=all\n'
                'CAMPAIGN SAVE QA COMPLETE: phase=read checks=2 failures=0\n')
            return subprocess.CompletedProcess(command, 0, b'', b'')
        self.run_failure(wrong_phase)

    def test_nonzero_exit_keeps_diagnostics(self):
        def failed_process(command, **kwargs):
            Path(command[command.index('--log-file') + 1]).write_text('FAIL: checkpoint\n')
            return subprocess.CompletedProcess(command, 1, b'failed test', b'stderr')
        self.run_failure(failed_process, subprocess.CalledProcessError)
        run = next((self.module.BUILD / 'playtest-save-qa-runs').iterdir())
        self.assertEqual((run / 'all-stdout.log').read_bytes(), b'failed test')
        self.assertEqual((run / 'all-stderr.log').read_bytes(), b'stderr')


if __name__ == '__main__':
    unittest.main()
