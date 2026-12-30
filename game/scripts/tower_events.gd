class_name TowerEvents
extends RefCounted
## The Tower's events: two weeks of missions with three goals each, which pay
## medals. Everyone gets the same ones, apart from any they can't do yet.
## TowerProgress owns this and passes itself in; the missions are in
## GameSettings.TOWER_EVENT_MISSIONS.

var number := -1 # which two weeks these missions are from, or -1 before the first
var missions: Array[Dictionary] = [] # id, have, claimed (how many goals are paid), tier (for "bare")
var earned := 0 # medals claimed in this event
var day := -1 # the last day that counted as a login
var news: Array[String] = [] # to announce
var late := 0 # medals the last event paid when it ended, until the player has seen it


func save() -> Dictionary:
	return {"number": number, "missions": missions, "earned": earned, "day": day, "late": late}


func load_from(saved: Dictionary) -> void:
	number = int(saved.get("number", -1))
	earned = maxi(0, int(saved.get("earned", 0)))
	day = int(saved.get("day", -1))
	late = maxi(0, int(saved.get("late", 0)))
	if not saved.get("missions") is Array:
		return
	for mission: Variant in saved["missions"]:
		if mission is Dictionary and GameSettings.TOWER_EVENT_MISSIONS.has(mission.get("id")) and find(mission["id"]).is_empty():
			missions.append({"id": mission["id"], "have": maxi(0, int(mission.get("have", 0))), "claimed": clampi(int(mission.get("claimed", 0)), 0, 3), "tier": maxi(1, int(mission.get("tier", 1)))})


func find(id: String) -> Dictionary:
	for mission in missions:
		if mission["id"] == id:
			return mission
	return {}


func is_open(progress: TowerProgress) -> bool:
	return progress.claimed[0] >= GameSettings.TOWER_EVENT_WAVE


## How many of a mission's three goals are reached.
static func reached(mission: Dictionary) -> int:
	return GameSettings.TOWER_EVENT_MISSIONS[mission["id"]]["goals"].filter(func(goal: int) -> bool: return mission["have"] >= goal).size()


## Missions with something to claim.
func ready() -> int:
	return missions.filter(func(mission: Dictionary) -> bool: return reached(mission) > mission["claimed"]).size()


## Medals for the goals reached but not claimed.
static func due(mission: Dictionary) -> int:
	var paid := 0
	for goal in range(mission["claimed"], reached(mission)):
		paid += GameSettings.TOWER_EVENT_MEDALS[goal]
	return paid


## Pays for every goal reached so far, and returns the medals.
func claim(progress: TowerProgress, id: String) -> int:
	var mission := find(id)
	if mission.is_empty():
		return 0
	var paid := due(mission)
	mission["claimed"] = maxi(mission["claimed"], reached(mission))
	progress.medals += paid
	earned += paid
	if paid > 0:
		progress.relics.earn(progress)
		progress.save()
	return paid


## Starts the next event when it's time, and brings in today's missions.
func update(progress: TowerProgress) -> void:
	if not is_open(progress):
		return
	var changed := false
	if number != progress.event_number():
		for mission in missions: # what was reached but not claimed
			late += due(mission)
			progress.medals += due(mission)
		number = progress.event_number()
		missions.clear()
		earned = 0
		changed = true
	var days := clampi(floori(progress.event_time() / 86400.0), 0, GameSettings.TOWER_EVENT_DAYS)
	var most: int = GameSettings.TOWER_EVENT_FIRST + GameSettings.TOWER_EVENT_DAILY * days
	if missions.size() < most:
		for id: String in _order():
			if missions.size() < most and find(id).is_empty() and _can_do(progress, id):
				missions.append({"id": id, "have": 0, "claimed": 0, "tier": clampi(progress.tiers_open() - 2, 1, GameSettings.TOWER_EVENT_BARE_TIER)})
				changed = true
	var today := progress._today()
	if day != today or changed and find("login").get("have", 1) == 0:
		day = today
		_add("login", 1)
		changed = true
	for mission in missions:
		if reached(mission) < 3 and _nothing_left(progress, mission["id"]):
			mission["have"] = GameSettings.TOWER_EVENT_MISSIONS[mission["id"]]["goals"][2]
			changed = true
	if changed:
		progress.save()


## The guaranteed ones first, then the rest in an order that depends only on
## which event it is.
func _order() -> Array:
	var first := []
	var rest := []
	for id: String in GameSettings.TOWER_EVENT_MISSIONS:
		(first if GameSettings.TOWER_EVENT_MISSIONS[id].get("always", false) else rest).append(id)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("event %d" % number)
	for i in range(rest.size() - 1, 0, -1):
		var other := dice.randi_range(0, i)
		var kept: String = rest[i]
		rest[i] = rest[other]
		rest[other] = kept
	return first + rest


func _can_do(progress: TowerProgress, id: String) -> bool:
	var info: Dictionary = GameSettings.TOWER_EVENT_MISSIONS[id]
	if progress.tiers_open() < info.get("needs_tier", 1) or info.has("needs_modules") and not progress.modules.opened:
		return false
	if info.has("needs_weapon") and not progress.ultimates.has(info["needs_weapon"]) or info.has("needs_unlock") and not progress.unlocks.has(info["needs_unlock"]):
		return false
	return not info.has("needs_card") or info["needs_card"].any(func(card: String) -> bool: return progress.copies[card] > 0)


## Some missions finish by themselves when there's nothing left to do them with.
func _nothing_left(progress: TowerProgress, id: String) -> bool:
	match GameSettings.TOWER_EVENT_MISSIONS[id].get("done_when", ""):
		"cards":
			return progress._top_cards() == progress.copies.size()
		"workshop":
			return progress.workshop.keys().all(func(upgrade: String) -> bool: return progress.workshop[upgrade] >= GameSettings.TOWER_UPGRADES[upgrade]["max"])
		"labs":
			return progress.labs.keys().filter(func(lab: String) -> bool: return progress.labs[lab] < GameSettings.TOWER_LABS[lab]["max"]).size() < 5
		"shatter":
			return progress.vault.has("auto_shatter")
	return false


## Adds what just happened, from TowerProgress.count_missions().
func count(happened: Dictionary) -> void:
	for mission in missions:
		var info: Dictionary = GameSettings.TOWER_EVENT_MISSIONS[mission["id"]]
		for what: String in info["count"]:
			if happened.has(what):
				_add(mission["id"], int(happened[what]), info.get("best", false))
	var bare := find("bare")
	if not bare.is_empty():
		for tier in range(bare["tier"], GameSettings.TOWER_TIERS.size() + 1):
			_add("bare", int(happened.get("bare_%d" % tier, 0)), true)


func _add(id: String, amount: int, best := false) -> void:
	var mission := find(id)
	if mission.is_empty():
		return
	var before := reached(mission)
	mission["have"] = maxi(mission["have"], amount) if best else mission["have"] + amount
	if reached(mission) > before and id != "login":
		news.append(GameSettings.tower_event_text(id, reached(mission) - 1, mission["tier"]))
