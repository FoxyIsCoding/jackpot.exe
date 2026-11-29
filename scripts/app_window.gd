class_name AppWindow
extends Control

signal closed

@export var title_text := "Window"
@export var show_hitboxes := false

@onready var frame: TextureRect = $Frame
@onready var drag_area: Control = $DragArea
@onready var title_label: Label = $Title
@onready var minimize_button: Button = $MinimizeButton
@onready var close_button: Button = $CloseButton
@onready var content: Control = $Content

var dragging := false
var grab_offset := Vector2.ZERO

func _ready() -> void:
	size = frame.texture.get_size()
	title_label.text = title_text

	for b in [minimize_button, close_button]:
		b.self_modulate.a = 0.3 if show_hitboxes else 0.0
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	minimize_button.pressed.connect(hide)
	close_button.pressed.connect(_close)
	drag_area.gui_input.connect(_on_drag_input)


func set_app(node: Control) -> void:
	content.add_child(node)
	node.set_anchors_preset(Control.PRESET_FULL_RECT)

func _close() -> void:
	closed.emit()
	queue_free()

func _on_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		dragging = true
		grab_offset = global_position - get_global_mouse_position()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and visible \
			and get_global_rect().has_point(get_global_mouse_position()):
		move_to_front()

func _process(_delta: float) -> void:
	if not dragging:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		dragging = false
		return
	var limit := get_viewport_rect().size - size
	global_position = (get_global_mouse_position() + grab_offset).clamp(Vector2.ZERO, limit)
