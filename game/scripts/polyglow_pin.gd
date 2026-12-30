class_name PolyglowPin
extends Control
## One round pin: its picture on a dark disc, with a rim for how rare it is.
## One that hasn't been found is grey, with a question mark.

const RIMS := [Color("17e0b4"), Color("c04dff"), Color("ffc53d")] # common, rare, brilliant
const RARITIES := ["Common", "Rare", "Brilliant"]

var rarity := 0
var found := true


func _init(picture: String, how_rare: int, owned: bool, width := 90.0) -> void:
	rarity = how_rare
	found = owned
	custom_minimum_size = Vector2.ONE * width
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if owned:
		var icon := PolyglowIcon.new(picture, width * 0.74)
		icon.position = Vector2.ONE * width * 0.13
		icon.size = Vector2.ONE * width * 0.74
		add_child(icon)


func _draw() -> void:
	var middle := size / 2.0
	var radius := minf(size.x, size.y) * 0.46
	var rim: Color = RIMS[rarity] if found else TowerUI.NAV_ICON
	if found:
		draw_circle(middle, radius * 1.07, Color(rim, 0.25))
	draw_circle(middle, radius, TowerUI.NIGHT.lerp(rim, 0.12) if found else TowerUI.DARK_TILE)
	draw_arc(middle, radius * 0.95, 0, TAU, 48, rim, radius * 0.1, true)
	if found and rarity > 0: # studs round the rim, more for the rarest
		for i in 4 * rarity:
			draw_circle(middle + Vector2.from_angle(TAU * i / (4 * rarity) + PI / 4) * radius * 0.95, radius * 0.08, Color.WHITE)
	if not found:
		var font := get_theme_default_font()
		var tall := int(radius * 0.9)
		draw_string(font, middle + Vector2(-radius, tall * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, tall, TowerUI.NAV_ICON.lightened(0.2))
