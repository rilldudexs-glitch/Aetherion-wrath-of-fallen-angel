# Systems Adaptation Matrix

This document converts the research categories into original game-ready systems. It is a design contract, not a claim that every feature is already implemented.

## 1. World, regions, islands, portals

**Reference pattern:** multiple level-banded regions, travel points, hubs, activity entrances, and gated destinations.

**Aetherion implementation**
- Keep the original world graph in `data/world-structure.json`: Greenwake Isle and Cinderfall Isle are the initial authored regions.
- A region contains a safe hub, exploration zones, quest chain, local enemy families, landmarks, one major encounter, and at least one optional activity.
- Replace island level walls with a combination of main-quest prerequisites, recommended level, and optional challenge warning. Level alone should not block exploration unless a mechanic explicitly requires it.
- Fast-travel anchors are discovered in-world and usable only while safe.
- Dungeon and trial entrances are explicit activity portals, not generic teleports that can return the player to an invalid location.
- Later regions must extend the world graph through authored transitions, not copy reference island layouts.

**Runtime owner:** WorldManager + ActivityManager.  
**Data:** Region, Zone, Landmark, TravelAnchor, Activity records.  
**Acceptance:** every graph edge resolves; every destination has a safe spawn; invalid travel fails without moving or corrupting the save.

## 2. NPCs, services, quests, questlines

**Reference pattern:** NPCs specialize in quests, training, shops, crafting, travel, and activity access.

**Aetherion implementation**
- Use named original NPCs with explicit roles: quest giver, vendor, trainer, crafter, guide, lore keeper, and activity host.
- One interaction opens one contextual service panel; dialogue actions may only call known service/quest IDs.
- Main quests unlock world progression. Side quests teach systems, reveal lore, and provide alternate resources.
- Repeatable contracts provide predictable short-session rewards, but never replace the main story.
- Quest rewards are claimed through a unique claim ID and cannot be duplicated by repeated interaction or reload.
- Keep prerequisites as an acyclic graph and validate every referenced NPC, target, and reward.

**Runtime owner:** QuestManager + DialogueService + InventoryManager.  
**Existing contract:** `npc-quest-contract-event-spec.md`.  
**Acceptance:** no orphan quest IDs, no circular prerequisites, no duplicate claims, and no service action bypasses transaction validation.

## 3. Character level, EXP, attributes, and respec

**Reference pattern:** long-term level growth, stat allocation, and specialized build choices.

**Aetherion implementation**
- Character level grants a tunable number of attribute points.
- Core attributes remain Vitality, Power, Technique, Endurance, and Fortune.
- Attribute effects must be distinct: HP/survival, general output, precision/skill efficiency, stamina/Aether sustain, and capped reward/discovery influence.
- Use diminishing returns or soft caps to prevent a single attribute from dominating.
- Respec is an offline NPC service with a visible preview and a fair in-game cost.
- EXP curve is piecewise and data-driven; avoid copying another game's level thresholds or reward numbers.

**Runtime owner:** ProgressionManager.  
**Data:** progression curve, attribute definitions, respec price profile.  
**Acceptance:** level-up points are granted once; invalid allocations are rejected; respec preview matches the final saved values.

## 4. Mastery and discipline specialization

**Reference pattern:** separate progression tracks for different combat categories.

**Aetherion implementation**
- Mastery belongs to an original discipline, weapon family, or Innate Art—not a generic hidden multiplier.
- Mastery XP is earned by meaningful use: successful combat contribution, training challenges, and discipline quests.
- Repeating a trivial action must not outpace normal play. Apply per-encounter contribution caps and diminishing returns to low-threat targets.
- Mastery unlocks moves, passive modifiers, visual milestones, and training trials.
- Mastery levels and unlock thresholds are authored in data and are independent from character level.
- Show progress and the next unlock in the character UI.

**Runtime owner:** ProgressionManager + CombatManager.  
**Data:** Discipline, MasteryTrack, MasteryReward.  
**Acceptance:** mastery gain is awarded once per valid event; switching disciplines never deletes earned mastery; every reward points to an existing skill or passive.

## 5. Skill tree, active skills, passives, loadouts

**Reference pattern:** branching upgrades and distinct build paths.

**Aetherion implementation**
- Use small, readable branches: Offense, Defense, Mobility, and Aether Control.
- Nodes have explicit prerequisites, point cost, unlock conditions, and effect IDs.
- Active skills remain separate from passive nodes and weapon moves.
- Loadouts save skill assignments and equipment IDs; switching is restricted to safe hubs or designated shrines.
- No paid/random reroll is needed. A respec service may refund points with a clear cost.
- UI must show locked reasons, current effect, and projected result before purchase.

**Runtime owner:** LoadoutRuntime + ProgressionManager.  
**Data:** SkillNode, SkillDefinition, Loadout.  
**Acceptance:** prerequisite graph is valid; a node cannot be purchased twice; saved loadouts restore only valid owned content.

## 6. Awakening / Ascension equivalent

**Reference pattern:** milestone-based permanent progression after substantial play.

