extends CanvasLayer

signal roll_requested(
	counts: Dictionary,
	physics_enabled: bool,
	audio_enabled: bool,
	dice_color: Color,
	markings_color: Color,
)
signal zoom_requested(direction: float)
signal exit_requested
signal tray_color_changed(color: Color)
signal tray_transparency_changed(transparent: bool)
signal dice_colors_changed(dice_color: Color, markings_color: Color)
signal background_video_changed(id: String)
signal back_requested

const TOWER_BUILDER := preload("res://scripts/tower_builder.gd")
const AUDIO_MANAGER := preload("res://scripts/audio_manager.gd")
const DIE_TYPES := ["d4", "d6", "d8", "d10", "d12", "d20", "d100"]
const DIE_SHAPES := {
	"d4": "Tetrahedron",
	"d6": "Cube",
	"d8": "Octahedron",
	"d10": "Pentagonal trapezohedron",
	"d12": "Dodecahedron",
	"d20": "Icosahedron",
	"d100": "Zocchihedron",
}
const SAVE_PATH := "user://dice_counts.cfg"
const DEFAULT_DICE_COLOR := Color(0.74, 0.08, 0.12)
const DEFAULT_MARKINGS_COLOR := Color.BLACK
const DEFAULT_TRAY_COLOR := TOWER_BUILDER.DEFAULT_TRAY_COLOR
const DEFAULT_MUSIC_VOLUME := 0.5
const BACKGROUND_VIDEOS := {
	"none": {"label": "None", "path": ""},
	"clouds": {"label": "Clouds", "path": "res://assets/video/clouds.ogv"},
	"star_field": {"label": "Star field", "path": "res://assets/video/star-field.ogv"},
	"mountain_flight": {"label": "Mountain flight", "path": "res://assets/video/mountain-flight.ogv"},
	"ocean_shore": {"label": "Ocean shore", "path": "res://assets/video/ocean-shore.ogv"},
	"nebula": {"label": "Nebula", "path": "res://assets/video/nebula.ogv"},
}
var spinners: Dictionary = {}
var _status: Label
var _roll_button: Button
var _physics: CheckBox
var _audio: CheckBox
var _transparent: CheckBox
var _background_music: CheckBox
var _back_button: Button
var dice_color: ColorPickerButton
var markings_color: ColorPickerButton
var tray_color: ColorPickerButton
var music_volume: HSlider
var music_track: OptionButton
var background_video: OptionButton

