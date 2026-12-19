# Reusable GitHub Action

The root `action.yml` runs the same `local-proof.sh` gates used by the installer, without copying the gate scripts into the caller's repository. GitHub's workflow-template picker can offer [the ready workflow template](../.github/workflow-templates/engineering-rules.yml); you can also copy it to `.github/workflows/engineering-rules.yml`. The action reference is pinned to a full commit SHA, not a moving branch or tag.

## Inputs and defaults

| Input | Default | Purpose |
|---|---|---|
| `profile` | `standard` | Select `lite`, `standard`, or `strict`; values outside this set fail before gates run. |
| `base-sha` | empty | Pull-request base commit for docs and PR-size checks; omit on push. |
| `pr-title` | empty | Pull-request title for changelog rules; omit on push. |
| `pr-labels-json` | `[]` | JSON array of labels, including the documented exception labels. |

Pass pull-request fields as workflow inputs. The action maps every input through step-level environment variables and validates labels as JSON; it does not interpolate event text into shell source. `actions/checkout` must fetch the full history (`fetch-depth: 0`), because the secret scan checks Git history and the diff gates need the base commit.

The selected profile supplies defaults. If `.github/engineering-rules.env` exists, its simple `KEY=VALUE` entries take precedence over those defaults; the file is parsed as data, not sourced as shell. Repository-owned `.gitleaks.toml`, `docs/docs-map.yml`, `.github/docs-check/required-docs.json`, `.github/docs-check/.markdownlint.jsonc`, and `.github/scripts/pr-size-exclude.txt` are used when present. Otherwise the action uses its bundled templates. Tool versions and checksums come from the pinned action revision.
The template's `v1.0.0` comment is an initial action-API marker only; the full SHA is authoritative, and this change creates no tag or release.

## Security and limitations

The workflow template uses `pull_request`, read-only `contents` permission, and checkout with `persist-credentials: false`; it requests no secrets or write permission. Stack gates execute the caller's project commands and may contact its package registries or audit services, so treat pull-request code as untrusted. Do not switch to `pull_request_target` or expose secrets to these jobs. The wrapper does not edit tracked source files, though gate commands may create ignored build artifacts or caches; it does not configure branch protection, so require the check in repository settings if you want it to block merges.

Use an Ubuntu x86_64 runner (the template selects `ubuntu-24.04`). Bash and Node.js are set up by the workflow/action; pinned security and documentation tools may be downloaded and checksum-verified, and package-manager/audit commands can use the network. Existing repositories may fail until they add or customize the required documentation and configuration files. A missing required tool or gate is not treated as a pass; unsupported stacks are reported as not applicable.

The composite action is prepared for review, but this PR does not publish it to GitHub Marketplace or create a release/tag. The repository maintainer handles publication after review and merge.