**Aetherion implementation**
- Use the original working concept **Awakening Trials** rather than copying Ascension terminology.
- Each trial is a short authored challenge combining a level recommendation, quest milestone, boss proof, and/or collected crafting token.
- Completing a trial grants a permanent specialization choice or a small capped account-independent character bonus.
- Trials are sequential only where story logic requires it; optional mastery trials may be completed in any order.
- Avoid giant percentage stacking. Prefer modest, understandable bonuses and new options.
- A failed trial consumes no unique progression item unless the player explicitly confirms a one-time challenge cost.

**Runtime owner:** ProgressionManager + ActivityManager.  
**Data:** TrialDefinition, TrialRequirement, TrialReward.  
**Acceptance:** requirements are evaluated from saved state; reward claim is idempotent; trial completion cannot softlock the main story.

## 7. Equipment, cosmetics, artifacts, enchantment, visual appearance

**Reference pattern:** equipment slots, stat bonuses, vanity appearance, rarity, upgrades, and set bonuses.

**Aetherion implementation**
- Keep gameplay equipment separate from cosmetic appearance.
- Equipment slots: weapon, head, body, hands, legs, feet, accessory, and relic (final slot list subject to character rig and UI review).
- A cosmetic override changes the displayed mesh/material only; it must not change stats.
- Items define stat modifiers through data, not item-name checks in scripts.
- Relics use a small number of clear slots and set bonuses; do not create excessive inventory micro-slots.
- Enchanting uses deterministic costs and bounded upgrade tiers. Failed upgrades should not destroy rare equipment in the first release.
- Full-body outfits must declare body coverage so they do not clip with equipped armor.
- Visible gear attaches to named skeleton sockets; unequipping restores the underlying body mesh.

**Runtime owner:** LoadoutRuntime + EquipmentVisualController + InventoryManager.  
**Data:** EquipmentDefinition, CosmeticDefinition, RelicSet, EnchantProfile.  
**Acceptance:** displayed gear matches saved loadout; cosmetic override never changes combat stats; invalid skeleton sockets fall back safely.

## 8. Bosses, world bosses, raids

**Reference pattern:** repeatable bosses, phase changes, scheduled spawns, and high-value rewards.

**Aetherion implementation**
- Bosses are authored encounters with telegraphs, phase rules, recovery windows, and deterministic activity completion.
- Replace timed server world bosses with a local boss altar, quest trigger, or regional threat event.
- Replace co-op raid scaling with a solo encounter tuned for the player's current progression; optional companion support may be considered later.
- Boss rematches unlock after first clear and may offer challenge modifiers.
- Reward tables guarantee baseline materials and use bounded optional drops with pity/milestone protection.
- Boss rewards are committed atomically with the completion record.

**Runtime owner:** BossDirector + ActivityManager + RewardService.  
**Data:** BossDefinition, Phase, AttackPattern, RewardTable.  
**Acceptance:** no duplicate boss spawn; phase transitions clear hitboxes; reload cannot reroll or duplicate a claimed reward.

## 9. Dungeons and keys

**Reference pattern:** instanced multi-wave challenges, room progression, boss finale, key access, and unique materials.

**Aetherion implementation**
- A dungeon is a room graph with entry, combat rooms, optional cache, checkpoint, boss room, and declared exit.
- Use authored wave sets, not endless spawning. Each wave has a maximum concurrent actor budget.
- Keys may open optional challenge variants, but the main story must not depend on a rare random key.
- First clear grants a fixed milestone reward; repeat clears grant a predictable material bundle plus optional drops.
- Failure or abandonment returns to the saved safe overworld anchor with no completion reward.
- Difficulty variants change encounter composition, telegraph complexity, and reward profile—not only enemy HP.

**Runtime owner:** ActivityManager + DungeonDirector.  
**Data:** DungeonDefinition, RoomNode, WaveSet, KeyDefinition.  
**Acceptance:** every room graph reaches an exit; no duplicate completion; return anchor remains valid after reload.

## 10. Defense activity and endless trial

**Reference pattern:** objective defense, wave survival, escalating floors, boss checkpoints, local rankings.

**Aetherion implementation**
- Defense activity protects an original in-world device, beacon, or settlement gate.
- Player can repair or temporarily reinforce the objective between waves using earned activity resources.
- Wave composition escalates through enemy roles and encounter modifiers, within a fixed mobile actor cap.
- Endless trial is a separate mode with a boss milestone every few stages and a checkpoint reward cadence.
- Replace global leaderboard with local personal-best records and optional ghostless challenge medals.
- Difficulty is selected before entry and shown with its reward profile.

**Runtime owner:** ActivityManager + SpawnDirector + LocalRecords.  
**Data:** DefenseScenario, WaveDefinition, TrialFloor, Modifier.  
**Acceptance:** objective HP, wave index, and claimed milestone persist safely; activity failure cannot grant clear rewards; active enemy count stays within budget.

## 11. Economy, shops, crafting, and trading

**Reference pattern:** several currencies, rotating shops, material sinks, and player-to-player trade.

