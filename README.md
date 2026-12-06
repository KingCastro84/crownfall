# Crownfall

Raise a young creature into a titan, then use it to conquer kingdoms and overthrow the
Kings. Release 1 is a single-player PvE vertical slice for Roblox.

The repository is the source of truth. Place files are build artifacts.

## Prerequisites

- Roblox Studio
- [Rokit](https://github.com/rojo-rbx/rokit) — installs the pinned Rojo and Lune
- The Rojo Studio plugin

```powershell
rokit install
```

## Commands

```powershell
.\scripts\build.ps1    # build Crownfall.rbxlx
.\scripts\serve.ps1    # live sync into Studio
.\scripts\test.ps1     # headless Luau tests
```

## First run

1. `.\scripts\build.ps1`
2. Open `Crownfall.rbxlx` in Studio.
3. Press Play. The Output should show both greetings.
4. Read `docs/PLACE_SETUP.md` before creating the dev and live places.

## Layout

```
src/shared/     ReplicatedStorage.Shared — config, types, pure domain rules
src/server/     ServerScriptService — bootstrap, services, dev harnesses, packages
src/client/     StarterPlayerScripts — controllers
tests/          Lune tests
docs/           decisions, place setup, milestones, third-party notes
scripts/        build / serve / test
```

## Ground rules

Read `DESIGN_RULES.md` before changing gameplay or data code. It contains the
fairness and data invariants that are not negotiable.

- Server authority: clients request, the server validates and writes.
- The Chronicle is append-only.
- Schema changes ship with a migration.
- Tuning numbers live in `src/shared/Config.luau`.
- One milestone per branch; merge only when the checkpoint passes.

See `docs/MILESTONES.md` for current scope and `docs/DECISIONS.md` for locked
architecture decisions.
