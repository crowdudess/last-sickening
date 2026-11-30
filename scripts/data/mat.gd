class_name Mat
extends RefCounted
## Material table for the falling-sand world. Every pixel of a level is one of these.

const AIR := 0
const ROCK := 1
const EARTH := 2
const BRICK := 3
const WOOD := 4
const MOSS := 5
const SAND := 6
const GRAVEL := 7
const GUNPOWDER := 8
const BONE := 9
const WATER := 10
const OIL := 11
const LAVA := 12
const ACID := 13
const PLAGUE := 14
const BLOOD := 15
const VINEGAR := 16
const FIRE := 17
const SMOKE := 18
const STEAM := 19
const MIASMA := 20
const SEWAGE := 21
const SEWER_BRICK := 22
const COBBLE := 23
const OSSUARY := 24
const COUNT := 25

const K_EMPTY := 0
const K_STATIC := 1
const K_POWDER := 2
const K_LIQUID := 3
const K_GAS := 4
const K_FIRE := 5

# [name, kind, density, flammability 0-100, hardness 0-9, liquid spread, base life, burn life, dark color, light color]
const DEFS := [
	["Air", K_EMPTY, 0, 0, 0, 0, 0, 0, "00000000", "00000000"],
	["Rock", K_STATIC, 255, 0, 4, 0, 0, 0, "34333f", "5c5a6c"],
	["Earth", K_STATIC, 255, 0, 1, 0, 0, 0, "3e3320", "75603a"],
	["Crypt Brick", K_STATIC, 255, 0, 6, 0, 0, 0, "181012", "6a4a40"],
	["Wood", K_STATIC, 255, 5, 2, 0, 0, 200, "4a3018", "8a6038"],
	["Moss", K_STATIC, 255, 18, 1, 0, 0, 30, "2e4a1c", "7aa040"],
	["Sand", K_POWDER, 210, 0, 0, 0, 0, 0, "9a7a3c", "d8b870"],
	["Gravel", K_POWDER, 220, 0, 0, 0, 0, 0, "403e3c", "7a7570"],
	["Black Powder", K_POWDER, 200, 100, 0, 0, 0, 10, "1c1c20", "4c4a52"],
	["Bone Meal", K_POWDER, 205, 0, 0, 0, 0, 0, "a89e88", "e8e0c8"],
	["Water", K_LIQUID, 100, 0, 0, 5, 0, 0, "1c4688d0", "3a78c0d8"],
	["Oil", K_LIQUID, 80, 60, 0, 4, 0, 60, "1e1810e8", "3e3020f0"],
	["Lava", K_LIQUID, 150, 0, 0, 1, 0, 0, "d03810", "ffb040"],
	["Aqua Fortis", K_LIQUID, 105, 0, 0, 4, 0, 0, "60c020e0", "c8ff60e8"],
	["Plague Ichor", K_LIQUID, 110, 0, 0, 2, 0, 0, "3e5a14e8", "8aaa30f0"],
	["Blood", K_LIQUID, 102, 0, 0, 3, 0, 0, "4a0606e8", "9a1818f0"],
	["Vinegar", K_LIQUID, 99, 0, 0, 5, 0, 0, "a89860d0", "e8dca8e0"],
	["Fire", K_FIRE, 0, 0, 0, 0, 40, 0, "e03a08", "ffe870"],
	["Smoke", K_GAS, 2, 0, 0, 0, 90, 0, "1a1a1e80", "3a3a4090"],
	["Steam", K_GAS, 1, 0, 0, 0, 110, 0, "a8b0b860", "d8e0e880"],
	["Miasma", K_GAS, 3, 0, 0, 0, 170, 0, "4a6a1870", "9ac04098"],
	["Sewage", K_LIQUID, 104, 0, 0, 3, 0, 0, "26220ee8", "5a5022f0"],
	["Sewer Brick", K_STATIC, 255, 0, 5, 0, 0, 0, "121110", "5a5244"],
	["Cobblestone", K_STATIC, 255, 0, 5, 0, 0, 0, "101014", "62606c"],
	["Ossuary Bone", K_STATIC, 255, 0, 3, 0, 0, 0, "1a1612", "d8ceb0"],
]

static func name_of(m: int) -> String:
	return DEFS[m][0]

static func is_emissive(m: int) -> bool:
	return m == LAVA or m == FIRE
