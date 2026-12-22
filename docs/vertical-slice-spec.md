# Vertical Slice Specification — Offline 3D RPG

**Document status:** Production specification v1.0  
**Purpose:** Turn the approved design foundation into the first testable playable build.  
**Scope:** One compact original region, one safe hub, one quest chain, one ordinary enemy archetype, one boss encounter, one progression reward loop, and persistent local save.  
**Engine:** Not locked. Godot 4.x is a candidate; confirm with an Android device test before committing to a renderer or project structure.

## 1. Player experience target

A first-time player must be able to:
1. Start a new offline save.
2. Learn movement, camera, interaction, and combat controls.
3. Speak to a hub NPC and accept a short quest.
4. Travel to a nearby combat area and complete an objective.
5. Return to the hub and receive EXP, currency, and a material.
6. Spend an attribute point or unlock one starter skill.
7. Enter a clearly marked challenge space and defeat the region boss.
8. Claim a first-clear reward, save, close the game, and load into a safe location with progress intact.

The slice is not intended to represent the final world size or final content volume.

## 2. Original starter-region blueprint

Working region ID: `region_verdant_frontier`  
Working display name: **Verdant Frontier** (placeholder; rename freely).

### Spatial layout
- **Hearthstead (safe hub):** spawn point, quest NPC, vendor/service NPC, training marker, exit signage.
- **Meadow Path:** low-pressure traversal lane connecting the hub to the first encounter area.
- **Old Watchfield:** compact enemy area with clear landmarks and a return route.
- **Stonewake Shrine:** isolated boss arena entered through an obvious interaction point.
- **Lookout Ridge:** optional discovery spot that teaches exploration rewards.

Keep the region small enough to stream as one unit on the target phone. Use landmarks and terrain silhouettes to make navigation readable without requiring a large minimap.

### Traversal and navigation rules
- Every required destination must be reachable without precision platforming.
- The hub must remain visible or easy to relocate from the first combat area.
- Add signposts / map markers for quest-critical destinations.
- Boss entry and exit must be unambiguous; exiting must never send the player back into the arena unintentionally.
- Place safe spawn points at the hub and outside the boss arena.

## 3. NPC and quest slice

### NPC roles
| ID | Role | Responsibility |
|---|---|---|
| `npc_hub_guide` | Guide / quest giver | Explains the local disturbance and starts the main quest |
| `npc_field_supplier` | Vendor | Exchanges common currency for basic supplies |
| `npc_training_mentor` | Trainer | Explains attributes and grants access to the starter skill |

### Main quest chain
| Quest ID | Objective | Completion |
|---|---|---|
| `quest_frontier_intro` | Talk to the guide and visit the field | Unlocks the field task |
| `quest_clear_watchfield` | Defeat a small group of local threats | Returns player to the guide |
| `quest_shrine_signal` | Interact with the shrine marker | Unlocks boss challenge |
| `quest_guardian_trial` | Defeat the region guardian | Grants first-clear reward and opens the next-region placeholder |

Quest state must be explicit: locked, available, active, completed, or claimed. Re-entering an NPC dialogue must not duplicate one-time rewards.

## 4. Encounter design

### Ordinary enemy: Field Stalker (placeholder)
- One readable melee archetype.
- Uses a visible approach / wind-up / attack / recovery rhythm.
- Returns to its patrol area if the player leaves its encounter boundary.
- Does not chase across the entire region.
- Drops modest EXP and a common material category.

### Boss: Shrine Guardian (placeholder)
- One compact arena with clear boundaries.
- Phase A teaches the basic attack rhythm.
- Phase B adds one clearly telegraphed area pattern or movement change.
- Recovery windows are long enough for mobile controls.
- Boss defeat is committed once; reward claiming is a separate idempotent state.
- On defeat, show a clear completion state and provide a safe return route.

Use original silhouettes, names, animations, effects, and sound. Do not recreate a reference game's recognizable character or boss designs.

## 5. Starter progression

### Initial systems
- Character level and EXP.
- Four core attributes: Vitality, Power, Technique, Endurance.
- One starter discipline / combat style.
- One active skill with a clear role.
- Currency and a small material inventory.
- One basic equipment slot only if it can be completed without delaying the core loop.

### Balancing rules
- Quest completion should provide reliable progression.
- Ordinary enemy farming must not be the only viable route.
- The boss first-clear reward is guaranteed.
- Optional repeat rewards must have a visible explanation and should not gate the main quest.
- Keep formulas data-driven; do not hardcode balance values into UI scripts.
- Exact EXP curves, damage coefficients, cooldowns, and prices remain test parameters until playtested.

## 6. Mobile controls and UX

Required controls:
- Virtual movement stick.
- Camera drag zone.
- Attack.
- Dodge.
- Jump / contextual movement only if needed by the region.
- Skill.
- Interact.

Requirements:
- Buttons must not overlap the movement or camera zones.
- Support adjustable camera sensitivity and button scale.
- Provide a short first-use prompt, then allow prompts to be dismissed.
- Keep quest objective, health, and primary skill cooldown readable at phone resolution.
- Pause menu must expose resume, settings, save status, and return-to-title.

## 7. Save and recovery cases

Save at explicit checkpoints: quest state changes, boss reward claim, major progression spend, and manual save. Avoid writing every frame.

Test:
- New save creation.
- Normal save / load.
- App close during ordinary gameplay.
- App close immediately after reward claim.
- Missing optional fields from an older save version.
- Invalid region or spawn ID fallback to the hub.
- Duplicate reward prevention after reload.
- Two separate save slots do not overwrite each other.

Use a schema version and migration path. A failed load must offer recovery or a safe new-save route rather than silently wiping the only save.

## 8. Performance test plan

The target is stable play on a low-end Android reference device, not an assumed FPS guarantee.

Measure on-device:
- Cold start and scene-load time.
- Frame-time stability while idle, traversing, and fighting.
- Memory use in hub and combat.
- Battery / thermal behavior during a repeated short session.
- Stutter when spawning enemies or loading effects.
- Input latency and touch accuracy.

Start with:
- One loaded region.
- A small number of nearby active enemies.
- Simple materials and restrained transparency.
- Baked or limited lighting.
- Pooled repeated effects where profiling shows benefit.
- Low / standard graphics presets.

Do not increase actor counts or effects until measurements justify it.

## 9. Acceptance checklist

The vertical slice passes only if all are true:
- [ ] A fresh install can start and play without network access.
- [ ] Player movement, camera, interaction, and combat work on touch controls.
- [ ] Quest objectives update and persist correctly.
- [ ] Enemy encounters remain inside intended boundaries.
- [ ] Boss can be entered, defeated, exited, and replayed without a transition loop.
- [ ] EXP, currency, materials, and skill unlocks are granted exactly once when appropriate.
- [ ] Save / load restores the player to a valid safe location.
- [ ] No required objective can become permanently inaccessible.
- [ ] The build has been profiled on the actual target device.
- [ ] All temporary names and placeholder art are clearly tracked for replacement.

## 10. Explicitly deferred

Do not add these before the slice passes:
- Multiple large regions.
- Huge enemy / boss catalogs.
- Complex randomized trait rerolls.
- Online systems, trading, guilds, or leaderboards.
- Monetization.
- Large cinematic sequences.
- High-cost world simulation or crowds.
