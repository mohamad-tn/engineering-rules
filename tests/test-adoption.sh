#!/usr/bin/env bash
# shellcheck disable=SC2015,SC2016
# Real-world adoption: legacy repositories (messy docs, old secrets in history, a
# `master` default branch) and machine-readable output for agents.
set -uo pipefail
# shellcheck source=lib.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
export TOOLS_DIR="${TOOLS_DIR:-${HOME}/.cache/engineering-rules-skill/tools}"
INSTALL="${SKILL}/scripts/install.sh"
commit() { git -C "$1" add -A && git -C "$1" -c user.email=t@example.com -c user.name=T commit -q -m "$2"; }

echo "== legacy repository: changed docs pass without linting untouched legacy Markdown"
repo="$(mktemp -d)"
printf '# Old docs\n\n### skipped a heading level\n\n```\nno language on this fence\n```\n' >"$repo/LEGACY.md"
printf '# Project\n' >"$repo/README.md"
cp -a "${FIXTURES}/go/good/." "$repo/"
printf '\nnode_modules/\n' >>"$repo/.gitignore"
git -C "$repo" init -q -b master
commit "$repo" "legacy state"
bash "$INSTALL" --target "$repo" --stack go --profile standard --org acme --project shop --yes >/dev/null 2>&1
git -C "$repo" update-ref refs/remotes/origin/master HEAD
commit "$repo" "chore: adopt engineering rules"
git -C "$repo" update-ref refs/remotes/origin/master HEAD
git -C "$repo" checkout -q -b feat/x
printf 'package main\n\n// Doc.\nfunc Sub(a, b int) int { return a - b }\n' >"$repo/sub.go"
cat >"$repo/CHANGELOG.md" <<'CHANGELOG'
# Changelog

## Unreleased

- Added: sub.
CHANGELOG
cat >"$repo/docs/README.md" <<'DOCS'
# Documentation

More.
DOCS
commit "$repo" "feat: add sub"
base="$(git -C "$repo" rev-parse origin/master)"; head="$(git -C "$repo" rev-parse HEAD)"
(cd "$repo" && BASE_SHA="$base" HEAD_SHA="$head" PR_TITLE="feat: add sub" PR_LABELS_JSON="[]" bash .github/scripts/docs-check.sh . >/tmp/dc-changed.out 2>&1); rc=$?
if [[ "$rc" == 0 ]]; then
  ok "changed docs pass while malformed legacy Markdown remains untouched"
elif grep -qiE 'lychee is not available|pinned downloads support|could not be downloaded|no network' /tmp/dc-changed.out; then
  skipped "changed-docs integration (lychee is unavailable in this environment)"
else
  bad "changed docs check rc=$rc"; cat /tmp/dc-changed.out >&2
fi
(cd "$repo" && DOCS_LINT_SCOPE=all BASE_SHA="$base" HEAD_SHA="$head" PR_TITLE="feat: add sub" PR_LABELS_JSON="[]" bash .github/scripts/docs-check.sh . >/tmp/dc-all.out 2>&1); rc=$?
if [[ "$rc" != 0 ]] && grep -q "LEGACY.md" /tmp/dc-all.out; then ok "DOCS_LINT_SCOPE=all does lint the old files"; else bad "scope all rc=$rc"; tail -n 8 /tmp/dc-all.out >&2; fi
if command -v go >/dev/null 2>&1; then
  out="$(cd "$repo" && STACK_SKIP_GATES=audit bash .github/scripts/local-proof.sh --title "feat: add sub" 2>&1)"; rc=$?
  if [[ "$rc" == 0 ]] && grep -q "| docs-check .*PASS" <<<"$out"; then ok "local-proof detects the master default branch"
  elif grep -qiE 'gitleaks not installed|lychee is not available|pinned downloads support|could not be downloaded|no network' <<<"$out"; then
    skipped "local-proof branch-detection integration (a pinned tool is unavailable on this platform)"
  else
    bad "legacy local-proof rc=$rc"; printf '%s\n' "$out" | tail -n 25 >&2
  fi
else
  skipped "local-proof branch-detection integration (Go fixture needs go)"
fi

