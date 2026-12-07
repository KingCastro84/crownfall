# Crownfall — agent guide

Read `DESIGN_RULES.md` before changing anything. It contains the invariants that are
not negotiable.

## What we are building

Crownfall is a Roblox experience: raise a pet into a beast, defend it from a King's
hunters, evolve it, then choose when to face the King. Release 1 is a single-player
PvE vertical slice.

- Locked design decisions: `docs/DECISIONS.md`
- Current scope and checkpoints: `docs/MILESTONES.md`
- Cut or deferred ideas: `LATER.md`
- Third-party code: `docs/third-party/`

## Stack

- Roblox Studio, with a separate dev place and live place
- Rojo 7.7.1 for source ↔ place sync
- Lune for headless tests of pure Luau modules
- git, one branch per milestone
- ProfileStore (vendored, Apache-2.0) for session-locked player data

## Layout

```
src/shared/            ReplicatedStorage.Shared
  Config.luau          every tuning number
  Types.luau           canonical persisted/wire shapes
  Hello.luau           M0 boot check
  Domain/              pure data rules (no Roblox services)
src/server/            ServerScriptService
  Bootstrap.server.luau
  Services/            DataService, ChronicleService
  Dev/                 Studio-only harnesses
  Packages/            vendored third-party modules
src/client/            StarterPlayer.StarterPlayerScripts
  Controllers/
tests/                 Lune tests
docs/                  decisions, place setup, milestones
scripts/               build / serve / test
```

## Commands

Run from the repo root. `scripts/` adds Rokit's bin directory to `PATH` for you.

```powershell
.\scripts\build.ps1    # rojo build -> Crownfall.rbxlx
.\scripts\serve.ps1    # rojo serve for Studio live sync
.\scripts\test.ps1     # lune tests
```

## Conventions

- Luau `--!strict` in every module. Tabs for indentation.
- Server-only writes. Clients request; services validate.
- Pure domain logic lives in `src/shared/Domain` and must not require Roblox
  services. Services inject what they need so the logic can be tested in Lune.
- One service per file under `src/server/Services`.
- Never edit `src/server/Packages/ProfileStore.luau`. Update it through the procedure
  in `docs/third-party/ProfileStore.md`.
- Add a test for every rule in a domain module.
- Commit in small pieces with conventional messages, for example
  `feat(m1): add session-locked DataService`.
- Do not hardcode tuning values. Add them to `Config` with a comment if provisional.

## Before a milestone is done

1. `scripts/test.ps1` passes.
2. `scripts/build.ps1` produces a place with no Rojo errors.
3. The checkpoint in `docs/MILESTONES.md` is verified, or the exact remaining manual
   step is reported clearly.

## Reporting

After a milestone or any other significant stage, stop and post a report before
moving on:

- **What changed**: files added or modified, with the commit range.
- **Why**: the rule or checkpoint each change serves.
- **Evidence**: test count, build result, and what was actually observed in Studio.
- **Unverified or open**: the exact remaining manual step, or `none`.
- **Next**: what you propose to do, then wait for approval.

Keep it short enough to read in one screen. Do not start the next milestone until
the report has been read.
