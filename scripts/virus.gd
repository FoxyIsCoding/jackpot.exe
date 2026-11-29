extends Node2D

@export var speed := 60.0
@export var wander_speed := 30.0
@export var bite_range := 40.0
@export var icon_damage_per_sec := 15.0
@export var window_damage_per_sec := 20.0
@export var radius := 30.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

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

	var move_dir := Vector2.ZERO
	var in_icon_range := false
	if target == null:
		var to_point := wander_point - global_position
		if to_point.length() < 10.0:
			wander_point = _random_screen_point()
		else:
			move_dir = to_point.normalized()
			global_position += move_dir * wander_speed * delta
	else:
		var to_target := (target.global_position + target.size / 2) - global_position
		if to_target.length() > bite_range:
			move_dir = to_target.normalized()
			global_position += move_dir * speed * delta
		else:
			in_icon_range = true

	var hit_window := _push_out_of_windows()
	if hit_window != null:
		hit_window.take_damage(window_damage_per_sec * delta)
		_play("bite")
	elif in_icon_range:
		target.take_damage(icon_damage_per_sec * delta)
		_play("bite")
	else:
		_play("walk")


	if move_dir.x != 0.0:
		sprite.flip_h = move_dir.x < 0.0



func _push_out_of_windows() -> AppWindow:
	for w in get_tree().get_nodes_in_group("windows"):
		if not w.visible:
			continue
		var r: Rect2 = w.get_global_rect().grow(radius)
		if not r.has_point(global_position):
			continue
		var d_left := global_position.x - r.position.x
		var d_right := r.end.x - global_position.x
		var d_top := global_position.y - r.position.y
		var d_bottom := r.end.y - global_position.y
		var m := minf(minf(d_left, d_right), minf(d_top, d_bottom))
		if m == d_left:
			global_position.x = r.position.x
		elif m == d_right:
			global_position.x = r.end.x
		elif m == d_top:
			global_position.y = r.position.y
		else:
			global_position.y = r.end.y
		return w
	return null


func _play(anim: String) -> void:
	if sprite.animation != anim:
		sprite.play(anim)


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
