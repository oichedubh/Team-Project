extends Node2D
## Game 7, Lanternmoor: the map you walk round. Draws the ground and the props
## from rpg_maps.gd, moves the hero, the townsfolk and the monsters, stops
## everyone walking through walls, and tells rpg_game.gd what the hero reaches.

signal met_monster(index: int)
signal took_exit(exit: Dictionary)

const ART := "res://assets/images/rpg/"
const FACINGS := {"down": 0, "left": 1, "right": 2, "up": 3}
const FEET := Vector2(24, 14) # the solid part of a walker, standing on its foot point
const HERO_SCREEN := Vector2(0.4, 0.56) # where she stands on screen: left of the portrait
const MONSTER_SEES := 165.0
const MONSTER_SPEED := 92.0
const MEET := 34.0
const SAFE_TIME := 2.5 # seconds after a battle when monsters ignore her

var map := ""
var solids: Array[Rect2] = []
var monsters: Array[Dictionary] = [] # id, node, home, target, wait
var hero_at := Vector2.ZERO
var facing := "down"
var safe := 0.0
## Set each frame by rpg_game.gd: which way the player is pushing.
var push := Vector2.ZERO
var paused := false
## Set by rpg_game.gd: is she dashing, and do the lamps glow?
var dashing := false
var light_effects := true:
	set(on):
		light_effects = on
		_lights.visible = on

var _ground := Node2D.new()
var _ground_art: Texture2D # kept here, because a drawn texture vanishes if nothing holds it
var _shade := GradientTexture2D.new() # the soft shadow under everyone's feet
var _things := Node2D.new() # sorted so whatever is lower on screen is in front
var _hero: Sprite2D
var _ghost := Sprite2D.new() # a faint copy of the hero, on top, so a roof never hides her
var _step := 0.0
var _lights := Node2D.new() # the glow round every lamp
var _glow := GradientTexture2D.new()
var _time := 0.0


func _ready() -> void:
	_shade.gradient = Gradient.new()
	_shade.gradient.set_color(0, Color(0, 0, 0, 0.6))
	_shade.gradient.set_color(1, Color(0, 0, 0, 0))
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(0.5, 0.5)
	_shade.fill_to = Vector2(1.0, 0.5)
	_shade.width = 40
	_shade.height = 18
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	_things.y_sort_enabled = true
	add_child(_things)
	_ghost.texture = load(ART + "walk_hero.png")
	_ghost.centered = false
	_ghost.offset = Vector2(-24, -68)
	_ghost.hframes = 3
	_ghost.vframes = 4
	_ghost.modulate.a = 0.35
	add_child(_ghost)
	_glow.gradient = Gradient.new()
	_glow.gradient.set_color(0, Color(1.0, 0.72, 0.36, 0.55))
	_glow.gradient.set_color(1, Color(1.0, 0.5, 0.2, 0.0))
	_glow.gradient.add_point(0.25, Color(1.0, 0.64, 0.3, 0.28))
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 128
	_glow.height = 128
	var adding := CanvasItemMaterial.new()
	adding.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lights.material = adding
	add_child(_lights)


## Puts a map on screen with the hero at `at` (zero: the map's own start).
func open(new_map: String, at: Vector2, with_boss: bool) -> void:
	map = new_map
	var info: Dictionary = RpgMaps.MAPS[map]
	solids = RpgMaps.solids_of(map)
	for child in _things.get_children():
		_things.remove_child(child)
		child.queue_free()
	for light in _lights.get_children():
		_lights.remove_child(light)
		light.queue_free()
	for prop: Array in RpgMaps.props_of(map):
		var picture: Texture2D = load(ART + "prop_%s.png" % prop[0])
		_place(picture, prop[1], Vector2(-picture.get_width() / 2.0, -picture.get_height()))
		if prop[0] == "lamp":
			_light(prop[1] - Vector2(0, picture.get_height() - 26.0), Vector2(1.6, 1.6))
			_light(prop[1], Vector2(2.2, 1.1)) # and its pool on the ground
	for person: Dictionary in info["people"]:
		var sprite := _walker(person["id"], RpgMaps.pixels(person["at"]))
		sprite.frame = FACINGS[person["facing"]] * 3
	monsters.clear()
	for entry: Dictionary in info["monsters"]:
		if entry["id"] == "thornhide" and not with_boss:
			continue
		var home := RpgMaps.pixels(entry["at"])
		var picture: Texture2D = load(ART + "map_%s.png" % entry["id"])
		var node := _place(picture, home, Vector2(-picture.get_width() / 2.0, -picture.get_height() + 4))
		monsters.append({"id": entry["id"], "node": node, "home": home, "target": home, "wait": randf() * 2.0, "time": randf() * 9.0})
	hero_at = at if at != Vector2.ZERO and is_free(at) else RpgMaps.pixels(info["start"])
	_hero = _walker("hero", hero_at)
	safe = 1.0
	_ground_art = load(ART + "ground_%s.webp" % map)
	_ground.queue_redraw()
	_show_hero()


