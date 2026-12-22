extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var main := MAIN_SCENE.instantiate()
	root.add_child(main)
	if main.get_node_or_null("DiceTower/Tray") == null:
		_fail(main, "Startup scene did not create the dice tray.")
		return
	if root.get_camera_3d() == null:
		_fail(main, "Startup scene did not create a current camera.")
		return
	if main._ui == null or main._ui.spinners.size() != 7:
		_fail(main, "Startup scene did not create the dice selection controls.")
		return
	var menu_panel := main._ui.get_child(0) as Control
	if menu_panel == null or menu_panel.size.x <= 0.0 or menu_panel.size.y <= 0.0:
		_fail(main, "Startup scene collapsed the dice selection panel.")
		return
	var expected_spinner_width: float = main._ui.spinners["d10"].custom_minimum_size.x
	for spinner: SpinBox in main._ui.spinners.values():
		if not is_equal_approx(spinner.custom_minimum_size.x, expected_spinner_width):
			_fail(main, "Dice quantity controls do not use the same width.")
			return
	var initial_fov: float = main._camera.fov
	main._zoom_camera(1.0)
	if not main._camera.fov < initial_fov:
		_fail(main, "Camera did not zoom in from the roll view.")
		return
	main._zoom_camera(-100.0)
	if not is_equal_approx(main._camera.fov, main.MAX_ROLL_FOV):
		_fail(main, "Roll-view zoom did not respect its limit.")
		return
	main._camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	main._camera.size = 20.0
	main._zoom_camera(1.0)
	if not main._camera.size < 20.0:
		_fail(main, "Camera did not zoom in from the result view.")
		return
	main._restore_roll_view()
	main._auto_zoom_active = true
	main._update_auto_zoom(1.0)
	if not main._camera.fov < main.MAX_ROLL_FOV:
		_fail(main, "Camera did not automatically zoom during the roll.")
		return
	main._zoom_camera(-1.0)
	if main._auto_zoom_active:
		_fail(main, "Manual zoom did not take control from automatic zoom.")
		return
	main._restore_roll_view()
	var tray_mesh := main.get_node("DiceTower/Tray").get_child(0) as MeshInstance3D
	var tray_material := tray_mesh.material_override as StandardMaterial3D
	var lip_mesh := main.get_node("DiceTower/BackLip").get_child(0) as MeshInstance3D
	var lip_material := lip_mesh.material_override as StandardMaterial3D
	var selected_tray_color := Color(0.6, 0.2, 0.7)
	main._ui.tray_color.color = selected_tray_color
	main._ui.tray_color.color_changed.emit(selected_tray_color)
	if not tray_material.albedo_color.is_equal_approx(selected_tray_color):
		_fail(main, "Changing the tray color did not update the tray.")
		return
	for lip_name in ["BackLip", "LeftLip", "RightLip", "FrontLip"]:
		var rim_mesh := main.get_node("DiceTower/" + lip_name).get_child(0) as MeshInstance3D
		var rim_material := rim_mesh.material_override as StandardMaterial3D
		if rim_material.albedo_color.r <= 0.3 or rim_material.albedo_color.b <= 0.4 \
				or rim_material.albedo_color.g >= 0.2:
			_fail(main, "Changing the tray color did not update the tray rim.")
			return
	var saved_tray_preferences := ConfigFile.new()
	if saved_tray_preferences.load(main._ui.SAVE_PATH) != OK or not (
		saved_tray_preferences.get_value("appearance", "tray_color", Color.TRANSPARENT) as Color
	).is_equal_approx(selected_tray_color):
		_fail(main, "The selected tray color was not persisted.")
		return
	var restarted := MAIN_SCENE.instantiate()
	root.add_child(restarted)
	var reloaded_mesh := restarted.get_node("DiceTower/Tray").get_child(0) as MeshInstance3D
	var reloaded_material := reloaded_mesh.material_override as StandardMaterial3D
	if not restarted._ui.tray_color.color.is_equal_approx(selected_tray_color) \
			or not reloaded_material.albedo_color.is_equal_approx(selected_tray_color):
		restarted.free()
		_fail(main, "The saved tray color was not restored on startup.")
		return
	restarted.free()
	main._camera.make_current()
	saved_tray_preferences.erase_section_key("appearance", "tray_color")
	if saved_tray_preferences.save(main._ui.SAVE_PATH) != OK:
		_fail(main, "Could not prepare legacy preferences.")
		return
	var legacy := MAIN_SCENE.instantiate()
	root.add_child(legacy)
	var legacy_mesh := legacy.get_node("DiceTower/Tray").get_child(0) as MeshInstance3D
	var legacy_material := legacy_mesh.material_override as StandardMaterial3D
	if not legacy._ui.tray_color.color.is_equal_approx(main._ui.DEFAULT_TRAY_COLOR) \
			or not legacy_material.albedo_color.is_equal_approx(main._ui.DEFAULT_TRAY_COLOR):
		legacy.free()
		_fail(main, "Older preferences did not fall back to the default tray color.")
		return
	legacy.free()
	main._camera.make_current()
	main._ui._save_colors(selected_tray_color)
	main._roll({"d6": 1}, false, false)
	main._finish_roll()
	if main._camera.projection != Camera3D.PROJECTION_ORTHOGONAL \
			or not tray_material.albedo_color.is_equal_approx(selected_tray_color):
		_fail(main, "The results view did not retain the selected tray color.")
		return
	var results_tray_color := Color(0.2, 0.4, 0.8)
	main._ui.tray_color.color = results_tray_color
	main._ui.tray_color.color_changed.emit(results_tray_color)
	if not tray_material.albedo_color.is_equal_approx(results_tray_color):
		_fail(main, "Changing the tray color did not update the results view.")
		return
	main._clear_dice()
	main._restore_roll_view()
	main._ui.dice_color.color = Color.BLUE
	main._ui.markings_color.color = Color.WHITE
	main._ui._reset_counts()
	if main._ui.dice_color.color != main._ui.DEFAULT_DICE_COLOR:
		_fail(main, "Reset did not restore the default die color.")
		return
	if main._ui.markings_color.color != main._ui.DEFAULT_MARKINGS_COLOR:
		_fail(main, "Reset did not restore the default markings color.")
		return
	if not main._ui.tray_color.color.is_equal_approx(main._ui.DEFAULT_TRAY_COLOR) \
			or not tray_material.albedo_color.is_equal_approx(main._ui.DEFAULT_TRAY_COLOR) \
			or not lip_material.albedo_color.is_equal_approx(main.TowerBuilderScript.DEFAULT_LIP_COLOR):
		_fail(main, "Reset did not restore the default tray colors.")
		return
	saved_tray_preferences.load(main._ui.SAVE_PATH)
	if not (saved_tray_preferences.get_value("appearance", "tray_color", Color.TRANSPARENT) as Color).is_equal_approx(
			main._ui.DEFAULT_TRAY_COLOR):
		_fail(main, "Reset did not persist the default tray color.")
		return
	var original_music_volume: float = main._ui.music_volume.value
	main._ui._set_music_volume(27.0)
	var saved_preferences := ConfigFile.new()
	if saved_preferences.load(main._ui.SAVE_PATH) != OK:
		_fail(main, "Could not reload saved music volume.")
		return
	if not is_equal_approx(float(saved_preferences.get_value("audio", "music_volume", -1.0)), 0.27):
		_fail(main, "Music volume was not persisted.")
		return
	main._ui._set_music_volume(original_music_volume)
	main._ui._set_background_music_enabled(false)
	if main._ui.music_volume.editable:
		_fail(main, "Background music slider remained enabled while music was disabled.")
		return
	saved_preferences.load(main._ui.SAVE_PATH)
	if bool(saved_preferences.get_value("audio", "music_enabled", true)):
		_fail(main, "Background music setting was not persisted.")
		return
	main._ui._set_background_music_enabled(true)
	main._roll(
		{"d6": main.DROP_BATCH_SIZE + 1},
		true,
		false,
		main._ui.DEFAULT_DICE_COLOR,
		main._ui.DEFAULT_MARKINGS_COLOR,
	)
	if main._pending_drops.size() != 1:
		_fail(main, "Roll did not hold dice for staggered drops.")
		return
	main._release_drop_batch()
	if not main._pending_drops.is_empty():
		_fail(main, "Staggered drop did not release the pending dice.")
		return
	if main._roll_duration(5, true) <= main.ROLL_DURATION:
		_fail(main, "Large rolls did not receive extra settling time.")
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var background := image.get_pixel(0, 0)
		var distinct_pixels := 0
		for y in range(0, image.get_height(), 20):
			for x in range(0, image.get_width(), 20):
				if not image.get_pixel(x, y).is_equal_approx(background):
					distinct_pixels += 1
		if distinct_pixels < 20:
			_fail(main, "Startup scene rendered an empty window.")
			return
	main.free()
	var audio_manager := root.get_node_or_null("AudioManager")
	if audio_manager:
		audio_manager._music.stop()
		audio_manager._music.stream = null
		await create_timer(0.25).timeout
	print("Startup scene checks passed.")
	quit()

func _fail(main: Node, message: String) -> void:
	printerr(message)
	main.free()
	quit(1)
