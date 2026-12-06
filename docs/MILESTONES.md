# Milestones

The rule from the build plan: do not start a milestone until the previous checkpoint
passes.

| # | Milestone | Status | Checkpoint |
| --- | --- | --- | --- |
| 0 | Project setup | Done | Rojo builds, hello prints on both realms, commit made |
| 1 | Data foundation | Code complete; checkpoint pending | Placeholder creature saves, reloads after rejoin, keeps its Chronicle; failure cases tested |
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

The code and automated coverage are complete:

- `.\scripts\test.ps1` passes 83 tests, including the service failure cases.
- `.\scripts\build.ps1` builds the place with no Rojo errors.
- A Studio playtest printed `[Crownfall] Hello from server` and
  `[Crownfall] Hello from client`, and every module loaded.

The rejoin checkpoint is the only item outstanding. The connected Studio session
reports `User is not authenticated` (HTTP 401) for DataStore reads and writes, so
ProfileStore cannot create or reload a profile in this environment. That is an
authentication / API-access problem, not a code failure. To finish the checkpoint:

1. Confirm Studio is signed in with the account that owns the dev place.
   `StudioService:GetUserId()` returned `12108599522` in the session that hit the 401,
   so the login itself is present.
2. Open the dev place (the place published from this project).
3. `Game Settings` → `Security` → enable **Enable Studio Access to API Services**.
4. If that setting is already on, sign out and back in to Studio to refresh the
   session token, then reopen the place. A stale token produces the same 401.
5. Publish the place if the setting changed.
6. Press Play, wait for `[DevHarness] creature=...`, then Stop.
7. Press Play again. The same creature id must appear, and `chronicle` must be one
   higher.

Do not mark Milestone 1 Done or start Milestone 2 until that rejoin passes.

Milestone 0 was verified in a Studio playtest. Its commit is local only because this
repository has no git remote configured.
