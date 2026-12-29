class_name TowerRelicList
extends RefCounted
## Every relic in The Tower. The numbers, bonuses and the order of events are
## from the wiki pages Ciaran sent; the names are our own. How relics work is in
## tower_relics.gd, and what each bonus is called in GameSettings.TOWER_RELIC_STATS.
##
## To add an event, put it at the end of EVENTS. Never change a relic's number:
## saves use it, and its picture is drawn from it.

## For claiming wave 4,500 on tier 1, 2, 3...: number, name, bonus, amount.
const MILESTONES := [
	[1, "First Ember", "coins", 2],
	[2, "Second Wick", "lab_speed", 1.5],
	[3, "Third Tooth", "crit_factor", 2],
	[4, "Fourth Hammer", "damage", 2],
	[5, "Fifth Acorn", "health", 2],
	[6, "Sixth Brick", "defence_flat", 5],
	[7, "Seventh Purse", "coins", 5],
	[8, "Eighth Arrow", "damage_metre", 5],
	[9, "Ninth Heart", "health", 5],
	[10, "Tenth Lens", "damage_metre", 5],
	[11, "Rampart Seal", "defence_flat", 10],
	[12, "Scholar's Seal", "lab_speed", 10],
	[13, "Merchant's Seal", "coins", 10],
	[14, "Smith's Seal", "damage", 10],
	[15, "Duellist's Seal", "crit_factor", 10],
	[16, "Healer's Seal", "health", 10],
	[17, "Lookout's Seal", "damage_metre", 10],
	[18, "Astronomer's Seal", "lab_speed", 10],
	[19, "Giant's Seal", "damage", 10],
	[20, "Stormcaller's Seal", "ultimate", 8],
	[21, "Night Owl's Seal", "lab_speed", 10],
	[22, "Ancient Oak Seal", "health", 10],
	[23, "Dragon Hoard Seal", "coins", 10],
	[24, "Crown of the Keep", "damage", 10],
]

