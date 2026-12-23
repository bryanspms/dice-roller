extends SceneTree

const GUI := preload("res://scripts/gui.gd")
const SAVE_PATH := "user://dice_counts.cfg"

var _had_preferences := false
var _original_preferences: PackedByteArray
var _gui: CanvasLayer

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	_had_preferences = FileAccess.file_exists(SAVE_PATH)
	if _had_preferences:
		_original_preferences = FileAccess.get_file_as_bytes(SAVE_PATH)
	var config := ConfigFile.new()
	config.set_value("audio", "music_enabled", true)
	config.set_value("audio", "music_volume", 0.35)
	if config.save(SAVE_PATH) != OK:
		_fail("Could not prepare music preferences.")
		return
	var audio := root.get_node("AudioManager")
	_gui = GUI.new()
	root.add_child(_gui)
	await process_frame
	var selector: OptionButton = _gui.music_track
	if selector.get_selected_metadata() != "none" or audio._music.stream != null:
		_fail("Missing music preference did not default to None.")
		return
	if selector.get_parent().get_index() != _gui.music_volume.get_parent().get_index() + 1:
		_fail("Music selector is not directly below the music controls.")
		return
	if selector.item_count != audio.MUSIC_TRACKS.size() or selector.item_count != 14:
		_fail("The music selector does not contain all supplied tracks.")
		return
	if DisplayServer.get_name() != "headless":
		selector.grab_focus()
		await process_frame
		var accept := InputEventAction.new()
		accept.action = "ui_accept"
		accept.pressed = true
		Input.parse_input_event(accept)
		await process_frame
		if not selector.get_popup().visible:
			_fail("The music selector could not be opened from the keyboard.")
			return
		var cancel := InputEventAction.new()
		cancel.action = "ui_cancel"
		cancel.pressed = true
		Input.parse_input_event(cancel)
		await process_frame
		if selector.get_popup().visible:
			_fail("The music selector could not be closed from the keyboard.")
			return
	for index in range(1, selector.item_count):
		var id: String = selector.get_item_metadata(index)
		if not audio.set_music_track(id) or audio._music.stream == null \
				or not audio._music.stream.loop:
			_fail("Track %s could not be loaded and looped." % id)
			return
		if audio._music.playing:
			_fail("Music started before the opening sequence finished.")
			return

	selector.select(1)
	selector.item_selected.emit(1)
	var first_id: String = selector.get_selected_metadata()
	if config.load(SAVE_PATH) != OK or config.get_value("audio", "music_track") != first_id:
		_fail("Music selection was not saved.")
		return
	audio.start_background_music()
	if DisplayServer.get_name() != "headless" and not audio._music.playing:
		_fail("Selected music did not start after the opening.")
		return
	_gui._set_background_music_enabled(false)
	selector.select(2)
	selector.item_selected.emit(2)
	var second_id: String = selector.get_selected_metadata()
	if audio._music_track != second_id or audio._music.playing or _gui.music_volume.editable:
		_fail("Changing tracks while disabled started music or enabled the volume slider.")
		return
	_gui._set_background_music_enabled(true)
	if not _gui.music_volume.editable or not is_equal_approx(audio._music_volume, 0.35):
		_fail("Enabling music did not preserve the volume setting.")
		return
	if DisplayServer.get_name() != "headless" and not audio._music.playing:
		_fail("Enabling music did not start the selected track.")
		return
	_gui.free()
	_gui = GUI.new()
	root.add_child(_gui)
	selector = _gui.music_track
	if selector.get_selected_metadata() != second_id or audio._music_track != second_id:
		_fail("Saved music selection was not restored.")
		return
	config.load(SAVE_PATH)
	config.set_value("audio", "music_track", "missing-track")
	config.save(SAVE_PATH)
	_gui.free()
	_gui = GUI.new()
	root.add_child(_gui)
	selector = _gui.music_track
	if selector.get_selected_metadata() != "none" or audio._music.stream != null:
		_fail("Unknown music selection did not fall back to None.")
		return
	audio.play_win()
	if not audio._win.playing:
		_fail("Result sound was delayed when no music was selected.")
		return
	audio._win.stop()

	selector.select(1)
	selector.item_selected.emit(1)
	if DisplayServer.get_name() == "headless":
		audio._music.play()
	audio.play_win()
	await create_timer(0.1).timeout
	selector.select(2)
	selector.item_selected.emit(2)
	if audio._music_track != second_id or not is_equal_approx(audio._music.volume_db, audio.MUSIC_DUCK_DB):
		_fail("Switching music during the result fade did not keep the new track ducked.")
		return
	if DisplayServer.get_name() == "headless":
		audio._music.play()
	await create_timer(audio.MUSIC_FADE_OUT).timeout
	if not audio._win.playing:
		_fail("Result sound did not play after ducking.")
		return
	await audio._win.finished
	await create_timer(audio.MUSIC_FADE_IN + 0.1).timeout
	if audio._music_track != second_id or not is_equal_approx(audio._music.volume_db, linear_to_db(0.35)):
		_fail("Result audio did not restore the selected track and volume.")
		return

	audio.play_win()
	await create_timer(0.1).timeout
	_gui._set_background_music_enabled(false)
	await create_timer(audio.MUSIC_FADE_OUT).timeout
	await audio._win.finished
	if audio._music_track != second_id or not audio._music.stream_paused:
		_fail("Result audio restarted music after it was disabled.")
		return
	_gui._set_background_music_enabled(true)
	if DisplayServer.get_name() != "headless" \
			and not is_equal_approx(audio._music.volume_db, linear_to_db(0.35)):
		_fail("Re-enabling music after a result did not restore its volume.")
		return
	selector.select(0)
	selector.item_selected.emit(0)
	audio.play_exit_sequence()
	if not audio._lose.playing:
		_fail("Exit sound was delayed when no music was selected.")
		return
	await audio._lose.finished
	var exit_audio: Node = load("res://scripts/audio_manager.gd").new()
	root.add_child(exit_audio)
	exit_audio.set_music_track(first_id)
	exit_audio._music.play()
	exit_audio.play_exit_sequence()
	if exit_audio._lose.playing:
		exit_audio.free()
		_fail("Exit sound did not wait for playing music to fade.")
		return
	await create_timer(exit_audio.MUSIC_FADE_OUT + 0.1).timeout
	if not exit_audio._lose.playing:
		exit_audio.free()
		_fail("Exit sound did not play after the music faded.")
		return
	await exit_audio._lose.finished
	await process_frame
	exit_audio.free()
	audio._music.stop()
	audio._music.stream = null
	await create_timer(0.25).timeout
	_cleanup()
	print("Background music selection checks passed.")
	quit()

func _cleanup() -> void:
	if is_instance_valid(_gui):
		_gui.free()
	if _had_preferences:
		var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if file == null:
			push_error("Could not restore music test preferences.")
		else:
			file.store_buffer(_original_preferences)
	else:
		var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if error != OK and error != ERR_FILE_NOT_FOUND:
			push_error("Could not remove music test preferences: %s" % error_string(error))

func _fail(message: String) -> void:
	printerr(message)
	_cleanup()
	quit(1)
