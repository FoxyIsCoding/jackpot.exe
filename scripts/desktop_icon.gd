extends Control

var dragging := false
var grab_offset := Vector2.ZERO
var hp := 10

func _ready() -> void:
	add_to_group("icons")

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		dragging = true
		grab_offset = global_position - get_global_mouse_position()
		move_to_front()

func take_damage(amount: float) -> void:
	hp -= amount
	modulate.a = clamp(hp / 100.0, 0.3, 1.0)
	if hp <= 0:
		queue_free()

func _process(delta: float) -> void:
	if not dragging:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		dragging = false
		return
	var target := get_global_mouse_position() + grab_offset
	var limit := get_viewport_rect().size - size
	global_position = target.clamp(Vector2.ZERO, limit)
