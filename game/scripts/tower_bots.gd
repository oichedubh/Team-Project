class_name TowerBots
extends RefCounted
## The bots you own in The Tower: their levels, what each has learned, and sets
## of them to switch between. TowerProgress owns this and passes itself in to
## pay. What they do in a run is in tower_bot_run.gd, and their numbers are in
## GameSettings.TOWER_BOTS.

var own := {} # bot -> the level of each of its parts
var plus := {} # bot -> the level of what it has learned; not in it before that
var off: Array[String] = [] # switched off between runs
var places := 0 # how many bots can share one path: 0, or 2 to 5
var together: Array[String] = [] # and the ones that do
var slower := {} # bot -> seconds the Vault's slider adds to its cooldown
var sets: Array[Dictionary] = [{}] # what `own` was in each set; `own` itself is the one now
var set_now := 0
var respec_event := -1 # the event when the medals last came back


func save() -> Dictionary:
	return {"own": own, "plus": plus, "off": off, "places": places, "together": together, "slower": slower, "sets": sets, "set": set_now, "respec": respec_event}


## Everything is checked, like the rest of a save.
func load_from(saved: Dictionary) -> void:
	_fill(own, saved.get("own"))
	if saved.get("plus") is Dictionary:
		for bot: String in GameSettings.TOWER_BOTS:
			if saved["plus"].has(bot):
				plus[bot] = clampi(int(saved["plus"][bot]), 0, most(bot, "plus"))
	places = clampi(int(saved.get("places", 0)), 0, GameSettings.TOWER_BOTS.size())
	for list: String in ["off", "together"]:
		if saved.get(list) is Array:
			for bot: Variant in saved[list]:
				if GameSettings.TOWER_BOTS.has(bot) and not get(list).has(bot):
					get(list).append(bot)
	together.resize(mini(together.size(), places))
	if saved.get("slower") is Dictionary:
		for bot: String in GameSettings.TOWER_BOTS:
			set_slower(bot, int(saved["slower"].get(bot, 0)))
	if saved.get("sets") is Array:
		sets.clear()
		for one: Variant in saved["sets"].slice(0, GameSettings.TOWER_BOT_SETS[0] + GameSettings.TOWER_BOT_SETS[1]):
			sets.append({})
			_fill(sets.back(), one)
	if sets.is_empty():
		sets.append({})
	set_now = clampi(int(saved.get("set", 0)), 0, sets.size() - 1)
	respec_event = int(saved.get("respec", -1))


func _fill(levels: Dictionary, saved: Variant) -> void:
	if not saved is Dictionary:
		return
	for bot: String in GameSettings.TOWER_BOTS:
		if saved.get(bot) is Dictionary:
			levels[bot] = {}
			for part: String in GameSettings.TOWER_BOTS[bot]["parts"]:
				levels[bot][part] = clampi(int(saved[bot].get(part, 0)), 0, most(bot, part))


# --- Levels and prices ---

func most(bot: String, part: String) -> int:
	return GameSettings.tower_bot_part(bot, part)["max"]


func level(bot: String, part: String) -> int:
	return plus.get(bot, 0) if part == "plus" else own.get(bot, {}).get(part, 0)


## Medals for the next bot, or -1 when you have them all.
func bot_cost() -> int:
	return GameSettings.TOWER_BOT_PRICES[own.size()] if own.size() < GameSettings.TOWER_BOTS.size() else -1


## Medals for a part's next level, or -1 at the top.
func cost(bot: String, part: String) -> int:
	return GameSettings.tower_bot_cost(bot, part, level(bot, part)) if level(bot, part) < most(bot, part) else -1


func buy_bot(progress: TowerProgress, bot: String) -> bool:
	if own.has(bot) or progress.medals < bot_cost():
		return false
	progress.medals -= bot_cost()
	own[bot] = {}
	for part: String in GameSettings.TOWER_BOTS[bot]["parts"]:
		own[bot][part] = 0
	progress.save()
	return true


func buy(progress: TowerProgress, bot: String, part: String) -> bool:
	var price := cost(bot, part)
	if price < 0 or progress.medals < price or not own.has(bot) or part == "plus" and not (plus.has(bot) and all_owned()):
		return false
	progress.medals -= price
	if part == "plus":
		plus[bot] += 1
	else:
		own[bot][part] += 1
	progress.save()
	return true


## What they learn only works, and can only be bought, with all five.
func all_owned() -> bool:
	return own.size() == GameSettings.TOWER_BOTS.size()


