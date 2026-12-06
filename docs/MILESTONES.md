# Milestones

The rule from the build plan: do not start a milestone until the previous checkpoint
passes.

| # | Milestone | Status | Checkpoint |
| --- | --- | --- | --- |
| 0 | Project setup | Done | Rojo builds, hello prints on both realms, commit made |
| 1 | Data foundation | In progress | Placeholder creature saves, reloads after rejoin, keeps its Chronicle; failure cases tested |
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
