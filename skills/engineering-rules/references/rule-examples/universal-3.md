# Universal rule examples: U15–U21

| ID | Rule | Why | Good example | Bad example |
|---|---|---|---|---|
| U15 | Bound network calls, retry only idempotent work, and keep secrets/PII out of logs | Hangs, duplicate side effects, and sensitive logs create operational and privacy risks. | Set a timeout, retry a read safely, and redact credentials from errors. | Retry a charge indefinitely and log the authorization header. |
| U16 | Pin Actions to commit SHAs and verify downloaded tools by checksum | Mutable downloads can change without a reviewed code change. | Pin an Action to a full SHA with a version comment and verify the tool hash. | Use `actions/checkout@main` or `curl` an unverified binary. |
| U17 | Hash-lock cross-language artifacts that must match exactly | Copies can drift while still looking similar in review. | Verify English and Arabic scripts against one committed SHA-256 lock. | Make a one-line change to only one installer copy. |
| U18 | Limit CI waste with cancellation, path filters, timeouts, and caches | Duplicate or unnecessary jobs delay feedback and consume minutes. | Cancel superseded runs and skip stack builds for docs-only changes. | Run duplicate full matrices for every push with no timeout. |
| U19 | Give outside dependencies detection, fallback, switch-back, and a runbook | A dependency outage should not leave the team without a safe recovery path. | Document how to detect a CI outage, use local proof, and restore hosted CI. | Depend on one external service with no outage procedure. |
| U20 | Keep a runbook for each alert and label unverified procedures Planned | Responders need usable steps, not an unsupported claim of readiness. | Mark the untested recovery steps Planned and assign an owner to verify them. | Label a missing runbook Enforced or tested. |
| U21 | Pair rules-file changes with an ADR and compliance-table update | Readers need the reason for a rule and the check that enforces it. | Update the ADR and the rule's compliance row in the same PR. | Change `AGENTS.md` without recording why or updating its check mapping. |
