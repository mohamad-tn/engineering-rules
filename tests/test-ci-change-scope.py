#!/usr/bin/env python3
"""Offline tests for the optional CI docs-only path classifier."""
from importlib.machinery import SourceFileLoader

SCOPE = SourceFileLoader("ci_change_scope", "tools/ci-change-scope.py").load_module()


def main():
    assert SCOPE.is_documentation_only(
        ["docs/setup.md", "docs/ar/setup.md", "site/index.html", "README.md", "CHANGELOG.md"]
    )
    assert SCOPE.is_documentation_only(["llms.txt", "llms-full.txt", "README.ar.md"])
    assert not SCOPE.is_documentation_only([])
    assert not SCOPE.is_documentation_only(["docs/setup.md", "tools/build-site.py"])
    assert not SCOPE.is_documentation_only(["tests/test-release-checks.py"])
    assert not SCOPE.is_documentation_only(["docs-notes/overview.md"])
    print("CI docs-only classifier runs optional job skips only for recognized docs paths")


if __name__ == "__main__":
    main()