func _ready() -> void:
	var panel := PanelContainer.new()
	panel.offset_left = 20
	panel.offset_top = 20
	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(root)

	var header := HBoxContainer.new()
	var toggle := Button.new()
	toggle.text = "Hide Dice Roller"
	toggle.toggle_mode = true
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.pressed.connect(func() -> void:
		panel.visible = false
		_show_panel_button(panel, toggle)
	)
	header.add_child(toggle)

	var exit := Button.new()
	exit.icon = load("res://assets/icons/exit_door.svg")
	exit.expand_icon = true
	exit.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exit.custom_minimum_size = Vector2(36, 36)
	exit.tooltip_text = "Exit"
	exit.focus_mode = Control.FOCUS_ALL
	exit.pressed.connect(func() -> void: exit_requested.emit())
	header.add_child(exit)
	root.add_child(header)

	var title := Label.new()
	title.text = "Dice Roller"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	root.add_child(title)

	for die_type in DIE_TYPES:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "%s (%s)" % [die_type, DIE_SHAPES[die_type]]
		label.custom_minimum_size.x = 195
		label.custom_maximum_size.x = 195
		label.add_theme_font_size_override("font_size", 12)
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(label)
		var spinner_spacer := Control.new()
		spinner_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spinner_spacer)
		var spinner := SpinBox.new()
		spinner.min_value = 0
		spinner.max_value = 10
		spinner.value = 1 if die_type == "d6" else 0
		spinner.custom_minimum_size.x = 76
		spinner.custom_maximum_size.x = 76
		spinner.size_flags_horizontal = Control.SIZE_SHRINK_END
		spinner.value_changed.connect(_on_selection_changed)
		spinners[die_type] = spinner
		row.add_child(spinner)
		root.add_child(row)

	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 0)
	_physics = CheckBox.new()
	_physics.text = "Physics"
	_physics.button_pressed = true
	toggles.add_child(_physics)

	_audio = CheckBox.new()
	_audio.text = "Sound"
	_audio.button_pressed = true
	toggles.add_child(_audio)

	_transparent = CheckBox.new()
	_transparent.text = "Transparent"
	_transparent.toggled.connect(_set_tray_transparency)
	toggles.add_child(_transparent)

	_background_music = CheckBox.new()
	_background_music.text = "BG Music"
	_background_music.button_pressed = true
	_background_music.toggled.connect(_set_background_music_enabled)

	var reset_spacer := Control.new()
	reset_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggles.add_child(reset_spacer)

	var reset := Button.new()
	reset.icon = load("res://assets/icons/reset_refresh.svg")
	reset.expand_icon = true
	reset.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reset.custom_minimum_size = Vector2(40, 40)
	reset.tooltip_text = "Reset"
	reset.focus_mode = Control.FOCUS_ALL
	reset.pressed.connect(_reset_counts)
	toggles.add_child(reset)
	root.add_child(toggles)

	var music_row := HBoxContainer.new()
	music_row.custom_minimum_size.y = 36
	_background_music.custom_minimum_size.x = 110
	_background_music.size_flags_vertical = Control.SIZE_EXPAND_FILL
	music_row.add_child(_background_music)
	music_volume = HSlider.new()
	music_volume.min_value = 0.0
	music_volume.max_value = 100.0
	music_volume.step = 1.0
	music_volume.value = DEFAULT_MUSIC_VOLUME * 100.0
	music_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	music_volume.value_changed.connect(_set_music_volume)
	music_row.add_child(music_volume)
	root.add_child(music_row)

	var track_row := HBoxContainer.new()
	var track_label := Label.new()
	track_label.text = "Music"
	track_label.custom_minimum_size.x = 110
	track_row.add_child(track_label)
	music_track = OptionButton.new()
	music_track.fit_to_longest_item = false
	music_track.clip_text = true
	music_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_track.tooltip_text = "Choose background music"
	for id: String in AUDIO_MANAGER.MUSIC_TRACKS:
		music_track.add_item(AUDIO_MANAGER.MUSIC_TRACKS[id]["label"])
		music_track.set_item_metadata(music_track.item_count - 1, id)
	music_track.item_selected.connect(_on_music_track_selected)
	track_row.add_child(music_track)
	root.add_child(track_row)

	var color_title := Label.new()
	color_title.text = "Colors"
	color_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(color_title)

	dice_color = _add_color_picker(root, "Dice", DEFAULT_DICE_COLOR)
	markings_color = _add_color_picker(root, "Pips / Font", DEFAULT_MARKINGS_COLOR)
	dice_color.color_changed.connect(_emit_dice_colors)
	markings_color.color_changed.connect(_emit_dice_colors)
	tray_color = _add_color_picker(root, "Tray", DEFAULT_TRAY_COLOR)
	tray_color.color_changed.connect(tray_color_changed.emit)

	var background_row := HBoxContainer.new()
	var background_label := Label.new()
	background_label.text = "BG Video"
	background_label.custom_minimum_size.x = 110
	background_row.add_child(background_label)
	background_video = OptionButton.new()
	background_video.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id: String in BACKGROUND_VIDEOS:
		background_video.add_item(BACKGROUND_VIDEOS[id]["label"])
		background_video.set_item_metadata(background_video.item_count - 1, id)
	background_video.item_selected.connect(_on_background_video_selected)
	background_row.add_child(background_video)
	root.add_child(background_row)

	var zoom := HBoxContainer.new()
	zoom.alignment = BoxContainer.ALIGNMENT_CENTER
	var zoom_out := Button.new()
	zoom_out.text = ""
	zoom_out.icon = load("res://assets/icons/zoom_out.svg")
	zoom_out.expand_icon = true
	zoom_out.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_out.custom_minimum_size = Vector2(44, 40)
	zoom_out.focus_mode = Control.FOCUS_ALL
	zoom_out.tooltip_text = "Zoom out (mouse wheel down or pinch inward)"
	zoom_out.pressed.connect(func() -> void: zoom_requested.emit(-1.0))
	zoom.add_child(zoom_out)

	var zoom_label := Label.new()
	zoom_label.text = "Camera"
	zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zoom.add_child(zoom_label)

	var zoom_in := Button.new()
	zoom_in.text = ""
	zoom_in.icon = load("res://assets/icons/zoom_in.svg")
	zoom_in.expand_icon = true
	zoom_in.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_in.custom_minimum_size = Vector2(44, 40)
	zoom_in.focus_mode = Control.FOCUS_ALL
	zoom_in.tooltip_text = "Zoom in (mouse wheel up or pinch outward)"
	zoom_in.pressed.connect(func() -> void: zoom_requested.emit(1.0))
	zoom.add_child(zoom_in)
	root.add_child(zoom)

	var actions := HBoxContainer.new()
	_roll_button = Button.new()
	_roll_button.text = "Roll Dice"
	_roll_button.icon = load("res://assets/icons/roll_dice.svg")
	_roll_button.expand_icon = true
	_roll_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_roll_button.custom_minimum_size = Vector2(130, 40)
	_roll_button.add_theme_constant_override("icon_max_width", 32)
	_roll_button.pressed.connect(_request_roll)
	actions.add_child(_roll_button)

	root.add_child(actions)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text = "Choose dice and roll."
	_status.custom_minimum_size = Vector2(240, 80)
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", Color(1.0, 0.88, 0.15))
	root.add_child(_status)

	_back_button = Button.new()
	_back_button.text = "Back"
	_back_button.icon = load("res://assets/icons/back.svg")
	_back_button.expand_icon = true
	_back_button.add_theme_constant_override("icon_max_width", 24)
	_back_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_back_button.offset_left = -100
	_back_button.offset_top = 20
	_back_button.offset_right = -20
	_back_button.offset_bottom = 60
	_back_button.tooltip_text = "Back to the empty tray"
	_back_button.pressed.connect(func() -> void: back_requested.emit())
	_back_button.hide()
	add_child(_back_button)

	_resize_menu_panel(panel)
	get_viewport().size_changed.connect(func() -> void: _resize_menu_panel(panel))
	_load_preferences()
	_on_selection_changed(0.0)

