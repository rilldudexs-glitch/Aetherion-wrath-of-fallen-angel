# Godot Runtime Foundation Contract

**Scope:** First runtime implementation slice: progression, inventory, equipment, and reward transactions.  
**Engine target:** Godot 4.x, typed GDScript.  
**Status:** Implementation contract. This repository currently contains design/data catalogs; this document defines the scripts and APIs to implement next. It does not claim these runtime scripts already exist.

## 0. Runtime boundary

Keep data definitions separate from runtime state. JSON under `data/` defines tunable content. Autoload services own authoritative state and transactions. UI reads state and calls public methods; UI must never directly edit player stats, inventory arrays, or reward flags.

### Proposed project layout

```text
scripts/
  core/
    game_events.gd
    data_registry.gd
    save_manager.gd
    transaction_result.gd
  progression/
    progression_service.gd
    character_stats.gd
    mastery_service.gd
  inventory/
    inventory_service.gd
    equipment_service.gd
    equipment_visual_controller.gd
  rewards/
    reward_service.gd
    claim_ledger.gd
  ui/
    character_panel.gd
    inventory_panel.gd
    equipment_panel.gd
    reward_summary.gd
tests/
  test_progression.gd
  test_inventory.gd
  test_equipment.gd
  test_reward_transactions.gd
```

These are target paths. Create them only after confirming the repository has a Godot project root and a compatible scene setup.

## 1. Autoload ownership

| Service | Owns | Must not own |
|---|---|---|
| DataRegistry | Load/validate JSON definitions and stable IDs | Player save state |
| SaveManager | Versioned local save, atomic write, migration | Game balance rules |
| ProgressionService | Level, EXP, attributes, skill points, unlock checks | Inventory mutations |
| CharacterStats | Derived runtime stat snapshot | Persistent source data |
| MasteryService | Mastery XP, levels, thresholds, anti-repeat state | Weapon equipment |
| InventoryService | Currency, item instances, materials, capacity, pending claims | Drop probability |
| EquipmentService | Equipped instance IDs, requirements, upgrade/enchant/socket transactions | Visual mesh creation |
| RewardService | Validate and commit activity/quest reward claims | Quest objective progression |
| GameEvents | Typed domain event relay | Authoritative data mutation |

Autoload order should be: DataRegistry → SaveManager → GameEvents → ProgressionService → MasteryService → InventoryService → EquipmentService → RewardService. If project configuration requires a different order, dependencies must be injected explicitly rather than accessed before initialization.

## 2. Common result contract

Every state-changing public method returns a result object or dictionary with:
- `ok: bool`
- `code: StringName` stable machine-readable result
- `message: String` UI-safe explanation
- `data: Dictionary` optional result payload

Examples of codes: `OK`, `INVALID_ID`, `INSUFFICIENT_CURRENCY`, `INSUFFICIENT_MATERIALS`, `LEVEL_REQUIREMENT`, `INVENTORY_FULL`, `ALREADY_CLAIMED`, `INVALID_STATE`.

Failure must leave all state unchanged. UI may display the message but cannot infer success from a button press.

## 3. ProgressionService

### Persistent state
```gdscript
var level: int
var exp: int
var attribute_points: int
var skill_points: int
var allocated_attributes: Dictionary # attribute_id -> points
var unlocked_skill_node_ids: Array[String]
var unlocked_ids: Array[String]
```

### Public API
```gdscript
func add_exp(amount: int, source_event_id: String) -> Dictionary
func get_exp_required_for_level(target_level: int) -> int
func get_available_attribute_points() -> int
func allocate_attribute(attribute_id: String, amount: int) -> Dictionary
func purchase_skill_node(node_id: String) -> Dictionary
func can_unlock(rule_id: String) -> bool
func evaluate_unlocks() -> Array[String]
func preview_respec() -> Dictionary
func respec_attributes(confirmed: bool) -> Dictionary
func build_progress_snapshot() -> Dictionary
```

### Level-up transaction
1. Reject non-positive EXP and blank event IDs.
2. Check the persistent event ledger; duplicate event IDs grant nothing.
3. Add EXP without discarding overflow.
4. While EXP meets the next-level threshold and level is below the prototype cap, subtract the threshold and increment level.
5. For each gained level, grant the configured attribute points and skill points exactly once.
6. Apply configured health/energy restoration, clamped to derived maximums.
7. Evaluate unlock rules after the level state is updated.
8. Persist player progression and event ledger in one save transaction.
9. Emit `progression.level_up` once per level gained and `progression.exp_changed` once for the transaction.

