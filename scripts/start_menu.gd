extends Control

signal play_pressed

func _on_play_btn_pressed() -> void:
	play_pressed.emit()
