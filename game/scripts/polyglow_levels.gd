class_name PolyglowLevels
extends RefCounted
## What there is to play in Polyglow and how the player has done: the
## Campaign's levels, the Endless set-up, the Daily challenge made from the
## date, and the stars and bests (kept in settings.cfg through Prefs).
##
## To add a level, add a line to LEVELS:
##   name    what it's called
##   moves   swaps you get (tests/polyglow_balance.gd helps to set these)
##   kinds   the shapes in play: a list of names, or how many to take from
##           the start of PolyglowRules.KINDS (4 is easy, 7 hard)
##   goals   what to clear: a shape from PolyglowRules.KINDS and how many.
##           "static", "blocks", "barriers", "bulbs", "comets" and "vortexes" mean all of them; the number
##           is counted from the layout. "sparks" is how many the generators must give.
##   stars   the score for three stars; two thirds of it is two stars
##   layout  (optional) rows of the same length, up to 9 across and 11 down:
##             .  any shape          0 to 6  that shape from KINDS
##             s  static             S  thick static (two layers)
##             b  steel block, falls
##             w  barrier, stays put W, X, Y, Z  with two to five layers
##             r, R  a barrier with one or two layers and a clamp, which is one more
##             c  a comet            o  a vortex
##             M  a generator, which gives a spark when hit
##             h, i, j, k, l  a bulb with one to five layers
##             A to G  a Nova of that shape from KINDS     P  a Prism
##             _  starts empty       (space)  not part of the board
##   static  (optional) rows of digits, the layers of static on each square,
##           when the layout is already using that square for something
##   covers  (optional) rows of digits: 1 shuts what's on that square in glass,
##           and 2 puts a lock on it.
##           The layout must say which shape is inside, not "."
##   beams   (optional) square -> "row", "column" or "dart", to start as a Beam or a Dart
##   exits   (optional) true: comets go home from every square that has none of
##           the board right under it. Or a list of the squares they go home from
##   closed  (optional) true: nothing falls over a gap in a column
##   portals (optional) square -> the square where what falls out of it comes in.
##           For closed boards
##   unfed   (optional) columns that no new pieces come into
##   hard    (optional) 1 marks the level hard, 2 very hard
##   lockbox (optional) a box three squares across and down, which opens when all
##           the barriers are gone (only for show: the goal is the barriers).
##           "below", or the square its top left goes on, over a gap in the layout
##   dispensers  (optional) column, or the square under it -> [what, n]: one in
##           every n pieces that come in there is special. "row" or "column" drops
##           Beams that point that way, "beam" either, and "nova", "prism", "dart",
##           "vortex" and "comet" those. A list of them drops any one

const FOUR := ["lens", "square", "pentagon", "septagon"]
const RED_FOUR := ["circle", "square", "pentagon", "septagon"]
const FIVE := ["circle", "lens", "square", "pentagon", "septagon"]

