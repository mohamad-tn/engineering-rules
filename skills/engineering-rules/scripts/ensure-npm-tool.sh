#!/usr/bin/env bash
# Install and run an exactly pinned npm quality tool (pin from .github/tool-pins.env).
# The tool is installed into a per-user cache, never into the caller's repository,
# with npm lifecycle scripts disabled (only the pinned RE2 build step runs for Renovate).
# Usage: ensure-npm-tool.sh markdownlint-cli2|renovate-config-validator [args...]
set -euo pipefail

if (( ${ER_BASH_MAJOR:-${BASH_VERSINFO[0]}} < 4 )); then
  for _b in /opt/homebrew/bin/bash /usr/local/bin/bash; do
    [[ -x "$_b" ]] && ER_BASH_MAJOR=5 exec "$_b" "$0" "$@"
  done
  echo "engineering-rules: ensure-npm-tool.sh needs bash 4 or newer (macOS: brew install bash)." >&2
  exit 2
fi

[[ $# -ge 1 ]] || { echo "usage: ensure-npm-tool.sh markdownlint-cli2|renovate-config-validator [args...]" >&2; exit 2; }
requested="$1"
shift
case "$requested" in
  markdownlint-cli2)
    package_dir_name=markdownlint
    package_name=markdownlint-cli2
    pin_name=MARKDOWNLINT_CLI2_VERSION
    node_floor=22.0.0
    minimum="Node.js 22 or newer"
    ;;
  renovate-config-validator)
    package_dir_name=renovate
    package_name=renovate
    pin_name=RENOVATE_VERSION
    node_floor=24.22.3
    minimum="Node.js 24.22.3 or newer"
    ;;
  *) echo "engineering-rules: unsupported npm tool: ${requested}" >&2; exit 2 ;;
esac

command -v node >/dev/null 2>&1 || { echo "engineering-rules: ${requested} requires ${minimum}; Node.js was not found." >&2; exit 2; }
command -v npm >/dev/null 2>&1 || { echo "engineering-rules: npm is required to install pinned tool ${requested}." >&2; exit 2; }
node_version="$(node -p 'process.versions.node')"
# Node requirement is a floor, never an upper cap (latest-stable rule).
if ! node -e 'const want=process.argv[1].split(".").map(Number), have=process.versions.node.split(".").map(Number); for (let i=0;i<3;i++){ if (have[i]!==want[i]) process.exit(have[i]>want[i]?0:1) } process.exit(0)' "$node_floor"; then
  echo "engineering-rules: ${requested} requires ${minimum}; found Node.js ${node_version}." >&2
  exit 2
fi

manifest_version="${!pin_name:-}"
if [[ -z "$manifest_version" ]]; then
  echo "engineering-rules: ${pin_name} is missing from .github/tool-pins.env; refusing an unpinned npm tool." >&2
  exit 2
