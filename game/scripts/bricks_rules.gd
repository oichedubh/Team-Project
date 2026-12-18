class_name BricksRules
extends RefCounted
## The rules of Brick Smash, with no drawing or sound, so the tests can play it
## frame by frame. bricks_game.gd owns one of these and calls step() every frame.
##
## Positions are pixels inside the play area: (0, 0) is its top-left corner,
## the side and top edges are walls, and the bottom is open. Each ball is moved
## in small slices each frame so a fast ball can't skip through a brick.
##
## Power-ups: a broken brick sometimes drops a capsule. Catching it with the
## paddle turns on that power (GameSettings.BRICKS_POWERS).

## What happened during a step, for the game screen to react to.
enum Event { WALL, PADDLE, BRICK_HIT, BRICK_BROKEN, BALL_LOST, LEVEL_CLEARED, GAME_OVER, POWER_DROPPED, POWER_CAUGHT, CAUGHT_BALL }

var field := GameSettings.BRICKS_FIELD
var paddle_x := 0.0 # centre of the paddle
var paddle_size := GameSettings.BRICKS_PADDLE_SIZE
## The balls in play, each {"pos": Vector2, "vel": Vector2}. There is always
## at least one until the game is over. The first is "the" ball.
var balls: Array[Dictionary] = []
var ball_on_paddle := true # the first ball is waiting to be launched
var radius := GameSettings.BRICKS_BALL_RADIUS
## Each brick is {"rect": Rect2, "row": int, "rows": int, "hits": int (left to break it), "tough": bool}.
var bricks: Array[Dictionary] = []
## Falling capsules, each {"pos": Vector2 (centre), "kind": String}.
var drops: Array[Dictionary] = []
## Seconds left on each timed power that is on, by kind ("wide", "slow", "catch").
var power_time := {}
var level := 1
var level_name := ""
var score := 0
var lives := GameSettings.BRICKS_LIVES
var paddle_hits := 0 # this life, for speeding the ball up
var over := false
var power_chance := GameSettings.BRICKS_POWER_CHANCE
var rng := RandomNumberGenerator.new()
## Bricks broken in the last step, so the board can show them shattering.
var just_broken: Array[Dictionary] = []
## Power kinds caught in the last step, so the screen can name them.
var just_caught: Array[String] = []
# How far from the paddle's centre a caught ball sits.
var _catch_offset := 0.0

## The first ball's centre and speed, for code that only cares about one ball.
var ball: Vector2:
	get:
		return balls[0]["pos"] if not balls.is_empty() else Vector2.ZERO
	set(value):
		if not balls.is_empty():
			balls[0]["pos"] = value
var velocity: Vector2:
	get:
		return balls[0]["vel"] if not balls.is_empty() else Vector2.ZERO
	set(value):
		if not balls.is_empty():
			balls[0]["vel"] = value


func _init() -> void:
	rng.randomize()
	new_game()


func new_game() -> void:
	score = 0
	lives = GameSettings.BRICKS_LIVES
	over = false
	start_level(1)


## Lays out a level's bricks and puts the ball back on the paddle.
func start_level(number: int) -> void:
	level = number
	var layout: Dictionary = GameSettings.BRICKS_LEVELS[(number - 1) % GameSettings.BRICKS_LEVELS.size()]
	level_name = layout["name"]
	bricks.clear()
	var rows: Array = layout["rows"]
	var size := GameSettings.BRICKS_SIZE
	var gap := GameSettings.BRICKS_GAP
	var width := GameSettings.BRICKS_COLUMNS * size.x + (GameSettings.BRICKS_COLUMNS - 1) * gap
	var left := (field.x - width) / 2.0
	for row in rows.size():
		var line: String = rows[row]
		for column in mini(line.length(), GameSettings.BRICKS_COLUMNS):
			var kind := line[column]
			if kind == ".":
				continue
			var tough := kind == "2"
			bricks.append({
				"rect": Rect2(left + column * (size.x + gap), GameSettings.BRICKS_TOP + row * (size.y + gap), size.x, size.y),
				"row": row,
				"rows": rows.size(),
				"hits": GameSettings.BRICKS_TOUGH_HITS if tough else 1,
				"tough": tough,
			})
	paddle_x = field.x / 2.0
	_reset_ball()


