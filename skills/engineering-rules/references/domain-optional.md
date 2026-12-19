# Domain add-on (optional)

> **Optional.** Load this file only if your product is location-based, runs in more
> than one country or region, or is an on-demand marketplace (two sides that are matched
> in real time). A plain CRUD app or a content product skips it entirely: nothing in
> `SKILL.md`, the templates or the gates depends on it.
>
> Each rule has an illustrative good and bad example. Examples do not add a gate or change the rule's status.

## How to adopt a module

1. Pick the modules that match your product.
2. Copy each chosen rule into a section 9 ("Domain rules") of your `AGENTS.md`.
3. Add its row to `docs/rules-compliance.md` with an honest status.
4. Add a check only when you can write one; otherwise leave it as **Review** or **Planned**.

All rules below start as **Review** or **Planned**: the package ships no gate for them.

## A. Location data

| ID | Rule | Why | Good example | Bad example | How to check |
|---|---|---|---|---|---|
| D-A1 | Collect the least precise location that does the job; coarse for browsing, precise only for an active trip or delivery | privacy and trust | Show a coarse area while browsing; request precise location only after a trip starts. | Track precise location every time the user opens the map. | review of each location use |
| D-A2 | Set and document a retention period for location history; delete or aggregate after it | legal exposure | Document a retention window and aggregate or delete older points. | Keep every location point forever without a retention rule. | scheduled job plus runbook (**Planned**) |
| D-A3 | Never log raw coordinates with a user identifier | logs travel widely | Log a coarse region and request ID without coordinates or user identity. | Log latitude/longitude beside the user's account ID. | log review; a redaction test (**Planned**) |
| D-A4 | Treat a location as untrusted input: validate range, rate and plausibility | spoofing and bad data | Reject out-of-range coordinates and implausible update rates. | Accept client-supplied coordinates without validation. | unit tests on the validator |
| D-A5 | Ask permission in context, explain why, and work (degraded) when it is refused | store rules and users | Explain location use when a trip starts and allow manual entry if refused. | Ask for location on first launch with no explanation and block all use if refused. | UI review |

## B. More than one country or region

| ID | Rule | Why | Good example | Bad example | How to check |
|---|---|---|---|---|---|
| D-B1 | Currency, tax, legal text, phone format, address format and supported languages are configuration per region, not code | adding a region must not need a release | Load validated currency and tax settings from the selected region. | Hard-code `USD` and a single tax rate in product logic. | the Universal literals gate (U10) already catches hard-coding |
| D-B2 | Store and compute time in UTC; keep the region's IANA time-zone id; format only at the edge | daylight-saving and travel bugs | Store UTC instants with an IANA zone and format in the user's view. | Store an ambiguous local timestamp such as `2026-11-01 01:30`. | run time suites under several zones (S14 in the Swift adapter) |
| D-B3 | Money is an integer in minor units plus a currency code; never a float | rounding errors | Store 1099 minor units with the `USD` code. | Store money as the floating-point value `10.99`. | unit tests; a lint rule where available |
| D-B4 | Data residency and consent differ by region; record where each class of data lives | compliance | Maintain a data map by data class, storage region, and consent basis. | Store every class of data globally without recording region or consent. | a data map in `docs/` (**Planned**) |
| D-B5 | A region can be switched off without a deploy (kill switch) | incidents and regulation | Disable a region through a reviewed runtime configuration flag. | Require a code release to stop serving an affected region. | feature-flag registry with expiry (U11) |

## C. On-demand marketplace (two sides matched in real time)

| ID | Rule | Why | Good example | Bad example | How to check |
|---|---|---|---|---|---|
| D-C1 | Define the state machine of a request (created, offered, accepted, active, completed, cancelled) and allow only listed transitions | races and stuck states | Reject `completed → accepted` because it is not an allowed transition. | Assign a status from arbitrary client input. | state-machine tests |
| D-C2 | Every action that can be repeated by a retry or a double tap is idempotent (accept, pay, cancel) | duplicate charges and trips | Reuse an idempotency key and return the original payment result on retry. | Charge again whenever the client repeats a timed-out payment request. | idempotency-key tests |
| D-C3 | Matching and ranking rules are documented and reviewed for fairness; changes get an ADR | trust on both sides | Explain ranking signals and review changes in an ADR. | Change provider ranking weights without documenting or reviewing the effect. | ADR plus review |
| D-C4 | Verify providers before they can take work; re-verify on a schedule | safety | Require a verified status and schedule re-checks. | Approve a provider once and never re-check their credentials. | runbook, admin audit (**Planned**) |
| D-C5 | Payments and payouts are reconciled on a schedule; mismatches raise an alert | money bugs hide | Reconcile processor and ledger totals daily and alert on a difference. | Assume processor totals match the ledger without comparison. | reconciliation job plus runbook (**Planned**) |
| D-C6 | Provide a safety path (report, block, emergency contact) with an owner and a response target | harm reduction | Offer report and block actions with a named responder and response target. | Provide a generic contact form with no owner or response target. | UI review, runbook |
| D-C7 | Rate-limit public and anonymous endpoints; list every anonymous endpoint in an allowlist that needs owner review | abuse | List each public endpoint with an owner and request limit. | Expose anonymous endpoints without limits or an inventory. | allowlist file plus architecture test (**Planned**) |

## D. Real-time and weak connectivity

| ID | Rule | Why | Good example | Bad example | How to check |
|---|---|---|---|---|---|
| D-D1 | Show connection state honestly (online, reconnecting, offline) and never lose a user action silently | field use | Show reconnecting and preserve a pending action until it is acknowledged. | Show “saved” while offline and silently drop the action. | UI review, e2e test with the network off |
| D-D2 | Queue offline actions with an idempotency key and replay them in order | no duplicates | Persist ordered actions with stable keys and replay each once. | Replay a payment action twice after reconnecting. | replay tests |
| D-D3 | Reconnect with backoff and jitter; resume from the last known state | thundering herd | Increase retry delays with jitter and resume from a saved cursor. | Reconnect in a tight loop and reload the entire history. | unit tests on the backoff |
| D-D4 | Degrade gracefully when the real-time channel is down (polling or a stale-data banner) | availability | Poll at a bounded rate and label displayed data as stale. | Keep showing frozen data as live after the channel disconnects. | game-day check in the phase smoke test |

## E. Languages and layout

| ID | Rule | Why | Good example | Bad example | How to check |
|---|---|---|---|---|---|
| D-E1 | Every user-facing string comes from a catalog; a missing key fails CI | silent English fallbacks | Use a catalog key and fail the locale check when its translation is missing. | Hard-code an English button label in a localized screen. | a key-parity test per locale (**Planned** until you add it) |
| D-E2 | Right-to-left layouts are tested, with mirrored icons where meaning depends on direction | broken screens | Test RTL and mirror a directional back arrow. | Keep a left-pointing back arrow in RTL when direction carries meaning. | screenshot or e2e test per direction |
| D-E3 | Numbers, dates and currency use locale formatting at the edge only | wrong separators | Store normalized values and format them for the active locale in the UI. | Render `1,234.50 USD` identically in every locale. | unit tests |
| D-E4 | Error messages come from a catalog with a stable code, in every supported language | support and translation | Return `PAYMENT_DECLINED` and show its localized catalog text. | Return a raw English exception to every user. | catalog parity test (**Planned**) |

## F. Keeping it optional

- Do not reference this file from the default path.
- Do not add a gate that needs these rules to `project-gates.yml`; add a separate workflow.
- A project that drops the module deletes section 9 of its `AGENTS.md` and the matching
  compliance rows, and nothing else changes.