echo "== legacy history: old secrets can be handled explicitly, never silently"
sec="$(mktemp -d)"
printf '# demo\n' >"$sec/README.md"
printf 'API=x\n' >"$sec/.env"
git -C "$sec" init -q -b main
commit "$sec" "oops: committed a .env"
git -C "$sec" rm -q --cached .env && rm "$sec/.env" && commit "$sec" "remove .env"
bash "$INSTALL" --target "$sec" --stack none --yes >/dev/null 2>&1
commit "$sec" "chore: adopt engineering rules"
adopt="$(git -C "$sec" rev-parse HEAD)"
scan_out="$(cd "$sec" && bash .github/scripts/gitleaks-scan.sh .gitleaks.toml 2>&1)"; scan_rc=$?
if [[ "$scan_rc" == 1 ]] && grep -qE '(^|[[:space:]])\.env([[:space:]]|$)' <<<"$scan_out"; then
  ok "the full-history scan still catches the old .env"
  scan_from_out="$(cd "$sec" && SECRET_SCAN_FROM="$adopt" bash .github/scripts/gitleaks-scan.sh .gitleaks.toml 2>&1)"; scan_from_rc=$?
  if [[ "$scan_from_rc" == 0 ]] && grep -q "SECRET_SCAN_FROM" <<<"$scan_from_out"; then ok "SECRET_SCAN_FROM scans only newer commits and says so loudly"; else bad "scan-from rc=$scan_from_rc"; tail -n 5 <<<"$scan_from_out" >&2; fi
elif grep -qiE 'pinned downloads support|not on PATH and no pin is set|could not resolve|failed to connect|exec format error|no network' <<<"$scan_out"; then
  skipped "history scan (gitleaks is unavailable or could not be downloaded on this environment)"
  skipped "SECRET_SCAN_FROM integration (gitleaks is unavailable or could not be downloaded on this environment)"
else
  bad "full-history scan did not report the expected .env finding (rc=$scan_rc)"; tail -n 10 <<<"$scan_out" >&2
fi

# A successful-looking scan that reports no commits is not proof of a clean
# repository when the selected history is non-empty.
mock_gitleaks="$sec/mock-gitleaks"
cat >"$mock_gitleaks" <<'MOCK'
#!/usr/bin/env bash
echo "0 commits scanned."
echo "no leaks found"
exit 0
MOCK
chmod +x "$mock_gitleaks"
mock_out="$(cd "$sec" && bash .github/scripts/gitleaks-scan.sh .gitleaks.toml "$mock_gitleaks" 2>&1)"; mock_rc=$?
if [[ "$mock_rc" != 0 ]] && grep -q "refusing to treat the scan as clean" <<<"$mock_out"; then
  ok "a zero-commit success is rejected when the selected history is non-empty"
else
  bad "zero-commit scan was not rejected (rc=$mock_rc)"; tail -n 8 <<<"$mock_out" >&2
fi

echo "== internal tooling manifests are not application stacks"
tooling_repo="$(mktemp -d)"
mkdir -p "$tooling_repo/.github/scripts/npm-tooling/renovate"
printf '{"name":"locked-tool","dependencies":{"renovate":"45.14.2"}}\n' >"$tooling_repo/.github/scripts/npm-tooling/renovate/package.json"
detected="$(bash "${SKILL}/scripts/stack-gates.sh" --root "$tooling_repo" --list 2>&1)"; detect_rc=$?
if [[ "$detect_rc" == 3 ]] && grep -q "no supported stack found" <<<"$detected"; then ok "internal locked npm tooling is not detected as a Node project"; else bad "internal npm tooling was detected as a project"; printf '%s\n' "$detected" >&2; fi
rm -rf "$tooling_repo"

