extends Control

@export var fade_duration := 0.25

var is_closing := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	modulate.a = 0.0
	
	scale = Vector2(0.96, 0.96)

	var tween = create_tween().set_parallel(true)

	tween.tween_property(self, "modulate:a", 1.0, fade_duration)
	tween.tween_property(self, "scale", Vector2.ONE, fade_duration) \
		.set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		resume()
		get_viewport().set_input_as_handled()

func _on_continue_pressed() -> void:
	resume()

func resume() -> void:
	if is_closing:
		return

	is_closing = true

	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_duration) \
		.set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_IN)

	tween.tween_callback(func():
		get_tree().paused = false
		queue_free()
	)

func _on_exit_pressed() -> void:
	if is_closing:
		return

	is_closing = true

	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_duration)

	tween.tween_callback(func():
		get_tree().quit()
	)
