# Original Content Catalog — Prototype v1

**Status:** Initial connected content set.  
**Scope:** Two region records, four NPCs, four starter quests, three ordinary enemy records, two boss records, one discipline, two skills, four item/material records, and seven reward tables.

All content is original working material. Names, values, level bands, and rewards are placeholders for prototype testing, not final balance.

## 1. Data files

| File | Responsibility |
|---|---|
| `data/regions.json` | Region IDs, level bands, scene paths, connections, landmarks |
| `data/npcs.json` | NPC roles, locations, dialogue/service routes |
| `data/quests.json` | Prerequisites, objectives, rewards, unlocks |
| `data/enemies.json` | Enemy archetypes, behavior profiles, spawn groups |
| `data/bosses.json` | Boss activity, phases, first-clear and repeat rewards |
| `data/skills.json` | Disciplines, skill prerequisites, costs, cooldowns |
| `data/items-materials.json` | Items, materials, recipes |
| `data/reward-tables.json` | Guaranteed rewards and optional weighted rewards |

## 2. Dependency flow

Region owns NPCs, spawn groups, landmarks, quests, and activities. Quests reference NPCs and target IDs. Enemies and bosses reference reward tables. Skills reference disciplines and prerequisite skills. Recipes and rewards reference item IDs.

Before loading content, validate every referenced ID. A missing reference should produce a readable validation error and disable only the affected content record, not crash the entire game.

## 3. Prototype content overview

### Verdant Frontier
- Hearthstead: safe hub and service center.
- Meadow Path: traversal connection.
- Old Watchfield: first enemy objective.
- Stonewake Shrine: first boss challenge.
- Lookout Ridge: optional exploration landmark.

### Ashen Highlands
- Cinder Rest: future hub.
- Cinder Bridge and Skyforge: future progression landmarks.
- Ridge Scout and Ash Guard: next-band enemy archetypes.
- Skyforge Sentinel: later boss placeholder.

The second region is catalogued as future content only. It is not part of the first vertical slice acceptance scope.

## 4. Quest state and reward safety

Use the state sequence `locked → available → active → completed → claimed`. A reward claim must be idempotent: store a unique claim key and reject duplicate claims after reload. Quest completion and reward claiming are separate transitions.

For kill objectives, count only valid enemy defeat events with the matching target ID. Do not count despawn, reset, or duplicate event delivery.

## 5. Reward design

- Main quest progression uses guaranteed rewards.
- First-clear rewards are separate from repeat-clear rewards.
- Optional weighted drops must never gate a required story unlock.
- A pity system is not included in the first slice; add it only if repeated testing demonstrates a real need.
- Keep reward rolls deterministic under a saved run seed if reproducible bug reports are needed.

## 6. Content validation checklist

- [ ] Every ID is unique across its entity type.
- [ ] Every region connection points to an existing region.
- [ ] Every NPC region and hub exists.
- [ ] Every quest giver exists.
- [ ] Every quest prerequisite exists and the graph has no cycle.
- [ ] Every quest target exists and matches its objective type.
- [ ] Every reward item and reward table exists.
- [ ] Every enemy and boss reward table exists.
- [ ] Every skill discipline and prerequisite skill exists.
- [ ] Every recipe input and output item exists.
- [ ] Every activity referenced by a boss or quest is registered.
- [ ] All JSON parses successfully.

## 7. Known gaps

- The second region is a stub and has no quest chain or full hub services.
- Activities need a dedicated registry and detailed entry/exit rules.
- Vendor stock, equipment slots, crafting progression, status effects, and full skill trees are not yet catalogued.
- Final EXP curves and combat coefficients require playtesting.
- No asset paths are guaranteed to exist yet; scene paths are planned paths only.
