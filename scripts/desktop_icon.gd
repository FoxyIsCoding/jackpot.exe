extends Control

var dragging := false
var grab_offset := Vector2.ZERO

func _ready() -> void:
	add_to_group("icons")

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		dragging = true
		grab_offset = global_position - get_global_mouse_position()
		move_to_front()

func _process(delta: float) -> void:
	if dragging:
		var target := get_global_mouse_position() + grab_offset
		var limit := get_viewport_rect().size - size
		global_position = target.clamp(Vector2.ZERO, limit)
