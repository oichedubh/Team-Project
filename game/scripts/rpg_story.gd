class_name RpgStory
extends RefCounted
## Game 7, Lanternmoor: what people say, and what you can do about it.
##
## talk() gives a Dictionary: "name", "pages" (one box of words each) and
## "choices", a list of [button text, action]. Actions are done by act(), which
## returns the next talk, or {} to stop talking.

const NAMES := {
	"keeper": "Sister Odile", "merchant": "Fenn the trader", "barkeep": "Bram Tully", "innkeeper": "Hesper Vane", "captain": "Captain Idris",
	"smith": "Corrin the smith", "guard": "Gate warden", "elder": "Old Pim", "townswoman": "Tamsin",
	"church_door": "Church of the First Lantern", "bar_door": "The Snuffed Candle", "inn_door": "The Wayfarer's Inn", "hall_door": "Wardens' Hall",
	"board": "Notice board", "fountain": "The Lamplighter", "well": "The old well", "signpost": "Signpost",
}
const BYE := ["Goodbye", "bye"]


## What the quest box in the corner says.
static func quest_text(hero: RpgHero) -> String:
	match hero.quest:
		RpgHero.Quest.NONE: return "Read the notice board by the Wardens' Hall, at the south end of town."
		RpgHero.Quest.HUNT: return "Beat monsters on the moor, south of the gate: %d of %d" % [hero.kills, GameSettings.RPG_QUEST_KILLS]
		RpgHero.Quest.REPORT: return "Tell Captain Idris the road is safer. He's outside the Wardens' Hall."
		RpgHero.Quest.BOSS: return "Beat Old Thornhide at the stone circle, in the south-east of the moor."
		RpgHero.Quest.BOSS_REPORT: return "Tell Captain Idris that Old Thornhide is beaten."
	return "The Moor Road is safe. More story to come!"


static func _say(id: String, pages: Array, choices: Array = [BYE]) -> Dictionary:
	return {"name": NAMES[id], "pages": pages, "choices": choices}


static func talk(id: String, hero: RpgHero) -> Dictionary:
	var quest := hero.quest
	match id:
		"keeper":
			return _say(id, ["Welcome, warden. While the First Lantern burns, no one from this town is ever truly lost.", "If the moor gets the better of you, we'll carry you home to these steps."])
		"church_door":
			return _say(id, ["The doors are shut for evening song. Warm light and low voices drift out through the coloured glass."])
		"merchant":
			return _shop(hero, "Tonics, moonwater, mending kits! Everything a warden forgets to pack.")
		"barkeep":
			if quest >= RpgHero.Quest.BOSS_REPORT:
				return _say(id, ["You put down Thornhide? Drinks are on the house. Once. Don't tell the others."])
			return _say(id, ["Boglings can't stand bright light. Swing your lantern at them and they come apart like wet bread.", "Gloomcaps are worse. Their spores go straight to your head, and there goes your magic."])
		"bar_door":
			return _say(id, ["THE SNUFFED CANDLE. Someone inside is singing, badly. Bram is keeping the door."])
		"innkeeper", "inn_door":
			return _say("innkeeper", ["A bed and a hot supper is %d coins. You'll wake up good as new." % GameSettings.RPG_INN_COST], [["Rest (%d coins)" % GameSettings.RPG_INN_COST, "rest"], BYE])
		"smith":
			if hero.gear >= GameSettings.RPG_GEAR_MAX:
				return _say(id, ["Not a scratch on you. Come back when that leather has seen some work.", "Mind you do come back. Worn gear hits softer and stops less."])
			return _say(id, ["Let's see. %d out of %d. I can have that sound again for %d coins." % [hero.gear, GameSettings.RPG_GEAR_MAX, hero.repair_cost()]], [["Repair (%d coins)" % hero.repair_cost(), "repair"], BYE])
		"guard":
			return _say(id, ["The Moor Road is through this gate. It's open country, so stay sharp.", "If a fight goes badly, run. There's no shame in it, and you can try again."])
		"elder":
			return _say(id, ["When I was a lad, Old Thornhide was only a piglet with a bad temper. Then he slept a winter in the stone circle.", "When he paws the ground, get your guard up. That's all the wisdom I have."])
		"townswoman":
			return _say(id, ["That statue is the first lamplighter. She walked the whole moor in one night, and lit the way for everyone behind her.", "You've a bit of her look about you, Maren."])
		"fountain":
			return _say(id, ["Carved in the base: SHE WENT AHEAD, SO THAT NONE NEED WALK IN THE DARK."])
		"well":
			return _say(id, ["You drop a pebble in. A long while later: plip."])
		"signpost":
			return _say(id, ["NORTH: Lanternmoor. WEST: Mirror Mere. SOUTH-EAST: the Singing Stones. Someone has scratched underneath: DON'T."])
		"hall_door":
			return _say(id, ["The Wardens' Hall. Captain Idris is outside, frowning at the gate."])
		"board":
			if quest == RpgHero.Quest.NONE:
				return _say(id, ["WARDENS WANTED. Lamps on the Moor Road are going out, and things are creeping in from the bog.", "Beat %d of them and report to Captain Idris. Reward: %d coins." % [GameSettings.RPG_QUEST_KILLS, GameSettings.RPG_REWARD_FIRST]], [["Take the job", "take_job"], ["Not yet", "bye"]])
			return _say(id, ["Lost: one grey cat, answers to nothing. Found: one grey cat, very cross.", quest_text(hero)])
		"captain":
			return _captain(quest)
	return {}


