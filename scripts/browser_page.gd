extends Control
signal downloaded

@export var show_hitboxes := false


const HITBOXES := [
	{"name": "won_burst", "rect": Rect2(576, 56, 156, 148)},
	{"name": "download_big", "rect": Rect2(536, 206, 236, 40)},
	{"name": "fix_now", "rect": Rect2(640, 290, 130, 30)},
	{"name": "free_ram", "rect": Rect2(672, 348, 108, 38)},
	{"name": "local_click", "rect": Rect2(716, 420, 66, 36)},
	{"name": "accept_all", "rect": Rect2(322, 430, 112, 34)},
	{"name": "reject_tiny", "rect": Rect2(450, 440, 36, 18)},
	{"name": "popup_x", "rect": Rect2(444, 191, 20, 18)},
	{"name": "claim_prize", "rect": Rect2(236, 334, 180, 36)},
	{"name": "close_ad_trap", "rect": Rect2(412, 373, 50, 15)}
]

@onready var background: TextureRect = $Background

var done := false
var buttons: Array[Button] = []


func _ready() -> void:
	custom_minimum_size = background.texture.get_size()
	for hb in HITBOXES:
		var rect: Rect2 = hb["rect"]
		var b := Button.new()
		b.position = rect.position
		b.size = rect.size
		b.focus_mode = Control.FOCUS_NONE
		b.self_modulate.a = 0.35 if show_hitboxes else 0.0
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_on_hit)
		add_child(b)
		buttons.append(b)


func _on_hit() -> void:
	if done:
		return
	done = true
	for b in buttons:
		b.disabled = true

	var panel := PanelContainer.new()
	var label := Label.new()
	label.text = "Downloading FreeSlots.exe ..."
	panel.add_child(label)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	await get_tree().create_timer(1.5).timeout
	downloaded.emit()