### EXP curve
The data file currently describes `base_exp * level^1.42`. Define the required EXP for the next level using the current level as the input, round up to an integer, and clamp to at least 1. Do not silently change the curve in code. If the design later changes to cumulative thresholds, bump the data/save schema and migrate.

### Attribute allocation
- Attribute ID must exist in `data/progression.json`.
- Amount must be a positive integer.
- Available points must cover the full amount.
- Enforce per-attribute cap/soft-cap rules from data.
- Recalculate derived stats once after the full transaction.
- Reject unknown attributes and never permit negative points.

### Skill nodes
A node purchase validates: node exists, not already owned, all prerequisites owned, enough skill points, and all unlock conditions true. Deduct points and add node ID in one transaction. Effects are applied by CharacterStats from the owned-node list; do not permanently add the same bonus into base attributes.

## 4. CharacterStats

CharacterStats builds an immutable snapshot from:
1. Base character definition.
2. Allocated attributes.
3. Equipped equipment stats.
4. Equipment upgrade/enchantment/socket modifiers.
5. Mastery bonuses.
6. Owned passive skill nodes.
7. Temporary encounter effects.

Use one documented modifier order: flat base + flat additions → additive percentages → multiplicative situational modifiers → clamps. Each modifier includes source ID and stat ID so debug UI can explain why a value changed.

Minimum derived outputs:
- max_health, max_energy, max_stamina
- physical_damage, skill_damage
- defense, break_power
- cooldown_reduction, critical_chance, critical_damage
- fortune (capped and restricted to reward systems that explicitly use it)

No UI panel or equipment script should calculate its own competing stat formula.

## 5. InventoryService

### Item instance model
Unique equipment is stored as instances with:
- `instance_id`
- `definition_id`
- `upgrade_rank`
- `enchantment_ranks`
- `socketed_gem_ids`
- `acquired_at_sequence`

Stackable items use `definition_id` and integer quantity. Quest flags are stored in quest state, not duplicated as ordinary stackable material unless a quest explicitly requires a physical token.

### Public API
```gdscript
func add_currency(currency_id: String, amount: int, event_id: String) -> Dictionary
func spend_currency(currency_id: String, amount: int, transaction_id: String) -> Dictionary
func add_item(item_id: String, amount: int, event_id: String) -> Dictionary
func remove_item(item_id: String, amount: int, transaction_id: String) -> Dictionary
func has_items(requirements: Array[Dictionary]) -> bool
func get_inventory_snapshot() -> Dictionary
func claim_pending_claim(claim_id: String) -> Dictionary
```

### Invariants
- Currency and quantities are integer and never negative.
- Stack limits come from item definitions.
- Equipment instances never merge into stacks.
- Inventory capacity is checked before any mutation.
- Overflow is moved to pending claims; it is never silently deleted.
- Pending claims do not expire.
- Every add/spend operation has an idempotency key.
- Sorting/filtering creates a view; it never changes authoritative inventory order or item identity.

## 6. EquipmentService and appearance

### Equipment API
```gdscript
func equip_instance(instance_id: String) -> Dictionary
func unequip_slot(slot_id: String) -> Dictionary
func preview_equip(instance_id: String) -> Dictionary
func upgrade_instance(instance_id: String) -> Dictionary
func apply_enchantment(instance_id: String, enchant_id: String) -> Dictionary
func socket_gem(instance_id: String, socket_index: int, gem_id: String) -> Dictionary
func remove_gem(instance_id: String, socket_index: int) -> Dictionary
```

### Rules
- Validate item instance, slot, level requirement, and ownership before equipping.
- Equipping an item replaces only the same slot; previous equipment returns to inventory.
- Compare UI displays net stat changes from the CharacterStats preview.
- Upgrade rank cannot exceed the rarity cap in `data/equipment.json`.
- Enchantment and socket operations validate every cost before consuming anything.
- Replacing a gem returns the previous gem exactly once.
- Failed transactions spend no currency or materials.

### Appearance separation
Gameplay equipment and cosmetic override are separate state:
- EquipmentService owns stat-bearing equipment.
- EquipmentVisualController owns mesh/material attachment and cosmetic overrides.
- Visual changes never modify stats.
- Each visual definition declares compatible skeleton socket, body coverage, and fallback behavior.
- If a mesh/socket is missing, hide only that visual attachment and log a validation warning; do not break equipment stats or player scene.
- Rebuild visuals after loadout changes and after save load, not every frame.

