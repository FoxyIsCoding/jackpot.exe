class_name Card
extends Control

@export var artwork_node_path: NodePath = ^"TextureRect"
@export var hover_lift: float = 40.0
@export var hover_scale: float = 1.12
@export var hover_duration: float = 0.15

var card_type: int = -1
var normal_texture: Texture2D
var hover_texture: Texture2D
var rest_position: Vector2 = Vector2.ZERO
var rest_rotation_degrees: float = 0.0
var is_hovered: bool = false

var _hover_tween: Tween

var is_selected := false 
var rest_rotation := 0.0

signal clicked(card: Card)

func _ready() -> void:
	_update_pivot()
	resized.connect(_update_pivot)

	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			clicked.emit(self)
			accept_event()

func _update_pivot() -> void:
	pivot_offset = size * 0.5

func _get_artwork_node() -> TextureRect:
	return get_node_or_null(artwork_node_path) as TextureRect

func _set_artwork(tex: Texture2D) -> void:
	var art := _get_artwork_node()
	if art:
		art.texture = tex

func setup_card(new_type: int, normal_tex: Texture2D, hover_tex: Texture2D) -> void:
	card_type = new_type
	normal_texture = normal_tex
	hover_texture = hover_tex if hover_tex else normal_tex
	is_hovered = false
	z_index = 0
	scale = Vector2.ONE
	_set_artwork(normal_texture)

func set_rest_transform(target_pos: Vector2, target_rot: float) -> void:
	rest_position = target_pos
	rest_rotation_degrees = target_rot

func reset_hover_state() -> void:
	is_hovered = false
	z_index = 0
	scale = Vector2.ONE
	_kill_hover_tween()
	_set_artwork(normal_texture)

func _on_mouse_entered() -> void:
	is_hovered = true
	z_index = 100
	_update_pivot()
	_set_artwork(hover_texture)
	Audio.play("res://assets/sounds/card_hover.mp3", Audio.SoundType.SFX)

	_kill_hover_tween()
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var hover_pos := Vector2(rest_position.x, rest_position.y - hover_lift)
	_hover_tween.tween_property(self, "position", hover_pos, hover_duration)
	_hover_tween.tween_property(self, "rotation_degrees", 0.0, hover_duration)
	_hover_tween.tween_property(self, "scale", Vector2.ONE * hover_scale, hover_duration)

func _on_mouse_exited() -> void:
	is_hovered = false
	z_index = 100 if is_selected else 0
	_update_pivot()
	_set_artwork(hover_texture if is_selected else normal_texture)
	
	_kill_hover_tween()
	
	var target_pos := rest_position
	var target_rot := rest_rotation_degrees
	var target_scale := Vector2.ONE
	
	if is_selected:
		target_pos.y -= 45.0
		target_scale = Vector2.ONE * 1.08
	
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	_hover_tween.tween_property(self, "position", target_pos, hover_duration)
	_hover_tween.tween_property(self, "rotation_degrees", target_rot if is_selected else target_rot, hover_duration)
	_hover_tween.tween_property(self, "scale", target_scale, hover_duration)

func _kill_hover_tween() -> void:
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()


func set_selected(value: bool) -> void:
	is_selected = value
	
	_kill_hover_tween()
	
	var target_pos := rest_position
	var target_rot := rest_rotation_degrees
	var target_scale := Vector2.ONE
	
	if is_selected:
		target_pos.y -= 45.0
		target_rot = 0.0
		target_scale = Vector2.ONE * 1.08
	elif is_hovered:
		target_pos.y -= hover_lift
		target_scale = Vector2.ONE * hover_scale
		
	z_index = 100 if is_selected or is_hovered else 0
	
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	_hover_tween.tween_property(self, "position", target_pos, 0.2)
	_hover_tween.tween_property(self, "rotation_degrees", target_rot, 0.2)
	_hover_tween.tween_property(self, "scale", target_scale, 0.2)
