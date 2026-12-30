extends Control
## Draws The Tower's play area: the tower, its range ring, enemies, bolts and
## little effects (pieces flying off, floating cash). It only looks at
## tower_rules.gd and never changes it. Everything is drawn in code.

const FLOOR := TowerUI.NIGHT
const STAR := Color(0.6, 0.65, 0.95, 0.35)
const TOWER := Color("7df0d0")
const RING := Color("3f7390")
const BOLT := Color("d9fff3")
const BURN := Color("ff7a3c")
const CRITICAL := Color("ffd65c")
const CASH := Color("8ff08a")
const CELL := Color("7df0c8")
const COIN := Color("ffd65c")
const SHELL := Color("6fe07a")
const ORB := Color("9fe8ff")
const HURT := Color("ff5470")
const MIRE := Color("9be04a")
const WELL := Color("b07bff")
const ENEMY_COLOURS := {
	"drifter": Color("ff9a4d"), "dart": Color("ffe066"), "brute": Color("c07bff"),
	"spitter": Color("7be05a"), "boss": Color("ff4d6d"),
	"leech": Color("ff5ec4"), "splitter": Color("5aa9ff"), "shard": Color("5aa9ff"), "lancer": Color("e8f0ff"),
	"bulwark": Color("4de0d0"), "gremlin": Color("c8ff3d"), "herald": Color("ffc24d"), "dynamo": Color("7f8cff"),
}
const PIECE_TIME := 0.5
const FLOAT_TIME := 0.9
const BEAM_TIME := 0.25
const EFFECT_LIMIT := 150

var rules: TowerRules
var _stars: Array[Vector2] = []
var _pieces: Array[Dictionary] = [] # pos, velocity, colour, age
var _floats: Array[Dictionary] = [] # pos, text, colour, age
var _beams: Array[Dictionary] = [] # pos, kind, age
var _pulses: Array[Dictionary] = [] # pos, age
var _rings: Array[Dictionary] = [] # a bot starting: pos, age, size and colour
var _arcs: Array[Dictionary] = [] # from, to, age
var _blasts: Array[Dictionary] = [] # pos, age, size
var _time := 0.0
var _hurt := 0.0
var _near := 1.0 # things are drawn this much bigger when the view is further out


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 70:
		_stars.append(Vector2(rng.randf() * size.x, rng.randf() * size.y))


## Moves the effects on. The game calls this with the sped-up time.
func animate(delta: float) -> void:
	_time += delta
	_hurt = maxf(0.0, _hurt - delta)
	for list: Array in [_pieces, _floats, _beams, _pulses, _rings, _arcs, _blasts]:
		var lasts := PIECE_TIME if is_same(list, _pieces) or is_same(list, _rings) else FLOAT_TIME if is_same(list, _floats) else PIECE_TIME if is_same(list, _pulses) else BEAM_TIME
		for i in range(list.size() - 1, -1, -1):
			list[i]["age"] += delta
			if list[i]["age"] >= lasts:
				list.remove_at(i)
	for piece in _pieces:
		piece["pos"] += piece["velocity"] * delta
	queue_redraw()


