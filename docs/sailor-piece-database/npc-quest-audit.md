# NPC and Quest Audit

**Snapshot date:** 2026-12-23

## Audit status
The current community wiki directory and island map identify major NPC service roles and regional hubs, but they do not provide a single fully enumerated, guaranteed-current NPC/quest database. Earlier reference checks also found a mismatch between NPC name-card count and the total stated in page text. Therefore, this audit is expanded at the role/location level, while exact NPC names, prerequisites, and rewards remain incomplete.

## NPC role taxonomy

| Role | Purpose | Data to capture |
|---|---|---|
| Quest giver | Starts or advances a quest chain | Quest ID, prerequisites, objectives, rewards |
| Trainer / mastery service | Unlocks or improves a discipline or mastery | Cost, unlock condition, resulting progression |
| Vendor / dealer | Exchanges currency for goods or rolls | Currency, price, stock, refresh rule |
| Crafter | Converts materials into an item or upgrade | Recipe, inputs, output, unlock condition |
| Boss / activity host | Starts a boss, raid, dungeon, or trial | Entry cost, difficulty, cooldown, reward group |
| Travel guide | Unlocks or explains travel | Destination, level/quest gate |
| Collection / index service | Tracks collection milestones | Categories, thresholds, rewards |
| Event NPC | Handles temporary event content | Event window, currency, expiration |
| Puzzle / secret NPC | Connects exploration to hidden unlocks | Clue, prerequisite, location evidence |

## Regional service map (role-level)

| Island / hub | NPC or service roles reported | Status |
|---|---|---|
| Starter Island | Starter quest route and basic vendor service | Community-reported |
| Desert Island | Exploration / observation training route | Community-reported |
| Snow Island | Artifact and equipment progression services | Community-reported |
| Sailor Island | Currency dealers, rerolls, ascension, boss activity entry, progression trainers | Community-reported |
| World Island | Sea transition and cartographer / unlock handoff | Community-reported |
| Shibuya Station | Multiple trainers, enhancement service, Haki route | Community-reported |
| Hollow Island | Quest chain and specialized progression services | Community-reported |
| Boss Island | Boss summoning and exchange services | Community-reported |
| Dungeon Island | Dungeon access and related progression services | Community-reported |
| Slime Island | Skill Tree, puzzle, and crafting-related services | Community-reported |
| Judgement Island | Advanced passive service and questline services | Community-reported |
| Lawless Island | Advanced power-system service | Community-reported |
| Tower Island | Tower entry and reward shop | Community-reported |
| Starter Island Sea 2 | Mastery access and quest services | Community-reported |
| Bizarre Island | Relic crafting and material services | Community-reported |
| Blue Planet | Raid entrance, raid shop, and challenge services | Community-reported |
| Konoha | New NPC/quest coverage, training activity, and shop-buff service | Recent wiki changelog coverage; verify in game |
| Other Sea 2 islands | Specialized progression, quest, and encounter services | Community-reported; full enumeration pending |

## NPC record template

| Field | Value |
|---|---|
| NPC name | Pending |
| Island / location | Unknown |
| Landmark / coordinates | Unknown |
| Role | Unknown |
| Dialogue / clue | Pending |
| Quest or service offered | Unknown |
| Prerequisite | Unknown |
| Cost / currency | Unknown |
| Reward / unlock | Unknown |
| Update introduced | Unknown |
| Source + date checked | Pending |
| Verification | Unknown |

## Quest record template

| Field | Value |
|---|---|
| Quest ID / name | Pending |
| Quest giver | Unknown |
| Location | Unknown |
| Required level | Unknown |
| Prerequisite quest | Unknown |
| Objective type | Unknown |
| Objective count | Unknown |
| Reward | Unknown |
| Repeatable | Unknown |
| Unlocks | Unknown |
| Source + date checked | Pending |
| Verification | Unknown |

## Quest-chain model
Record quests as a directed graph:
Prerequisite quest → current quest → reward/unlock → next quest.

A chain may have multiple prerequisites. Record them separately rather than collapsing them into one guessed requirement.

## Audit checklist
- [ ] Enumerate all NPCs from the current game, one entry per NPC.
- [ ] Separate NPCs that share a visual model but have different functions.
- [ ] Record quest giver and actual quest name separately.
- [ ] Capture every prerequisite, including level, prior quest, currency, item, puzzle, and encounter condition.
- [ ] Record whether rewards are guaranteed, random, or milestone-based.
- [ ] Mark repeatable, daily, event-limited, and one-time quests.
- [ ] Recheck NPCs added by each major update.
- [ ] Reconcile directory totals by counting records, not relying on a page's stated total.

## Original game adaptation
Use fewer but more useful NPCs. A single town NPC can expose multiple clearly separated services, but each service should have a distinct interface and data record. Quest chains should teach exploration, world lore, crafting, and mastery—not only request repeated enemy defeats.
