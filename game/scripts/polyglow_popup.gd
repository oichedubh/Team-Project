extends Control
## A box over Polyglow's board (paused, level cleared, out of moves). It only
## passes on the controller's B button; polyglow_game.gd builds and fills it.

signal back


func pad_back() -> void:
	back.emit()
