extends Control

const MAIN_SCENE := "res://scenes/main.tscn"
const TOUCH_SCENE := "res://scenes/touch_main.tscn"

var _transitioning := false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_finish()

func _finish() -> void:
	if _transitioning:
		return
	_transitioning = true
	var scene := TOUCH_SCENE if OS.has_feature("mobile") \
		or DisplayServer.is_touchscreen_available() else MAIN_SCENE
	var error := get_tree().change_scene_to_file(scene)
	if error != OK:
		_transitioning = false
		push_error("Could not load the dice roller after the opening: %s" % error_string(error))