## 7. RewardService and claim ledger

### Public API
```gdscript
func preview_reward(table_id: String, context: Dictionary) -> Dictionary
func claim_reward(table_id: String, claim_id: String, context: Dictionary) -> Dictionary
func has_claimed(claim_id: String) -> bool
func reconcile_pending_transactions() -> void
```

### Claim transaction
1. Validate table ID, activity/quest completion state, and claim ID.
2. Reject if claim ID is already completed or pending.
3. Resolve guaranteed rewards and optional weighted rewards once.
4. Write a pending transaction containing the full resolved reward payload and deterministic roll seed.
5. Apply EXP, currency, items, and materials through internal transaction methods.
6. If capacity is exceeded, create non-expiring pending claims.
7. Mark the claim completed and persist all affected state.
8. Emit `reward.claimed` once.

On load, pending transactions are reconciled from their stored payload. Never reroll an incomplete transaction. The claim ledger is the authority against replay/duplicate signals.

## 8. SaveManager contract

Required save state for this slice:
- player level, EXP, allocated attributes, available attribute/skill points
- unlocked skill nodes and unlock IDs
- mastery tracks and anti-repeat target timestamps/counters
- inventory currency, stack quantities, equipment instances, pending claims
- equipped slot-to-instance mapping and cosmetic overrides
- claimed event IDs and reward claim ledger
- schema version

Save process:
1. Build a complete snapshot from services.
2. Validate IDs, integer ranges, and cross-references.
3. Serialize to a temporary file.
4. Read back and parse the temporary file.
5. Keep the previous valid save as backup.
6. Replace the active save only after verification.
7. Emit save success/failure result.

Do not write to disk every frame. Save after completed transactions, checkpoints, and explicit manual save. Batch adjacent reward changes into one save transaction.

## 9. Domain events

| Event | Required payload | Consumers |
|---|---|---|
| `progression.exp_changed` | event_id, old_exp, new_exp | HUD, quest tracker |
| `progression.level_up` | event_id, old_level, new_level | HUD, CharacterStats, unlock evaluator |
| `progression.attribute_changed` | attribute_id, old_value, new_value | Character UI, CharacterStats |
| `inventory.changed` | transaction_id, changed_ids | Inventory UI, equipment UI |
| `equipment.changed` | slot_id, old_instance_id, new_instance_id | CharacterStats, visual controller |
| `reward.claimed` | claim_id, source_id, reward_summary | HUD, journal, quest/activity UI |
| `mastery.changed` | track_id, old_level, new_level, xp | Mastery UI, CharacterStats |

Events are notifications, not permission to mutate another service's state. Consumers must tolerate repeated delivery.

## 10. Test contract

### Progression
- EXP threshold boundary does not level early.
- EXP exactly at threshold levels once.
- Large EXP amount can produce multiple levels and retains overflow.
- Duplicate source event grants no EXP or points.
- Max level stores or rejects overflow according to explicit cap policy.
- Attribute allocation rejects unknown ID, zero, negative, and over-budget amounts.
- Skill node cannot be purchased twice or before prerequisites.

### Inventory
- Currency cannot become negative.
- Stack addition splits correctly at max stack.
- Equipment instances remain unique.
- Full inventory creates pending claim or rejects transaction according to source policy.
- Duplicate event ID cannot add the same reward twice.
- Pending claims survive save/load and do not expire.

### Equipment
- Wrong slot and insufficient level are rejected.
- Equip returns replaced item to inventory.
- Preview stat delta matches post-equip snapshot.
- Upgrade cannot exceed rarity cap.
- Missing materials/currency cause no partial deduction.
- Gem replacement returns old gem exactly once.
- Cosmetic override does not affect derived stats.

### Rewards and save recovery
- Same claim ID can only be completed once.
- Reload after pending transaction does not reroll.
- Interrupted save preserves either old valid save or new valid save.
- Corrupt main save offers backup recovery and never silently overwrites.
- All referenced definition IDs resolve before a reward can be claimed.

## 11. Implementation order

1. DataRegistry and schema validation.
2. SaveManager snapshot + backup tests.
3. ProgressionService + CharacterStats.
4. InventoryService.
5. EquipmentService + visual controller.
6. RewardService + claim ledger.
7. UI panels after service tests pass.
8. Integrate quests, dungeons, bosses, and activities through domain events.

**Release gate:** this slice is not complete until all test contracts pass and it is profiled on the actual target Android device. The current design values remain prototype values.