func set_result(dice: Array[Die]) -> void:
	var summaries := {}
	var rolls := {}
	var grand_total := 0
	for die: Die in dice:
		summaries[die.die_type] = summaries.get(die.die_type, 0) + die.result
		if not rolls.has(die.die_type):
			rolls[die.die_type] = []
		rolls[die.die_type].append(die.result)
		grand_total += die.result
	var lines: Array[String] = []
	for die_type in DIE_TYPES:
		if summaries.has(die_type):
			var displayed_rolls: Array[String] = []
			for value in rolls[die_type]:
				displayed_rolls.append(DieMeshFactory.display_value(die_type, value))
			lines.append("%s: %s = %d" % [die_type, " + ".join(displayed_rolls), summaries[die_type]])
	lines.append("Grand total: %d" % grand_total)
	_status.text = "\n".join(lines)
	_back_button.show()
	_resize_menu_panel(get_child(0) as Control)

func clear_result() -> void:
	_status.text = "Choose dice and roll."
	_back_button.hide()
	_resize_menu_panel(get_child(0) as Control)

func counts() -> Dictionary:
	var result := {}
	for die_type in DIE_TYPES:
		result[die_type] = int(spinners[die_type].value)
	return result

func _on_selection_changed(_value: float) -> void:
	var total := 0
	for spinner: SpinBox in spinners.values():
		total += int(spinner.value)
	_roll_button.disabled = total == 0

func _request_roll() -> void:
	var selected := counts()
	_save_counts(selected)
	roll_requested.emit(
		selected,
		_physics.button_pressed,
		_audio.button_pressed,
		dice_color.color,
		markings_color.color,
	)

func _reset_counts() -> void:
	for spinner: SpinBox in spinners.values():
		spinner.value = 0
	dice_color.color = DEFAULT_DICE_COLOR
	markings_color.color = DEFAULT_MARKINGS_COLOR
	tray_color.color = DEFAULT_TRAY_COLOR
	_emit_dice_colors(DEFAULT_DICE_COLOR)
	tray_color_changed.emit(tray_color.color)
	_save_colors(DEFAULT_DICE_COLOR)

func _emit_dice_colors(_color: Color) -> void:
	dice_colors_changed.emit(dice_color.color, markings_color.color)

func _set_tray_transparency(transparent: bool) -> void:
	tray_transparency_changed.emit(transparent)
	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Could not load preferences from %s: %s" % [SAVE_PATH, error_string(error)])
		return
	config.set_value("appearance", "tray_transparent", transparent)
	error = config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save tray transparency to %s: %s" % [SAVE_PATH, error_string(error)])

func _on_background_video_selected(index: int) -> void:
	var id: String = background_video.get_item_metadata(index)
	background_video_changed.emit(id)
	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Could not load preferences from %s: %s" % [SAVE_PATH, error_string(error)])
		return
	config.set_value("appearance", "background_video", id)
	error = config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save background video to %s: %s" % [SAVE_PATH, error_string(error)])

func _set_music_volume(value: float) -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager:
		audio_manager.set_music_volume(value / 100.0)
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("audio", "music_volume", value / 100.0)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save music volume to %s: %s" % [SAVE_PATH, error_string(error)])

func _on_music_track_selected(index: int) -> void:
	var id: String = music_track.get_item_metadata(index)
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager and not audio_manager.set_music_track(id):
		music_track.select(0)
		id = "none"
	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Could not load preferences from %s: %s" % [SAVE_PATH, error_string(error)])
		return
	config.set_value("audio", "music_track", id)
	error = config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save music selection to %s: %s" % [SAVE_PATH, error_string(error)])

