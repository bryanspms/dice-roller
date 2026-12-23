extends SceneTree

const OPENING_SCENE := "res://scenes/opening.tscn"
const MAIN_SCENE := "res://scenes/main.tscn"

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var audio_manager := root.get_node_or_null("AudioManager")
	if audio_manager == null:
		audio_manager = load("res://scripts/audio_manager.gd").new()
		audio_manager.name = "AudioManager"
		root.add_child(audio_manager)
	if change_scene_to_file(OPENING_SCENE) != OK:
		_fail("Could not load the opening scene.")
		return
	await process_frame
	await process_frame
	var opening := current_scene
	var video := opening.get_node("AspectRatioContainer/Video") as VideoStreamPlayer
	if video.stream == null or not video.is_playing():
		_fail("The opening video did not start.")
		return
	if audio_manager._music.playing:
		_fail("Background music started during the opening video.")
		return

	var advanced := false
	var frame_checked := false
	var deadline := Time.get_ticks_msec() + 20000
	while current_scene == opening and Time.get_ticks_msec() < deadline:
		if video.stream_position > 0.1:
			advanced = true
		if DisplayServer.get_name() != "headless" and video.stream_position > 3.0 and not frame_checked:
			var image := video.get_video_texture().get_image()
			if image == null or image.is_empty():
				_fail("The opening video did not render a frame.")
				return
			var first_pixel := image.get_pixel(0, 0)
			var distinct_pixels := 0
			for y in range(0, image.get_height(), 40):
				for x in range(0, image.get_width(), 40):
					if not image.get_pixel(x, y).is_equal_approx(first_pixel):
						distinct_pixels += 1
			if distinct_pixels < 20:
				_fail("The opening video rendered an empty frame.")
				return
			frame_checked = true
		await create_timer(0.1).timeout
	if not advanced or current_scene == opening or (
		DisplayServer.get_name() != "headless" and not frame_checked
	):
		_fail("The opening video did not play through to the main scene.")
		return
	if not _is_main_scene():
		_fail("The opening video did not open the dice roller.")
		return
	if DisplayServer.get_name() != "headless" and audio_manager._music_enabled \
			and audio_manager._music.stream != null and not audio_manager._music.playing:
		_fail("Background music did not start after the opening video.")
		return
	if audio_manager._music.stream == null and audio_manager._music.playing:
		_fail("Background music played with None selected.")
		return

	change_scene_to_file(OPENING_SCENE)
	await process_frame
	await process_frame
	current_scene.get_node("Skip").pressed.emit()
	await process_frame
	await process_frame
	if not _is_main_scene():
		_fail("The Skip button did not open the dice roller.")
		return

	change_scene_to_file(OPENING_SCENE)
	await process_frame
	await process_frame
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	current_scene._unhandled_input(escape)
	await process_frame
	await process_frame
	if not _is_main_scene():
		_fail("Escape did not open the dice roller.")
		return

	audio_manager._music.stop()
	await create_timer(0.1).timeout
	print("Opening cinematic checks passed.")
	quit()

func _is_main_scene() -> bool:
	return current_scene != null and current_scene.scene_file_path == MAIN_SCENE

func _fail(message: String) -> void:
	printerr(message)
	quit(1)
