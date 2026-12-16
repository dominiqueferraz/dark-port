import sys
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bin"))
from build_history import archive_baseline, record, test_history_path


class BuildHistoryTest(unittest.TestCase):
    def test_legacy_and_shared_compilations_count_once(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            archive = root / "ios/archive-history.jsonl"
            with patch("build_history.shared_build_dir", return_value=root):
                tests = test_history_path()
            self.assertEqual(tests, root / "test-history.jsonl")
            record(tests, {}, "test-compiled")
            self.assertFalse(archive.parent.exists())
            record(archive, {}, "test-compiled")
            record(archive, {"build": 10}, "passed", test_builds_through=1)
            record(archive, {"build": 20}, "failed")
            through = {"test_builds_through": 1, "shared_test_builds_through": 1}
            self.assertEqual(archive_baseline(archive, tests, 9), (10, through, 1))
            record(archive, {"build": 12}, "passed", **through)
            self.assertEqual(archive_baseline(archive, tests, 12), (12, through, 0))
            record(archive, {}, "test-compiled")
            record(archive, {"build": 14}, "passed", test_builds_through=2)
            self.assertEqual(archive_baseline(archive, tests, 14)[2], 0)

    def test_first_archive_uses_saved_version(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            baseline, _, pending = archive_baseline(root / "archive", root / "tests", 7)
            self.assertEqual((baseline, pending), (7, 0))


if __name__ == "__main__":
    unittest.main()