## Adds effects for what just happened in the rules.
func add_effects() -> void:
	for from in rules.just_beams:
		_beams.append({"pos": from["pos"], "kind": from["kind"], "age": 0.0})
	for from in rules.just_pulsed:
		_pulses.append({"pos": from, "age": 0.0})
	for arc in rules.weapons.just_arcs:
		if _arcs.size() < EFFECT_LIMIT:
			_arcs.append({"from": arc["from"], "to": arc["to"], "age": 0.0})
	for at in rules.weapons.just_blasts:
		_blasts.append({"pos": at, "age": 0.0, "size": rules.weapons.blast_reach(rules)})
	for pop in rules.weapons.just_pops:
		_blasts.append({"pos": pop["pos"], "age": 0.0, "size": pop["size"]})
	for at in rules.just_blasts:
		_blasts.append({"pos": at, "age": 0.0, "size": rules.mine_reach()})
	for bot in rules.bots.just_started:
		_rings.append({"pos": rules.bots.place(rules, bot), "age": 0.0, "size": rules.bots.reach(rules, bot), "colour": GameSettings.TOWER_BOTS[bot]["colour"]})
	for hit in rules.just_hit:
		if hit["critical"]:
			_add_float(hit["pos"] + Vector2(0, -14), GameSettings.tower_number(hit["damage"]) + ("!!" if hit["super"] else "!"), CRITICAL)
	for kill in rules.just_killed:
		var colour: Color = ENEMY_COLOURS[kill["kind"]]
		var count := 24 if kill["kind"] == "boss" else 7
		for i in count:
			if _pieces.size() >= EFFECT_LIMIT:
				break
			var direction := Vector2.from_angle(TAU * i / count + randf())
			_pieces.append({"pos": kill["pos"], "velocity": direction * randf_range(40, 130), "colour": colour, "age": 0.0})
		_add_float(kill["pos"], "+$" + GameSettings.tower_number(maxf(1.0, kill["cash"])), CASH)
		if kill["coins"] > 0.0:
			_add_float(kill["pos"] + Vector2(0, 18), "+1 coin" if kill["coins"] < 2.0 else "+%d coins" % floori(kill["coins"]), COIN)
		if kill.get("cells", 0.0) > 0.0:
			_add_float(kill["pos"] + Vector2(0, 36), "+%s cells" % str(snappedf(kill["cells"], 0.1)).trim_suffix(".0"), CELL)


func _add_float(at: Vector2, text: String, colour: Color) -> void:
	if _floats.size() < EFFECT_LIMIT:
		_floats.append({"pos": at, "text": text, "colour": colour, "age": 0.0})


func flash_tower() -> void:
	_hurt = 0.15


func clear_effects() -> void:
	_pieces.clear()
	_floats.clear()
	_beams.clear()
	_pulses.clear()
	_rings.clear()
	_arcs.clear()
	_blasts.clear()
	_hurt = 0.0
	queue_redraw()


