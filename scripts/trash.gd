extends CharacterBody2D

signal finished

@export var pull_speed := 260.0
@export var eat_radius := 30.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var active := false

func _ready() -> void:
	sprite.play("closed")

func start_suction(duration := 5) -> void:
	sprite.play("open")
	await sprite.animation_finished
	sprite.play("open_idle")
	active = true
	await get_tree().create_timer(duration).timeout
	active = false
	sprite.play("close")
	await sprite.animation_finished
	finished.emit()
	queue_free()

func _physics_process(delta: float) -> void:
	if not active:
		return
	for v in get_tree().get_nodes_in_group("viruses"):
		var to: Vector2 = global_position - v.global_position
		if to.length() < eat_radius:
			if v.has_method("suck_into"):
				v.suck_into(global_position)
			else:
				v.queue_free()
		else:
			v.global_position += to.normalized() * pull_speed * delta
