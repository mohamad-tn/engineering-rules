#!/usr/bin/env python3
"""Classify a Git range for optional docs-only CI optimization.

The required CI suites always run. This helper only decides whether optional
experimental jobs can be skipped; any missing/invalid range or git error means
"not docs-only" so the full experimental coverage runs.
"""
import os
import re
import subprocess
import sys

DOC_PREFIXES = ("docs/", "site/")
DOC_FILES = {
    "CHANGELOG.md",
    "README.md",
    "README.ar.md",
    "llms.txt",
    "llms-full.txt",
}
FULL_SHA = re.compile(r"[0-9a-f]{40}\Z")


def is_documentation_only(paths):
    """Return true only for a non-empty set of recognized documentation paths."""
    paths = list(paths)
    return bool(paths) and all(
        path in DOC_FILES or path.startswith(DOC_PREFIXES)
        for path in paths
    )


def changed_paths(base_sha, head_sha):
    """Return changed paths, or None when a trustworthy diff is unavailable."""
    if not FULL_SHA.fullmatch(base_sha or "") or not FULL_SHA.fullmatch(head_sha or ""):
        return None
    if base_sha == "0" * 40 or head_sha == "0" * 40:
        return None
    try:
        result = subprocess.run(
            ["git", "diff", "--name-only", "-z", base_sha, head_sha],
            check=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
    except (OSError, subprocess.CalledProcessError):
        return None
    paths = [os.fsdecode(path) for path in result.stdout.split(b"\0") if path]
    return paths or None


def main():
    paths = changed_paths(os.environ.get("BASE_SHA", ""), os.environ.get("HEAD_SHA", ""))
    docs_only = paths is not None and is_documentation_only(paths)
    output = os.environ.get("GITHUB_OUTPUT")
    if output:
        with open(output, "a", encoding="utf-8") as handle:
            handle.write(f"docs_only={'true' if docs_only else 'false'}\n")
    print(f"documentation-only changes: {'yes' if docs_only else 'no; run all experimental jobs'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
