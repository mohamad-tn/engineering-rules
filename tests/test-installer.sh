#!/usr/bin/env bash
# Installer, doctor and local-proof tests: adopt the rules in throw-away
# repositories and check the result end to end.
# shellcheck disable=SC2015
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
INSTALL="${SKILL}/scripts/install.sh"
export TOOLS_DIR="${TOOLS_DIR:-${HOME}/.cache/engineering-rules-skill/tools}"

new_repo() { # <fixture or empty>
  local t
  t="$(mktemp -d)"
  if [[ -n "${1:-}" ]]; then cp -a "${FIXTURES}/$1/." "$t/"; else echo "# demo" >"$t/README.md"; fi
  git_init "$t"
  printf '%s\n' "$t"
}

echo "== installer"
repo="$(new_repo go/good)"
preview_repo="$(new_repo '')"
out="$(bash "$INSTALL" --target "$preview_repo" --stack none 2>&1)"; rc=$?
if [[ "$rc" == 0 ]] && grep -q 'planned file operations:' <<<"$out" && grep -q 'create AGENTS.md' <<<"$out" \
  && grep -q 'Preview only: no files were changed' <<<"$out" && [[ ! -e "$preview_repo/AGENTS.md" && ! -e "$preview_repo/.github" ]]; then
  ok "default installer run lists file operations and changes nothing"
else
  bad "default installer preview did not remain read-only (rc=$rc)"; echo "$out" >&2
fi
out="$(bash "$INSTALL" --target "$repo" --org acme --project shop --owner jane --yes 2>&1)"; rc=$?
[[ "$rc" == 0 ]] && ok "install into a Go repository" || { bad "install rc=$rc"; echo "$out" >&2; }
for f in AGENTS.md CLAUDE.md .cursor/rules/engineering-rules.mdc .github/copilot-instructions.md GEMINI.md \
  .github/workflows/project-gates.yml .github/workflows/stack-go.yml .github/CODEOWNERS .gitleaks.toml \
  .github/engineering-rules.env .github/scripts/stack-gates.sh .github/scripts/ensure-npm-tool.sh \
  .github/scripts/stacks/go.sh docs/docs-map.yml; do
  [[ -e "$repo/$f" ]] && ok "installed ${f}" || bad "missing ${f}"
done
[[ ! -e "$repo/.github/scripts/npm-tooling" ]] && ok "no npm lockfiles are shipped into the adopting repository" || bad "npm-tooling lockfiles were installed"
[[ ! -e "$repo/.github/workflows/stack-node.yml" ]] && ok "only the detected stack workflow is installed" || bad "unexpected node workflow"
grep -q "@jane" "$repo/.github/CODEOWNERS" && ! grep -rq '<owner>' "$repo/.github/CODEOWNERS" && ok "placeholders filled (<owner>)" || bad "owner placeholder"
grep -q 'local>acme/shop//renovate/default' "$repo/renovate.json" && ok "placeholders filled (<org>, <project>)" || bad "org/project placeholder"
[[ -x "$repo/.github/scripts/local-proof.sh" ]] && ok "scripts are executable" || bad "scripts not executable"

# idempotent: a second run keeps edited files
echo "# my own rules" >"$repo/AGENTS.md"
out="$(bash "$INSTALL" --target "$repo" 2>&1)"
grep -q "# my own rules" "$repo/AGENTS.md" && ok "second run never overwrites existing files" || bad "overwrote AGENTS.md"
grep -q "kept (already existed)" <<<"$out" && ok "report lists kept files" || bad "no kept report"
before_force_preview="$(sha256sum "$repo/AGENTS.md" | cut -d' ' -f1)"
out="$(bash "$INSTALL" --target "$repo" --force --dry-run 2>&1)"; rc=$?
if [[ "$rc" == 0 ]] && grep -q 'replace AGENTS.md' <<<"$out" && grep -q 'Preview only: no files were changed' <<<"$out" \
  && [[ "$(sha256sum "$repo/AGENTS.md" | cut -d' ' -f1)" == "$before_force_preview" ]]; then
  ok "--force --dry-run previews exact replacements without writing"
