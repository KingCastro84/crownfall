# Place setup

Crownfall uses two Roblox places so testing never touches live player data. The
repository is the source of truth; place files are build artifacts and are not
committed.

## 1. Prerequisites

- Roblox Studio installed and signed in.
- [Rokit](https://github.com/rojo-rbx/rokit) installed. The repo's `rokit.toml`
  pins Rojo 7.7.1, Lune 0.11.2, and the Luau CLI 0.749.0. If the tools are missing,
  run:

  ```powershell
  rokit install
  ```

- The Rojo Studio plugin installed and enabled.

## 2. Build the dev place

```powershell
.\scripts\build.ps1
```

This produces `Crownfall.rbxlx` in the repo root. Open it in Studio.

## 3. Create the two places

In the Roblox Creator Dashboard, create two places in the same experience (or two
experiences if you prefer stricter isolation):

| Place | Purpose | API services |
| --- | --- | --- |
| `Crownfall Dev` | All testing and iteration | **Enabled** |
| `Crownfall Live` | Players only | Enabled at launch |

Publish the built dev place to `Crownfall Dev` once. From then on, use Rojo live sync
instead of republishing for every change.

**Never publish a test build to the live place.** The live place should only receive
a build that passed its milestone checkpoint.

### Current place IDs

| Role | Universe | Place | Name |
| --- | --- | --- | --- |
| Dev | `10781926059` | `83620119236985` | `Crownfall Dev` |
| Live | not created yet | not created yet | — |

The dev place was created on 2026-12-06 and is where the Milestone 1 checkpoint ran.
An earlier draft place (`10781822187` / `92863695101825`) still exists and should be
archived; it never had Studio API access enabled and still carries a stale
`ServerScriptService.Server` folder from the Milestone 0 mapping.

## 4. Enable Studio API access

For the dev place:

1. Open the place in Studio.
2. `Game Settings` → `Security` → enable **Enable Studio Access to API Services**.
3. Confirm DataStore access works by running a playtest and checking the Output for
   ProfileStore errors.

DataStores are scoped per place, so dev data and live data are naturally isolated.
Do not point the dev place at the live DataStore.

## 5. Daily workflow

Terminal:

```powershell
.\scripts\serve.ps1
```

Studio:

1. Open the dev place.
2. Rojo plugin → Connect (`localhost:34872`).
3. Edit files in the repo; Rojo syncs them into the open place.
4. Press Play to test.

`scripts/build.ps1` is still used for a clean build, CI-style verification, and
publishing.

## 6. Verify Milestone 0

1. Build and open the place.
2. Press Play.
3. The Output window shows:

   ```
   [Crownfall] Hello from server
   [Crownfall] Hello from client
   ```

If only one appears, the corresponding Rojo mapping is wrong.

## 7. Verify Milestone 1

Milestone 1 needs the **published dev place** with API access enabled, because
ProfileStore writes to a real DataStore.

1. Join the dev place.
2. The dev harness creates one placeholder creature and prints its id, stage, and
   Chronicle count.
3. Leave and rejoin.
4. The harness prints the same creature id, and the Chronicle count has grown by one
   session event. This proves the profile loaded, the creature survived, and the
   Chronicle is append-only across sessions.

The harness is Studio-only and gated by `Config.Debug.DevHarness`. It must never run
in the live place.

### If DataStores return HTTP 401

`User is not authenticated`, `HTTP 401`, or error code `9002` from `SetAsync` /
`GetAsync` means the DataStore API rejected the Studio session, or Studio API access
is off. A published place is not enough. Confirm **Enable Studio Access to API
Services** is on in `Game Settings` → `Security`. If it is already on, sign out and
back in to Studio to refresh the session token, then reopen the place. Re-publish
after changing the setting if Studio asks you to.

A useful check: run `game:GetService("StudioService"):GetUserId()` in the command
bar. A valid id means Studio is signed in, so the problem is the API-access setting or
the token, not the login. When DataStores fail, the dev harness never receives a
loaded profile, so it stays in ProfileStore's retry loop instead of creating a
creature.

Automated tests cover the failure cases (leave during load, duplicate join, corrupt
schema, session loss) without needing Studio. Run:

```powershell
.\scripts\test.ps1
```
