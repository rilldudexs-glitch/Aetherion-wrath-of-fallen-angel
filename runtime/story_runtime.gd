extends Node
signal chapter_changed(chapter_id: String)
signal cutscene_requested(cutscene: Dictionary)
signal story_choice_changed(choice_id: String, value: String)
signal campaign_completed(ending_id: String)

const CAMPAIGN_PATH := "res://data/story-campaign.json"
const SAVE_PATH := "user://story_state.json"
var campaign: Dictionary = {}
var chapters: Array = []
var cutscenes: Array = []
var completed_chapters: Array[String] = []
var story_flags: Dictionary = {}
var choices: Dictionary = {}
var seen_cutscenes: Array[String] = []
var active_chapter_id := ""
var ending_variant_id := ""

func _ready() -> void:
	campaign = _read_campaign()
	chapters = campaign.get("chapters", [])
	cutscenes = campaign.get("cutscenes", [])
	_load_save()
	GameEvents.quest_completed.connect(_on_quest_completed)
	GameEvents.region_entered.connect(_on_region_entered)
	_update_active_chapter()

func _read_campaign() -> Dictionary:
	if not FileAccess.file_exists(CAMPAIGN_PATH):
		push_error("Missing campaign data: " + CAMPAIGN_PATH)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(CAMPAIGN_PATH))
	return parsed if parsed is Dictionary else {}

func _on_quest_completed(quest_id: String, _exp: int, _currency: int, _items: Array) -> void:
	_check_cutscene_trigger("complete:" + quest_id)
	for chapter in chapters:
		var all_done := true
		for required_quest in chapter.get("quest_ids", []):
			if not QuestRuntime.completed_ids.has(str(required_quest)):
				all_done = false
				break
		if all_done and not completed_chapters.has(str(chapter.id)):
			completed_chapters.append(str(chapter.id))
			var flag := str(chapter.get("chapter_complete_flag", ""))
			if not flag.is_empty():
				story_flags[flag] = true
			chapter_changed.emit(str(chapter.id))
			_save()
	_update_active_chapter()

func _on_region_entered(region_id: String, hub_id: String) -> void:
	if not hub_id.is_empty():
		_check_cutscene_trigger("first_enter:" + hub_id)
	_check_cutscene_trigger("first_enter_region:" + region_id)

func _check_cutscene_trigger(trigger: String) -> void:
	for cutscene in cutscenes:
		var id := str(cutscene.get("id", ""))
		if str(cutscene.get("trigger", "")) == trigger and not seen_cutscenes.has(id):
			seen_cutscenes.append(id)
			_save()
			cutscene_requested.emit(cutscene.duplicate(true))

func set_story_choice(choice_id: String, value: String) -> void:
	if choice_id.is_empty() or value.is_empty():
		return
	choices[choice_id] = value
	story_choice_changed.emit(choice_id, value)
	_save()

func apply_dialogue_action(action: String) -> bool:
	const PREFIX := "set_story_choice:"
	if not action.begins_with(PREFIX):
		return false
	var assignment := action.trim_prefix(PREFIX).split("=", false, 1)
	if assignment.size() != 2:
		return false
	set_story_choice(assignment[0].strip_edges(), assignment[1].strip_edges())
	return true

func mark_cutscene_seen(cutscene_id: String) -> void:
	if not seen_cutscenes.has(cutscene_id):
		seen_cutscenes.append(cutscene_id)
		_save()

func get_ending_variant() -> String:
	for ending in campaign.get("ending_variants", []):
		var condition := str(ending.get("condition", ""))
		if condition == "no_rival_choice" and choices.is_empty():
			return str(ending.id)
		var parts := condition.split("=", false, 1)
		if parts.size() == 2 and str(choices.get(parts[0], "")) == parts[1]:
			return str(ending.id)
	return "ending_default"

func _update_active_chapter() -> void:
	active_chapter_id = ""
	for chapter in chapters:
		if not completed_chapters.has(str(chapter.id)):
			active_chapter_id = str(chapter.id)
			break
	if completed_chapters.size() == chapters.size() and not chapters.is_empty():
		ending_variant_id = get_ending_variant()
		story_flags["story_campaign_complete"] = true
		campaign_completed.emit(ending_variant_id)
		_save()

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		push_warning("Story save invalid; starting with fresh campaign state.")
		return
	completed_chapters.assign(parsed.get("completed_chapter_ids", []))
	story_flags = parsed.get("story_flags", {})
	choices = parsed.get("story_choice_values", {})
	seen_cutscenes.assign(parsed.get("seen_cutscene_ids", []))
	ending_variant_id = str(parsed.get("ending_variant_id", ""))

func _save() -> void:
	var payload := {"active_chapter_id":active_chapter_id,"completed_chapter_ids":completed_chapters,"story_flags":story_flags,"story_choice_values":choices,"seen_cutscene_ids":seen_cutscenes,"ending_variant_id":ending_variant_id}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))