## One event after another, two weeks each. Those with the same name are the
## same event coming back. Each relic: number, name, bonus, amount, and the
## medals to earn in the event, or, if below 0, its price in medals.
const EVENTS := [
	["Falling Numbers", [
		[40, "Bent Fork", "defence_flat", 2, 350],
		[41, "Bitter Tablet", "health", 5, 700],
	]],
	["Wolf Moon", [
		[42, "Feather Hoop", "coins", 2, 350],
		[43, "Grey Watcher", "crit_factor", 5, 700],
	]],
	["Bad Bug", [
		[44, "Spindly Germ", "damage", 2, 350],
		[45, "Spark in the Head", "health", 5, 700],
	]],
	["Loose Lightning", [
		[46, "Humming Jar", "defence_flat", 2, 350],
		[47, "Violet Whip", "lab_speed", 4, 700],
	]],
	["The Hive", [
		[48, "Golden Drip", "damage", 2, 350],
		[49, "Tiny Lance", "crit_factor", 5, 700],
	]],
	["Northern Lights", [
		[50, "Green Ribbon", "health", 2, 350],
		[51, "Bottled Sky", "defence_flat", 5, 700],
	]],
	["Little Green Guests", [
		[52, "Big-Eyed Mask", "coins", 2, 350],
		[53, "Borrowed Engine", "damage_metre", 5, 700],
	]],
	["Desert Clocks", [
		[54, "Sandy Almanac", "lab_speed", 1.5, 350],
		[55, "Moon Dial", "damage", 5, 700],
	]],
	["Fright Night", [
		[56, "Attic Flapper", "crit_factor", 2, 350],
		[57, "Grinning Bone", "health", 5, 700],
	]],
	["Petal Fall", [
		[58, "Twin Cherries", "defence_flat", 2, 350],
		[59, "Pink Lamp", "coins", 5, 700],
	]],
	["Leaf Drop", [
		[60, "Spiced Mug", "damage_metre", 2, 350],
		[61, "Prize Gourd", "lab_speed", 4, 700],
	]],
	["Coin-Op", [
		[62, "Sticky Joystick", "damage", 2, 350],
		[63, "Worn Gamepad", "crit_factor", 5, 700],
	]],
	["Midnight Bells", [
		[64, "Whistling Rocket", "health", 2, 350],
		[65, "Clinking Glasses", "defence_flat", 5, 700],
	]],
	["Neon Sunset", [
		[66, "Pixel Palm", "lab_speed", 2, 350],
		[67, "Blocky Heart", "health", 5, 700],
	]],
	["Tangled Dark", [
		[68, "Lidless Eye", "damage_metre", 2, 350],
		[69, "Crooked Grin", "damage", 5, 700],
	]],
	["Far Below", [
		[70, "Brass Periscope", "crit_factor", 2, 350],
		[71, "Long Arms", "defence_flat", 5, 700],
	]],
	["Past Light", [
		[72, "Ring Door", "coins", 2, 350],
		[73, "Silver Dart", "lab_speed", 4, 700],
	]],
	["Night Tide", [
		[74, "Stubborn Limpet", "health", 2, 350],
		[75, "Black Breaker", "crit_factor", 5, 700],
	]],
	["Saucer Season", [
		[76, "Cold Pepperoni", "damage", 2, 350],
		[77, "All-Seeing Pin", "defence_flat", 5, 700],
	]],
	["Split Light", [
		[78, "Little Prism", "coins", 2, 350],
		[79, "Rainbow Splinter", "damage_metre", 5, 700],
	]],
	["Evening Catch", [
		[80, "Barbed Hook", "damage_metre", 2, 350],
		[81, "One That Didn't Get Away", "defence_flat", 5, 700],
	]],
	["Eight Legs", [
		[82, "Dusty Corner", "health", 2, 350],
		[83, "Unlucky Fly", "defence_flat", 5, 700],
	]],
	["Storm Front", [
		[84, "Stray Umbrella", "coins", 2, 350],
		[85, "Airborne Shed", "damage", 5, 700],
	]],
	["Falling Numbers", [
		[86, "Mirror Shades", "crit_factor", 2, 350],
		[87, "Green Cascade", "damage", 5, 700],
	]],
	["Wet Weekend", [
		[88, "Yellow Mac", "health", 2, 350],
		[89, "Grumbling Cloud", "crit_factor", 5, 700],
	]],
	["Bad Bug", [
		[90, "Foaming Badge", "lab_speed", 2, 350],
		[91, "Red Alert", "defence_flat", 5, 700],
	]],
	["Long Way Out", [
		[92, "Dirty Snowball", "damage", 2, 350],
		[93, "Dusty Halo", "crit_factor", 5, 700],
	]],
	["Tower TV", [
		[94, "Lost Remote", "damage_metre", 2, 350],
		[95, "Humming Tube", "coins", 5, 700],
	]],
	["Desert Clocks", [
		[96, "Jackal Mask", "coins", 2, 350],
		[97, "Riddle Keeper", "damage", 5, 700],
	]],
	["Hot Mountain", [
		[98, "Slow Fire", "health", 2, 350],
		[99, "Grey Plume", "defence_flat", 5, 700],
	]],
	["Taken Cows", [
		[100, "Bright White Room", "health", 2, 350],
		[101, "Flattened Wheat", "crit_factor", 5, 700],
	]],
	["Leaf Drop", [
		[102, "Squirrel's Savings", "damage_metre", 2, 350],
		[103, "Itchy Scarf", "defence_flat", 5, 700],
	]],
	["Fright Night", [
		[104, "Bubbling Pot", "lab_speed", 2, 350],
		[105, "Pointed Hat", "damage", 5, 700],
	]],
	["Whiteout", [
		[106, "Gutter Fang", "damage", 2, 350],
		[107, "Frosted Bell", "health", 5, 700],
	]],
	["Petal Fall", [
		[108, "Orange Swimmer", "lab_speed", 2, 350],
		[109, "Pocket Pine", "coins", 5, 700],
		[110, "Whisked Tea", "health", 2, -200],
		[111, "Folded Silk", "coins", 5, -500],
	]],
	["Cats at Night", [
		[112, "Lucky Paw", "crit_chance", 1, 350],
		[113, "Warm Lap Cat", "attack_speed", 2, 700],
	]],
	["Midnight Bells", [
		[114, "Paper Shower", "free_attack", 1, 350],
		[115, "Feathered Mask", "ultimate", 5, 700],
	]],
	["Wolf Moon", [
		[116, "Star on the Ridge", "lab_speed", 2, 350],
		[117, "Sure-Footed Goat", "health", 5, 700],
	]],
	["What Goes Up", [
		[118, "Sore Head Apple", "free_defence", 1, 350],
		[119, "Triple Orbit", "super_chance", 2, 700],
	]],
	["Coin-Op", [
		[120, "Padded Glove", "damage", 2, 350],
		[121, "Last Token", "bot_range", 2, 700],
	]],
	["Far Below", [
		[122, "Reef Tiara", "regen", 2, 350],
		[123, "Lantern Fish", "thorns", 2, 700],
	]],
	["Wrong Clock", [
		[124, "Torn Minute", "cash_bonus", 2, 350],
		[125, "Sand Timer", "coins", 2, 550],
		[126, "Melted Clock", "orb_speed", 5, 700],
		[127, "Needle That Points to Noon", "attack_speed", 2, 1100],
	]],
	["Tangled Dark", [
		[130, "Cracked Mirror", "wall_rebuild", -2, 350],
		[131, "Muttering Thread", "free_defence", 1, 550],
		[132, "Finger Shadow", "super_factor", 5, 700],
		[133, "Backwards Candle", "super_chance", 2, 1100],
	]],
	["Past Light", [
		[134, "Ticking Star", "recovery", 2, 350],
		[135, "Folding Engine", "bot_range", 1, 550],
		[136, "Broken Speedo", "skip_attack", 2, 700],
		[137, "Sword of Lamps", "damage", 5, 1100],
	]],
	["Egg Hunt", [
		[138, "Bursting Bud", "cash_bonus", 2, 350],
		[139, "Vanishing Hare", "coins", 2, 550],
		[140, "Sugar Heart", "damage", 5, 700],
		[141, "Painted Egg", "free_attack", 2, 1100],
	]],
	["Round Numbers", [
		[144, "Endless Tape Measure", "free_utility", 1, 350],
		[145, "Wax Circle", "lab_speed", 2, 550],
		[146, "Loop the Loop", "orb_speed", 5, 700],
		[147, "Crowd Reader", "super_chance", 2, 1100],
	]],
	["Saucer Season", [
		[148, "Cone of Light", "knockback_force", 2, 350],
		[149, "Odd Beeping", "crit_factor", 2, 550],
		[150, "Speckled Pod", "skip_health", 2, 700],
		[151, "Black Slab", "ultimate", 5, 1100],
	]],
	["The Hive", [
		[152, "Sealed Pot", "attack_speed", 1, 350],
		[153, "Comb Slice", "health", 2, 550],
		[154, "Order of the Bee", "knockback_force", 5, 700],
		[155, "Her Majesty", "coins", 5, 1100],
	]],
	["Quiet Pond", [
		[156, "Bossy Duck", "ultimate", 2, 350],
		[157, "Tall Reeds", "free_defence", 1, 550],
		[158, "Ripple Breeze", "damage_metre", 5, 700],
		[159, "Floating Pads", "recovery", 5, 1100],
	]],
	["Loose Lightning", [
		[162, "Touch Globe", "bot_range", 1, 350],
		[163, "Violet Drain", "damage", 2, 550],
		[164, "Stubborn Battery", "crit_chance", 2, 700],
		[165, "Glass Furnace", "health", 5, 1100],
	]],
	["Neon Sunset", [
		[166, "Square Disk", "free_utility", 1, 350],
		[167, "Puzzle Cube", "crit_factor", 2, 550],
		[168, "Instant Camera", "regen", 5, 700],
		[169, "City After Rain", "cash_bonus", 5, 1100],
	]],
	["Under Canvas", [
		[170, "Painted Trail Mark", "damage", 2, 350],
		[171, "Storm Lamp", "crit_chance", 1, 550],
		[172, "Worn Boots", "health", 5, 700],
		[173, "Angry Bear", "orb_speed", 5, 1100],
	]],
	["Evening Catch", [
		[174, "Tackle Tin", "defence_flat", 2, 350],
		[175, "Little Red Boat", "attack_speed", 1, 550],
		[176, "Bent Rod", "thorns", 2, 700],
		[177, "Silver Run", "coins", 5, 1100],
	]],
	["Falling Numbers", [
		[180, "Practice Room", "orb_speed", 2, 350],
		[181, "Second Sight", "free_defence", 1, 550],
		[182, "Dark Suit", "damage_metre", 5, 700],
		[183, "Painted Sky", "ultimate", 5, 1100],
	]],
	["Something Stirs", [
		[184, "Drowned Steps", "free_attack", 1, 350],
		[185, "Whispered Name", "crit_factor", 2, 550],
		[186, "Open Void", "regen", 5, 700],
		[187, "Thousand Eyes", "cash_bonus", 5, 1100],
	]],
	["Tower TV", [
		[188, "Ticker Tape", "bot_range", 1, 350],
		[189, "Spinning Globe", "damage", 2, 550],
		[190, "Grey Snow", "crit_chance", 2, 700],
		[191, "Rabbit Ears", "health", 5, 1100],
	]],
	["Leaf Drop", [
		[192, "Late Breakfast", "knockback_force", 2, 350],
		[193, "Crunchy Pile", "free_attack", 1, 550],
		[194, "Lantern Toadstools", "thorns", 2, 700],
		[195, "Woolly Jumper", "lab_speed", 4, 1100],
	]],
	["Chrome City", [
		[198, "Second-Hand Goggles", "thorns", 1, 350],
		[199, "Talking Billboard", "lab_speed", 2, 550],
		[200, "Humming Blade", "recovery", 5, 700],
		[201, "Spare Arm", "crit_chance", 2, 1100],
	]],
	["Eight Legs", [
		[202, "Full Larder", "cash_bonus", 2, 350],
		[203, "Eight Eyes", "orb_speed", 2, 550],
		[204, "Green Fang", "ultimate", 5, 700],
		[205, "Silk Wood", "crit_factor", 5, 1100],
	]],
	["Coin-Op", [
		[206, "Silver Ball", "defence_flat", 2, 350],
		[207, "Endless Level", "regen", 2, 550],
		[208, "Player Two", "damage", 5, 700],
		[209, "Marching Rows", "coins", 5, 1100],
	]],
	["Glitter Cave", [
		[210, "Dented Hard Hat", "health", 2, 350],
		[211, "Pick and Shovel", "defence", 1, 550],
		[212, "Sack of Sparkle", "knockback_force", 5, 700],
		[213, "Runaway Cart", "bot_range", 2, 1100],
	]],
	["Whiteout", [
		[216, "Shaken Globe", "recovery", 2, 350],
		[218, "Odd Mittens", "thorns", 1, 550],
		[217, "One of a Kind", "damage_metre", 5, 700],
		[219, "Holly Ring", "damage", 5, 1100],
	]],
	["Midnight Bells", [
		[220, "Loud Popper", "free_attack", 1, 350],
		[222, "Flat Fizz", "attack_speed", 1, 550],
		[221, "Big Finale", "free_utility", 2, 700],
		[223, "Unopened Box", "lab_speed", 4, 1100],
	]],
	["Fairground", [
		[224, "Lost Balloon", "defence_flat", 2, 350],
		[226, "Candy Cloud", "cash_bonus", 2, 550],
		[225, "Giant Teddy", "thorns", 2, 700],
		[227, "Painted Horse", "coins", 5, 1100],
	]],
	["Northern Lights", [
		[228, "Sky Drapes", "free_defence", 1, 350],
		[230, "Sun Hiccup", "crit_chance", 1, 550],
		[229, "Frozen Peaks", "defence", 2, 700],
		[231, "Crater Ring", "orb_speed", 5, 1100],
	]],
	["Little Green Guests", [
		[234, "Surprise Visit", "regen", 2, 350],
		[236, "Glowing Beaker", "bot_range", 1, 550],
		[235, "Field Doodle", "knockback_force", 5, 700],
		[237, "Itchy Chip", "ultimate", 5, 1100],
	]],
	["Sweethearts", [
		[238, "Dozen Roses", "health", 2, 350],
		[240, "Folded Note", "damage_metre", 2, 550],
		[239, "Ribbon Box", "knockback_force", 5, 700],
		[241, "Struck Heart", "ultimate", 5, 1100],
	]],
	["Night Tide", [
		[242, "Patient Lamp", "recovery", 2, 350],
		[244, "Midnight Fin", "cash_bonus", 2, 550],
		[243, "Sail by Starlight", "health", 5, 700],
		[245, "Silver Path", "crit_factor", 5, 1100],
	]],
	["Petal Fall", [
		[246, "String of Lamps", "knockback_force", 2, 350],
		[247, "Steaming Bowl", "free_utility", 1, 550],
		[248, "Mossy Shrine", "thorns", 2, 700],
		[249, "Red Gate", "orb_speed", 5, 1100],
	]],
	["Bad Signal", [
		[252, "Loose Firewall", "regen", 2, 350],
		[253, "Specimen Nine", "damage", 2, 550],
		[254, "Blue Screen", "free_defence", 2, 700],
		[255, "Shaky Ground", "damage_metre", 5, 1100],
	]],
	["Wrong Clock", [
		[256, "Bone Calendar", "defence_flat", 2, 350],
		[257, "Bent Corridor", "attack_speed", 1, 550],
		[258, "Town Clock", "cash_bonus", 5, 700],
		[259, "Yesterday's Ticket", "crit_chance", 2, 1100],
	]],
	["Storm Front", [
		[260, "Flying Fence", "defence", 1, 350],
		[261, "Greedy Funnel", "damage_metre", 2, 550],
		[262, "Split Oak", "regen", 5, 700],
		[263, "Red Spot", "lab_speed", 4, 1100],
	]],
	["Bright Ideas", [
		[264, "Tiny Leap", "knockback_force", 2, 350],
		[265, "Knotted Web", "coins", 2, 550],
		[266, "Thinking Cap", "free_utility", 2, 700],
		[267, "Puppet Strings", "ultimate", 5, 1100],
	]],
	["Bad Bug", [
		[268, "Runny Nose", "health", 2, 350],
		[269, "Brave Plaster", "crit_chance", 1, 550],
		[270, "Soap Bar", "free_defence", 2, 700],
		[271, "Pin Map", "crit_factor", 5, 1100],
	]],
	["Hot Mountain", [
		[274, "Orange River", "cash_bonus", 2, 350],
		[275, "Black Glass", "attack_speed", 1, 550],
		[276, "Brand New Beach", "free_attack", 2, 700],
		[277, "Rumbling Below", "damage", 5, 1100],
	]],
	["Falling Rocks", [
		[280, "Busy Digger", "free_attack", 1, 350],
		[281, "Odd Gold Lump", "crit_factor", 2, 550],
		[282, "Big Hole", "damage_metre", 5, 700],
		[283, "Crowded Orbit", "regen", 5, 1100],
	]],
	["Split Light", [
		[284, "Many-Coloured Star", "recovery", 2, 350],
		[285, "Seven Stripes", "thorns", 1, 550],
		[286, "Sky Bridge", "knockback_force", 5, 700],
		[287, "Dancing Glints", "attack_speed", 2, 1100],
	]],
	["Long Way Out", [
		[290, "Unlabelled Dot", "free_utility", 1, 350],
		[291, "Twin Suns", "orb_speed", 2, 550],
		[292, "Star Nursery", "free_defence", 2, 700],
		[293, "Runaway World", "crit_chance", 2, 1100],
	]],
	["Big Lizards", [
		[294, "Muddy Print", "health", 2, 350],
		[295, "Curled Shell", "free_attack", 1, 550],
		[296, "Tall Ferns", "damage", 5, 700],
		[297, "King's Jaw", "lab_speed", 4, 1100],
	]],
	["Desert Clocks", [
		[298, "Cave Handprint", "cash_bonus", 2, 350],
		[299, "Bird and Eye Tablet", "attack_speed", 1, 550],
		[300, "Lost Scroll", "crit_chance", 2, 700],
		[301, "Biggest Triangle", "ultimate", 5, 1100],
	]],
	["Cats at Night", [
		[302, "Glowing Wool", "defence_flat", 2, 350],
		[303, "Book of Naps", "regen", 2, 550],
		[304, "Moon Milk", "crit_factor", 5, 700],
		[305, "Starry Leftovers", "coins", 5, 1100],
	]],
	["Cogs and Steam", [
		[308, "Clockwork Quill", "free_defence", 1, 350],
		[309, "Many-Lensed Specs", "health", 2, 550],
		[310, "Ticking Heart", "damage_metre", 5, 700],
		[311, "Copper Airship", "crit_factor", 5, 1100],
	]],
	["Tangled Dark", [
		[312, "Leaning Trees", "recovery", 2, 350],
		[313, "Pale Threads", "thorns", 1, 550],
		[314, "Winding Ghosts", "free_attack", 2, 700],
		[315, "Chalk Circle", "damage", 5, 1100],
	]],
	["Taken Cows", [
		[316, "Strange Spanner", "regen", 2, 350],
		[317, "Two-Headed Calf", "defence", 1, 550],
		[318, "Empty Field", "cash_bonus", 5, 700],
		[319, "First Handshake", "bot_range", 2, 1100],
	]],
	["Pattern Within", [
		[320, "Six-Sided Bloom", "cash_bonus", 2, 350],
		[321, "Small Copy", "ultimate", 2, 550],
		[322, "Linked Combs", "damage_metre", 5, 700],
		[323, "Smallest Copy", "orb_speed", 5, 1100],
	]],
	["Wet Weekend", [
		[326, "Full Bucket", "free_attack", 1, 350],
		[327, "Turning Vane", "knockback_force", 2, 550],
		[328, "Sudden Bang", "thorns", 2, 700],
		[329, "Knotted Charm", "attack_speed", 2, 1100],
	]],
	["Wolf Moon", [
		[330, "Snow Track", "defence_flat", 2, 350],
		[331, "Tooth on a String", "free_defence", 1, 550],
		[332, "Pines at Twelve", "free_utility", 2, 700],
		[333, "Restless Fur", "crit_chance", 2, 1100],
	]],
	["Winter Workshop", [
		[335, "Marshmallow Mug", "defence", 1, 350],
		[336, "Lumpy Socks", "bot_range", 1, 550],
		[337, "Snowed-In Street", "lab_speed", 4, 700],
		[338, "Window Candle", "coins", 5, 1100],
	]],
	["Midnight Bells", [
		[340, "Coin Sprout", "regen", 2, 350],
		[341, "Signed Card", "health", 2, 550],
		[342, "Blank Diary", "orb_speed", 5, 700],
		[343, "Golden Cookie", "free_utility", 2, 1100],
	]],
]
