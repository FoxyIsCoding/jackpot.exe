extends Control

func _ready() -> void:
	$AnimationPlayer.play("diee")

func _process(delta: float) -> void:
	pass

func game_over(money: int, time_left: int, time_survived: int) -> void:
	$Control/stats.text = "Money: %d\nTime Left: %ds\nTime Survived: %ds" % [money, time_left, time_survived]
	Audio.transition_music("res://assets/sounds/music/fail.ogg")
	Audio.transition_music("res://assets/sounds/music/failed.ogg")