echo "== machine-readable output for agents"
sanitizer="${SKILL}/scripts/markdown-sanitize.mjs"
hostile_field="$(printf 'bad | `value` <script> %0900d' 0)"
safe_report="$(printf 'node\t.\ttest\tFAIL\t%s\n' "$hostile_field" | node "$sanitizer" stack-report 'test|`')"
if [[ "$safe_report" == *'&#124;'* && "$safe_report" == *'&#96;'* && "$safe_report" == *'&lt;script&gt;'* \
  && "$safe_report" != *"$hostile_field"* && ${#safe_report} -lt 9000 ]]; then
  ok "stack report escapes Markdown injection and caps untrusted fields"
else
  bad "stack report did not escape or cap hostile fields"; printf '%s\n' "$safe_report" | head -n 8 >&2
fi
large_report="$(for _ in {1..100}; do printf 'node\t.\ttest\tFAIL\t%s\n' "$(printf 'x%.0s' {1..512})"; done | node "$sanitizer" stack-report test)"
if [[ ${#large_report} -le 20020 && "$large_report" == *'[truncated]'* ]]; then
  ok "complete stack reports have a hard output cap"
else
  bad "complete stack report exceeded its output cap"
fi
hostile_block="$(printf '```\n# injected heading\n%s\n' "$(printf 'x%.0s' {1..9000})" | node "$sanitizer" block)"
if [[ "$hostile_block" != *'```'* && ${#hostile_block} -le 8100 ]]; then
  ok "tool-output blocks neutralize fences and cap rendered output"
else
  bad "tool-output block was not safely bounded"
fi
multiline_block="$(seq 1 50 | sed 's/^/line/' | node "$sanitizer" block)"
if [[ "$multiline_block" == *$'\n'* && "$multiline_block" == *"line12"* && "$multiline_block" != *"line11"* ]]; then
  ok "tool-output blocks preserve line breaks and retain only the last 40 lines"
else
  bad "tool-output block did not preserve its bounded line structure"
fi
dir="$(fixture_copy node/bad)"
json="$(STACK_ONLY=lint,test STACK_CMD_LINT=true STACK_CMD_TEST=false STACK_REQUIRE=test bash "${SKILL}/scripts/stack-gates.sh" --root "$dir" --json 2>/dev/null)"; json_rc=$?
if [[ "$json_rc" == 1 ]] && node -e 'const j=JSON.parse(require("fs").readFileSync(0,"utf8")); const p=j.projects.find(p=>p.engine==="node" && p.dir==="."); process.exit(j.ok===false && j.failed.some(g=>g.engine==="node" && g.dir==="." && g.gate==="test") && p && p.gates.some(g=>g.gate==="test" && g.status==="FAIL") && p.gates.some(g=>g.gate==="lint" && g.status==="PASS") ? 0 : 1)' <<<"$json"; then ok "stack-gates --json identifies the failed test and passing lint"; else bad "stack-gates --json"; echo "$json" | head -n 12 >&2; fi
normal="$(STACK_ONLY=lint,test STACK_CMD_LINT=true STACK_CMD_TEST=false STACK_REQUIRE=test bash "${SKILL}/scripts/stack-gates.sh" --root "$dir" 2>&1)"; normal_rc=$?
quiet="$(STACK_ONLY=lint,test STACK_CMD_LINT=true STACK_CMD_TEST=false STACK_REQUIRE=test bash "${SKILL}/scripts/stack-gates.sh" --root "$dir" --quiet 2>&1)"; quiet_rc=$?
if [[ "$normal_rc" == 1 && "$quiet_rc" == 1 ]] && grep -qE "^  lint +PASS" <<<"$normal" && ! grep -qE "^  lint +PASS" <<<"$quiet" && grep -qE "^  test +FAIL" <<<"$quiet"; then ok "--quiet hides a selected passing gate and keeps the failed test"; else bad "--quiet"; fi
pj_log="$(mktemp)"
pj="$(cd "$repo" && STACK_SKIP_GATES=audit bash .github/scripts/local-proof.sh --title "feat: add sub" --json 2>"$pj_log")"
if node -e 'const j=JSON.parse(require("fs").readFileSync(0,"utf8")); process.exit(typeof j.ok==="boolean" && j.gates.some(g=>g.gate==="Stack gates") ? 0 : 1)' <<<"$pj"; then ok "local-proof --json is valid JSON"; else bad "local-proof --json"; echo "$pj" | head -n 8 >&2; tail -n 30 "$pj_log" >&2; fi
rm -f "$pj_log"
summary
