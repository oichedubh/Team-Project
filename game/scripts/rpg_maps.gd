class_name RpgMaps
extends RefCounted
## Game 7, Lanternmoor: the two maps, as lists you can edit. Everything is
## measured in map squares (48 pixels), from the top left corner.
##
## "ground" is laid in order, so later patches cover earlier ones:
##     [kind, left, top, width, height]
##     The game shows it as one picture per map (assets/images/rpg/ground_*.webp),
##     which also holds the shadows of the props. After you change the ground or
##     move a prop, make that picture again: see tools/art/rpg3d/render.py.
## "props" are buildings, trees and so on: [picture, x, y], where x, y is the
##     middle of the prop's foot. How much of it blocks the way is in SOLID.
## "walls" are patches nobody can walk on: [left, top, width, height]
## "people" can be talked to; what they say is in rpg_story.gd.
## "spots" are doors and signs that can be looked at.
## "exits": step on the patch to go "to" another map, arriving "at" a square.

## What part of each prop is solid, in pixels: [width, height] of a box
## standing on the prop's foot. Props not listed can be walked over.
const SOLID := {
	"church": [512, 360], "inn": [404, 360], "bar": [404, 350], "hall": [460, 330], "cottage_moss": [264, 210], "cottage_brown": [264, 210],
	"store_house": [224, 250], "stall_potions": [136, 40], "stall_food": [136, 40], "fountain": [280, 226], "lamp": [22, 14], "oak": [40, 26],
	"tree": [34, 22], "pine": [30, 22], "hedge": [92, 34], "hedge_long": [66, 226], "balustrade": [48, 30], "pillar": [30, 30], "board": [100, 26], "bench": [92, 22],
	"crates": [58, 40], "barrel": [40, 26], "well": [84, 46], "stone_a": [56, 26], "stone_b": [56, 26], "signpost": [16, 12],
}

