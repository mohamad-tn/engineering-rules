<div align="center">

<img src="assets/banner.svg" alt="engineering-rules: guardrails for fast (and AI-written) code" width="100%">

[![CI](https://github.com/mohamad-tn/engineering-rules/actions/workflows/ci.yml/badge.svg)](https://github.com/mohamad-tn/engineering-rules/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Stacks](https://img.shields.io/badge/stacks-Node%20%7C%20Next.js%20%7C%20React%20%7C%20React%20Native%20%7C%20.NET%20%7C%20Laravel%20%7C%20Flutter%20%7C%20Python%20%7C%20Java%20%7C%20Go%20%7C%20Rust%20%7C%20Ruby-3fb950.svg)](skills/engineering-rules/references/stacks/README.md)
[![No paid CI needed](https://img.shields.io/badge/paid%20CI-not%20required-79c0ff.svg)](docs/ci-providers.md)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)

**English** · [العربية](README.ar.md) · [Website](https://mohamad-tn.github.io/engineering-rules/)

</div>

# engineering-rules

**Practical engineering guardrails for AI-assisted and human-written code.** Add a compact
`AGENTS.md`, reusable checks and stack-specific workflows to an existing Git repository. Run the
checks locally or wire the same scripts into CI; a proof block is available for committed changes.
The repository includes integration files for Claude Code, Cursor, Codex, GitHub Copilot, Gemini
and Windsurf. Exact coverage depends on the selected profile, stack, repository configuration and
which tools are installed.

```bash
# Preview the exact file operations; this does not write files.
bash skills/engineering-rules/scripts/install.sh --target ./my-project
# After reviewing the preview, repeat with --yes to apply it.
bash skills/engineering-rules/scripts/install.sh --target ./my-project --yes
```

Without `--yes`, the installer prints a file-by-file preview and changes nothing. Add `--profile auto`
to preview a conservative profile choice (`lite` without a supported stack, `standard` with one; `strict`
is never inferred). Review the preview, then repeat the command with `--yes` to write files. It never uses `sudo`.

It detects supported stacks (Node.js, Next.js, React, React Native, Vue, Angular, .NET, Laravel,
Flutter, Python, Java, Go, Rust, Ruby, Swift, C/C++, Terraform and Docker) and installs a starter
set of checks without overwriting existing files by default. Core checks are stack-independent;
stack-specific gates differ by engine and project configuration. An unsupported stack is not
reported as a successful stack run.

---

## The problem

Writing code has never been faster. Reviewing it has not. A coding assistant, or a rushed
Friday, produces a 1,300-line pull request that "works on my machine", and the usual
failures slip through:

| What goes wrong | Why it hurts |
|---|---|
| A `.env` file or key is committed | The secret is in git history forever; rotating it is now an incident |
| Currency, time zone, hosts and tax rates are typed into code | Every new market or environment needs a code change and a release |
| One pull request changes 1,300 lines | Nobody reviews it properly; bugs ride along |
| Code changes, docs and changelog do not | The docs lie within a month |
| A "beta" dependency sneaks in, or there is no lockfile | Builds differ between machines; you cannot reproduce a bug |
| Tests were skipped "just this once" | Green means nothing |
| Feature flags are never removed | Dead code paths pile up |
| CI minutes ran out, or CI is down | Work stops, or people merge without checks |
| An AI assistant "finishes" the task and says it works | Nothing proves it |

`engineering-rules` turns several recurring delivery risks into automated checks and documented
review practices. It is a configurable baseline, not a substitute for code review, incident
response, application-specific security testing or protected-branch policy.

## What it is

- **A short rules file** (`AGENTS.md`) that humans and AI assistants follow the same way.
- **Gates**: scripts that can fail a pull request when installed and configured as required CI checks.
  The runners are mainly Bash and Node; stack gates also need the project's tools, and some maintenance
  utilities use Python. Run them locally or on a compatible CI runner with those prerequisites.
- **Stack adapters** for Node, React, Vue, Angular, Next.js, React Native, .NET, Laravel, Flutter,
  Python, Java, Go, Rust, Ruby, Swift, C/C++, Terraform and Docker. Available gates vary by stack,
  project scripts, installed tools and profile; `SKIP`, `NOT RUN`, `WARN` and `N/A` are distinct outcomes.
- **Local results**: `local-proof.sh` runs the configured checks and prints a block for a committed
  change. It reports when a gate did not run; `--allow-missing` or `--no-stack` is not a passing proof.
  Its score counts passing configured top-level outcomes; `FAIL`, `NOT RUN`, `SKIPPED` and unknown
  statuses are non-passing, while `N/A` is excluded. To opt into a local README badge, generate
  `docs/compliance-score.svg` with `bash .github/scripts/local-proof.sh --badge docs/compliance-score.svg`
  and embed `![Local compliance score](docs/compliance-score.svg)`. It is a static snapshot with no
  external badge service, not a certification. Hosted CI and branch protection remain optional choices.
- **An Agent Skill** (`SKILL.md`) so an AI assistant knows how to adopt and follow all of this.

## Start in 60 seconds

From a parent directory, with `./my-project` already checked out as a Git repository:

```bash
git clone https://github.com/mohamad-tn/engineering-rules.git
bash engineering-rules/skills/engineering-rules/scripts/install.sh \
  --target ./my-project --profile standard --dry-run
bash engineering-rules/skills/engineering-rules/scripts/install.sh \
  --target ./my-project --profile standard --yes
cd my-project
bash .github/scripts/doctor.sh
```

Review the proposed files before adopting them. The first run can take longer than a minute if pinned tools need to be downloaded. After committing the adoption, run `bash .github/scripts/local-proof.sh` and disclose every `NOT RUN` or `SKIP` result.

Using an AI coding agent? You can also install the skill directly with `npx skills add mohamad-tn/engineering-rules` (see [Option B](#option-b-as-an-agent-skill) for English/Arabic skill flags and the SHA-pinned command).

## Why not just ask an AI to review?

An AI assistant can explain code and spot context-specific risks, but its review can vary between runs and it may miss a defect. Configured gates apply deterministic checks to every run. When you mark a gate as required in CI, it fails if the check fails or cannot run; branch protection must require that status to block merges. Network-dependent commands can still vary with external services.

The same scripts can run locally and in CI. In local mode, the built-in secret scan runs on your machine; engineering-rules has no service that receives the scanned source or secrets. Project commands and optional tools can still make network requests. Hosted CI processes source and logs under its provider's terms. Results are repeatable for the same inputs and tool versions, but they do not prove software is correct or secure.

## Use it with or without an AI agent

- **Without an agent:** install the files, run `bash .github/scripts/doctor.sh`, review the report, and run `bash .github/scripts/local-proof.sh` after committing the adoption.
- **With an agent:** ask it to read `AGENTS.md`, make a scoped change, run the configured gates, and report any `NOT RUN` result. For example: “Read `AGENTS.md`, fix issue 42, run the local proof, and report the commit and every gate result. Do not treat a skipped check as a pass.”

```mermaid
flowchart LR
    A[Developer or AI assistant] -->|small task| B[Branch]
    B --> C{Gates}
    C -->|secret scan| G[Proof block]
    C -->|docs-check| G
    C -->|policy + flags| G
    C -->|PR size| G
    C -->|stack gates| G
    G -->|pasted in the PR, or green CI| H[Human review]
    H -->|only a human merges| I[main]
```

## See the gates catch a real example

The same checkout feature, written twice. First as a typical fast pull request:

<img src="assets/demo-before.svg" alt="Five gates fail on the first version of the pull request" width="100%">

Then rewritten to the rules:

<img src="assets/demo-after.svg" alt="All gates pass on the rewritten version" width="100%">

This is not a mock-up. It is the real output of [`examples/shop-api/run-demo.sh`](examples/shop-api/run-demo.sh)
(saved in [`output-before.txt`](examples/shop-api/output-before.txt) and
[`output-after.txt`](examples/shop-api/output-after.txt)). Run it yourself:

```bash
bash examples/shop-api/run-demo.sh
```

## Before and after: your code

Everything below comes from the demo. The "before" is what a fast first draft often looks like.

### 1. Configuration typed into code

```diff
- const CURRENCY = "USD";
- const TIMEZONE = "Europe/Berlin";
- const TAX_RATE = 0.19;
+ const { loadConfig } = require("./config");   // reads the environment; a missing value is an error
```

The **policy gate** fails the first version: `currency code literal "USD"`,
`time-zone id literal "Europe/Berlin"`. A new market becomes a configuration change, not a release.

### 2. A network call that can hang, with a secret in the source

```diff
- const response = await fetch("https://api.example.com/charge", {
-   headers: { Authorization: "Bearer live_..." },
-   body: JSON.stringify({ total, currency: CURRENCY }),
- });
+ const response = await fetch("https://api.example.com/charge", {
+   headers: { Authorization: `Bearer ${config.apiKey}` },
+   body: JSON.stringify({ total: orderTotal(items, config.taxRate), currency: config.currency }),
+   signal: AbortSignal.timeout(config.timeoutMs),   // cannot hang
+ });
```

The rules file says every network call has a timeout and non-idempotent calls are never retried.
Reviewers and assistants check it; the *secret* part is caught by the secret scan (next).

### 3. A committed `.env`

```diff
- DATABASE_URL=postgres://admin:...@db.internal.example/shop     # .env, tracked in git
- PAYMENT_API_KEY=...
+ DATABASE_URL=                                                  # .env.example: names, never values
+ PAYMENT_API_KEY=
```

The **secret scan** reads the whole git history and fails with the rule name and the file.
The fix is to rotate the key *and* rewrite the branch before it is shared; a later "delete" commit is not enough.

### 4. One giant pull request

```text
This pull request changes 1331 lines, above 800.
Split it, or add the label pr-size-reason with a written reason.
```

Lockfiles, snapshots and generated code do not count. A 1,300-line paste of data was the problem here; it does not belong in the change.

### 5. Code without docs

```text
docs-check: code changed under "src/**" without a change in: docs/features/**, CHANGELOG.md
docs-check: CHANGELOG.md has no entry and the pull-request title type "feat" is not one of chore/ci/test
```

### 6. The pull request description

| Before | After |
|---|---|
| "feat: checkout. Works on my machine." | The [template](skills/engineering-rules/templates/PULL_REQUEST_TEMPLATE.md): summary, definition of done, risk and rollback, and a **proof block** with the commit, the date and PASS/FAIL per gate |

### What the stack gates catch

| Stack | An example of what fails |
|---|---|
| Node, React, Vue, Angular | no lockfile; failing `test`; `npm audit` finds a high-severity advisory |
| Next.js | the built client bundle contains your private API host |
| React Native, Expo, Flutter | a tracked keystore or `key.properties`; a cleartext `http://` URL; a drifting `pubspec.lock` |
| .NET | a warning (warnings are errors); a vulnerable NuGet package |
| Laravel, PHP | a syntax error; Pint or PHPStan findings; `composer audit` advisories |
| Python, Django | unpinned requirements; a model change without a migration |
| Java, Spring | failing `verify`; no Maven or Gradle wrapper (warning) |
| Go | `go.mod` not tidy; unformatted code; `go vet` findings |
| Rust | a clippy warning; a binary without `Cargo.lock` |
| Ruby, Rails | RuboCop and Brakeman findings; `bundler-audit` advisories |

On the Next.js test project in this repository the audit gate genuinely reports high-severity
advisories of its deliberately old Next.js version.

## Quick start

### Option A: one command (any repository)

```bash
git clone https://github.com/mohamad-tn/engineering-rules.git
git -C engineering-rules checkout 037690ceef830aeedc31d8d1a4c275e616c4f157
# Run this from a parent directory where ./my-project is an existing Git checkout.
bash engineering-rules/skills/engineering-rules/scripts/install.sh --target ./my-project \
     --profile auto --org my-org --project my-project --owner my-handle
# Review the selected profile and listed file operations, then apply them explicitly.
bash engineering-rules/skills/engineering-rules/scripts/install.sh --target ./my-project \
     --profile auto --org my-org --project my-project --owner my-handle --yes
cd my-project
bash .github/scripts/doctor.sh        # checks the setup, tells you what is left
git add -A && git commit -m "chore: adopt engineering rules"
bash .github/scripts/local-proof.sh   # runs configured gates; disclose any NOT RUN or SKIPPED result
```

Choose an audience preset with `--preset solo|startup|enterprise` (aliases for `lite|standard|strict`)
or select a profile directly with `--profile lite|standard|strict|auto`. Use one selector, not both;
the default stays `standard`. Presets are starting points, not compliance certifications.

Options: `--profile lite|standard|strict|auto`, `--preset solo|startup|enterprise`, `--stack auto|none|node,go,...`,
`--layout single|member`, `--agents all|none|claude,cursor,...`, `--stack-configs`, `--dry-run`,
`--yes`, and `--force`. The default is a no-write preview that lists files it would create and keeps
existing files. `auto` chooses `lite` if no supported stack is detected and `standard` otherwise;
`strict` remains a deliberate choice. To replace existing files, first preview with `--force --dry-run`,
then apply with both `--force --yes`.

Running the documentation gate requires Node.js 22 or newer and the Renovate configuration gate Node.js 24.22.3 or newer, plus npm.
The first run installs the exact versions pinned in `.github/tool-pins.env` into a user cache (never into your repository); later runs reuse that cache.

### Option B: as an Agent Skill

Copy [`skills/engineering-rules`](skills/engineering-rules) into your assistant's skills folder
(for Claude Code: `.claude/skills/engineering-rules/` in a project or `~/.claude/skills/` for all projects),
then ask: *"Adopt the engineering rules in this repository."* The assistant reads
[`SKILL.md`](skills/engineering-rules/SKILL.md), runs the installer, fills the placeholders and runs the proof.
For tools that read `AGENTS.md` (Cursor, Codex, Copilot, Gemini and others) the installer also writes small bridge files.
Optional convenience integrations can install the skill, but the marketplace and release tag are moving references. Prefer the pinned CLI command below, which fixes both the CLI version and source commit. Treat plugin marketplace installation as an explicit choice and review the source first:

```bash
# Quick install via skills CLI (interactive, or select the skill directly)
npx skills add mohamad-tn/engineering-rules
npx skills add mohamad-tn/engineering-rules --skill engineering-rules

# Recommended: exact skills CLI version and full source commit SHA
npx --yes skills@1.11.0 add mohamad-tn/engineering-rules@037690ceef830aeedc31d8d1a4c275e616c4f157 --skill engineering-rules --yes

# Optional: Claude Code plugin marketplace (tracks the repository's current marketplace content)
/plugin marketplace add mohamad-tn/engineering-rules
/plugin install engineering-rules@engineering-rules
```

Pass `--skill engineering-rules` for English or `--skill engineering-rules-ar` for Arabic.

The full commit SHA pins the skill source. Do not substitute a branch or moving tag for it.
Alternatively, download the `v1.3.1` release archive and verify its SHA-256 (matching `SHA256SUMS`
on the release):

```bash
curl -fL -o engineering-rules-1.3.1.zip https://github.com/mohamad-tn/engineering-rules/releases/download/v1.3.1/engineering-rules-1.3.1.zip
printf '%s  %s\n' '9ba32bd267ce8877bfc550cf85862ffad633f27d2e40d0b51f65e067736a0bd1' 'engineering-rules-1.3.1.zip' | sha256sum -c -
```

### Option C: copy what you need

Every file stands alone. Take only `gitleaks.toml`, or only the PR-size script, or only `AGENTS.md`.

## Using it every day

| You are | You do |
|---|---|
| **A developer** | Work in small tasks. Before asking for review: `bash .github/scripts/local-proof.sh` and paste the output. Quick loop while coding: `bash .github/scripts/stack-gates.sh --fast`. |
| **An AI assistant** | Read `AGENTS.md`. Never merge. Run the proof. If a requirement is missing, write an open question instead of guessing. |
| **A reviewer** | Check the proof commit equals the PR head and every row is PASS (none NOT RUN). Accept or reject written exceptions. |
| **A maintainer** | Keep `AGENTS.md` and `docs/rules-compliance.md` honest: every rule is Enforced, Review, Ops or **Planned**. |

CI runs the same scripts: [`project-gates.yml`](skills/engineering-rules/templates/project-gates.yml)
for the core gates and one small workflow per stack in
[`templates/stacks/`](skills/engineering-rules/templates/stacks).
For a reusable composite action and ready workflow template, see the
[GitHub Action guide](docs/github-action.md).

## Choose a profile

| Profile | Choose it when | Default emphasis |
|---|---|---|
| `lite` | You work solo, prototype, or maintain a small internal tool. | Requires dependency and test gates. Uses a smaller documentation and stack-gate set. |
| `standard` | You want the default for a team or most applications. | Requires dependency, test, and build gates, with the standard documentation map and audit threshold. |
| `strict` | You maintain a public library or a security-sensitive or regulated project. | Requires strict stack checks, lints all Markdown, uses a tighter change-size limit, and applies a stricter audit threshold. |

Start with `standard` if you are unsure, then adjust only after reviewing what the selected profile requires. Exact checks depend on the stack and installed tools; see the [profile guide](docs/project-types.md).

## What is inside

**Core gates** (every project): secret scan (full history, redacted, no ignore file) ·
docs-check (required docs, code-to-docs map, changelog, markdown lint, internal links) ·
dependency-bot config · policy gates (prerelease dependencies, hard-coded environment values) ·
feature-flag expiry · PR size.

**Stack gates** (per stack): `deps` · `format` · `lint` · `types` · `test` · `build` · `audit` · extras
such as `bundle-scan`, `secrets-files`, `migrations`, `mod-tidy`.

**Profiles**: choose `lite`, `standard`, or `strict` for the desired required gates and review burden (or `auto` to preview and choose `lite` without a supported stack or `standard` with one; `strict` is never inferred); see [Choose a profile](#choose-a-profile).

**Also**: a rules file starter, PR template, CODEOWNERS, pre-commit hook, Renovate preset, ADR and
runbook templates, a phase-gate checklist, a delivery-continuity plan (what to do when CI is down),
bridge files for AI assistants, and an optional [domain add-on](skills/engineering-rules/references/domain-optional.md)
for location-based, multi-country and marketplace products. See [why each rule matters, with good
and bad examples](skills/engineering-rules/references/rule-examples.md). The optional [Code Atlas companion](skills/engineering-rules/references/code-atlas-boundaries.md)
can check detected architecture-boundary violations through an optional workflow you author and pin yourself; this skill does not install it or ship a runnable workflow template for it.

## Works with any idea, not only one kind of product

The core is about how software is delivered, not what it does. It fits any software project,
in any language: core gates always run, and stack-specific install, lint, test and build gates
run when a matching engine exists. It has been shaped to fit:

| Project | Notes |
|---|---|
| SaaS and web apps | all gates; Next.js, React, Laravel, Django, Rails, .NET |
| Mobile apps | React Native, Expo, Flutter; keystore and cleartext checks |
| APIs and backends | .NET, Node, Go, Java, Python, Rust, PHP |
| Libraries and packages | choose the profile deliberately; a published Node library without a lockfile warns rather than failing like an application |
| Internal tools, scripts, CLIs | `lite` profile |
| Content sites and marketing pages | docs-check, secret scan, size gate |
| Monorepos | every project found runs, each with its own stack |
| Location, multi-country, on-demand marketplaces | add the optional domain module; nothing else changes |

More in [`docs/project-types.md`](docs/project-types.md).

## How it works, and why it is built this way

- **Small core, optional adapters.** The universal rules fit on a page. Stacks and the domain module are separate files you load only if you need them.
- **Scripts, not a service.** No always-on product service or account is required. The gate runners are mainly Bash and Node; some maintenance and release utilities use Python. Commands may download pinned tools, contact package registries or audit services, or make other network requests through your project's own commands. Hosted CI processes your source and logs under its provider's terms. Downloaded tools are checksum-verified.
- **Verifiable releases.** Release ZIPs and `SHA256SUMS` receive GitHub artifact attestations; consumers can verify the source workflow and file hashes ([instructions](docs/how-it-works.md#verifying-release-assets)). Provenance supports origin verification; it does not prove that the software is bug-free or secure.
- **"Nothing ran" is never green.** Gates are PASS, FAIL, SKIP, NOT RUN, WARN or N/A. Required SKIP, NOT RUN or WARN results do not satisfy `STACK_REQUIRE`; N/A remains non-applicable.
- **Honest status.** Every rule is marked Enforced, Review, Ops or **Planned** ([rules index](skills/engineering-rules/references/rules-index.md)).
- **Works without paid CI.** If hosted CI is off, run the same scripts locally and paste the proof; there is a four-level fallback plan ([continuity](skills/engineering-rules/references/continuity.md)).
- **Humans merge.** Assistants never do.

Read more: [`docs/how-it-works.md`](docs/how-it-works.md).

## Optional companion

[Code Atlas](https://github.com/mohamad-tn/code-atlas) maps repository structure for focused onboarding and impact analysis. It is a separate project; engineering-rules neither installs nor depends on it. To install its Agent Skill from the v1.8.0 release commit:

```bash
npx --yes skills@1.11.0 add mohamad-tn/code-atlas@f45583c80f36aea57430122181ae9c72faf8b116 --skill code-atlas --yes
```

## Built for AI agents

The skill is deliberately small, so an agent receives **every** rule without filling its context window.

| What | Size (estimated) | When it is loaded |
|---|---|---|
| Skill name and description | about 250 tokens | always |
| `SKILL.md` | about 1.6k tokens, 80 lines | when the skill triggers |
| `AGENTS.md` (the complete binding rules) | about 1.5k tokens, 90 lines | every session in an adopting repository |
| One reference file | at most 2.6k tokens | only when the task needs it |
| Everything essential in one file | about 7.7k tokens ([`llms-full.txt`](llms-full.txt)) | for tools that fetch a single URL |

A test (`tests/test-context.sh`) enforces these budgets and fails if a binding rule is missing from the always-loaded
`AGENTS.md`. Results are machine-readable too: `local-proof.sh --json` and `stack-gates.sh --json`, and
[`fixing-failures.md`](skills/engineering-rules/references/fixing-failures.md) tells an agent how to repair each failure
without weakening a gate. Token counts are estimates; Arabic uses roughly twice as many tokens per word.

## Upgrading

New version of the skill? Refresh the scripts and workflows without losing your edits:

```bash
bash skills/engineering-rules/scripts/install.sh --target ./my-project --update --yes
```

Run `--update` without `--yes` first to preview each add, update or conflict. Files you changed
are kept and the new version is written next to them as `.new`; an existing different `.new` file
is never overwritten. If an update copy fails, the installer restores the managed files and
manifest. Your `AGENTS.md`, docs and configs are never touched.

## Removing an adoption

If the adoption was committed, review the commit and revert that commit. If it was not committed,
use the install preview and `git status` to identify only files the installer created, then remove
those files individually. Do not remove files listed as kept or replace user-edited files. The
installer has no automatic uninstall mode. If you separately installed the optional hook, remove it
with `pre-commit uninstall`.

## How it compares

| Tool | What it does well | What this adds |
|---|---|---|
| pre-commit, Husky | run checks on one machine before a commit | the same checks in CI and as pasted proof, plus rules for AI agents |
| MegaLinter, Super-Linter | lint many languages in CI | delivery rules (secret history, docs with code, PR size, flag expiry), a required-gate policy, proof without CI |
| Danger, reviewdog | comment on pull requests | failing checks you can also run locally or on a compatible CI runner |
| SonarQube, Snyk, Dependabot | deep code quality and vulnerability analysis | a small floor that runs your ecosystem's audit; use them together |
| A rules file alone (`AGENTS.md`, `CLAUDE.md`) | tells an agent what to do | gates that check the agent really did it |

## Tested, not just written

```bash
bash tests/run-all.sh
```

| Suite | What it proves |
|---|---|
| core | each gate passes on good input and fails on bad input |
| stacks | positive and negative fixtures using real toolchains and command-level stubs; which checks run depends on installed tools and the CI runner (see the test matrix) |
| installer | installation, idempotence, options, doctor, local proof in an adopted repository in both language variants, and safe updates |
| demo | the before/after demo keeps telling the truth |
| parity | the Arabic edition mirrors the English one: same files, byte-identical scripts, same sections, tables and code blocks |
| portability | macOS (bash 3.2, BSD sed, no GNU timeout) and Git Bash differences, simulated; paths with spaces |
| adoption | legacy repositories (old docs, old secrets, `master` branch) and `--json` output for agents |
| context | the context budget, and every binding rule stated in the always-loaded `AGENTS.md` |
| static | shellcheck, workflow lint, JSON/YAML, markdown lint, links, no secret-looking strings |

Some toolchains cannot run everywhere; the exact matrix, and which parts run for real, is in
[`docs/testing.md`](docs/testing.md). The repository's own CI runs the suites on GitHub.

See [ACCESSIBILITY.md](ACCESSIBILITY.md) and [its Arabic edition](ACCESSIBILITY.ar.md) for the verified support of both landing pages.

## FAQ

**Do I need an AI assistant to use it?** No. It is useful for any team; the assistant files and the skill are extras.

**Will it slow me down?** The loop is: small task, one command, paste proof. The gates are what you would otherwise discover in review or in production. Use `--fast` while coding and the `lite` profile for prototypes.

**My repository is a mess. Where do I start?** Start with `lite`, fix what fails, then move to `standard`. See [`docs/adoption-guide.md`](docs/adoption-guide.md).

**Can I use GitLab, Bitbucket or Jenkins?** Yes. The gates are scripts; call them from any pipeline ([`docs/ci-providers.md`](docs/ci-providers.md)).

**Windows?** Use WSL or Git Bash. The scripts are bash.

**Is it opinionated?** About the process, yes: small pull requests, secrets, docs with code, honest status. Every threshold and gate is configurable, and an exception is a label with a written reason.

More questions: [`docs/faq.md`](docs/faq.md).

## Roadmap

- For sourced developer pain points and proposed priorities, see the [research roadmap](ROADMAP.md).
- More engines (Kotlin Multiplatform, Elixir, Scala, Deno, Bazel) are welcome: see [CONTRIBUTING](CONTRIBUTING.md#add-a-stack).
- Architecture tests, migration linting, container build proofs and time-zone matrices are **Planned**: the guide describes them but they depend on your code and database, so they are not turnkey gates.

## Badges and limitations

The badges at the top link to this repository's CI workflow, license, stack list, local-use guidance, and contribution page. The CI badge reports this repository's workflow status; it says nothing about CI or branch protection in an adopting repository. The stack badge is a summary, not a promise that every gate applies to every project. “No paid CI needed” means the scripts can be run locally; it does not mean all optional tools or third-party services are free.

engineering-rules is a configurable baseline, not a code reviewer or a complete security program. Gates cover only configured rules and supported stacks, and many depend on tools and project commands installed by the adopting team. A required gate that cannot run must remain `NOT RUN`, `SKIP`, or `WARN`, not be described as a pass. Flutter and Java CI jobs in this repository are experimental. The scripts use Bash and Node; native Windows shells are unsupported, so use WSL or Git Bash. Hosted CI and third-party tools have their own data-handling terms. Human review, application-specific tests, and branch protection remain the team's responsibility.

## Contributing

Ideas, bug reports and new stack engines are welcome. Read [CONTRIBUTING](CONTRIBUTING.md).
Questions and ideas belong in [Discussions](https://github.com/mohamad-tn/engineering-rules/discussions).
Bug reports and pull requests go through [Issues](https://github.com/mohamad-tn/engineering-rules/issues).
Please follow the [code of conduct](CODE_OF_CONDUCT.md). Security reports: [SECURITY](SECURITY.md).

## Maintainers

[Mohamad Tonbary](https://github.com/mohamad-tn)

## License

[MIT](LICENSE). If this saves you a bad Friday, a star helps others find it.
