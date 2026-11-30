class_name Alchemy
extends RefCounted
## Ingredients, potions and the cauldron recipe table.

const INGREDIENTS := {
	"garlic": {"name": "Garlic", "color": "e8e0c8", "desc": "Wards off foul air."},
	"wormwood": {"name": "Wormwood", "color": "8aa060", "desc": "Bitter herb. Purges the blood."},
	"sulfur": {"name": "Sulfur", "color": "e8d040", "desc": "Brimstone. Burns hot."},
	"mercury": {"name": "Quicksilver", "color": "c8d0e0", "desc": "Restless metal."},
	"vinegar_salts": {"name": "Vinegar Salts", "color": "d8c890", "desc": "Crystallised thieves' vinegar."},
	"ember_moss": {"name": "Ember Moss", "color": "e06020", "desc": "Smoulders in the dark."},
	"mandrake": {"name": "Mandrake Root", "color": "a07850", "desc": "Screams when pulled. Potent."},
	"rat_tail": {"name": "Rat Tail", "color": "d0a0a0", "desc": "Twitchy. Quick."},
	"bone_dust": {"name": "Bone Dust", "color": "d8d0b8", "desc": "Ground from the Afflicted."},
	"bloat_gland": {"name": "Bloat Gland", "color": "8aaa30", "desc": "Swollen with ichor. Volatile."},
	"crow_feather": {"name": "Crow Feather", "color": "3a3848", "desc": "Black as a plague pit. Light as ash."},
	"toad_eye": {"name": "Toad Eye", "color": "d0c040", "desc": "Unblinking. Angry."},
}

# drink: effects when quaffed. splash: material released when thrown.
const POTIONS := {
	"theriac": {"name": "Theriac", "color": "c03040", "desc": "Heals 45 health.",
		"drink": {"heal": 45.0}, "splash": Mat.BLOOD, "splash_count": 40},
	"four_thieves": {"name": "Four Thieves Vinegar", "color": "d8c890", "desc": "Plague ward for 40s and slow healing.",
		"drink": {"status": {"ward": 40.0, "regen": 15.0}}, "splash": Mat.VINEGAR, "splash_count": 160},
	"quicksilver": {"name": "Quicksilver Tonic", "color": "c8d0e0", "desc": "Haste for 25s.",
		"drink": {"status": {"haste": 25.0}}, "splash": Mat.WATER, "splash_count": 80},
	"salamander": {"name": "Salamander Draught", "color": "ff7030", "desc": "Immune to fire and lava for 40s.",
		"drink": {"status": {"fireproof": 40.0}}, "splash": Mat.WATER, "splash_count": 120},
	"featherfall": {"name": "Phlogiston Draught", "color": "a0b0ff", "desc": "Your steam boiler never runs dry for 20s.",
		"drink": {"status": {"flight": 20.0}}, "splash": Mat.STEAM, "splash_count": 80},
	"wrath": {"name": "Wrath Tincture", "color": "e02020", "desc": "Double damage for 25s.",
		"drink": {"status": {"wrath": 25.0}}, "splash": Mat.BLOOD, "splash_count": 60},
	"vigor": {"name": "Mandrake Vigor", "color": "e0a040", "desc": "+25 max health, fully heals.",
		"drink": {"max_hp": 25.0, "heal": 999.0}, "splash": Mat.WATER, "splash_count": 40},
	"ether": {"name": "Ether Draught", "color": "60e0d0", "desc": "Gun ether recharges 3x faster for 30s.",
		"drink": {"status": {"ether": 30.0}}, "splash": Mat.STEAM, "splash_count": 60},
	"greek_fire_flask": {"name": "Greek Fire Flask", "color": "ff5010", "desc": "Throw it. Do not drink it.",
		"drink": {"hurt": 25.0, "status": {"burning": 3.0}}, "splash": Mat.OIL, "splash_count": 140, "ignite": true},
	"acid_flask": {"name": "Aqua Fortis Flask", "color": "a8ff40", "desc": "Throw to melt walls and monsters.",
		"drink": {"hurt": 35.0}, "splash": Mat.ACID, "splash_count": 120},
	"holy_vinegar": {"name": "Blessed Vinegar", "color": "f0e8c0", "desc": "Throw to scour plague. Drinking gives a brief ward.",
		"drink": {"heal": 10.0, "status": {"ward": 15.0}}, "splash": Mat.VINEGAR, "splash_count": 260},
	"blast_powder": {"name": "Blast Powder Jar", "color": "404048", "desc": "Throw, then set it alight.",
		"drink": {"hurt": 15.0}, "splash": Mat.GUNPOWDER, "splash_count": 120, "ignite": true},
	"sludge": {"name": "Murky Sludge", "color": "5a6a20", "desc": "A failed brew. Smells of the pit.",
		"drink": {"hurt": 10.0}, "splash": Mat.PLAGUE, "splash_count": 80},
}

