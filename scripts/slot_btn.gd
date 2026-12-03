
extends Area2D

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

@export_category("Hitbox")
@export var hit_size := Vector2(170, 215)
@export var hit_offset := Vector2(-11, 33)

@export_category("Cooldown")
@export var cooldown_duration := 5.0

var is_shown := false
var is_active := false
var is_hovered := false
var is_clicking := false

var is_on_cooldown := false
var cooldown_timer := 0.0

var cooldown_material: ShaderMaterial

signal spin_started
signal spin_finished


func _ready() -> void:
	if not anim.animation_finished.is_connected(_on_animation_finished):
		anim.animation_finished.connect(_on_animation_finished)
	cooldown_material = anim.material as ShaderMaterial

	if cooldown_material:
		cooldown_material.set_shader_parameter("progress", 0.0)
		cooldown_material.set_shader_parameter("is_active", false)
		
	anim.play("hidden")


func _show_slots() -> void:
	if is_shown:
		return
	
	is_shown = true
	show()
	anim.show()
	anim.play("appear")
	anim.set_frame_and_progress(0, 0.0)


func _mouse_over() -> bool:
	var center := anim.offset
	if not anim.centered:
		center += Vector2(192, 192)
		
	var rect := Rect2(center + hit_offset - hit_size / 2, hit_size)
	return rect.has_point(anim.get_local_mouse_position())


func _process(delta: float) -> void:
	if is_on_cooldown:
		cooldown_timer -= delta
		
		var progress := clampf(
			1.0 - (cooldown_timer / cooldown_duration),
			0.0,
			1.0
		)
		
		if cooldown_material:
			cooldown_material.set_shader_parameter("progress", progress)
		
		if cooldown_timer <= 0.0:
			is_on_cooldown = false
			cooldown_timer = 0.0
			if cooldown_material:
				cooldown_material.set_shader_parameter("progress", 0.0)
				cooldown_material.set_shader_parameter("bg_overlay_strength", 0)
		
	if not is_active:
		return
	
	is_hovered = _mouse_over()
	
	if not is_clicking and not is_on_cooldown:
		_update_hover()


func _start_cooldown() -> void:
	is_on_cooldown = true
	cooldown_timer = cooldown_duration
	
	if cooldown_material:
		cooldown_material.set_shader_parameter("progress", 0.0)
		cooldown_material.set_shader_parameter("bg_overlay_strength", 0.427)


func _update_hover() -> void:
	match anim.animation:
		&"idle":
			if is_hovered:
				Audio.play("res://assets/sounds/slot_hover.mp3", Audio.SoundType.SFX)
				anim.play("hover_start")
			
		&"hover_start":
			if not anim.is_playing() and not is_hovered:
				anim.play("hover_out")
			
		&"hover_out":
			if not anim.is_playing():
				anim.play("hover_start" if is_hovered else "idle")


func _input(event: InputEvent) -> void:
	if not is_active or is_on_cooldown:
		return
	
	if event is InputEventMouseButton \
	and event.button_index == MOUSE_BUTTON_LEFT \
	and event.pressed:
		
		if _mouse_over() and not is_clicking:
			is_clicking = true
			
			
			spin_started.emit()
			Audio.play("res://assets/sounds/slots_roll.mp3")
			
			anim.play("click")
			anim.set_frame_and_progress(0, 0.0)


func _on_animation_finished() -> void:
	if anim.animation == &"appear" and is_shown and not is_active:
		anim.play("idle")
		is_active = true
		
		
	elif anim.animation == &"click":
		is_clicking = false
		spin_finished.emit()
		
		_start_cooldown()
		
		if _mouse_over() and not is_on_cooldown:
			anim.animation = &"hover_start"
			anim.frame = anim.sprite_frames.get_frame_count(&"hover_start") - 1
		else:
			anim.play("idle")


func _on_mouse_entered() -> void:
	pass

func _on_mouse_exited() -> void:
	pass

func _on_input_event(_viewport: Node, _event: InputEvent, _shape_idx: int) -> void:
	pass
