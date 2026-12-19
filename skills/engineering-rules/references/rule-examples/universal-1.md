# Universal rule examples: U1–U7

| ID | Rule | Why | Good example | Bad example |
|---|---|---|---|---|
| U1 | One canonical rules file; synced copies stay byte-identical | Conflicting copies give people and agents different instructions. | Edit the owner copy, run the sync script, and verify its hash. | Edit only `api/AGENTS.md` and leave the other copies stale. |
| U2 | Keep phases and pull requests small | Reviewers can understand and test a focused change. | Split an API change and an unrelated UI redesign into separate PRs. | Submit a 1,300-line PR that mixes refactoring, features, and formatting. |
| U3 | Pass task gates before review and provide proof | A claim is not evidence that the exact change passed. | Link CI for the PR head or paste `local-proof.sh` output. | Write “works on my machine” without gate results. |
| U4 | Run a phase gate after each phase; failures block the next | Unresolved phase failures can invalidate later work. | Fix the failed acceptance check before starting the next phase. | Continue to phase 2 while phase 1's smoke test fails. |
| U5 | Assistants do not merge; humans review and merge | A person remains accountable for the change entering the shared branch. | Open a PR and wait for a human approval and merge. | Have an assistant approve and merge its own PR. |
| U6 | Keep secrets out of Git; scan history, rotate findings, never allowlist | Deleting a secret later does not remove it from Git history. | Revoke the exposed key, replace it, and scan the affected history. | Delete the key in a later commit or suppress the scanner finding. |
| U7 | Update required documentation with code | Users need instructions that match the shipped behavior. | Update the guide, docs map, and changelog in the feature PR. | Change an option but leave its usage guide and changelog unchanged. |