const MAPS := {
	"town": {
		"name": "Lanternmoor",
		"size": [48, 44],
		"start": [20.0, 13.0],
		"music": "rpg_town",
		"ground": [
			["grass", 0, 0, 48, 44],
			["pavers", 0, 11, 40, 4], ["pavers", 18, 10, 4, 1],
			["cobble", 27, 8, 5, 3],
			["water", 31, 3, 6, 3],
			["wall", 0, 15, 48, 3], ["steps", 17, 15, 6, 3],
			["cobble", 0, 18, 40, 23], ["flags", 17, 18, 6, 25],
			["grass", 3, 20, 10, 9],
			["flags", 24, 24, 16, 2], ["flags", 24, 35, 16, 2], ["flags", 2, 37, 15, 2],
			["wall", 0, 41, 17, 3], ["wall", 23, 41, 25, 3],
		],
		"walls": [
			[0, 0, 48, 1], [-1, 0, 1, 44], [40, 0, 1, 44], [31, 3, 6, 3],
			[0, 15, 17, 3], [23, 15, 25, 3], [0, 41, 18.3, 3], [21.7, 41, 26, 3],
		],
		"props": [
			["church", 20, 10.2], ["cottage_moss", 5, 9], ["well", 29.5, 9.4],
			["oak", 27.3, 7.6], ["tree", 12.2, 9.6], ["tree", 1.4, 5], ["oak", 10.5, 5], ["tree", 38.3, 8.2], ["oak", 38.6, 4], ["tree", 34.5, 10], ["pine", 29, 3], ["pine", 9, 10.2],
			["flowers", 13.6, 10.7], ["flowers", 26.5, 10.6], ["flowers", 8.6, 8.4], ["flowers", 36, 7.6], ["flowers", 33, 7.4], ["bench", 33.5, 11.7],
			["lamp", 16.4, 14], ["lamp", 23.6, 14], ["pillar", 16.7, 15.05], ["pillar", 23.3, 15.05],
			["stall_potions", 5.5, 19.5], ["stall_food", 10.5, 19.5], ["crates", 13.2, 19.4], ["barrel", 3, 19.2],
			["fountain", 8, 28.2], ["flowers", 3.8, 21.8], ["flowers", 12.2, 28.4], ["flowers", 3.9, 28], ["flowers", 12.1, 22],
			["hedge_long", 20, 25], ["hedge_long", 20, 33.4], ["lamp", 20, 27.2], ["lamp", 20, 35.6],
			["lamp", 16.3, 21.5], ["lamp", 23.7, 21.5], ["lamp", 16.3, 30], ["lamp", 23.7, 30], ["lamp", 16.3, 39.8], ["lamp", 23.7, 39.8],
			["store_house", 26.6, 24], ["bar", 34.4, 24], ["barrel", 29.6, 24.6], ["barrel", 38.6, 24.7],
			["inn", 33.5, 35], ["bench", 30, 36], ["crates", 28.2, 34.8], ["barrel", 38.4, 35.4],
			["hall", 8.5, 37], ["board", 14.9, 36.4], ["barrel", 14, 37.4],
			["gate", 20, 43],
			["cottage_brown", 44.4, 23], ["cottage_moss", 44.4, 34], ["cottage_brown", 44.6, 11], ["tree", 41, 13.5], ["oak", 41.3, 27.6], ["tree", 40.8, 21], ["tree", 41, 32], ["oak", 41.2, 38.5], ["tree", 45, 39.6], ["tree", 41, 6.5], ["pine", 46.6, 28],
			["tree", 1.2, 32], ["oak", 1.3, 40.2], ["tree", 30.4, 40.4], ["oak", 35.4, 40.6],
		],
		"rows": [
			["balustrade", 0, 17, 15], ["balustrade", 23, 40, 15], ["wall_top", 0, 17, 41.2], ["wall_top", 23, 48, 41.2],
		],
		"people": [
			{"id": "keeper", "at": [22.6, 11.6], "facing": "down"},
			{"id": "merchant", "at": [8, 19.6], "facing": "down"},
			{"id": "barkeep", "at": [35.6, 24.9], "facing": "down"},
			{"id": "innkeeper", "at": [35, 35.9], "facing": "down"},
			{"id": "captain", "at": [8.2, 38], "facing": "down"},
			{"id": "smith", "at": [11.6, 37.9], "facing": "down"},
			{"id": "guard", "at": [17.7, 40.2], "facing": "right"},
			{"id": "elder", "at": [27.2, 37.6], "facing": "left"},
			{"id": "townswoman", "at": [14.2, 25], "facing": "left"},
		],
		"spots": [
			{"id": "church_door", "at": [20, 10.5]}, {"id": "bar_door", "at": [34.4, 24.2]}, {"id": "inn_door", "at": [33.5, 35.2]},
			{"id": "hall_door", "at": [6.7, 37.2]}, {"id": "board", "at": [14.9, 36.7]}, {"id": "fountain", "at": [8, 28.4]}, {"id": "well", "at": [29.5, 9.7]},
		],
		"exits": [{"patch": [17, 43, 6, 2], "to": "moor", "at": [20.0, 3.7]}],
		"monsters": [],
	},
	"moor": {
		"name": "The Moor Road",
		"size": [48, 32],
		"start": [20.0, 3.7],
		"music": "rpg_town",
		"ground": [
			["moor", 0, 0, 48, 32],
			["wall", 0, 0, 17, 2], ["wall", 23, 0, 25, 2], ["flags", 17, 0, 6, 3],
			["dirt", 18, 3, 4, 11], ["dirt", 8, 11, 24, 3], ["dirt", 29, 12, 3, 11], ["dirt", 7, 12, 3, 9],
			["water", 3, 21, 9, 5],
			["dirt", 27, 21, 9, 6],
		],
		"walls": [[-1, 0, 1, 32], [40, 0, 1, 32], [0, 31, 48, 1], [0, 0, 18.3, 2.2], [21.7, 0, 27, 2.2], [3, 21, 9, 5]],
		"props": [
			["gate", 20, 2.4], ["signpost", 22.8, 10.6], ["lamp", 17.2, 5], ["lamp", 22.8, 5],
			["pine", 2, 6], ["tree", 5, 4.6], ["pine", 8.4, 5.6], ["oak", 12.4, 5.4], ["pine", 1.2, 11], ["tree", 3.6, 9.5], ["pine", 1.4, 16.4], ["tree", 4.4, 18.4], ["pine", 1.3, 21], ["pine", 1.5, 28], ["tree", 5, 30], ["pine", 9, 30.6], ["oak", 14, 30.4], ["pine", 18, 30.7], ["tree", 22, 30.3], ["pine", 26, 30.8], ["oak", 31, 30.6], ["pine", 35.4, 30.6], ["tree", 39, 30],
			["oak", 27, 5.4], ["pine", 31, 5], ["tree", 34.8, 5.6], ["pine", 38.6, 5], ["pine", 39, 10], ["tree", 38.4, 15], ["pine", 39.2, 20], ["pine", 39, 26],
			["pine", 42, 7], ["tree", 44.6, 9], ["pine", 46.6, 6.6], ["pine", 42.4, 13], ["oak", 45.2, 16], ["pine", 42, 20], ["tree", 45, 23], ["pine", 42.4, 26], ["pine", 46.4, 28.6], ["tree", 43, 30.8],
			["stone_a", 28, 21.8], ["stone_b", 35, 21.8], ["stone_a", 26.8, 24.6], ["stone_b", 36.2, 24.6], ["stone_b", 28.6, 27.6], ["stone_a", 34.4, 27.6],
			["heather", 14, 8], ["heather", 25.6, 8.6], ["heather", 15.6, 17], ["heather", 21, 18.4], ["heather", 18, 22.6], ["heather", 23.6, 25], ["heather", 34.6, 9.4], ["heather", 35.6, 17.6], ["heather", 12.6, 16], ["heather", 14.4, 25.4], ["heather", 24.8, 17], ["heather", 5.6, 14.8], ["heather", 19.4, 27.4],
			["flowers", 16.4, 9.4], ["flowers", 12.8, 20.6], ["flowers", 13, 27], ["flowers", 26, 11], ["tree", 21.4, 21.6], ["oak", 15.6, 21.4],
		],
		"rows": [["wall_top", 0, 17, 0.7], ["wall_top", 23, 48, 0.7]],
		"people": [],
		"spots": [{"id": "signpost", "at": [22.8, 10.8]}],
		"exits": [{"patch": [17, -1, 6, 2.4], "to": "town", "at": [20.0, 40.4]}],
		"monsters": [
			{"id": "bogling", "at": [13, 13]}, {"id": "bogling", "at": [13.4, 22.8]}, {"id": "bogling", "at": [20, 16.6]}, {"id": "bogling", "at": [27, 9]},
			{"id": "gloomcap", "at": [23, 23.4]}, {"id": "gloomcap", "at": [35, 13]}, {"id": "gloomcap", "at": [16.6, 27]},
			{"id": "thornhide", "at": [31.5, 25]},
		],
	},
}