func learn(progress: TowerProgress, bot: String) -> bool:
	if not all_owned() or plus.has(bot) or progress.stones < GameSettings.TOWER_BOT_PLUS_STONES:
		return false
	progress.stones -= GameSettings.TOWER_BOT_PLUS_STONES
	plus[bot] = 0
	progress.save()
	return true


func switch(progress: TowerProgress, bot: String) -> bool:
	if not progress.saved_run.is_empty() or not own.has(bot):
		return false
	if off.has(bot):
		off.erase(bot)
	else:
		off.append(bot)
	progress.save()
	return true


# --- One path for several bots ---

func can_open_place() -> bool:
	return plus.size() == GameSettings.TOWER_BOTS.size() and places < GameSettings.TOWER_BOTS.size()


## The first time opens two places, and later ones one each.
func open_place(progress: TowerProgress) -> bool:
	if not can_open_place() or progress.stones < GameSettings.TOWER_BOT_PATH_STONES:
		return false
	progress.stones -= GameSettings.TOWER_BOT_PATH_STONES
	places = maxi(2, places + 1)
	progress.save()
	return true


## Puts a bot on the shared path, or takes it off. False when it's full.
func share_path(progress: TowerProgress, bot: String) -> bool:
	if not progress.saved_run.is_empty():
		return false
	if together.has(bot):
		together.erase(bot)
	elif own.has(bot) and together.size() < places:
		together.append(bot)
	else:
		return false
	progress.save()
	return true


## The Vault's slider: a cooldown can be as long as the bot's first one, but no longer.
func set_slower(bot: String, seconds: int) -> void:
	slower[bot] = clampi(seconds, 0, int(GameSettings.TOWER_BOTS[bot]["parts"]["cooldown"]["from"]))
	if slower[bot] == 0:
		slower.erase(bot)


# --- Medals back, and sets ---

## Medals in a set of bots: buying them, and all their levels.
static func worth(levels: Dictionary) -> int:
	var total := 0
	for i in levels.size():
		total += GameSettings.TOWER_BOT_PRICES[i]
	for bot: String in levels:
		for part: String in levels[bot]:
			for at in int(levels[bot][part]):
				total += GameSettings.tower_bot_cost(bot, part, at)
	return total


func spent() -> int:
	var total := worth(own)
	for bot: String in plus:
		for at in int(plus[bot]):
			total += GameSettings.tower_bot_cost(bot, "plus", at)
	return total


func respec_cost(progress: TowerProgress) -> int:
	return GameSettings.TOWER_BOT_RESPEC[progress.vault.get("bot_respec", 0)]


## Why the medals can't come back now, or "".
func respec_problem(progress: TowerProgress) -> String:
	if spent() == 0:
		return "You haven't spent any medals on bots."
	if not progress.saved_run.is_empty():
		return "Bots can't be undone until your run ends."
	if respec_event == progress.event_number() and not progress.vault.has("bot_sets"):
		return "This works once in each event. The Vault can change that."
	if progress.gems < respec_cost(progress):
		return "You need %d gems." % respec_cost(progress)
	return ""


## Gives back every medal in this set and in what bots have learned. Research
## and anything bought with stones stay.
func respec(progress: TowerProgress) -> bool:
	if respec_problem(progress) != "":
		return false
	progress.gems -= respec_cost(progress)
	progress.medals += spent()
	respec_event = progress.event_number()
	own.clear()
	for bot: String in plus:
		plus[bot] = 0
	progress.save()
	return true


## How many sets there are to switch between: 1 means none.
func set_count(progress: TowerProgress) -> int:
	return (GameSettings.TOWER_BOT_SETS[0] if progress.labs["presets"] > 1 else 1) + (GameSettings.TOWER_BOT_SETS[1] if progress.vault.has("bot_sets") else 0)


## Medals to switch to a set. Less than 0 is what you'd get back.
func set_cost(number: int) -> int:
	return 0 if number == set_now else (worth(sets[number]) if number < sets.size() else 0) - worth(own)


## Switches to another set, paying or getting back the difference.
func use_set(progress: TowerProgress, number: int) -> bool:
	if number == set_now:
		return true
	if number < 0 or number >= set_count(progress) or not progress.saved_run.is_empty() or progress.medals < set_cost(number):
		return false
	progress.medals -= set_cost(number)
	while sets.size() <= number:
		sets.append({})
	sets[set_now] = own.duplicate(true)
	own.clear()
	own.merge(sets[number].duplicate(true))
	set_now = number
	progress.save()
	return true


## Starting the Vault again takes its sets and slider away. The bots now stay.
func lose_vault(progress: TowerProgress) -> void:
	slower.clear()
	if set_now >= set_count(progress):
		set_now = 0
	sets.resize(mini(sets.size(), set_count(progress)))
