# ProfileStore

Crownfall vendors [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) as a
single ModuleScript because it is the only runtime dependency in Release 1.

| Field | Value |
| --- | --- |
| Source | `MadStudioRoblox/ProfileStore` |
| Commit | `45c9847cbcf1fc260369c50eb335aba7c35aecdd` |
| Version | 1.0.3 (per upstream `wally.toml`) |
| License | Apache License 2.0 |
| Local path | `src/server/Packages/ProfileStore.luau` |
| License text | `docs/third-party/ProfileStore-LICENSE.txt` |

## Why vendored

- One file, server realm only, no transitive dependencies.
- Pinning a commit makes builds reproducible without adding Wally to the toolchain.
- The file is excluded from editing; updates are an explicit, reviewable change.

## Updating

1. Read the upstream release notes and diff.
2. Download the new `ProfileStore.luau` at the chosen commit.
3. Replace `src/server/Packages/ProfileStore.luau`.
4. Update the commit/version table above.
5. Run `.\scripts\test.ps1` and a Studio save/rejoin test.
6. Commit with `chore(deps): update ProfileStore to <commit>`.

Never edit the vendored file directly. Local patches belong in `DataService` or a
wrapper, not in the package.
