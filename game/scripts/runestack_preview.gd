extends Control
## A small box beside the Runestack well showing whole stones: the ones
## coming up ("Next") or the one put aside ("Hold"). Stones are drawn with
## the well's draw_stone(), stacked top to bottom and centred.

const BOARD_SCRIPT := preload("res://scripts/runestack_board.gd")
const SLOT_HEIGHT := 78.0
const CELL := 24.0

## The kinds to show, top first; -1 shows an empty slot.
var kinds: Array = []:
	set(value):
		kinds = value
		queue_redraw()
## Draw the stones dimmed (Hold, after it's been used for this stone).
var dimmed := false:
	set(value):
		dimmed = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	for i in kinds.size():
		var kind: int = kinds[i]
		if kind < 0:
			continue
		var shape: Dictionary = RunestackRules.SHAPES[kind]
		var cells: Array = shape["cells"]
		# Centre the stone's squares (not its whole small grid) in its slot.
		var low := Vector2(99, 99)
		var high := Vector2(-99, -99)
		for c: Vector2i in cells:
			low = low.min(Vector2(c))
			high = high.max(Vector2(c))
		var cell := CELL if i == 0 else CELL * 0.8
		var stone_size := (high - low + Vector2.ONE) * cell
		var slot_top := 0.0 if i == 0 else SLOT_HEIGHT + (i - 1) * SLOT_HEIGHT * 0.8
		var slot_height := SLOT_HEIGHT if i == 0 else SLOT_HEIGHT * 0.8
		var origin := Vector2((size.x - stone_size.x) / 2.0, slot_top + (slot_height - stone_size.y) / 2.0)
		var colour: Color = BOARD_SCRIPT.COLOURS[kind]
		if dimmed:
			colour = colour.darkened(0.5)
		for c: Vector2i in cells:
			var rect := Rect2(origin + (Vector2(c) - low) * cell, Vector2(cell, cell))
			BOARD_SCRIPT.draw_stone(self, rect, kind, colour)
