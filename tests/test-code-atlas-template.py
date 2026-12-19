#!/usr/bin/env python3
"""Guard the Code Atlas companion workflow's pin, permissions, and opt-in status."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EN = ROOT / "skills/engineering-rules"
AR = ROOT / "skills/engineering-rules-ar"

def check(condition: bool, label: str) -> None:
    print(f"  {'PASS' if condition else 'FAIL'}  {label}")
    if not condition:
        raise SystemExit(1)


template = (EN / "templates/code-atlas-boundaries.yml").read_text(encoding="utf-8")
check(
    (AR / "templates/code-atlas-boundaries.yml").read_bytes()
    == (EN / "templates/code-atlas-boundaries.yml").read_bytes(),
    "Arabic workflow template is byte-identical",
)
check(
    "mohamad-tn/code-atlas@f45583c80f36aea57430122181ae9c72faf8b116 # v1.8.0" in template
    and "mohamad-tn/code-atlas@v1" not in template,
    "Code Atlas action is pinned to the verified full v1.8.0 commit",
)
check("check_boundaries: true" in template, "strict boundary checks are explicitly enabled")
check("fetch-depth: 0" in template, "full Git history is fetched for base comparison")
check(
    "contents: read" in template and "pull-requests: write" in template,
    "workflow declares read contents and documented PR-comment permission",
)
check("pull_request_target" not in template, "workflow uses no pull_request_target trigger")
project_gates = (EN / "templates/project-gates.yml").read_text(encoding="utf-8")
installer = (EN / "scripts/install.sh").read_text(encoding="utf-8")
check("code-atlas" not in project_gates.lower(), "default project-gates workflow stays independent")
check(
    "code-atlas-boundaries.yml" not in installer,
    "installer neither copies nor enables the optional workflow",
)
for language, folder in (("English", EN), ("Arabic", AR)):
    doc = (folder / "references/code-atlas-boundaries.md").read_text(encoding="utf-8").lower()
    localized_optional = ("does not install" in doc or "does not add" in doc) if language == "English" else "لا يضيفه" in doc
    localized_comment = "comment" in doc if language == "English" else "تعليق" in doc
    check("pull-requests: write" in doc and localized_comment and localized_optional,
          f"{language} reference explains permission, comment side effect, and optionality")
