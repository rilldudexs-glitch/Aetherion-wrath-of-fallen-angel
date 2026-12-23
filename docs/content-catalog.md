# Original Content Catalog — Prototype v1

**Status:** Connected design-data foundation; not yet a playable game.  
**Scope:** Regions, NPCs, quests, enemies, bosses, skills, items, rewards, activities, progression, equipment, world unlocks, services, and save contract.

All content is original working material. Names, values, level bands, formulas, and rewards are initial placeholders for prototype testing, not final balance and not verified Sailor Piece values.

## 1. Data files

| File | Responsibility |
|---|---|
| `data/regions.json` | Region IDs, level bands, scene paths, connections, landmarks |
| `data/npcs.json` | NPC roles, locations, dialogue/service routes, character profile links |
| `data/quests.json` | Prerequisites, objectives, rewards, unlocks |
| `data/enemies.json` | Enemy archetypes, behavior profiles, spawn groups |
| `data/bosses.json` | Boss activity, phases, first-clear and repeat rewards |
| `data/skills.json` | Disciplines, skill prerequisites, costs, cooldowns |
| `data/items-materials.json` | Items, materials, recipes |
| `data/reward-tables.json` | Guaranteed rewards and optional weighted rewards |
| `data/activities.json` | Trials, contracts, defense, endless activities, entry/exit/failure rules |
| `data/progression.json` | Level curve, attributes, mastery, skill-tree and respec rules |
| `data/equipment.json` | Equipment slots, rarity, stat records, upgrades |
| `data/world-unlocks.json` | Region gates, portals, travel anchors, safe-spawn recovery |
| `data/services.json` | Vendor, trainer, crafter services and recipe records |
| `data/save-schema.json` | Save fields, versioning, backup, migration, corruption handling |
| `data/combat-system.json` | Player actions, damage pipeline, status effects, combat constraints |
| `data/enemy-ai.json` | Enemy state machine, perception, attack definitions, archetype profiles |
| `data/weapons.json` | Weapon families, movesets, action windows, scaling, weapon skills |
| `data/boss-framework.json` | Boss phase templates, attack patterns, telegraphs, director rules |
| `data/loot-inventory.json` | Drop rolls, pickup, inventory, pending claims, duplicate-safe rewards |
| `data/characters.json` | Player preset, NPC visual profiles, modular outfits, attachment points |
| `data/animation-rigs.json` | Humanoid rigs, animation sets, clip contracts, animation events |
| `data/world-structure.json` | Island hierarchy, zones, landmarks, traversal graph, streaming policy |
| `data/exploration.json` | Discovery, fog of war, collectibles, fast travel anchors |
| `data/dialogue.json` | NPC dialogue graphs, conditions, quest offers, service routes |
| `data/dungeons.json` | Dungeon instances, room graphs, boss gates, safe exit rules |
| `data/spawn-director.json` | Field spawn groups, concurrency budgets, boss trigger rules |
| `data/contracts.json` | Offline bounty boards, repeatable contracts, completion conditions |
| `data/world-events.json` | Local world events, triggers, encounter rules, cooldowns |
| `data/mastery-system.json` | Weapon-family and discipline mastery tracks, XP, passive bonuses |
| `data/weapon-awakening.json` | Deterministic weapon awakening stages and original specialization paths |
| `data/equipment-progression.json` | Upgrade ranks, enchantments, sockets, gems, and set bonuses |
| `data/endgame.json` | Offline endgame gauntlet, material trial, and mastery challenges |
| `data/innate-arts.json` | Original equipable power arts, active skills, passives, mastery, and VFX limits |
| `data/dungeon-loot.json` | Dungeon clear rewards, boss bonus drops, pity, and duplicate conversion |
| `data/sea-travel.json` | Offline port routes, island sailing transitions, vessel upgrades, and travel validation |
| `data/world-secrets.json` | Persistent hidden caches, environmental puzzles, sealed chambers, and clue progression |
| `data/factions.json` | Offline faction reputation, rank thresholds, and unlock rewards |
| `data/faction-quests.json` | Branching faction assignment chains and one-time rewards |