func _draw() -> void:
	var wide := rules.arena()
	_near = sqrt(wide)
	draw_rect(Rect2(size / 2.0 - size * wide / 2.0, size * wide), FLOOR)
	for star in _stars:
		draw_circle(size / 2.0 + (star - size / 2.0) * wide, 1.2 * wide, STAR)
	_draw_weapon_floor()
	_draw_ring()
	_draw_bots()
	for bolt in rules.bolts:
		var colour := CRITICAL if bolt["critical"] else BOLT
		var back: Vector2 = (bolt["from"] - bolt["pos"]).limit_length(14.0)
		draw_line(bolt["pos"], bolt["pos"] + back, Color(colour, 0.4), 4.0)
		draw_circle(bolt["pos"], 5.0 if bolt["critical"] else 3.5, colour)
	for spit in rules.spits:
		var spit_colour: Color = ENEMY_COLOURS[spit.get("kind", "spitter")]
		draw_circle(spit["pos"], 7.0, Color(spit_colour, 0.3))
		draw_circle(spit["pos"], 4.0, spit_colour)
	for pulse in _pulses:
		var spread: float = pulse["age"] / PIECE_TIME
		draw_arc(pulse["pos"], GameSettings.TOWER_HERALD_REACH * spread, 0, TAU, 40, Color(ENEMY_COLOURS["herald"], 0.8 * (1.0 - spread)), 3.0, true)
	for enemy in rules.enemies:
		_grow_at(enemy["pos"])
		_draw_enemy(enemy)
	draw_set_transform(Vector2.ZERO)
	for beam in _beams:
		var strength: float = 1.0 - beam["age"] / BEAM_TIME
		draw_line(beam["pos"], rules.centre(), Color(ENEMY_COLOURS[beam["kind"]], 0.35 * strength), 12.0)
		draw_line(beam["pos"], rules.centre(), Color(ENEMY_COLOURS[beam["kind"]], strength), 3.0)
	_draw_wall()
	_draw_weapon_shots()
	_grow_at(rules.centre())
	_draw_tower()
	draw_set_transform(Vector2.ZERO)
	if rules.weapons.is_on(rules, "aegis"):
		_draw_shell()
	if rules.is_super():
		draw_arc(rules.centre(), 33.0 + sin(_time * 8.0) * 2.0, 0, TAU, 40, Color(CRITICAL, 0.8), 3.0, true)
	if rules.guard_time > 0.0:
		draw_circle(rules.centre(), 38.0, Color(HURT if rules.demon_time > 0.0 else TOWER, 0.25 + 0.1 * sin(_time * 5.0)))
	if rules.cards.has("energy_shield") and rules.shield_wait <= 0.0:
		draw_arc(rules.centre(), 54.0, 0, TAU, 48, Color(ORB, 0.6), 2.0, true)
	if rules.ray_time > 0.0:
		var ray_end := rules.centre() + Vector2.from_angle(rules.ray_angle) * rules.value("range")
		draw_line(rules.centre(), ray_end, Color(HURT, 0.35), GameSettings.TOWER_RAY_WIDTH * 2.0, true)
		draw_line(rules.centre(), ray_end, Color.WHITE.lerp(HURT, 0.3), GameSettings.TOWER_RAY_WIDTH * 0.6, true)
	if rules.shock_shown > 0.0:
		var spread: float = 1.0 - rules.shock_shown / GameSettings.TOWER_SHOCK_SHOWN
		draw_arc(rules.centre(), maxf(1.0, rules.shock_reach() * spread), 0, TAU, 72, Color(ORB, 0.8 * (1.0 - spread) + 0.1), 6.0, true)
	for orb in rules.orbs():
		var colour: Color = ORB if orb["way"] >= 0 else COIN
		if orb["way"] != 0:
			draw_arc(rules.centre(), orb["reach"], orb["angle"] - 0.35 * orb["way"], orb["angle"], 16, Color(colour, 0.3), 4.0, true)
		draw_circle(orb["pos"], GameSettings.TOWER_ORB_SIZE + 4.0, Color(colour, 0.25))
		draw_circle(orb["pos"], GameSettings.TOWER_ORB_SIZE, colour)
	for at in rules.moonlet_positions():
		draw_circle(at, 8.0, Color(COIN, 0.25))
		draw_circle(at, 5.0, COIN)
	for small in rules.small_orbs:
		draw_circle(small["pos"], GameSettings.TOWER_SMALL_ORBS[2], ORB)
	for piece in _pieces:
		var fade: float = 1.0 - piece["age"] / PIECE_TIME
		draw_rect(Rect2(piece["pos"] - Vector2(2.5, 2.5), Vector2(5, 5)), Color(piece["colour"], fade))
	var font := get_theme_default_font()
	for entry in _floats:
		var fade: float = clampf(2.0 * (1.0 - entry["age"] / FLOAT_TIME), 0.0, 1.0)
		_grow_at(entry["pos"])
		var at: Vector2 = entry["pos"] + Vector2(-50, -24.0 * entry["age"])
		draw_string_outline(font, at, entry["text"], HORIZONTAL_ALIGNMENT_CENTER, 100, 15, 4, Color(FLOOR, fade))
		draw_string(font, at, entry["text"], HORIZONTAL_ALIGNMENT_CENTER, 100, 15, Color(entry["colour"], fade))
	draw_set_transform(Vector2.ZERO)


## Draws what comes next bigger, around this point.
func _grow_at(at: Vector2) -> void:
	draw_set_transform(at * (1.0 - _near), 0.0, Vector2.ONE * _near)


