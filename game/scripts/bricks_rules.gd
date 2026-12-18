class_name BricksRules
extends RefCounted
## The rules of Brick Smash, with no drawing or sound, so the tests can play it
## frame by frame. bricks_game.gd owns one of these and calls step() every frame.
##
## Positions are pixels inside the play area: (0, 0) is its top-left corner,
## the side and top edges are walls, and the bottom is open. The ball is moved
## in small slices each frame so a fast ball can't skip through a brick.

## What happened during a step, for the game screen to react to.
enum Event { WALL, PADDLE, BRICK_HIT, BRICK_BROKEN, BALL_LOST, LEVEL_CLEARED, GAME_OVER }

var field := GameSettings.BRICKS_FIELD
var paddle_x := 0.0 # centre of the paddle
var paddle_size := GameSettings.BRICKS_PADDLE_SIZE
var ball := Vector2.ZERO # centre of the ball
var velocity := Vector2.ZERO # pixels a second
var ball_on_paddle := true # waiting to be launched
var radius := GameSettings.BRICKS_BALL_RADIUS
## Each brick is {"rect": Rect2, "row": int, "hits": int (left to break it), "tough": bool}.
var bricks: Array[Dictionary] = []
var level := 1
var level_name := ""
var score := 0
var lives := GameSettings.BRICKS_LIVES
var paddle_hits := 0 # this life, for speeding the ball up
var over := false
## Bricks broken in the last step, so the board can show them shattering.
var just_broken: Array[Dictionary] = []


func _init() -> void:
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
	_ball_to_paddle()


func paddle_rect() -> Rect2:
	return Rect2(paddle_x - paddle_size.x / 2.0, GameSettings.BRICKS_PADDLE_Y, paddle_size.x, paddle_size.y)


func speed() -> float:
	return GameSettings.bricks_ball_speed(level, paddle_hits)


## Points for breaking a brick: more the higher up it sits, and tough ones count double.
static func points_for(brick: Dictionary) -> int:
	var from_bottom: int = brick["rows"] - brick["row"]
	return from_bottom * GameSettings.BRICKS_ROW_POINTS * (2 if brick["tough"] else 1)


## Moves the paddle to a spot (its centre), kept inside the walls.
func set_paddle_x(x: float) -> void:
	paddle_x = clampf(x, paddle_size.x / 2.0, field.x - paddle_size.x / 2.0)
	if ball_on_paddle:
		_ball_to_paddle()


## Moves the paddle left (-1) or right (1) for this long.
func move_paddle(direction: float, delta: float) -> void:
	if direction != 0.0:
		set_paddle_x(paddle_x + direction * GameSettings.BRICKS_PADDLE_SPEED * delta)


## Sends the ball off the paddle, leaning away from the nearer wall.
func launch() -> bool:
	if not ball_on_paddle or over:
		return false
	ball_on_paddle = false
	var lean := 1.0 if paddle_x <= field.x / 2.0 else -1.0
	var angle := deg_to_rad(GameSettings.BRICKS_LAUNCH_ANGLE) * lean
	velocity = Vector2(sin(angle), -cos(angle)) * speed()
	return true


## Moves the ball on by delta seconds and says what happened, in order.
func step(delta: float) -> Array[Event]:
	var events: Array[Event] = []
	just_broken.clear()
	if over or ball_on_paddle:
		return events
	# Slices short enough that the ball never moves more than half its radius at once.
	var slices := maxi(1, ceili(velocity.length() * delta / (radius * 0.5)))
	var dt := delta / slices
	for i in slices:
		_move_slice(dt, events)
		if ball_on_paddle or over or events.has(Event.LEVEL_CLEARED):
			break
	return events


func _move_slice(dt: float, events: Array[Event]) -> void:
	# Across first, then up or down, so each bounce knows which way to flip.
	ball.x += velocity.x * dt
	if ball.x - radius < 0.0:
		ball.x = radius
		velocity.x = absf(velocity.x)
		events.append(Event.WALL)
	elif ball.x + radius > field.x:
		ball.x = field.x - radius
		velocity.x = -absf(velocity.x)
		events.append(Event.WALL)
	elif _hit_brick(events):
		ball.x -= velocity.x * dt
		velocity.x = -velocity.x

	ball.y += velocity.y * dt
	if ball.y - radius < 0.0:
		ball.y = radius
		velocity.y = absf(velocity.y)
		events.append(Event.WALL)
	elif _hit_brick(events):
		ball.y -= velocity.y * dt
		velocity.y = -velocity.y
	elif velocity.y > 0.0 and _touches(paddle_rect()):
		_bounce_off_paddle()
		events.append(Event.PADDLE)
	elif ball.y - radius > field.y:
		_lose_ball(events)
		return

	if bricks.is_empty():
		score += GameSettings.BRICKS_LEVEL_BONUS * level
		events.append(Event.LEVEL_CLEARED)


## Hits the first brick the ball now overlaps, if any. Returns true on a hit.
func _hit_brick(events: Array[Event]) -> bool:
	for i in bricks.size():
		var brick: Dictionary = bricks[i]
		if not _touches(brick["rect"]):
			continue
		brick["hits"] -= 1
		if brick["hits"] <= 0:
			score += points_for(brick)
			just_broken.append(brick)
			bricks.remove_at(i)
			events.append(Event.BRICK_BROKEN)
		else:
			events.append(Event.BRICK_HIT)
		return true
	return false


## True if the ball (a circle) overlaps this rectangle.
func _touches(rect: Rect2) -> bool:
	var nearest := Vector2(clampf(ball.x, rect.position.x, rect.end.x), clampf(ball.y, rect.position.y, rect.end.y))
	return ball.distance_squared_to(nearest) < radius * radius


## Off the paddle's middle the ball goes straight up; nearer an edge it goes
## out at a steeper angle that way, so the player can aim.
func _bounce_off_paddle() -> void:
	paddle_hits += 1
	var offset := clampf((ball.x - paddle_x) / (paddle_size.x / 2.0), -1.0, 1.0)
	var angle := deg_to_rad(GameSettings.BRICKS_MAX_BOUNCE_ANGLE) * offset
	velocity = Vector2(sin(angle), -cos(angle)) * speed()
	ball.y = GameSettings.BRICKS_PADDLE_Y - radius


func _lose_ball(events: Array[Event]) -> void:
	lives -= 1
	events.append(Event.BALL_LOST)
	if lives <= 0:
		over = true
		events.append(Event.GAME_OVER)
	else:
		_ball_to_paddle()


func _ball_to_paddle() -> void:
	ball_on_paddle = true
	paddle_hits = 0
	velocity = Vector2.ZERO
	ball = Vector2(paddle_x, GameSettings.BRICKS_PADDLE_Y - radius - 1.0)