else
  bad "forced replacement preview was not read-only or complete (rc=$rc)"; printf '%s\n' "$out" >&2
fi
out="$(bash "$INSTALL" --target "$repo" --force 2>&1)"; rc=$?
[[ "$rc" == 2 ]] && grep -q -- "--force writes require --yes" <<<"$out" && ok "--force without --yes or --dry-run is rejected" || bad "--force accepted without explicit opt-in"
bash "$INSTALL" --target "$repo" --force --yes >/dev/null 2>&1
grep -q "# my own rules" "$repo/AGENTS.md" && bad "--force did not overwrite" || ok "--force overwrites after explicit opt-in"

# dry run
dry="$(new_repo '')"
bash "$INSTALL" --target "$dry" --dry-run >/dev/null 2>&1
[[ ! -e "$dry/AGENTS.md" && ! -d "$dry/.github" ]] && ok "--dry-run changes nothing" || bad "dry run wrote files"

# Smart init: preview stack-based selection without writes by default, then apply it on explicit --yes.
smart_empty="$(new_repo '')"
out="$(bash "$INSTALL" --target "$smart_empty" --profile auto 2>&1)"; rc=$?
if [[ "$rc" == 0 ]] && grep -q "smart profile selected: lite: no supported stack detected or selected" <<<"$out" \
  && grep -q "Preview only: no files were changed" <<<"$out" \
  && grep -q "create .github/engineering-rules.env" <<<"$out" \
  && [[ ! -e "$smart_empty/AGENTS.md" && ! -e "$smart_empty/.github" ]]; then
  ok "smart init previews lite for a repository with no supported stack and writes nothing without --yes"
else
  bad "smart init no-stack preview (rc=$rc)"; printf '%s\n' "$out" >&2
fi
smart_empty_apply="$(new_repo '')"
out="$(bash "$INSTALL" --target "$smart_empty_apply" --profile auto --yes 2>&1)"; rc=$?
if [[ "$rc" == 0 ]] && grep -q '^STACK_REQUIRE=deps,test$' "$smart_empty_apply/.github/engineering-rules.env" \
  && grep -q 'profile: lite' <<<"$out"; then
  ok "smart init applies the lite profile when no supported stack is detected"
else
  bad "smart init lite apply (rc=$rc)"; printf '%s\n' "$out" >&2
fi
smart_go="$(new_repo go/good)"
out="$(bash "$INSTALL" --target "$smart_go" --profile auto --dry-run 2>&1)"; rc=$?
if [[ "$rc" == 0 ]] && grep -q "smart profile selected: standard: detected or selected stack(s): go" <<<"$out" \
  && grep -q "create .github/workflows/stack-go.yml" <<<"$out" \
  && [[ ! -e "$smart_go/AGENTS.md" && ! -e "$smart_go/.github" ]]; then
  ok "smart init previews standard and Go workflow for a detected Go stack"
else
  bad "smart init Go preview (rc=$rc)"; printf '%s\n' "$out" >&2
fi
smart_apply="$(new_repo go/good)"
out="$(bash "$INSTALL" --target "$smart_apply" --profile auto --yes 2>&1)"; rc=$?
if [[ "$rc" == 0 ]] && grep -q '^STACK_REQUIRE=deps,test,build$' "$smart_apply/.github/engineering-rules.env" \
  && grep -q 'profile: standard' <<<"$out"; then
  ok "smart init applies the standard profile for a detected stack"
else
  bad "smart init apply (rc=$rc)"; printf '%s\n' "$out" >&2
