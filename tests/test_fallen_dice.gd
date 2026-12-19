extends SceneTree

const MAIN_SCENE := preload("res://scenes/main.tscn")

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var main := MAIN_SCENE.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	main._roll({"d6": 2}, true, false)
	var first: Die = main._dice[0]
	var second: Die = main._dice[1]
	var original_result := first.result
	var original_face := first.face_index
	first.freeze = true
	first.global_position.y = -2.0
	second.freeze = true
	second.global_position.y = -2.0

	main._finish_timer.stop()
	main._finish_roll()
	if not main._roll_active or main._fall_times.size() != 2:
		_fail(main, "Roll completed while fallen dice were awaiting recovery.")
		return
	main._track_fallen_dice(2.9)
	if first.global_position.y != -2.0 or main._fall_times.size() != 2:
		_fail(main, "Dice were recovered before the delay elapsed.")
		return
	main._track_fallen_dice(0.1)
	if not main._fall_times.is_empty() or first.freeze or second.freeze:
		_fail(main, "Fallen dice were not re-dropped.")
		return
	if first.global_position.y <= 6.5 or first.result != original_result or first.face_index != original_face:
		_fail(main, "Re-drop did not preserve the die and return it above the tray.")
		return
	if main._finish_timer.is_stopped() or main._finish_timer.time_left < 9.0:
		_fail(main, "Re-drop did not give the dice time to settle.")
		return
	var spawn_height := first.global_position.y
	await create_timer(0.3).timeout
	if first.global_position.y >= spawn_height:
		_fail(main, "Re-dropped die did not resume falling under physics.")
		return

	first.freeze = false
	first.global_position = main.TRAY_OFFSET + Vector3(10.0, 2.0, 0.0).rotated(Vector3.UP, main.TRAY_ROTATION)
	main._finish_timer.stop()
	main._finish_roll()
	if not main._roll_active or main._finish_timer.is_stopped() or not main._fall_times.is_empty():
		_fail(main, "Roll did not wait for an airborne die outside the tray.")
		return
	first.freeze = true
	first.global_position.y = -2.0
	main._track_fallen_dice(1.0)
	main._roll({"d6": 1}, false, false)
	if not main._fall_times.is_empty() or main._roll_active or not main._dice[0].freeze:
		_fail(main, "Starting a physics-disabled roll did not clear pending recoveries.")
		return
	main._finish_timer.stop()
	main._finish_roll()
	if main._roll_active or not main._dice[0].freeze:
		_fail(main, "Physics-disabled roll did not finish normally.")
		return
	main.free()
	print("Fallen dice recovery checks passed.")
	quit()

func _fail(main: Node, message: String) -> void:
	printerr(message)
	main.free()
	quit(1)
