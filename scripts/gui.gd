extends CanvasLayer

signal roll_requested(counts: Dictionary, physics_enabled: bool, audio_enabled: bool)
signal exit_requested

const DIE_TYPES := ["d4", "d6", "d8", "d10", "d12", "d20", "d100"]
const SAVE_PATH := "user://dice_counts.cfg"
var spinners: Dictionary = {}
var _status: Label
var _roll_button: Button
var _physics: CheckBox
var _audio: CheckBox

func _ready() -> void:
	var panel := PanelContainer.new()
	panel.offset_left = 20
	panel.offset_top = 20
	panel.custom_minimum_size = Vector2(280, 0)
	add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	panel.add_child(root)

	var toggle := Button.new()
	toggle.text = "Hide Dice Roller"
	toggle.toggle_mode = true
	toggle.pressed.connect(func() -> void:
		panel.visible = false
		_show_panel_button(panel, toggle)
	)
	root.add_child(toggle)

	var title := Label.new()
	title.text = "Dice Roller"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	root.add_child(title)

	for die_type in DIE_TYPES:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = die_type
		label.custom_minimum_size.x = 48
		row.add_child(label)
		var spinner := SpinBox.new()
		spinner.min_value = 0
		spinner.max_value = 10
		spinner.value = 1 if die_type == "d6" else 0
		spinner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spinner.value_changed.connect(_on_selection_changed)
		spinners[die_type] = spinner
		row.add_child(spinner)
		root.add_child(row)

	var toggles := HBoxContainer.new()
	_physics = CheckBox.new()
	_physics.text = "Physics"
	_physics.button_pressed = true
	toggles.add_child(_physics)

	_audio = CheckBox.new()
	_audio.text = "Sound"
	_audio.button_pressed = true
	toggles.add_child(_audio)
	root.add_child(toggles)

	var actions := HBoxContainer.new()
	_roll_button = Button.new()
	_roll_button.text = "Roll Dice"
	_roll_button.pressed.connect(_request_roll)
	actions.add_child(_roll_button)

	var reset := Button.new()
	reset.text = "Reset"
	reset.pressed.connect(_reset_counts)
	actions.add_child(reset)

	var exit := Button.new()
	exit.text = "Exit"
	exit.pressed.connect(func() -> void: exit_requested.emit())
	actions.add_child(exit)
	root.add_child(actions)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text = "Choose dice and roll."
	_status.custom_minimum_size = Vector2(240, 80)
	root.add_child(_status)
	_load_counts()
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
	roll_requested.emit(selected, _physics.button_pressed, _audio.button_pressed)

func _reset_counts() -> void:
	for spinner: SpinBox in spinners.values():
		spinner.value = 0

func _save_counts(selected: Dictionary) -> void:
	var config := ConfigFile.new()
	for die_type in DIE_TYPES:
		config.set_value("dice_counts", die_type, selected[die_type])
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save dice counts to %s: %s" % [SAVE_PATH, error_string(error)])

func _load_counts() -> void:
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