const LEVELS := [
	{"name": "Blue Signal", "moves": 28, "stars": 11300, "kinds": FOUR, "goals": {"pentagon": 40}},
	{"name": "Breakthrough", "moves": 25, "stars": 12700, "kinds": FOUR, "goals": {"barriers": 0}, "dispensers": {1: ["beam", 4], 7: ["beam", 4]}, "layout": [
		"     ...", "     ...", " .......", " ..wwwww", "...wwwww", " ..wwwww", " ..wwwww", " ..wwwww"]},
	{"name": "Spire", "moves": 25, "stars": 8800, "kinds": FOUR, "goals": {"barriers": 0}, "layout": [
		"  w4w  ", "  434  ", " WW4WW ", " WW4WW ", "BW4w6WB", "WW6W4WW", "wWWwWWw", " wWBWw "]},
	{"name": "Powerhouse", "moves": 25, "stars": 19200, "kinds": FOUR, "goals": {"barriers": 0, "square": 50}, "dispensers": {4: ["prism", 6]}, "layout": [
		" w44344w ", " www4www ", " w3w3w3w ", "wwwwwwwww", "3w3w3w3w3", "3WWWWWWW3", "WWWW3WWWW", "3W3WWW3W3"]},
	{"name": "Porthole", "moves": 15, "stars": 3700, "kinds": FOUR, "goals": {"static": 0}, "layout": [
		"  343  ", " 41614 ", "3141413", "4614164", "3141413", " 41614 ", "  343  "], "static": [
		"0000000", "0011100", "0111110", "0111110", "0111110", "0011100", "0000000"]},
	{"name": "Diamond", "moves": 25, "stars": 10500, "kinds": RED_FOUR, "goals": {"static": 0}, "layout": [
		"   404   ", "  43634  ", " 4340434 ", "434363434", "060606060", "434363434", " 4340434 ", "  43634  ", "   404   "], "static": [
		"000000000", "000111000", "001111100", "022222220", "022222220", "022222220", "001111100", "000111000", "000000000"]},
	{"name": "The Vault", "moves": 25, "stars": 40000, "kinds": RED_FOUR, "goals": {"static": 0}, "dispensers": {2: ["beam", 4], 6: ["beam", 4]}, "layout": [
		"   363   ", "  36063  ", " 3604063 ", "360434063", "60wwwww06", "0ww___ww0", "ww_____ww", "w_______w", "w_______w"], "static": [
		"000000000", "000000000", "000000000", "000000000", "000000000", "000111000", "001111100", "011111110", "011111110"]},
	{"name": "Strongboxes", "moves": 30, "stars": 7000, "kinds": FIVE, "goals": {"barriers": 0, "pentagon": 40}, "layout": [
		"........", "........", "..Z..Z..", "..Z..Z..", "........", "..Z..Z..", "..Z..Z..", "........", "........"]},
	{"name": "Undercover", "moves": 25, "stars": 3900, "kinds": RED_FOUR, "goals": {"static": 0}, "layout": [
		" 434 434 ", "w44w w44w", "wwwwwwwww", "wwwwwwwww", "wwwwwwwww"], "static": [
		"000000000", "000101000", "011111110", "011111110", "011111110"]},
	{"name": "Bedrock", "moves": 27, "stars": 20000, "kinds": RED_FOUR, "goals": {"barriers": 0}, "layout": [
		"404   404", "0404P4040", "wwwwwwwww", "wEwEwEwEw", "WWWWWWWWW", "WWWWWWWWW", "WAXAXAXAW", "WXXXXXXXW"]},
	{"name": "Pedestal", "moves": 27, "stars": 15500, "kinds": RED_FOUR, "goals": {"bulbs": 0, "barriers": 0}, "layout": [
		"  36363  ", "  63636  ", "  wwhww  ", "  wwwww  ", " whwhwhw ", "WWWWWWWWW", "iWiWiWiWi", "WWWWWWWWW", "iWiWiWiWi"]},
	{"name": "Light Bulbs", "moves": 25, "stars": 8300, "kinds": FIVE, "goals": {"static": 0}, "layout": [
		"1h161h1", "61i1i16", "h61h16h", "4i616i4", "34i0i43", "i34i43i", "6j343j6", "16j3j61", "i16j61i"], "static": [
		"1111111", "1111111", "1111111", "1111111", "1111111", "1111111", "1111111", "1111111", "1111111"]},
	{"name": "Keystone", "moves": 30, "stars": 18900, "kinds": RED_FOUR, "goals": {"static": 0, "barriers": 0, "bulbs": 0}, "layout": [
		"wh34343hw", "jw43434wj", "kwh434hwk", "Wjw343wjW", "Wkwh3hwkW", " Wjw4wjW ", " WkwhwkW ", "  WjWjW  ", "  WkWkW  "], "static": [
		"111111111", "111111111", "111111111", "111111111", "011111110", "011111110", "011111110", "001111100", "000000000"]},
	{"name": "Heartbeat", "moves": 25, "stars": 22000, "kinds": FIVE, "goals": {"barriers": 0, "circle": 45}, "dispensers": {2: ["nova", 4], 4: ["nova", 4], 6: ["nova", 4]}, "layout": [
		" 634 436 ", "644141446", "3BWWBWWB3", "1WW0W0WW1", " WAW0WAW ", "  W0W0W  ", "   W0W   ", "    W    "]},
	{"name": "Deep Static", "moves": 25, "stars": 12400, "kinds": FIVE, "goals": {"static": 0}, "dispensers": {1: ["beam", 4], 5: ["beam", 4]}, "beams": {Vector2i(1, 0): "column", Vector2i(5, 0): "column"}, "layout": [
		"6460646", "4343434", "0w030w0", "0w060w0", "hwWWWwh", "WWWWWWW", "whwWwhw", "wwwWwww", "BwwWwwB"], "static": [
		"0000000", "1111111", "1122211", "1122211", "1111111", "1212121", "1212121", "1212121", "1111111"]},
	{"name": "Chandelier", "moves": 25, "stars": 9200, "kinds": FIVE, "goals": {"static": 0, "bulbs": 0}, "layout": [
		"   303   ", "  63600  ", " 3466310 ", " 411h341 ", "i6i616i3i", "364h4h643", "j0j364j6j", " 13h4h14 ", " 6k030k1 "], "static": [
		"000000000", "000020000", "000222000", "022222220", "121222121", "222121222", "121222121", "022121220", "021222120"]},
	{"name": "Landslide", "moves": 27, "stars": 19400, "kinds": ["circle", "lens", "pentagon", "septagon"], "goals": {"barriers": 0}, "layout": [
		"160  1061", "Y4w  6106", "wYwwwE610", "wwY4wPE61", "wwwYwww  ", "Z4wwY4w  ", "WZwwwYww0", " WZ4wwY46", "  WZwwwY1"]},
	{"name": "Butterfly", "moves": 30, "stars": 12400, "kinds": FIVE, "goals": {"static": 0}, "dispensers": {4: ["prism", 6]}, "layout": [
		"h0j   j0h", "0k41 16k6", "k034i306k", "i43i6i04i", "j0j606j0j", "i14i6i61i", "k361i664k", "1k43 31k6", "h0k   k1h"], "static": [
		"122000221", "220000022", "200202002", "102020201", "100222001", "102020201", "200202002", "220000022", "122000221"]},
	{"name": "Lantern", "moves": 27, "stars": 5600, "kinds": FIVE, "goals": {"static": 0, "barriers": 0}, "beams": {Vector2i(4, 1): "row"}, "layout": [
		"    P    ", "   646   ", "  13131  ", " 6060606 ", "3W3W3W3W3", "W1W1W1W1W", " X4X4X4X ", " 4X4X4X4 ", "  1X4X1  "], "static": [
		"000000000", "000010000", "000111000", "001111100", "012121210", "021212120", "002121200", "011212110", "001111100"]},
	{"name": "Lockbox", "moves": 23, "stars": 28100, "kinds": RED_FOUR, "goals": {"barriers": 0}, "lockbox": "below", "layout": [
		"303030330", "330www033", "003www300", "330www033", "wwwWWWwww", "wwwWWWwww", "WWRRRRRWW", "WWRRRRRWW"]},
	{"name": "Comet Fall", "moves": 15, "stars": 7500, "kinds": FOUR, "goals": {"comets": 0}, "exits": true, "beams": {Vector2i(4, 1): "column"}, "layout": [
		"  c4c4c  ", "  61416  ", "  36363  ", "  14341  ", "141161141", "164363461", " 1631361 ", "  46364  ", "   131   "]},
	{"name": "Triple Drop", "moves": 25, "stars": 17700, "kinds": FOUR, "goals": {"comets": 0}, "exits": true, "dispensers": {3: ["row", 4]}, "layout": [
		" 63c36 ", "c36j63c", "w63w36w", "i36j63i", "w63w36w", "i36i63i", "w63w36w", "j36i63j", " 63w36 "]},
	{"name": "First Light", "moves": 24, "stars": 2500, "kinds": 7, "goals": {"circle": 12, "septagon": 12}},
	{"name": "Red Alert", "moves": 25, "stars": 12200, "kinds": FIVE, "goals": {"bulbs": 0, "barriers": 0, "circle": 40}, "dispensers": {1: ["beam", 4], 7: ["beam", 4]}, "layout": [
		"  01310  ", "W1130311W", "hW04340Wh", "WhW1h1WhW", "WWWwWwWWW", "hWXXhXXWh", "WhXiXiXhW", " WiXiXiW ", "  XXXXX  "]},
	{"name": "Staircase", "moves": 25, "stars": 25000, "kinds": FOUR, "goals": {"comets": 0, "barriers": 0}, "exits": true, "dispensers": {0: ["row", 4], 5: ["nova", 4], 8: ["row", 4]}, "layout": [
		"16c61    ", "61616    ", "1www1    ", "wwwww1c61", "wwwwwwwww", "wwwwwwwww", "    wwwww", "    wwwww", "    wwwww"]},
	{"name": "Corner Posts", "moves": 25, "stars": 11600, "kinds": FIVE, "goals": {"static": 0}, "dispensers": {1: ["beam", 4], 4: ["prism", 6], 7: ["beam", 4]}, "layout": [
		"4 03030 4", "  30303  ", "wwwwwwwww", "wwww4wwww", "www4P4www", "6W6w4w1W1", "W6W6w1W1W", "  6WwW1  ", "4 W6w1W 4"], "static": [
		"201121102", "001121100", "111121111", "111010111", "222111222", "111010111", "111121111", "001121100", "201121102"]},
	{"name": "Meteor Shower", "moves": 23, "stars": 40000, "kinds": FOUR, "goals": {"comets": 0}, "exits": true, "dispensers": {2: ["beam", 4], 4: ["column", 4], 6: ["beam", 4]}, "layout": [
		"c6161616c", "c161c161c", "c616c616c", "cWWWcWWWc", "wccWWWccw", " wcWcWcw ", "  wcccw  ", "   wcw   ", "    W    "]},
	{"name": "Landing Lights", "moves": 30, "stars": 26000, "kinds": FIVE, "goals": {"static": 0, "barriers": 0}, "dispensers": {0: ["beam", 4], 1: ["beam", 4], 2: ["beam", 4], 3: ["beam", 4], 4: ["beam", 4]}, "layout": [
		"    w1313", "   ww3131", "  wwiii13", " wwwiEi31", "wwZZZiiww", "wwZAZwww ", "jjZZZww  ", "jAjwww   ", "jjjww    "], "static": [
		"000011111", "000111111", "001122211", "011122211", "112222211", "112221110", "222221100", "222111000", "222110000"]},
	{"name": "Behind Glass", "moves": 20, "stars": 8600, "kinds": FOUR, "goals": {"static": 0}, "layout": [
		"  636  ", " 61416 ", "4143414", "6334336", "_______", "3636363", " 14141 ", "  363  "], "covers": [
		"0000000", "0000000", "0110110", "1111111", "0000000", "1111111", "0111110", "0011100"], "static": [
		"0000000", "0000000", "0100010", "1111111", "2222222", "1111111", "0111110", "0011100"]},
	{"name": "Display Case", "moves": 20, "stars": 16900, "kinds": FOUR, "goals": {"barriers": 0, "bulbs": 0}, "dispensers": {0: ["row", 4], 8: ["row", 4]}, "beams": {Vector2i(0, 2): "row", Vector2i(8, 2): "row", Vector2i(0, 4): "row", Vector2i(8, 4): "row"}, "layout": [
		" 6161643 ", "16Z116l16", "31Z631l34", "33Z114l61", "44Z631l16", "63Z463l63", " 6646464 "], "covers": [
		"000000000", "001010100", "001010100", "001010100", "001010100", "001010100", "000000000"]},
	{"name": "Frozen Comets", "moves": 20, "stars": 9900, "kinds": FOUR, "goals": {"comets": 0}, "exits": true, "layout": [
		" 6466 ", "c6364c", " 3144 ", "c1343c", " c63c ", "c6446c", " c11c ", "c1361c", " c64c "], "covers": [
		"000000", "100001", "000000", "101101", "010010", "101101", "010010", "101101", "010010"]},
	{"name": "Indigo Shift", "moves": 22, "stars": 2900, "kinds": 6, "goals": {"hexagon": 18, "circle": 18}},
	{"name": "Corner Noise", "moves": 26, "stars": 5400, "kinds": 5, "goals": {"static": 0}, "layout": [
		"sss..sss", "ss....ss", "s......s", "........", "........", "s......s", "ss....ss", "sss..sss"]},
	{"name": "Wide Fall", "moves": 29, "stars": 30000, "kinds": FIVE, "goals": {"comets": 0, "barriers": 0}, "exits": true, "dispensers": {2: ["column", 4], 3: ["beam", 4], 4: ["beam", 4], 5: ["beam", 4], 6: ["column", 4]}, "layout": [
		"  c106c  ", "ccw633wcc", " wh340hw ", "cWw434wWc", " WiwwwiW ", "cWWWWWWWc", " WiWiWiW ", "cWXXXXXWc"], "covers": [
		"001000100", "110000011", "000000000", "100000001", "000000000", "100000001", "000000000", "100000001"]},
	{"name": "Strongroom", "moves": 23, "stars": 70000, "kinds": RED_FOUR, "goals": {"barriers": 0}, "lockbox": Vector2i(1, 7), "dispensers": {1: ["prism", 6], 5: ["row", 4], 6: ["row", 4]}, "layout": [
		"   646003", "   460033", "wrw464300", "wrw646403", "wrw646330", "wrwwwwwww", "wrrrrwwww", "w   rwwww", "    rwwww", "    rrrrr", "   wwwwww"], "covers": [
		"000000000", "000000000", "100000000", "100000000", "100000000", "100000000", "100000000", "100000000", "000000000", "000000000", "000111111"]},
	{"name": "Generators", "moves": 25, "stars": 6900, "kinds": FOUR, "goals": {"sparks": 50}, "layout": [
		"64131316", "61464613", "14M16M44", "43343416", "66113163", "34MMMM64"]},
	{"name": "Power Grid", "moves": 28, "stars": 11300, "kinds": FIVE, "goals": {"static": 0, "sparks": 20}, "dispensers": {0: ["column", 4], 1: ["column", 4], 3: ["row", 4], 5: ["column", 4], 6: ["column", 4]}, "layout": [
		"6063606", "0641460", "6304036", "M14341M", "M30403M", "MM414MM", "MMM3MMM"], "static": [
		"2220222", "2200022", "2002002", "2022202", "1002001", "1200021", "1222221"]},
	{"name": "Undercurrent", "moves": 23, "stars": 11300, "kinds": FOUR, "goals": {"comets": 0, "sparks": 22, "barriers": 0}, "exits": true, "layout": [
		" c c c ", " M M M ", "3M4M3M6", "6Y1Y3Y6", "3163413", "3466116", "1646463", "MMMMMMM", " WWWWW "]},
	{"name": "Fuse Box", "moves": 32, "stars": 21100, "kinds": RED_FOUR, "goals": {"static": 0, "bulbs": 0, "barriers": 0}, "dispensers": {0: ["column", 4], 8: ["row", 4]}, "layout": [
		"004400   ", "440044   ", "iiiiii   ", "WWWWWWi40", " iji Wi40", "XXXXiWi04", "ikiXjWi04", "YYkXiWi40", "YYiX Wi40"], "static": [
		"111111000", "111111000", "111111000", "111111111", "011101111", "011111111", "111111111", "111111111", "111001111"]},
	{"name": "Power Station", "moves": 25, "stars": 8400, "kinds": FOUR, "goals": {"bulbs": 0, "sparks": 45, "pentagon": 45}, "layout": [
		"M44   66M", "M436 134M", "M613k134M", "  44k44  ", "M433k136M", "M3k6M6k6M", "M64M M41M", "MMM   MMM"]},
	{"name": "Ice Shelf", "moves": 30, "stars": 7200, "kinds": FIVE, "goals": {"static": 0, "comets": 0}, "exits": true, "covers": [
		"0000000", "0000000", "0000000", "0000000", "1111111", "1111111", "0000000", "0000000", "1010101"], "layout": [
		"43   60", "03   34", "1636016", "0146630", "4343613", "0633066", "_______", "_______", "c c c c"], "static": [
		"0000000", "0000000", "1111111", "1111111", "1111111", "1111111", "2222222", "2222222", "1111111"]},
	{"name": "Barrel Works", "moves": 26, "stars": 40000, "kinds": FOUR, "goals": {"sparks": 75, "barriers": 0}, "dispensers": {1: ["nova", 4], 3: ["column", 4], 5: ["nova", 4]}, "beams": {Vector2i(2, 0): "column"}, "layout": [
		"1D644G1", "MZ136ZM", "MZ413ZM", "MZ343ZM", "1641461", " 3MMM6 ", " ZMMMZ ", " ZMMMZ "]},
	{"name": "Out of Reach", "moves": 30, "stars": 3300, "kinds": FOUR, "goals": {"static": 0}, "closed": true, "dispensers": {Vector2i(3, 5): ["dart", 4], Vector2i(4, 5): ["dart", 4]}, "beams": {Vector2i(4, 7): "dart"}, "layout": [
		"0      0", " 0    0 ", "0      0", " 0    0 ", "0      0", "   33   ", "  6161  ", "  1343  ", "  6464  "], "static": [
		"20000002", "02000020", "20000002", "02000020", "20000002", "00000000", "00000000", "00000000", "00000000"]},
	{"name": "Four Corners", "moves": 32, "stars": 5200, "kinds": FOUR, "goals": {"static": 0}, "closed": true, "beams": {Vector2i(0, 0): "dart", Vector2i(8, 0): "dart", Vector2i(0, 7): "dart", Vector2i(8, 7): "dart"}, "layout": [
		"2       2", "C   3   C", "  3 4 3  ", " w43434w ", " wwwwwww ", "  WWWWW  ", "  XXXXX  ", "2       2", "C       C"], "static": [
		"000000000", "000010000", "001010100", "011111110", "011111110", "001111100", "001111100", "000000000", "000000000"]},
	{"name": "Traffic Lights", "moves": 20, "stars": 2900, "kinds": 6, "goals": {"circle": 16, "lens": 16, "square": 16}},
	{"name": "Crossed Wires", "moves": 25, "stars": 14200, "kinds": FOUR, "goals": {"static": 0}, "beams": {Vector2i(2, 2): "column", Vector2i(6, 2): "column", Vector2i(3, 3): "row", Vector2i(3, 5): "row"}, "layout": [
		" 34344 ", "w36633w", "1614116", "Www4wwW", "wwwwwww", "Www6wwW", "wwwwwww", "W W W W"], "static": [
		"0222220", "2222222", "2222222", "2222222", "2222222", "2222222", "2222222", "2020202"]},
	{"name": "Signal Tower", "moves": 30, "stars": 5000, "kinds": FIVE, "goals": {"static": 0}, "closed": true, "dispensers": {Vector2i(4, 6): ["dart", 4]}, "beams": {Vector2i(4, 1): "dart"}, "covers": [
		"000000000", "000000000", "000000000", "000000000", "110000011", "010101010", "111111111", "011111110", "111111111"], "layout": [
		"    P    ", "    4    ", "  1   6  ", "  33040  ", "634634010", " 613 336 ", "640144300", " 1041314 ", "014106644"], "static": [
		"000000000", "000000000", "001000100", "001222100", "111222111", "011202110", "111222111", "011222110", "111222111"]},
	{"name": "Quarry", "moves": 24, "stars": 13600, "kinds": FOUR, "goals": {"barriers": 0, "bulbs": 0}, "closed": true, "dispensers": {0: ["row", 4]}, "layout": [
		"   614   ", " 6614Wjh ", " 614WXjhW", "614WXWj  ", "143iXi   ", "436iXi   ", "143WXWj  ", " 143WXjhW", " 6143Wjh "]},
	{"name": "Fuel Lines", "moves": 28, "stars": 13900, "kinds": FOUR, "goals": {"static": 0, "sparks": 15}, "dispensers": {0: ["column", 4], 6: ["column", 4]}, "beams": {Vector2i(2, 3): "dart", Vector2i(4, 3): "dart", Vector2i(3, 4): "dart"}, "covers": [
		"0000000", "0000000", "1010101", "1111111", "0001000", "0001000", "0001000"], "layout": [
		"1313131", "6161616", "3636363", "4343434", "www4www", "Mww3wwM", "MMw4wMM"], "static": [
		"0000000", "0000000", "2222222", "2222222", "1112111", "1112111", "1112111"]},
	{"name": "Goods Yard", "moves": 24, "stars": 17200, "kinds": RED_FOUR, "goals": {"barriers": 0, "bulbs": 0}, "closed": true, "lockbox": Vector2i(0, 0), "dispensers": {Vector2i(3, 4): ["dart", 4], Vector2i(3, 8): ["dart", 4]}, "beams": {Vector2i(3, 4): "dart", Vector2i(3, 6): "dart", Vector2i(4, 7): "column", Vector2i(5, 7): "column", Vector2i(6, 7): "column", Vector2i(7, 7): "column", Vector2i(8, 7): "column", Vector2i(3, 8): "dart", Vector2i(3, 10): "dart"}, "covers": [
		"000000000", "000000000", "000000000", "000000000", "000100000", "000100000", "000100000", "000011111", "000100000", "000100000", "000100000"], "layout": [
		"    40040", "    44004", "    04400", "    40040", "www4wwwww", "whwwwwhhw", "www4wwwww", "    40404", "www4rrrrr", "whwwrrrrr", "www4rrrrr"]},
	{"name": "Laser Grid", "moves": 23, "stars": 16000, "kinds": FOUR, "goals": {"barriers": 0}, "covers": [
		"0000000", "0000000", "0000000", "0222220", "0222220", "0000000", "0222220", "0222220", "0000000"], "layout": [
		"6113634", "6461146", "1313131", "3131313", "4131314", "wwwwwww", "w64646w", "w64646w", "wWWWWWw"]},
	{"name": "Tripwire", "moves": 30, "stars": 40000, "kinds": FOUR, "goals": {"comets": 0}, "exits": [Vector2i(1, 6), Vector2i(2, 6), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 6)], "dispensers": {2: ["column", 4], 3: ["column", 4], 5: ["column", 4], 6: ["column", 4]}, "beams": {Vector2i(0, 0): "column", Vector2i(8, 0): "column", Vector2i(4, 4): "row"}, "covers": [
		"000000000", "000000000", "000000000", "000000000", "222000222", "222222222", "222222222"], "layout": [
		"336433113", "463113434", "463341634", "1c41136c3", "131166131", "wwwwwwwww", "wwwwwwwww"]},
	{"name": "Trapdoor", "moves": 21, "stars": 16000, "kinds": FOUR, "goals": {"static": 0}, "closed": true, "portals": {Vector2i(1, 3): Vector2i(1, 5), Vector2i(2, 3): Vector2i(2, 5), Vector2i(3, 3): Vector2i(3, 5), Vector2i(4, 3): Vector2i(4, 5), Vector2i(5, 3): Vector2i(5, 5)}, "dispensers": {1: ["beam", 4], 5: ["beam", 4], 0: [["dart", "column"], 4], 6: [["dart", "column"], 4]}, "covers": [
		"0000000", "0000000", "0000000", "0111110", "0000000", "0000000", "0000000", "0000000", "0000000"], "layout": [
		" w636w ", "ww363ww", "ww636ww", "w14141w", "w     w", "w_____w", "ww___ww", "www_www", "wwwwwww"], "static": [
		"0111110", "1111111", "1111111", "1111111", "1000001", "0111110", "1111111", "1111111", "1111111"]},
	{"name": "Relay", "moves": 21, "stars": 22000, "kinds": FOUR, "goals": {"static": 0, "comets": 0}, "closed": true, "exits": true, "portals": {Vector2i(0, 3): Vector2i(0, 5), Vector2i(1, 3): Vector2i(1, 5), Vector2i(2, 3): Vector2i(2, 5), Vector2i(3, 3): Vector2i(3, 5), Vector2i(4, 2): Vector2i(4, 6), Vector2i(5, 2): Vector2i(5, 6), Vector2i(6, 2): Vector2i(6, 6)}, "dispensers": {0: ["beam", 4], 2: ["beam", 4], 4: ["beam", 4], 6: ["beam", 4], 1: [["dart", "beam"], 4], 3: [["dart", "beam"], 4], 5: [["dart", "beam"], 4]}, "beams": {Vector2i(1, 6): "dart", Vector2i(3, 6): "dart", Vector2i(5, 6): "dart", Vector2i(0, 7): "dart", Vector2i(2, 7): "dart", Vector2i(4, 7): "dart", Vector2i(6, 7): "dart", Vector2i(1, 8): "dart", Vector2i(3, 8): "dart", Vector2i(5, 8): "dart"}, "layout": [
		"4141ccc", "1414www", "3141www", "1314   ", "       ", "wwww   ", "w1w1w3w", "6w4w1w3", "w4w3w6w"], "static": [
		"2222111", "2222111", "2222111", "2222000", "0000000", "1111000", "1212121", "2121212", "1212121"]},
	{"name": "Undertow", "moves": 20, "stars": 70000, "kinds": FOUR, "goals": {"barriers": 0, "vortexes": 0}, "hard": 1, "closed": true, "dispensers": {0: ["column", 4], 1: ["column", 4], 2: ["column", 4], 3: ["column", 4], 4: ["column", 4], 5: ["column", 4], 6: ["column", 4], 7: ["column", 4], Vector2i(3, 5): ["row", 4], Vector2i(4, 5): ["row", 4], Vector2i(3, 8): ["row", 4], Vector2i(4, 8): ["row", 4]}, "layout": [
		"ooo43ooo", "ww3346ww", "ooo41ooo", "ww3366ww", "ooo  ooo", "WWWooWWW", "WWWooWWW", "WWW  WWW", "WWW11WWW"]},
	{"name": "Side Shot", "moves": 27, "stars": 20300, "kinds": FOUR, "goals": {"comets": 0}, "closed": true, "exits": [Vector2i(2, 8), Vector2i(3, 8), Vector2i(4, 8), Vector2i(5, 8), Vector2i(6, 8)], "dispensers": {Vector2i(0, 0): ["row", 4], Vector2i(0, 2): ["row", 4], Vector2i(0, 4): ["row", 4], Vector2i(0, 6): ["row", 4], Vector2i(0, 8): ["row", 4], Vector2i(8, 1): ["row", 4], Vector2i(8, 3): ["row", 4], Vector2i(8, 5): ["row", 4], Vector2i(8, 7): ["row", 4]}, "beams": {Vector2i(0, 0): "row", Vector2i(8, 1): "row", Vector2i(0, 2): "row", Vector2i(8, 3): "row", Vector2i(0, 4): "row", Vector2i(8, 5): "row", Vector2i(0, 6): "row", Vector2i(8, 7): "row", Vector2i(0, 8): "row"}, "covers": [
		"000111000", "000121000", "000212000", "000121000", "000212000", "000121000", "000212000", "000121000", "000212000"], "layout": [
		"441ccc64 ", " 61www133", "633WWW61 ", " 64WWW331", "661WWW61 ", " 16WWW644", "316WWW43 ", " 31WWW134", "461WWW36 "]},
	{"name": "Rockfall", "moves": 29, "stars": 7200, "kinds": FOUR, "goals": {"comets": 0}, "closed": true, "exits": [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 4), Vector2i(5, 5), Vector2i(6, 6), Vector2i(7, 7), Vector2i(8, 8)], "portals": {Vector2i(0, 8): Vector2i(3, 0), Vector2i(1, 8): Vector2i(4, 0), Vector2i(2, 8): Vector2i(5, 0), Vector2i(3, 8): Vector2i(6, 0), Vector2i(4, 8): Vector2i(7, 0), Vector2i(5, 8): Vector2i(8, 0)}, "dispensers": {Vector2i(0, 3): ["column", 4], Vector2i(1, 4): ["column", 4], Vector2i(2, 5): ["column", 4], Vector2i(3, 6): ["column", 4], Vector2i(4, 7): ["column", 4], Vector2i(5, 8): ["column", 4]}, "covers": [
		"200200000", "020020000", "002002000", "000200200", "000020020", "000002002", "000000200", "000000020", "000000002"], "layout": [
		"c  oo3364", " c  oo164", "  c  oo36", "o  c  oo6", "oo  B  oo", "ooo  c  o", "oooo  c  ", "ooooo  c ", "161443  c"]},
	{"name": "Mine Shaft", "moves": 25, "stars": 11400, "kinds": FOUR, "goals": {"comets": 0}, "closed": true, "exits": [Vector2i(3, 1), Vector2i(0, 8), Vector2i(1, 8), Vector2i(2, 8), Vector2i(3, 8), Vector2i(4, 8), Vector2i(5, 8), Vector2i(6, 8)], "unfed": [1, 5], "dispensers": {Vector2i(3, 3): ["beam", 4]}, "beams": {Vector2i(0, 5): "column", Vector2i(6, 5): "column", Vector2i(2, 6): "column", Vector2i(4, 6): "column"}, "covers": [
		"0000000", "0000000", "0000000", "0000000", "1000001", "1100011", "0110110", "1010101", "0100010"], "layout": [
		"6 ccc 1", "14 w 66", "144 441", "o33c33o", "1o136o3", "41owo14", "wo4o4ow", "owowowo", "W1wow6W"]},
	{"name": "Switchback", "moves": 21, "stars": 17000, "kinds": FOUR, "goals": {"static": 0}, "hard": 2, "closed": true, "portals": {Vector2i(0, 0): Vector2i(0, 2), Vector2i(8, 0): Vector2i(8, 2), Vector2i(1, 1): Vector2i(1, 3), Vector2i(7, 1): Vector2i(7, 3), Vector2i(2, 2): Vector2i(2, 4), Vector2i(6, 2): Vector2i(6, 4), Vector2i(0, 4): Vector2i(0, 6), Vector2i(8, 4): Vector2i(8, 6), Vector2i(1, 5): Vector2i(1, 7), Vector2i(7, 5): Vector2i(7, 7), Vector2i(2, 6): Vector2i(2, 8), Vector2i(6, 6): Vector2i(6, 8)}, "dispensers": {4: ["column", 4], Vector2i(4, 4): ["row", 4], Vector2i(4, 8): ["row", 4]}, "covers": [
		"000000000", "000000000", "000222000", "000000000", "000000000", "000020000", "000000000", "000000000", "000000000"], "layout": [
		"616164316", " 4114616 ", "3 16441 6", "34 w w 44", "43wwZww16", " 6wZZZw4 ", "6 wwZww 3", "66 w w 46", "414431361"], "static": [
		"222222222", "022222220", "202222202", "220202022", "222222222", "022222220", "202222202", "220202022", "222222222"]},
	{"name": "Reservoir", "moves": 33, "stars": 16300, "kinds": FIVE, "goals": {"vortexes": 0, "barriers": 0}, "closed": true, "portals": {Vector2i(0, 4): Vector2i(5, 0), Vector2i(1, 4): Vector2i(6, 0), Vector2i(2, 4): Vector2i(7, 0), Vector2i(3, 4): Vector2i(8, 0)}, "dispensers": {0: ["column", 4], 1: ["column", 4], 2: ["column", 4], 3: ["column", 4]}, "beams": {Vector2i(7, 6): "row", Vector2i(6, 7): "row", Vector2i(5, 8): "row"}, "covers": [
		"000000000", "000000000", "000000000", "000000000", "000000000", "000000000", "110111100", "101011000", "110110000"], "layout": [
		"oooo 1640", "oooo 6460", "oooo 6103", "oooo 1064", "oooo 4463", "     1443", "WWWW0431o", "WW0WW03oo", "6WWWW4ooo"]},
	{"name": "Long Wall", "moves": 30, "stars": 9400, "kinds": FIVE, "goals": {"static": 0, "barriers": 0}, "closed": true, "dispensers": {2: ["row", 4], Vector2i(2, 5): ["row", 4]}, "beams": {Vector2i(2, 0): "row", Vector2i(2, 1): "row", Vector2i(7, 1): "row", Vector2i(2, 2): "row", Vector2i(2, 3): "row", Vector2i(2, 5): "row", Vector2i(2, 6): "row", Vector2i(7, 6): "row", Vector2i(2, 7): "row", Vector2i(2, 8): "row"}, "covers": [
		"001000000", "001000000", "001000000", "001000000", "000000000", "001000000", "001000000", "001000000", "001000000"], "layout": [
		"0 0Www434", "4 0Www603", "1 1Www3A1", "1 6Www134", "   Www416", "0 0Www464", "4 3Www303", "3 4Www643", "1 1Www164"], "static": [
		"202000111", "202000111", "202000111", "202000111", "000000111", "202000111", "202000111", "202000111", "202000111"]},
	{"name": "Avalanche", "moves": 25, "stars": 19000, "kinds": FOUR, "goals": {"barriers": 0}, "closed": true, "dispensers": {1: ["prism", 4], 7: ["prism", 4], Vector2i(3, 4): ["prism", 4], Vector2i(5, 4): ["prism", 4], Vector2i(1, 8): ["prism", 4], Vector2i(7, 8): ["prism", 4]}, "layout": [
		"ww33611ww", "w 14464 w", "ww61334ww", "www w www", "wwwwwwwww", "www w www", "WWWWWWWWW", "W WWWWW W", "WWWWWWWWW"]},
	{"name": "Event Horizon", "moves": 28, "stars": 15500, "kinds": FOUR, "goals": {"static": 0}, "closed": true, "dispensers": {4: ["row", 4], Vector2i(4, 4): ["row", 4], Vector2i(1, 1): ["beam", 4], Vector2i(7, 1): ["beam", 4], Vector2i(1, 3): ["beam", 4], Vector2i(7, 3): ["beam", 4], Vector2i(1, 5): ["beam", 4], Vector2i(7, 5): ["beam", 4], Vector2i(4, 7): ["dart", 4]}, "beams": {Vector2i(4, 0): "row"}, "covers": [
		"100000001", "010000010", "100000001", "010000010", "100000001", "010000010", "100000001", "010000010", "010000010"], "layout": [
		"o 34414 o", " o14143o ", "o W134W o", " o44 61o ", "o 66466 o", " oW643Wo ", "o 14 41 o", " o34116o ", " oWWWWWo "], "static": [
		"102222201", "012222210", "102222201", "012202210", "102222201", "012222210", "102202201", "022222220", "022222220"]},
	{"name": "Deep Shaft", "moves": 18, "stars": 42000, "kinds": FOUR, "goals": {"comets": 0}, "hard": 2, "closed": true, "exits": [Vector2i(0, 8), Vector2i(1, 8), Vector2i(2, 8), Vector2i(3, 8), Vector2i(4, 8), Vector2i(5, 8), Vector2i(6, 8), Vector2i(7, 8), Vector2i(8, 8)], "portals": {Vector2i(0, 2): Vector2i(0, 4), Vector2i(8, 2): Vector2i(8, 4)}, "dispensers": {4: ["beam", 4], Vector2i(0, 4): ["beam", 4], Vector2i(8, 4): ["beam", 4]}, "covers": [
		"000000001", "000000010", "001000100", "000101000", "000010000", "000202000", "002000200", "020000020", "200000002"], "layout": [
		"c334P466c", "6c14133c3", "11c341c14", " 61c1c13 ", "6431c4461", "ooococooo", "oocooocoo", "ocoooooco", "coooooooc"]},
	{"name": "Foundation", "moves": 27, "stars": 6200, "kinds": 5, "goals": {"blocks": 0, "square": 20}, "layout": [
		"........", "........", "........", "........", "........", "bb....bb", "bb....bb", "bbbbbbbb"]},
	{"name": "Whirlpool", "moves": 26, "stars": 3700, "kinds": FOUR, "goals": {"static": 0}, "closed": true, "dispensers": {Vector2i(3, 4): ["vortex", 6], Vector2i(5, 4): ["vortex", 6], Vector2i(2, 5): ["vortex", 6], Vector2i(6, 5): ["vortex", 6], Vector2i(4, 6): ["vortex", 6]}, "layout": [
		"  13143  ", " 3114113 ", "344   343", "433   .34", "   1 1   ", "  11 13  ", " 1141313 ", " 3414133 "], "static": [
		"222222222", "222222222", "122222221", "122222221", "222222222", "222222222", "222222222", "222222222"]},
	{"name": "Storm Cellar", "moves": 30, "stars": 6700, "kinds": FOUR, "goals": {"comets": 3}, "closed": true, "exits": true, "dispensers": {1: ["vortex", 6], 2: ["vortex", 6], 3: ["vortex", 6], 5: ["vortex", 6], 6: ["vortex", 6], 7: ["vortex", 6], 4: ["comet", 4]}, "layout": [
		"   146   ", "  o3.4o  ", " o11643o ", " o.4461o ", " oo166oo ", "   ooo   ", "  ooooo  ", " ooooooo ", "ooooooooo"]},
	{"name": "Dense Static", "moves": 24, "stars": 4700, "kinds": 5, "goals": {"static": 0}, "layout": [
		"........", "...SS...", "...SS...", ".SS..SS.", ".SS..SS.", "...SS...", "...SS...", "........"]},
	{"name": "Blue Rush", "moves": 25, "stars": 3000, "kinds": 6, "goals": {"pentagon": 26}},
	{"name": "Seventh Side", "moves": 25, "stars": 2400, "kinds": 7, "goals": {"septagon": 18}},
	{"name": "Checkerboard", "moves": 24, "stars": 6000, "kinds": 5, "goals": {"static": 0, "circle": 25}, "layout": [
		"s.s.s.s.", ".s.s.s.s", "s.s.s.s.", ".s.s.s.s", "s.s.s.s.", ".s.s.s.s", "s.s.s.s.", ".s.s.s.s"]},
	{"name": "Four Winds", "moves": 20, "stars": 2900, "kinds": 6, "goals": {"lens": 15, "square": 15, "pentagon": 15, "hexagon": 15}},
	{"name": "Pillars", "moves": 30, "stars": 3500, "kinds": 6, "goals": {"blocks": 0}, "layout": [
		"........", "b......b", "b......b", "b..bb..b", "b..bb..b", "b......b", "b......b", "........"]},
	{"name": "Clean Sweep", "moves": 25, "stars": 5000, "kinds": 5, "goals": {"static": 0, "blocks": 0}, "layout": [
		"ssssssss", "ssssssss", "........", "........", "..bbbb..", "........", "........", "bb....bb"]},
	{"name": "Heat Haze", "moves": 32, "stars": 2800, "kinds": 7, "goals": {"circle": 18, "lens": 18, "triangle": 18}},
	{"name": "Lighthouse", "moves": 28, "stars": 3300, "kinds": 6, "goals": {"static": 0}, "layout": [
		"........", ".ssssss.", ".s....s.", ".s.SS.s.", ".s.SS.s.", ".s....s.", ".ssssss.", "........"]},
	{"name": "Studs", "moves": 29, "stars": 3500, "kinds": 6, "goals": {"triangle": 20, "hexagon": 20, "blocks": 0}, "layout": [
		"........", "........", "........", "b.b..b.b", "........", "........", "b.b..b.b", "........"]},
	{"name": "Double Locked", "moves": 29, "stars": 4100, "kinds": 6, "goals": {"blocks": 0, "square": 20}, "layout": [
		"........", "........", "........", "bbbbbbbb", "........", "........", "bbbbbbbb", "........"]},
	{"name": "Halo", "moves": 46, "stars": 4500, "kinds": 7, "goals": {"septagon": 16, "static": 0}, "layout": [
		"..ssss..", ".s....s.", "s......s", "s......s", "s......s", "s......s", ".s....s.", "..ssss.."]},
	{"name": "Undergrowth", "moves": 43, "stars": 6300, "kinds": 6, "goals": {"static": 0, "blocks": 0}, "layout": [
		"........", ".SS..SS.", ".SS..SS.", "........", "...bb...", "s..bb..s", "ss....ss", "ssssssss"]},
	{"name": "Full Spectrum", "moves": 29, "stars": 2500, "kinds": 7, "goals": {"circle": 12, "triangle": 12, "pentagon": 12, "septagon": 12, "static": 0}, "layout": [
		"........", "..ssss..", "..sSSs..", "..sSSs..", "..ssss..", "........", "........", "........"]},
]


