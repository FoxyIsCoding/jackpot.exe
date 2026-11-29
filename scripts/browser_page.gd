extends Control

signal downloaded

@export var show_hitboxes := false

@onready var background: TextureRect = $Background
@onready var trap_button: Button = $TrapButton

var done := false

func _ready() -> void:
	custom_minimum_size = background.texture.get_size()
	trap_button.self_modulate.a = 0.3 if show_hitboxes else 0.0
	trap_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	trap_button.pressed.connect(_on_trap_pressed)

func _on_trap_pressed() -> void:
	if done:
		return
	done = true
	trap_button.disabled = true
	await get_tree().create_timer(1.5).timeout
	downloaded.emit()
