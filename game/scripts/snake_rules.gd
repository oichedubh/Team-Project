class_name SnakeRules
extends RefCounted
## The rules of Snake, with no drawing or sound, so the tests can play it
## square by square. snake_game.gd owns one of these and calls step() on a timer.
##
## The board is a grid of squares; (0, 0) is the top-left. The snake is a list
## of squares, head first. Each step the head moves one square in its
## direction and the tail follows, unless it has just eaten an apple, in which
## case the tail stays put and the snake is one square longer.

## What a step did, for the game screen to react to.
enum Result { MOVED, ATE, CRASHED, FILLED_BOARD }

var columns: int
var rows: int
var body: Array[Vector2i] = [] # head first
var direction := Vector2i.RIGHT
var apple := Vector2i(-1, -1)
var apples_eaten := 0
var alive := true
var rng := RandomNumberGenerator.new()
## True: going off one edge brings the snake back in on the opposite edge.
## False: the edges are walls that end the run.
var wrap_walls := GameSettings.SNAKE_WRAP_WALLS
# Turns pressed but not used yet, oldest first. Lets a quick "up then left"
# both count even if they land between two steps.
var _turns: Array[Vector2i] = []


func _init(board_columns := GameSettings.SNAKE_COLUMNS, board_rows := GameSettings.SNAKE_ROWS) -> void:
	columns = board_columns
	rows = board_rows
	rng.randomize()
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
	alive = true
	place_apple()


func head() -> Vector2i:
	return body[0]


func length() -> int:
	return body.size()


## Seconds the snake takes to move one square right now.
func step_time() -> float:
	return GameSettings.snake_step_time(apples_eaten)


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


## Moves the snake one square and says what happened.
func step() -> Result:
	if not alive:
		return Result.CRASHED
	if not _turns.is_empty():
		direction = _turns.pop_front()
	var next := head() + direction
	if wrap_walls:
		next = Vector2i(posmod(next.x, columns), posmod(next.y, rows))
	var eating := next == apple
	if not _on_board(next) or _hits_body(next, eating):
		alive = false
		return Result.CRASHED

	body.push_front(next)
	if not eating:
		body.pop_back()
		return Result.MOVED

	apples_eaten += 1
	if not place_apple():
		return Result.FILLED_BOARD
	return Result.ATE


## Puts the apple on a random empty square. Returns false if there's no room
## left (the snake fills the whole board, which counts as a win).
func place_apple() -> bool:
	var free: Array[Vector2i] = []
	for y in rows:
		for x in columns:
			var square := Vector2i(x, y)
			if not body.has(square):
				free.append(square)
	if free.is_empty():
		apple = Vector2i(-1, -1)
		return false
	apple = free[rng.randi_range(0, free.size() - 1)]
	return true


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
