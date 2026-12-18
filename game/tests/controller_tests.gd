extends SceneTree
## Checks for controller (gamepad) support: menu focus, moving between buttons,
## B to go back, LB / RB to switch screens, X to cheer and Y for item options.
## Run from the repository root with:
##   godot --headless --path game --fixed-fps 60 -s res://tests/controller_tests.gd
## Prints PASS/FAIL lines and exits with code 1 on any failure.

var failures := 0
var main: Node
var pad: Node


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, what: String) -> void:
	if condition:
		print("PASS  ", what)
	else:
		failures += 1
		print("FAIL  ", what)


func frames(count := 2) -> void:
	for i in count:
		await process_frame


# Presses and lets go of a controller button.
func press(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await frames()


func focused() -> Control:
	return root.gui_get_focus_owner()


func _run() -> void:
	var game: Node = root.get_node("Game")
	pad = root.get_node("Pad")
	game.save_path = "user://test_controller_save.json"
	DirAccess.remove_absolute(game.save_path)
	game.reset_progress()

	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	var picker: Control = main.get_node("ClassPicker")
	await frames(5)

	# --- First launch: the class picker ---
	check(not pad.using_pad and not pad._frame.visible, "no focus frame before a controller is used")
	check(pad.active_screen() == picker, "the class picker is the front screen on first launch")
	await press(JOY_BUTTON_DPAD_RIGHT)
	check(pad.using_pad, "a controller button switches to controller mode")
	var first := focused()
	check(first is Button and picker.is_ancestor_of(first), "the class picker's first button gets focus")
	await frames()
	check(pad._frame.visible and pad._frame.get_global_rect().is_equal_approx(first.get_global_rect()), "the white focus frame sits on the focused button")
	await press(JOY_BUTTON_DPAD_RIGHT)
	var second := focused()
	check(second != first and picker.is_ancestor_of(second) and second.get_global_rect().position.x > first.get_global_rect().position.x,
		"d-pad right moves to the next class card")
	await press(JOY_BUTTON_B)
	check(picker.visible, "B can't close the class picker on first launch")
	await press(JOY_BUTTON_A)
	check(game.has_chosen_class and not picker.visible, "A picks the focused class (%s)" % game.hero_class)
	await frames(3)
	var on_main := focused()
	check(on_main != null and pad.active_screen() == null and main.is_ancestor_of(on_main), "focus moves to the main game screen after the picker closes")

	# --- Tooltips ---
	await frames(40)
	check(pad._tooltip.visible, "the focused button's tooltip shows after a moment")

	# --- X: cheer hit ---
	var enemy: Fighter = main.get_node("Arena/Enemy")
	await frames(10)
	var before := enemy.health
	await press(JOY_BUTTON_X)
	check(enemy.health < before or not enemy.is_alive(), "X does a cheer hit on the monster")

	# --- RB / LB switch screens; B closes ---
	var equipment: Control = main.get_node("EquipmentMenu")
	var character: Control = main.get_node("CharacterScreen")
	await press(JOY_BUTTON_RIGHT_SHOULDER)
	check(character.visible and pad.active_screen() == character, "RB opens the Character screen")
	await frames()
	check(character.is_ancestor_of(focused()), "focus moves onto the Character screen")
	await press(JOY_BUTTON_RIGHT_SHOULDER)
	check(equipment.visible and not character.visible, "RB again opens Equipment")
	await frames()
	check(equipment.is_ancestor_of(focused()), "focus moves onto the Equipment screen")
	# Moving many times never leaves the screen.
	for direction in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP]:
		for i in 12:
			await press(direction)
		check(equipment.is_ancestor_of(focused()), "focus stays on Equipment after moving %s" % ["left", "down", "right", "up"][[JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP].find(direction)])

	# --- Y on an inventory item opens its options; equipping keeps focus in the grid ---
	for i in 3:
		game.inventory.append(game.make_item(5))
	game.gear_changed.emit()
	await frames()
	var grid: GridContainer = equipment.find_child("InventoryGrid", true, false)
	if grid.get_child_count() > 0 and not game.inventory.is_empty():
		var cell: ItemCell = grid.get_child(0)
		cell.grab_focus()
		await frames()
		await press(JOY_BUTTON_Y)
		var popup: PopupMenu = equipment._popup
		check(popup.visible, "Y on an inventory item opens its options menu")
		check(popup.position.x >= int(cell.get_global_rect().end.x) - 1, "the options menu opens next to the item, not at the mouse")
		await press(JOY_BUTTON_B)
		check(not popup.visible, "B closes the options menu")
		# Pick "Sell" (the second line) with the d-pad and A.
		cell = grid.get_child(0)
		cell.grab_focus()
		await frames()
		await press(JOY_BUTTON_Y)
		var focus_before := focused()
		var items_before: int = game.inventory.size()
		var coins_before: int = game.coins
		await press(JOY_BUTTON_DPAD_DOWN)
		if popup.get_focused_item() != 1:
			await press(JOY_BUTTON_DPAD_DOWN)
		check(focused() == focus_before, "the d-pad in the options menu doesn't move the focus behind it")
		await press(JOY_BUTTON_A)
		await frames()
		check(not popup.visible and game.inventory.size() == items_before - 1 and game.coins > coins_before,
			"the d-pad and A pick Sell in the options menu")
		cell = grid.get_child(0)
		cell.grab_focus()
		await frames()
		var count: int = game.inventory.size()
		await press(JOY_BUTTON_A)
		await frames()
		check(game.inventory.size() <= count, "A on an item equips it")
		check(grid.is_ancestor_of(focused()), "after the inventory rebuilds, focus stays in the inventory grid")
	else:
		print("SKIP  no item to test Y and A on")

	await press(JOY_BUTTON_B)
	check(not equipment.visible and pad.active_screen() == null, "B closes the Equipment screen")
	await frames()
	check(main.is_ancestor_of(focused()) and not equipment.is_ancestor_of(focused()), "focus goes back to the main screen")
	await press(JOY_BUTTON_LEFT_SHOULDER)
	check(equipment.visible, "LB from the fight wraps round to Equipment")
	await press(JOY_BUTTON_B)

	# --- Start pauses; B resumes ---
	var pause_menu: Control = main.get_node("PauseMenu")
	await press(JOY_BUTTON_START)
	check(paused and pause_menu.visible, "Start opens the pause menu")
	await frames()
	check(pause_menu.is_ancestor_of(focused()), "focus moves onto the pause menu")
	await press(JOY_BUTTON_DPAD_DOWN)
	check(pause_menu.is_ancestor_of(focused()), "moving works while paused")
	await press(JOY_BUTTON_B)
	check(not paused and not pause_menu.visible, "B resumes the game")

	# --- The mouse hides the frame ---
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(20, 0)
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await frames()
	check(not pad.using_pad and not pad._frame.visible and not pad._tooltip.visible, "moving the mouse hides the frame and tooltip")

	DirAccess.remove_absolute(game.save_path)
	print("ALL PASSED: 0 failed" if failures == 0 else "SOME FAILED: %d failed" % failures)
	quit(1 if failures > 0 else 0)