static func pixels(at: Array) -> Vector2:
	return Vector2(at[0], at[1]) * GameSettings.RPG_CELL


static func patch(values: Array) -> Rect2:
	return Rect2(values[0], values[1], values[2], values[3]) if values.size() == 4 else Rect2(values[1], values[2], values[3], values[4])


## Every prop on a map as [picture, position in pixels], rows included.
static func props_of(map: String) -> Array:
	var all := []
	for prop: Array in MAPS[map]["props"]:
		all.append([prop[0], pixels([prop[1], prop[2]])])
	for row: Array in MAPS[map]["rows"]:
		for x in range(row[1], row[2]):
			all.append([row[0], pixels([x + 0.5, row[3]])])
	return all


## Every patch on a map that blocks the way, in pixels.
static func solids_of(map: String) -> Array[Rect2]:
	var all: Array[Rect2] = []
	for wall: Array in MAPS[map]["walls"]:
		var rect := patch(wall)
		all.append(Rect2(rect.position * GameSettings.RPG_CELL, rect.size * GameSettings.RPG_CELL))
	for prop: Array in props_of(map):
		if SOLID.has(prop[0]):
			var size := Vector2(SOLID[prop[0]][0], SOLID[prop[0]][1])
			all.append(Rect2(prop[1] - Vector2(size.x / 2.0, size.y), size))
	for person: Dictionary in MAPS[map]["people"]:
		all.append(Rect2(pixels(person["at"]) - Vector2(13, 12), Vector2(26, 14)))
	return all
