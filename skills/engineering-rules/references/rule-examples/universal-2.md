# Universal rule examples: U8–U14

| ID | Rule | Why | Good example | Bad example |
|---|---|---|---|---|
| U8 | Pin dependencies, commit lockfiles, and review bot updates | Repeatable versions make builds and security updates reviewable. | Declare an exact version, commit the generated lockfile, and review the bot PR. | Use `latest` with no lockfile. |
| U9 | Require an ADR and allowlist entry for prereleases | Prereleases can change or break before stable guarantees apply. | Record the need and risk in an ADR, then allowlist the exact prerelease. | Add a `-beta` package version without recording the choice. |
| U10 | Keep environment-specific values in configuration | Hard-coded region values make deployments and market changes unsafe. | Read currency and time zone from validated region configuration. | Embed `USD` and `Europe/Berlin` in product logic. |
| U11 | Give every feature flag an owner, purpose, and expiry | Flags otherwise become unowned permanent branches. | Register an owner, reason, and future removal date for `new-checkout`. | Add `new-checkout` with no owner or expiry. |
| U12 | Fail when code still reads a retired flag | Stale branches leave dead behavior that can be reactivated accidentally. | Remove all reads of `old-checkout` before marking it retired. | Delete the registry row but leave `if (oldCheckout)` in code. |
| U13 | Record decisions as ADRs; keep unresolved choices open | Later maintainers need to know why a consequential choice was made. | Record options and trade-offs in an ADR, or list the unanswered question. | Pick a database silently and present the choice as settled. |
| U14 | Grant exceptions only with the required label and written reason | An exception should be visible and reviewable. | Add `pr-size-reason` with a specific reason for the oversized PR. | Ignore the failed size check without a label or explanation. |
