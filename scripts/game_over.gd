extends Control



func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

func game_over(money: int, time_left: int, time_survived: int) -> void:
	$stats.text = "Money: %d\nTime Left: %ds\nTime Survived: %ds" % [money, time_left, time_survived]
