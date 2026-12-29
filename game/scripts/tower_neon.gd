class_name TowerNeon
extends StyleBox
## The Tower's neon button look: black with faint scan lines, a nearly white
## edge, and a glow in the button's own colour.

const LINE_GAP := 4.0

var colour := Color.WHITE
var edge := StyleBoxFlat.new()
var inner := StyleBoxFlat.new()


## `lit` is how bright the glow is, 0 to 1. `fill` is how much of the colour
## fills the button.
func _init(tint := Color.WHITE, lit := 1.0, fill := 0.05, sides := 6.0) -> void:
	colour = tint
	edge.bg_color = Color("05040c").lerp(tint, fill)
	edge.border_color = tint.lerp(Color.WHITE, 0.72).darkened(0.45 * (1.0 - lit))
	edge.set_border_width_all(3)
	edge.set_corner_radius_all(3)
	edge.shadow_color = Color(tint, 0.55 * lit)
	edge.shadow_size = 5
	inner.draw_center = false
	inner.border_color = Color(tint, 0.55 * lit)
	inner.set_border_width_all(2)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_content_margin(side, sides if side in [SIDE_LEFT, SIDE_RIGHT] else 4.0)


func _draw(item: RID, rect: Rect2) -> void:
	edge.draw(item, rect)
	inner.draw(item, rect.grow(-3.0))
	var y := rect.position.y + 6.0
	while y < rect.end.y - 5.0:
		RenderingServer.canvas_item_add_rect(item, Rect2(rect.position.x + 5.0, y, rect.size.x - 10.0, 1.5), Color(colour, 0.16))
		y += LINE_GAP
