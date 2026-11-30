extends Control
signal downloaded

@export var show_hitboxes := false
@onready var background: TextureRect = $Background

var done := false
var buttons: Array[Button] = []


func _ready() -> void:
	custom_minimum_size = background.texture.get_size()
