# Stack rule examples: S1–S8

| ID | Rule | Why | Good example | Bad example |
|---|---|---|---|---|
| S1 | A clean, locked dependency install works | A fresh machine should receive the same dependency graph as CI. | Run `npm ci` from the committed lockfile. | Rely on a developer's untracked `node_modules` or change the lock during CI. |
| S2 | Tests pass | Tests catch regressions before they reach users. | Run the project's required test command and fix failures. | Mark the test gate successful after skipping its command. |
| S3 | The production build succeeds | Development mode can hide packaging and compilation errors. | Build the deployable artifact from a clean checkout. | Test only the dev server and assume the release build works. |
| S4 | Required gates fail on `SKIP`, `NOT RUN`, and `WARN`; `N/A` is reserved for inapplicable gates | Missing evidence must not look like a pass. | Require `test,build`; report an unrelated mobile gate as `N/A`. | Count a skipped required test as success or label it `N/A` to hide it. |
| S5 | Formatting, lint, and type checks meet the selected profile | These checks catch preventable defects consistently. | In `strict`, run and pass `format`, `lint`, and `types`. | Set strict mode but omit the lint and type gates. |
| S6 | Audit runtime dependencies for known vulnerabilities | Known vulnerable packages can expose deployed users. | Run the configured audit; report `NOT RUN` when its tool is absent. | Ignore an advisory or call a missing audit tool a pass. |
| S7 | Keep private backend hosts out of client bundles | Bundled values are visible to every user of the app. | Send browser requests through a public gateway; keep internal host config server-side. | Embed `api.internal.example` in client code. |
| S8 | Do not track signing keys or credentials; reject cleartext mobile URLs | Committed signing material and unencrypted traffic can expose apps and users. | Keep signing files outside Git and use HTTPS endpoints. | Commit a keystore or call an `http://` API from the app. |
