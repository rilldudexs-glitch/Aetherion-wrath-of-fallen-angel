extends Node
func _ready() -> void:
	for path in ["res://data/quests.json","res://data/story-campaign.json","res://data/npcs.json","res://data/dialogue.json"]:
		if not FileAccess.file_exists(path):
			push_error("Runtime data missing: " + path)
	print("Wayfarer runtime ready. Available quests: ", QuestRuntime.get_available_quests().size())
