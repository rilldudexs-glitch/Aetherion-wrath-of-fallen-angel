# Godot Quest and Story Runtime Foundation

Status: early implementation scaffold; requires Godot 4.x import and device testing.

## Included
- GameEvents: typed local event bus for gameplay events, region entry, and quest completion.
- QuestRuntime: loads data/quests.json, checks prerequisites and level gates, tracks active/completed/claimed quests and objective progress, and emits reward events only when the player claims them from the quest giver.
- StoryRuntime: loads data/story-campaign.json, tracks chapter completion, story flags, dialogue choices, seen cutscenes, and ending variant.
- CutsceneController: presents campaign beats as lightweight subtitles with a visible skip button and keyboard skip input.
- RuntimeBootstrap: checks required data files at startup.
- scenes/runtime_test.tscn: temporary UI harness to simulate quest and region events.
- scenes/vertical_slice.tscn and runtime/vertical_slice.gd: procedural 3D training field, capsule placeholder player, follow camera, keyboard movement, touch-direction buttons, and Old Watchfield discovery event.

## Wiring gameplay
Call GameEvents.publish("defeat", enemy_id, 1) after a confirmed enemy defeat. Use interact, discover, activity, collect, or deliver as the event type for the matching validated gameplay action. Never publish on despawn, reset, or duplicate event callback.

Call GameEvents.enter_region(region_id, hub_id) after the player is safely placed in a region. Cutscenes are requested through StoryRuntime.cutscene_requested and presented by CutsceneController as subtitle cards. This first pass does not animate the gameplay camera; camera blocking and character acting remain future work.

Quest objectives first enter the completed state. The player must return to the assigned NPC and call QuestRuntime.claim_quest(quest_id); only then does QuestRuntime.quest_reward_ready emit EXP, currency, and item rewards to the progression layer. Prerequisite quests unlock after the prior quest is claimed. Older saves without claimed_quest_ids treat their existing completed quests as already claimed to prevent duplicate rewards.

## Important limits
- The runtime is a starter scaffold, not a finished game.
- The event test scene simulates events. The separate vertical slice adds a basic 3D player placeholder and graybox field, but still has no authored character, enemy AI, combat, or production world scenes.
- Save files are local JSON in user://; production should migrate to the central versioned save service and add atomic temp-file replacement/checksum recovery.
- Import and run with Godot 4.x. Android export templates, signing, performance profiling, and real-device tests remain outstanding.


## 3D graybox vertical slice

The project default scene is now `scenes/vertical_slice.tscn`. It creates its environment procedurally to avoid external asset dependencies and keep the first Android build small. The player is a capsule placeholder controlled with keyboard input or four touch-direction buttons. A DISCOVER button publishes the same `interact / landmark_old_watchfield` event used by `quest_frontier_intro`.

The training field is deliberately small and uses simple meshes/collisions. This is a small graybox milestone. It does not represent final art, final camera tuning, production combat, or a complete playable quest loop. The implementation has not yet been imported or executed by Godot, so parser/runtime correctness and device performance are still unverified.


## Combat and enemy graybox

The vertical slice now creates a primitive humanoid player silhouette with a visible training blade and a single Field Stalker. The player can move, jump, dodge, perform a three-step light combo, and use a separate heavy strike. Hits apply prototype knockback and brief enemy hit-stun. The Field Stalker approaches within a limited radius, telegraphs its attack before resolving damage, then enters recovery. Player HP and enemy HP are shown in the HUD. Defeating the enemy emits `GameEvents.publish("defeat", "enemy_field_stalker")`, which matches the first watchfield combat quest's objective target.

This is not the final character rig, animation system, or full combat framework. Movement/attack motion is procedural placeholder animation; there are no imported models, skeletons, lock-on, hitbox animation tracks, production loot tables, full inventory UI, or production death/respawn flow. The progression runtime grants quest rewards and a simple Field Stalker test reward, saving level, EXP, Silver Marks, and basic item stacks locally. Balance and performance are untested in Godot and on Android.


## Combo and progression runtime

`ProgressionRuntime` is registered as an autoload after `QuestRuntime`. It loads item stack limits from `data/items-materials.json`, persists progression in `user://progression_state.json`, and receives `quest_reward_ready`. The vertical slice grants a fixed prototype Field Stalker reward (12 EXP, 2–4 Silver Marks, one Woven Fiber) per defeat. Light attacks chain up to three hits; heavy attack is separate. The HUD reads live level/EXP/currency values.

Known prototype limits: no inventory UI, equipment management, overflow claim queue, authored weighted drop-table execution, attribute spending, or full reward transaction journal. The code has not yet been compiled or run by Godot in this environment.


## Inventory, attributes, and reward tables

The progression autoload now reads enemy reward-table references from `data/enemies.json` and the matching entries from `data/reward-tables.json`. It grants guaranteed EXP, a random amount within the configured currency range, guaranteed material quantities, and one weighted optional reward roll when configured. Item stack overflow is stored in local pending claims rather than discarded. Level-ups grant three attribute points, which can be allocated to Vitality, Power, Technique, or Endurance in the BAG panel. Inventory, pending claims, attributes, currency, EXP, and level are saved in `user://progression_state.json`.

The current panel is a lightweight prototype, not a production inventory/equipment interface. Vitality currently increases max HP and Power adds melee damage; Technique and Endurance are stored but await their skill/energy systems. Inventory slot capacity, atomic reward transaction recovery, item use/equipment, and real-device testing remain future work.
