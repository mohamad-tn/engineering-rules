#!/usr/bin/env bash
# One-command setup: copies the rules, gates, CI workflows and docs starters
# into a repository, fills the placeholders you give it, and never overwrites
# a file you already have (unless --force).
#
#   bash install.sh --target <repo dir> [options]
#
#   --profile lite|standard|strict|auto  how strict the gates are (default: standard)
#                                    auto: lite without a supported stack, standard otherwise
#                                    strict is never inferred; previews by default until --yes
#   --preset solo|startup|enterprise audience preset mapped to lite|standard|strict
#   --stack auto|none|<a,b,c>        stacks to set up CI for       (default: auto)
#                                    node nextjs react-native dotnet php flutter
#                                    python java go rust ruby
#   --layout single|member           single repository, or a member of a
#                                    multi-repository project that uses the shared
#                                    gates of an "infra" repository (default: single)
#   --agents all|none|<a,b>          bridge files: claude cursor copilot gemini windsurf
#                                    (default: all)
#   --org <name> --project <name> --owner <handle>
#                                    replace <org>, <project>, <owner> placeholders
#   --stack-configs                  also copy recommended tool configs (opt in)
#   --update                         refresh the scripts and workflows installed earlier
#                                    (never touches AGENTS.md, docs or configs; a file you
#                                    edited is kept and the new version is written as .new)
#   --yes                            apply the exact file operations shown by the default preview
#   --force                          replace existing files; writes require --yes (preview with --dry-run)
#   --dry-run                        print what would happen, change nothing
set -euo pipefail

# This script needs bash 4 or newer. macOS ships bash 3.2: use a newer one if it is installed.
if (( ${ER_BASH_MAJOR:-${BASH_VERSINFO[0]}} < 4 )); then
  for _b in /opt/homebrew/bin/bash /usr/local/bin/bash; do
    [[ -x "$_b" ]] && ER_BASH_MAJOR=5 exec "$_b" "$0" "$@"
  done
  echo "engineering-rules: this script needs bash 4 or newer (macOS: brew install bash)." >&2
  exit 2
fi

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
skill="$(cd "${here}/.." && pwd)"
target="" profile="standard" preset="" stack="auto" layout="single" agents="all" update=0
profile_explicit=0 preset_explicit=0
org="" project="" owner="" force=0 dry=0 yes=0 stack_configs=0 profile_reason=""

while (($#)); do
  case "$1" in
    --target) target="${2:?--target needs a directory}"; shift 2 ;;
    --profile) profile="${2:?--profile needs a value}"; profile_explicit=1; shift 2 ;;
    --preset) preset="${2:?--preset needs a value}"; preset_explicit=1; shift 2 ;;
    --stack) stack="${2:?}"; shift 2 ;;
    --layout) layout="${2:?}"; shift 2 ;;
    --agents) agents="${2:?}"; shift 2 ;;
    --org) org="${2:?}"; shift 2 ;;
    --project) project="${2:?}"; shift 2 ;;
    --owner) owner="${2:?}"; shift 2 ;;
    --stack-configs) stack_configs=1; shift ;;
    --yes) yes=1; shift ;;
    --force) force=1; shift ;;
    --update) update=1; shift ;;
    --dry-run) dry=1; shift ;;
    -h | --help) sed -n '2,25p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

if ((profile_explicit && preset_explicit)); then
  echo "--profile and --preset are mutually exclusive" >&2
  exit 2
fi
if ((preset_explicit)); then
  case "$preset" in
    solo) profile=lite ;;
    startup) profile=standard ;;
    enterprise) profile=strict ;;
    *) echo "unknown preset: ${preset} (solo, startup, enterprise)" >&2; exit 2 ;;
  esac
fi

