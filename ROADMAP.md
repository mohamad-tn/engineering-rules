# Roadmap

The reviewed reports point to three product opportunities: keep repository instructions concise, make test evidence explicit, and make scope changes easier to review. Community posts are individual experiences, not a measure of how common each problem is. The AGENTbench findings below apply to the study's Python tasks and tested agents only.

## Repository instructions can be ignored or truncated

Developers on Reddit and the Cursor forum describe rules being ignored or work continuing beyond a requested test or phase. A Codex issue reports that project instructions beyond a 32 KiB limit were silently omitted. [1] [2] [3] The AGENTbench study tested 300 SWE-bench Lite tasks from 11 popular Python repositories and 138 AGENTbench tasks from 12 niche Python repositories. Automatically generated context files slightly reduced task success and raised inference cost by 20–23% in those benchmark settings. Developer-written files improved results for three of four tested agent/model pairs on AGENTbench, while raising costs by up to 19%. The authors recommend keeping context focused on minimal, non-inferable requirements. [4]

A Hacker News discussion includes developers who turned repeated repository preferences into deterministic lint or pre-commit checks. The linked article argues that build, test, lint, and other automated feedback lets an agent discover mistakes while it works. Those checks provide feedback; they do not replace tests or human review. [5] [6]

**Proposed:** Keep the installed `AGENTS.md` concise and avoid claiming that prompt text enforces behavior. Continue turning critical requirements into deterministic gates. Consider an optional instruction-size warning only when maintainers supply an explicit budget; do not hardcode limits that vary by agent.

## A green test command can hide skipped tests

A Go test report on GitHub describes a missing `TEST_DATABASE_URL` causing every test to skip while `go test` still printed `ok` and returned zero. The agent reported the regression test as passing. The issue's maintainer recommends setting the required environment in the same command, showing verbose results, and treating `SKIP` as not run. [7] A Reddit developer likewise asks for actual test output and notes that execution evidence still cannot show whether an agent wrote weak tests. [8]

**Implemented in this roadmap PR:** The installed pull-request template asks contributors to record the exact test command, required setup, and actual outcome. It requires explicit reasons for `SKIP` or `NOT RUN` results and an explanation for test changes. This makes evidence easier to review; it does not prove that a test suite is strong.

## Changes can exceed the requested scope

A Cursor forum user reports asking an agent only to test and report, then receiving broad edits and work beyond stated stop conditions. A staff reply explains that Agent mode is autonomous by design and distinguishes it from Plan mode. [3] An OpenAI community thread contains similar user reports of unrelated edits, changed test wiring, and completion claims without live verification. The thread does not establish why the behavior occurred. [9]

**Implemented in this roadmap PR:** The pull-request template asks whether changed files match the agreed scope and requires an explanation for extra files. This gives reviewers a concrete check without adding a runtime dependency or promising that instruction files alone can constrain an agent.

## Package distribution: stay with the current path

**Recommendation: no registry package for now.** The repository already offers a Git-based Bash/Node installer. A registry wrapper would add a second distribution channel without replacing the current installation path.

| Option | Trust | Maintenance | Install friction |
|---|---|---|---|
| npm/npx | `npm exec` fetches and runs a remote package when needed; in non-interactive contexts it assumes `--yes`. OIDC trusted publishing avoids long-lived publish tokens, while provenance makes source/build origin verifiable; provenance does not prove code is benign. [10] [11] [12] | Adds a package name, versioning, release workflow, and a second artifact to test and maintain. OIDC and provenance reduce credential/origin risk, not release upkeep. | One `npx` command for npm users, but it downloads and executes registry code. [10] |
| PyPI with pipx | Trusted Publishing uses short-lived OIDC credentials. `pipx` isolates each app in its own virtual environment, but users still need to trust the package code. [13] [14] [15] | Adds Python package metadata, a publishing workflow, and a Python CLI or wrapper to keep aligned with the Bash/Node installer. | Users install `pipx` first; afterward `pipx install` or `pipx run` manages the app in an isolated environment. [14] [15] |
| No package (recommended) | Adds no registry artifact or package-publishing credentials; users can review the Git checkout. The source repository remains a trust dependency. | No extra package namespace, release workflow, or version synchronization to maintain. | Keep the current Git clone and Bash installer. This takes more steps than `npx` and requires Bash. |

Revisit npm only if users need a one-command package-manager path and maintainers accept a second release channel. PyPI is a poor fit unless the installer becomes a Python CLI. Do not publish a package as part of this item.

## References

[1]: https://www.reddit.com/r/ClaudeCode/comments/1qn9pb9/claudemd_says_must_use_agent_claude_ignores_it_80/ "CLAUDE.md says MUST use agent and Claude ignores it"
[2]: https://github.com/openai/codex/issues/13386 "AGENTS.md is silently truncated and instructions near the end ignored"
[3]: https://forum.cursor.com/t/agents-refusing-to-follow-instructions/149279 "Agents refusing to follow instructions"
[4]: https://arxiv.org/pdf/2602.11988 "Evaluating AGENTS.md: Are Repository-Level Context Files Helpful for Coding Agents?"
[5]: https://news.ycombinator.com/item?id=46656897 "Provide agents with automated feedback"
[6]: https://banay.me/dont-waste-your-backpressure/ "Don't waste your back pressure"
[7]: https://github.com/mattpocock/skills/issues/1517 "A run where every test was skipped is read as green"
[8]: https://www.reddit.com/r/ChatGPTCoding/comments/1x7g0hc/how_do_you_make_a_coding_agent_prove_it_actually/ "How do you make a coding agent prove it actually ran the tests?"
[9]: https://community.openai.com/t/codex-has-recently-started-ignoring-instructions-and-making-unsafe-patches/1382793 "Codex ignoring instructions and making unsafe patches"
[10]: https://docs.npmjs.com/cli/v11/commands/npm-exec/ "npm-exec"
[11]: https://docs.npmjs.com/trusted-publishers/ "Trusted publishing for npm packages"
[12]: https://docs.npmjs.com/generating-provenance-statements/ "Generating provenance statements"
[13]: https://docs.pypi.org/trusted-publishers/ "Publishing to PyPI with a Trusted Publisher"
[14]: https://packaging.python.org/guides/installing-stand-alone-command-line-tools/ "Installing stand-alone command-line tools"
[15]: https://pipx.pypa.io/ "pipx"
