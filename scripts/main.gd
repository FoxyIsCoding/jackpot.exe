extends Control

@onready var icon_layer: Control = $IconLayer
@onready var window_layer: Control = $WindowLayer
@onready var spawn_timer: Timer = $SpawnTimer

@export_category("Viruses")
@export var virus_scene: PackedScene
@export var max_viruses := 6
@export_category("Icons")
@export var icon_scene: PackedScene

@export_category("App Windows")
@export var window_scene: PackedScene
@export var browser_page_scene: PackedScene
@export var notepad_page_scene: PackedScene


const APPS := ["Browser", "Files", "Notepad",]

const CELL := Vector2(110, 120)
const MARGIN := Vector2(30, 30)

var open_windows := {}
var infected := false


func _ready() -> void:
	_spawn_icons()


func _spawn_icons() -> void:
	var usable_height := get_viewport_rect().size.y - MARGIN.y * 2
	var rows := maxi(1, int(usable_height / CELL.y))

	for i in APPS.size():
		var col := i / rows
		var row := i % rows
		var icon := icon_scene.instantiate()
		icon.app_name = APPS[i]

		var texture := _load_icon(APPS[i])
		if texture:
			icon.get_node("TextureRect").texture = texture

		icon.opened.connect(_on_icon_opened)
		icon_layer.add_child(icon)
		icon.position = MARGIN + Vector2(col * CELL.x, row * CELL.y)


func _load_icon(app: String) -> Texture2D:
	var path := "res://assets/icons/%s.png" % app.to_lower().replace(" ", "_")
	if ResourceLoader.exists(path):
		return load(path)
	return null


func _on_spawn_timer_timeout() -> void:
	if get_tree().get_nodes_in_group("viruses").size() >= max_viruses:
		return
	var v := virus_scene.instantiate()
	add_child(v)
	v.z_index = 10
	v.global_position = _random_edge_point()


func _random_edge_point() -> Vector2:
	var s := get_viewport_rect().size
	match randi() % 4:
		0: return Vector2(randf() * s.x, -20)
		1: return Vector2(randf() * s.x, s.y + 20)
		2: return Vector2(-20, randf() * s.y)
		_: return Vector2(s.x + 20, randf() * s.y)


func _on_icon_opened(app_name: String) -> void:
	if open_windows.has(app_name) and is_instance_valid(open_windows[app_name]):
		var existing: AppWindow = open_windows[app_name]
		existing.show()
		existing.move_to_front()
		return

	var win: AppWindow = window_scene.instantiate()
	win.title_text = app_name
	window_layer.add_child(win)
	win.position = Vector2(300, 60) + Vector2(randf_range(-30, 30), randf_range(-20, 20))
	open_windows[app_name] = win
	win.closed.connect(func(): open_windows.erase(app_name))

	if app_name == "Browser":
		var page := browser_page_scene.instantiate()
		win.set_app(page)
		page.downloaded.connect(_on_virus_downloaded)
	if app_name == "Notepad":
		var page := notepad_page_scene.instantiate()
		win.set_app(page)
	else:
		pass


func _on_virus_downloaded() -> void:
	if infected:
		return
	$Slot._show_slots()
	infected = true
	_on_spawn_timer_timeout()
	spawn_timer.start()
