# Adapted Systems — Implementation Backlog

This backlog turns the adaptation matrix into an order that minimizes rework. It does not imply that planned systems are already implemented.

## Phase 0 — Foundation audit

- [ ] Compare existing runtime scripts with the contracts in `docs/`.
- [ ] Mark each system as Specified, Prototype, Planned, Deferred, or Needs decision.
- [ ] Validate all JSON catalogs and stable IDs.
- [ ] Add a single event/claim ID convention.
- [ ] Confirm save schema versioning and backup behavior.
- [ ] Add a debug panel for progression, rewards, activity state, and save diagnostics.

**Exit gate:** project boots, existing vertical slice loads, save/load is repeatable, and no catalog contains unresolved references.

## Phase 1 — Complete the core RPG loop

- [ ] Player movement, camera, interaction, combat, enemy defeat.
- [ ] EXP, level-up, attribute allocation, and respec preview.
- [ ] Inventory, equipment slots, item stack behavior, pending claims.
- [ ] NPC dialogue, main quest chain, repeatable contract.
- [ ] One region boss with first-clear and repeat-clear reward rules.
- [ ] Journal records for first landmark and first enemy/boss defeat.

**Exit gate:** a new save can complete the first region loop without console errors, duplicate rewards, or a softlock.

## Phase 2 — Build repeatable activities

- [ ] Dungeon room graph with entry, wave rooms, boss room, exit.
- [ ] Dungeon checkpoints and safe return anchor.
- [ ] First-clear reward and repeat-clear reward transaction.
- [ ] One defense activity with objective HP and bounded enemy waves.
- [ ] One endless trial with stage milestones and local personal best.
- [ ] Activity modifiers stored as data.

**Exit gate:** success, failure, abandon, reload, and forced recovery all produce valid state and correct rewards.

## Phase 3 — Deepen character builds

- [ ] Discipline mastery tracks.
- [ ] Skill tree prerequisites and node purchase transaction.
- [ ] Active/passive skill separation.
- [ ] Loadout save and safe-zone switching.
- [ ] Innate Arts and passive traits.
- [ ] Equipment visual sockets and cosmetic overrides.
- [ ] Relic sets and deterministic enchantment tiers.
- [ ] Awakening Trials with permanent milestone rewards.

**Exit gate:** two distinct builds can be created, saved, loaded, and compared without invalid or duplicated bonuses.

## Phase 4 — Economy and long-term progression

- [ ] NPC shop chapters and unlock conditions.
- [ ] Crafting recipes and material sinks.
- [ ] Activity token exchanges.
- [ ] Faction reputation and Heritage Traits.
- [ ] Collection Journal categories and milestone rewards.
- [ ] Local event scenarios that do not depend on real time.
- [ ] Endgame boss modifiers and advanced dungeon variants.

**Exit gate:** every currency and material has an understandable source and sink; no progression requires online players or server time.

## Phase 5 — Content expansion and Android validation

- [ ] Expand original region graph and story chapters.
- [ ] Add enemy archetypes only when they add a distinct behavior.
- [ ] Add boss patterns and difficulty tiers.
- [ ] Profile memory, CPU, draw calls, and frame pacing on low-end Android.
- [ ] Test low-storage save recovery and interrupted writes.
- [ ] Test touch UI, safe areas, and readable combat telegraphs.
- [ ] Produce a clean release build and regression checklist.

**Exit gate:** stable target-device performance, no critical save loss, and all mandatory progression paths are completable offline.

## Priority labels

- **P0:** blocks the first playable loop or risks save corruption.
- **P1:** required for the first complete region.
- **P2:** adds replayability and build depth.
- **P3:** endgame or optional polish.

## First recommended implementation order

1. Audit and validate current data/runtime.
2. Finish attribute + EXP transaction tests.
3. Finish equipment stats + visual attachment contract.
4. Finish quest and reward idempotency.
5. Finish dungeon exit/recovery correctness.
6. Add journal milestones.
7. Add mastery and skill-tree progression.
8. Add defense and endless trial activities.
9. Add factions, heritage traits, and awakening trials.
10. Balance and profile on the target Android device.