fi
failing_skill="$(mktemp -d)"; failing_target="$(new_repo '')"
mkdir -p "$failing_skill/scripts"
cp "$INSTALL" "$failing_skill/scripts/install.sh"
cat >"$failing_skill/scripts/stack-gates.sh" <<'EOF'
#!/usr/bin/env bash
echo "injected stack detector failure" >&2
exit 23
EOF
out="$(bash "$failing_skill/scripts/install.sh" --target "$failing_target" --profile auto --yes 2>&1)"; rc=$?
if [[ "$rc" == 1 ]] && grep -q "automatic profile selection failed: stack detection exited 23" <<<"$out" \
  && grep -q "injected stack detector failure" <<<"$out" \
  && [[ ! -e "$failing_target/AGENTS.md" && ! -e "$failing_target/.github" ]]; then
  ok "smart init fails closed when stack detection errors and writes nothing"
else
  bad "smart init swallowed a stack-detection error (rc=$rc)"; printf '%s\n' "$out" >&2
fi
rm -rf "$failing_skill" "$failing_target" "$smart_empty" "$smart_empty_apply" "$smart_go" "$smart_apply"

# options
multi="$(new_repo '')"
bash "$INSTALL" --target "$multi" --layout member --stack none --agents claude,cursor --profile strict --yes >/dev/null 2>&1
grep -q '<org>/infra/.github/actions/secret-scan' "$multi/.github/workflows/project-gates.yml" && ok "--layout member installs the shared-gates workflow" || bad "member layout"
[[ -e "$multi/CLAUDE.md" && ! -e "$multi/GEMINI.md" ]] && ok "--agents limits the bridge files" || bad "agents option"
grep -q "STACK_STRICT=1" "$multi/.github/engineering-rules.env" && ok "--profile strict is applied" || bad "profile"
for preset in solo startup enterprise; do
  preset_repo="$(new_repo '')"
  preset_out="$(bash "$INSTALL" --target "$preset_repo" --stack none --preset "$preset" --yes 2>&1)"; rc=$?
  case "$preset" in
    solo) expected_profile=lite; expected_warn=600; expected_require=deps,test; expected_strict=0 ;;
    startup) expected_profile=standard; expected_warn=400; expected_require=deps,test,build; expected_strict=0 ;;
    enterprise) expected_profile=strict; expected_warn=300; expected_require=deps,test,build; expected_strict=1 ;;
  esac
  if [[ "$rc" == 0 ]] \
    && grep -q "^WARN_LINES=${expected_warn}$" "$preset_repo/.github/engineering-rules.env" \
    && grep -q "^STACK_REQUIRE=${expected_require}$" "$preset_repo/.github/engineering-rules.env" \
    && grep -q "^STACK_STRICT=${expected_strict}$" "$preset_repo/.github/engineering-rules.env" \
    && grep -q "profile: ${expected_profile}" <<<"$preset_out" \
    && grep -q "preset: ${preset} (maps to ${expected_profile})" <<<"$preset_out"; then
    ok "--preset ${preset} maps to ${expected_profile}"
  else
    bad "--preset ${preset} mapping (rc=$rc)"; echo "$preset_out" >&2
  fi
  rm -rf "$preset_repo"
done
invalid_preset="$(new_repo '')"
out="$(bash "$INSTALL" --target "$invalid_preset" --preset all 2>&1)"; rc=$?
if [[ "$rc" == 2 ]] && grep -q "unknown preset" <<<"$out" && [[ ! -e "$invalid_preset/.github" ]]; then
  ok "unknown preset is rejected before writing files"
else
  bad "unknown preset handling (rc=$rc)"; echo "$out" >&2
fi
conflict_preset="$(new_repo '')"
out="$(bash "$INSTALL" --target "$conflict_preset" --profile lite --preset solo 2>&1)"; rc=$?
if [[ "$rc" == 2 ]] && grep -q "mutually exclusive" <<<"$out" && [[ ! -e "$conflict_preset/.github" ]]; then
  ok "--profile and --preset cannot conflict"
else
  bad "profile/preset conflict handling (rc=$rc)"; echo "$out" >&2
fi
out="$(bash "$INSTALL" --target "$conflict_preset" --profile auto --preset solo --yes 2>&1)"; rc=$?
if [[ "$rc" == 2 ]] && grep -q "mutually exclusive" <<<"$out" && [[ ! -e "$conflict_preset/.github" ]]; then
  ok "--profile auto and --preset are mutually exclusive"