Combat implementation contract: see `docs/combat-and-ai-spec.md`. Enemy archetypes connect to AI profile IDs; AI profiles reference authored attack IDs. Weapon, boss, and loot contracts: see `docs/weapon-boss-loot-spec.md`. Anime visual direction: see `docs/anime-adventure-art-direction.md`. Character, rig, and animation contract: see `docs/character-animation-spec.md`. World, island, exploration, dialogue, dungeon, and spawn contract: see `docs/world-exploration-spec.md`. Offline contracts and world events are defined in `data/contracts.json` and `data/world-events.json`. Mastery, awakening, equipment progression, and endgame contracts are defined in the corresponding new data files; see `docs/progression-mastery-endgame-spec.md`. Innate Arts and dungeon drop rules are defined in `data/innate-arts.json` and `data/dungeon-loot.json`; see `docs/innate-arts-dungeon-loot-spec.md`.

## 2. Dependency flow

Regions own NPCs, spawn groups, landmarks, quests, and activities. Quests reference NPCs, targets, rewards, and unlocks. Enemies and bosses reference reward tables. Skills reference disciplines and prerequisite skills. Equipment, recipes, services, and rewards reference item IDs. Activities reference regions, bosses, enemy groups, quests, and reward tables. World gates reference quest and region IDs.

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

## 5. Activity rules

- Every activity has one explicit entry anchor and one safe exit policy.
- Failure and leaving an activity must not strand the player in an instance.
- Reward only completed waves/encounters; persist unique claim IDs to prevent replay duplication.
- Solo scaling is conservative and must not increase boss damage above its baseline.
- Endless and defense records are local save data, not online leaderboards.

## 6. Save reliability

Write to a temporary file, verify it, then replace the active save. Keep a previous backup. Validate schema and player position on load; if data is corrupt, offer backup recovery rather than silently overwriting it. Migrations must run sequentially by schema version.

## 7. Content validation checklist

- [ ] Every ID is unique within its entity type.
- [ ] Every region connection points to an existing region.
- [ ] Every NPC region and hub exists.
- [ ] Every quest giver and prerequisite exists; prerequisite graph has no cycle.
- [ ] Every quest target exists and matches its objective type.
- [ ] Every reward item and reward table exists.
- [ ] Every enemy and boss reward table exists.
- [ ] Every skill discipline and prerequisite skill exists.
- [ ] Every activity region, boss, enemy group, quest, and reward reference exists.
- [ ] Every equipment source and service stock item exists.
- [ ] Every recipe input and output item exists.
- [ ] Every portal destination and anchor exists.
- [ ] Save schema contains all persistent gameplay systems.
- [ ] All JSON parses successfully.

## 8. World and exploration foundation

Greenwake Isle is the first playable-region target; Cinderfall Isle is a later unlock. The world graph, landmark discovery, fog-of-war map, fast-travel anchors, NPC dialogue, dungeon room graphs, and spawn director are now catalogued as data contracts. All scene and spawn anchor names remain planned IDs until matching Godot scenes and nodes are implemented.

Persistent exploration state includes discovered landmarks, revealed map tiles, discovered fast-travel anchors, dialogue flags, dungeon unlocks, and first-clear flags. Transient enemy positions and projectiles are not saved.

## 9. NPC, contract, and world-event foundation

Mira guides the Greenwake introduction; Rook provides the Cinderfall quest chain; Tovin exposes the supply vendor; Edda exposes training services. Quest progression now includes the bridge crossing, Ash Guard patrol, and Skyforge trial. Two offline contract boards provide repeatable field work. World events are triggered locally and use saved cooldowns rather than online schedules or daily resets.

Vendor purchases must show prices and confirm before spending. Training and crafting validate requirements before any currency or materials are deducted. Contracts and event rewards use persistent claim IDs to prevent duplicate grants.

## 10. Remaining gaps

- Second-region quest chain, full hub services, and encounter population.
- Full vendor inventories, complete equipment catalog, status effects, complete skill trees, and expanded Innate Art roster.
- A dedicated automated cross-reference validator and in-engine loader.
- Final EXP curves, mastery rates, awakening costs, combat coefficients, drop weights, and device performance budgets require implementation and playtesting.
- No asset paths are guaranteed to exist yet; scene paths are planned paths only.
- This repository currently contains design data and specifications, not a compiled or playable build.