fi
if [[ ! "$manifest_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "engineering-rules: ${pin_name}=${manifest_version} must be an exact version (x.y.z), not a range or tag." >&2
  exit 2
fi

npm_version="$(npm --version)"
fingerprint="$(printf '%s\0%s\0%s\0%s' "${package_name}@${manifest_version}" "$node_version" "$npm_version" 'npm-install-exact-ignore-scripts-plus-re2-v2' | node -e 'const c=require("crypto"),f=require("fs"); process.stdout.write(c.createHash("sha256").update(f.readFileSync(0)).digest("hex"))')"
cache_root="${ENGINEERING_RULES_NPM_CACHE:-${XDG_CACHE_HOME:-${HOME:-}/.cache}/engineering-rules-skill/npm}"
if [[ -z "${HOME:-}" && -z "${ENGINEERING_RULES_NPM_CACHE:-}" && -z "${XDG_CACHE_HOME:-}" ]]; then
  echo "engineering-rules: HOME or ENGINEERING_RULES_NPM_CACHE is required for the npm tool cache." >&2
  exit 2
fi
if [[ "$cache_root" != /* ]]; then
  echo "engineering-rules: npm tool cache path must be absolute: ${cache_root}" >&2
  exit 2
fi
cache="${cache_root}/${package_dir_name}-${fingerprint}"
lock_dir="${cache}.lock"
mkdir -p "$cache_root"

cache_has_tool() {
  [[ -f "${cache}/.engineering-rules-lock-sha256" ]] || return 1
  [[ "$(cat "${cache}/.engineering-rules-lock-sha256")" == "$fingerprint" ]] || return 1
  [[ -e "${cache}/node_modules/.bin/${requested}" \
    || -e "${cache}/node_modules/.bin/${requested}.cmd" \
    || -e "${cache}/node_modules/.bin/${requested}.ps1" ]] || return 1
  if [[ "$package_dir_name" == renovate ]]; then
    [[ -f "${cache}/node_modules/re2/build/Release/re2.node" ]] || return 1
  fi
}

acquired=0
start=$SECONDS
while (( acquired == 0 )); do
  if mkdir "$lock_dir" 2>/dev/null; then
    printf '%s\n' "$$" >"${lock_dir}/owner"
    acquired=1
    break
  fi
  if [[ -f "${lock_dir}/owner" ]]; then
    owner="$(cat "${lock_dir}/owner" 2>/dev/null || true)"
    if [[ "$owner" =~ ^[0-9]+$ ]] && ! kill -0 "$owner" 2>/dev/null; then
      stale="${lock_dir}.stale.$$"
      if mv "$lock_dir" "$stale" 2>/dev/null; then rm -rf "$stale"; fi
    fi
  elif (( SECONDS - start > 30 )); then
    stale="${lock_dir}.stale.$$"
    if mv "$lock_dir" "$stale" 2>/dev/null; then rm -rf "$stale"; fi
  fi
  if (( SECONDS - start > 300 )); then
    echo "engineering-rules: timed out waiting for npm tool installation lock: ${lock_dir}" >&2
    exit 2
  fi
  sleep 1
done
work="${cache}.tmp.$$"
cleanup() { rm -rf "$work" "$lock_dir"; }
trap cleanup EXIT HUP INT TERM

if ! cache_has_tool; then
  rm -rf "$cache" "$work"
  mkdir -p "$work"
  printf '{"name":"engineering-rules-%s-tool","private":true}\n' "$package_dir_name" >"${work}/package.json"
  echo "engineering-rules: installing pinned ${package_name}@${manifest_version} (Node ${node_version})"
  npm --prefix "$work" install --save-exact --ignore-scripts --no-audit --no-fund --no-package-lock "${package_name}@${manifest_version}"
  if [[ "$package_dir_name" == renovate ]]; then
    re2_dir="${work}/node_modules/re2"
    re2_version="$(node -p 'require(process.argv[1]).version' "${re2_dir}/package.json")"
    if [[ ! -f "${re2_dir}/build/Release/re2.node" ]]; then
      echo "engineering-rules: running the RE2@${re2_version} install script only (all npm lifecycle scripts were disabled during npm ci)"
      npm --prefix "$re2_dir" run install --ignore-scripts=false
    fi
    [[ -f "${re2_dir}/build/Release/re2.node" ]] || { echo "engineering-rules: RE2 native module was not built; refusing degraded regex validation." >&2; exit 1; }
  fi
  printf '%s\n' "$fingerprint" >"${work}/.engineering-rules-lock-sha256"
  mv "$work" "$cache"
fi

# Resolve the executable from the installed package metadata. Running it with Node
# directly preserves the caller's repository working directory without letting
# npm exec create a project-local node_modules directory there.
bin_entry="$(node -e 'const p=require(process.argv[1]),b=p.bin; const v=typeof b==="string"?b:b?.[process.argv[2]]; if(!v) process.exit(2); process.stdout.write(v)' "${cache}/node_modules/${package_name}/package.json" "$requested")" || {
  echo "engineering-rules: pinned executable entry was not found for ${package_name} (${requested})." >&2
  exit 1
}
[[ -f "${cache}/node_modules/${package_name}/${bin_entry}" ]] || { echo "engineering-rules: pinned executable file is missing: ${bin_entry}" >&2; exit 1; }
trap - EXIT HUP INT TERM
rm -rf "$lock_dir"
exec node "${cache}/node_modules/${package_name}/${bin_entry}" "$@"
