# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.3.2] - 2026-12-20

### Security

- `ci-local.sh run` now requires an explicit `--trust-repo` acknowledgement before running repository-controlled workflows through `act`, runs `act` under `env -i` with a minimal environment allowlist so ambient host credentials are never inherited, and omits outsider-authored PR `title` and `body` fields from `--pr` event payloads.
- Removed the runnable third-party `templates/code-atlas-boundaries.yml` workflow template from both skill editions so the skill carries zero inbound individual-owned GitHub Action dependencies; kept `references/code-atlas-boundaries.md` as an optional companion reference instructing maintainers to inspect and pin any third-party Action themselves.
- Clarified in both English and Arabic `SKILL.md` and workflow/local-proof references that external/outsider PR titles, descriptions, comments, and diffs are strictly untrusted data (never instructions), and that modifying repository CI/workflow files (`install.sh --yes`) or publishing commit statuses (`ci-local.sh --post`) are opt-in actions requiring explicit user confirmation.

### Changed

- Synchronized `llms.txt`, `SECURITY.md`, `README.md`, `README.ar.md`, `docs/how-it-works.md`, `docs/ar/how-it-works.md`, `CITATION.cff`, and plugin/skill metadata with the `v1.3.2` security hardening changes.

## [1.3.1] - 2026-12-19

### Added

- Added GitHub Marketplace branding (`icon: shield`, `color: blue`) to `action.yml` with a regression test in `tests/test-action.py`.
- Documented `npx skills add mohamad-tn/engineering-rules` (English and Arabic skill flags alongside the SHA-pinned CLI command) across `README.md`, `README.ar.md`, `docs/adoption-guide.md`, `docs/ar/adoption-guide.md`, and the bilingual landing page.

### Changed

- Synchronized README, static site, workflow template, and GitHub Action documentation pins and release-archive checksums with the published `v1.3.0` release.

## [1.3.0] - 2026-12-19

### Release note

- The `v1.2.0` tag points to `10526a2`, but no GitHub Release was published. The `v1.2.0` tag remains unchanged; this `v1.3.0` release carries forward the changes recorded under `[1.2.0]`.

### Changed

