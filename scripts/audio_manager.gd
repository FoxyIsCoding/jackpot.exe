
extends Node

enum SoundType {
	SFX,
	UI,
	MUSIC,
	AMBIENCE
}

@export_category("Audio Settings")
@export var max_sfx_players := 12
@export var max_ui_players := 6

@export_category("Music Transitions")
@export var bpm := 120.0
@export var beats_per_bar := 4
@export var transition_bars := 1
@export var music_fade_in := 1.2

var current_music: AudioStreamPlayer
var music_tween: Tween
var music_generation := 0

var pools: Dictionary = {}
var volumes := {
	SoundType.SFX: 0.0,
	SoundType.UI: 0.0,
	SoundType.MUSIC: 0.0,
	SoundType.AMBIENCE: 0.0
}

var muted := false


func _ready() -> void:
	_create_pool(SoundType.SFX, max_sfx_players)
	_create_pool(SoundType.UI, max_ui_players)
	_create_pool(SoundType.MUSIC, 1)
	_create_pool(SoundType.AMBIENCE, 3)


func _create_pool(type: int, amount: int) -> void:
	pools[type] = []
	for i in amount:
		var player := AudioStreamPlayer.new()
		player.bus = _get_bus(type)
		add_child(player)
		pools[type].append(player)


func _get_bus(type: int) -> String:
	match type:
		SoundType.UI:
			return "UI"
		SoundType.MUSIC:
			return "Music"
		SoundType.AMBIENCE:
			return "Ambience"
		_:
			return "SFX"


func play(
	sound: String,
	type: SoundType = SoundType.SFX,
	volume: float = 0.0,
	pitch: float = 1.0,
	random_pitch: float = 0.0,
	new_instance: bool = true
) -> void:
	
	var audio := load(sound) as AudioStream
	
	if audio == null:
		push_warning("AudioManager: Could not load " + sound)
		return
	
	var pool: Array = pools[type]
	var player: AudioStreamPlayer = null
	
	for p in pool:
		if not p.playing:
			player = p
			break
	
	if player == null:
		if not new_instance:
			return
		
		player = pool[0]
	
	player.stop()
	player.stream = audio
	player.volume_db = volume + volumes[type]
	
	var final_pitch := pitch + randf_range(-random_pitch, random_pitch)
	player.pitch_scale = maxf(0.01, final_pitch)
	player.play()


func set_volume(type: SoundType, db: float) -> void:
	volumes[type] = db

func set_muted(value: bool) -> void:
	muted = value
	
	for pool in pools.values():
		for player in pool:
			player.volume_linear = 0.0 if muted else 1.0

func stop_type(type: SoundType) -> void:
	for player in pools[type]:
		player.stop()


func stop_all() -> void:
	for pool in pools.values():
		for player in pool:
			player.stop()


func transition_music(
	sound: String,
	volume: float = 0.0,
	sync_to_beat: bool = true,
	loop: bool = true
) -> void:
	
	var audio := load(sound) as AudioStream
	
	if audio == null:
		push_warning("AudioManager: Could not load music: " + sound)
		return
	
	audio = audio.duplicate() as AudioStream
	
	if audio is AudioStreamOggVorbis:
		audio.loop = loop
	elif audio is AudioStreamMP3:
		audio.loop = loop
	elif audio is AudioStreamWAV:
		audio.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
		
	music_generation += 1
	var generation := music_generation
	
	if music_tween and music_tween.is_running():
		music_tween.kill()
		
	var beat_duration := 60.0 / bpm
	var bar_duration := beat_duration * beats_per_bar
	var transition_time := bar_duration * transition_bars
	
	if sync_to_beat and current_music and current_music.playing:
		var position := current_music.get_playback_position()
		var next_beat: float = ceil(position / beat_duration) * beat_duration
		var wait_time: float = next_beat - position
		
		if wait_time > 0.01:
			await get_tree().create_timer(wait_time).timeout
		
	if generation != music_generation:
		return
		
	if current_music and current_music.playing:
		var old_music := current_music
		
		var fade := create_tween()
		fade.tween_property(
			old_music,
			"volume_db",
			-40.0,
			transition_time * 0.5
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		
		await fade.finished
		
		if generation != music_generation:
			return
			
		old_music.stop()
		old_music.queue_free()
		
	var new_music := AudioStreamPlayer.new()
	new_music.bus = "Music"
	new_music.stream = audio
	new_music.volume_db = -40.0
	new_music.pitch_scale = 0.85
	add_child(new_music)
	new_music.play()
	current_music = new_music
	
	music_tween = create_tween()
	music_tween.set_parallel(true)
	
	music_tween.tween_property(
		new_music,
		"volume_db",
		volume,
		music_fade_in
	).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	
	music_tween.tween_property(
		new_music,
		"pitch_scale",
		1.0,
		music_fade_in
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