func _set_background_music_enabled(enabled: bool) -> void:
	music_volume.editable = enabled
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager:
		audio_manager.set_music_enabled(enabled)
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("audio", "music_enabled", enabled)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save music setting to %s: %s" % [SAVE_PATH, error_string(error)])

func _resize_menu_panel(panel: Control) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_width := minf(340.0, maxf(1.0, viewport_size.x - 40.0))
	var reserve_back_space := _back_button.visible \
		and viewport_size.x < panel.offset_left + panel_width + 100.0
	panel.offset_top = 70.0 if reserve_back_space else 20.0
	var panel_size := Vector2(
		panel_width,
		maxf(1.0, viewport_size.y - panel.offset_top - 20.0),
	)
	panel.custom_minimum_size = panel_size
	panel.custom_maximum_size = panel_size
	panel.size = panel_size

func _save_counts(selected: Dictionary) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for die_type in DIE_TYPES:
		config.set_value("dice_counts", die_type, selected[die_type])
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save dice counts to %s: %s" % [SAVE_PATH, error_string(error)])

func _save_colors(_unused: Color) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("appearance", "dice_color", dice_color.color)
	config.set_value("appearance", "markings_color", markings_color.color)
	config.set_value("appearance", "tray_color", tray_color.color)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save dice colors to %s: %s" % [SAVE_PATH, error_string(error)])

func _load_preferences() -> void:
	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)
	if error == ERR_FILE_NOT_FOUND:
		return
	if error != OK:
		push_error("Could not load dice counts from %s: %s" % [SAVE_PATH, error_string(error)])
		return
	for die_type in DIE_TYPES:
		spinners[die_type].value = clampi(
			int(config.get_value("dice_counts", die_type, spinners[die_type].value)),
			0,
			10,
		)
	var saved_dice_color: Variant = config.get_value(
		"appearance", "dice_color", DEFAULT_DICE_COLOR
	)
	var saved_markings_color: Variant = config.get_value(
		"appearance", "markings_color", DEFAULT_MARKINGS_COLOR
	)
	var saved_tray_color: Variant = config.get_value(
		"appearance", "tray_color", DEFAULT_TRAY_COLOR
	)
	if saved_dice_color is Color:
		dice_color.color = saved_dice_color
	if saved_markings_color is Color:
		markings_color.color = saved_markings_color
	if saved_tray_color is Color:
		tray_color.color = saved_tray_color
	_transparent.set_pressed_no_signal(bool(config.get_value("appearance", "tray_transparent", false)))
	var saved_background: Variant = config.get_value("appearance", "background_video", "none")
	var background_found := false
	for index in range(background_video.item_count):
		if background_video.get_item_metadata(index) == saved_background:
			background_video.select(index)
			background_found = true
			break
	if not background_found:
		push_warning("Unknown background video preference: %s" % str(saved_background))
	var saved_track := str(config.get_value("audio", "music_track", "none"))
	var audio_manager := get_node_or_null("/root/AudioManager")
	var track_found := false
	for index in range(music_track.item_count):
		if music_track.get_item_metadata(index) == saved_track:
			if not audio_manager or audio_manager.set_music_track(saved_track):
				music_track.select(index)
			track_found = true
			break
	if not track_found:
		push_warning("Unknown background music preference: %s" % saved_track)
		if audio_manager:
			audio_manager.set_music_track("none")
	music_volume.value = clampf(
		float(config.get_value("audio", "music_volume", DEFAULT_MUSIC_VOLUME)),
		0.0,
		1.0,
	) * 100.0
	_set_music_volume(music_volume.value)
	_background_music.button_pressed = bool(config.get_value("audio", "music_enabled", true))
	_set_background_music_enabled(_background_music.button_pressed)

func _add_color_picker(parent: Control, label_text: String, default: Color) -> ColorPickerButton:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 110
	row.add_child(label)
	var picker := ColorPickerButton.new()
	picker.color = default
	picker.edit_alpha = false
	picker.custom_minimum_size = Vector2(100, 28)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.color_changed.connect(_save_colors)
	row.add_child(picker)
	parent.add_child(row)
	return picker

func _show_panel_button(panel: Control, toggle: Button) -> void:
	var reveal := Button.new()
	reveal.text = "Show Dice Roller"
	reveal.position = Vector2(20, 20)
	add_child(reveal)
	reveal.pressed.connect(func() -> void:
		panel.visible = true
		toggle.button_pressed = false
		reveal.queue_free()
	)