## Stars for finishing a level with this score: 1 to 3.
static func stars(level: Dictionary, score: int) -> int:
	var share := float(score) / star_score(level)
	return 3 if share >= 1.0 else 2 if share >= 2.0 / 3.0 else 1


## The score that fills the star bar.
static func star_score(level: Dictionary) -> int:
	return level.get("stars", level["moves"] * GameSettings.POLYGLOW_STAR_POINTS)


## The stars won on each level so far (0 for not finished).
static func saved_stars() -> Array:
	var saved: Array = Prefs.get_value(GameSettings.POLYGLOW_STARS_KEY, [])
	var result := []
	for i in LEVELS.size():
		result.append(int(saved[i]) if i < saved.size() else 0)
	return result


## Keeps the best result for a level (0 is the first).
static func save_stars(index: int, count: int) -> void:
	var all := saved_stars()
	if count > all[index]:
		all[index] = count
		Prefs.set_value(GameSettings.POLYGLOW_STARS_KEY, all)


## How many levels can be played: each one opens when the one before is done.
static func unlocked() -> int:
	var all := saved_stars()
	var open := 1
	while open < LEVELS.size() and all[open - 1] > 0:
		open += 1
	return open


# --- Lumens and boosters ---

static func lumens() -> int:
	return Prefs.get_value(GameSettings.POLYGLOW_LUMENS_KEY, 0)


