extends CanvasLayer
## Controller (gamepad) and arrow-key menu navigation. An autoload called "Pad".
##
## The buttons themselves live in project.godot as input actions (A = ui_accept,
## B = ui_cancel, d-pad / left stick = ui_up/down/left/right, Start = pause,
## X = cheer, Y = item_options, LB / RB = menu_prev / menu_next,
## right stick = scroll_up / scroll_down).
##
## What this script does:
##   - As soon as a controller button (or an arrow key) is used, one button on
##     screen gets "focus": a white frame shows round it and A presses it.
##     Moving the mouse or clicking hides the frame again.
##   - The d-pad and left stick move the frame to the nearest button in that
##     direction, repeating while held. Only buttons on the screen at the front
##     count (see "pad_screen" below), so the frame can't wander behind it.
##   - After a moment on a button its tooltip shows, since there's no mouse
##     to hover with.
##   - B goes back: it calls pad_back() on the screen at the front, if it has one.
##   - Y on an inventory square opens its options, like a right-click.
##   - The right stick scrolls long lists.
##
## How a screen joins in: call add_to_group("pad_screen") in its _ready().
## While it's visible, the frame stays inside it. It can also have:
##   pad_back()        - what B does (usually close the screen)
##   pad_first_focus() - the Control to focus first (otherwise the first button)
## If several pad screens are open, the one drawn last (lowest in the scene
## tree) is at the front.

# White, so it doesn't look like the side menu's gold "you are here" frame or
# an item's rarity colour.
const FRAME_COLOUR := Color(1, 1, 1)
const REPEAT_DELAY := 0.4 # seconds a direction is held before it repeats
const REPEAT_GAP := 0.12 # seconds between repeats after that
const TOOLTIP_DELAY := 0.35 # seconds on a button before its tooltip shows
const SCROLL_SPEED := 900.0 # pixels per second at full right-stick tilt
const DIRECTIONS := {
	"ui_up": Vector2.UP, "ui_down": Vector2.DOWN,
	"ui_left": Vector2.LEFT, "ui_right": Vector2.RIGHT,
}

## True while the player is using a controller (or the arrow keys) rather
## than the mouse. The white frame and tooltips only show while it's true.
var using_pad := false
## Set to false to switch all of this off for a while, e.g. while a
## "press a button to rebind it" box is waiting for a press.
var enabled := true:
	set(value):
		enabled = value
		if not enabled:
			using_pad = false
			_hide_overlays()

var _frame := Panel.new()
var _tooltip := PanelContainer.new()
var _tooltip_for: Control = null
var _focus_time := 0.0
var _held := "" # the direction action being held, for repeats
var _held_time := 0.0
var _next_repeat := 0.0
# The last focused control, where it sat (to find its replacement when a
# screen rebuilds its buttons), and the last focus on each screen.
var _last_focus: Control = null
var _last_parent: Node = null
var _last_index := -1
var _focus_by_scope := {} # scope node -> Control


func _ready() -> void:
	layer = 100 # above everything else
	process_mode = Node.PROCESS_MODE_ALWAYS # keeps working in the pause menu

	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = FRAME_COLOUR
	style.set_border_width_all(4)
	style.set_corner_radius_all(6)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 4
	style.expand_margin_left = 3
	style.expand_margin_top = 3
	style.expand_margin_right = 3
	style.expand_margin_bottom = 3
	_frame.add_theme_stylebox_override("panel", style)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.hide()
	add_child(_frame)

	var tip_style := StyleBoxFlat.new()
	tip_style.bg_color = Color(0.1, 0.09, 0.15, 0.95)
	tip_style.border_color = Color(0.55, 0.5, 0.6)
	tip_style.set_border_width_all(2)
	tip_style.set_corner_radius_all(6)
	tip_style.set_content_margin_all(10)
	_tooltip.add_theme_stylebox_override("panel", tip_style)
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.hide()
	add_child(_tooltip)


# --- Which screen is in front ---

## The pad screen at the front, or null when only the main game is showing.
func active_screen() -> Control:
	var front: Control = null
	for node in get_tree().get_nodes_in_group("pad_screen"):
		if node is Control and node.is_visible_in_tree() and not node.is_queued_for_deletion():
			front = node # later in the tree = drawn on top
	return front


# The node whose buttons the frame can move between.
func _scope() -> Node:
	var screen := active_screen()
	if screen:
		return screen
	return get_tree().current_scene if get_tree().current_scene else get_tree().root


# --- Input ---

