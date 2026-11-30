class_name Card
extends Control

@export var hover_offset_y: float = -45.0
@export var hover_scale: float = 1.15

var rest_position: Vector2
var rest_rotation: float
var hover_tween: Tween

func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func set_rest_transform(pos: Vector2, rot: float) -> void:
	rest_position = pos
	rest_rotation = rot

func _on_mouse_entered() -> void:
	z_index = 10 
	_animate_to(
		rest_position + Vector2(0, hover_offset_y),
		0.0,
		Vector2.ONE * hover_scale
	)

func _on_mouse_exited() -> void:
	z_index = 0
	_animate_to(rest_position, rest_rotation, Vector2.ONE)

func _animate_to(target_pos: Vector2, target_rot: float, target_scale: Vector2) -> void:
	if hover_tween:
		hover_tween.kill()
		
	hover_tween = create_tween().set_parallel(true)
	hover_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(self, "position", target_pos, 0.15)
	hover_tween.tween_property(self, "rotation_degrees", target_rot, 0.15)
	hover_tween.tween_property(self, "scale", target_scale, 0.15)
