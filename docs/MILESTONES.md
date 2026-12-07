# Milestones

The rule from the build plan: do not start a milestone until the previous checkpoint
passes.

| # | Milestone | Status | Checkpoint |
| --- | --- | --- | --- |
| 0 | Project setup | Done | Rojo builds, hello prints on both realms, commit made |
| 1 | Data foundation | Done | Placeholder creature saves, reloads after rejoin, keeps its Chronicle; failure cases tested |
| 2 | Gray-box map and Sanctuary | Not started | Walk the full route in roughly the planned times |
| 3 | Feed loop prototype | Not started | 10 minutes is fun with no hunters |
| 4 | Hunter AI and starter weapon | Not started | Fighting one hunter feels responsive on PC and phone |
| 5 | First Hunts and evolution | Not started | Full pet stage playable in 30–60 minutes; pet cannot be lost |
| 6 | Beast stage | Not started | Level, injure, heal, continue with no dead end |
| 7 | The King fight | Not started | Fight is fun even with placeholder art |
| 8 | Vertical slice and polish | Not started | A stranger can play intro to King unaided |
| 9 | Testing and launch | Not started | Closed playtest, exploit and data-loss testing, soft launch |

## Milestone 0 details

- Rojo project, git, `.gitignore`, branch per milestone
- `src/` layout matching the build plan
- `Config` module for every tuning number
- ProfileStore installed and documented
- Lune test harness
- `DESIGN_RULES.md` invariants
- Hello script on server and client

## Milestone 1 details

- `DataService` wrapping ProfileStore with session locking and schema versioning
- Player data: food inventory, larder, first-kingdom flag, tutorial progress
- Creature data: id, name, personality, stage, level, hunger, bond, food preference,
  injuries (max two), Chronicle
- `ChronicleService.log(creatureId, eventType, details)`
- Server-only authority
- Tests for save/load, duplicate join, leave during load, corrupt data, session loss,
  and Chronicle persistence

## Milestone 1 status

Done. Evidence:

- `.\scripts\test.ps1` passes 87 tests, including every service failure case.
- `.\scripts\build.ps1` builds the place with no Rojo errors.
- Studio playtests printed `[Crownfall] Hello from server` and
  `[Crownfall] Hello from client`, and every module loaded.
- The rejoin checkpoint passed. Two consecutive Play sessions produced:

  | | session 1 | session 2 |
  | --- | --- | --- |
  | creature | `629959eb-6e4f-4cdc-b13b-d6e7a584a119` | same id |
  | chronicle | 2 | 3 |

  ProfileStore logged `Roblox API services available - data will be saved`, the same
  creature came back after the stop, and the Chronicle grew by exactly one session
  event. That proves the profile loaded, the creature survived, and the Chronicle is
  append-only across sessions.

### Two things this checkpoint caught

1. `ChronicleService.log` rejected the creature the dev harness had just created,
   because `DataService` only indexed creatures at load time. Creatures added at
   runtime were invisible until the next rejoin. `DataService:addCreature` is now the
   sanctioned write path: it validates, adds, and indexes in one step.
2. A failed profile load logged nothing, so a DataStore auth failure looked like a
   hang. Every failed attempt now logs.

### Dev place settled

The checkpoint ran in universe `10781926059` / place `83620119236985`, not the
originally documented draft place (`10781822187` / `92863695101825`). Saving the
recovered place file created a second place, and only the new one had **Enable Studio
Access to API Services** on.

Decision: `10781926059` / `83620119236985` is the dev place. It is clean (no stale
`ServerScriptService.Server`), has API access enabled, and passed the checkpoint. It is
now named `Crownfall Dev` in both the universe and the place. Remaining housekeeping:
archive `92863695101825`. `docs/PLACE_SETUP.md` records both IDs.

Milestone 0 was verified in a Studio playtest. History lives at
`https://github.com/KingCastro84/crownfall.git`; `main` tracks `origin/main`, and each
milestone branch is kept on the remote for the record.