const ORB_CHARGES := 30

## What a potion does when poured into a gun's glass orb: every shot carries it.
const INFUSE := {
	"theriac": {"leech": 1.5, "desc": "shots heal you a little on every hit"},
	"four_thieves": {"holy": 2.5, "spawn_mat": Mat.VINEGAR, "spawn_count": 4, "desc": "shots burn plague flesh (x2.5) and splash vinegar"},
	"quicksilver": {"speed_mul": 1.6, "delay_mul": 0.6, "desc": "faster shots and a faster trigger"},
	"salamander": {"ignite": true, "trail": Mat.FIRE, "desc": "shots trail fire and set monsters alight"},
	"featherfall": {"gravity_mul": 0.0, "life_mul": 1.8, "desc": "shots ignore gravity and fly further"},
	"wrath": {"damage_mul": 1.6, "desc": "+60% damage"},
	"vigor": {"damage_add": 6.0, "leech": 0.5, "desc": "+6 damage and a little life-drain"},
	"ether": {"ether_free": true, "desc": "firing costs no ether"},
	"greek_fire_flask": {"spawn_mat": Mat.OIL, "spawn_count": 10, "ignite": true, "desc": "shots splash burning naphtha"},
	"acid_flask": {"spawn_mat": Mat.ACID, "spawn_count": 10, "desc": "shots splash acid that eats walls"},
	"holy_vinegar": {"spawn_mat": Mat.VINEGAR, "spawn_count": 14, "holy": 2.0, "desc": "shots drench monsters in blessed vinegar"},
	"blast_powder": {"explode_add": 5, "power_add": 2, "desc": "every shot explodes"},
	"sludge": {"spawn_mat": Mat.PLAGUE, "spawn_count": 8, "desc": "shots splash plague ichor (monsters don't mind)"},
}

const RECIPES := {
	"garlic+wormwood": "theriac",
	"garlic+vinegar_salts+wormwood": "four_thieves",
	"mercury+rat_tail": "quicksilver",
	"ember_moss+sulfur": "salamander",
	"crow_feather+mandrake": "featherfall",
	"sulfur+toad_eye": "wrath",
	"bone_dust+mandrake+toad_eye": "vigor",
	"crow_feather+mercury": "ether",
	"bloat_gland+sulfur": "greek_fire_flask",
	"mercury+vinegar_salts": "acid_flask",
	"bone_dust+vinegar_salts": "holy_vinegar",
	"bone_dust+ember_moss+sulfur": "blast_powder",
}

const RUMORS := [
	"Garlic and wormwood make the oldest remedy of all.",
	"Four thieves robbed plague houses unharmed: vinegar, garlic and a bitter herb.",
	"The salamander drinks brimstone and the moss that smoulders.",
	"Quicksilver makes a rat's tail twitch faster still.",
	"A mandrake root lifts a crow's feather beyond the pull of the earth.",
	"An angry toad's eye in brimstone breeds wrath.",
	"Bloat glands burn like naphtha when brimstone is near.",
	"Vinegar salts and quicksilver eat stone.",
]


static func recipe_key(ids: Array) -> String:
	var s := ids.duplicate()
	s.sort()
	return "+".join(PackedStringArray(s))


static func brew(ids: Array) -> String:
	return RECIPES.get(recipe_key(ids), "sludge")


static func ingredient_name(id: String) -> String:
	return INGREDIENTS.get(id, {}).get("name", id)


static func potion_name(id: String) -> String:
	return POTIONS.get(id, {}).get("name", id)
