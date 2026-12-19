# Any kind of project

The rules are about delivery, not about what you build. Pick the row closest to your project.

| You are building | Profile | Stack gates you will use | Also useful |
|---|---|---|---|
| A SaaS or web app | standard | Next.js / React / Laravel / Django / Rails / .NET | bundle scan, migrations check |
| An online shop or marketplace | standard or strict | as above | the optional [domain module](../skills/engineering-rules/references/domain-optional.md) if you have location, regions or two-sided matching |
| A mobile app | standard | React Native, Expo, Flutter | keystore and cleartext checks, on-demand test builds |
| A REST or GraphQL API | standard | .NET, Node, Go, Java, Python, Rust, PHP | `audit`, schema or migration review |
| A library, SDK or CLI | strict | the language's engine | lockfile policy, `audit`, semantic versions |
| An internal tool or a script collection | lite | whatever you use | secret scan, tests |
| A content or marketing site | lite | Node (static site generators) | docs-check, link check |
| A game server or realtime backend | standard | Go, Rust, .NET, Node | continuity plan, load tests (yours) |
| A data or ML project | standard | Python | pinned requirements, `pip-audit`, notebooks excluded with `STACK_EXCLUDE` |
| Infrastructure as code, container images | `standard` | Terraform and OpenTofu, Docker | `tflint`, `trivy`, hadolint rules |
| A monorepo of several of the above | per project | all detected | one `AGENTS.md` for the whole repository |

## Choose a profile

| Profile | Good fit | Required stack gates | Other defaults |
|---|---|---|---|
| `lite` | Solo work, prototypes, small internal tools | `deps`, `test` | `WARN_LINES=600`, `FAIL_LINES=1200`; critical audit threshold; required-only docs map |
| `standard` | Most team projects; installer default | `deps`, `test`, `build` | `WARN_LINES=400`, `FAIL_LINES=800`; high audit threshold; docs map enabled |
| `strict` | Public libraries, regulated or security-sensitive projects | `deps`, `test`, `build`, plus strict-mode stack gates | `WARN_LINES=300`, `FAIL_LINES=600`; moderate audit threshold; lint all Markdown |

Choose `standard` when unsure. A stricter profile increases required checks and review effort; it does not replace project-specific tests, human review, or branch protection. Requirements vary by stack and available tools. A required check that cannot run must remain visible as `NOT RUN`, `SKIP`, or `WARN` rather than be called a pass.

## What does not depend on your idea

Small pull requests, secrets out of git, configuration as data, docs with code, expiring feature flags,
pinned dependencies, honest status, humans merge.

## What does depend on it

Add rules for your own domain as a numbered section of `AGENTS.md` (for example payments, health data,
children's data). Each new rule gets a row in `docs/rules-compliance.md` with an honest status, and an ADR.