func paddle_rect() -> Rect2:
	return Rect2(paddle_x - paddle_size.x / 2.0, GameSettings.BRICKS_PADDLE_Y, paddle_size.x, paddle_size.y)


func speed() -> float:
	return GameSettings.bricks_ball_speed(level, paddle_hits)


func has_power(kind: String) -> bool:
	return power_time.get(kind, 0.0) > 0.0


## Points for breaking a brick: more the higher up it sits, and tough ones count double.
static func points_for(brick: Dictionary) -> int:
	var from_bottom: int = brick["rows"] - brick["row"]
	return from_bottom * GameSettings.BRICKS_ROW_POINTS * (2 if brick["tough"] else 1)


## Moves the paddle to a spot (its centre), kept inside the walls.
func set_paddle_x(x: float) -> void:
	paddle_x = clampf(x, paddle_size.x / 2.0, field.x - paddle_size.x / 2.0)
	if ball_on_paddle:
		_sit_on_paddle()


## Moves the paddle left (-1) or right (1) for this long.
func move_paddle(direction: float, delta: float) -> void:
	if direction != 0.0:
		set_paddle_x(paddle_x + direction * GameSettings.BRICKS_PADDLE_SPEED * delta)


## Sends the ball off the paddle. A new ball leans away from the nearer wall;
## a caught ball goes off at the angle of the spot where it was caught.
func launch() -> bool:
	if not ball_on_paddle or over:
		return false
	ball_on_paddle = false
	if _catch_offset != 0.0:
		velocity = _paddle_bounce(paddle_x + _catch_offset)
	else:
		var lean := 1.0 if paddle_x <= field.x / 2.0 else -1.0
		var angle := deg_to_rad(GameSettings.BRICKS_LAUNCH_ANGLE) * lean
		velocity = Vector2(sin(angle), -cos(angle)) * speed()
	_catch_offset = 0.0
	return true


## Moves everything on by delta seconds and says what happened, in order.
func step(delta: float) -> Array[Event]:
	var events: Array[Event] = []
	just_broken.clear()
	just_caught.clear()
	if over:
		return events
	_tick_powers(delta)
	_move_drops(delta, events)
	# During "Slow ball" the balls move as if less time had passed.
	var ball_delta := delta * (GameSettings.BRICKS_SLOW_SCALE if has_power("slow") else 1.0)
	var i := 0
	while i < balls.size():
		if i == 0 and ball_on_paddle:
			i += 1
			continue
		var b: Dictionary = balls[i]
		var slices := maxi(1, ceili((b["vel"] as Vector2).length() * ball_delta / (radius * 0.5)))
		var dt := ball_delta / slices
		var fell := false
		for s in slices:
			var result := _move_slice(b, dt, events)
			if result == "fell":
				fell = true
				break
			if result == "caught" or bricks.is_empty():
				break
		if fell:
			balls.remove_at(i)
			if balls.is_empty():
				_lose_ball(events)
				return events
			if i == 0:
				# The next ball becomes the first, so it can't be waiting on the paddle.
				ball_on_paddle = false
			continue
		if bricks.is_empty():
			score += GameSettings.BRICKS_LEVEL_BONUS * level
			events.append(Event.LEVEL_CLEARED)
			return events
		i += 1
	return events


