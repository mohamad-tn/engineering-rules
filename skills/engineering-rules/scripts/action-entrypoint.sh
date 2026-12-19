#!/usr/bin/env bash
# Composite GitHub Action entrypoint. Inputs arrive only through ER_* env vars.
# The caller's workflow should check out full history before invoking this action.
set -euo pipefail

fail() {
  echo "::error::engineering-rules-action: $*" >&2
  exit 2
}

: "${GITHUB_ACTION_PATH:?GITHUB_ACTION_PATH is required}"
: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is required}"

case "${ER_PROFILE:-standard}" in
  lite | standard | strict) profile="${ER_PROFILE:-standard}" ;;
  *) fail "profile must be lite, standard, or strict" ;;
esac

action_path="$(cd "$GITHUB_ACTION_PATH" && pwd -P)" || fail "action path is unavailable"
workspace="$(cd "$GITHUB_WORKSPACE" && pwd -P)" || fail "workspace is unavailable"
skill="${action_path}/skills/engineering-rules"
templates="${skill}/templates"
profile_file="${skill}/scripts/profiles/${profile}.env"
[[ -f "${skill}/scripts/local-proof.sh" && -f "$profile_file" ]] || fail "action package is incomplete"
git -C "$workspace" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "workspace is not a Git repository"

base_sha="${ER_BASE_SHA:-}"
if [[ -n "$base_sha" ]]; then
  [[ "$base_sha" =~ ^[0-9a-fA-F]{40}$ ]] || fail "base-sha must be a 40-character commit SHA"
  git -C "$workspace" cat-file -e "${base_sha}^{commit}" 2>/dev/null || fail "base-sha is not available in the checkout; fetch full history"
fi
[[ "$(git -C "$workspace" rev-parse --is-shallow-repository)" != "true" ]] ||
  fail "full Git history is required; configure actions/checkout with fetch-depth: 0"

runtime_tmp="${RUNNER_TEMP:-${TMPDIR:-/tmp}}"
mkdir -p "$runtime_tmp"
old_umask="$(umask)"
umask 077
tmpdir="$(mktemp -d "${runtime_tmp%/}/engineering-rules-action.XXXXXX")" || fail "cannot create temporary action state"
umask "$old_umask"
trap 'rm -rf -- "$tmpdir"' EXIT

# Load repository overrides before profile defaults. load-env.sh accepts only
# KEY=VALUE lines and does not evaluate shell, so repository data is never sourced.
profile_env="${tmpdir}/engineering-rules.env"
if [[ -f "${workspace}/.github/engineering-rules.env" ]]; then
  cat "${workspace}/.github/engineering-rules.env" >"$profile_env"
fi
cat "$profile_file" >>"$profile_env"
export ENGINEERING_RULES_ENV="$profile_env"

# Keep downloaded tools and defaults tied to this immutable action revision;
# allow repository-owned documentation and Gitleaks config to remain authoritative.
export TOOL_PINS_FILE="${templates}/tool-pins.env"
if [[ -f "${workspace}/.gitleaks.toml" ]]; then
  export GITLEAKS_CONFIG="${workspace}/.gitleaks.toml"
else
  export GITLEAKS_CONFIG="${templates}/gitleaks.toml"
fi
if [[ -f "${workspace}/.github/docs-check/required-docs.json" ]]; then
  export DOCS_REQUIRED_FILE="${workspace}/.github/docs-check/required-docs.json"
else
  export DOCS_REQUIRED_FILE="${templates}/required-docs.json"
fi
if [[ -f "${workspace}/docs/docs-map.yml" ]]; then
  export DOCS_MAP_FILE="${workspace}/docs/docs-map.yml"
else
  export DOCS_MAP_FILE="${templates}/docs-map.yml"
fi
if [[ -f "${workspace}/.github/docs-check/.markdownlint.jsonc" ]]; then
  export DOCS_LINT_CONFIG="${workspace}/.github/docs-check/.markdownlint.jsonc"
else
  export DOCS_LINT_CONFIG="${templates}/markdownlint.jsonc"
fi
if [[ -f "${workspace}/.github/scripts/pr-size-exclude.txt" ]]; then
  export PR_SIZE_EXCLUDE_FILE="${workspace}/.github/scripts/pr-size-exclude.txt"
else
  export PR_SIZE_EXCLUDE_FILE="${templates}/pr-size-exclude.txt"
fi
if [[ -n "${GITHUB_REPOSITORY:-}" ]]; then
  export REPO_NAME="${GITHUB_REPOSITORY##*/}"
fi

# Validate labels as JSON string data and pass each as a distinct argv value.
# NUL delimiters preserve whitespace; no input is evaluated as shell code.
labels_file="${tmpdir}/labels.bin"
cat >"${tmpdir}/validate-labels.js" <<'NODE'
let labels;
try { labels = JSON.parse(process.env.ER_PR_LABELS_JSON || "[]"); }
catch { console.error("pr-labels-json must be a JSON array of strings"); process.exit(2); }
if (labels === null) labels = [];
if (!Array.isArray(labels) || labels.some((label) => typeof label !== "string" || label.length === 0)) {
  console.error("pr-labels-json must be a JSON array of non-empty strings");
  process.exit(2);
}
for (const label of labels) process.stdout.write(`${label}\0`);
NODE
if ! node "${tmpdir}/validate-labels.js" >"$labels_file"; then
  fail "invalid pr-labels-json input"
fi

args=()
[[ -z "$base_sha" ]] || args+=(--base "$base_sha")
[[ -z "${ER_PR_TITLE:-}" ]] || args+=(--title "$ER_PR_TITLE")
while IFS= read -r -d '' label; do args+=(--label "$label"); done <"$labels_file"

cd "$workspace"
bash "${skill}/scripts/local-proof.sh" "${args[@]}"