func _place(picture: Texture2D, at: Vector2, offset: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = picture
	sprite.centered = false
	sprite.offset = offset
	sprite.position = at
	_things.add_child(sprite)
	return sprite


func _light(at: Vector2, size: Vector2) -> void:
	var light := Sprite2D.new()
	light.texture = _glow
	light.use_parent_material = true
	light.position = at
	light.scale = size
	_lights.add_child(light)


func _walker(id: String, at: Vector2) -> Sprite2D:
	var sprite := _place(load(ART + "walk_%s.png" % id), at, Vector2(-24, -68))
	sprite.hframes = 3
	sprite.vframes = 4
	var shadow := Sprite2D.new()
	shadow.texture = _shade
	shadow.position = Vector2(2, -4)
	shadow.show_behind_parent = true
	sprite.add_child(shadow)
	return sprite


## The whole map's ground is one picture, with every shadow already on it.
func _draw_ground() -> void:
	_ground.draw_texture(_ground_art, Vector2.ZERO)


# --- Moving ---

func is_free(at: Vector2) -> bool:
	var feet := Rect2(at - Vector2(FEET.x / 2.0, FEET.y), FEET)
	for wall in solids:
		if wall.intersects(feet):
			return false
	return true


## Moves from a point, sliding along walls rather than sticking to them.
func slide(from: Vector2, move: Vector2) -> Vector2:
	var at := from
	if is_free(at + Vector2(move.x, 0)):
		at.x += move.x
	if is_free(at + Vector2(0, move.y)):
		at.y += move.y
	return at


func _process(delta: float) -> void:
	if map == "" or paused:
		return
	delta = minf(delta, 0.05) # so a slow frame can't jump through a wall
	safe = maxf(0.0, safe - delta)
	_time += delta
	for i in _lights.get_child_count():
		_lights.get_child(i).modulate.a = 0.85 + 0.15 * sin(_time * 2.3 + floori(i / 2.0) * 1.7) # each lamp flickers in its own time
	_move_hero(delta)
	_move_monsters(delta)
	for exit: Dictionary in RpgMaps.MAPS[map]["exits"]:
		var patch := RpgMaps.patch(exit["patch"])
		if patch.has_point(hero_at / GameSettings.RPG_CELL):
			took_exit.emit(exit)
			return


func _move_hero(delta: float) -> void:
	if push.length() < 0.2:
		_step = 0.0
	else:
		var way := push.limit_length(1.0)
		if absf(way.x) > absf(way.y):
			facing = "right" if way.x > 0 else "left"
		else:
			facing = "down" if way.y > 0 else "up"
		hero_at = slide(hero_at, way * (GameSettings.RPG_DASH_SPEED if dashing else GameSettings.RPG_WALK_SPEED) * delta)
		_step += delta * (11.0 if dashing else 7.5)
	_show_hero()


func _show_hero() -> void:
	_hero.position = hero_at
	_hero.frame = FACINGS[facing] * 3 + ([1, 0, 2, 0][int(_step) % 4] if _step > 0.0 else 0)
	_ghost.position = hero_at
	_ghost.frame = _hero.frame
	_hero.modulate.a = 0.55 if safe > 0.0 and not monsters.is_empty() and int(safe * 8) % 2 == 0 else 1.0
	# The camera: she stays left of the middle, and the view stops at the map's edges.
	var view := Vector2(GameSettings.WINDOW_SIZE)
	var size := RpgMaps.pixels(RpgMaps.MAPS[map]["size"])
	var corner := hero_at - view * HERO_SCREEN
	position = -corner.clamp(Vector2.ZERO, size - view).round()


func _move_monsters(delta: float) -> void:
	for i in monsters.size():
		var monster := monsters[i]
		var node: Sprite2D = monster["node"]
		monster["time"] += delta
		var gap := node.position.distance_to(hero_at)
		if safe <= 0.0 and gap < MEET * (2.0 if monster["id"] == "thornhide" else 1.0):
			met_monster.emit(i)
			return
		if monster["id"] == "thornhide":
			node.scale = Vector2(1, 1 + 0.02 * sin(monster["time"] * 2.0)) # it breathes, and waits
			continue
		var speed := MONSTER_SPEED * 0.45
		if safe <= 0.0 and gap < MONSTER_SEES:
			monster["target"] = hero_at
			speed = MONSTER_SPEED
		elif node.position.distance_to(monster["target"]) < 6.0 or monster["wait"] > 0.0:
			monster["wait"] -= delta
			if monster["wait"] > 0.0:
				continue
			monster["target"] = monster["home"] + Vector2(randf_range(-110, 110), randf_range(-90, 90))
			monster["wait"] = 0.0
		var before := node.position
		node.position = slide(before, before.direction_to(monster["target"]) * speed * delta)
		if node.position.distance_to(before) < speed * delta * 0.3:
			monster["target"] = node.position # stuck on something: pick somewhere else
			monster["wait"] = 0.6
		node.scale = Vector2(1, 1 + 0.07 * absf(sin(monster["time"] * 6.0)))


func remove_monster(index: int) -> void:
	monsters[index]["node"].queue_free()
	monsters.remove_at(index)


# --- Talking ---

## The nearest person or door in reach: its entry from rpg_maps.gd, or {}.
func nearest() -> Dictionary:
	var best := {}
	var best_gap := GameSettings.RPG_REACH
	var info: Dictionary = RpgMaps.MAPS[map]
	for entry: Dictionary in info["people"] + info["spots"]:
		var gap := hero_at.distance_to(RpgMaps.pixels(entry["at"]))
		if gap < best_gap:
			best = entry
			best_gap = gap
	return best


## Where a map point is on the screen.
func on_screen(at: Vector2) -> Vector2:
	return at + position
