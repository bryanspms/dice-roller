extends CanvasLayer

signal roll_requested(counts: Dictionary, physics_enabled: bool, audio_enabled: bool)
signal reroll_requested
signal exit_requested

const DIE_TYPES := ["d4", "d6", "d8", "d10", "d12", "d20", "d100"]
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

	_physics = CheckBox.new()
	_physics.text = "Physics"
	_physics.button_pressed = true
	root.add_child(_physics)

	_audio = CheckBox.new()
	_audio.text = "Sound"
	_audio.button_pressed = true
	root.add_child(_audio)

	_roll_button = Button.new()
	_roll_button.text = "Roll Dice"
	_roll_button.pressed.connect(_request_roll)
	root.add_child(_roll_button)

	var actions := HBoxContainer.new()
	var reroll := Button.new()
	reroll.text = "Roll Again"
	reroll.pressed.connect(func() -> void: reroll_requested.emit())
	actions.add_child(reroll)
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
	_on_selection_changed(0.0)

func set_result(dice: Array[Die]) -> void:
	var summaries := {}
	var grand_total := 0
	for die: Die in dice:
		summaries[die.die_type] = summaries.get(die.die_type, 0) + die.result
		grand_total += die.result
	var lines: Array[String] = []
	for die_type in DIE_TYPES:
		if summaries.has(die_type):
			lines.append("%s: %d" % [die_type, summaries[die_type]])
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
	roll_requested.emit(counts(), _physics.button_pressed, _audio.button_pressed)