else
  bad "profile auto/preset conflict handling (rc=$rc)"; echo "$out" >&2
fi
preset_dry="$(new_repo '')"
out="$(bash "$INSTALL" --target "$preset_dry" --stack none --preset startup --dry-run 2>&1)"; rc=$?
if [[ "$rc" == 0 ]] && [[ ! -e "$preset_dry/.github" ]] \
  && grep -q "preset: startup (maps to standard)" <<<"$out"; then
  ok "--preset works in dry-run without writing files"
else
  bad "preset dry-run handling (rc=$rc)"; echo "$out" >&2
fi
kept_preset="$(new_repo '')"
mkdir -p "$kept_preset/.github"
printf 'WARN_LINES=123\n' >"$kept_preset/.github/engineering-rules.env"
out="$(bash "$INSTALL" --target "$kept_preset" --stack none --preset enterprise --yes 2>&1)"; rc=$?
if [[ "$rc" == 0 ]] && grep -q '^WARN_LINES=123$' "$kept_preset/.github/engineering-rules.env" \
  && grep -q 'kept .github/engineering-rules.env' <<<"$out"; then
  ok "preset preserves an existing profile file unless --force is used"
else
  bad "preset existing-file preservation (rc=$rc)"; echo "$out" >&2
fi
bash "$INSTALL" --target "$multi" --stack nonsense >/dev/null 2>&1 && bad "unknown stack accepted" || ok "unknown stack is rejected"
nx="$(new_repo nextjs/good)"
bash "$INSTALL" --target "$nx" --stack-configs --yes >/dev/null 2>&1
[[ -e "$nx/.github/workflows/stack-nextjs.yml" && -e "$nx/public-surface.yml" ]] && ok "next.js is detected; --stack-configs copies recommended configs" || bad "nextjs detection"
fl="$(new_repo flutter/good)"
bash "$INSTALL" --target "$fl" --yes >/dev/null 2>&1
grep -q "STACK_REQUIRE=deps,test" "$fl/.github/engineering-rules.env" && ok "flutter gets its own required-gate default" || bad "flutter defaults"

# A symlinked parent must never redirect writes outside the chosen target.
unsafe="$(new_repo '')"; outside="$(mktemp -d)"
mkdir -p "$unsafe/.github"
if ln -s "$outside" "$unsafe/.github/scripts" 2>/dev/null && [[ "$(readlink "$unsafe/.github/scripts" 2>/dev/null)" == "$outside" ]]; then
  out="$(bash "$INSTALL" --target "$unsafe" --stack none 2>&1)"; rc=$?
  if [[ "$rc" != 0 ]] && grep -q "refusing symlink in destination path" <<<"$out" && [[ -z "$(find "$outside" -mindepth 1 -print -quit)" ]]; then
    ok "installer refuses symlinked destination parents without writing outside target"
  else
    bad "installer followed symlink (rc=$rc)"; printf '%s\n' "$out" >&2
  fi
else
  rm -rf "$unsafe/.github/scripts"
  skipped "installer symlink protection (filesystem did not create a detectable symlink)"
fi
rm -rf "$unsafe" "$outside"

