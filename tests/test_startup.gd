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
	print("Startup scene checks passed.")
	quit()

func _fail(main: Node, message: String) -> void:
	printerr(message)
	main.free()
	quit(1)
