extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")
const UI_SCRIPT := preload("res://scripts/gui.gd")

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var main := MAIN_SCENE.instantiate()
	root.add_child(main)
	var original_ink: Color = main._ui.markings_color.color
	main._roll({"d6": 5, "d20": 1, "d100": 1}, true, false,
		main._ui.dice_color.color, original_ink)
	if main._dice.size() != 7 or main._pending_drops.is_empty():
		_fail(main, "The test roll did not create active and pending dice.")
		return

	var paint := Color(0.1, 0.6, 0.8)
	main._ui.dice_color.color = paint
	main._ui.dice_color.color_changed.emit(paint)
	for die: Die in main._dice:
		if not _has_colors(die, paint, original_ink):
			_fail(main, "Changing the die color did not update every active die.")
			return

	var ink := Color(0.9, 0.7, 0.2)
	main._ui.markings_color.color = ink
	main._ui.markings_color.color_changed.emit(ink)
	for die: Die in main._dice:
		if not _has_colors(die, paint, ink):
			_fail(main, "Changing the markings did not update every die face.")
			return
	var preferences := ConfigFile.new()
	if preferences.load(main._ui.SAVE_PATH) != OK \
			or not (preferences.get_value("appearance", "dice_color", Color.TRANSPARENT) as Color).is_equal_approx(paint) \
			or not (preferences.get_value("appearance", "markings_color", Color.TRANSPARENT) as Color).is_equal_approx(ink):
		_fail(main, "The changed dice colors were not persisted.")
		return
	var restored_ui := UI_SCRIPT.new()
	root.add_child(restored_ui)
	if not restored_ui.dice_color.color.is_equal_approx(paint) \
			or not restored_ui.markings_color.color.is_equal_approx(ink):
		restored_ui.free()
		_fail(main, "Saved dice colors were not restored in a new session.")
		return
	restored_ui.free()

	main._roll_active = false
	main._finish_timer.stop()
	main._finish_roll()
	var before_image: Image
	if DisplayServer.get_name() != "headless":
		main._ui.get_child(0).visible = false
		await RenderingServer.frame_post_draw
		before_image = root.get_texture().get_image()
	var snapshots := {}
	for die: Die in main._dice:
		snapshots[die.get_instance_id()] = [die.result, die.global_transform]
	paint = Color(0.8, 0.3, 0.5)
	ink = Color(0.2, 0.9, 0.4)
	main._ui.dice_color.color = paint
	main._ui.dice_color.color_changed.emit(paint)
	main._ui.markings_color.color = ink
	main._ui.markings_color.color_changed.emit(ink)
	for die: Die in main._dice:
		var before: Array = snapshots[die.get_instance_id()]
		if not _has_colors(die, paint, ink) or die.result != before[0] \
				or not die.global_transform.is_equal_approx(before[1]):
			_fail(main, "Changing colors in the results view altered or replaced a die.")
			return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var after_image := root.get_texture().get_image()
		var changed_pixels := 0
		for y in range(0, after_image.get_height(), 8):
			for x in range(0, after_image.get_width(), 8):
				if not after_image.get_pixel(x, y).is_equal_approx(before_image.get_pixel(x, y)):
					changed_pixels += 1
		if changed_pixels < 10:
			_fail(main, "The dice color changes were not visible in the rendered results.")
			return

	main._ui._reset_counts()
	for die: Die in main._dice:
		if not _has_colors(die, main._ui.DEFAULT_DICE_COLOR, main._ui.DEFAULT_MARKINGS_COLOR):
			_fail(main, "Reset did not immediately restore the visible dice colors.")
			return
	if preferences.load(main._ui.SAVE_PATH) != OK \
			or not (preferences.get_value("appearance", "dice_color", Color.TRANSPARENT) as Color).is_equal_approx(main._ui.DEFAULT_DICE_COLOR) \
			or not (preferences.get_value("appearance", "markings_color", Color.TRANSPARENT) as Color).is_equal_approx(main._ui.DEFAULT_MARKINGS_COLOR):
		_fail(main, "Reset did not persist the default dice colors.")
		return

	var audio_manager := root.get_node("AudioManager")
	main._roll({"d6": 1}, false, true, main._ui.DEFAULT_DICE_COLOR, main._ui.DEFAULT_MARKINGS_COLOR)
	if not main._dice.is_empty():
		_fail(main, "The test roll did not wait for the shake sound.")
		return
	main._ui.dice_color.color = paint
	main._ui.dice_color.color_changed.emit(paint)
	main._ui.markings_color.color = ink
	main._ui.markings_color.color_changed.emit(ink)
	audio_manager._shake.stop()
	audio_manager.shake_finished.emit()
	await process_frame
	if main._dice.size() != 1 or not _has_colors(main._dice[0], paint, ink):
		_fail(main, "A color change during the shake was not applied to the new dice.")
		return

	main.free()
	audio_manager._music.stop()
	audio_manager._music.stream = null
	await create_timer(0.25).timeout
	print("Live dice color checks passed.")
	quit()

func _has_colors(die: Die, paint: Color, ink: Color) -> bool:
	var body := die.get_child(0) as MeshInstance3D
	var body_material := body.material_override as StandardMaterial3D
	if not body_material.albedo_color.is_equal_approx(paint):
		return false
	var pip_count := 0
	var label_count := 0
	var ring_count := 0
	for child in die.get_children():
		if child == body or child == die._hover_callout:
			continue
		if child is MeshInstance3D:
			var material := child.material_override as StandardMaterial3D
			if not material.albedo_color.is_equal_approx(ink):
				return false
			if child.mesh is ImmediateMesh:
				ring_count += 1
			else:
				pip_count += 1
		elif child is Label3D:
			if not child.modulate.is_equal_approx(ink) \
					or not child.outline_modulate.is_equal_approx(ink.darkened(0.65)):
				return false
			label_count += 1
	if die.die_type == "d6":
		return pip_count > 0
	if die.die_type == "d100":
		return label_count == 100 and ring_count == 1
	return label_count > 0

func _fail(main: Node, message: String) -> void:
	printerr(message)
	main.free()
	quit(1)