static func _captain(quest: RpgHero.Quest) -> Dictionary:
	match quest:
		RpgHero.Quest.NONE:
			return _say("captain", ["Maren. Good. There's work on the notice board, just along from the hall. Read it and get moving."])
		RpgHero.Quest.HUNT:
			return _say("captain", ["Still things crawling on my road, warden. Out through the south gate with you."])
		RpgHero.Quest.REPORT:
			return _say("captain", ["Three down, and the lamps are lit again. Good work. Here's your pay.", "But something is driving them out of the bog. A boar the size of a cart, down at the stone circle. Old Thornhide.", "Rest, mend your gear, stock up. Then finish this."], [["I'll see to him", "take_boss"]])
		RpgHero.Quest.BOSS:
			return _say("captain", ["Thornhide is at the stone circle, south-east across the moor. Guard when he paws the ground."])
		RpgHero.Quest.BOSS_REPORT:
			return _say("captain", ["You did it. I heard him go down from here.", "Lanternmoor owes you, Maren. The road is open, and you're the reason."], [["Take the reward", "finish"]])
	return _say("captain", ["Quiet night. I'd nearly forgotten what those were like."])


static func _shop(hero: RpgHero, words: String) -> Dictionary:
	var choices := []
	for id: String in GameSettings.RPG_ITEMS:
		var item: Dictionary = GameSettings.RPG_ITEMS[id]
		choices.append(["%s, %d coins (have %d)" % [item["name"], item["cost"], hero.items[id]], "buy:" + id])
	choices.append(BYE)
	return _say("merchant", [words], choices)


## Does what a button says. Returns the next thing said, or {} to stop.
static func act(action: String, hero: RpgHero) -> Dictionary:
	match action:
		"take_job":
			hero.quest = RpgHero.Quest.HUNT
			hero.kills = 0
		"take_boss":
			hero.quest = RpgHero.Quest.BOSS
			hero.coins += GameSettings.RPG_REWARD_FIRST
		"finish":
			hero.quest = RpgHero.Quest.DONE
			hero.coins += GameSettings.RPG_REWARD_BOSS
			return _say("captain", ["That's the end of this first chapter. You can keep exploring, fighting and levelling up. Thank you for playing!"])
		"rest":
			if hero.rest():
				return _say("innkeeper", ["Morning! You look much better. HP and MP are full."])
			return _say("innkeeper", ["That's not quite enough, love. Boglings carry coins, you know."])
		"repair":
			if hero.repair():
				return _say("smith", ["There. New stitches, sharp edge."])
			return _say("smith", ["I can't work for that. Come back with a few more coins."])
		_:
			if action.begins_with("buy:"):
				var id := action.trim_prefix("buy:")
				if hero.buy(id):
					return _shop(hero, "One %s, all yours. %s" % [GameSettings.RPG_ITEMS[id]["name"], GameSettings.RPG_ITEMS[id]["about"]])
				return _shop(hero, "You're a bit short of coins for that one.")
	return {}
