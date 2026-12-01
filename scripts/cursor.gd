extends Node

const DIR := "res://assets/ui/cursor/"
const HOT := Vector2(3, 3)
const CENTER := Vector2(24, 24)

var hovering := false
var _pressed := false
var _current: Texture2D

var _normal: Texture2D = load(DIR + "normal.png")
var _hover: Texture2D = load(DIR + "hover.png")
var _click: Texture2D = load(DIR + "click.png")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.set_custom_mouse_cursor(_hover, Input.CURSOR_POINTING_HAND, HOT)
	Input.set_custom_mouse_cursor(load(DIR + "text.png"), Input.CURSOR_IBEAM, CENTER)
	Input.set_custom_mouse_cursor(load(DIR + "crosshair.png"), Input.CURSOR_CROSS, CENTER)
	Input.set_custom_mouse_cursor(load(DIR + "move.png"), Input.CURSOR_MOVE, CENTER)
	Input.set_custom_mouse_cursor(load(DIR + "move.png"), Input.CURSOR_DRAG, CENTER)
	Input.set_custom_mouse_cursor(load(DIR + "forbidden.png"), Input.CURSOR_FORBIDDEN, HOT)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	_pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var wanted := _click if _pressed else (_hover if hovering else _normal)
	if wanted != _current:
		_current = wanted
		Input.set_custom_mouse_cursor(wanted, Input.CURSOR_ARROW, HOT)
