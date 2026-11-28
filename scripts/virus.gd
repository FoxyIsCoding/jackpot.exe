extends Node2D

@export var speed := 60.0
@export var wander_speed := 30.0
@export var bite_range := 40.0
@export var damage_per_sec := 15.0

var target: Control = null
var retarget_time := 0.0
var wander_point := Vector2.ZERO

func _ready() -> void:
	add_to_group("viruses")
	wander_point = _random_screen_point()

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
		global_position += to_target.normalized() * speed * delta
	else:
		target.take_damage(damage_per_sec * delta)

func _wander(delta: float) -> void:
	var to_point := wander_point - global_position
	if to_point.length() < 10.0:
		wander_point = _random_screen_point()
	else:
		global_position += to_point.normalized() * wander_speed * delta

func _random_screen_point() -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(randf() * s.x, randf() * s.y)

func _find_nearest_icon() -> Control:
	var best: Control = null
	var best_dist := INF
	for icon in get_tree().get_nodes_in_group("icons"):
		var d := global_position.distance_to(icon.global_position + icon.size / 2)
		if d < best_dist:
			best_dist = d
			best = icon
	return best
