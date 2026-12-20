# Optional Code Atlas boundary checks

Engineering Rules does not install, bundle, or require Code Atlas. [Code Atlas](https://github.com/mohamad-tn/code-atlas) is a separate, optional companion for architecture-boundary checks. This integration is not part of the installer or the default `project-gates.yml` workflow, and this skill ships no runnable third-party GitHub Action workflow template for it.

## What the check enforces

Code Atlas compares detected dependency edges with rules in `code-atlas.boundaries.json` at the repository root or `.code-atlas/boundaries.json`. A strict boundary check fails if the configuration is missing or a detected edge violates a rule. Review the [Code Atlas boundary documentation](https://github.com/mohamad-tn/code-atlas) for the current schema and limitations before adopting it.

## Adopting an optional third-party workflow

If a repository owner chooses to run Code Atlas (or any other third-party GitHub Action) in CI, inspect its upstream source and metadata first, write the workflow in your own repository, and pin the Action to a full commit SHA that you have reviewed yourself. Use `pull_request` rather than `pull_request_target`, and fetch full Git history (`fetch-depth: 0`) when comparing against the base commit.

Installing or updating Engineering Rules does not add, enable, or require any Code Atlas workflow.

## Permissions and side effects

Running a PR-commenting Action typically requires `contents: read` and `pull-requests: write` so it can create or update a sticky impact comment on same-repository pull requests (fork pull requests receive only a job summary, not a comment). Review every requested permission and comment side effect in the upstream `action.yml` before enabling it in your repository.

## Supply-chain and scanner limits

This skill has zero inbound third-party or individual-owned GitHub Action dependencies for Code Atlas. Any upstream Action you adopt independently may install runtime toolchains (such as Python) on the runner, and static boundary scanners detect only dependency edges they recognize; dynamic imports and string-based dependency injection are not detected.