func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 2.0):
		if using_pad:
			using_pad = false
			_hide_overlays()
		return

	var from_pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	var direction := _direction_of(event)
	if not from_pad and direction == "":
		return # other keys (Esc, Space...) work as before

	if not using_pad and (from_pad or event.is_pressed()):
		using_pad = true
		_ensure_focus()

	if direction != "" and not _control_wants(direction):
		# The d-pad, stick and arrow keys are handled in _process (so they
		# repeat and stay on the front screen), not by Godot's own focus moves.
		get_viewport().set_input_as_handled()
		return

	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		var screen := active_screen()
		if screen and screen.has_method("pad_back"):
			get_viewport().set_input_as_handled()
			screen.pad_back()
	elif event.is_action_pressed("item_options"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused and focused.has_signal("right_clicked"):
			get_viewport().set_input_as_handled()
			focused.emit_signal("right_clicked")


# Which ui_up/down/left/right action an event is ("" if none).
func _direction_of(event: InputEvent) -> String:
	for action in DIRECTIONS:
		if event.is_action(action):
			return action
	return ""


# Sliders and text boxes use left/right themselves.
func _control_wants(direction: String) -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null:
		return false
	if focused is LineEdit or focused is TextEdit:
		return true
	return focused is Range and direction in ["ui_left", "ui_right"]


func _process(delta: float) -> void:
	if not using_pad or not enabled:
		return
	if _popup_open():
		# A pop-up menu (item options, the auto-sell list) moves its own
		# highlight with the d-pad; don't move the focus behind it too.
		_held = ""
		_tooltip.hide()
		return
	_ensure_focus()
	_handle_held_direction(delta)
	_scroll(delta)
	_update_overlays(delta)


func _popup_open() -> bool:
	for window in get_viewport().get_embedded_subwindows():
		if window.visible and window is Popup:
			return true
	return false


func _handle_held_direction(delta: float) -> void:
	for action in DIRECTIONS:
		if Input.is_action_just_pressed(action) and not _control_wants(action):
			_held = action
			_held_time = 0.0
			_next_repeat = REPEAT_DELAY
			move_focus(DIRECTIONS[action])
			return
	if _held == "":
		return
	if not Input.is_action_pressed(_held):
		_held = ""
		return
	_held_time += delta
	if _held_time >= _next_repeat:
		_next_repeat += REPEAT_GAP
		move_focus(DIRECTIONS[_held])


func _scroll(delta: float) -> void:
	var amount := Input.get_axis("scroll_up", "scroll_down")
	if is_zero_approx(amount):
		return
	var scroll := _scroll_target()
	if scroll:
		scroll.scroll_vertical += roundi(amount * SCROLL_SPEED * delta)


# The list the right stick scrolls: the one holding the focused button,
# otherwise the first one on the front screen.
func _scroll_target() -> ScrollContainer:
	var node: Node = get_viewport().gui_get_focus_owner()
	while node:
		if node is ScrollContainer:
			return node
		node = node.get_parent()
	return _first_of(_scope(), func(n: Node) -> bool: return n is ScrollContainer and n.is_visible_in_tree())


# --- Moving the focus ---

## Moves the focus to the nearest button in a direction on the front screen.
func move_focus(direction: Vector2) -> void:
	var current := get_viewport().gui_get_focus_owner()
	if current == null:
		_ensure_focus()
		return
	var best := _nearest(current, direction, _focusables(_scope()))
	if best:
		best.grab_focus()
		_remember(best)


# The control whose centre is closest in that direction. Ones straight ahead
# win over ones off to the side.
static func _nearest(from: Control, direction: Vector2, candidates: Array) -> Control:
	var start := from.get_global_rect()
	var best: Control = null
	var best_score := INF
	for candidate: Control in candidates:
		if candidate == from:
			continue
		var rect := candidate.get_global_rect()
		var offset := rect.get_center() - start.get_center()
		var along := offset.dot(direction)
		if along <= 1.0:
			continue
		# Sideways distance, counted from the nearer edge, so a wide button
		# directly below still counts as straight ahead.
		var side := absf(offset.cross(direction))
		var overlap := (start.size.x + rect.size.x) / 2.0 if direction.y != 0 else (start.size.y + rect.size.y) / 2.0
		side = maxf(0.0, side - overlap)
		var score := along + side * 3.0
		if score < best_score:
			best_score = score
			best = candidate
	return best


# Makes sure something on the front screen has focus.
func _ensure_focus() -> void:
	var scope := _scope()
	var current := get_viewport().gui_get_focus_owner()
	if current and _is_usable(current) and scope.is_ancestor_of(current):
		if current != _last_focus:
			_remember(current)
		return
	var target: Control = null
	# 1. A screen rebuilt its buttons: take the one in the same place.
	if _last_parent and is_instance_valid(_last_parent) and scope.is_ancestor_of(_last_parent):
		var count := _last_parent.get_child_count()
		if count > 0:
			var replacement := _last_parent.get_child(clampi(_last_index, 0, count - 1))
			if replacement is Control and _is_usable(replacement):
				target = replacement
	# 2. Back on a screen we were on before.
	if target == null and _focus_by_scope.has(scope):
		var earlier = _focus_by_scope[scope]
		if is_instance_valid(earlier) and _is_usable(earlier) and scope.is_ancestor_of(earlier):
			target = earlier
	# 3. What the screen asks for, or its first button that works.
	if target == null and scope.has_method("pad_first_focus"):
		var asked = scope.pad_first_focus()
		if asked is Control and _is_usable(asked):
			target = asked
	if target == null:
		var all := _focusables(scope)
		for control: Control in all:
			if not (control is BaseButton and control.disabled):
				target = control
				break
		if target == null and not all.is_empty():
			target = all[0]
	if target:
		var keep_tooltip := _tooltip.visible and target.get_parent() == _last_parent
		target.grab_focus()
		_remember(target)
		if keep_tooltip:
			_focus_time = TOOLTIP_DELAY # a rebuilt list: keep the tooltip up
	elif current and not _is_usable(current):
		current.release_focus()


func _remember(control: Control) -> void:
	_last_focus = control
	_last_parent = control.get_parent()
	_last_index = control.get_index()
	_focus_by_scope[_scope()] = control


static func _is_usable(control: Control) -> bool:
	return control.focus_mode != Control.FOCUS_NONE and control.is_visible_in_tree() \
		and not control.is_queued_for_deletion()


# Every control under a node that can take focus, in scene order.
func _focusables(root: Node) -> Array:
	var found := []
	_collect(root, found)
	return found


func _collect(node: Node, found: Array) -> void:
	for child in node.get_children():
		if child is CanvasItem and not child.visible:
			continue
		if child is Window or child == self:
			continue
		if child is Control and child.focus_mode == Control.FOCUS_ALL and not child.is_queued_for_deletion():
			found.append(child)
		_collect(child, found)


func _first_of(root: Node, test: Callable) -> Node:
	for child in root.get_children():
		if test.call(child):
			return child
		var deeper := _first_of(child, test)
		if deeper:
			return deeper
	return null


# --- The white frame and the tooltip ---

func _update_overlays(delta: float) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or not focused.is_visible_in_tree():
		_hide_overlays()
		return
	var rect := focused.get_global_rect()
	_frame.position = rect.position
	_frame.size = rect.size
	_frame.show()

	if focused != _tooltip_for:
		_tooltip_for = focused
		_focus_time = 0.0
		_tooltip.hide()
	_focus_time += delta
	if _focus_time >= TOOLTIP_DELAY and not _tooltip.visible:
		_show_tooltip(focused)
	if _tooltip.visible:
		_place_tooltip(rect)


func _show_tooltip(control: Control) -> void:
	for old in _tooltip.get_children():
		_tooltip.remove_child(old)
		old.queue_free()
	var text := control.tooltip_text
	if text.strip_edges() == "" and not control.has_method("_make_custom_tooltip"):
		return
	var content = control._make_custom_tooltip(text) if control.has_method("_make_custom_tooltip") else null
	if not content is Control:
		if text.strip_edges() == "":
			return
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", 16)
		content = label
	_tooltip.add_child(content)
	_tooltip.reset_size()
	_tooltip.show()


# Next to the button, kept on screen: right of it if there's room, else left.
func _place_tooltip(rect: Rect2) -> void:
	var screen := get_viewport().get_visible_rect().size
	var tip_size := _tooltip.get_combined_minimum_size()
	_tooltip.size = tip_size
	var x := rect.end.x + 12.0
	if x + tip_size.x > screen.x:
		x = rect.position.x - 12.0 - tip_size.x
	var y := clampf(rect.position.y, 0.0, maxf(0.0, screen.y - tip_size.y))
	_tooltip.position = Vector2(maxf(0.0, x), y)


func _hide_overlays() -> void:
	_frame.hide()
	_tooltip.hide()
	_tooltip_for = null


## Where to open a pop-up menu: next to the focused button when using a
## controller, otherwise at the mouse.
func popup_position(mouse_position: Vector2) -> Vector2:
	var focused := get_viewport().gui_get_focus_owner()
	if using_pad and focused:
		var rect := focused.get_global_rect()
		return Vector2(rect.end.x, rect.position.y)
	return mouse_position
