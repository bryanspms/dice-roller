extends Control

const MIN_ZOOM := 1.0
const MAX_ZOOM := 4.0
const TOUCH_DRAG_THRESHOLD := 8.0

@onready var _display: SubViewportContainer = $Display
@onready var _content: SubViewport = $Display/Content
@onready var _dice_roller: Node = $Display/Content/DiceRoller

var _touches: Dictionary[int, Vector2] = {}
var _ui_touch := -1
var _ui_start := Vector2.ZERO
var _ui_active := false
var _background_touch := -1
var _background_start := Vector2.ZERO
var _background_dragged := false
var _multi_touch := false
var _zoom := 1.0
var _previous_mouse_emulation := false

func _ready() -> void:
	_previous_mouse_emulation = Input.emulate_mouse_from_touch
	# Forward touch clicks ourselves so a second finger can cancel a pending tap.
	Input.emulate_mouse_from_touch = false
	resized.connect(_resize_display)
	_resize_display()

func _exit_tree() -> void:
	Input.emulate_mouse_from_touch = _previous_mouse_emulation

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_cancel_ui_touch()
		_touches.clear()
		_multi_touch = false

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_handle_drag(event)
		get_viewport().set_input_as_handled()

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _touches.is_empty():
			_multi_touch = false
			_ui_touch = event.index if _is_over_ui(event.position) else -1
			_ui_start = event.position
			_ui_active = false
			_background_touch = event.index if _ui_touch < 0 else -1
			_background_start = event.position
			_background_dragged = false
		_touches[event.index] = event.position
		if _touches.size() >= 2:
			_multi_touch = true
			_cancel_ui_touch()
		return

	if not _touches.has(event.index):
		return
	if event.index == _ui_touch and not _multi_touch:
		if not event.canceled:
			if _ui_active or not _close_popup_on_outside_tap(_ui_start, event.position):
				if not _ui_active:
					_begin_ui_touch()
				_send_touch(event)
				_send_mouse_button(event.position, false)
		else:
			_cancel_ui_touch()
		_ui_touch = -1
		_ui_active = false
	elif event.index == _background_touch and not _multi_touch \
			and not event.canceled and not _background_dragged:
		_ui_touch = event.index
		_ui_start = _background_start
		_begin_ui_touch()
		_send_touch(event)
		_send_mouse_button(event.position, false)
		_ui_touch = -1
		_ui_active = false
	_touches.erase(event.index)
	if _touches.is_empty():
		_multi_touch = false

func _handle_drag(event: InputEventScreenDrag) -> void:
	if not _touches.has(event.index):
		return
	var previous: Vector2 = _touches[event.index]
	if _touches.size() >= 2:
		var indices := _touches.keys()
		if event.index != indices[0] and event.index != indices[1]:
			_touches[event.index] = event.position
			return
		var old_a: Vector2 = _touches[indices[0]]
		var old_b: Vector2 = _touches[indices[1]]
		_touches[event.index] = event.position
		var new_a: Vector2 = _touches[indices[0]]
		var new_b: Vector2 = _touches[indices[1]]
		var old_distance := old_a.distance_to(old_b)
		if old_distance > 0.0:
			_zoom_between(
				(old_a + old_b) * 0.5,
				(new_a + new_b) * 0.5,
				new_a.distance_to(new_b) / old_distance,
			)
	elif not _multi_touch:
		_touches[event.index] = event.position
		if event.index == _ui_touch:
			if not _ui_active and event.position.distance_to(_ui_start) >= TOUCH_DRAG_THRESHOLD:
				_begin_ui_touch()
			if _ui_active:
				_send_touch(event)
				_send_mouse_motion(event.position, event.position - previous)
		else:
			if event.position.distance_to(_background_start) >= TOUCH_DRAG_THRESHOLD:
				_background_dragged = true
			_display.position += event.position - previous
			_clamp_position()

func _begin_ui_touch() -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = _ui_touch
	touch.position = _ui_start
	touch.pressed = true
	_send_mouse_motion(_ui_start, Vector2.ZERO, false)
	_send_touch(touch)
	_send_mouse_button(_ui_start, true)
	_ui_active = true

func _cancel_ui_touch() -> void:
	if _ui_touch >= 0 and _ui_active:
		var touch := InputEventScreenTouch.new()
		touch.index = _ui_touch
		touch.position = _touches.get(_ui_touch, _ui_start)
		touch.canceled = true
		_send_touch(touch)
		_send_mouse_button(Vector2(-10000, -10000), false)
	_ui_touch = -1
	_ui_active = false

func _is_over_ui(position: Vector2) -> bool:
	for window in _content.get_embedded_subwindows():
		if window.visible:
			return true
	var local_position := (position - _display.position) / _zoom
	for child in _dice_roller._ui.get_children():
		if child is Control and child.visible and child.get_global_rect().has_point(local_position):
			return true
	return false

func _close_popup_on_outside_tap(start: Vector2, end: Vector2) -> bool:
	# SubViewport input forwarding does not dismiss embedded popups on outside taps.
	var windows := _content.get_embedded_subwindows()
	for index in range(windows.size() - 1, -1, -1):
		var window := windows[index]
		if window is Popup and window.visible:
			var bounds := Rect2(Vector2(window.position), Vector2(window.size))
			var local_start := (start - _display.position) / _zoom
			var local_end := (end - _display.position) / _zoom
			if not bounds.has_point(local_start) and not bounds.has_point(local_end):
				window.hide()
				return true
			break
	return false

func _send_touch(event: InputEvent) -> void:
	var inverse := Transform2D(
		Vector2(1.0 / _zoom, 0), Vector2(0, 1.0 / _zoom), -_display.position / _zoom
	)
	_content.push_input(event.xformed_by(inverse), true)

func _send_mouse_button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = (position - _display.position) / _zoom
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	_content.push_input(event, true)

func _send_mouse_motion(position: Vector2, relative: Vector2, pressed: bool = true) -> void:
	var event := InputEventMouseMotion.new()
	event.position = (position - _display.position) / _zoom
	event.global_position = event.position
	event.relative = relative / _zoom
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	_content.push_input(event, true)

func _zoom_between(old_center: Vector2, new_center: Vector2, factor: float) -> void:
	var previous_zoom := _zoom
	_zoom = clampf(_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	_display.position = new_center - (old_center - _display.position) * (_zoom / previous_zoom)
	_display.scale = Vector2.ONE * _zoom
	_clamp_position()

func _resize_display() -> void:
	_display.size = size
	_clamp_position()

func _clamp_position() -> void:
	var minimum := size * (1.0 - _zoom)
	_display.position = _display.position.clamp(minimum, Vector2.ZERO)
