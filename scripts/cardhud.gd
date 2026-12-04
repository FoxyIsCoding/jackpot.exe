
@tool
class_name Hand
extends Control

signal card_selected(card_type: CardType)

enum CardType {
	MAGNET,
	HAMMER,
	MYSTERY,
	OVERCLOCK,
	RECYCLE_BIN,
	VIRUS_SCAN,
	TASK_MONITOR,
	FIREWALL,
	CURSOR,
	FLOPPY_SAVE,
	ANTIVIRUS
}

@export var card_scene: PackedScene

@export var cards_in_hand: Array[CardType] = [
	CardType.MAGNET,
	CardType.HAMMER,
	CardType.MYSTERY,
	CardType.OVERCLOCK
]:
	set(value):
		cards_in_hand = value
		if is_inside_tree():
			_rebuild_cards()

@export var card_spacing: float = 100.0:
	set(value):
		card_spacing = value
		update_hand_layout()

@export var max_hand_width: float = 800.0:
	set(value):
		max_hand_width = value
		update_hand_layout()

@export var max_rotation_degrees: float = 15.0:
	set(value):
		max_rotation_degrees = value
		update_hand_layout()

@export var arc_height: float = 30.0:
	set(value):
		arc_height = value
		update_hand_layout()

@export var stagger_delay: float = 0.06

var selected_card: Card = null
var selected_card_type: CardType = -1

var _card_tweens: Dictionary = {}
var _externally_configured := false
var _prepare_token := 0


func _ready() -> void:
	if Engine.is_editor_hint():
		_rebuild_cards.call_deferred()
		return

	await get_tree().process_frame


func _get_active_cards() -> Array[Node]:
	var active: Array[Node] = []

	for child in get_children():
		if child is Card and not child.is_queued_for_deletion():
			active.append(child)

	return active


func load_cards(...types: Array) -> void:
	_externally_configured = true
	_prepare_token += 1
	var token := _prepare_token

	var requested: Array[CardType] = []

	for t in types:
		if t is int:
			requested.append(t)

	cards_in_hand = requested
	_rebuild_cards(false)

	var hand_h := size.y if size.y > 0.0 else get_viewport_rect().size.y
	var transforms := _compute_transforms(_get_active_cards())

	for entry in transforms:
		if entry.is_empty():
			continue

		var card: Control = entry["card"]
		var target_pos: Vector2 = entry["pos"]

		card.position = Vector2(target_pos.x, hand_h + 150.0)
		card.rotation_degrees = 0.0
		card.scale = Vector2.ONE
		card.modulate.a = 0.0

	await get_tree().process_frame

	if token != _prepare_token or not is_inside_tree():
		return

	card_prepare()


func set_hand_types(new_types: Array[CardType], animate: bool = true) -> void:
	_externally_configured = true
	_prepare_token += 1
	var token := _prepare_token

	cards_in_hand = new_types
	_rebuild_cards(not animate)

	if animate and not Engine.is_editor_hint():
		await get_tree().process_frame

		if token != _prepare_token or not is_inside_tree():
			return

		card_prepare()


func load_all_cards(animate: bool = true) -> void:
	var all_types: Array[CardType] = []

	for card_type: CardType in CardType.values():
		all_types.append(card_type)

	set_hand_types(all_types, animate)


func _load_card_textures(card_type: CardType) -> Dictionary:
	var type_name: String = CardType.keys()[card_type].to_lower()

	var normal_path := "res://assets/cards/%s_normal.png" % type_name
	var hover_path := "res://assets/cards/%s_hover.png" % type_name

	var normal_tex: Texture2D = load(normal_path) if ResourceLoader.exists(normal_path) else null
	var hover_tex: Texture2D = load(hover_path) if ResourceLoader.exists(hover_path) else normal_tex

	return {
		"normal": normal_tex,
		"hover": hover_tex
	}


func _rebuild_cards(auto_layout: bool = true) -> void:
	if not is_inside_tree() or not card_scene:
		return

	selected_card = null
	selected_card_type = -1

	for child in get_children():
		_kill_card_tween(child)
		child.queue_free()

	for i in range(cards_in_hand.size()):
		var card_type: CardType = cards_in_hand[i]
		var card := card_scene.instantiate() as Card

		if not card:
			continue

		card.name = "Card_%d_%s" % [
			i,
			CardType.keys()[card_type].to_lower()
		]

		add_child(card)

		var textures := _load_card_textures(card_type)

		card.setup_card(
			card_type,
			textures["normal"],
			textures["hover"]
		)
		card.clicked.connect(_on_card_clicked)

	if auto_layout:
		update_hand_layout()


func _get_effective_hand_width() -> float:
	if size.x > 0.0:
		return size.x

	return get_viewport_rect().size.x


