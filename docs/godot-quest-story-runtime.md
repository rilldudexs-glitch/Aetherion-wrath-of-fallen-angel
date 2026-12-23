# Godot Quest and Story Runtime Foundation

Status: early implementation scaffold; requires Godot 4.x import and device testing.

## Included
- GameEvents: typed local event bus for gameplay events, region entry, and quest completion.
- QuestRuntime: loads data/quests.json, checks prerequisites and level gates, tracks active/completed quests and objective progress, and emits reward events.
- StoryRuntime: loads data/story-campaign.json, tracks chapter completion, story flags, dialogue choices, seen cutscenes, and ending variant.
- RuntimeBootstrap: checks required data files at startup.
- scenes/runtime_test.tscn: temporary UI harness to simulate quest and region events.

## Wiring gameplay
Call GameEvents.publish("defeat", enemy_id, 1) after a confirmed enemy defeat. Use interact, discover, activity, collect, or deliver as the event type for the matching validated gameplay action. Never publish on despawn, reset, or duplicate event callback.

Call GameEvents.enter_region(region_id, hub_id) after the player is safely placed in a region. Cutscenes are requested through StoryRuntime.cutscene_requested; a future camera/subtitle controller should subscribe, play the authored in-engine sequence, and call mark_cutscene_seen only after successful completion or skip.

Quest reward amounts are emitted via QuestRuntime.quest_reward_ready. Connect the inventory and progression layer to apply rewards exactly once; this scaffold does not yet grant currency, EXP, or items itself.

## Important limits
- The runtime is a starter scaffold, not a finished game.
- The test scene simulates events; it does not include the 3D player, world scenes, enemy AI, combat, or cutscene presentation.
- Save files are local JSON in user://; production should migrate to the central versioned save service and add atomic temp-file replacement/checksum recovery.
- Import and run with Godot 4.x. Android export templates, signing, performance profiling, and real-device tests remain outstanding.
