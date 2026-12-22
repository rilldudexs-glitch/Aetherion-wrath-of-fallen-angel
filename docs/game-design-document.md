# Original Offline 3D RPG — Game Design Document

**Working title:** TBD  
**Genre:** Third-person open-world action RPG  
**Mode:** Single-player, fully offline  
**Reference study:** Sailor Piece's broad progression and activity structure; no copied characters, names, maps, assets, dialogue, or exact item designs.  
**Design status:** Foundation draft v1.0 — ready for prototype planning, not yet a content-complete game.

## 1. Product vision
Build a 3D fantasy adventure where players explore connected regions, accept quests, improve a character through several meaningful progression paths, discover secrets, and challenge increasingly demanding bosses and instanced activities. The game must remain playable without internet access.

The experience should feel like a world to explore, not a menu-driven farming simulator. Each region needs landmarks, side routes, useful NPCs, secrets, and a reason to return.

## 2. Design pillars
1. **Exploration has value:** optional paths, hidden caches, lore, shortcuts, and discoveries reward curiosity.
2. **Progression has choices:** players can focus on different attributes and disciplines; upgrades should change playstyle, not only inflate numbers.
3. **Combat is readable:** clear telegraphs, responsive movement, understandable hit feedback, and fair boss patterns.
4. **Activities stay varied:** quests, dungeons, boss challenges, defense encounters, puzzles, and collection goals.
5. **Offline means complete:** no login reward, server spawn, trade, guild, or online-only gate is required for core progression.
6. **Mobile performance is a feature:** low-end Android devices are a first-class target.

## 3. Core gameplay loop
Explore a region → talk to NPCs / discover a quest → complete objectives → earn EXP, currency, and materials → improve stats or unlock a skill → access a new route/activity → defeat a region challenge → move into the next region.

Secondary loops:
- Collect discoveries → complete regional index → receive exploration rewards.
- Repeat a dungeon with optional modifiers → earn crafting materials.
- Train a discipline → gain mastery → unlock a new move or passive.
- Complete a boss challenge → unlock lore, cosmetics, and progression materials.

## 4. Player character
### Core attributes
Use a small number of attributes with distinct purposes:
- **Vitality:** increases survivability.
- **Power:** improves general ability output.
- **Technique:** improves skill efficiency, precision, or cooldown utility.
- **Endurance:** improves stamina/energy capacity and recovery.
- **Fortune:** affects selected reward and discovery systems, with strict limits to avoid becoming mandatory.

Exact formulas and points-per-level are balance decisions for testing, not fixed facts from Sailor Piece.

### Progression layers
| Layer | Purpose | Player choice |
|---|---|---|
| Level | Broad account/character growth and region access | Mostly automatic EXP progression |
| Attribute points | Core build direction | Player allocates points |
| Discipline mastery | Rewards commitment to a combat style | Earned through using/training the discipline |
| Skill tree | Unlocks utility and specialization | Choose a path and order |
| Traits | Small build modifiers | Select from earned options; avoid excessive random rerolls |
| Relics | Long-term build-defining equipment | Craft from exploration/activity materials |
| Titles / achievements | Express accomplishment | Earned from milestones |
| Collection index | Rewards exploration breadth | Complete region, enemy, boss, and discovery categories |

Avoid overlapping systems: each layer must have its own role and UI explanation.

## 5. Combat and controls
Third-person camera with adjustable sensitivity, camera distance, and optional target assist. The player needs responsive movement, jump, dodge, basic attack, skill slots, lock-on, and interaction controls. Mobile UI must support thumb reach and adjustable button size.

Combat design principles:
- Each enemy archetype has a small readable set of behaviors.
- Telegraphs communicate danger before an attack resolves.
- Bosses use phase changes to add variety, not just larger health pools.
- Skills have clear roles: mobility, crowd control, defense, area coverage, or focused damage.
- Avoid visual effects that hide the player or enemy tells.
- Do not require frame-perfect inputs for ordinary progression.

## 6. World structure
Use a connected world divided into distinct regions. Each region contains:
- Safe settlement / hub.
- Main quest chain.
- Side quests and optional discoveries.
- Enemies suited to the region's progression band.
- One landmark or environmental story.
- One repeatable activity or dungeon route.
- One major challenge (boss, trial, or puzzle).
- A route or unlock condition leading onward.