echo "== update (managed files refresh, your edits survive)"
upd="$(new_repo go/good)"
bash "$INSTALL" --target "$upd" --stack go --org acme --project shop --owner jane --yes >/dev/null 2>&1
[[ -f "$upd/.github/engineering-rules.manifest" ]] && grep -q ".github/scripts/stack-gates.sh" "$upd/.github/engineering-rules.manifest" && ok "install records a manifest of the files it owns" || bad "manifest"
newskill="$(mktemp -d)"
cp -a "${SKILL}/." "$newskill/"
# Simulate an older adopted install that lacks the pinned npm tool helper.
rm -f "$upd/.github/scripts/ensure-npm-tool.sh"
rm -rf "$upd/.github/scripts/npm-tooling"
echo "# v2 change" >>"$newskill/scripts/policy-gates.mjs"
echo "# v2 change" >>"$newskill/scripts/stacks/go.sh"
echo "# my own tweak" >>"$upd/.github/scripts/stacks/go.sh"
echo "# my own rules" >"$upd/AGENTS.md"
before_policy="$(sha256sum "$upd/.github/scripts/policy-gates.mjs" | cut -d' ' -f1)"
before_manifest="$(sha256sum "$upd/.github/engineering-rules.manifest" | cut -d' ' -f1)"
out="$(bash "$newskill/scripts/install.sh" --target "$upd" --update 2>&1)"; rc=$?
if [[ "$rc" == 0 ]] && grep -q 'planned file operations:' <<<"$out" \
  && grep -q 'update .github/scripts/policy-gates.mjs' <<<"$out" \
  && grep -q 'create .github/scripts/stacks/go.sh.new' <<<"$out" \
  && grep -q 'Preview only: no files were changed' <<<"$out" \
  && [[ "$(sha256sum "$upd/.github/scripts/policy-gates.mjs" | cut -d' ' -f1)" == "$before_policy" ]] \
  && [[ "$(sha256sum "$upd/.github/engineering-rules.manifest" | cut -d' ' -f1)" == "$before_manifest" ]] \
  && [[ ! -e "$upd/.github/scripts/stacks/go.sh.new" ]]; then
  ok "update preview lists exact operations without changing files"
else
  bad "update preview was not read-only or complete (rc=$rc)"; printf '%s\n' "$out" >&2
fi
out="$(bash "$newskill/scripts/install.sh" --target "$upd" --update --yes 2>&1)"; rc=$?
[[ "$rc" == 0 ]] && grep -q "v2 change" "$upd/.github/scripts/policy-gates.mjs" && ok "update refreshes a script you did not touch" || { bad "update refresh rc=$rc"; echo "$out" | tail -n 8 >&2; }
[[ -f "$upd/.github/scripts/ensure-npm-tool.sh" ]] && ok "update restores the pinned npm tool helper" || bad "update omitted the pinned npm tool helper"
grep -q "my own tweak" "$upd/.github/scripts/stacks/go.sh" && [[ -f "$upd/.github/scripts/stacks/go.sh.new" ]] && grep -q "CONFLICT" <<<"$out" && ok "update keeps a file you edited and writes the new version as .new" || bad "update conflict handling"
grep -q "my own rules" "$upd/AGENTS.md" && ok "update never touches AGENTS.md, docs or configs" || bad "update touched AGENTS.md"
grep -q "conflicts 1" <<<"$out" && ok "update reports a summary" || bad "update summary"
echo "# v3 change" >>"$newskill/scripts/policy-gates.mjs"
echo "# v3 change" >>"$newskill/scripts/stacks/go.sh"
before_policy="$(sha256sum "$upd/.github/scripts/policy-gates.mjs" | cut -d' ' -f1)"
before_candidate="$(sha256sum "$upd/.github/scripts/stacks/go.sh.new" | cut -d' ' -f1)"
before_manifest="$(sha256sum "$upd/.github/engineering-rules.manifest" | cut -d' ' -f1)"
out="$(bash "$newskill/scripts/install.sh" --target "$upd" --update --yes 2>&1)"; rc=$?
if [[ "$rc" == 2 ]] && grep -q "refusing to overwrite existing update candidate" <<<"$out" \
  && [[ "$(sha256sum "$upd/.github/scripts/policy-gates.mjs" | cut -d' ' -f1)" == "$before_policy" ]] \
  && [[ "$(sha256sum "$upd/.github/scripts/stacks/go.sh.new" | cut -d' ' -f1)" == "$before_candidate" ]] \
  && [[ "$(sha256sum "$upd/.github/engineering-rules.manifest" | cut -d' ' -f1)" == "$before_manifest" ]]; then
  ok "update refuses to overwrite an existing .new and makes no partial changes"
else
  bad "update overwrote .new or changed files before preflight completed (rc=$rc)"; echo "$out" >&2