**Aetherion implementation**
- Core currency: Silver Marks. Specialized activity tokens are earned and spent only in their related activity loop.
- Replace player trading with fixed NPC exchange, crafting, and optional material conversion. There is no player market in the offline release.
- Replace rotating real-time stock with authored shop chapters or stock unlocked by quest milestones.
- Every item has at least one documented source and one useful sink.
- Prices are deterministic and visible before confirmation.
- Crafting is atomic: validate inputs, capacity, and output first; then consume and grant in one transaction.
- Prevent infinite buy/sell loops by ensuring sell values are lower than purchase/crafting value and by limiting repeatable conversion chains.

**Runtime owner:** InventoryManager + VendorService + CraftingService.  
**Data:** CurrencyDefinition, ShopStock, Recipe, ExchangeRule.  
**Acceptance:** failed transactions change nothing; no negative currency; every recipe and shop item resolves to an existing ID.

## 12. Guilds, clans, bloodlines, races, traits

**Reference pattern:** social identity and passive build modifiers.

**Aetherion implementation**
- Replace guilds with local factions and reputation ranks. The player joins or supports one faction through quests; no real players are required.
- Replace clans with character origin or combat lineage selected through story milestones. Avoid reroll loops.
- Bloodline-like bonuses become **Heritage Traits**: a small set of authored passive profiles with clear strengths and trade-offs.
- Race becomes an appearance/lore choice only if it meaningfully fits the original world and does not create an unbalanced stat gate.
- Trait changes happen at a trainer or story shrine with a preview and fixed cost.
- Faction reputation unlocks services, lore, and cosmetics rather than mandatory damage multipliers.

**Runtime owner:** ProgressionManager + FactionService.  
**Data:** Faction, ReputationRank, HeritageTrait, Origin.  
**Acceptance:** all choices persist locally; no feature implies online membership; changing a trait cannot erase unrelated progression.

## 13. Collection index, titles, achievements

**Reference pattern:** index entries for enemies, items, bosses, cosmetics, and collection milestones.

**Aetherion implementation**
- Create a Field Journal with categories: regions, landmarks, enemy families, bosses, relics, recipes, and lore.
- First discovery/defeat records one entry and grants a small one-time reward.
- Milestone rewards are deterministic and shown before completion.
- Titles are earned from gameplay achievements and may optionally alter presentation; they must not be required for power progression.
- Journal completion persists independently from active quests.

**Runtime owner:** CollectionManager + SaveManager.  
**Data:** JournalEntry, JournalCategory, Achievement, Title.  
**Acceptance:** repeated discovery does not duplicate rewards; all journal references resolve; completion percentage matches actual entries.

## 14. Local events, daily rewards, and timers

**Reference pattern:** scheduled events, daily login rewards, rotating shops, and timed bosses.

**Aetherion implementation**
- Do not require daily login, internet time, or device-clock manipulation.
- Use chapter milestones, exploration discoveries, and optional local event cooldowns measured in gameplay/session state.
- A local event can be replayed after a fixed in-game rest or quest milestone.
- Never punish players for taking a break.
- Seasonal content, if included, is permanently accessible as a chapter or optional scenario in the offline build.

**Runtime owner:** ActivityManager + SaveManager.  
**Data:** LocalEvent, UnlockCondition, CooldownProfile.  
**Acceptance:** offline launch works indefinitely; device clock changes cannot grant duplicate rewards; events can always be resumed or safely cancelled.

## 15. Multiplayer-only and online-only patterns

These are **deferred** for the offline single-player release:
- Real-time player trading and player market.
- Guild membership with other players.
- Global leaderboards and server-wide world boss timers.
- Daily login streaks and server rotations.
- Mandatory co-op raids or party-only progression.

Possible future local co-op is a separate product decision and must not be assumed by current runtime architecture.

## 16. Cross-system event contract

Systems communicate through stable events; they do not directly mutate each other's private state.

| Event | Producer | Consumers |
|---|---|---|
| `quest.claimed` | QuestManager | ProgressionManager, Journal, WorldManager |
| `combat.enemy_defeated` | CombatManager | QuestManager, Mastery, RewardService, Journal |
| `boss.completed` | BossDirector / ActivityManager | RewardService, QuestManager, Journal, LocalRecords |
| `landmark.discovered` | WorldManager | QuestManager, Journal, RewardService |
| `activity.wave_cleared` | ActivityManager | Activity UI, RewardService, LocalRecords |
| `item.crafted` | CraftingService | Journal, QuestManager |
| `equipment.changed` | LoadoutRuntime | EquipmentVisualController, CharacterStats |
| `mastery.threshold_reached` | ProgressionManager | SkillUnlockService, UI |

Every reward-bearing event must carry a unique event/claim ID. Consumers must be idempotent.

## 17. Shared completion gate

A system is production-ready only when all are true:
1. Data schema exists and validates.
2. Runtime owner and public API are defined.
3. UI communicates state, cost, prerequisites, and result.
4. Save/load and migration behavior are defined.
5. Failure, retry, and duplicate-event cases are handled.
6. Acceptance tests pass.
7. Performance is profiled on the target Android device.