## Each bot: a little round machine, and the circle it works in while it's on.
func _draw_bots() -> void:
	var bots := rules.bots
	for ring in _rings:
		var spread: float = ring["age"] / PIECE_TIME
		draw_arc(ring["pos"], ring["size"] * spread, 0, TAU, 64, Color(ring["colour"], 0.9 * (1.0 - spread)), 4.0, true)
	for bot: String in bots.kit.own:
		if not bots.has(bot):
			continue
		var at := bots.place(rules, bot)
		var colour: Color = GameSettings.TOWER_BOTS[bot]["colour"]
		if bots.is_working(rules, bot):
			draw_circle(at, bots.reach(rules, bot), Color(colour, 0.07))
			draw_arc(at, bots.reach(rules, bot), 0, TAU, 64, Color(colour, 0.6), 2.0, true)
		if bots.kit.together.has(bot): # side by side
			at += Vector2.from_angle(TAU * bots.kit.together.find(bot) / bots.kit.together.size()) * 13.0
		_grow_at(at)
		draw_circle(at, 9.0, FLOOR)
		draw_arc(at, 9.0, 0, TAU, 20, colour, 2.0, true)
		draw_circle(at, 4.0, colour)
		for side in [-1.0, 1.0]:
			draw_line(at + Vector2(side * 9.0, 0), at + Vector2(side * 14.0, -5.0), colour, 2.0, true)
		draw_set_transform(Vector2.ZERO)


## The range ring.
func _draw_ring() -> void:
	var reach := rules.value("range")
	draw_circle(rules.centre(), reach, Color(RING, 0.07))
	draw_arc(rules.centre(), reach, 0, TAU, 96, Color(RING, 0.25), 6.0 * _near, true)
	draw_arc(rules.centre(), reach, 0, TAU, 96, Color(RING, 0.9), 1.8 * _near, true)


## The Wall: a ring of stones, with a bright line round it for its health. While
## it's broken, a faint line shows how far it's rebuilt.
func _draw_wall() -> void:
	if not rules.is_open("wall_health"):
		return
	var middle := rules.centre()
	var reach: float = GameSettings.TOWER_WALL_REACH - 4.0
	if rules.wall_left <= 0.0:
		var done: float = 1.0 - rules.wall_wait / rules.value("wall_rebuild")
		draw_arc(middle, reach, 0, TAU, 48, Color(TOWER, 0.12), 2.0, true)
		draw_arc(middle, reach, -PI / 2, -PI / 2 + TAU * clampf(done, 0.0, 1.0), 48, Color(TOWER, 0.35), 2.0, true)
		return
	var left := clampf(rules.wall_left / rules.wall_full(), 0.0, 1.0)
	for i in 20:
		draw_arc(middle, reach, TAU * i / 20 + 0.03, TAU * (i + 1) / 20 - 0.03, 4, Color(TOWER.darkened(0.45), 0.95), 8.0, true)
	draw_arc(middle, reach + 5.0, -PI / 2, -PI / 2 + TAU * left, 48, Color.WHITE if rules.wall_guard > 0.0 else TOWER, 2.5, true)


## The tower from above: an eight-sided keep with corner turrets and a bright core.
func _draw_tower() -> void:
	var middle := rules.centre()
	var colour := HURT if _hurt > 0.0 else TOWER if rules.weapons.gold(rules) <= 1.0 else COIN
	var radius := GameSettings.TOWER_RADIUS
	draw_circle(middle, radius + 12.0, Color(colour, 0.08))
	_draw_shape(_polygon(middle, radius, 8, PI / 8), colour)
	for i in 4:
		draw_circle(middle + Vector2.from_angle(PI / 4 + i * PI / 2) * radius, 5.0, FLOOR)
		draw_arc(middle + Vector2.from_angle(PI / 4 + i * PI / 2) * radius, 5.0, 0, TAU, 12, colour, 2.0, true)
	draw_circle(middle, 7.0 + sin(_time * 4.0), Color(colour, 0.35))
	draw_circle(middle, 4.5, Color.WHITE.lerp(colour, 0.3))