static func earn(count: int) -> void:
	if count > 0:
		Prefs.set_value(GameSettings.POLYGLOW_LUMENS_KEY, lumens() + count)


## Pays, if there are enough. False if not.
static func spend(price: int) -> bool:
	if lumens() < price:
		return false
	Prefs.set_value(GameSettings.POLYGLOW_LUMENS_KEY, lumens() - price)
	return true


## The welcome gift: true the first time only.
static func take_gift() -> bool:
	if Prefs.get_value(GameSettings.POLYGLOW_LUMENS_KEY, -1) >= 0:
		return false
	Prefs.set_value(GameSettings.POLYGLOW_LUMENS_KEY, GameSettings.POLYGLOW_LUMEN_GIFT)
	return true


## How many of a booster there are ("zap", "nudge" or "paint"), or -1 before
## the level that brings it in.
static func boosters(what: String) -> int:
	return Prefs.get_value(GameSettings.POLYGLOW_BOOSTERS[what]["key"], -1)


static func add_boosters(what: String, count: int) -> void:
	Prefs.set_value(GameSettings.POLYGLOW_BOOSTERS[what]["key"], maxi(0, boosters(what)) + count)


## Gives an event's prize: {"lumens": 25, "zap": 1, "pins": 6 (a pack of six)}.
## A booster that hasn't come in yet is paid in Lumens instead. Returns what
## was given, in the same form.
static func give(prize: Dictionary) -> Dictionary:
	var given := as_given(prize)
	for what: String in given:
		if what == "lumens":
			earn(given[what])
		elif what == "pins":
			PolyglowPins.add_pack(given[what])
		else:
			add_boosters(what, given[what])
	return given