## Moves one ball a small slice. Returns "fell" if it dropped out of the
## bottom, "caught" if the paddle caught it, otherwise "".
func _move_slice(b: Dictionary, dt: float, events: Array[Event]) -> String:
	var pos: Vector2 = b["pos"]
	var vel: Vector2 = b["vel"]
	# Across first, then up or down, so each bounce knows which way to flip.
	pos.x += vel.x * dt
	if pos.x - radius < 0.0:
		pos.x = radius
		vel.x = absf(vel.x)
		events.append(Event.WALL)
	elif pos.x + radius > field.x:
		pos.x = field.x - radius
		vel.x = -absf(vel.x)
		events.append(Event.WALL)
	elif _hit_brick(pos, events):
		pos.x -= vel.x * dt
		vel.x = -vel.x

	var result := ""
	pos.y += vel.y * dt
	if pos.y - radius < 0.0:
		pos.y = radius
		vel.y = absf(vel.y)
		events.append(Event.WALL)
	elif _hit_brick(pos, events):
		pos.y -= vel.y * dt
		vel.y = -vel.y
	elif vel.y > 0.0 and _touches(pos, paddle_rect()):
		paddle_hits += 1
		pos.y = GameSettings.BRICKS_PADDLE_Y - radius
		if has_power("catch") and balls.size() == 1:
			# "Catch": the ball sticks where it landed until launched again.
			ball_on_paddle = true
			_catch_offset = clampf(pos.x - paddle_x, -paddle_size.x / 2.0, paddle_size.x / 2.0)
			if _catch_offset == 0.0:
				_catch_offset = 0.01 # still counts as caught, so it goes straight up
			vel = Vector2.ZERO
			pos.x = paddle_x + _catch_offset
			events.append(Event.CAUGHT_BALL)
			result = "caught"
		else:
			vel = _paddle_bounce(pos.x)
			events.append(Event.PADDLE)
	elif pos.y - radius > field.y:
		result = "fell"
	b["pos"] = pos
	b["vel"] = vel
	return result


## Hits the first brick the ball now overlaps, if any. Returns true on a hit.
func _hit_brick(pos: Vector2, events: Array[Event]) -> bool:
	for i in bricks.size():
		var brick: Dictionary = bricks[i]
		if not _touches(pos, brick["rect"]):
			continue
		brick["hits"] -= 1
		if brick["hits"] <= 0:
			score += points_for(brick)
			just_broken.append(brick)
			bricks.remove_at(i)
			events.append(Event.BRICK_BROKEN)
			_maybe_drop((brick["rect"] as Rect2).get_center(), events)
		else:
			events.append(Event.BRICK_HIT)
		return true
	return false


## True if a ball (a circle) at pos overlaps this rectangle.
func _touches(pos: Vector2, rect: Rect2) -> bool:
	var nearest := Vector2(clampf(pos.x, rect.position.x, rect.end.x), clampf(pos.y, rect.position.y, rect.end.y))
	return pos.distance_squared_to(nearest) < radius * radius


## Off the paddle's middle the ball goes straight up; nearer an edge it goes
## out at a steeper angle that way, so the player can aim.
func _paddle_bounce(x: float) -> Vector2:
	var offset := clampf((x - paddle_x) / (paddle_size.x / 2.0), -1.0, 1.0)
	var angle := deg_to_rad(GameSettings.BRICKS_MAX_BOUNCE_ANGLE) * offset
	return Vector2(sin(angle), -cos(angle)) * speed()


# --- Power-ups ---

## Sometimes drops a capsule from a broken brick.
func _maybe_drop(at: Vector2, events: Array[Event]) -> void:
	if drops.size() >= GameSettings.BRICKS_POWER_MAX_FALLING or rng.randf() >= power_chance:
		return
	drops.append({"pos": at, "kind": pick_power()})
	events.append(Event.POWER_DROPPED)


## A random power kind, using the weights in GameSettings.BRICKS_POWERS.
func pick_power() -> String:
	var total := 0
	for kind in GameSettings.BRICKS_POWERS:
		total += GameSettings.BRICKS_POWERS[kind]["weight"]
	var roll := rng.randi_range(1, total)
	for kind in GameSettings.BRICKS_POWERS:
		roll -= GameSettings.BRICKS_POWERS[kind]["weight"]
		if roll <= 0:
			return kind
	return "wide"