[[ -n "$target" ]] || { echo "--target is required (see --help)" >&2; exit 2; }
[[ -d "$target" ]] || { echo "not a directory: ${target}" >&2; exit 2; }
case "$profile" in lite|standard|strict|auto) ;; *) echo "unknown profile: ${profile} (lite, standard, strict, auto)" >&2; exit 2 ;; esac
if [[ "$profile" != "auto" && ! -f "${skill}/scripts/profiles/${profile}.env" ]]; then
  echo "profile file is missing: ${profile}" >&2
  exit 2
fi
[[ "$update" != "1" || "$profile" != "auto" ]] || { echo "--profile auto is only available for a fresh install, not --update" >&2; exit 2; }
[[ "$layout" == "single" || "$layout" == "member" ]] || { echo "--layout must be single or member" >&2; exit 2; }
if ((force && !yes && !dry)); then echo "--force writes require --yes; preview replacements with --force --dry-run." >&2; exit 2; fi
preview=0
if ((!yes)); then dry=1; preview=1; elif ((dry)); then preview=1; fi
target="$(cd "$target" && pwd -P)"

created=() skipped=() installed_files=() planned_actions=()
version="$(cat "${skill}/VERSION" 2>/dev/null || echo unknown)"
manifest_rel=".github/engineering-rules.manifest"

sha_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi
}