## What a prize comes to for this player, without giving it.
static func as_given(prize: Dictionary) -> Dictionary:
	var given := {}
	for what: String in prize:
		if what in GameSettings.POLYGLOW_BOOSTERS and boosters(what) < 0:
			given["lumens"] = given.get("lumens", 0) + prize[what] * GameSettings.POLYGLOW_BOOSTERS[what]["price"]
		else:
			given[what] = given.get(what, 0) + prize[what]
	return given


## "25 Lumens, 1 Zap and a pack of 6 pins"
static func prize_words(given: Dictionary) -> String:
	var words := []
	for what: String in ["lumens", "zap", "nudge", "paint", "pins"]:
		var count: int = given.get(what, 0)
		if count == 0:
			continue
		var one: String = {"lumens": "Lumen", "zap": "Zap", "nudge": "Nudge", "paint": "Brush"}.get(what, "")
		if what == "pins":
			words.append("a pack of %d pins" % count)
		else:
			words.append("%d %s" % [count, one if count == 1 else one + ("es" if one == "Brush" else "s")])
	if words.size() < 2:
		return "".join(words)
	return "%s and %s" % [", ".join(words.slice(0, -1)), words[-1]]


# --- Endless ---

## The board Endless starts on: no goals, just a charge to keep filling.
static func endless() -> Dictionary:
	return {"name": "Endless", "moves": GameSettings.POLYGLOW_ENDLESS_MOVES, "kinds": GameSettings.polyglow_endless_kinds(1), "goals": {}, "endless": true}


