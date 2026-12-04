import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
SCRATCH = ROOT / '.amp/in/orb-backup'


class InstallerTests(unittest.TestCase):
    def setUp(self):
        SCRATCH.mkdir(parents=True, exist_ok=True)
        self.temp = tempfile.TemporaryDirectory(prefix='installers-', dir=SCRATCH)
        self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name) / 'home with spaces'
        self.home.mkdir()
        self.env = dict(os.environ, HOME=str(self.home))
        for key in ('GIT_CONFIG_GLOBAL', 'GIT_CONFIG_SYSTEM'):
            self.env.pop(key, None)

    def write(self, path, content):
        target = self.home / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content)
        return target

    def run_installer(self, success=True):
        result = subprocess.run(
            ['/bin/bash', str(ROOT / 'install-configs.sh'), str(self.home)],
            env=self.env, capture_output=True, text=True, timeout=30,
        )
        if success:
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        else:
            self.assertNotEqual(result.returncode, 0, result.stdout + result.stderr)
        return result

    def test_instruction_migration_preserves_existing_files_and_is_repeatable(self):
        targets = ['.claude/CLAUDE.md', '.codex/AGENTS.md', '.config/amp/AGENTS.md']
        for index, target in enumerate(targets):
            self.write(target, f'Existing instructions {index}\n')
        self.run_installer()
        for index, target in enumerate(targets):
            path = self.home / target
            self.assertEqual(path.resolve(), ROOT / 'ai/AGENTS.md')
            backups = list(path.parent.glob(path.name + '.before-dotfiles.*'))
            self.assertEqual(len(backups), 1)
            self.assertEqual(backups[0].read_text(), f'Existing instructions {index}\n')
        before = sorted(self.home.rglob('*.before-dotfiles.*'))
        self.run_installer()
        self.assertEqual(sorted(self.home.rglob('*.before-dotfiles.*')), before)

    def test_instruction_directory_is_not_removed(self):
        sentinel = self.write('.codex/AGENTS.md/keep.txt', 'keep me')
        self.run_installer(success=False)
        self.assertEqual(sentinel.read_text(), 'keep me')

    def test_old_claude_source_remains_readable(self):
        legacy = self.home / '.claude/CLAUDE.md'
        legacy.parent.mkdir()
        legacy.symlink_to(ROOT / 'ai/CLAUDE.md')
        self.assertEqual(legacy.read_text(), (ROOT / 'ai/AGENTS.md').read_text())
        self.run_installer()
        self.assertEqual(legacy.resolve(), ROOT / 'ai/AGENTS.md')


if __name__ == '__main__':
    unittest.main()