## Marks on the floor from ultimate weapons, under everything else.
func _draw_weapon_floor() -> void:
	var weapons := rules.weapons
	var middle := rules.centre()
	if weapons.field_on(rules):
		var reach := weapons.field_reach(rules)
		draw_circle(middle, reach, Color(ORB, 0.1))
		for i in 12: # a clock face
			var tick := Vector2.from_angle(TAU * i / 12)
			draw_line(middle + tick * (reach - 14.0), middle + tick * reach, Color(ORB, 0.7), 3.0, true)
		draw_line(middle, middle + Vector2.from_angle(_time * 0.6) * reach * 0.85, Color(ORB, 0.35), 3.0, true)
	if weapons.time_left("mire") > 0.0 and weapons.is_on(rules, "mire"):
		var reach := weapons.mire_reach(rules)
		draw_circle(middle, reach, Color(MIRE, 0.2))
		for i in 9:
			var at := middle + Vector2.from_angle(i * 2.4) * reach * (0.35 + 0.07 * i)
			draw_arc(at, 4.0 + 5.0 * fposmod(_time * 0.7 + i * 0.37, 1.0), 0, TAU, 12, Color(MIRE, 0.7), 1.5, true)
	for at in weapons.wells(rules):
		var reach := weapons.well_reach(rules)
		draw_circle(at, reach, Color(WELL, 0.1))
		for i in 4:
			var ring := reach * fposmod(1.0 - _time * 0.5 + i / 4.0, 1.0)
			draw_arc(at, ring, _time + i, _time + i + 4.5, 28, Color(WELL, 0.5), 2.0, true)
		draw_circle(at, 13.0, Color.BLACK)
		draw_arc(at, 13.0, 0, TAU, 24, WELL, 2.5, true)
	if weapons.is_on(rules, "lights"):
		var half := deg_to_rad(weapons.amount(rules, "lights", "angle")) / 2.0
		for turn in weapons.light_angles(rules):
			var beam := PackedVector2Array([middle])
			for i in 9:
				beam.append(middle + Vector2.from_angle(turn - half + half * i / 4.0) * 480.0 * rules.arena())
			draw_colored_polygon(beam, Color(CRITICAL, 0.09))
			draw_line(middle, beam[1], Color(CRITICAL, 0.25), 1.5, true)
			draw_line(middle, beam[9], Color(CRITICAL, 0.25), 1.5, true)


## Missiles, mines, lightning and waves, over the enemies.
func _draw_weapon_shots() -> void:
	var weapons := rules.weapons
	for mine in rules.land_mines:
		var at: Vector2 = mine["pos"]
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(7, 0), at + Vector2(0, 7), at + Vector2(-7, 0)]), CASH.darkened(0.55))
		draw_circle(at, 2.5 if mine["time"] > 2.0 or fmod(mine["time"], 0.3) > 0.15 else 4.0, CASH)
	for each: Dictionary in weapons.state["mines"]:
		var mine := weapons.mine_at(rules, each)
		draw_circle(mine, 7.0, FLOOR)
		draw_arc(mine, 7.0, 0, TAU, 14, HURT, 2.0, true)
		draw_circle(mine, 2.5 + sin(_time * 6.0), HURT)
	for seeker in weapons.seekers:
		var facing: float = 0.0 if seeker["target"].is_empty() else (seeker["target"]["pos"] - seeker["pos"]).angle()
		draw_line(seeker["pos"], seeker["pos"] - Vector2.from_angle(facing) * 13.0, Color(CASH, 0.4), 5.0, true)
		draw_circle(seeker["pos"], 4.0, CASH)
	for ring: float in weapons.state["mark_rings"]:
		draw_arc(rules.centre(), ring, 0, TAU, 64, Color(COIN, 0.6), 2.5, true)
	if weapons.state["ring"] > 0.0:
		var tint := Color("5aa9ff") if weapons.state["stored"] > 1 else HURT # blue when it holds more than one use
		draw_arc(rules.centre(), weapons.state["ring"], 0, TAU, 72, Color(tint, 0.3), 14.0, true)
		draw_arc(rules.centre(), weapons.state["ring"], 0, TAU, 72, tint, 4.0, true)
	for arc in _arcs:
		var fade: float = 1.0 - arc["age"] / BEAM_TIME
		var across: Vector2 = (arc["to"] - arc["from"]).orthogonal().normalized() * 9.0
		var bolt := PackedVector2Array([arc["from"], arc["from"].lerp(arc["to"], 0.3) + across, arc["from"].lerp(arc["to"], 0.6) - across, arc["to"]])
		if arc["from"].distance_to(arc["to"]) > 1.0:
			draw_polyline(bolt, Color(ORB, 0.35 * fade), 7.0, true)
			draw_polyline(bolt, Color(ORB, fade), 2.5, true)
	for blast in _blasts:
		var spread: float = blast["age"] / BEAM_TIME
		draw_circle(blast["pos"], blast["size"] * spread, Color(CRITICAL, 0.45 * (1.0 - spread)))


