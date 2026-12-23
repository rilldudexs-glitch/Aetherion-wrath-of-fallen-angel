extends Control
var status_label: Label

func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 10)
	root.offset_left = 24
	root.offset_top = 24
	root.offset_right = -24
	root.offset_bottom = -24
	add_child(root)
	var title := Label.new()
	title.text = "WAYFARER — Runtime Test"
	title.add_theme_font_size_override("font_size", 24)
	root.add_child(title)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(status_label)
	_add_button(root, "Start first quest", _start_first_quest)
	_add_button(root, "Simulate watchfield discovery", func(): GameEvents.publish("interact", "landmark_old_watchfield"))
	_add_button(root, "Simulate defeating 3 Field Stalkers", func(): GameEvents.publish("defeat", "enemy_field_stalker", 3))
	_add_button(root, "Enter Hearthstead (cutscene trigger)", func(): GameEvents.enter_region("region_verdant_frontier", "hub_hearthstead"))
	_add_button(root, "Reset local test save", _reset_local_test_save)
	_refresh()

func _add_button(parent: Control, label_text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size.y = 48
	button.pressed.connect(callback)
	parent.add_child(button)

func _start_first_quest() -> void:
	status_label.text = "Quest start: " + str(QuestRuntime.start_quest("quest_frontier_intro"))
	_refresh()

func _reset_local_test_save() -> void:
	for path in ["user://quest_state.json", "user://story_state.json"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	get_tree().reload_current_scene()

func _refresh() -> void:
	status_label.text = "Active: %s\nCompleted: %s\nStory chapter: %s\nAvailable: %s" % [", ".join(QuestRuntime.active_ids),", ".join(QuestRuntime.completed_ids),StoryRuntime.active_chapter_id,", ".join(QuestRuntime.get_available_quests())]
