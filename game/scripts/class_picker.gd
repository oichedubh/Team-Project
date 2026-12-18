extends Control
## The "Choose your hero" screen. Opens by itself on first launch (and can't be
## closed until a class is picked), and from the Class button later on.
## The class cards are made in code from GameSettings.HERO_CLASS_FILES.

@onready var title: Label = $Title
@onready var cards: HBoxContainer = $Cards
@onready var cancel_button: Button = $CancelButton

var _first_time := false


func _ready() -> void:
	hide()
	add_to_group("pad_screen") # controller focus stays on this screen (controller.gd)
	cancel_button.pressed.connect(close)
	if not Game.has_chosen_class:
		open(true)


func open(first_time: bool) -> void:
	_first_time = first_time
	title.text = "Welcome to %s! Choose your hero" % GameSettings.GAME_TITLE if first_time else "Choose your hero's class"
	cancel_button.visible = not first_time
	_build_cards()
	show()


func close() -> void:
	hide()


## The controller's B button: like Cancel (not on first launch).
func pad_back() -> void:
	if not _first_time:
		close()


func _build_cards() -> void:
	for old in cards.get_children():
		old.queue_free()
	for id in GameSettings.HERO_CLASS_FILES:
		cards.add_child(_make_card(Game.hero_class_data(id)))


func _make_card(hero_class: HeroClass) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(340, 440)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.2, 0.3)
	style.border_color = hero_class.colour
	style.set_border_width_all(4)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	var name_label := Label.new()
	name_label.text = hero_class.display_name
	name_label.add_theme_font_size_override("font_size", 32)
	name_label.add_theme_color_override("font_color", hero_class.colour.lightened(0.3))
	box.add_child(name_label)

	if hero_class.sprite_sheet:
		# Show the first frame of the class's sprite sheet.
		var picture := AtlasTexture.new()
		picture.atlas = hero_class.sprite_sheet
		var frame_size := hero_class.sprite_sheet.get_height()
		picture.region = Rect2(0, 0, frame_size, frame_size)
		var image := TextureRect.new()
		image.texture = picture
		image.custom_minimum_size = Vector2(0, 120)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(image)

	_add_text(box, "(%s)" % hero_class.tagline)
	var skill := GameSettings.STARTING_SKILL
	_add_text(box, "Health: %d\nPower: %d\n%s every %.1f s" % [hero_class.max_health, hero_class.power,
		GameSettings.SKILLS[skill]["name"], GameSettings.skill_attack_time(hero_class.attack_time, skill)])
	if hero_class.coin_bonus > 0.0:
		_add_text(box, "Bonus: +%d%% coins" % roundi(hero_class.coin_bonus * 100))
	_add_text(box, "Special power: %s\n%s" % [hero_class.signature_power, hero_class.signature_description])

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 48)
	var is_current := Game.has_chosen_class and hero_class.id == Game.hero_class
	var is_pending := hero_class.id == Game.pending_class
	if is_current and Game.pending_class == "":
		button.text = "Current class"
		button.disabled = true
	elif is_current:
		button.text = "Stay as %s" % hero_class.display_name
	elif is_pending:
		button.text = "Switching after this wave"
		button.disabled = true
	else:
		button.text = "Choose %s" % hero_class.display_name
	button.pressed.connect(_on_class_chosen.bind(hero_class.id))
	button.custom_minimum_size = Vector2(0, 52)
	box.add_child(button)
	return card


func _add_text(box: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)


func _on_class_chosen(id: String) -> void:
	Sound.play("upgrade_ding")
	Game.choose_class(id)
	close()