## 11. Mastery, awakening, equipment, and endgame

Weapon-family and discipline mastery now have separate progression tracks. Weapons can follow deterministic awakening paths; equipment supports bounded upgrades, enchantments, sockets, gems, and set bonuses. Endgame design includes a checkpointed boss gauntlet, a timed material trial, and family-locked mastery challenges. These are offline/local-save systems and remain data contracts until implemented and playtested.


## 12. Innate Arts and dungeon loot

Four original Innate Arts are defined: Galeweave, Cinderforge, Stoneward, and Lumenveil. Each has a distinct combat role, three active skills, a passive trait, and mastery milestones. Dungeon completion now has separate first-clear and repeat rewards plus optional boss drop tables with local pity counters and duplicate-token conversion. These systems are designed for offline play and remain unimplemented data contracts.


## 13. Expanded boss and dungeon roster

Three additional original boss encounters are catalogued: Rootbound Warden (Verdant Frontier), Emberwatch Duelist (Ashen Highlands), and Stormglass Oracle (Ashen Highlands). Each has a dedicated two-phase pattern, readable telegraphs, a checkpointed dungeon route, first-clear and repeat rewards, and a separate bonus drop table with offline pity tracking. New equipment rewards are linked to their boss sources. All three encounters remain prototype design data; their room anchors, art, animation, and runtime behavior still require implementation and playtesting.


## 14. Lunaris Reach and late-game island

Lunaris Reach is a third original island unlocked after level 20 and the Skyforge Echo quest. It contains Moonhaven Outpost, Glasswood Expanse, Starfall Cliffs, and Lunar Sanctum, with four safe travel anchors and one permanent exploration cache. The Lunar Archon is its level-26 capstone boss, supported by a checkpointed solo dungeon, a two-phase encounter, a mythic head equipment reward, Moonshard material drops, and local pity tracking. A hidden-boss endgame challenge is added without daily or online dependencies. All scene paths, anchors, enemies, art, and encounter runtime still require implementation and playtesting; this is design data only.


## 15. Island sea travel

The three islands are connected through safe port-to-port sailing routes. Travel is a short offline scene transition, not a continuous ocean simulation. Route access follows existing region level and quest gates; departure is blocked during combat or activities, and the fare is charged only after destination validation. Vessel upgrades are cosmetic and quality-of-life only, with no combat advantage. Port discovery, route unlocks, and vessel tier are saved locally.

## 16. World secrets and exploration puzzles

Three original secrets are defined across Greenwake, Cinderfall, and Lunaris: a hidden root cellar cache, a forge-echo chamber puzzle, and a sealed starwell. Clues appear through local exploration, each puzzle step is persisted, and each reward can be claimed only once per save. No secret requires online schedules, daily resets, or multiplayer.


## 17. Island factions and reputation

Three original groups now connect the island arcs: the Hearthwardens of Greenwake, the Ember Compact of Cinderfall, and the Astral Archive of Lunaris. Each has a local contact, repeatable reputation sources tied to existing contracts/events/activities/secrets, five reputation ranks, and cosmetic/title rewards. Reputation never decays and is earned only from validated local completion events.

Each faction has a two-step assignment chain with persistent objective progress and one-time reward claims. These assignments are separate from the main quest chain, so faction progress is optional and cannot block the core story. Three faction contacts and a Lunaris shipwright have original character profiles, outfits, and dialogue. The shipwright service offers two cosmetic vessel upgrades with transaction checks; upgrades provide no combat stats.


## 18. Main story campaign

The original four-chapter campaign, **The Broken Aether Current**, connects Greenwake, Cinderfall, and Lunaris into one offline narrative. The Wayfarer investigates a weakening island-spanning current while recurring rival Kael Veyr pursues the same mystery. Five main-story quests extend the existing quest chain through Moonhaven, Glasswood, Starfall Cliffs, Lunar Sanctum, and the Lunar Archon finale. Short in-engine cutscenes use the gameplay camera and subtitles; all are skippable and avoid prerendered video. Dialogue choices alter the rival relationship and ending presentation only; every ending unlocks the same endgame content. Campaign flags, choices, seen cutscenes, and ending state are saved locally. This is campaign design data, not implemented playable narrative or finished cinematic assets.
