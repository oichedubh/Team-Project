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
}
const MUSIC := preload("res://assets/sounds/music_village_loop.ogg")
const MUSIC_VOLUME_DB := -8.0 # quieter than effects so they stand out
const PLAYER_COUNT := 8 # how many effects can overlap

var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for i in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.bus = "Effects"
		add_child(player)
		_players.append(player)
	_music.stream = MUSIC # set to loop in its Import settings
	_music.volume_db = MUSIC_VOLUME_DB
	_music.bus = "Music"
	add_child(_music)
	_music.play()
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
	player.pitch_scale = randf_range(0.9, 1.1) if vary_pitch else 1.0
	player.play()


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
	for player in _players:
		player.stop()
