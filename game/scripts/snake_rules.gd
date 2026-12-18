class_name SnakeRules
extends RefCounted
## The rules of Snake, with no drawing or sound, so the tests can play it
## square by square. snake_game.gd owns one of these and calls step() on a
## timer, and advance() every frame for the bonus fruit's countdown.
##
## The board is a grid of squares; (0, 0) is the top-left. The snake is a list
## of squares, head first. Each step the head moves one square in its
## direction and the tail follows, unless it has just eaten something, in which
## case the tail stays put and the snake is one square longer.

## What a step did, for the game screen to react to.
enum Result { MOVED, ATE, ATE_BONUS, CRASHED, FILLED_BOARD, CLEARED }

var columns: int
var rows: int
var body: Array[Vector2i] = [] # head first
var direction := Vector2i.RIGHT
var apple := Vector2i(-1, -1)
var apples_eaten := 0 # apples and bonus fruit eaten; sets the speed
var score := 0 # 1 point an apple, SNAKE_BONUS_POINTS for a bonus fruit
var alive := true
var rng := RandomNumberGenerator.new()
## True: going off one edge brings the snake back in on the opposite edge.
## False: the edges are walls that end the run.
var wrap_walls := GameSettings.SNAKE_WRAP_WALLS
## Stone wall squares inside the board (a set: Vector2i -> true).
var walls := {}
## Points needed to clear the level; 0 means play until you crash.
var goal := 0
## Multiplies the time per square: below 1 is faster.
var speed_scale := 1.0
## Whether bonus fruit can appear at all.
var bonus_enabled := true
## The bonus fruit's square, or (-1, -1) when there isn't one.
var bonus := Vector2i(-1, -1)
## Seconds until the bonus fruit vanishes.
var bonus_time_left := 0.0
# Turns pressed but not used yet, oldest first. Lets a quick "up then left"
# both count even if they land between two steps.
var _turns: Array[Vector2i] = []


func _init(board_columns := GameSettings.SNAKE_COLUMNS, board_rows := GameSettings.SNAKE_ROWS) -> void:
	columns = board_columns
	rows = board_rows
	rng.randomize()
	reset()


## Sets up a level, the maze or a normal game ({name, goal, speed, map} from
## SnakeLevels) and starts afresh.
func use_layout(layout: Dictionary) -> void:
	walls = SnakeLevels.walls_of(layout["map"])
	goal = int(layout["goal"])
	speed_scale = float(layout["speed"])
	reset()


## A fresh snake in the middle-left of the board, facing right.
func reset() -> void:
	var start := Vector2i(columns / 4 + GameSettings.SNAKE_START_LENGTH, rows / 2)
	body.clear()
	for i in GameSettings.SNAKE_START_LENGTH:
		body.append(start - Vector2i(i, 0))
	direction = Vector2i.RIGHT
	_turns.clear()
	apples_eaten = 0
	score = 0
	alive = true
	apple = Vector2i(-1, -1)
	bonus = Vector2i(-1, -1)
	bonus_time_left = 0.0
	place_apple()


func head() -> Vector2i:
	return body[0]


func length() -> int:
	return body.size()


func has_bonus() -> bool:
	return bonus.x >= 0


## Seconds the snake takes to move one square right now.
func step_time() -> float:
	return GameSettings.snake_step_time(apples_eaten) * speed_scale


## Asks the snake to turn. Turning straight back into its own neck, or
## pressing the way it's already going, is ignored. Returns true if the turn
## was kept.
func turn(new_direction: Vector2i) -> bool:
	var facing: Vector2i = _turns.back() if not _turns.is_empty() else direction
	if new_direction == facing or new_direction == -facing:
		return false
	if _turns.size() >= GameSettings.SNAKE_TURN_BUFFER:
		return false
	_turns.append(new_direction)
	return true


## Counts down the bonus fruit's time. Returns true on the frame it vanishes.
func advance(seconds: float) -> bool:
	if not has_bonus():
		return false
	bonus_time_left -= seconds
	if bonus_time_left > 0.0:
		return false
	bonus = Vector2i(-1, -1)
	bonus_time_left = 0.0
	return true


## Moves the snake one square and says what happened.
func step() -> Result:
	if not alive:
		return Result.CRASHED
	if not _turns.is_empty():
		direction = _turns.pop_front()
	var next := head() + direction
	if wrap_walls:
		next = Vector2i(posmod(next.x, columns), posmod(next.y, rows))
	var eating_apple := next == apple
	var eating_bonus := next == bonus
	var growing := eating_apple or eating_bonus
	if not _on_board(next) or walls.has(next) or _hits_body(next, growing):
		alive = false
		return Result.CRASHED

	body.push_front(next)
	if not growing:
		body.pop_back()
		return Result.MOVED

	apples_eaten += 1
	var result := Result.ATE
	if eating_bonus:
		score += GameSettings.SNAKE_BONUS_POINTS
		bonus = Vector2i(-1, -1)
		bonus_time_left = 0.0
		result = Result.ATE_BONUS
	else:
		score += 1
		if not place_apple():
			return Result.FILLED_BOARD
		if bonus_enabled and not has_bonus() and rng.randf() < GameSettings.SNAKE_BONUS_CHANCE:
			place_bonus()
	if goal > 0 and score >= goal:
		return Result.CLEARED
	return result


## Puts the apple on a random empty square. Returns false if there's no room
## left (the snake fills the whole board, which counts as a win).
func place_apple() -> bool:
	apple = Vector2i(-1, -1)
	var free := _free_squares()
	if free.is_empty():
		return false
	apple = free[rng.randi_range(0, free.size() - 1)]
	return true


## Puts a bonus fruit on a random empty square, with its full time.
func place_bonus() -> bool:
	var free := _free_squares()
	if free.is_empty():
		return false
	bonus = free[rng.randi_range(0, free.size() - 1)]
	bonus_time_left = GameSettings.SNAKE_BONUS_TIME
	return true


func _free_squares() -> Array[Vector2i]:
	var free: Array[Vector2i] = []
	for y in rows:
		for x in columns:
			var square := Vector2i(x, y)
			if square != apple and square != bonus and not walls.has(square) and not body.has(square):
				free.append(square)
	return free


func _on_board(square: Vector2i) -> bool:
	return square.x >= 0 and square.y >= 0 and square.x < columns and square.y < rows


# The tail square moves out of the way this step unless the snake is growing,
# so the head may follow right behind it.
func _hits_body(square: Vector2i, growing: bool) -> bool:
	var last := body.size() if growing else body.size() - 1
	for i in last:
		if body[i] == square:
			return true
	return false
