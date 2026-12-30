class_name TowerRelics
extends RefCounted
## The Tower's relics: small bonuses kept for good, which work by themselves.
## One comes with each tier's wave 4,500 milestone, and the rest from events:
## earn enough medals in the event, or buy older ones later. TowerProgress owns
## this and passes itself in; the relics are in tower_relic_list.gd.

static var _all := {} # number -> name, stat, amount, rarity, and tier or event and medals

var bought: Array[int] = [] # from events, by number; the milestone ones follow from what's claimed
var bonuses := {} # stat -> total, shared with TowerRules
var news: Array[int] = [] # to announce


## Every relic by number, in the list's order.
static func all() -> Dictionary:
	if _all.is_empty():
		for i in TowerRelicList.MILESTONES.size():
			var row: Array = TowerRelicList.MILESTONES[i]
			_all[row[0]] = {"name": row[1], "stat": row[2], "amount": float(row[3]), "tier": i + 1, "rarity": "rare" if i < 5 else "epic" if i < 10 else "legendary"}
		for i in TowerRelicList.EVENTS.size():
			for row: Array in TowerRelicList.EVENTS[i][1]:
				_all[row[0]] = {"name": row[1], "stat": row[2], "amount": float(row[3]), "event": i, "medals": row[4], "rarity": "rare" if absi(row[4]) in GameSettings.TOWER_RELIC_RARE else "epic"}
	return _all


## Which event of the list is on in these two weeks.
static func event_now(progress: TowerProgress) -> int:
	return posmod(progress.event_number() - GameSettings.TOWER_RELIC_FIRST_EVENT, TowerRelicList.EVENTS.size())


## An event's name, with a number when it has come back.
static func event_name(event: int) -> String:
	var called: String = TowerRelicList.EVENTS[event][0]
	var times := 0
	for i in event + 1:
		times += 1 if TowerRelicList.EVENTS[i][0] == called else 0
	return called if times == 1 else "%s %d" % [called, times]


static func in_event(event: int) -> Array[int]:
	var found: Array[int] = []
	for row: Array in TowerRelicList.EVENTS[event][1]:
		found.append(row[0])
	return found


## "+5%", "+2 m" or "-2 s".
static func amount_text(stat: String, amount: float) -> String:
	return "%s%s%s" % ["-" if amount < 0.0 else "+", str(snappedf(absf(amount), 0.1)).trim_suffix(".0"), GameSettings.TOWER_RELIC_STATS[stat].get("unit", "%")]


static func bonus_text(stat: String, amount: float) -> String:
	return "%s %s" % [GameSettings.TOWER_RELIC_STATS[stat]["name"], amount_text(stat, amount)]


static func news_text(number: int) -> String:
	return "New relic! %s: %s" % [all()[number]["name"], bonus_text(all()[number]["stat"], all()[number]["amount"])]


func save() -> Dictionary:
	return {"bought": bought}


func load_from(saved: Dictionary) -> void:
	if saved.get("bought") is Array:
		for number: Variant in saved["bought"]:
			if (number is int or number is float) and all().get(int(number), {}).has("event") and not bought.has(int(number)):
				bought.append(int(number))


func has(progress: TowerProgress, number: int) -> bool:
	var info: Dictionary = all()[number]
	return progress.claimed[info["tier"] - 1] >= GameSettings.TOWER_RELIC_WAVE if info.has("tier") else bought.has(number)


func count(progress: TowerProgress) -> int:
	return all().keys().filter(func(number: int) -> bool: return has(progress, number)).size()


## Adds up what every relic gives. The same bonuses add together.
func refresh(progress: TowerProgress) -> void:
	bonuses.clear()
	for number: int in all():
		if has(progress, number):
			var info: Dictionary = all()[number]
			bonuses[info["stat"]] = bonuses.get(info["stat"], 0.0) + info["amount"]


## A total as a share to multiply by, or as it is for ones that aren't in %.
func bonus(stat: String) -> float:
	return share(bonuses, stat)


static func share(totals: Dictionary, stat: String) -> float:
	return totals.get(stat, 0.0) * (1.0 if GameSettings.TOWER_RELIC_STATS[stat].has("unit") else 0.01)


## Gives the event's relics that enough medals have been earned for.
func earn(progress: TowerProgress) -> void:
	var got := false
	if progress.events.number == progress.event_number():
		for number in in_event(event_now(progress)):
			var medals: int = all()[number]["medals"]
			if medals > 0 and progress.events.earned >= medals and not bought.has(number):
				bought.append(number)
				news.append(number)
				got = true
	if got:
		refresh(progress)


## Older relics for gems this week, whether you have them or not. Everyone gets
## the same ones, and each comes round once before any comes back.
func offers(progress: TowerProgress) -> Array[int]:
	var order := all().keys().filter(func(number: int) -> bool: return all()[number].has("event"))
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("relics")
	for i in range(order.size() - 1, 0, -1):
		var other := dice.randi_range(0, i)
		var kept: int = order[i]
		order[i] = order[other]
		order[other] = kept
	var found: Array[int] = []
	for i in GameSettings.TOWER_RELIC_OFFERS:
		var number: int = order[posmod(progress.week_number() * GameSettings.TOWER_RELIC_OFFERS + i, order.size())]
		if all()[number]["event"] != event_now(progress):
			found.append(number)
	return found


## Relics for medals: from earlier times this event was on, and its extra ones.
func sale(progress: TowerProgress) -> Array[int]:
	var now := event_now(progress)
	var found: Array[int] = []
	for event in TowerRelicList.EVENTS.size():
		if TowerRelicList.EVENTS[event][0] == TowerRelicList.EVENTS[now][0]:
			found.append_array(in_event(event).filter(func(number: int) -> bool: return event != now or all()[number]["medals"] < 0))
	return found


## What it costs in "medals" or "gems", or -1 when it isn't for sale for that.
func price(progress: TowerProgress, number: int, money: String) -> int:
	if not progress.events.is_open(progress) or has(progress, number) or not (sale(progress) if money == "medals" else offers(progress)).has(number):
		return -1
	return GameSettings.TOWER_RELIC_PRICES[all()[number]["rarity"]][money]


func buy(progress: TowerProgress, number: int, money: String) -> bool:
	var cost := price(progress, number, money)
	if cost < 0 or progress.get(money) < cost:
		return false
	progress.set(money, progress.get(money) - cost)
	bought.append(number)
	refresh(progress)
	progress.save()
	return true