Region names, silhouettes, layouts, lore, and NPC identities must be original. Do not reproduce Sailor Piece's island names or recognizable layouts.

### Region progression proposal
| Region tier | Intended experience | Unlock principle |
|---|---|---|
| Starting valley | Tutorials, first settlement, basic enemy families | Start of game |
| Frontier woods | Exploration, side routes, first elite challenge | Main quest progress |
| Ruined highlands | More complex enemy groups and traversal | Level + quest |
| Coastal reaches | Multi-part quest chains and dungeon introduction | Regional boss / key |
| Ancient capital | Dense NPC hub, crafting, faction story | Multiple region milestones |
| Endgame frontier | High challenge, advanced materials, repeatable activities | Main story completion + mastery |

These are original placeholders, not a final map.

## 7. NPC and quest design
NPC roles: quest giver, vendor, trainer, crafter, travel guide, lore character, activity host, and collection keeper.

Quest types:
- Main story: moves the player through the world.
- Regional chain: explains local conflict and unlocks services.
- Exploration: find landmarks, clues, or hidden objects.
- Training: learn a discipline or improve mastery.
- Challenge: defeat a named elite/boss under clear conditions.
- Crafting: gather materials and create an upgrade.
- Repeatable contract: short activity for steady resources.

Every quest record must define: ID, giver, location, prerequisites, objective, count, reward, repeatability, and unlocks. Avoid excessive fetch quests with no narrative or gameplay variation.

## 8. Enemy and boss design
Enemy archetypes should differ by behavior and role: basic melee, ranged pressure, defensive heavy, support, mobile skirmisher, elite, and boss. Keep active enemy counts low enough for mobile performance.

Boss encounter structure:
1. Arena introduction and readable opening.
2. Small set of clearly telegraphed patterns.
3. Phase variation at a health or objective milestone.
4. Recovery windows that reward observation.
5. Reward summary and clear rematch option.

Difficulty should come from readable patterns and decision-making, not unexplained damage spikes.

## 9. Activities
- **Dungeons:** short instanced runs with a beginning, encounter sequence, and final reward.
- **Boss challenges:** repeatable named encounters with optional difficulty tiers.
- **Endless trial:** increasingly difficult stages with checkpoint rewards.
- **Defense activity:** protect an objective through several waves.
- **Exploration puzzles:** optional environmental challenges.
- **Regional contracts:** quick repeatable tasks.
- **Collection index:** tracks enemies, discoveries, bosses, crafting recipes, and lore.

Each activity must have a distinct purpose and reward table. Avoid making every activity a reskinned enemy grind.

## 10. Economy and rewards
Use a small currency set:
- Common currency for ordinary services.
- Activity tokens for specialized crafting.
- Region materials for local upgrades.
- Rare components for long-term equipment.

Reward rules:
- Show reward categories before an activity starts.
- Use guaranteed progress on long grinds (milestones or pity protection).
- Keep cosmetics separate from required power progression.
- Avoid loot systems where a single extremely rare drop blocks the main story.
- Ensure every material has at least one understandable use.

## 11. Endgame
Endgame should add new goals rather than only raising enemy health:
- High-difficulty versions of existing dungeons.
- Endless trial with personal best records.
- Regional boss rematches with modifiers.
- Collection completion and hidden lore.
- Advanced mastery and optional build refinement.
- New Game+ with remixed encounters and preserved collection.

New Game+ is a proposed original feature, not a Sailor Piece claim.

## 12. Save and accessibility
- Multiple local save slots.
- Autosave at safe checkpoints and after major rewards.
- Manual save from safe hubs.
- Save versioning and backup-safe migration.
- Settings for camera sensitivity, UI scale, button layout, graphics, and audio.
- Pause menu always available in single-player.
- No punishment for closing the app during a safe state.

## 13. Scope boundaries
First playable release should include one polished region, one settlement, one main quest chain, a few side quests, a small enemy roster, one boss, one dungeon, basic progression, inventory, and local saving. Expand only after the core loop is stable.

Do not begin with a huge island count, dozens of passives, or a full endgame catalog. The first milestone is a fun, stable 3D action RPG slice.