# Do not follow repository-controlled symlinks while copying or updating. Check
# each component before mkdir/cp (including dangling links, for which -e is false).
ensure_safe_target_path() {
  local rel="$1" part cursor="$target"
  [[ "$rel" != /* ]] || { echo "refusing absolute destination path: ${rel}" >&2; return 2; }
  IFS='/' read -ra components <<<"$rel"
  for part in "${components[@]}"; do
    [[ -n "$part" && "$part" != . && "$part" != .. ]] || { echo "refusing unsafe destination path: ${rel}" >&2; return 2; }
    cursor="${cursor}/${part}"
    [[ ! -L "$cursor" ]] || { echo "refusing symlink in destination path: ${cursor}" >&2; return 2; }
  done
}

# managed_pairs: "<source>\t<destination relative to the target>" for every file the
# skill owns (scripts and workflows). Documents and configs belong to you.
managed_pairs() {
  local f e
  for f in ensure-tool ensure-npm-tool install-release-tool gitleaks-scan renovate-config-check local-proof stack-gates doctor load-env; do
    printf '%s\t%s\n' "${skill}/scripts/${f}.sh" ".github/scripts/${f}.sh"
  done
  for f in policy-gates feature-flag-expiry assert-sha256-lock markdown-sanitize; do
    printf '%s\t%s\n' "${skill}/scripts/${f}.mjs" ".github/scripts/${f}.mjs"
  done
  for f in docs-check.sh docs-check.mjs pr-size-check.sh pr-size-exclude.txt; do
    printf '%s\t%s\n' "${skill}/templates/${f}" ".github/scripts/${f}"
  done
  while IFS= read -r f; do
    printf '%s\t%s\n' "$f" ".github/scripts/stacks/${f#"${skill}"/scripts/stacks/}"
  done < <(find "${skill}/scripts/stacks" -type f | sort)
  # workflows: only the single-repository gates file is managed (the member layout is
  # customised with your <org> and a pinned commit, so it is yours)
  if [[ "$update" != "1" && "$layout" == "single" ]]; then
    printf '%s\t%s\n' "${skill}/templates/project-gates.yml" ".github/workflows/project-gates.yml"
  elif [[ "$update" == "1" && -f "${target}/.github/workflows/project-gates.yml" ]] && ! grep -q 'infra/.github/actions' "${target}/.github/workflows/project-gates.yml"; then
    printf '%s\t%s\n' "${skill}/templates/project-gates.yml" ".github/workflows/project-gates.yml"
  fi
  if [[ "$update" != "1" ]]; then
    for e in "${engines[@]:-}"; do
      [[ -n "$e" ]] && printf '%s\t%s\n' "${skill}/templates/stacks/${e}/ci.yml" ".github/workflows/stack-${e}.yml"
    done
  else
    for f in "${target}"/.github/workflows/stack-*.yml; do
      [[ -e "$f" ]] || continue
      e="$(basename "$f" .yml)"
      e="${e#stack-}"
      [[ -f "${skill}/templates/stacks/${e}/ci.yml" ]] && printf '%s\t%s\n' "${skill}/templates/stacks/${e}/ci.yml" ".github/workflows/stack-${e}.yml"
    done
  fi
}

# --update: refresh managed files without clobbering your edits.
if [[ "$update" == "1" ]]; then
  ensure_safe_target_path "$manifest_rel"
  mpath="${target}/${manifest_rel}"
  [[ -f "$mpath" ]] || { echo "no ${manifest_rel} in ${target}: install first (or this repository was set up by an older version)" >&2; exit 2; }
  # Preflight all managed paths before refreshing any file, so a later symlink
  # cannot cause a partial update or redirect a write outside the target.
  while IFS=$'\t' read -r src rel; do
    ensure_safe_target_path "$rel"
    ensure_safe_target_path "${rel}.new"
  done < <(managed_pairs)
  backup_dir="$(mktemp -d)"
  backup_paths="${backup_dir}/paths"
  plan="${backup_dir}/plan"
  : >"$backup_paths"
  update_started=0
  # This callback is invoked indirectly by the EXIT trap below.
  # shellcheck disable=SC2317
  cleanup_update() {
    local rc=$? rel dest rollback_failed=0
    trap - EXIT
    set +e
    if ((rc != 0 && update_started)); then
      while IFS= read -r rel; do
        [[ -n "$rel" ]] || continue
        dest="${target}/${rel}"
        if [[ -f "${backup_dir}/original/${rel}" ]]; then
          mkdir -p "$(dirname "$dest")" && cp -p "${backup_dir}/original/${rel}" "$dest" || rollback_failed=1
        elif [[ -f "${backup_dir}/absent/${rel}" ]]; then
          rm -f -- "$dest" || rollback_failed=1
        fi
      done <"$backup_paths"
      if ((rollback_failed)); then
        echo "update failed and rollback was incomplete; restore remaining files from ${backup_dir}/original" >&2
      else
        echo "update failed; the previous managed files and manifest were restored" >&2
      fi
    fi
    if ((rollback_failed == 0)); then rm -rf "$backup_dir"; fi
    exit "$rc"
  }
  trap cleanup_update EXIT
  managed_pairs >"$plan"
  planned_actions=()
  # Refuse to overwrite a previously saved .new file when this update would need
  # to save a different version of a user-edited managed file.
  while IFS=$'\t' read -r src rel; do
    dest="${target}/${rel}"
    [[ -e "$dest" ]] || continue
    [[ -f "$dest" ]] || { echo "managed destination is not a regular file: ${rel}" >&2; exit 2; }
    new_hash="$(sha_of "$src")"
    rec="$(awk -v p="$rel" '$2 == p { print $1 }' "$mpath")"
    cur="$(sha_of "$dest")"
    if [[ "$cur" != "$new_hash" && ( -z "$rec" || "$cur" != "$rec" ) && -e "${dest}.new" ]]; then
      if [[ ! -f "${dest}.new" ]] || [[ "$(sha_of "${dest}.new")" != "$new_hash" ]]; then
        echo "refusing to overwrite existing update candidate: ${rel}.new (review or move it before retrying)" >&2
        exit 2
      fi
    fi
  done <"$plan"
  while IFS=$'\t' read -r src rel; do
    dest="${target}/${rel}"
    if [[ ! -e "$dest" ]]; then
      planned_actions+=("create ${rel}")
      continue
    fi
    new_hash="$(sha_of "$src")"
    rec="$(awk -v p="$rel" '$2 == p { print $1 }' "$mpath")"
    cur="$(sha_of "$dest")"
    if [[ "$cur" == "$new_hash" ]]; then
      continue
    elif [[ -n "$rec" && "$cur" == "$rec" ]]; then
      planned_actions+=("update ${rel}")
    elif [[ ! -e "${dest}.new" ]]; then
      planned_actions+=("create ${rel}.new (conflict copy; original kept)")
    fi
  done <"$plan"
  planned_actions+=("update ${manifest_rel}")
  echo "planned file operations:"
  printf '    %s\n' "${planned_actions[@]}"
  snapshot_path() {
    local rel="$1" full="${target}/$1"
    grep -Fxq -- "$rel" "$backup_paths" && return 0
    printf '%s\n' "$rel" >>"$backup_paths"
    if [[ -e "$full" ]]; then
      [[ -f "$full" ]] || { echo "cannot back up non-file update path: ${rel}" >&2; return 1; }
      mkdir -p "${backup_dir}/original/$(dirname "$rel")"
      cp -p "$full" "${backup_dir}/original/${rel}"
    else
      mkdir -p "${backup_dir}/absent/$(dirname "$rel")"
      : >"${backup_dir}/absent/${rel}"
    fi
  }
  while IFS=$'\t' read -r src rel; do
    snapshot_path "$rel"
    snapshot_path "${rel}.new"
  done <"$plan"
  snapshot_path "$manifest_rel"
  update_started=1
  updated=0 conflicts=0 added=0 same=0
  newm="${backup_dir}/manifest.new"
  printf '# engineering-rules %s\n' "$version" >"$newm"
  while IFS=$'\t' read -r src rel; do
    dest="${target}/${rel}"
    new_hash="$(sha_of "$src")"
    rec="$(awk -v p="$rel" '$2 == p { print $1 }' "$mpath")"
    if [[ ! -e "$dest" ]]; then
      if ((! dry)); then mkdir -p "$(dirname "$dest")"; cp "$src" "$dest"; [[ "$rel" == *.sh ]] && chmod +x "$dest"; fi
      echo "  added     ${rel}"; added=$((added + 1)); printf '%s  %s\n' "$new_hash" "$rel" >>"$newm"; continue
    fi
    cur="$(sha_of "$dest")"
    if [[ "$cur" == "$new_hash" ]]; then
      same=$((same + 1)); printf '%s  %s\n' "$new_hash" "$rel" >>"$newm"
    elif [[ -n "$rec" && "$cur" == "$rec" ]]; then
      if ((! dry)); then cp "$src" "$dest"; [[ "$rel" == *.sh ]] && chmod +x "$dest"; fi
      echo "  updated   ${rel}"; updated=$((updated + 1)); printf '%s  %s\n' "$new_hash" "$rel" >>"$newm"
    else
      if ((! dry)) && [[ ! -f "${dest}.new" ]]; then cp "$src" "${dest}.new"; fi
      echo "  CONFLICT  ${rel} (you changed it; the new version is in ${rel}.new)"; conflicts=$((conflicts + 1))
      [[ -n "$rec" ]] && printf '%s  %s\n' "$rec" "$rel" >>"$newm"
    fi
  done <"$plan"
  while IFS= read -r line; do
    p="${line#*  }"
    [[ "$line" == \#* ]] && continue
    grep -q "  ${p}\$" "$newm" || echo "  obsolete  ${p} (no longer shipped; delete it if you do not need it)"
  done <"$mpath"
  ((dry)) || cp "$newm" "$mpath"
  rm -f "$newm"
  if [[ -f "${target}/.github/tool-pins.env" ]] && ! cmp -s "${target}/.github/tool-pins.env" "${skill}/templates/tool-pins.env"; then
    echo "  note      .github/tool-pins.env differs from this version's pins: compare them and update the versions and checksums you want"
  fi
  echo "updated ${updated}, added ${added}, unchanged ${same}, conflicts ${conflicts} (skill version ${version})"
  if ((preview)); then echo "Preview only: no files were changed. Re-run the same command with --yes to apply this plan."; fi
  exit 0
fi

# put <source> <dest relative to target> [mode]
put() {
  local src="$1" rel="$2" dest="${target}/$2"
  ensure_safe_target_path "$rel"
  if [[ -e "$dest" && "$force" -ne 1 ]]; then
    skipped+=("$rel")
    return 0
  fi
  if [[ -e "$dest" ]]; then planned_actions+=("replace $rel"); else planned_actions+=("create $rel"); fi
  if ((dry)); then
    created+=("$rel (dry run)")
    return 0
  fi
  mkdir -p "$(dirname "$dest")"
  cp "$src" "$dest"
  [[ "$rel" == *.sh ]] && chmod +x "$dest"
  created+=("$rel")
  installed_files+=("$dest")
}

# put_dir <source dir> <dest dir relative to target>
put_dir() {
  local src="$1" rel="$2" f dest_rel
  while IFS= read -r f; do
    dest_rel="${f#"$src"/}"
    [[ "$rel" == "." ]] || dest_rel="${rel}/${dest_rel}"
    put "$f" "$dest_rel"
  done < <(find "$src" -type f | sort)
}

# --- stacks --------------------------------------------------------------------------
engines=()
if [[ "$stack" == "auto" ]]; then
  if [[ "$profile" == "auto" ]]; then
    if detected="$(bash "${skill}/scripts/stack-gates.sh" --root "$target" --list 2>&1)"; then detection_rc=0; else detection_rc=$?; fi
    case "$detection_rc" in
      0) ;;
      3) detected="" ;; # no supported stack is a valid lite-profile signal
      *) echo "automatic profile selection failed: stack detection exited ${detection_rc}" >&2; printf '%s\n' "$detected" >&2; exit 1 ;;
    esac
  else
    detected="$(bash "${skill}/scripts/stack-gates.sh" --root "$target" --list 2>/dev/null || true)"
  fi
  # map detected engines to templates; framework hints decide next / react native
  while read -r eng dir; do
    [[ -n "${eng:-}" ]] || continue
    case "$eng" in
      node)
        pkg="${target}/${dir}/package.json"
        tpl=node
        if grep -q '"next"' "$pkg" 2>/dev/null; then tpl=nextjs
        elif grep -qE '"(expo|react-native)"' "$pkg" 2>/dev/null; then tpl=react-native; fi
        engines+=("$tpl") ;;
      *) engines+=("$eng") ;;
    esac
  done <<<"$detected"
elif [[ "$stack" != "none" ]]; then
  IFS=',' read -ra engines <<<"$stack"
fi
# unique
_uniq=()
while IFS= read -r _e; do _uniq+=("$_e"); done < <(printf '%s\n' "${engines[@]:-}" | grep -v '^$' | sort -u)
if ((${#_uniq[@]})); then engines=("${_uniq[@]}"); else engines=(); fi
for e in "${engines[@]:-}"; do
  [[ -z "$e" || -d "${skill}/templates/stacks/${e}" ]] || { echo "unknown stack: ${e}" >&2; exit 2; }
done
if [[ "$profile" == "auto" ]]; then
  if ((${#engines[@]} == 0)); then
    profile="lite"
    profile_reason="lite: no supported stack detected or selected"
  else
    profile="standard"
    profile_reason="standard: detected or selected stack(s): ${engines[*]}"
  fi
  echo "smart profile selected: ${profile_reason}"
fi

# --- scripts ---------------------------------------------------------------------------
for f in ensure-tool ensure-npm-tool install-release-tool gitleaks-scan renovate-config-check local-proof stack-gates doctor load-env; do
  put "${skill}/scripts/${f}.sh" ".github/scripts/${f}.sh"
done
for f in policy-gates feature-flag-expiry markdown-sanitize; do put "${skill}/scripts/${f}.mjs" ".github/scripts/${f}.mjs"; done
put "${skill}/scripts/assert-sha256-lock.mjs" ".github/scripts/assert-sha256-lock.mjs"
for f in docs-check.sh docs-check.mjs pr-size-check.sh pr-size-exclude.txt; do put "${skill}/templates/${f}" ".github/scripts/${f}"; done
put_dir "${skill}/scripts/stacks" ".github/scripts/stacks"
for f in "${skill}"/scripts/policy/*.json; do put "$f" ".github/policy/$(basename "$f")"; done

# --- profile + pins -----------------------------------------------------------------
profile_rel=".github/engineering-rules.env"
ensure_safe_target_path "$profile_rel"
profile_dest="${target}/${profile_rel}"
if [[ -e "$profile_dest" && "$force" -ne 1 ]]; then
  skipped+=(".github/engineering-rules.env")
elif ((dry)); then
  if [[ -e "$profile_dest" ]]; then planned_actions+=("replace .github/engineering-rules.env"); else planned_actions+=("create .github/engineering-rules.env"); fi
  created+=(".github/engineering-rules.env (dry run)")
else
  if [[ -e "$profile_dest" ]]; then planned_actions+=("replace .github/engineering-rules.env"); else planned_actions+=("create .github/engineering-rules.env"); fi
  mkdir -p "${target}/.github"
  cp "${skill}/scripts/profiles/${profile}.env" "$profile_dest"
  for e in "${engines[@]:-}"; do
    if [[ "$e" == "flutter" ]]; then
      printf '\n# Flutter: building needs the platform SDKs, so the build gate is opt-in.\n# Set STACK_FLUTTER_BUILD="apk --debug" and add build to STACK_REQUIRE to require it.\nSTACK_REQUIRE=deps,test\n' >>"$profile_dest"
    fi
  done
  created+=(".github/engineering-rules.env")
  installed_files+=("$profile_dest")
fi
put "${skill}/templates/tool-pins.env" ".github/tool-pins.env"
put "${skill}/templates/gitleaks.toml" ".gitleaks.toml"
put "${skill}/templates/pre-commit-config.yaml" ".pre-commit-config.yaml"
put "${skill}/templates/renovate.json" "renovate.json"
put "${skill}/templates/renovate-preset.json" "renovate/default.json"

# --- workflows and review files ----------------------------------------------------
if [[ "$layout" == "single" ]]; then
  put "${skill}/templates/project-gates.yml" ".github/workflows/project-gates.yml"
else
  put "${skill}/templates/project-gates.multi-repo.yml" ".github/workflows/project-gates.yml"
fi
for e in "${engines[@]:-}"; do
  [[ -n "$e" ]] && put "${skill}/templates/stacks/${e}/ci.yml" ".github/workflows/stack-${e}.yml"
done
put "${skill}/templates/PULL_REQUEST_TEMPLATE.md" ".github/PULL_REQUEST_TEMPLATE.md"
put "${skill}/templates/CODEOWNERS" ".github/CODEOWNERS"

# --- rules file and docs ----------------------------------------------------------------
put "${skill}/templates/AGENTS.md" "AGENTS.md"
put "${skill}/templates/CHANGELOG.md" "CHANGELOG.md"
put "${skill}/templates/docs-map.yml" "docs/docs-map.yml"
put "${skill}/templates/required-docs.json" ".github/docs-check/required-docs.json"
put "${skill}/templates/markdownlint.jsonc" ".github/docs-check/.markdownlint.jsonc"
put_dir "${skill}/templates/docs" "docs"
ensure_safe_target_path "README.md"
if [[ ! -e "${target}/README.md" ]] && ((! dry)); then
  planned_actions+=("create README.md")
  printf '# %s\n\nSee [docs](docs/README.md).\n' "${project:-Project name}" >"${target}/README.md"
  created+=("README.md")
elif [[ ! -e "${target}/README.md" ]] && ((dry)); then
  planned_actions+=("create README.md")
fi

# --- assistant bridge files -------------------------------------------------------------
want_agent() { [[ "$agents" == "all" ]] || in_csv "$1" "$agents"; }
in_csv() { [[ ",${2// /}," == *",$1,"* ]]; }
if [[ "$agents" != "none" ]]; then
  want_agent claude && put "${skill}/templates/agents/CLAUDE.md" "CLAUDE.md"
  want_agent cursor && put "${skill}/templates/agents/cursor-rule.mdc" ".cursor/rules/engineering-rules.mdc"
  want_agent copilot && put "${skill}/templates/agents/copilot-instructions.md" ".github/copilot-instructions.md"
  want_agent gemini && put "${skill}/templates/agents/GEMINI.md" "GEMINI.md"
  want_agent windsurf && put "${skill}/templates/agents/windsurf-rule.md" ".windsurf/rules/engineering-rules.md"
fi

# --- optional stack configs -----------------------------------------------------------
if ((stack_configs)); then
  for e in "${engines[@]:-}"; do
    [[ -n "$e" && -d "${skill}/templates/stacks/${e}/configs" ]] || continue
    put_dir "${skill}/templates/stacks/${e}/configs" "."
  done
fi

# --- placeholders ------------------------------------------------------------------------
if ((! dry)) && [[ -n "$org$project$owner" ]]; then
  for f in "${installed_files[@]:-}"; do
    [[ -f "$f" ]] || continue
    # scripts are owned by the skill (and updated by --update): never rewrite them
    [[ "$f" == */.github/scripts/* ]] && continue
    # sed -i.bak (attached suffix) works on both GNU and BSD sed
    [[ -n "$org" ]] && sed -i.bak "s#<org>#${org}#g" "$f" && rm -f "${f}.bak"
    [[ -n "$project" ]] && sed -i.bak "s#<project>#${project}#g" "$f" && rm -f "${f}.bak"
    [[ -n "$owner" ]] && sed -i.bak "s#<owner>#${owner}#g" "$f" && rm -f "${f}.bak"
  done
fi

# --- manifest: remember what we installed so --update can tell your edits from ours ---
if ((! dry)); then
  ensure_safe_target_path "$manifest_rel"
  mpath="${target}/${manifest_rel}"
  {
    printf '# engineering-rules %s\n' "$version"
    while IFS=$'\t' read -r src rel; do
      for c in "${created[@]:-}"; do
        if [[ "$c" == "$rel" ]]; then printf '%s  %s\n' "$(sha_of "${target}/${rel}")" "$rel"; break; fi
      done
    done < <(managed_pairs)
  } >"$mpath"
fi
planned_actions+=("write ${manifest_rel}")

# --- report -----------------------------------------------------------------------------------
echo "engineering-rules installed into ${target}"
echo "  profile: ${profile}   layout: ${layout}   stacks: ${engines[*]:-none}"
if [[ -n "$preset" ]]; then echo "  preset: ${preset} (maps to ${profile})"; fi
[[ -n "$profile_reason" ]] && echo "  smart profile: ${profile_reason}"
echo "  created: ${#created[@]} files   kept (already existed): ${#skipped[@]}"
echo "  planned file operations:"
printf '    %s\n' "${planned_actions[@]}"
((${#skipped[@]})) && printf '    kept %s\n' "${skipped[@]}"
if ((preview)); then echo "Preview only: no files were changed. Re-run the same command with --yes to apply this plan."; fi
cat <<NEXT

Next steps:
  1. Fill the placeholders:   grep -rn '<owner>\|<org>\|<project>' .github AGENTS.md renovate.json
  2. Check tool pins:         .github/tool-pins.env   (verify versions, update if newer ones exist)
  3. Optional local hook:     pre-commit install (writes .git/hooks/pre-commit; remove with pre-commit uninstall)
  4. Check the setup:         bash .github/scripts/doctor.sh
  5. Prove the gates:         git add -A && git commit -m "chore: adopt engineering rules" && bash .github/scripts/local-proof.sh
NEXT
