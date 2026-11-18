"""Share archive and test compilation history across Dark Port worktrees."""

from datetime import datetime, timezone
import fcntl
import json
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[1]


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def history_path():
    common_dir = Path(git("rev-parse", "--path-format=absolute", "--git-common-dir"))
    return common_dir.parent / "build/ios/archive-history.jsonl"


def now():
    return datetime.now(timezone.utc)


def record(history, details, status, **extra):
    history.parent.mkdir(parents=True, exist_ok=True)
    row = dict(details, status=status, time=now().isoformat(), **extra)
    with history.open("a", encoding="utf-8") as stream:
        fcntl.flock(stream, fcntl.LOCK_EX)
        stream.write(json.dumps(row) + "\n")


def archive_baseline(history, saved_number):
    highest_build = saved_number
    test_builds = 0
    counted_test_builds = 0
    # Open in append mode with read access so the first archive and the first
    # test can share the same lock even if the history does not exist yet.
    with history.open("a+", encoding="utf-8") as stream:
        fcntl.flock(stream, fcntl.LOCK_SH)
        stream.seek(0)
        for line in stream:
            entry = json.loads(line)
            if entry["status"] == "test-compiled":
                test_builds += 1
            elif entry["status"] == "passed":
                highest_build = max(highest_build, entry["build"])
                counted_test_builds = max(counted_test_builds, entry.get("test_builds_through", 0))

    return highest_build, test_builds, test_builds - counted_test_builds
