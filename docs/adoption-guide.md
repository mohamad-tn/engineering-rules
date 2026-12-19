# Adoption guide

## Pick a preset or profile

| Preset (`--preset`) | Existing profile | For | Size limit (warn / fail) | Required stack gates |
|---|---|---|---|---|
| `solo` | `lite` | solo work, prototypes | 600 / 1200 | `deps`, `test` |
| `startup` | `standard` (default) | small teams and most products | 400 / 800 | `deps`, `test`, `build` |
| `enterprise` | `strict` | teams, regulated products, public libraries | 300 / 600 | standard, plus `format`, `lint`, `types`, `audit` |

Presets are audience-oriented names for the existing profiles; `--profile lite|standard|strict`
remains supported. Use one selector, not both. Presets are starting points, not compliance certifications. The selected profile is
written to `.github/engineering-rules.env` only when that file does not already exist; use `--force`
only when you deliberately want to replace an existing file. You can edit any value later.

## Install as an Agent Skill

If you use an AI coding agent that supports Agent Skills, install the skill directly with `npx skills add`:

```bash
npx skills add mohamad-tn/engineering-rules
npx skills add mohamad-tn/engineering-rules --skill engineering-rules
```

Use `--skill engineering-rules` for English or `--skill engineering-rules-ar` for Arabic. For reproducible team or CI installs, prefer the full-SHA-pinned `npx --yes skills@1.11.0 add ...` command in [`README.md`](../README.md#option-b-as-an-agent-skill).

## Smart init preview

Preview a conservative profile choice and the exact files the installer plans to write:

```bash
bash skills/engineering-rules/scripts/install.sh --target ./my-project --profile auto
```

`auto` selects `lite` when no supported stack is detected, and `standard` when one or more supported stacks are detected. It never guesses `strict`, because regulatory or security requirements cannot be inferred reliably; choose `--profile strict` deliberately. Stack-detection errors stop the automatic selection before any writes. Review the preview, then rerun the same command with `--yes` to apply it. Existing files remain protected unless `--force` is passed.

## A new repository

```bash
# Preview the file operations first (you can also use --preset solo|startup|enterprise).
bash skills/engineering-rules/scripts/install.sh --target ./my-project --preset startup
# After review, repeat with --yes to apply.
bash skills/engineering-rules/scripts/install.sh --target ./my-project --preset startup --yes
```

The default is a no-write preview that lists each file to create and keeps existing files. Review it,
then repeat with `--yes` to apply it. To replace files, preview with `--force --dry-run`, then apply
with `--force --yes`. Installation never uses `sudo`. Fill the placeholders, run `doctor.sh`,
commit, then run `local-proof.sh`.

## An existing repository (the realistic path)

1. Preview with `--preset solo` (the `lite` profile); add `--yes` only after reviewing the listed file operations.
   To replace existing files, first preview with `--force --dry-run`, then apply with
   `--force --yes`.
2. Run `bash .github/scripts/local-proof.sh`. Expect failures; they are your backlog.
3. Fix the ones that matter first: committed secrets (rotate them), then missing lockfiles, then failing tests.
3b. Messy old markdown does not block you: in profiles `lite` and `standard` only the files a pull request changes are linted and link-checked (`DOCS_LINT_SCOPE=all` lints everything).
3c. Old secrets in history: rotate them, record an ADR, then set `SECRET_SCAN_FROM=<adoption commit>` in `.github/engineering-rules.env`. The scan then covers newer commits only and says so loudly.
4. For a gate you cannot satisfy yet, switch it off **on purpose**: `STACK_SKIP_GATES=audit` in
   `.github/engineering-rules.env`, with a dated comment and a task to remove it. A gate you switched off
   leaves the required list; one that silently does nothing does not.
5. Move to `--preset startup` (`standard`) when `lite` is green, then `--preset enterprise`
   (`strict`) when your team is ready for stricter required gates.

Old history that contains a secret: rotate the secret. Rewriting shared history is a separate decision;
the secret scan can be pointed at new commits only by your team's process, never by an ignore file.

## A monorepo

Every project is detected (`web/` Next.js, `api/` Go, `mobile/` Expo...) and gets its own run. Use
`STACK_EXCLUDE="examples/ third_party/"` to ignore folders, or `.github/engineering-rules.stacks` to list projects.
Each stack has its own workflow file; each runs only its engine (`--engine`).

## Several repositories (backend, web, mobile, infra)

One repository (`infra`) owns the shared gates, the rules file and the tool pins. The others use
`--layout member`, which installs `project-gates.multi-repo.yml`: it calls composite actions from `infra`, pinned to a
reviewed commit, so a repository cannot weaken a gate. Keep one `AGENTS.md`; open update pull requests with
`scripts/sync-rules-file.sh`. The `infra` layout is described in
[`templates/shared-actions/`](../skills/engineering-rules/templates/shared-actions).

## Upgrading the installed rules

```bash
# Preview each add, update, and conflict first.
bash skills/engineering-rules/scripts/install.sh --target ./my-project --update
# After review, repeat with --yes to apply.
bash skills/engineering-rules/scripts/install.sh --target ./my-project --update --yes
```

Run `--update` without `--yes` first. The preview lists each add, update, and conflict. `--update`
refreshes only what the skill owns (`.github/scripts/**` and the gate workflows). It remembers what it installed in
`.github/engineering-rules.manifest`: a file you did not touch is updated; a file you edited is kept and the new version is written
next to it as `.new`, so you can compare and merge. A different existing `.new` is never overwritten. If copying an update fails, the
installer restores the managed files and manifest. `AGENTS.md`, docs, CODEOWNERS and configs are never touched. If `.github/tool-pins.env`
differs from the new version's pins, you are told.

## Removing an adoption

For a committed adoption, review and revert the adoption commit. For an uncommitted adoption, use
the preview and `git status` to identify only files the installer created, then remove those files
individually. Keep files listed as kept and any file you or a teammate edited. There is no automatic
uninstall command. If you chose to install the optional local hook, run `pre-commit uninstall` to
remove `.git/hooks/pre-commit`.

## Branch protection (a setting, not a file)

On the default branch: require a pull request, one approval, code-owner review, and the checks
`project-gates / gates` and your `stack-*` checks; block force-push. `doctor.sh` reads these settings when `gh` is available.

## Day-two habits

- Update `docs/status.md` when a phase starts or ends.
- Keep `docs/rules-compliance.md` honest; count the Planned rows and let the number fall.
- Review `.github/tool-pins.env` and the Renovate preset on a schedule.
