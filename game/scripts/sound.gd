extends Node
## Plays sound effects and the background music. An autoload, so any script
## can call e.g. Sound.play("coin_clink").
## Its process mode is "Always" so music carries on while the game is paused.

const EFFECTS := {
	"sword_clang": preload("res://assets/sounds/sword_clang.wav"),
	"arrow_thwip": preload("res://assets/sounds/arrow_thwip.wav"),
	"hit_thwack": preload("res://assets/sounds/hit_thwack.wav"),
	"monster_grunt": preload("res://assets/sounds/monster_grunt.wav"),
	"smoke_poof": preload("res://assets/sounds/smoke_poof.wav"),
	"coin_clink": preload("res://assets/sounds/coin_clink.wav"),
	"upgrade_ding": preload("res://assets/sounds/upgrade_ding.wav"),
	"boss_war_horn": preload("res://assets/sounds/boss_war_horn.wav"),
	"mighty_swing": preload("res://assets/sounds/mighty_swing.wav"),
	"hunters_focus_hum": preload("res://assets/sounds/hunters_focus_hum.wav"),
	"fire_flask": preload("res://assets/sounds/fire_flask.wav"),
	"stone_ward_shimmer": preload("res://assets/sounds/stone_ward_shimmer.wav"),
	"away_fanfare": preload("res://assets/sounds/away_fanfare.wav"),
	"tower_shot": preload("res://assets/sounds/tower_shot.wav"),
	"tower_pop": preload("res://assets/sounds/tower_pop.wav"),
	"tower_hurt": preload("res://assets/sounds/tower_hurt.wav"),
	"tower_select": preload("res://assets/sounds/upgrade_ding.wav"), # pressing things in The Tower
}
const QUIETER := {"tower_select": -12.0} # effects to turn down, in decibels
## Music tracks, by name, for play_music(). Each is set to loop in its
## Import settings. "volume_db" evens out how loud they sound, and keeps
## music quieter than effects so they stand out.
const MUSIC_TRACKS := {
	"village": {"stream": preload("res://assets/sounds/music_village_loop.ogg"), "volume_db": -8.0},
	"menu": {"stream": preload("res://assets/sounds/music_menu_loop.ogg"), "volume_db": -14.0},
	"runestack": {"stream": preload("res://assets/sounds/music_runestack_loop.ogg"), "volume_db": -12.0},
	"tower": {"stream": preload("res://assets/sounds/music_tower_loop.ogg"), "volume_db": -12.0},
	"polyglow": {"stream": preload("res://assets/sounds/music_polyglow_loop.ogg"), "volume_db": -12.0},
	"rpg_town": {"stream": preload("res://assets/sounds/music_rpg_town_loop.ogg"), "volume_db": -12.0},
	"rpg_battle": {"stream": preload("res://assets/sounds/music_rpg_battle_loop.ogg"), "volume_db": -12.0},
}
const MUSIC_FADE_TIME := 1.2 # seconds to crossfade from one track to the next
const SILENT_DB := -60.0
const PLAYER_COUNT := 8 # how many effects can overlap

var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music := AudioStreamPlayer.new() # the track playing now
var _music_old := AudioStreamPlayer.new() # the last track, while it fades out
var _music_track := ""
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for i in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.bus = "Effects"
		add_child(player)
		_players.append(player)
	_music.bus = "Music"
	_music_old.bus = "Music"
	add_child(_music)
	add_child(_music_old)
	# Each screen picks its music with play_music() when it opens.
	set_enabled(Game.sound_on)


## Plays an effect by name, or any AudioStream. vary_pitch gives hits a
## slightly different pitch each time so they don't sound repetitive.
func play(effect: Variant, vary_pitch := false) -> void:
	var stream: AudioStream = EFFECTS[effect] if effect is String else effect
	if stream == null:
		return
	# Take turns using the players, so a new sound doesn't cut off the last one.
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.volume_db = QUIETER.get(effect, 0.0) if effect is String else 0.0
	player.pitch_scale = randf_range(0.9, 1.1) if vary_pitch else 1.0
	player.play()


## Starts a music track by name (see MUSIC_TRACKS), crossfading from
## whatever is playing. Asking for the track that's already on does nothing,
## so it carries on smoothly between screens that share it (e.g. the menus).
func play_music(track: String, fade := MUSIC_FADE_TIME) -> void:
	if track == _music_track and _music.playing:
		return
	_music_track = track
	if _music_tween:
		_music_tween.kill()
	_music_old.stop()
	# Swap players: the one playing now becomes the one fading out.
	var fading := _music
	_music = _music_old
	_music_old = fading
	var info: Dictionary = MUSIC_TRACKS[track]
	_music.stream = info["stream"]
	_music.volume_db = SILENT_DB if fade > 0.0 else info["volume_db"]
	_music.play()
	if fade <= 0.0:
		_music_old.stop()
		return
	_music_tween = create_tween().set_parallel()
	_music_tween.tween_property(_music, "volume_db", info["volume_db"], fade) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _music_old.playing:
		_music_tween.tween_property(_music_old, "volume_db", SILENT_DB, fade) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_music_tween.chain().tween_callback(_music_old.stop)


## Makes the Music, Effects and Voice buses (volume channels that feed into
## Master) and sets their volumes from Settings. Voice has no sounds yet; it's
## ready for spoken lines. Play a voice line with play_voice().
func _make_buses() -> void:
	for id in Prefs.VOLUMES:
		var bus_name: String = Prefs.VOLUMES[id]["bus"]
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")
		Prefs.apply_volume(id)


## Plays a spoken line on the Voice bus, so the Voices slider controls it.
func play_voice(stream: AudioStream) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "Voice"
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


## Sound on/off from the pause menu: mutes everything.
func set_enabled(on: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), not on)


# Stop everything when the game closes, so Godot can tidy up the sounds.
func _exit_tree() -> void:
	_music.stop()
	_music_old.stop()
	for player in _players:
		player.stop()
