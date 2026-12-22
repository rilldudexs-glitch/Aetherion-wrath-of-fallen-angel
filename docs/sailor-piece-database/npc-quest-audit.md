# NPC and Quest Audit

**Snapshot date:** 2026-12-23

## Audit status
The NPC and quest directory is not complete. Earlier community reference checks showed a mismatch between the number of NPC name cards and the total NPC count stated in page text. Enumerate actual entries rather than repeating a disputed total.

Recent Naruto × Sasuke update coverage dated 2026-12-19 reports additional Konoha NPC/quest coverage, including a training drill, a ramen-shop buff feature, and unlock routes connected to the update's new content. These are community-wiki reports and still need direct in-game verification.

## NPC role taxonomy

| Role | Purpose | Data to capture |
|---|---|---|
| Quest giver | Starts or advances a quest chain | Quest ID, prerequisites, objectives, rewards |
| Trainer | Unlocks or improves a discipline/mastery/skill | Cost, unlock condition, resulting node |
| Vendor | Exchanges currency for goods | Currency, price, stock, refresh rule |
| Crafter | Converts materials into an item or upgrade | Recipe, inputs, output, unlock condition |
| Summoner | Starts a boss or activity encounter | Required item/currency, cooldown, party rule |
| Travel guide | Unlocks or explains travel | Destination, level/quest gate |
| Collection NPC | Tracks collection milestones | Categories, thresholds, rewards |
| Event NPC | Handles temporary event content | Event window, currency, expiration |
| Puzzle NPC | Connects exploration to hidden unlocks | Clue, prerequisite, location evidence |

## NPC record template

| Field | Value |
|---|---|
| NPC name | Pending |
| Island / location | Unknown |
| Landmark / coordinates | Unknown |
| Role | Unknown |
| Dialogue / clue | Pending |
| Quest offered | Unknown |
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
- [ ] Capture every prerequisite, including level, prior quest, currency, item, puzzle, and boss condition.
- [ ] Record whether rewards are guaranteed, random, or milestone-based.
- [ ] Mark repeatable, daily, event-limited, and one-time quests.
- [ ] Recheck NPCs added by each major update.
- [ ] Reconcile directory totals by counting records, not relying on a page's stated total.

## Original game adaptation
Use fewer but more useful NPCs. A single town NPC can expose multiple clearly separated services, but each service should have a distinct interface and data record. Quest chains should teach exploration, combat roles, crafting, and region lore—not only request repeated enemy defeats.
