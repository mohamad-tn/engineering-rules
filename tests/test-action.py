#!/usr/bin/env python3
"""Focused static and runtime regressions for the reusable composite action."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

import yaml

ROOT = Path(__file__).resolve().parents[1]
ACTION_FILE = ROOT / "action.yml"
WORKFLOW_FILE = ROOT / ".github/workflow-templates/engineering-rules.yml"
TEMPLATE_PROPERTIES = ROOT / ".github/workflow-templates/engineering-rules.properties.json"
ACTION_COMMIT = "2c6e4e2442b23f53651fd379953fb4cfb331149b"
failed = 0
passed = 0


def check(name, condition, detail=""):
    global failed, passed
    if condition:
        passed += 1
        print("  PASS  " + name)
    else:
        failed += 1
        print("  FAIL  " + name + ("\n" + detail if detail else ""))


action_text = ACTION_FILE.read_text(encoding="utf-8")
action = yaml.safe_load(action_text)
check("action has Marketplace branding", action.get("branding") == {"icon": "shield", "color": "blue"}, str(action.get("branding")))
inputs = action.get("inputs", {})
expected_inputs = {"profile", "base-sha", "pr-title", "pr-labels-json"}
check("action metadata declares the documented inputs", set(inputs) == expected_inputs)

unquoted_descriptions = []
for number, line in enumerate(action_text.splitlines(), 1):
    match = re.match(r"^\s*description:\s*(.*)$", line)
    if match and ": " in match.group(1) and not match.group(1).startswith(("'", '"')):
        unquoted_descriptions.append(number)
check("YAML descriptions containing colon-space are quoted", not unquoted_descriptions,
      f"unquoted description lines: {unquoted_descriptions}")

expected_env = {
    "ER_PROFILE": "profile",
    "ER_BASE_SHA": "base-sha",
    "ER_PR_TITLE": "pr-title",
    "ER_PR_LABELS_JSON": "pr-labels-json",
}
actual_env = {}
unsafe_input_paths = []

def walk(value, path=()):
    if isinstance(value, dict):
        for key, child in value.items():
            walk(child, path + (str(key),))
    elif isinstance(value, list):
        for index, child in enumerate(value):
            walk(child, path + (str(index),))
    elif isinstance(value, str) and "${{ inputs." in value:
        if len(path) >= 2 and path[-2] == "env":
            actual_env[path[-1]] = value
        else:
            unsafe_input_paths.append(".".join(path))

walk(action)
check("all composite-action inputs are mapped through step env only",
      actual_env == {key: "${{ inputs." + value + " }}" for key, value in expected_env.items()}
      and not unsafe_input_paths,
      f"env={actual_env}; direct/non-env input use={unsafe_input_paths}")


def check_action_pins(path, expected):
    text = path.read_text(encoding="utf-8")
    uses_lines = [line for line in text.splitlines() if re.search(r"\buses:\s", line)]
    observed = {}
    valid = True
    for line in uses_lines:
        match = re.search(r"uses:\s*([^\s#]+)\s+#\s*(v\d+\.\d+\.\d+)(?:\s|$)", line)
        if not match:
            valid = False
            continue
        target, version = match.groups()
        ref = target.rsplit("@", 1)
        if len(ref) != 2 or not re.fullmatch(r"[0-9a-f]{40}", ref[1]):
            valid = False
            continue
        observed[ref[0]] = (ref[1], version)
    valid = valid and observed == expected
    check(f"all actions in {path.relative_to(ROOT)} use full-SHA pins with version comments",
          valid, f"observed={observed}; expected={expected}")


check_action_pins(ACTION_FILE, {
    "actions/setup-node": ("8fccf151e3ba8038c300f83b40c8fd1e94f9c5ce", "v7.2.0"),
})

workflow_text = WORKFLOW_FILE.read_text(encoding="utf-8")
workflow = yaml.load(workflow_text, Loader=yaml.BaseLoader) or {}
check_action_pins(WORKFLOW_FILE, {
    "actions/checkout": ("3d3c42e5aac5ba805825da76410c181273ba90b1", "v7.0.1"),
    "mohamad-tn/engineering-rules": (ACTION_COMMIT, "v1.3.0"),
})
workflow_events = workflow.get("on", {})
proof_job = (workflow.get("jobs") or {}).get("proof") or {}
steps = proof_job.get("steps") or []
checkout = next((step for step in steps if step.get("uses", "").startswith("actions/checkout@")), {})
call_action = next((step for step in steps if step.get("uses", "").startswith("mohamad-tn/engineering-rules@")), {})
workflow_ok = (
    "pull_request" in workflow_events and "push" in workflow_events
    and (workflow.get("permissions") or {}) == {"contents": "read"}
    and (checkout.get("with") or {}).get("fetch-depth") == "0"
    and (checkout.get("with") or {}).get("persist-credentials") == "false"
    and (call_action.get("with") or {}).get("pr-labels-json") == "${{ toJSON(github.event.pull_request.labels.*.name) }}"
    and not re.search(r"pull_request_target", workflow_text)
)
check("ready workflow is least-privilege, fetches history, and maps PR labels as JSON", workflow_ok)
properties = json.loads(TEMPLATE_PROPERTIES.read_text(encoding="utf-8"))
check("workflow template picker metadata is valid", properties.get("name") == "Engineering rules"
      and properties.get("iconName") and properties.get("categories"))
check("generated bilingual site links the action guide",
      "docs/github-action.md" in (ROOT / "site/index.html").read_text(encoding="utf-8")
      and "docs/ar/github-action.md" in (ROOT / "site/ar/index.html").read_text(encoding="utf-8"))

# Exercise the real action entrypoint against a temporary Git repository and a
# stub local-proof, so no project gates or network access are performed here.
with tempfile.TemporaryDirectory(prefix="engineering-rules-action-test-") as temporary:
    temp = Path(temporary)
    action_path = temp / "action"
    workspace = temp / "workspace"
    runner_temp = temp / "runner-temp"
    script_dir = action_path / "skills/engineering-rules/scripts"
    template_dir = action_path / "skills/engineering-rules/templates"
    profiles_dir = script_dir / "profiles"
    script_dir.mkdir(parents=True)
    workspace.mkdir()
    runner_temp.mkdir()
    template_dir.mkdir(parents=True)
    shutil.copytree(ROOT / "skills/engineering-rules/scripts/profiles", profiles_dir)
    for filename in ("tool-pins.env", "gitleaks.toml", "required-docs.json", "docs-map.yml",
                     "markdownlint.jsonc", "pr-size-exclude.txt"):
        shutil.copy2(ROOT / "skills/engineering-rules/templates" / filename, template_dir / filename)
    shutil.copy2(ROOT / "skills/engineering-rules/scripts/action-entrypoint.sh",
                 script_dir / "action-entrypoint.sh")
    shutil.copy2(ROOT / "skills/engineering-rules/scripts/load-env.sh", script_dir / "load-env.sh")

    fake_local_proof = r'''#!/usr/bin/env bash
set -euo pipefail
python3 - "$ACTION_TEST_CAPTURE" "$@" <<'PY'
import json, os, pathlib, sys
names = ("ENGINEERING_RULES_ENV", "TOOL_PINS_FILE", "GITLEAKS_CONFIG", "DOCS_REQUIRED_FILE",
         "DOCS_MAP_FILE", "DOCS_LINT_CONFIG", "PR_SIZE_EXCLUDE_FILE", "REPO_NAME")
record = {"argv": sys.argv[2:], "env": {name: os.environ.get(name) for name in names},
          "profile": pathlib.Path(os.environ["ENGINEERING_RULES_ENV"]).read_text(encoding="utf-8")}
pathlib.Path(sys.argv[1]).write_text(json.dumps(record), encoding="utf-8")
PY
'''
    (script_dir / "local-proof.sh").write_text(fake_local_proof, encoding="utf-8")
    (script_dir / "local-proof.sh").chmod(0o755)

    github_config = workspace / ".github/engineering-rules.env"
    github_config.parent.mkdir()
    github_config.write_text("STACK_REQUIRE=deps,lint\nUNTRUSTED=$(touch PLACEHOLDER)\n", encoding="utf-8")
    sentinel = temp / "command-substitution-ran"
    github_config.write_text(github_config.read_text(encoding="utf-8").replace("PLACEHOLDER", str(sentinel)),
                             encoding="utf-8")
    subprocess.run(["git", "init", "-q", "-b", "main"], cwd=workspace, check=True)
    subprocess.run(["git", "add", "."], cwd=workspace, check=True)
    subprocess.run(["git", "-c", "user.name=Action Test", "-c", "user.email=action@example.invalid",
                    "commit", "-q", "-m", "test: action input fixture"], cwd=workspace, check=True)
    base_sha = subprocess.run(["git", "rev-parse", "HEAD"], cwd=workspace, check=True,
                              text=True, stdout=subprocess.PIPE).stdout.strip()

    title = f"feat: $(touch {sentinel})"
    labels = ["exception: pr-size", f"contains spaces $(touch {sentinel})"]
    capture = temp / "capture.json"
    env = os.environ.copy()
    env.update({
        "GITHUB_ACTION_PATH": str(action_path),
        "GITHUB_WORKSPACE": str(workspace),
        "GITHUB_REPOSITORY": "acme/sample-project",
        "RUNNER_TEMP": str(runner_temp),
        "ER_PROFILE": "lite",
        "ER_BASE_SHA": base_sha,
        "ER_PR_TITLE": title,
        "ER_PR_LABELS_JSON": json.dumps(labels),
        "ACTION_TEST_CAPTURE": str(capture),
    })
    result = subprocess.run(["bash", str(script_dir / "action-entrypoint.sh")], cwd=workspace, env=env,
                            text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30)
    check("entrypoint invokes the existing proof with each title/label as a separate argument",
          result.returncode == 0 and capture.is_file(), result.stderr)
    if capture.is_file():
        record = json.loads(capture.read_text(encoding="utf-8"))
        expected_argv = ["--base", base_sha, "--title", title]
        for label in labels:
            expected_argv.extend(("--label", label))
        check("untrusted PR title and labels remain data, not shell code",
              record.get("argv") == expected_argv and not sentinel.exists(), str(record.get("argv")))
        env_record = record.get("env", {})
        expected_defaults = {
            "TOOL_PINS_FILE": str(template_dir / "tool-pins.env"),
            "GITLEAKS_CONFIG": str(template_dir / "gitleaks.toml"),
            "DOCS_REQUIRED_FILE": str(template_dir / "required-docs.json"),
            "DOCS_MAP_FILE": str(template_dir / "docs-map.yml"),
            "DOCS_LINT_CONFIG": str(template_dir / "markdownlint.jsonc"),
            "PR_SIZE_EXCLUDE_FILE": str(template_dir / "pr-size-exclude.txt"),
            "REPO_NAME": "sample-project",
        }
        check("bundled defaults and repository identity are mapped into the gate environment",
              all(env_record.get(key) == value for key, value in expected_defaults.items()), str(env_record))
        merged_profile = temp / "merged-profile.env"
        merged_profile.write_text(record["profile"], encoding="utf-8")
        parser_env = os.environ.copy()
        parser_env.pop("STACK_REQUIRE", None)
        parser_env.pop("WARN_LINES", None)
        load = subprocess.run([
            "bash", "-c", '. "$1"; er_load_env "$2"; printf "%s\\t%s\\t%s\\n" "$STACK_REQUIRE" "$WARN_LINES" "$UNTRUSTED"',
            "action-profile-test", str(ROOT / "skills/engineering-rules/scripts/load-env.sh"), str(merged_profile)
        ], cwd=workspace, env=parser_env, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10)
        expected_untrusted = f"$(touch {sentinel})"
        check("caller KEY=VALUE overrides profile defaults without evaluating shell syntax",
              load.returncode == 0 and load.stdout.rstrip("\n") == f"deps,lint\t600\t{expected_untrusted}"
              and not sentinel.exists(), load.stdout + load.stderr)

    custom_configs = {
        ".gitleaks.toml": "# caller gitleaks config\n",
        ".github/docs-check/required-docs.json": "{}\n",
        ".github/docs-check/.markdownlint.jsonc": "{}\n",
        "docs/docs-map.yml": "components: []\n",
        ".github/scripts/pr-size-exclude.txt": "# caller exclusions\n",
    }
    for relative, contents in custom_configs.items():
        target = workspace / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(contents, encoding="utf-8")
    subprocess.run(["git", "add", "."], cwd=workspace, check=True)
    subprocess.run(["git", "-c", "user.name=Action Test", "-c", "user.email=action@example.invalid",
                    "commit", "-q", "-m", "test: caller config fixture"], cwd=workspace, check=True)
    override_sha = subprocess.run(["git", "rev-parse", "HEAD"], cwd=workspace, check=True,
                                  text=True, stdout=subprocess.PIPE).stdout.strip()
    override_capture = temp / "override-capture.json"
    override_env = env.copy()
    override_env.update(ER_BASE_SHA=override_sha, ER_PR_TITLE="chore: config override test",
                        ER_PR_LABELS_JSON="[]", ACTION_TEST_CAPTURE=str(override_capture))
    override_run = subprocess.run(["bash", str(script_dir / "action-entrypoint.sh")], cwd=workspace,
                                  env=override_env, text=True, stdout=subprocess.PIPE,
                                  stderr=subprocess.PIPE, timeout=30)
    check("entrypoint accepts caller-owned config fixture", override_run.returncode == 0 and override_capture.is_file(),
          override_run.stderr)
    if override_capture.is_file():
        override_record = json.loads(override_capture.read_text(encoding="utf-8"))
        override_paths = override_record.get("env", {})
        expected_overrides = {
            "GITLEAKS_CONFIG": str(workspace / ".gitleaks.toml"),
            "DOCS_REQUIRED_FILE": str(workspace / ".github/docs-check/required-docs.json"),
            "DOCS_MAP_FILE": str(workspace / "docs/docs-map.yml"),
            "DOCS_LINT_CONFIG": str(workspace / ".github/docs-check/.markdownlint.jsonc"),
            "PR_SIZE_EXCLUDE_FILE": str(workspace / ".github/scripts/pr-size-exclude.txt"),
        }
        check("repository-owned Gitleaks/docs/PR-size configs override bundled defaults",
              all(override_paths.get(key) == value for key, value in expected_overrides.items()),
              str(override_paths))

    bad_capture = temp / "bad-profile.json"
    bad_env = env.copy()
    bad_env.update(ER_PROFILE="unknown", ACTION_TEST_CAPTURE=str(bad_capture))
    bad = subprocess.run(["bash", str(script_dir / "action-entrypoint.sh")], cwd=workspace, env=bad_env,
                         text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10)
    check("unsupported profile fails before local-proof runs", bad.returncode != 0 and not bad_capture.exists())

    bad_capture = temp / "bad-labels.json"
    bad_env = env.copy()
    bad_env.update(ER_PR_LABELS_JSON="{not json", ACTION_TEST_CAPTURE=str(bad_capture))
    bad = subprocess.run(["bash", str(script_dir / "action-entrypoint.sh")], cwd=workspace, env=bad_env,
                         text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10)
    check("malformed labels JSON fails before local-proof runs", bad.returncode != 0 and not bad_capture.exists())

print(f"reusable action regressions: passed {passed}, failed {failed}")
raise SystemExit(1 if failed else 0)
