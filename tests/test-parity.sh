#!/usr/bin/env bash
# The Arabic edition must mirror the English one: same files, rule IDs and versions;
# same scripts (byte for byte), sections, tables and code blocks. Only prose is translated.
# shellcheck disable=SC2181
set -uo pipefail

# This script needs bash 4 or newer. macOS ships bash 3.2: use a newer one if it is installed.
if (( ${ER_BASH_MAJOR:-${BASH_VERSINFO[0]}} < 4 )); then
  for _b in /opt/homebrew/bin/bash /usr/local/bin/bash; do
    [[ -x "$_b" ]] && ER_BASH_MAJOR=5 exec "$_b" "$0" "$@"
  done
  echo "engineering-rules: this script needs bash 4 or newer (macOS: brew install bash)." >&2
  exit 2
fi
# shellcheck source=lib.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

echo "== arabic edition parity"
bash "$REPO_ROOT/tools/sync-ar.sh" --check || { echo "  FAIL  non-translated Arabic files are out of sync"; exit 1; }
python3 - "$REPO_ROOT" <<'PY'
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
en, ar = root / "skills/engineering-rules", root / "skills/engineering-rules-ar"
problems, checks = [], 0

def files(base):
    return sorted(p.relative_to(base).as_posix() for p in base.rglob("*") if p.is_file())

def check(cond, msg):
    global checks
    checks += 1
    if not cond:
        problems.append(msg)

fe, fa = files(en), files(ar)
check(fe == fa, f"file lists differ: only-en={sorted(set(fe)-set(fa))[:5]} only-ar={sorted(set(fa)-set(fe))[:5]}")

def read_text(path):
    return path.read_text(encoding="utf-8") if path.is_file() else ""

version_en = read_text(en / "VERSION").strip()
version_ar = read_text(ar / "VERSION").strip()
version_re = re.compile(r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)")
check(bool(version_re.fullmatch(version_en)) and version_en == version_ar,
      f"VERSION differs or is invalid: en={version_en!r} ar={version_ar!r}")

def declared_rule_ids(path):
    return [m.group(1) for line in read_text(path).splitlines()
            if (m := re.match(r"\|\s*([A-Z][A-Z0-9]*\d+)\s*\|", line))]

ids_en = declared_rule_ids(en / "references/rules-index.md")
ids_ar = declared_rule_ids(ar / "references/rules-index.md")
check(bool(ids_en) and ids_en == ids_ar and len(ids_en) == len(set(ids_en)),
      f"rule IDs differ or repeat: en={ids_en} ar={ids_ar}")

def skill_frontmatter_version(path):
    text = read_text(path)
    match = re.search(r"(?m)^[ \t]+version:\s*[\"']?([^\"'\s]+)[\"']?\s*$", text)
    return match.group(1) if match and version_re.fullmatch(match.group(1)) else ""

check(skill_frontmatter_version(en / "SKILL.md") == version_en
      and skill_frontmatter_version(ar / "SKILL.md") == version_ar,
      "SKILL.md frontmatter versions do not match their VERSION files")

# Translated, tool-facing prose files: everything else must be byte-identical.
TEXT = (".md", ".mdc")
for f in fe:
    if f.endswith(TEXT) or f not in fa:
        continue
    check((en / f).read_bytes() == (ar / f).read_bytes(), f"not identical: {f}")

def blocks(t):
    return re.findall(r"^```[a-z]*\n(.*?)^```", t, re.S | re.M)

def stats(t):
    t = re.sub(r"<!-- rtl -->|</?div[^>]*>", "", t)
    return dict(h2=len(re.findall(r"^## ", t, re.M)), h3=len(re.findall(r"^### ", t, re.M)),
                rows=len(re.findall(r"^\|", t, re.M)), boxes=len(re.findall(r"^- \[ \]", t, re.M)),
                blocks=len(blocks(t)))

# code blocks that hold translated text (not code) are allowed to differ
ALLOWED = {"templates/PULL_REQUEST_TEMPLATE.md"}
pairs = [(en / f, ar / f, f) for f in fe if f.endswith(".md") and f in fa]
pairs += [(root / "README.md", root / "README.ar.md", "README")]
pairs += [(root / "ROADMAP.md", root / "ROADMAP.ar.md", "ROADMAP")]
pairs += [(root / "ACCESSIBILITY.md", root / "ACCESSIBILITY.ar.md", "ACCESSIBILITY")]
pairs += [(root / "docs" / p.name, p, f"docs/{p.name}") for p in sorted((root / "docs/ar").glob("*.md"))]
for e, a, name in pairs:
    if not e.exists():
        problems.append(f"no English counterpart for {name}")
        continue
    te, ta = e.read_text(encoding="utf-8"), a.read_text(encoding="utf-8")
    se, sa = stats(te), stats(ta)
    if name.endswith("rules-index.md"):
        pass
    check(se == sa, f"structure differs in {name}: en={se} ar={sa}")
    if name not in ALLOWED and name not in ("SKILL.md",) and name != "templates/agents/CLAUDE.md":
        # a mermaid diagram carries translated labels; every other code block must be identical
        be = [b for b in blocks(te) if not b.lstrip().startswith("flowchart")]
        # Normalise only the Arabic skill path and CLI slug; all other code stays exact.
        ba = [b.replace("skills/engineering-rules-ar/", "skills/engineering-rules/").replace("--skill engineering-rules-ar", "--skill engineering-rules") for b in blocks(ta) if not b.lstrip().startswith("flowchart")]
        diff = [i for i, (x, y) in enumerate(zip(be, ba)) if x.strip() != y.strip()]
        check(not diff, f"code blocks differ in {name}: {diff}")
    if not name.startswith("templates/agents/") and name != "templates/CHANGELOG.md" and not name.endswith("/CHANGELOG.md"):
        check("<!-- rtl -->" in ta, f"missing RTL wrapper: {name}")

# the English docs must all exist in Arabic
for p in sorted((root / "docs").glob("*.md")):
    check((root / "docs/ar" / p.name).exists(), f"missing Arabic doc: docs/ar/{p.name}")
# frontmatter names
check(re.search(r"^name: engineering-rules$", (en / "SKILL.md").read_text(), re.M) is not None, "English SKILL name")
check(re.search(r"^name: engineering-rules-ar$", (ar / "SKILL.md").read_text(encoding="utf-8"), re.M) is not None, "Arabic SKILL name")
en_pr = (en / "templates/PULL_REQUEST_TEMPLATE.md").read_text(encoding="utf-8")
ar_pr = (ar / "templates/PULL_REQUEST_TEMPLATE.md").read_text(encoding="utf-8")
check(all(s in en_pr for s in ("exact test command", "required setup", "`SKIP`", "`NOT RUN`", "agreed scope", "do not remove assertions")), "English PR evidence checklist")
check(all(s in ar_pr for s in ("أمر الاختبار الدقيق", "إعداده المطلوب", "`SKIP`", "`NOT RUN`", "النطاق المتفق عليه", "لا تحذف تأكيدات")), "Arabic PR evidence checklist")
for pr in problems:
    print("  FAIL ", pr)
print(f"  {'FAIL' if problems else 'PASS'}  parity: {checks} checks, {len(problems)} problem(s)")
sys.exit(1 if problems else 0)
PY
if [[ $? -eq 0 ]]; then ok "english and arabic editions mirror each other"; else bad "parity"; fi
summary
