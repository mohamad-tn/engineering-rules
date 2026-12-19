#!/usr/bin/env python3
"""Check that every indexed rule has a localized why/good/bad example."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parent.parent
EDITIONS = {
    "en": ROOT / "skills/engineering-rules",
    "ar": ROOT / "skills/engineering-rules-ar",
}
problems = []
checks = 0


def check(condition, message):
    global checks
    checks += 1
    if not condition:
        problems.append(message)


def ids_from_rows(path, pattern):
    found = []
    for line in path.read_text(encoding="utf-8").splitlines():
        match = re.match(pattern, line)
        if match:
            found.append(match.group(1))
    return found


def cells_from_row(line):
    parts = line.strip().split("|")
    return [part.strip() for part in parts[1:-1]] if len(parts) >= 3 else []


def catalog_ids(base):
    rules = base / "references/rules-index.md"
    universal = ids_from_rows(rules, r"^\|\s*(U\d+)\s*\|")
    stack = ids_from_rows(rules, r"^\|\s*(S\d+)\s*\|")
    domain = ids_from_rows(base / "references/domain-optional.md", r"^\|\s*(D-[A-E]\d+)\s*\|")
    return universal + stack + domain


def example_rows(base):
    rows = {}
    folder = base / "references/rule-examples"
    paths = sorted(folder.glob("*.md"))
    paths.append(base / "references/domain-optional.md")
    for path in paths:
        for line in path.read_text(encoding="utf-8").splitlines():
            cells = cells_from_row(line)
            if cells and re.fullmatch(r"(?:U\d+|S\d+|D-[A-E]\d+)", cells[0]):
                rows.setdefault(cells[0], []).append((path.name, cells))
    return rows


catalog_by_lang = {lang: catalog_ids(base) for lang, base in EDITIONS.items()}
for lang, ids in catalog_by_lang.items():
    check(len(ids) == len(set(ids)), f"{lang}: duplicate rule IDs in catalogs")
    check(sum(rule_id.startswith("U") for rule_id in ids) == 21, f"{lang}: expected 21 universal rules")
    check(sum(rule_id.startswith("S") for rule_id in ids) == 15, f"{lang}: expected 15 stack rules")
    for module, expected_count in zip("ABCDE", (5, 5, 7, 4, 4)):
        check(sum(rule_id.startswith(f"D-{module}") for rule_id in ids) == expected_count,
              f"{lang}: expected {expected_count} optional rules in module {module}")
check(set(catalog_by_lang["en"]) == set(catalog_by_lang["ar"]), "English and Arabic catalog IDs differ")

example_by_lang = {}
for lang, base in EDITIONS.items():
    rows = example_rows(base)
    example_by_lang[lang] = rows
    expected = set(catalog_by_lang[lang])
    actual = set(rows)
    check(actual == expected, f"{lang}: examples missing={sorted(expected - actual)} extra={sorted(actual - expected)}")
    for rule_id in sorted(expected & actual):
        entries = rows[rule_id]
        check(len(entries) == 1, f"{lang}: {rule_id} appears {len(entries)} times in examples")
        for filename, cells in entries:
            needed = cells[2:5] if rule_id.startswith(("U", "S")) else cells[2:5]
            check(len(cells) >= 5 and all(needed), f"{lang}: {rule_id} in {filename} lacks why/good/bad")

for lang, base in EDITIONS.items():
    index = base / "references/rule-examples.md"
    text = index.read_text(encoding="utf-8")
    for target in re.findall(r"\]\(([^)#]+\.md)\)", text):
        check((index.parent / target).is_file(), f"{lang}: broken example-index link: {target}")
    for relative in ("SKILL.md", "references/rules-index.md"):
        check("rule-examples.md" in (base / relative).read_text(encoding="utf-8"), f"{lang}: {relative} does not link to rule examples")

if problems:
    for problem in problems:
        print("FAIL", problem)
    print(f"FAIL rule-example coverage: {checks} checks, {len(problems)} problem(s)")
    sys.exit(1)

print(f"PASS rule-example coverage: {checks} checks, {len(catalog_by_lang['en'])} rules per language")