static func drop_rect(pos: Vector2) -> Rect2:
	var size := GameSettings.BRICKS_POWER_SIZE
	return Rect2(pos - size / 2.0, size)


func _move_drops(delta: float, events: Array[Event]) -> void:
	var paddle := paddle_rect()
	var i := 0
	while i < drops.size():
		var drop: Dictionary = drops[i]
		drop["pos"] += Vector2(0, GameSettings.BRICKS_POWER_FALL_SPEED * delta)
		if drop_rect(drop["pos"]).intersects(paddle):
			drops.remove_at(i)
			apply_power(drop["kind"])
			events.append(Event.POWER_CAUGHT)
		elif drop_rect(drop["pos"]).position.y > field.y:
			drops.remove_at(i)
		else:
			i += 1


## Turns a power on (catching a capsule calls this).
func apply_power(kind: String) -> void:
	score += GameSettings.BRICKS_POWER_POINTS
	just_caught.append(kind)
	var seconds: float = GameSettings.BRICKS_POWERS[kind]["seconds"]
	if seconds > 0.0:
		power_time[kind] = seconds # catching another one starts the time again
	match kind:
		"wide":
			_set_paddle_width(GameSettings.BRICKS_PADDLE_SIZE.x * GameSettings.BRICKS_WIDE_SCALE)
		"multi":
			_split_balls()
		"life":
			lives = mini(lives + 1, GameSettings.BRICKS_MAX_LIVES)


func _tick_powers(delta: float) -> void:
	for kind in power_time.keys():
		power_time[kind] -= delta
		if power_time[kind] <= 0.0:
			power_time.erase(kind)
			if kind == "wide":
				_set_paddle_width(GameSettings.BRICKS_PADDLE_SIZE.x)
			elif kind == "catch" and ball_on_paddle and _catch_offset != 0.0:
				launch() # don't leave a caught ball stuck once Catch runs out


func _set_paddle_width(width: float) -> void:
	paddle_size.x = width
	set_paddle_x(paddle_x) # keeps it inside the walls


## "Three balls": two more balls fly off from the first, angled either side.
## A ball still waiting on the paddle is launched first.
func _split_balls() -> void:
	if ball_on_paddle:
		launch()
	var source: Dictionary = balls[0]
	var spread := deg_to_rad(GameSettings.BRICKS_MULTI_SPREAD)
	for side in [-1.0, 1.0]:
		var vel: Vector2 = (source["vel"] as Vector2).rotated(spread * side)
		if vel.y > -speed() * 0.3:
			vel.y = -absf(vel.y) - speed() * 0.3 # never flat or downwards straight away
		balls.append({"pos": source["pos"], "vel": vel.normalized() * (source["vel"] as Vector2).length()})


func _lose_ball(events: Array[Event]) -> void:
	lives -= 1
	events.append(Event.BALL_LOST)
	if lives <= 0:
		over = true
		events.append(Event.GAME_OVER)
	else:
		_reset_ball()


## One ball back on the paddle, with no powers or capsules left over.
func _reset_ball() -> void:
	drops.clear()
	power_time.clear()
	paddle_size = GameSettings.BRICKS_PADDLE_SIZE
	paddle_x = clampf(paddle_x, paddle_size.x / 2.0, field.x - paddle_size.x / 2.0)
	paddle_hits = 0
	_catch_offset = 0.0
	balls.clear()
	balls.append({"pos": Vector2.ZERO, "vel": Vector2.ZERO})
	ball_on_paddle = true
	_sit_on_paddle()


func _sit_on_paddle() -> void:
	ball = Vector2(paddle_x + _catch_offset, GameSettings.BRICKS_PADDLE_Y - radius - 1.0)
