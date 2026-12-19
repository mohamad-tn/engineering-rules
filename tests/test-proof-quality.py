#!/usr/bin/env python3
"""Partial-proof aggregation and compliance-score regressions with stubbed gates."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "skills/engineering-rules/scripts"
BASH_EXE = os.environ.get("ENGINEERING_RULES_TEST_BASH", "bash")
failed = 0
passed = 0
with tempfile.TemporaryDirectory(prefix="er-proof-quality-") as temporary:
    root = Path(temporary)
    home = root / "home"
    home.mkdir()
    repo = root / "repo"
    repo.mkdir()
    env = {key: os.environ[key] for key in ("PATH", "SYSTEMROOT", "WINDIR", "COMSPEC", "PATHEXT") if key in os.environ}
    env.update(HOME=str(home), LANG="C.UTF-8", GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)

    def run(args, extra_env=None):
        command_env = env.copy()
        if extra_env:
            command_env.update(extra_env)
        return subprocess.run(args, cwd=repo, env=command_env, text=True, stdout=subprocess.PIPE,
                              stderr=subprocess.PIPE, timeout=30)

    def check(name, condition, result):
        global failed, passed
        if condition:
            passed += 1
            print("  PASS  " + name)
        else:
            failed += 1
            print("  FAIL  " + name + "\n" + result.stdout + "\n" + result.stderr)

    scripts = repo / ".github/scripts"
    scripts.mkdir(parents=True)
    (repo / "docs").mkdir()
    for name in ("local-proof.sh", "load-env.sh", "markdown-sanitize.mjs"):
        shutil.copyfile(SOURCE / name, scripts / name)
    # These fixtures deliberately exercise aggregation, never secret or SDK detection.
    for name in ("gitleaks-scan.sh", "docs-check.sh", "pr-size-check.sh"):
        (scripts / name).write_text("#!/usr/bin/env bash\nexit 0\n")
    (scripts / "ensure-tool.sh").write_text(
        "#!/usr/bin/env bash\n[[ ${PROOF_GITLEAKS_MISSING:-0} == 1 ]] && exit 1\nprintf 'fixture-tool\\n'\n")
    for name in ("policy-gates.mjs", "feature-flag-expiry.mjs"):
        (scripts / name).write_text("// Explicit passing aggregation fixture.\n")
    (scripts / "stack-gates.sh").write_text(
        "#!/usr/bin/env bash\nfor arg in \"$@\"; do [[ \"$arg\" == --fast ]] && exit 0; done\n"
        "exit \"${STACK_FIXTURE_STATUS:-1}\"\n")
    for args in (["git", "init", "-q", "-b", "main"], ["git", "add", "."],
                 ["git", "-c", "user.name=Quality", "-c", "user.email=quality@example.invalid", "commit", "-q", "-m", "test: proof"]):
        result = run(args)
        if result.returncode:
            raise RuntimeError(result.stderr)
    sha = run(["git", "rev-parse", "HEAD"]).stdout.strip()
    command = [BASH_EXE, str(scripts / "local-proof.sh"), "--base", sha, "--json"]

    result = run(command)
    data = json.loads(result.stdout)
    counts = data["compliance"]
    check("failed full proof reports exact ran/pass/fail score counts",
          result.returncode == 1 and not data["ok"] and not data["execution_ok"] and
          counts == {"gates_configured": 6, "gates_run": 6, "passed": 5, "failed": 1,
                     "not_run": 0, "skipped": 0, "not_applicable": 0, "unknown": 0,
                     "scored": 6, "score_percent": 83} and
          "- Configured gates: 6 ran (5 PASS, 1 FAIL, 0 N/A); 0 NOT RUN, 0 SKIPPED, 0 unknown." in result.stderr and
          "- Compliance score: **83%** (5/6 scored outcomes passed;" in result.stderr, result)

    result = run(command + ["--fast"])
    data = json.loads(result.stdout)
    counts = data["compliance"]
    check("fast mode counts SKIPPED as non-passing without calling it a ran gate",
          result.returncode == 0 and data["execution_ok"] and not data["ok"] and
          not data["proof_complete"] and data["stack_mode"] == "fast" and
          counts["gates_run"] == 5 and counts["passed"] == 5 and counts["skipped"] == 1 and
          counts["scored"] == 6 and counts["score_percent"] == 83, result)

    result = run(command + ["--no-stack"])
    data = json.loads(result.stdout)
    counts = data["compliance"]
    check("no-stack is incomplete and its skipped gate lowers the score",
          result.returncode == 1 and not data["ok"] and data["stack_mode"] == "skipped" and
          counts["gates_run"] == 5 and counts["skipped"] == 1 and counts["score_percent"] == 83, result)

    result = run(command + ["--no-stack", "--allow-missing"])
    data = json.loads(result.stdout)
    check("allow-missing relaxes exit only, not proof or score",
          result.returncode == 0 and not data["ok"] and not data["proof_complete"] and
          data["compliance"]["skipped"] == 1 and data["compliance"]["score_percent"] == 83, result)

    result = run(command, {"PROOF_GITLEAKS_MISSING": "1"})
    data = json.loads(result.stdout)
    counts = data["compliance"]
    check("NOT_RUN is an explicit non-passing score outcome",
          result.returncode == 1 and not data["ok"] and counts["gates_run"] == 5 and
          counts["passed"] == 4 and counts["failed"] == 1 and counts["not_run"] == 1 and
          counts["scored"] == 6 and counts["score_percent"] == 66, result)

    result = run(command, {"STACK_FIXTURE_STATUS": "3"})
    data = json.loads(result.stdout)
    counts = data["compliance"]
    check("N/A counts as a ran gate but is excluded from the score denominator",
          result.returncode == 0 and data["ok"] and counts["gates_run"] == 6 and
          counts["passed"] == 5 and counts["not_applicable"] == 1 and counts["scored"] == 5 and
          counts["score_percent"] == 100, result)

    badge = "docs/compliance-score.svg"
    result = run(command + ["--badge", badge])
    data = json.loads(result.stdout)
    svg = (repo / badge).read_text()
    check("optional badge is a self-contained accessible local SVG for this score",
          result.returncode == 1 and data["compliance"]["score_percent"] == 83 and
          "<svg " in svg and 'aria-label="Configured gate score 83%"' in svg and
          "83%</text>" in svg and "href=" not in svg and "https://" not in svg, result)
    (repo / badge).unlink()

    result = run(command + ["--badge", "./docs/prefixed.svg"])
    check("one conventional leading ./ badge prefix is accepted",
          result.returncode == 1 and (repo / "docs/prefixed.svg").is_file(), result)
    (repo / "docs/prefixed.svg").unlink()

    outside = root / "outside.svg"
    absolute = root / "absolute.svg"
    unsafe_paths = [
        ("../outside.svg", "unsafe component"),
        (str(absolute), "must be relative"),
        (r"C:\outside.svg", "must be relative"),
        ("C:/outside.svg", "must be relative"),
        (r"\\server\share\score.svg", "must be relative"),
        ("docs/", "unsafe component"),
        ("docs//score.svg", "unsafe component"),
        ("docs/./score.svg", "unsafe component"),
        ("././docs/score.svg", "unsafe component"),
    ]
    for path, message in unsafe_paths:
        result = run(command + ["--badge", path])
        check("unsafe badge path is rejected: " + path,
              result.returncode == 2 and message in result.stderr and
              not outside.exists() and not absolute.exists(), result)
    result = run(command + ["--badge", ""])
    check("empty badge path is rejected", result.returncode != 0 and "--badge needs a file" in result.stderr, result)

    (repo / "docs/badge-directory").mkdir()
    result = run(command + ["--badge", "docs/badge-directory"])
    check("non-regular badge destination is rejected", result.returncode == 2 and
          "not a regular file" in result.stderr, result)

    linked = repo / "linked-output"
    leaf_link = repo / "docs/linked-badge.svg"
    (repo / "docs/badge-target.svg").write_text("leave this target unchanged\n")
    try:
        linked.symlink_to(root, target_is_directory=True)
        leaf_link.symlink_to("badge-target.svg")
    except (NotImplementedError, OSError) as error:
        print("  SKIP  symlinked badge-parent regression (symlink unavailable: " + str(error) + ")")
    else:
        result = run(["git", "add", "linked-output", "docs/linked-badge.svg", "docs/badge-target.svg"])
        if result.returncode:
            raise RuntimeError(result.stderr)
        result = run(["git", "-c", "user.name=Quality", "-c", "user.email=quality@example.invalid",
                      "commit", "-q", "-m", "test: symlink fixture"])
        if result.returncode:
            raise RuntimeError(result.stderr)
        current_sha = run(["git", "rev-parse", "HEAD"]).stdout.strip()
        symlink_command = [BASH_EXE, str(scripts / "local-proof.sh"), "--base", current_sha, "--json"]
        if linked.is_symlink():
            result = run(symlink_command + ["--badge", "linked-output/score.svg"])
            check("symlinked badge parent is rejected before writing outside the repository",
                  result.returncode == 2 and "symlinked badge directory" in result.stderr and
                  not (root / "score.svg").exists(), result)
        else:
            print("  SKIP  symlinked badge-parent regression (Git did not preserve the symlink)")
        if leaf_link.is_symlink():
            result = run(symlink_command + ["--badge", "docs/linked-badge.svg"])
            check("symlinked badge leaf is rejected without changing its target",
                  result.returncode == 2 and "symlink badge path" in result.stderr and
                  (repo / "docs/badge-target.svg").read_text() == "leave this target unchanged\n", result)
        else:
            print("  SKIP  symlinked badge-leaf regression (Git did not preserve the symlink)")

print(f"proof regressions: passed {passed}, failed {failed}; gate commands explicitly stubbed")
raise SystemExit(1 if failed else 0)
