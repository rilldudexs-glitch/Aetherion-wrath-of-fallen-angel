# Data Model and Balancing Framework

This document defines a data-first structure for the original game. IDs should remain stable even when display names change. Store content in engine resources, JSON, or another structured format; avoid hardcoding quest and item logic into UI scripts.

## 1. Entity ID conventions
- Prefix by type: region_, npc_, quest_, enemy_, boss_, skill_, item_, material_, activity_, title_.
- Use lowercase snake_case IDs.
- Never reuse a retired ID for a different entity.
- Keep display text separate from IDs so localization and renaming are safe.

## 2. Core records

### Region
| Field | Type | Notes |
|---|---|---|
| id | string | Stable unique ID |
| display_name | string | UI name |
| recommended_level_min/max | integer | Guidance, not necessarily a hard gate |
| scene_path | string | Region scene |
| safe_spawn_id | string | Valid fallback spawn |
| connected_regions | string[] | IDs of reachable regions |
| quest_ids | string[] | Main and side quests |
| activity_ids | string[] | Activities available here |

### NPC
| Field | Type | Notes |
|---|---|---|
| id | string | Stable ID |
| region_id | string | Owning region |
| role | enum | quest, vendor, trainer, crafter, guide, lore, activity |
| interaction_id | string | Dialog/service route |
| quest_ids | string[] | Offered quests |
| service_ids | string[] | Services exposed |

### Quest
| Field | Type | Notes |
|---|---|---|
| id | string | Stable ID |
| giver_npc_id | string | Quest giver |
| prerequisite_quest_ids | string[] | All required prior quests |
| required_level | integer | Optional gate |
| objective_type | enum | defeat, collect, discover, interact, craft, activity |
| target_id | string | Enemy/item/location/activity ID |
| target_count | integer | Required count |
| reward_exp | integer | EXP reward |
| reward_currency | integer | Common currency |
| reward_item_ids | string[] | Item rewards |
| unlock_ids | string[] | Regions, services, or activities |
| repeatable | boolean | Whether it can be repeated |

### Enemy / Boss
| Field | Type | Notes |
|---|---|---|
| id | string | Stable ID |
| region_id | string | Spawn region |
| archetype | enum | basic, mobile, ranged, heavy, support, elite, boss |
| level | integer | Encounter level |
| health_profile | string | Balance profile |
| behavior_profile | string | AI behavior resource |
| reward_table_id | string | Reward table reference |

### Skill
| Field | Type | Notes |
|---|---|---|
| id | string | Stable ID |
| discipline_id | string | Parent discipline |
| unlock_level | integer | Optional |
| mastery_required | integer | Optional |
| prerequisite_skill_ids | string[] | Dependency graph |
| cooldown_seconds | number | Balance value |
| resource_cost | number | Energy/stamina cost |
| role | enum | mobility, defense, control, area, focused |

### Item / Material
| Field | Type | Notes |
|---|---|---|
| id | string | Stable ID |
| category | enum | equipment, consumable, material, quest, cosmetic |
| rarity | enum | common, uncommon, rare, epic, legendary |
| stack_limit | integer | Maximum stack |
| sell_value | integer | Optional |
| recipe_id | string | Optional crafting recipe |
| source_table_ids | string[] | Reward table references |

## 3. Reward tables
Reward table fields:
- table_id
- guaranteed_currency_min/max
- guaranteed_exp
- guaranteed_materials
- weighted_optional_rewards
- pity_group_id (optional)
- first_clear_bonus (optional)

Design principles:
- A player should always make some progress after an activity.
- Long-term rare rewards should have milestone protection.
- Do not put a required main-story unlock behind a very low random chance.
- Reward tables must be testable with simulated sample runs.
- Clearly communicate whether a reward is guaranteed or random.

## 4. Progression formulas
Do not copy another game's formulas. Start with simple, tunable curves.

Suggested EXP curve:
- Early levels should arrive quickly enough to teach the loop.
- Midgame should encourage alternating quests, exploration, and activities.
- Endgame should require mastery of multiple loops, not only repetitive enemy farming.

A piecewise curve is easier to balance than one huge exponential. Store curve parameters in a balance resource and graph cumulative EXP before content production.

Attribute rules:
- Each level grants a fixed number of points.
- Each attribute has a clear benefit and soft cap.
- Diminishing returns should prevent one-stat builds from dominating every encounter.
- Respec should be available through a fair in-game service, ideally with a modest non-premium cost.

## 5. Save record
| Field | Type | Notes |
|---|---|---|
| schema_version | integer | Required |
| player | object | Level, EXP, attributes, appearance |
| progression | object | Mastery, skills, titles, unlocks |
| inventory | object | Currency, items, materials, equipment |
| quests | object | Active and completed quest states |
| world | object | Region, safe spawn, discovered points |
| activities | object | Unlocks and local records |
| settings | object | Graphics, audio, controls, camera |

## 6. Validation rules
- Unknown IDs should be ignored safely and logged.
- Negative currency, EXP, stack counts, or level values should be clamped or rejected.
- Quest completion must be idempotent: loading a save twice cannot grant the same one-time reward twice.
- Reward application and quest completion should be one transaction.
- Missing region IDs should send the player to a safe hub.
- Schema migrations must be versioned and tested against older sample saves.

## 7. Balance test cases
- New player can complete the first main quest without grinding.
- A player who explores optional routes gains useful but non-mandatory rewards.
- Two different attribute builds can both complete the first boss.
- No single skill is required to progress.
- A player can earn core upgrade materials through more than one activity.
- A player returning after a long break can identify the next objective quickly.
- A corrupted optional inventory entry does not destroy the entire save.
