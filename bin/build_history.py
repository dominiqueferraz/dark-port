"""Share archive and test compilation history across Dark Port worktrees."""

from datetime import datetime, timezone
import fcntl
import json
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[1]


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def shared_build_dir():
    common_dir = Path(git("rev-parse", "--path-format=absolute", "--git-common-dir"))
    return common_dir.parent / "build"


def test_history_path():
    return shared_build_dir() / "test-history.jsonl"


def now():
    return datetime.now(timezone.utc)


def record(history, details, status, **extra):
    history.parent.mkdir(parents=True, exist_ok=True)
    row = dict(details, status=status, time=now().isoformat(), **extra)
    with history.open("a", encoding="utf-8") as stream:
        fcntl.flock(stream, fcntl.LOCK_EX)
        stream.write(json.dumps(row) + "\n")


def entries(history):
    # Take a consistent snapshot even if the first writer is just starting.
    with history.open("a+", encoding="utf-8") as stream:
        fcntl.flock(stream, fcntl.LOCK_SH)
        stream.seek(0)
        for line in stream:
            yield json.loads(line)


def archive_baseline(history, tests, saved_number):
    highest_build = saved_number
    # Keep each log's counter independent so older worktrees can still archive.
    through = {
        "test_builds_through": 0,
        "shared_test_builds_through": sum(row["status"] == "test-compiled" for row in entries(tests)),
    }
    counted = dict.fromkeys(through, 0)
    for entry in entries(history):
        # Older worktrees recorded test compilations in the archive log.
        if entry["status"] == "test-compiled":
            through["test_builds_through"] += 1
        elif entry["status"] == "passed":
            highest_build = max(highest_build, entry["build"])
            for key in through:
                counted[key] = max(counted[key], entry.get(key, 0))

    pending = sum(through[key] - counted[key] for key in through)
    return highest_build, through, pending