fi
bash "$INSTALL" --target "$dry" --update --yes >/dev/null 2>&1; [[ $? -eq 2 ]] && ok "update without a manifest is refused with a clear message" || bad "update without manifest"
rm -rf "$newskill"

txn_source="$(mktemp -d)"; cp -a "${SKILL}/." "$txn_source/"
txn_target="$(new_repo go/good)"
bash "$INSTALL" --target "$txn_target" --stack go --yes >/dev/null 2>&1
echo "# transaction user edit" >>"$txn_target/.github/scripts/stacks/go.sh"
echo "# transaction update" >>"$txn_source/scripts/policy-gates.mjs"
echo "# transaction update" >>"$txn_source/scripts/stacks/go.sh"
txn_bin="$(mktemp -d)"
cat >"$txn_bin/cp" <<'EOF'
#!/usr/bin/env bash
case "${2:-}" in
  */.github/scripts/stacks/go.sh.new) echo "injected candidate copy failure" >&2; exit 73 ;;
esac
exec /bin/cp "$@"
EOF
chmod +x "$txn_bin/cp"
before_policy="$(sha256sum "$txn_target/.github/scripts/policy-gates.mjs" | cut -d' ' -f1)"
before_manifest="$(sha256sum "$txn_target/.github/engineering-rules.manifest" | cut -d' ' -f1)"
out="$(PATH="$txn_bin:$PATH" bash "$txn_source/scripts/install.sh" --target "$txn_target" --update --yes 2>&1)"; rc=$?
if [[ "$rc" == 73 ]] && grep -q "previous managed files and manifest were restored" <<<"$out" \
  && [[ "$(sha256sum "$txn_target/.github/scripts/policy-gates.mjs" | cut -d' ' -f1)" == "$before_policy" ]] \
  && [[ "$(sha256sum "$txn_target/.github/engineering-rules.manifest" | cut -d' ' -f1)" == "$before_manifest" ]] \
  && grep -q "transaction user edit" "$txn_target/.github/scripts/stacks/go.sh" \
  && [[ ! -e "$txn_target/.github/scripts/stacks/go.sh.new" ]]; then
  ok "failed update restores prior files and manifest without losing user edits"
else
  bad "failed update did not roll back completely (rc=$rc)"; echo "$out" >&2
fi
rm -rf "$txn_source" "$txn_target" "$txn_bin"

upd_unsafe="$(new_repo go/good)"; update_outside="$(mktemp -d)"
bash "$INSTALL" --target "$upd_unsafe" --stack go --yes >/dev/null 2>&1
rm -rf "$upd_unsafe/.github/scripts"
if ln -s "$update_outside" "$upd_unsafe/.github/scripts" 2>/dev/null && [[ "$(readlink "$upd_unsafe/.github/scripts" 2>/dev/null)" == "$update_outside" ]]; then
  out="$(bash "$INSTALL" --target "$upd_unsafe" --update 2>&1)"; rc=$?
  if [[ "$rc" != 0 ]] && grep -q "refusing symlink in destination path" <<<"$out" && [[ -z "$(find "$update_outside" -mindepth 1 -print -quit)" ]]; then
    ok "installer update refuses symlinked managed paths"
  else
    bad "installer update followed symlink (rc=$rc)"; printf '%s\n' "$out" >&2
  fi
else
  rm -rf "$upd_unsafe/.github/scripts"
  skipped "installer update symlink protection (filesystem did not create a detectable symlink)"
fi
rm -rf "$upd_unsafe" "$update_outside"

# ci-local: parse canonical SSH remote slugs and refuse uncommitted source/workflows before act.
ci_repo="$(new_repo '')"
git -C "$ci_repo" remote add origin ssh://git@github.com/acme/shop.git
git -C "$ci_repo" update-ref refs/remotes/origin/main HEAD
git -C "$ci_repo" checkout -q -b feature/ci-local
if command -v jq >/dev/null 2>&1; then
  slug_json="$(bash "${SKILL}/scripts/ci-local.sh" event "$ci_repo")"
  [[ "$(jq -r .repository.full_name <<<"$slug_json")" == "acme/shop" ]] && ok "ci-local parses ssh:// remotes into owner/repository" || bad "ci-local SSH slug"
  [[ "$(jq -r '(.pull_request | has("title") or has("body"))' <<<"$slug_json")" == "false" ]] && ok "ci-local event payload omits PR title and body" || bad "ci-local event leaked title or body"
