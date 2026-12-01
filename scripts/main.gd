extends Control

@onready var icon_layer: Control = $IconLayer
@onready var window_layer: Control = $WindowLayer
@onready var spawn_timer: Timer = $SpawnTimer
@onready var wave_timer: Timer = $WaveTimer
@onready var progress_bar: ProgressBar = $ProgressBar

@export_category("Viruses")
@export var virus_scene: PackedScene
@export var trojan_scene: PackedScene
@export var max_viruses := 6

@export_category("Waves")
@export var first_trojan_wave := 3
@export var trojans_per_wave := 3
@export var trojan_every_nth := 3

@export_category("Icons")
@export var icon_scene: PackedScene

@export_category("App Windows")
@export var window_scene: PackedScene
@export var browser_page_scene: PackedScene
@export var notepad_page_scene: PackedScene
@export var start_menu_scene: PackedScene

@export_category("Click")
@export var click_damage := 25.0
@export var click_radius := 40.0

@export_category("Extra Scenes")
@export var game_over_scene: PackedScene


# --------------------------------------------------------------------------------------------

const APPS := ["Files", "Notepad", "Calculator", "Games", "Mail", "Photos", "Settings"]

const CELL := Vector2(110, 120)
const MARGIN := Vector2(15, 15)

var open_windows := {}
var infected := false
var game_ended := false

var money := 0
var time_survived := 0.0

var current_wave := 1
var spawns_this_wave := 0
var trojans_spawned := 0


const CARD_POOL := [
	Hand.CardType.MAGNET,
	Hand.CardType.HAMMER,
	Hand.CardType.MYSTERY,
	Hand.CardType.OVERCLOCK,
	Hand.CardType.RECYCLE_BIN,
	Hand.CardType.VIRUS_SCAN,
	Hand.CardType.TASK_MONITOR,
	Hand.CardType.FIREWALL,
	Hand.CardType.CURSOR,
	Hand.CardType.FLOPPY_SAVE,
]

# --------------------------------------------------------------------------------------------

func _ready() -> void:
	_spawn_icons()
	_on_icon_opened("Main Menu")
	progress_bar.min_value = 0.0
	progress_bar.max_value = 100.0
	progress_bar.value = 0.0
	
	$Slot.spin_started.connect(_on_spin_started)
	$Slot.spin_finished.connect(_on_spin_finished)


func _process(delta: float) -> void:
	if game_ended:
		return
	
	time_survived += delta
	
	if not wave_timer.is_stopped():
		var elapsed := wave_timer.wait_time - wave_timer.time_left
		progress_bar.value = (elapsed / wave_timer.wait_time) * 100.0
	
	var mouse := get_global_mouse_position()
	Cursor.hovering = get_tree().get_nodes_in_group("viruses").any(
		func(v): return v.global_position.distance_to(mouse) < click_radius
	)
	
	$money.text = "$" + str(money)

# --------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var pos := get_global_mouse_position()
		var best: Node2D = null
		var best_dist := click_radius
		for v in get_tree().get_nodes_in_group("viruses"):
			var d: float = v.global_position.distance_to(pos)
			if d < best_dist:
				best_dist = d
				best = v
		if best != null:
			best.take_damage(click_damage, pos)
			get_viewport().set_input_as_handled()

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
		icon.tree_exited.connect(_on_icon_removed)
		icon_layer.add_child(icon)
		icon.position = MARGIN + Vector2(col * CELL.x, row * CELL.y)


func _on_icon_removed() -> void:
	if game_ended or not is_inside_tree():
		return
	call_deferred("_check_all_icons_gone")


func _check_all_icons_gone() -> void:
	if game_ended or not is_inside_tree():
		return
	if icon_layer.get_child_count() == 0:
		trigger_end()


func _load_icon(app: String) -> Texture2D:
	var path := "res://assets/icons/%s.png" % app.to_lower().replace(" ", "_")
	if ResourceLoader.exists(path):
		return load(path)
	return null


func _on_spawn_timer_timeout() -> void:
	if get_tree().get_nodes_in_group("viruses").size() >= max_viruses:
		return
	var v := _pick_enemy_scene().instantiate()
	add_child(v)
	v.z_index = 10
	v.global_position = _random_edge_point()
	v.died.connect(_on_virus_died)


func _random_edge_point() -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(s.x + 20, randf() * s.y)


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
	elif app_name == "Notepad":
		var page := notepad_page_scene.instantiate()
		win.set_app(page)
	elif app_name == "Main Menu":
		var page := start_menu_scene.instantiate()
		win.set_app(page)
		if page.has_signal("play_pressed"):
			page.play_pressed.connect(_on_virus_downloaded)

func _on_virus_downloaded() -> void:
	if infected:
		return
	_close_window("Main Menu")
	$Slot._show_slots()
	$money.visible = true
	$ProgressBar.visible = true
	$hud.load_cards(Hand.CardType.HAMMER, Hand.CardType.MAGNET, Hand.CardType.MYSTERY, Hand.CardType.OVERCLOCK, Hand.CardType.RECYCLE_BIN)
	infected = true
	current_wave = 1
	spawns_this_wave = 0
	trojans_spawned = 0
	wave_timer.start()
	_on_spawn_timer_timeout()
	spawn_timer.start()


func _close_window(app_name: String) -> void:
	if not (open_windows.has(app_name) and is_instance_valid(open_windows[app_name])):
		return
	var win: AppWindow = open_windows[app_name]
	var tw := create_tween()
	tw.tween_property(win, "modulate:a", 0.0, 0.25)
	tw.tween_callback(win._close)


func trigger_end() -> void:
	if game_ended:
		return
	game_ended = true
	
	var instance := game_over_scene.instantiate()
	get_tree().root.add_child(instance)
	instance.game_over(int(money), int(wave_timer.time_left), int(time_survived))
	
	get_tree().current_scene.queue_free()
	get_tree().current_scene = instance


func _on_wave_timer_timeout() -> void:
	if game_ended:
		return
	_start_next_wave()

func _start_next_wave() -> void:
	current_wave += 1
	spawns_this_wave = 0
	trojans_spawned = 0
	progress_bar.value = 0
	max_viruses += 1
	wave_timer.wait_time = minf(wave_timer.wait_time * 1.15, 90.0)
	wave_timer.start()
	print(current_wave)

func _pick_enemy_scene() -> PackedScene:
	spawns_this_wave += 1
	if current_wave >= first_trojan_wave \
			and trojans_spawned < trojans_per_wave \
			and spawns_this_wave % trojan_every_nth == 0:
		trojans_spawned += 1
		return trojan_scene
	return virus_scene


func _on_spin_started() -> void:
	$hud.hide_cards()


func _on_spin_finished() -> void:
	if game_ended:
		return
	var pool := CARD_POOL.duplicate()
	pool.shuffle()
	$hud.load_cards(CARD_POOL.pick_random(), CARD_POOL.pick_random(), CARD_POOL.pick_random(),
	CARD_POOL.pick_random(), CARD_POOL.pick_random())

func _on_virus_died() -> void:
	money += 1
