# Stack rule examples: S9–S15

| ID | Rule | Why | Good example | Bad example |
|---|---|---|---|---|
| S9 | Pin Python requirements and migrate Django model changes | Unpinned packages drift; missing migrations lose schema changes. | Pin dependencies and include a migration for each model change. | Use an unbounded requirement and alter a model without a migration. |
| S10 | Keep `go.mod` tidy and commit `Cargo.lock` for binaries | Dependency metadata should describe the reproducible build. | Run `go mod tidy` and commit `Cargo.lock` for the executable. | Leave `go.mod` untidy or omit the binary's lockfile. |
| S11 | Test layer boundaries and banned APIs | Architecture rules prevent unwanted coupling from returning. | Add a test that rejects an infrastructure import from the domain layer. | Document the boundary but add no test for it. |
| S12 | Lint migration SQL and apply it to an empty CI database | A migration that works only on an old database can fail for new users. | Lint and apply every migration to a fresh database in CI. | Test only against a developer database with prior schema state. |
| S13 | Build container images from a clean context | Local-only files can make an image work on one machine and fail elsewhere. | Build using a checked-in Dockerfile and an explicit clean context. | Depend on an untracked file copied from the developer's home directory. |
| S14 | Run time-dependent tests in multiple time zones | Local-time assumptions can break for users elsewhere. | Run the suite under UTC and another supported IANA zone. | Test only in the maintainer's current time zone. |
| S15 | Build installable mobile test artifacts on demand and publish a checksum | Testers need a verifiable artifact without producing one on every PR. | Use a manual workflow to build an artifact and attach its SHA-256. | Share an unsigned test build with no version or checksum. |