static func best_endless() -> Dictionary:
	return Prefs.get_value(GameSettings.POLYGLOW_ENDLESS_KEY, {"score": 0, "stage": 1})


## Keeps the best Endless score and stage. True if the score is a new best.
static func save_endless(score: int, stage: int) -> bool:
	var best := best_endless()
	var better: bool = score > best["score"]
	Prefs.set_value(GameSettings.POLYGLOW_ENDLESS_KEY, {"score": maxi(score, best["score"]), "stage": maxi(stage, best["stage"])})
	return better


# --- The Daily challenge ---

## Today by the computer's own clock, like "2026-12-30".
static func today() -> String:
	return Time.get_date_string_from_system()


## The puzzle for a date. The date is the seed, so a day always has the same
## goals, the same board and the same shapes falling in.
static func daily(date: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("polyglow " + date)
	var kinds := rng.randi_range(5, 7)
	var goals := {}
	var layout := []
	# Half the days have static to clear, half have blocks, some both or neither.
	var static_chance := 0.35 if rng.randf() < 0.5 else 0.0
	var block_chance := 0.3 if rng.randf() < 0.5 else 0.0
	var rows := []
	for y in 8:
		rows.append(".".repeat(8))
	# One quarter is made up and mirrored, so every board looks designed.
	for y in 4:
		for x in 4:
			var mark := "."
			if y >= 2 and rng.randf() < block_chance:
				mark = "b"
			elif rng.randf() < static_chance:
				mark = "S" if rng.randf() < 0.15 else "s"
			for spot: Vector2i in [Vector2i(x, y), Vector2i(7 - x, y), Vector2i(x, 7 - y), Vector2i(7 - x, 7 - y)]:
				rows[spot.y][spot.x] = mark
	layout.assign(rows)
	var all := "".join(rows)
	var layers := all.count("s") + 2 * all.count("S")
	var blocks := all.count("b")
	if layers > 0:
		goals["static"] = 0
	if blocks > 0:
		goals["blocks"] = 0
	# One shape to gather beside those, or three on a plain board.
	var shapes := range(kinds)
	var gather := 0
	for i in (1 if goals.size() > 0 else 3):
		var pick: int = shapes.pop_at(rng.randi() % shapes.size())
		var wanted := rng.randi_range(14, 22)
		goals[PolyglowRules.KINDS[pick]] = wanted
		gather += wanted
	var moves := GameSettings.polyglow_daily_moves(kinds, layers, blocks, gather)
	return {"name": "Daily challenge", "moves": moves, "kinds": kinds, "goals": goals, "layout": layout, "seed": rng.seed}


## How the player has done: "last" (the last date finished), "streak" (days
## in a row up to then), "score" and "stars" (the best on that date).
static func daily_record() -> Dictionary:
	return Prefs.get_value(GameSettings.POLYGLOW_DAILY_KEY, {"last": "", "streak": 0, "score": 0, "stars": 0})


static func daily_done(date: String) -> bool:
	return daily_record()["last"] == date


## Days in a row, counting up to `date`. A missed day starts again at 0;
## today not being done yet doesn't.
static func streak(date: String) -> int:
	var record := daily_record()
	return record["streak"] if record["last"] in [date, _day_before(date)] else 0


static func save_daily(date: String, score: int, stars_won: int) -> void:
	var record := daily_record()
	if record["last"] == date:
		record = {"last": date, "streak": record["streak"], "score": maxi(score, record["score"]), "stars": maxi(stars_won, record["stars"])}
	else:
		record = {"last": date, "streak": streak(date) + 1, "score": score, "stars": stars_won}
	Prefs.set_value(GameSettings.POLYGLOW_DAILY_KEY, record)


static func _day_before(date: String) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(date) - 86400)
