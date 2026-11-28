extends Control

@export_category("Viruses")
@export var virus_scene: PackedScene
@export var max_viruses := 6

func _on_spawn_timer_timeout() -> void:
	if get_tree().get_nodes_in_group("viruses").size() >= max_viruses:
		return
	var v := virus_scene.instantiate()
	add_child(v)
	v.global_position = _random_edge_point()

func _random_edge_point() -> Vector2:
	var s := get_viewport_rect().size
	match randi() % 4:
		0: return Vector2(randf() * s.x, -20)
		1: return Vector2(randf() * s.x, s.y + 20)
		2: return Vector2(-20, randf() * s.y)
		_: return Vector2(s.x + 20, randf() * s.y)
