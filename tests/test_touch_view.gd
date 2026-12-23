extends SceneTree

const TOUCH_SCENE := "res://scenes/touch_main.tscn"

class InputProbe extends Node:
	var mouse_presses := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			mouse_presses += 1

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var original_mouse_emulation := Input.emulate_mouse_from_touch
	if change_scene_to_file(TOUCH_SCENE) != OK:
		_fail("Could not load the touch view.")
		return
	await process_frame
	await process_frame
	var view := current_scene
	var display: SubViewportContainer = view.get_node("Display")
	var content: SubViewport = view.get_node("Display/Content")
	var main: Node = view.get_node("Display/Content/DiceRoller")
	var probe := InputProbe.new()
	content.add_child(probe)
	if not content.physics_object_picking:
		_fail("The touch view did not enable 3D object picking.")
		return
	var panel: Control = main._ui.get_child(0)
	var hide_button: Button = panel.get_child(0).get_child(0).get_child(0).get_child(0)
	var panel_center := hide_button.get_global_rect().get_center()
	_touch(0, panel_center, true)
	_touch(0, panel_center, false)
	await process_frame
	if panel.visible:
		_fail("A touch tap did not activate the control.")
		return
	var reveal: Button = main._ui.get_child(main._ui.get_child_count() - 1)
	var reveal_center := reveal.get_global_rect().get_center()
	_touch(0, reveal_center, true)
	_touch(0, reveal_center, false)
	await process_frame
	if not panel.visible:
		_fail("The panel could not be restored with a touch tap.")
		return

	var viewport_size: Vector2 = view.size
	var background_tap := viewport_size * Vector2(0.7, 0.7)
	_touch(0, background_tap, true)
	_touch(0, background_tap, false)
	if probe.mouse_presses != 1:
		_fail("A touch tap on the dice view was not forwarded.")
		return
	var a := viewport_size * Vector2(0.5, 0.5)
	var b := a + Vector2(150, 0)
	_touch(0, a, true)
	_touch(1, b, true)
	_drag(1, b + Vector2(150, 0), Vector2(150, 0))
	if not is_equal_approx(view._zoom, 2.0) or not display.scale.is_equal_approx(Vector2(2, 2)):
		_fail("Pinching apart did not magnify the whole view.")
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image == null or image.is_empty():
			_fail("The magnified touch view did not render.")
			return
		var background := image.get_pixel(0, 0)
		var distinct_pixels := 0
		for y in range(0, image.get_height(), 40):
			for x in range(0, image.get_width(), 40):
				if not image.get_pixel(x, y).is_equal_approx(background):
					distinct_pixels += 1
		if distinct_pixels < 20:
			_fail("The magnified touch view rendered an empty screen.")
			return
	_touch(0, a, false)
	_touch(1, b + Vector2(150, 0), false)
	var previous_position := display.position
	var start := viewport_size * Vector2(0.75, 0.75)
	_touch(0, start, true)
	_drag(0, start - Vector2(80, 60), Vector2(-80, -60))
	_touch(0, start - Vector2(80, 60), false)
	if not display.position.is_equal_approx(previous_position - Vector2(80, 60)):
		_fail("Dragging the magnified view did not pan it.")
		return
	previous_position = display.position
	a = viewport_size * Vector2(0.65, 0.6)
	b = a + Vector2(100, 0)
	_touch(0, a, true)
	_touch(1, b, true)
	_drag(0, a + Vector2(30, 20), Vector2(30, 20))
	_drag(1, b + Vector2(30, 20), Vector2(30, 20))
	_touch(0, a + Vector2(30, 20), false)
	_touch(1, b + Vector2(30, 20), false)
	if not is_equal_approx(view._zoom, 2.0) \
			or not display.position.is_equal_approx(previous_position + Vector2(30, 20)):
		_fail("Moving two fingers together did not pan the magnified view.")
		return

	display.position = Vector2.ZERO
	var scaled_hide: Vector2 = hide_button.get_global_rect().get_center() * view._zoom
	_touch(0, scaled_hide, true)
	_touch(0, scaled_hide, false)
	await process_frame
	if panel.visible:
		_fail("Controls did not receive taps at their magnified positions.")
		return
	reveal = main._ui.get_child(main._ui.get_child_count() - 1)
	reveal_center = reveal.get_global_rect().get_center() * view._zoom
	_touch(0, reveal_center, true)
	_touch(0, reveal_center, false)
	await process_frame
	if not panel.visible:
		_fail("The magnified panel could not be restored.")
		return

	_touch(0, scaled_hide, true)
	_drag(0, scaled_hide + Vector2(12, 0), Vector2(12, 0))
	_touch(1, scaled_hide + Vector2(112, 0), true)
	_touch(0, scaled_hide + Vector2(12, 0), false)
	_touch(1, scaled_hide + Vector2(112, 0), false)
	await process_frame
	if not panel.visible:
		_fail("Starting a pinch activated a control that was already being dragged.")
		return

	var before_pinch_visible := panel.visible
	_touch(0, scaled_hide, true)
	_touch(1, scaled_hide + Vector2(100, 0), true)
	_drag(1, scaled_hide + Vector2(50, 0), Vector2(-50, 0))
	_touch(0, scaled_hide, false)
	_touch(1, scaled_hide + Vector2(50, 0), false)
	await process_frame
	if panel.visible != before_pinch_visible or not is_equal_approx(view._zoom, 1.0):
		_fail("Pinching on a control activated it or failed to zoom out.")
		return

	a = viewport_size * Vector2(0.5, 0.5)
	b = a + Vector2(20, 0)
	_touch(0, a, true)
	_touch(1, b, true)
	_drag(1, a + Vector2(120, 0), Vector2(100, 0))
	if not is_equal_approx(view._zoom, 4.0):
		_fail("Pinch zoom exceeded its maximum.")
		return
	_drag(1, a + Vector2(5, 0), Vector2(-115, 0))
	_touch(0, a, false)
	_touch(1, a + Vector2(5, 0), false)
	if not is_equal_approx(view._zoom, 1.0) or not display.position.is_zero_approx():
		_fail("Pinching out to the minimum did not restore the full view.")
		return

	main._roll({"d6": 1}, false, false)
	main._finish_roll()
	await physics_frame
	var die: Die = main._dice[0]
	var die_position: Vector2 = main._camera.unproject_position(die.global_position)
	var die_events := [0]
	die.input_event.connect(func(_camera: Node, _event: InputEvent, _position: Vector3, _normal: Vector3, _shape: int) -> void:
		die_events[0] += 1
	)
	_touch(0, die_position, true)
	_touch(0, die_position, false)
	await physics_frame
	await physics_frame
	if die_events[0] == 0:
		_fail("A touch tap did not reach a die in the results view.")
		return
	main._finish_timer.stop()
	_touch(0, hide_button.get_global_rect().get_center(), true)
	_touch(0, hide_button.get_global_rect().get_center(), false)
	await process_frame
	var back_position: Vector2 = main._ui._back_button.get_global_rect().get_center()
	_touch(0, back_position, true)
	_touch(0, back_position, false)
	await process_frame
	if not main._dice.is_empty() or main._showing_results or main._ui._back_button.visible:
		_fail("The results Back button did not respond to touch with the menu hidden.")
		return
	reveal = main._ui.get_child(main._ui.get_child_count() - 1)
	reveal_center = reveal.get_global_rect().get_center()
	_touch(0, reveal_center, true)
	_touch(0, reveal_center, false)
	await process_frame
	if not panel.visible:
		_fail("The menu could not be restored after returning from results.")
		return

	view.size = Vector2(600, 300)
	await process_frame
	await process_frame
	var scroll: ScrollContainer = panel.get_child(0)
	if scroll.get_v_scroll_bar().max_value <= scroll.get_v_scroll_bar().page:
		_fail("The small-screen control panel did not become scrollable.")
		return
	var scroll_start := Vector2(100, 250)
	_touch(0, scroll_start, true)
	_drag(0, scroll_start - Vector2(0, 40), Vector2(0, -40))
	_drag(0, scroll_start - Vector2(0, 120), Vector2(0, -80))
	_touch(0, scroll_start - Vector2(0, 120), false)
	await process_frame
	if scroll.scroll_vertical <= 0:
		_fail("Dragging inside the panel did not scroll its controls.")
		return

	scroll.ensure_control_visible(main._ui.music_volume)
	await process_frame
	await process_frame
	var slider: HSlider = main._ui.music_volume
	var initial_volume := slider.value
	var slider_position := slider.get_global_rect().position + Vector2(
		slider.size.x * (0.25 if initial_volume > 50.0 else 0.75), slider.size.y * 0.5
	)
	_touch(0, slider_position, true)
	_touch(0, slider_position, false)
	await process_frame
	if is_equal_approx(slider.value, initial_volume):
		_fail("The music slider did not respond to touch.")
		return
	slider.value = initial_volume

	var music_selector: OptionButton = main._ui.music_track
	var original_music := music_selector.selected
	music_selector.select(1)
	music_selector.item_selected.emit(1)
	scroll.ensure_control_visible(music_selector)
	await process_frame
	await process_frame
	var music_position := music_selector.get_global_rect().get_center()
	_touch(0, music_position, true)
	_touch(0, music_position, false)
	await process_frame
	var music_popup := music_selector.get_popup()
	if not music_popup.visible:
		_fail("The music selector did not open from a touch tap.")
		return
	var none_position := Vector2(music_popup.position) + Vector2(music_popup.size.x * 0.5, 12.0)
	_touch(0, none_position, true)
	_touch(0, none_position, false)
	await process_frame
	if music_selector.get_selected_metadata() != "none":
		_fail("A touch tap did not select None for background music.")
		return
	music_selector.select(original_music)
	music_selector.item_selected.emit(original_music)

	var transparent: CheckBox = main._ui._transparent
	var original_transparency := transparent.button_pressed
	scroll.ensure_control_visible(transparent)
	await process_frame
	await process_frame
	var transparent_position := transparent.get_global_rect().get_center()
	_touch(0, transparent_position, true)
	_touch(0, transparent_position, false)
	await process_frame
	if transparent.button_pressed == original_transparency:
		_fail("The Transparent checkbox did not respond to touch.")
		return
	var tray_mesh := main.get_node("DiceTower/Tray").get_child(0) as MeshInstance3D
	var tray_material := tray_mesh.material_override as StandardMaterial3D
	var expected_alpha: float = main.TowerBuilderScript.TRANSPARENT_ALPHA if transparent.button_pressed else 1.0
	if not is_equal_approx(tray_material.albedo_color.a, expected_alpha):
		_fail("Touching Transparent did not update the tray.")
		return
	transparent.button_pressed = original_transparency

	var background_selector: OptionButton = main._ui.background_video
	var original_background := background_selector.selected
	background_selector.select(0)
	background_selector.item_selected.emit(0)
	scroll.ensure_control_visible(background_selector)
	await process_frame
	await process_frame
	var background_position := background_selector.get_global_rect().get_center()
	_touch(0, background_position, true)
	_touch(0, background_position, false)
	await process_frame
	var background_popup := background_selector.get_popup()
	if not background_popup.visible:
		_fail("The background selector did not open from a touch tap.")
		return
	var nebula_index := -1
	for index in range(background_selector.item_count):
		if background_selector.get_item_metadata(index) == "nebula":
			nebula_index = index
			break
	if nebula_index < 0:
		_fail("The nebula option is missing.")
		return
	var nebula_position := Vector2(background_popup.position) + Vector2(
		background_popup.size.x * 0.5,
		background_popup.size.y * (float(nebula_index) + 0.5) / background_popup.item_count
	)
	_touch(0, nebula_position, true)
	_touch(0, nebula_position, false)
	await process_frame
	if background_selector.get_selected_metadata() != "nebula" or not main._background_video.is_playing() \
			or not main._background_credit.visible:
		_fail("A touch tap did not select the credited nebula background.")
		return
	if main._background_credit.get_global_rect().position.x < panel.get_global_rect().end.x:
		_fail("The nebula credit overlaps the small-screen menu.")
		return
	var credit: Label = main._background_credit.get_child(0)
	if credit.get_visible_line_count() != credit.get_line_count() \
			or main._background_credit.get_global_rect().end.y > content.size.y:
		_fail("The nebula credit is clipped on the small screen.")
		return
	if DisplayServer.get_name() != "headless":
		await create_timer(0.75).timeout
		await RenderingServer.frame_post_draw
		var background_image := content.get_texture().get_image()
		await create_timer(0.75).timeout
		await RenderingServer.frame_post_draw
		var later_image := content.get_texture().get_image()
		var moving_pixels := 0
		for y in range(115, 200, 3):
			for x in range(400, 590, 3):
				if not background_image.get_pixel(x, y).is_equal_approx(later_image.get_pixel(x, y)):
					moving_pixels += 1
		if moving_pixels < 10:
			_fail("The nebula did not animate in the touch view.")
			return
	background_selector.select(original_background)
	background_selector.item_selected.emit(original_background)

	scroll.ensure_control_visible(main._ui.tray_color)
	await process_frame
	await process_frame
	var color_button: ColorPickerButton = main._ui.tray_color
	var color_position := color_button.get_global_rect().get_center()
	_touch(0, color_position, true)
	_touch(0, color_position, false)
	await process_frame
	if not color_button.get_popup().visible:
		_fail("The color picker did not open from a touch tap.")
		return
	var before_color := color_button.color
	color_button.color = Color.BLACK
	var inside := Vector2(color_button.get_popup().position) + Vector2(80, 60)
	_touch(0, inside, true)
	_touch(0, inside, false)
	await process_frame
	if not color_button.get_popup().visible or color_button.color.is_equal_approx(Color.BLACK):
		_fail("A touch inside the color picker did not select a color.")
		return
	color_button.color = before_color
	color_button.color_changed.emit(before_color)
	var outside := Vector2(590, 290)
	_touch(0, outside, true)
	_touch(1, outside - Vector2(40, 0), true)
	_touch(0, outside, false)
	_touch(1, outside - Vector2(40, 0), false)
	if not color_button.get_popup().visible:
		_fail("A two-finger gesture dismissed the color picker.")
		return
	var previous_presses := probe.mouse_presses
	_touch(0, outside, true)
	_touch(0, outside, false)
	await process_frame
	if color_button.get_popup().visible:
		_fail("The color picker did not close from an outside touch tap.")
		return
	if probe.mouse_presses != previous_presses:
		_fail("Dismissing the color picker also activated the view behind it.")
		return
	for picker: ColorPickerButton in [main._ui.dice_color, main._ui.markings_color]:
		scroll.ensure_control_visible(picker)
		await process_frame
		await process_frame
		var position := picker.get_global_rect().get_center()
		_touch(0, position, true)
		_touch(0, position, false)
		await process_frame
		if not picker.get_popup().visible:
			_fail("A color picker could not be opened.")
			return
		_touch(0, outside, true)
		_touch(0, outside, false)
		await process_frame
		if picker.get_popup().visible:
			_fail("A color picker could not be dismissed.")
			return

	view.size = Vector2(1600, 1000)
	await process_frame
	await process_frame
	view._zoom = 2.0
	display.scale = Vector2(2, 2)
	display.position = Vector2(-200, -100)
	var scaled_color_position: Vector2 = color_button.get_global_rect().get_center() * view._zoom + display.position
	_touch(0, scaled_color_position, true)
	_touch(0, scaled_color_position, false)
	await process_frame
	if not color_button.get_popup().visible:
		_fail("The magnified color picker did not open.")
		return
	var scaled_outside := Vector2(1500, 900)
	_touch(0, scaled_outside, true)
	_touch(0, scaled_outside, false)
	await process_frame
	if color_button.get_popup().visible:
		_fail("The magnified color picker did not close from an outside tap.")
		return
	view._zoom = 1.0
	display.scale = Vector2.ONE
	display.position = Vector2.ZERO
	view.size = Vector2(600, 300)
	await process_frame
	await process_frame

	var spinner: SpinBox = main._ui.spinners["d6"]
	scroll.ensure_control_visible(spinner)
	await process_frame
	await process_frame
	var line_edit := spinner.get_line_edit()
	var field_position := line_edit.get_global_rect().get_center()
	_touch(0, field_position, true)
	_touch(0, field_position, false)
	await process_frame
	if not line_edit.has_focus():
		_fail("Touching a quantity field did not focus it.")
		return
	line_edit.text = ""
	var key := InputEventKey.new()
	key.keycode = KEY_4
	key.unicode = 52
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await process_frame
	if line_edit.text != "4":
		_fail("The focused quantity field did not receive keyboard input.")
		return

	view.size = Vector2(360, 640)
	await process_frame
	await process_frame
	main._roll({"d6": 1}, false, false)
	main._finish_timer.stop()
	main._finish_roll()
	await process_frame
	var back: Button = main._ui._back_button
	if back.get_global_rect().intersects(panel.get_global_rect()):
		_fail("The small-screen Back button overlaps the menu.")
		return
	back_position = back.get_global_rect().get_center()
	_touch(0, back_position, true)
	_touch(0, back_position, false)
	await process_frame
	if not main._dice.is_empty() or main._showing_results:
		_fail("The small-screen Back button did not respond to touch.")
		return
	if not is_equal_approx(panel.offset_top, 20.0):
		_fail("Back did not restore the small-screen menu layout.")
		return

	change_scene_to_file("res://scenes/main.tscn")
	await process_frame
	await process_frame
	if Input.emulate_mouse_from_touch != original_mouse_emulation:
		_fail("Touch mouse emulation was not restored when leaving the touch view.")
		return

	var audio_manager := root.get_node_or_null("AudioManager")
	if audio_manager:
		audio_manager._music.stop()
		audio_manager._music.stream = null
		await create_timer(0.25).timeout
	print("Touch view checks passed.")
	quit()

func _touch(index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = root.get_final_transform() * position
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _drag(index: int, position: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = root.get_final_transform() * position
	event.relative = root.get_final_transform().basis_xform(relative)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _fail(message: String) -> void:
	printerr(message)
	quit(1)
