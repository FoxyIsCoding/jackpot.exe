class_name Virus
extends Node2D

signal died

@export var speed := 60.0
@export var wander_speed := 30.0
@export var bite_range := 40.0
@export var icon_damage_per_sec := 15.0
@export var window_damage_per_sec := 20.0
@export var radius := 30.0
@export var max_hp := 50.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var hp := 50.0
var dead := false
var hurt_timer := 0.0
var bite_timer := 0.0
var target: Control = null
var retarget_time := 0.0
var wander_point := Vector2.ZERO

static var global_speed := 1.0

func _ready() -> void:
	add_to_group("viruses")
	hp = max_hp
	wander_point = _random_screen_point()
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("die"):
		sprite.sprite_frames.set_animation_loop("die", false)


func take_damage(amount: float, from_pos := Vector2.INF) -> void:
	if dead:
		return
	hp -= amount
	if from_pos != Vector2.INF:
		global_position += (global_position - from_pos).normalized() * 10.0

	sprite.modulate = Color(2, 2, 2)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.15)

	if hp <= 0.0:
		_die()
	else:
		hurt_timer = 0.25
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("hurt"):
			sprite.play("hurt")
			sprite.frame = 0


func _die() -> void:
	dead = true
	remove_from_group("viruses")
	died.emit()

	var duration := 0.8
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("die"):
		sprite.play("die")
		var frames := sprite.sprite_frames.get_frame_count("die")
		var fps := sprite.sprite_frames.get_animation_speed("die")
		duration = frames / maxf(fps, 1.0)

	await get_tree().create_timer(duration + 0.5).timeout
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	await tw.finished
	queue_free()


func _process(delta: float) -> void:
	sprite.speed_scale = global_speed
	if dead:
		return
	delta *= global_speed
	if hurt_timer > 0.0:
		hurt_timer -= delta
		return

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
	var biting := false
	if hit_window != null:
		hit_window.take_damage(window_damage_per_sec * delta)
		biting = true
	elif in_icon_range:
		target.take_damage(icon_damage_per_sec * delta)
		biting = true

	bite_timer = 0.15 if biting else maxf(bite_timer - delta, 0.0)
	_play("bite" if bite_timer > 0.0 else "walk")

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
			global_position.x = r.position.x - 0.5
		elif m == d_right:
			global_position.x = r.end.x + 0.5
		elif m == d_top:
			global_position.y = r.position.y - 0.5
		else:
			global_position.y = r.end.y + 0.5
		return w
	return null


func _play(anim: String) -> void:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	if sprite.animation != anim or not sprite.is_playing():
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

func suck_into(target_pos: Vector2) -> void:
	if dead:
		return
	dead = true
	remove_from_group("viruses")
	died.emit()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "global_position", target_pos, 0.2)
	tw.tween_property(self, "scale", Vector2.ZERO, 0.2)
	tw.chain().tween_callback(queue_free)
