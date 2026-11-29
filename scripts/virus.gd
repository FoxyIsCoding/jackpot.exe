extends CharacterBody2D

@export_category("Movement")
@export var speed := 60.0
@export var wander_speed := 30.0
@export var bite_range := 40.0
@export var damage_per_sec := 15.0

@export_category("Animation")
@export var idle_animation := "default"
@export var walk_animation := "walk"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var target: Control = null
var retarget_time := 0.0
var wander_point := Vector2.ZERO


func _ready() -> void:
	add_to_group("viruses")
	wander_point = _random_screen_point()
	_play_animation(idle_animation)


func _process(delta: float) -> void:
	retarget_time -= delta

	if retarget_time <= 0.0 or target == null or not is_instance_valid(target):
		target = _find_nearest_icon()
		retarget_time = 0.5

	if target == null:
		_wander(delta)
		return

	var target_pos := target.global_position + target.size / 2
	var to_target := target_pos - global_position

	if to_target.length() > bite_range:
		var direction := to_target.normalized()
		velocity = direction * speed
		move_and_slide()

		_update_facing(direction)
		_play_animation(walk_animation)
	else:
		_play_animation(idle_animation)
		target.take_damage(damage_per_sec * delta)


func _wander(delta: float) -> void:
	var to_point := wander_point - global_position

	if to_point.length() < 10.0:
		wander_point = _random_screen_point()
		_play_animation(idle_animation)
	else:
		var direction := to_point.normalized()
		velocity = direction * wander_speed
		move_and_slide()

		_update_facing(direction)
		_play_animation(walk_animation)


func _update_facing(direction: Vector2) -> void:
	if abs(direction.x) > 0.1:
		sprite.flip_h = direction.x < 0


func _play_animation(animation_name: String) -> void:
	if sprite.animation != animation_name or not sprite.is_playing():
		sprite.play(animation_name)


func _random_screen_point() -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(randf() * s.x, randf() * s.y)


func _find_nearest_icon() -> Control:
	var best: Control = null
	var best_dist := INF

	for icon in get_tree().get_nodes_in_group("icons"):
		var d := global_position.distance_to(
			icon.global_position + icon.size / 2
		)

		if d < best_dist:
			best_dist = d
			best = icon

	return best