func _compute_transforms(cards: Array[Node]) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var card_count := cards.size()

	if card_count == 0:
		return results

	var hand_w := _get_effective_hand_width()

	var actual_spacing := minf(
		card_spacing,
		max_hand_width / maxf(1.0, float(card_count - 1))
	)

	var total_width := actual_spacing * float(card_count - 1)
	var start_x := (hand_w - total_width) * 0.5

	for i in range(card_count):
		var card := cards[i] as Control

		if not card or card.is_queued_for_deletion():
			results.append({})
			continue

		var norm_pos := 0.0

		if card_count > 1:
			norm_pos = (float(i) / float(card_count - 1)) * 2.0 - 1.0

		var card_w := card.size.x if card.size.x > 0.0 else card.get_combined_minimum_size().x

		var target_x := start_x + (float(i) * actual_spacing) - (card_w * 0.5)
		var target_y := (norm_pos * norm_pos) * arc_height
		var target_rot := norm_pos * max_rotation_degrees

		results.append({
			"card": card,
			"pos": Vector2(target_x, target_y),
			"rot": target_rot
		})

	return results


func _kill_card_tween(card: Node) -> void:
	if _card_tweens.has(card):
		var existing: Tween = _card_tweens[card]

		if existing and existing.is_valid():
			existing.kill()

		_card_tweens.erase(card)


func update_hand_layout() -> void:
	if not is_inside_tree():
		return

	var transforms := _compute_transforms(_get_active_cards())

	for entry in transforms:
		if entry.is_empty():
			continue

		var card: Card = entry["card"]
		var target_pos: Vector2 = entry["pos"]
		var target_rot: float = entry["rot"]

		card.set_rest_transform(target_pos, target_rot)

		if card.is_hovered or card.is_selected:
			continue

		_kill_card_tween(card)

		if Engine.is_editor_hint():
			card.position = target_pos
			card.rotation_degrees = target_rot
		else:
			var tween := create_tween().set_parallel(true)
			tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

			tween.tween_property(card, "position", target_pos, 0.25)
			tween.tween_property(card, "rotation_degrees", target_rot, 0.25)

			_card_tweens[card] = tween


func card_prepare() -> void:
	if Engine.is_editor_hint():
		return

	var transforms := _compute_transforms(_get_active_cards())
	var hand_h := size.y if size.y > 0.0 else get_viewport_rect().size.y

	for i in range(transforms.size()):
		var entry := transforms[i]

		if entry.is_empty():
			continue

		var card: Card = entry["card"]
		var target_pos: Vector2 = entry["pos"]
		var target_rot: float = entry["rot"]

		card.is_hovered = false
		card.is_selected = false
		card.z_index = 0
		card.scale = Vector2.ONE

		card.set_rest_transform(target_pos, target_rot)

		_kill_card_tween(card)

		card.position = Vector2(target_pos.x, hand_h + 150.0)
		card.rotation_degrees = 0.0
		card.modulate.a = 0.0

		var delay := float(i) * stagger_delay

		var tween := create_tween().set_parallel(true)
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		tween.tween_property(card, "position:y", target_pos.y, 0.4).set_delay(delay)
		tween.tween_property(card, "rotation_degrees", target_rot, 0.4).set_delay(delay)
		tween.tween_property(card, "modulate:a", 1.0, 0.25).set_delay(delay)

		_card_tweens[card] = tween

		var sound_delay := delay + 0.05

		get_tree().create_timer(sound_delay).timeout.connect(
			func():
				if is_instance_valid(card):
					Audio.play(
						"res://assets/sounds/card_hover.mp3",
						Audio.SoundType.SFX,
						-8.0,
						1.0,
						0.12
					)
		)


func hide_cards() -> void:
	_prepare_token += 1

	var cards := _get_active_cards()
	var hand_h := size.y if size.y > 0.0 else get_viewport_rect().size.y

	selected_card = null
	selected_card_type = -1

	for i in range(cards.size()):
		var card: Card = cards[i]
		_kill_card_tween(card)

		card.process_mode = Node.PROCESS_MODE_DISABLED
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var delay := float(i) * stagger_delay

		var tween := create_tween().set_parallel(true)
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

		tween.tween_property(card, "position:y", hand_h + 150.0, 0.3).set_delay(delay)
		tween.tween_property(card, "modulate:a", 0.0, 0.3).set_delay(delay)

		tween.chain().tween_callback(func():
			_card_tweens.erase(card)
			card.queue_free()
		)

		_card_tweens[card] = tween


func _on_card_clicked(card: Card) -> void:
	if not is_instance_valid(card):
		return

	if selected_card == card:
		return

	if is_instance_valid(selected_card):
		selected_card.set_selected(false)
	selected_card = card
	selected_card_type = card.card_type

	selected_card.set_selected(true)

	card_selected.emit(selected_card_type)

func consume_selected_card() -> void:
	var card := selected_card
	if not is_instance_valid(card):
		return
	selected_card = null
	selected_card_type = -1
	_kill_card_tween(card)
	card.process_mode = Node.PROCESS_MODE_DISABLED
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var tween := create_tween().set_parallel(true)
	tween.tween_property(card, "position:y", card.position.y - 120, 0.25)
	tween.tween_property(card, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(func():
		_card_tweens.erase(card)
		if is_instance_valid(card):
			card.queue_free()
		update_hand_layout()
	)
	_card_tweens[card] = tween


func deselect_card() -> void:
	if is_instance_valid(selected_card):
		selected_card.set_selected(false)
	selected_card = null
	selected_card_type = -1