else
  skipped "ci-local SSH slug (needs jq to build and inspect the event payload)"
fi
out="$(bash "${SKILL}/scripts/ci-local.sh" run "$ci_repo" 2>&1)"; rc=$?
[[ "$rc" != 0 ]] && grep -q -- "--trust-repo" <<<"$out" && ok "ci-local refuses workflow execution without --trust-repo" || bad "ci-local ran without --trust-repo"
echo "untracked" >"$ci_repo/untracked-source.txt"
out="$(bash "${SKILL}/scripts/ci-local.sh" run "$ci_repo" --trust-repo 2>&1)"; rc=$?
[[ "$rc" != 0 ]] && grep -q "tracked or untracked changes" <<<"$out" && ok "ci-local refuses untracked source before workflow execution" || bad "ci-local missed untracked files"
rm "$ci_repo/untracked-source.txt"
printf '\n.github/workflows/hidden.yml\n' >>"$ci_repo/.gitignore"
git -C "$ci_repo" add .gitignore && git -C "$ci_repo" -c user.email=t@example.com -c user.name=T commit -q -m "chore: ignore generated workflow"
mkdir -p "$ci_repo/.github/workflows"; echo 'name: hidden' >"$ci_repo/.github/workflows/hidden.yml"
out="$(bash "${SKILL}/scripts/ci-local.sh" run "$ci_repo" --trust-repo 2>&1)"; rc=$?
[[ "$rc" != 0 ]] && grep -q "ignored workflow file" <<<"$out" && ok "ci-local refuses ignored workflow injection" || bad "ci-local missed ignored workflows"
rm -rf "$ci_repo"

echo "== doctor"
out="$(cd "$repo" && bash .github/scripts/doctor.sh 2>&1)"; rc=$?
[[ "$rc" == 0 ]] && ok "doctor passes on a fresh install" || { bad "doctor rc=$rc"; echo "$out" >&2; }
grep -q "stacks detected: go" <<<"$out" && ok "doctor reports the detected stack" || bad "doctor stack report"
doctor_rel="${SKILL#"${REPO_ROOT}"/}/scripts/doctor.sh"
out="$(cd "$REPO_ROOT" && bash "$doctor_rel" "$repo" 2>&1)"; rc=$?
[[ "$rc" == 0 ]] && grep -q "doctor: ok" <<<"$out" && ok "doctor works from a relative source path with an external target" || { bad "doctor relative source path rc=$rc"; echo "$out" >&2; }
rm "$repo/.gitleaks.toml"
out="$(cd "$repo" && bash .github/scripts/doctor.sh 2>&1)"; rc=$?
[[ "$rc" == 1 ]] && grep -q "missing: .gitleaks.toml" <<<"$out" && ok "doctor fails when a required file is missing" || bad "doctor missing file rc=$rc"
fresh="$(new_repo '')"
bash "$INSTALL" --target "$fresh" --stack none --yes >/dev/null 2>&1
out="$(cd "$fresh" && bash .github/scripts/doctor.sh 2>&1)"
grep -q "placeholders still present" <<<"$out" && ok "doctor warns about unfilled placeholders" || bad "placeholder warning"
marker="$fresh/doctor-config-command-ran"
# shellcheck disable=SC2016  # Deliberately write literal shell syntax as config data.
printf '\nWARN_LINES=$(touch %s)\n' "$marker" >>"$fresh/.github/engineering-rules.env"
(cd "$fresh" && bash .github/scripts/doctor.sh >/dev/null 2>&1) || true
[[ ! -e "$marker" ]] && ok "doctor parses env data without executing shell expressions" || bad "doctor executed repository config"
cat >"$fresh/.github/scripts/stack-gates.sh" <<'EOF'
#!/usr/bin/env bash
echo "injected stack detection failure" >&2
exit 23
EOF
out="$(cd "$fresh" && bash .github/scripts/doctor.sh 2>&1)"; rc=$?
if [[ "$rc" == 1 ]] && grep -q "injected stack detection failure" <<<"$out" && grep -q "\[FAIL\] stack detection failed (stack-gates exit 23)" <<<"$out" && ! grep -q "no supported stack detected" <<<"$out"; then
  ok "doctor reports stack detection errors as failures"
