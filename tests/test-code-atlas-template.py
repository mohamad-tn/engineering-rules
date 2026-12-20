#!/usr/bin/env python3
"""Verify Code Atlas stays an optional companion with zero inbound Action template."""
from __future__ import annotations

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
EN = ROOT / "skills/engineering-rules"
AR = ROOT / "skills/engineering-rules-ar"
failures = []


def check(condition: bool, message: str) -> None:
    if not condition:
        failures.append(message)


for language, folder in (("English", EN), ("Arabic", AR)):
    check(
        not (folder / "templates/code-atlas-boundaries.yml").exists(),
        f"{language} skill ships no runnable third-party code-atlas-boundaries.yml template",
    )
    for path in folder.rglob("*"):
        if path.is_file():
            text = path.read_text(encoding="utf-8", errors="ignore")
            check(
                "uses: mohamad-tn/code-atlas" not in text,
                f"{language} skill file {path.relative_to(folder)} has no inbound third-party Code Atlas Action dependency",
            )

project_gates = (EN / "templates/project-gates.yml").read_text(encoding="utf-8")
installer = (EN / "scripts/install.sh").read_text(encoding="utf-8")
check("code-atlas" not in project_gates.lower(), "default project-gates workflow stays independent")
check(
    "code-atlas-boundaries.yml" not in installer,
    "installer neither copies nor enables any Code Atlas workflow",
)
for language, folder in (("English", EN), ("Arabic", AR)):
    doc = (folder / "references/code-atlas-boundaries.md").read_text(encoding="utf-8").lower()
    localized_optional = ("does not install" in doc or "does not add" in doc) if language == "English" else "لا يضيف" in doc
    localized_comment = "comment" in doc if language == "English" else "تعليق" in doc
    localized_pin = "commit sha" in doc
    check(
        "pull-requests: write" in doc and localized_comment and localized_optional and localized_pin,
        f"{language} reference explains permission, comment side effect, optionality, and self-pinning",
    )

if failures:
    for item in failures:
        print(f"  FAIL  code-atlas boundary companion: {item}")
    sys.exit(1)
print("  PASS  code-atlas boundary companion (zero inbound third-party Action template)")
