extends Node
## Lightweight subtitle-only presentation for authored campaign beats.
var layer: CanvasLayer
var panel: PanelContainer
var subtitle: Label
var skip_button: Button
var is_playing := false
var skip_requested := false

func _ready() -> void:
	GameEvents # Ensure the event autoload is initialized before subscribing.
	StoryRuntime.cutscene_requested.connect(play_cutscene)

func play_cutscene(data: Dictionary) -> void:
	if is_playing:
		return
	var beats: Array = data.get("beats", [])
	if beats.is_empty():
		return
	is_playing = true
	skip_requested = false
	_build_overlay()
	panel.visible = true
	var duration := maxf(1.0, float(data.get("duration_seconds", 8)))
	var beat_duration := duration / float(beats.size())
	for beat in beats:
		if skip_requested:
			break
		subtitle.text = str(beat)
		await get_tree().create_timer(beat_duration).timeout
	_hide_overlay()
	StoryRuntime.mark_cutscene_seen(str(data.get("id", "")))
	is_playing = false

func _build_overlay() -> void:
	if layer != null:
		return
	layer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -150
	panel.offset_bottom = -18
	panel.offset_left = 24
	panel.offset_right = -24
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	subtitle = Label.new()
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.custom_minimum_size.y = 76
	column.add_child(subtitle)
	skip_button = Button.new()
	skip_button.text = "Skip"
	skip_button.custom_minimum_size.y = 44
	skip_button.pressed.connect(_request_skip)
	column.add_child(skip_button)
	panel.visible = false

func _request_skip() -> void:
	skip_requested = true

func _hide_overlay() -> void:
	if panel != null:
		panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not is_playing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_request_skip()
			get_viewport().set_input_as_handled()