else
  bad "doctor swallowed stack detection failure (rc=$rc)"; echo "$out" >&2
fi

base_probe="$(new_repo '')"
out="$(cd "$base_probe" && bash "${SKILL}/scripts/local-proof.sh" --base $'HEAD\n```' 2>&1)"; rc=$?
if [[ "$rc" == 2 ]] && grep -q -- "--base must be a hexadecimal commit SHA" <<<"$out"; then
  ok "local-proof rejects Markdown injection in --base"
else
  bad "local-proof accepted untrusted --base content (rc=$rc)"; printf '%s\n' "$out" >&2
fi
rm -rf "$base_probe"

e2e_edition() { # <install script> <label>
  local script="$1" label="$2" e2e out rc
  e2e="$(new_repo go/good)"
  bash "$script" --target "$e2e" --org acme --project shop --owner jane --stack go --yes >/dev/null 2>&1
  (cd "$e2e" && mkdir -p src docs/features && echo "# Core" >docs/features/core.md && sed -i.bak 's#src/<module>/\*\*#src/core/**#; s#docs/features/<module>.md#docs/features/core.md#' docs/docs-map.yml && rm -f docs/docs-map.yml.bak)
  git -C "$e2e" add -A && git -C "$e2e" -c user.email=t@example.com -c user.name=T commit -q -m "chore: adopt engineering rules"
  git -C "$e2e" update-ref refs/remotes/origin/main HEAD
  git -C "$e2e" checkout -q -b feat/x
  mkdir -p "$e2e/src/core" && echo "package core" >"$e2e/src/core/x.go"
  echo "More." >>"$e2e/docs/features/core.md"
  printf -- '- Added: core module.\n' >>"$e2e/CHANGELOG.md"
  git -C "$e2e" add -A && git -C "$e2e" -c user.email=t@example.com -c user.name=T commit -q -m "feat: add core"
  out="$(cd "$e2e" && STACK_SKIP_GATES=audit bash .github/scripts/local-proof.sh --title "feat: add core" 2>&1)"; rc=$?
  if [[ "$rc" == 0 ]] && grep -q "| Secret scan .*PASS" <<<"$out" && grep -q "| Stack gates .*PASS" <<<"$out" && grep -q "| docs-check .*PASS" <<<"$out"; then
    ok "${label}: local-proof passes (secret scan, docs-check, policy, size, stack gates)"
  elif grep -q "NOT RUN" <<<"$out" && grep -q "gitleaks\|network" <<<"$out"; then
    skipped "${label}: local-proof end to end (a tool could not be downloaded: no network)"
  else
    bad "${label}: local-proof end to end rc=$rc"; printf '%s\n' "$out" >&2
  fi
}

echo "== local-proof end to end (all gates in an adopted repository)"
e2e_edition "$INSTALL" "english edition"
echo "== arabic edition (right-to-left docs must pass the same gates)"
e2e_edition "${REPO_ROOT}/skills/engineering-rules-ar/scripts/install.sh" "arabic edition"
arabic="$(new_repo '')"
bash "${REPO_ROOT}/skills/engineering-rules-ar/scripts/install.sh" --target "$arabic" --stack none --yes >/dev/null 2>&1
grep -q "فحص الأسرار" "$arabic/AGENTS.md" && ok "arabic edition installs the Arabic AGENTS.md" || bad "arabic AGENTS.md"
grep -q 'dir="rtl"' "$arabic/AGENTS.md" && ok "installed Arabic docs carry the RTL wrapper" || bad "rtl wrapper"

summary
