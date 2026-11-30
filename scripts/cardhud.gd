@tool
class_name Hand
extends Control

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

func _ready() -> void:
	child_entered_tree.connect(_on_children_changed)
	child_exiting_tree.connect(_on_children_changed)
	if Engine.is_editor_hint():
		update_hand_layout.call_deferred()

func _on_children_changed(_node: Node) -> void:
	update_hand_layout.call_deferred()

func update_hand_layout() -> void:
	if not is_inside_tree():
		return
	
	var cards := get_children()
	var card_count := cards.size()
	if card_count == 0:
		return
	
	var actual_spacing = min(card_spacing, max_hand_width / max(1, card_count - 1))
	var total_width = actual_spacing * (card_count - 1)
	var start_x = (size.x - total_width) / 2.0
	
	for i in range(card_count):
		var card := cards[i] as Control
		if not card:
			continue
		
		var norm_pos: float = 0.0
		if card_count > 1:
			norm_pos = (float(i) / (card_count - 1)) * 2.0 - 1.0
		
		var target_x = start_x + (i * actual_spacing) - (card.size.x / 2.0)
		var target_y = (norm_pos * norm_pos) * arc_height
		var target_rot = norm_pos * max_rotation_degrees
		var target_pos = Vector2(target_x, target_y)
		
		if card.has_method("set_rest_transform"):
			card.set_rest_transform(target_pos, target_rot)
		
		if Engine.is_editor_hint():
			card.position = target_pos
			card.rotation_degrees = target_rot
		else:
			var tween = create_tween().set_parallel(true)
			tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(card, "position", target_pos, 0.25)
			tween.tween_property(card, "rotation_degrees", target_rot, 0.25)

func card_prepare() -> void:
	if Engine.is_editor_hint():
		return
	
	var cards := get_children()
	var card_count := cards.size()
	if card_count == 0:
		return
	
	var actual_spacing = min(card_spacing, max_hand_width / max(1, card_count - 1))
	var total_width = actual_spacing * (card_count - 1)
	var start_x = (size.x - total_width) / 2.0
	
	for i in range(card_count):
		var card := cards[i] as Control
		if not card:
			continue
		
		var norm_pos: float = 0.0
		if card_count > 1:
			norm_pos = (float(i) / (card_count - 1)) * 2.0 - 1.0
		
		var target_x = start_x + (i * actual_spacing) - (card.size.x / 2.0)
		var target_y = (norm_pos * norm_pos) * arc_height
		var target_rot = norm_pos * max_rotation_degrees
		var target_pos = Vector2(target_x, target_y)
		
		if card.has_method("set_rest_transform"):
			card.set_rest_transform(target_pos, target_rot)
		
		card.position = Vector2(target_x, size.y + 150.0)
		card.rotation_degrees = 0.0
		card.modulate.a = 0.0
		
		var delay = i * stagger_delay
		var tween = create_tween().set_parallel(true)
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		tween.tween_property(card, "position:y", target_y, 0.4).set_delay(delay)
		tween.tween_property(card, "rotation_degrees", target_rot, 0.4).set_delay(delay)
		tween.tween_property(card, "modulate:a", 1.0, 0.25).set_delay(delay)
