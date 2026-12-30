class_name PolyglowBar
extends Control
## The bar at the top of Polyglow's screen. In a level it fills with the
## score, past three stars that light up. In Endless it's the charge for the
## next stage, with no stars.

const GOLD := Color("ffd65c")

var share := 0.0: # how full, 0 to 1
	set(value):
		share = clampf(value, 0.0, 1.0)
		queue_redraw()
var stars := 0: # how many are lit
	set(value):
		stars = value
		queue_redraw()
var show_stars := true:
	set(value):
		show_stars = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var bar := Rect2(0, size.y * 0.25, size.x, size.y * 0.5)
	draw_style_box(TowerUI.box(TowerUI.DARK_TILE, TowerUI.EDGE, 0), bar)
	var inner := bar.grow(-3.0)
	draw_rect(Rect2(inner.position, Vector2(inner.size.x * share, inner.size.y)), TowerUI.TEAL)
	if not show_stars:
		return
	for i in 3:
		var radius := size.y * 0.5
		var middle := Vector2(size.x * (i + 1) / 3.0 - (radius * 0.6 if i == 2 else 0.0), size.y / 2.0)
		var points := PackedVector2Array()
		for corner in 10:
			points.append(middle + Vector2.from_angle(-PI / 2 + TAU * corner / 10) * radius * (1.0 if corner % 2 == 0 else 0.48))
		var lit := i < stars
		draw_colored_polygon(points, GOLD if lit else TowerUI.NAV_ICON)
		points.append(points[0])
		draw_polyline(points, Color.WHITE if lit else TowerUI.LILAC, 1.5, true)
