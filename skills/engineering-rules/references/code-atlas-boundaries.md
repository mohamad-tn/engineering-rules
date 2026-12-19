# Optional Code Atlas boundary checks

Engineering Rules does not install or require Code Atlas. [Code Atlas](https://github.com/mohamad-tn/code-atlas) is a separate, optional companion for architecture-boundary checks. This integration is not part of the installer or the default `project-gates.yml` workflow.

## What the check enforces

Code Atlas compares detected dependency edges with rules in `code-atlas.boundaries.json` at the repository root or `.code-atlas/boundaries.json`. The strict check fails if the configuration is missing or a detected edge violates a rule. Add and review the configuration before enabling the workflow. See the [v1.8.0 boundary reference](https://github.com/mohamad-tn/code-atlas/blob/v1.8.0/skills/code-atlas/references/boundaries.md) for the schema and limitations.

## Enable the workflow

Copy [`templates/code-atlas-boundaries.yml`](../templates/code-atlas-boundaries.yml) to `.github/workflows/code-atlas-boundaries.yml` only when the project has a valid boundary configuration. The workflow runs on pull requests and can be selected as a required check by the repository owner. It uses `pull_request`, not `pull_request_target`, and checks out full Git history so the action can compare against the base commit.

The workflow is separate from the standard gates. Installing or updating Engineering Rules does not add, enable, or require it.

## Permissions and side effects

The workflow grants `contents: read` and `pull-requests: write`. Code Atlas needs the write permission to create or update its sticky impact comment on same-repository pull requests. It always writes a job summary. Fork pull requests receive the summary but no comment. Review this permission and comment behavior before enabling the template. See the upstream [action metadata](https://github.com/mohamad-tn/code-atlas/blob/v1.8.0/action.yml).

## Version and limits

The template pins Code Atlas to the v1.8.0 commit `f45583c80f36aea57430122181ae9c72faf8b116`; it does not copy Code Atlas source into this repository. That action pins `actions/setup-python` by commit SHA but requests Python `3.x`, so the selected Python minor version can move. The boundary check detects only dependency edges the scanner recognizes; dynamic imports and dependency injection by string are not detected.