## The Aegis: two eight-sided shells turning against each other, brighter each
## time it gets stronger.
func _draw_shell() -> void:
	var strength := minf(0.95, 0.45 + 0.1 * rules.weapons.state["charges"])
	draw_circle(rules.centre(), 46.0, Color(SHELL, 0.1 * strength))
	var outer := _polygon(rules.centre(), 48.0, 8, _time * 0.5)
	var inner := _polygon(rules.centre(), 42.0, 8, -_time * 0.5)
	for i in 8:
		draw_line(outer[i], outer[(i + 1) % 8], Color(SHELL, strength), 2.5, true)
		draw_line(inner[i], inner[(i + 1) % 8], Color(SHELL, 0.5 * strength), 1.5, true)


func _draw_enemy(enemy: Dictionary) -> void:
	var at: Vector2 = enemy["pos"]
	var radius: float = enemy["size"]
	var colour: Color = Color.WHITE if enemy["flash"] > 0.0 else ENEMY_COLOURS[enemy["kind"]]
	var facing := (rules.centre() - at).angle()
	if enemy.has("shocked"): # by Storm arc
		draw_arc(at, radius + 6.0, _time * 5.0, _time * 5.0 + 1.6, 8, Color("7df0ff"), 2.0, true)
		draw_arc(at, radius + 6.0, _time * 5.0 + PI, _time * 5.0 + PI + 1.6, 8, Color("7df0ff"), 2.0, true)
	match enemy["kind"]:
		"dart":
			_draw_shape(PackedVector2Array([
				at + Vector2(radius * 1.4, 0).rotated(facing), at + Vector2(-radius, radius * 0.8).rotated(facing),
				at + Vector2(-radius * 0.4, 0).rotated(facing), at + Vector2(-radius, -radius * 0.8).rotated(facing)]), colour)
		"brute":
			_draw_shape(_polygon(at, radius, 6, facing), colour)
			_draw_shape(_polygon(at, radius * 0.5, 6, facing), colour)
		"spitter":
			_draw_shape(_polygon(at, radius, 3, facing + PI), colour)
			draw_circle(at, 3.0, colour)
		"leech": # a fat crescent with its open side to the tower
			var crescent := PackedVector2Array()
			for i in 13:
				crescent.append(at + Vector2.from_angle(facing + PI * 0.3 + PI * 1.4 * i / 12) * radius)
			for i in 9:
				crescent.append(at + (Vector2.from_angle(facing + PI * 1.55 - PI * 1.1 * i / 8) * radius * 0.6 + Vector2.from_angle(facing) * radius * 0.25))
			_draw_shape(crescent, colour)
		"splitter": # a shell packed with three Shards
			_draw_shape(_polygon(at, radius, 9, _time * 0.4), colour)
			for i in 3:
				_draw_shape(_polygon(at + Vector2.from_angle(_time * 0.4 + TAU * i / 3) * radius * 0.5, radius * 0.3, 3, _time), colour)
		"bulwark": # a round shield in its field
			draw_circle(at, GameSettings.TOWER_BULWARK_REACH / _near, Color(colour, 0.08))
			draw_arc(at, GameSettings.TOWER_BULWARK_REACH / _near, 0, TAU, 48, Color(colour, 0.45), 1.5, true)
			_draw_shape(_polygon(at, radius, 10, facing), colour)
			draw_line(at + Vector2(0, -radius * 0.6).rotated(facing), at + Vector2(0, radius * 0.6).rotated(facing), colour, 3.0, true)
		"gremlin": # a spiky imp with two eyes
			var spikes := PackedVector2Array()
			for i in 14:
				spikes.append(at + Vector2.from_angle(facing + TAU * i / 14) * (radius if i % 2 == 0 else radius * 0.6))
			_draw_shape(spikes, colour)
			for side in [-1, 1]:
				draw_circle(at + Vector2(radius * 0.3, radius * 0.25 * side).rotated(facing), 2.5, colour)
		"herald": # a pennant in a ring
			draw_arc(at, radius, 0, TAU, 32, colour, 2.0, true)
			_draw_shape(PackedVector2Array([at + Vector2(-radius * 0.4, -radius * 0.6), at + Vector2(radius * 0.7, -radius * 0.2), at + Vector2(-radius * 0.4, radius * 0.2)]), colour)
			draw_line(at + Vector2(-radius * 0.4, -radius * 0.6), at + Vector2(-radius * 0.4, radius * 0.7), colour, 2.5, true)
		"dynamo": # a core with three turning coils
			_draw_shape(_polygon(at, radius * 0.45, 8, 0.0), colour)
			for i in 3:
				draw_arc(at, radius, _time * 2.0 + TAU * i / 3, _time * 2.0 + TAU * i / 3 + 1.4, 12, colour, 4.0, true)
		"shard":
			_draw_shape(_polygon(at, radius, 3, _time * 2.0), colour)
		"lancer": # a long needle that glows brighter as it charges
			_draw_shape(PackedVector2Array([
				at + Vector2(radius * 1.7, 0).rotated(facing), at + Vector2(0, radius * 0.45).rotated(facing),
				at + Vector2(-radius, 0).rotated(facing), at + Vector2(0, -radius * 0.45).rotated(facing)]), colour)
			var charge: float = 1.0 - enemy["hit_timer"] / GameSettings.TOWER_ENEMIES["lancer"]["hit_time"]
			draw_circle(at + Vector2(radius * 1.7, 0).rotated(facing), 6.0 * clampf(charge, 0.0, 1.0), Color(colour, 0.7))
		"boss":
			if enemy.get("held", 0.0) > 0.0:
				for i in 4: # the Energy net
					draw_arc(at, radius * (0.6 + 0.25 * i), 0, TAU, 8, Color(ORB, 0.6), 1.5, true)
			var points := PackedVector2Array()
			for i in 16:
				points.append(at + Vector2.from_angle(_time * 0.5 + TAU * i / 16) * (radius if i % 2 == 0 else radius * 0.72))
			_draw_shape(points, colour)
			_draw_shape(_polygon(at, radius * 0.4, 4, -_time), colour)
		_:
			_draw_shape(_polygon(at, radius, 4, _time * 0.8), colour)
	if enemy.get("burn_left", 0.0) > 0.0: # by the Ember bot
		for i in 3:
			draw_circle(at + Vector2.from_angle(_time * 3.0 + TAU * i / 3) * radius * 0.8, 2.5 + sin(_time * 9.0 + i), BURN)
	if enemy.get("slow_left", 0.0) > 0.0: # by the Static bot
		draw_arc(at, radius + 3.0, _time * 4.0, _time * 4.0 + 1.6, 8, ORB, 2.0, true)
	if enemy.has("doomed"): # by Grim notice: a cross over it
		for side in [1, -1]:
			draw_line(at + Vector2(-5, -5 * side), at + Vector2(5, 5 * side), HURT, 2.5, true)
	if enemy["health"] < enemy["max_health"]:
		var width := radius * 2.0
		var corner := at + Vector2(-radius, -radius - 9.0)
		draw_rect(Rect2(corner, Vector2(width, 3)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(corner, Vector2(width * clampf(enemy["health"] / enemy["max_health"], 0.0, 1.0), 3)), ENEMY_COLOURS[enemy["kind"]])


func _polygon(middle: Vector2, radius: float, sides: int, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in sides:
		points.append(middle + Vector2.from_angle(turn + TAU * i / sides) * radius)
	return points


## A dark shape with a bright outline and a soft glow round it.
func _draw_shape(points: PackedVector2Array, colour: Color) -> void:
	draw_colored_polygon(points, FLOOR.lerp(colour, 0.18))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(colour, 0.25), 7.0, true)
	draw_polyline(outline, colour, 2.0, true)
