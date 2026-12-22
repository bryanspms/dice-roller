extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")
const SAVE_PATH := "user://dice_counts.cfg"

var _had_preferences := false
var _original_preferences := PackedByteArray()
var _main: Node

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	_had_preferences = FileAccess.file_exists(SAVE_PATH)
	if _had_preferences:
		_original_preferences = FileAccess.get_file_as_bytes(SAVE_PATH)
		var read_error := FileAccess.get_open_error()
		if read_error != OK:
			printerr("Could not back up preferences: ", error_string(read_error))
			quit(1)
			return
	var preferences := ConfigFile.new()
	if _had_preferences and preferences.load(SAVE_PATH) != OK:
		_fail("Could not load preferences for the test.")
		return
	if preferences.has_section_key("appearance", "background_video"):
		preferences.erase_section_key("appearance", "background_video")
	if preferences.save(SAVE_PATH) != OK:
		_fail("Could not prepare preferences for the test.")
		return

	_main = MAIN_SCENE.instantiate()
	root.add_child(_main)
	var selector: OptionButton = _main._ui.background_video
	if selector.item_count < 2 or selector.get_selected_metadata() != "none" \
			or _main._background_video.visible or _main._background_video.is_playing():
		_fail("The default background is not None.")
		return
	var row := selector.get_parent()
	if not row.get_child(0) is Label or row.get_child(0).text != "BG Video" \
			or row.get_index() + 1 >= row.get_parent().get_child_count():
		_fail("The background selector is not labeled.")
		return
	var next_row: Node = row.get_parent().get_child(row.get_index() + 1)
	if not next_row is HBoxContainer or next_row.get_child(1).text != "Camera":
		_fail("The background selector is not directly above the camera controls.")
		return

	var black_image: Image
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		black_image = root.get_texture().get_image()
		if black_image.get_pixel(black_image.get_width() - 10, 10).get_luminance() > 0.02:
			_fail("The None background is not black.")
			return

	var clouds_index := -1
	for index in range(selector.item_count):
		if selector.get_item_metadata(index) == "clouds":
			clouds_index = index
			break
	if clouds_index < 0 or selector.get_item_text(clouds_index) != "Clouds":
		_fail("The Clouds option is missing.")
		return
	selector.select(clouds_index)
	selector.item_selected.emit(clouds_index)
	if not _main._background_video.visible or not _main._background_video.is_playing():
		_fail("Selecting Clouds did not start the background animation.")
		return
	if preferences.load(SAVE_PATH) != OK \
			or preferences.get_value("appearance", "background_video") != "clouds":
		_fail("The selected background was not saved.")
		return
	await create_timer(1.0).timeout
	if _main._background_video.stream_position <= 0.1:
		_fail("The cloud video did not advance.")
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var clouds_image := root.get_texture().get_image()
		if clouds_image.get_pixel(clouds_image.get_width() - 10, 10).get_luminance() < 0.05:
			_fail("The cloud video did not render behind the scene.")
			return
		var changed := 0
		var unchanged := 0
		for y in range(0, clouds_image.get_height(), 20):
			for x in range(0, clouds_image.get_width(), 20):
				if clouds_image.get_pixel(x, y).is_equal_approx(black_image.get_pixel(x, y)):
					unchanged += 1
				else:
					changed += 1
		if changed < 50 or unchanged < 50:
			_fail("The background did not render behind the tray and menu.")
			return
		await create_timer(0.75).timeout
		await RenderingServer.frame_post_draw
		var later_image := root.get_texture().get_image()
		var moving_pixels := 0
		for y in range(10, clouds_image.get_height() / 4, 12):
			for x in range(clouds_image.get_width() / 2, clouds_image.get_width(), 12):
				if not later_image.get_pixel(x, y).is_equal_approx(clouds_image.get_pixel(x, y)):
					moving_pixels += 1
		if moving_pixels < 10:
			_fail("The rendered cloud background did not animate.")
			return

	_main.free()
	_main = MAIN_SCENE.instantiate()
	root.add_child(_main)
	selector = _main._ui.background_video
	if selector.get_selected_metadata() != "clouds" or not _main._background_video.is_playing():
		_fail("The selected background was not restored on startup.")
		return
	_main._roll({"d6": 1}, false, false)
	_main._finish_roll()
	_main._ui._reset_counts()
	if selector.get_selected_metadata() != "clouds" or not _main._background_video.is_playing():
		_fail("Rolling or resetting changed the selected background.")
		return
	await create_timer(12.5).timeout
	if not _main._background_video.is_playing() \
			or _main._background_video.stream_position >= 12.0:
		_fail("The cloud video did not restart after finishing.")
		return
	_main._restore_roll_view()

	var star_field_index := -1
	for index in range(selector.item_count):
		if selector.get_item_metadata(index) == "star_field":
			star_field_index = index
			break
	if star_field_index < 0 or selector.get_item_text(star_field_index) != "Star field":
		_fail("The Star field option is missing.")
		return
	selector.select(star_field_index)
	selector.item_selected.emit(star_field_index)
	if not _main._background_video.visible or not _main._background_video.is_playing() \
			or not _main._background_video.stream.resource_path.ends_with("/star-field.ogv"):
		_fail("Selecting Star field did not start its animation.")
		return
	if preferences.load(SAVE_PATH) != OK \
			or preferences.get_value("appearance", "background_video") != "star_field":
		_fail("The star field selection was not saved.")
		return
	await create_timer(0.75).timeout
	if _main._background_video.stream_position <= 0.1:
		_fail("The star field video did not advance.")
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var stars_image := root.get_texture().get_image()
		await create_timer(0.75).timeout
		await RenderingServer.frame_post_draw
		var later_stars_image := root.get_texture().get_image()
		var moving_stars := 0
		for y in range(10, stars_image.get_height() / 4, 3):
			for x in range(stars_image.get_width() / 2, stars_image.get_width(), 3):
				if not later_stars_image.get_pixel(x, y).is_equal_approx(stars_image.get_pixel(x, y)):
					moving_stars += 1
		if moving_stars < 30:
			_fail("The rendered star field did not animate.")
			return
	_main.free()
	_main = MAIN_SCENE.instantiate()
	root.add_child(_main)
	selector = _main._ui.background_video
	if selector.get_selected_metadata() != "star_field" or not _main._background_video.is_playing() \
			or not _main._background_video.stream.resource_path.ends_with("/star-field.ogv"):
		_fail("The star field selection was not restored on startup.")
		return
	await create_timer(12.5).timeout
	if not _main._background_video.is_playing() \
			or _main._background_video.stream_position >= 12.0:
		_fail("The star field video did not restart after finishing.")
		return

	var mountain_index := -1
	for index in range(selector.item_count):
		if selector.get_item_metadata(index) == "mountain_flight":
			mountain_index = index
			break
	if mountain_index < 0 or selector.get_item_text(mountain_index) != "Mountain flight":
		_fail("The Mountain flight option is missing.")
		return
	selector.select(mountain_index)
	selector.item_selected.emit(mountain_index)
	if not _main._background_video.visible or not _main._background_video.is_playing() \
			or not _main._background_video.stream.resource_path.ends_with("/mountain-flight.ogv"):
		_fail("Selecting Mountain flight did not start its animation.")
		return
	if preferences.load(SAVE_PATH) != OK \
			or preferences.get_value("appearance", "background_video") != "mountain_flight":
		_fail("The mountain flight selection was not saved.")
		return
	await create_timer(0.75).timeout
	if _main._background_video.stream_position <= 0.1:
		_fail("The mountain flight video did not advance.")
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var mountain_image := root.get_texture().get_image()
		await create_timer(0.75).timeout
		await RenderingServer.frame_post_draw
		var later_mountain_image := root.get_texture().get_image()
		var moving_mountains := 0
		for y in range(10, mountain_image.get_height() / 4, 6):
			for x in range(mountain_image.get_width() / 2, mountain_image.get_width(), 6):
				if not later_mountain_image.get_pixel(x, y).is_equal_approx(mountain_image.get_pixel(x, y)):
					moving_mountains += 1
		if moving_mountains < 30:
			_fail("The rendered mountain flight did not animate.")
			return
	_main.free()
	_main = MAIN_SCENE.instantiate()
	root.add_child(_main)
	selector = _main._ui.background_video
	if selector.get_selected_metadata() != "mountain_flight" or not _main._background_video.is_playing() \
			or not _main._background_video.stream.resource_path.ends_with("/mountain-flight.ogv"):
		_fail("The mountain flight selection was not restored on startup.")
		return
	await create_timer(12.5).timeout
	if not _main._background_video.is_playing() \
			or _main._background_video.stream_position >= 12.0:
		_fail("The mountain flight video did not restart after finishing.")
		return

	var ocean_index := -1
	for index in range(selector.item_count):
		if selector.get_item_metadata(index) == "ocean_shore":
			ocean_index = index
			break
	if ocean_index < 0 or selector.get_item_text(ocean_index) != "Ocean shore":
		_fail("The Ocean shore option is missing.")
		return
	selector.select(ocean_index)
	selector.item_selected.emit(ocean_index)
	if not _main._background_video.visible or not _main._background_video.is_playing() \
			or not _main._background_video.stream.resource_path.ends_with("/ocean-shore.ogv"):
		_fail("Selecting Ocean shore did not start its animation.")
		return
	if preferences.load(SAVE_PATH) != OK \
			or preferences.get_value("appearance", "background_video") != "ocean_shore":
		_fail("The ocean shore selection was not saved.")
		return
	await create_timer(0.75).timeout
	if _main._background_video.stream_position <= 0.1:
		_fail("The ocean shore video did not advance.")
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var ocean_image := root.get_texture().get_image()
		await create_timer(0.75).timeout
		await RenderingServer.frame_post_draw
		var later_ocean_image := root.get_texture().get_image()
		var moving_ocean := 0
		for y in range(10, ocean_image.get_height() / 4, 6):
			for x in range(ocean_image.get_width() / 2, ocean_image.get_width(), 6):
				if not later_ocean_image.get_pixel(x, y).is_equal_approx(ocean_image.get_pixel(x, y)):
					moving_ocean += 1
		if moving_ocean < 30:
			_fail("The rendered ocean shore did not animate.")
			return
	_main.free()
	_main = MAIN_SCENE.instantiate()
	root.add_child(_main)
	selector = _main._ui.background_video
	if selector.get_selected_metadata() != "ocean_shore" or not _main._background_video.is_playing() \
			or not _main._background_video.stream.resource_path.ends_with("/ocean-shore.ogv"):
		_fail("The ocean shore selection was not restored on startup.")
		return
	await create_timer(18.5).timeout
	if not _main._background_video.is_playing() \
			or _main._background_video.stream_position >= 18.0:
		_fail("The ocean shore video did not restart after finishing.")
		return

	var nebula_index := -1
	for index in range(selector.item_count):
		if selector.get_item_metadata(index) == "nebula":
			nebula_index = index
			break
	if nebula_index < 0 or selector.get_item_text(nebula_index) != "Nebula":
		_fail("The Nebula option is missing.")
		return
	selector.select(nebula_index)
	selector.item_selected.emit(nebula_index)
	if not _main._background_video.visible or not _main._background_video.is_playing() \
			or not _main._background_video.stream.resource_path.ends_with("/nebula.ogv") \
			or not _main._background_credit.visible:
		_fail("Selecting Nebula did not start its credited animation.")
		return
	await process_frame
	var credit: Label = _main._background_credit.get_child(0)
	if credit.get_visible_line_count() != credit.get_line_count() \
			or (root.get_visible_rect().size.x >= 1000.0 \
			and (_main._background_credit.size.x > root.get_visible_rect().size.x * 0.4 \
			or _main._background_credit.size.y > 90.0)):
		_fail("The nebula credit is clipped or takes too much space.")
		return
	if _main._background_video.offset_top >= 0.0:
		_fail("The standalone video credit was not cropped behind the compact overlay.")
		return
	if preferences.load(SAVE_PATH) != OK \
			or preferences.get_value("appearance", "background_video") != "nebula":
		_fail("The nebula selection was not saved.")
		return
	await create_timer(0.75).timeout
	if _main._background_video.stream_position <= 0.1:
		_fail("The nebula video did not advance.")
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var nebula_image := root.get_texture().get_image()
		await create_timer(0.75).timeout
		await RenderingServer.frame_post_draw
		var later_nebula_image := root.get_texture().get_image()
		var moving_nebula := 0
		for y in range(150, nebula_image.get_height() / 2, 6):
			for x in range(nebula_image.get_width() / 2, nebula_image.get_width(), 6):
				if not later_nebula_image.get_pixel(x, y).is_equal_approx(nebula_image.get_pixel(x, y)):
					moving_nebula += 1
		if moving_nebula < 30:
			_fail("The rendered nebula did not animate.")
			return
	_main.free()
	_main = MAIN_SCENE.instantiate()
	root.add_child(_main)
	selector = _main._ui.background_video
	if selector.get_selected_metadata() != "nebula" or not _main._background_video.is_playing() \
			or not _main._background_video.stream.resource_path.ends_with("/nebula.ogv") \
			or not _main._background_credit.visible:
		_fail("The credited nebula selection was not restored on startup.")
		return
	await create_timer(15.5).timeout
	if not _main._background_video.is_playing() \
			or _main._background_video.stream_position >= 15.0:
		_fail("The nebula video did not restart after finishing.")
		return
	_main._roll({"d6": 1}, false, false)
	_main._finish_timer.stop()
	_main._finish_roll()
	if _main._background_video.visible or _main._background_video.is_playing() \
			or _main._background_credit.visible or selector.get_selected_metadata() != "nebula":
		_fail("Results did not hide the nebula and its credit without changing the selection.")
		return
	selector.select(clouds_index)
	selector.item_selected.emit(clouds_index)
	if not _main._background_video.visible or not _main._background_video.is_playing() \
			or _main._background_credit.visible or _main._background_video.offset_top != 0.0:
		_fail("Selecting another background in results did not display it.")
		return
	selector.select(nebula_index)
	selector.item_selected.emit(nebula_index)
	if _main._background_video.visible or _main._background_video.is_playing() \
			or _main._background_credit.visible:
		_fail("Selecting Nebula in results did not keep it hidden.")
		return
	_main._ui._back_button.pressed.emit()
	if not _main._dice.is_empty() or not _main._background_video.visible \
			or not _main._background_video.is_playing() or not _main._background_credit.visible:
		_fail("Back did not restore the credited nebula and empty tray.")
		return
	_main._roll({"d6": 1}, false, false)
	_main._finish_timer.stop()
	_main._finish_roll()
	_main._roll({"d6": 1}, false, false)
	_main._finish_timer.stop()
	if not _main._background_video.visible or not _main._background_video.is_playing() \
			or not _main._background_credit.visible \
			or selector.get_selected_metadata() != "nebula":
		_fail("The credited nebula was not restored for the next roll.")
		return
	if preferences.load(SAVE_PATH) != OK \
			or preferences.get_value("appearance", "background_video") != "nebula":
		_fail("Showing results changed the saved background.")
		return
	selector.select(0)
	selector.item_selected.emit(0)
	if _main._background_video.visible or _main._background_video.is_playing() \
			or _main._background_credit.visible:
		_fail("Selecting None did not stop the background animation.")
		return
	if preferences.load(SAVE_PATH) != OK \
			or preferences.get_value("appearance", "background_video") != "none":
		_fail("The None selection was not saved.")
		return
	_main.free()
	_main = MAIN_SCENE.instantiate()
	root.add_child(_main)
	if _main._ui.background_video.get_selected_metadata() != "none" \
			or _main._background_video.visible or _main._background_video.is_playing():
		_fail("The None selection was not restored on startup.")
		return
	_cleanup()
	var audio_manager := root.get_node_or_null("AudioManager")
	if audio_manager:
		audio_manager._music.stop()
		audio_manager._music.stream = null
		await create_timer(0.25).timeout
	print("Background video checks passed.")
	quit()

func _fail(message: String) -> void:
	printerr(message)
	_cleanup()
	quit(1)

func _cleanup() -> void:
	if is_instance_valid(_main):
		_main.free()
	if _had_preferences:
		var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if file == null:
			push_error("Could not restore preferences: %s" % error_string(FileAccess.get_open_error()))
		else:
			file.store_buffer(_original_preferences)
	elif FileAccess.file_exists(SAVE_PATH):
		var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if error != OK:
			push_error("Could not remove test preferences: %s" % error_string(error))
