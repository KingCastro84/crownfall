# Crownfall Design Rules

These are invariants, not suggestions. A change that breaks one is a bug even if it
appears to work. Read this before touching gameplay, combat, or data code.

## Fairness invariants (the game's identity)

1. **Nothing is lost while offline.** No raid, theft, hunger drain, injury, or decay
   may resolve against an absent player. Offline rest is only ever a benefit.
2. **Pets are never deleted.** Stage 1 pets cannot be stolen, raided, lost, or
   permanently killed. A pet can be knocked out and must recover; it cannot be removed.
3. **No earned beast is permanently lost.** Beasts can be injured, captured, or
   ransomed, but every path must have a recovery route: rescue, ransom, or return.
4. **A free basic remedy always exists.** Injuries, hunger, and recovery must never be
   gated behind payment. Paid items only accelerate.
5. **Retries are free.** Losing a hunt, a King fight, or a raid costs progress time and
   carried loot, never the creature and never an entry fee.
6. **Raids and conquest target online players only.** A War Horn warning precedes any
   raid. Beginner protection, raid cooldown, and per-raid beast caps are mandatory.
7. **A knockout is not a death.** Pets and beasts that collapse recover in the Sanctuary.

If a feature cannot be built without violating one of these, the feature changes,
not the rule.

## Data invariants

- **Server authority.** Clients send requests. The server validates every value and
  owns every write. No client-supplied number is trusted.
- **One profile per player, session-locked.** All player progress loads through
  `DataService` and ProfileStore. Never read or write a player's key directly.
- **Schema changes ship with a migration.** `Config.Data.SchemaVersion` only
  increases. Add a migration to the registry in the same change that changes the
  shape. Never "fix" old data by hand.
- **The Chronicle is append-only.** Entries are never edited, reordered, or deleted.
  Hitting the safety cap is an error to investigate, not a reason to drop history.
- **Persist on meaning, not only on a timer.** Autosave plus saves at meaningful
  events (meal, injury, hunt result, evolution, King result) plus `BindToClose`.
  Never rely on the player leaving cleanly.
- **Tuning lives in `Config`.** If a number affects balance, pacing, capacity, or
  reward, it belongs in `Config`, not in a script.
- **Ids are generated server-side.** Creature ids and event ids are not client input.
- **Data must be serializable.** Persisted tables contain only nil, boolean, number,
  string, and tables. No Instances, functions, threads, or NaN.

## Scope discipline

- Finish the current milestone and pass its checkpoint before starting the next.
- New ideas go in `LATER.md`, not into the current milestone.
- The first playable version is Release 1 only. Do not build Release 2+ systems early.
- When a decision is ambiguous, ask. Do not quietly invent architecture that will be
  expensive to reverse.