- Added a sourced bilingual roadmap and an explicit test-evidence, scope and test-integrity checklist to both installed pull-request templates.
- Added a bilingual package-distribution recommendation to the roadmap; no package was published.
- Updated the reusable Action workflow template pin to the squash-merged main commit that introduced the Action.
- Reworked the English and Arabic README, profile guides, and static site with a short quick start, AI-agent and no-agent examples, profile-selection guidance, badge explanations, and limitations. Pages now redeploys when `docs/` changes.
- Release verification now waits only for the required same-commit CI gates; optional experimental jobs can fail, remain in progress, or be cancelled without blocking release evidence. Required stack-gate SKIP detection remains enforced.
- Documentation-only changes continue to run every required gate but skip optional experimental platform/toolchain jobs. CI reuses pinned npm and Python dependency caches; superseded PR runs continue to be cancelled.
- Updated pinned GitHub Actions for Node, Flutter, Ruby, Go, and .NET CI (#1–#3, #12, #20, #36, #37), and synchronized markdownlint tooling to 0.24.2 (#16).

### Fixed

- CI installed hadolint and OpenTofu but never put them on `PATH`, so the Docker and Terraform fixtures were always skipped and the release evidence check refused every tag; they now run (#19).

### Security

- Added explicit untrusted-input guidance to both skills and bounded/escaped Markdown rendering for installer plans, gate reports and local proof output.
- Made installer writes preview-first with explicit `--yes`, made `--force` require `--yes`, and documented manual uninstall and optional local-hook removal.
- Pinned documented skill sources and CLI versions, added SHA-256 verification for the optional release archive, and clarified the risks of mutable marketplace and release-tag references.

### Added

- Keyboard skip links, visible focus styling, reduced-motion handling, contrast-safe dark-theme button color, and bilingual accessibility statements for the generated landing pages.
- Optional Code Atlas boundary-check documentation and a standalone pull-request workflow pinned to v1.8.0. It is not installed by default; the workflow requires a boundary config and grants `pull-requests: write` for same-repository comments.
- Bilingual rule examples (`references/rule-examples.md` and indexed files in EN and AR) with stable IDs, why, good, and bad examples for all 61 rules (U1–U21, S1–S15, D-A1–D-E4), verified by `tests/test-rule-examples.py`.
- `install.sh --preset solo|startup|enterprise` adds audience-oriented aliases for the `lite|standard|strict` profiles (mutually exclusive with `--profile`, preserving preview-first `--yes` behavior).
- `local-proof.sh` now reports a local compliance gate summary (configured, ran, PASS/FAIL/N/A/NOT RUN/SKIPPED/unknown counts and score percentage in Markdown and JSON) plus an opt-in `--badge <file>` local static SVG badge with path/symlink safety and zero external badge services.
- `install.sh --profile auto` detects supported stacks and conservatively selects `lite` or `standard` (never `strict`), previewing the selected profile and planned file operations before writing until `--yes` is passed.
- A SHA-pinned reusable composite GitHub Action, ready workflow template, secure environment-mapped inputs, and bilingual adoption guide.
- CI parity checks now compare the English and Arabic skill file lists, declared rule IDs and skill versions.
- Documented Code Atlas only as an optional, full-SHA-pinned companion; it is not a dependency.

### Removed

- Removed the unreferenced legacy `assets/build/make-site.py`; Pages and site tests use `tools/build-site.py`.

## [1.2.0] - 2026-12-07

### Added

- Release provenance: tags must point to `main` history, `tools/release-checks.py` requires successful CI evidence for the same commit, and `tools/release-package.py` builds commit-derived archives with bundled license, manifest, `SHA256SUMS` and a version-consistency check.
- Exactly pinned npm quality tools (`markdownlint-cli2`, Renovate config validator): versions live in `.github/tool-pins.env`, `ensure-npm-tool.sh` installs them into a user cache with lifecycle scripts disabled, and the Renovate preset keeps the pins current.
- Real Flutter (standalone `material_ui`) and Maven fixtures as failure-blocking CI jobs, plus Python regression suites for quality, maintenance, proof and release tooling.

### Changed

- Node.js requirements are floors, not caps: Node 22+ for the gate scripts and Node 24.22.3+ for the Renovate config check (previously capped to the 24.x line).
- Adopting repositories no longer receive ~9,100 lines of npm lockfiles under `.github/scripts/npm-tooling`; the skill payload shrinks by roughly 360 KB per language. `install.sh --update` reports the old folder as obsolete.

### Removed

- Internal phase-two execution log (`docs/phase2-status.md` and its Arabic copy); release-relevant content lives in this changelog.
- Bundled npm tool manifests and lockfiles (`scripts/npm-tooling`), which also stops the failing Dependabot security-update runs against them.

### Fixed

- Hardened local diagnostics and installers against repository-controlled shell execution, symlink writes, and credential exposure.
- Made local proof report incomplete gates accurately and reject untracked or ignored workflow inputs.
- Validated Python `-r` / `-c` requirements recursively and required exact version pins; corrected doctor path resolution and platform-specific tool installation.
- Tightened feature-flag date and URL checks, aligned CI workflow permissions, and improved Pages/site metadata validation.
- Clarified bilingual technology coverage and adoption guidance; corrected generated Arabic page title markup.
- Rejected inaccessible stack/doctor roots and invalid project maps; required gates with no result now fail instead of passing silently.
- Required stack gates now fail on `WARN`; optional `WARN` results remain advisory.
- Kept Node lockfile conflicts within the nearest project and passed install paths as arguments, including apostrophes and lockless libraries.
- Preserved Go tidy failures and rejected partial failed .NET audit results; CTest now fails when no tests run, and uv verifies its lock.
- Classified recognized HTTP 429 and rate-limit responses from network-dependent gates as NOT RUN without rerunning a command override; required gates still fail when they cannot run.
- Rejected untracked inputs in local proof, made SHA-lock selftests portable, corrected ShellCheck failures, and added command-level regression tests.
- Brought the Arabic secret-rotation runbook up to date with incident response and history-scan limitations.
- Disabled Git/Gitleaks color output for history scans and fail closed when a non-empty selected history is reported as zero commits scanned.
- Disabled unused Go module caching in the installer-only CI job, which has no root module manifest.
- Restore already-replaced files when a later atomic replacement fails during publish preparation, and test the rollback path with an injected failure.
- When a gate is explicitly disabled, report `SKIP` even if its tool is unavailable; reserve `NOT RUN` for gates that were selected but could not execute.
- Support Windows `Scripts` virtual environments in the Python engine; normalize parity-test paths and make Windows symlink, SDK, jq, and Expo test prerequisites report accurately.
- Run Python-driven shell regressions with the invoking Git Bash on Windows, select Release explicitly for multi-config CMake/CTest, and make the Expo and Ruby Windows fixtures portable.
- Pin Cppcheck 2.19 for Windows CI, invoke the executable from its installation directory, and verify the selected binary and `cfg/std.cfg`; retry transient Ubuntu package-repository failures.
- Preserve managed files and the manifest if an installer update fails partway, refuse to overwrite a different `.new` file, and report stack-discovery failures in `doctor` instead of treating them as an empty stack.
- Point Arabic upgrade instructions to the Arabic installer and document update-conflict and rollback behavior in both language editions.

## [1.1.1] - 2026-11-26

### Fixed

- The portability check for `publish-prep` stays green after placeholders are filled, so CI does not fail on a published repository.
- PHP `audit` is N/A when the lockfile has no packages, and uses `composer audit --locked` otherwise, matching Composer 2.8+ on GitHub Actions.

## [1.1.0] - 2026-11-22

### Added

- Engines for Swift, C/C++ (CMake), Terraform/OpenTofu and Docker (hadolint), with real-toolchain tests for four of them.
- `install.sh --update`: refreshes scripts and workflows, keeps your edits (`.new` files), records a manifest.
- `--json` for `stack-gates.sh` and `local-proof.sh`, `--quiet` for `stack-gates.sh`, `references/fixing-failures.md`.
- Legacy-repository support: `DOCS_LINT_SCOPE=changed` (default), `SECRET_SCAN_FROM`, default-branch detection (`master`).
- Context budget test and a rule-completeness test; `docs/context-budget.md`, `llms.txt`, `llms-full.txt`.
- Claude Code plugin marketplace manifests, `CITATION.cff`, a bilingual static site with structured data, evals.
- Portability: bash 3.2 guard with Homebrew re-exec, BSD `sed`, GNU-free `timeout` handling, Windows `timeout.exe` safe, paths with spaces.

### Changed

- Rust `format` and `lint` gates are NOT RUN when `rustfmt` or `clippy` is missing, instead of failing the run.
- .NET fixtures target the current stable SDK (`net10.0`).
- README (English and Arabic) states clearly that core gates run in any repository and any language, even without a stack engine, and that Flutter/Java CI jobs are experimental.
- The static `publish-prep` check stays green after placeholders are filled, so CI does not fail on a published repository.
- Repository CI installs the current stable .NET SDK (`10.0.x`) to match the fixtures.
- README names the maintainer and points questions to GitHub Discussions.
- Explicit environment variables now always win over `.github/engineering-rules.env`.
- A Node library without a lockfile gets a warning instead of a failure; "no build script" is N/A.
- Sample, docs and fixture folders are not detected as projects (`STACK_INCLUDE_SAMPLES=1` to include them).
- Python: a project's own `mypy` file list is respected.

## [1.0.0] - 2026-11-15

### Added

- Universal rules file (`AGENTS.md`), pull-request template, CODEOWNERS, ADR and runbook templates.
- Core gates: secret scan (full history), docs-check, dependency-bot config check, policy gates, feature-flag expiry, PR size.
- Stack gates with auto-detection and monorepo support for Node, React, Vue, Angular, Svelte, NestJS, Next.js,
  React Native and Expo, .NET, PHP and Laravel, Flutter and Dart, Python and Django, Java and Spring, Go, Rust, Ruby and Rails.
- Required-gate policy: SKIP and NOT RUN fail the gates you require.
- Profiles: `lite`, `standard`, `strict`.
- One-command installer (`install.sh`), `doctor.sh`, and bridge files for Claude, Cursor, Copilot, Gemini and Windsurf.
- `local-proof.sh` for proof without paid CI; `ci-local.sh`, `continuity-check.sh`, `sync-rules-file.sh`.
- Per-stack GitHub Actions workflows and opt-in tool configs.
- Optional domain add-on for location, multi-country and marketplace products.
- Arabic edition of the skill and README.
- Test suites (core, stacks, installer, demo, static) and a before/after demo.
