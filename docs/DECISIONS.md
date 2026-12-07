# Locked decisions

These were agreed before Milestone 0. They are architecture, not preferences.
Changing one requires a deliberate decision, not an incidental edit.

## Creature and story

| Decision | Choice |
| --- | --- |
| Evolution model | Continuous growth. One scripted pet → beast evolution at Hunt 3. Later visual form upgrades ride level milestones. |
| Scent Trail | Cut from R1. Hunter AI keeps a detection-range modifier hook so it can be added later without a rewrite. |
| Orphaned Titans | Release 3, where the design doc places it. R1 King win grants the first-kingdom flag and a major Chronicle entry. |

## Architecture

| Decision | Choice |
| --- | --- |
| Instancing | R1 is single-player PvE. Each player gets a Sanctuary cloned at a unique offset in the shared server. Enemies are owned by and target one player. In the shared Wildlands, enemies are server-simulated and tagged to one player; other clients hide them locally. No reserved servers in R1. |
| R2 instancing | Raids are the real instancing problem because two players must share space. Do not treat R1 instancing as the R2 design. |
| Combat | Simple action combat: tap to attack, 2–3 ability buttons, optional soft lock-on, server-validated hit detection. Mobile-first. Not full skill-based melee. |
| Beast control | R1: player fights beside an AI beast with attack-target and follow/stay commands. Direct piloting is reserved for Astral Link in Release 4. |
| Save data | ProfileStore with session locking from day one. Data loss is the fastest way to kill trust; retrofitting is painful. |

## Pacing

| Decision | Choice |
| --- | --- |
| Meal count | 8–12 meals, with larger growth per meal and varying difficulty. |
| First meal | Under one minute, with berries almost at the cavern door. |
| Quit safety | Pet stage saves cleanly mid-progress and can be split across sessions with no penalty. |
| Hunger offline | Paused while offline. "Nothing lost offline" wins over retention pressure. |
| Hunt triggers | Growth milestones. Working target: Hunt 1 after ~3 meals, Hunt 2 after ~7, Hunt 3 at 100% growth. |

## Tooling

| Decision | Choice |
| --- | --- |
| Editor | Roblox Studio + Rojo |
| Version control | git, one branch per milestone, merged only when the checkpoint passes |
| Tests | Lune + a small in-repo harness for pure domain and service logic |
| Dependencies | Vendored, version-pinned, documented. ProfileStore is the only runtime dependency in R1 so far. |

## Map and terrain generation

Rojo syncs instances, not terrain, so anything sculpted by hand exists only in the
place file and cannot be reviewed, diffed, or rebuilt. The map is therefore generated
from source.

| Decision | Choice |
| --- | --- |
| Terrain ownership | Every voxel of terrain is produced by a generator script in the repo. Nothing is hand-sculpted, because a hand edit lives only in the place and is lost on regeneration. |
| Source of truth | The generator and the map data (`MapSpec`) live in git. The place's terrain is disposable output, rebuilt from those two at will. |
| Generated vs hand-edited | Generated instances go under `Workspace/Generated`. Hand-placed or hand-edited content lives outside that folder and is never touched by a regeneration. |
| Idempotency | Running the generator twice produces the same map. It clears and rebuilds its own output instead of adding to it, so no duplicates and no drift. |
| Terrain is a singleton | Terrain cannot live in a folder, so the generator owns `Workspace.Terrain` outright and clears it on every run. Any part of the world that must be hand-editable is built from parts outside terrain, not carved into it. |

### Running a generation

| Rule | Reason |
| --- | --- |
| Commit before a large generation | A bad run is then one `git revert` away from a known-good spec. |
| Save the place after a successful run | The build is real, but the repo already holds the recipe, so nothing is lost if the save is skipped. |
| Never publish as part of a generation | Publish belongs to a milestone checkpoint, not to a map iteration. |
| Keep Studio writes limited | Sync repo code, run the approved generator, save, playtest. Nothing else. |
