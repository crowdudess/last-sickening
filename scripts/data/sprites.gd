class_name Sprites
extends RefCounted
## All character art is defined here as ASCII pixel grids so it is easy to edit
## without an image editor. '.' is transparent; other letters index a palette.

const PAL := {
	"K": "121216", "D": "24242c", "G": "383844", "L": "4c4c5a", "B": "55525e",
	"E": "e8e4b8", "e": "8a8a70",
	"Y": "b89a50", "y": "7a6430", "g": "a8ef40", "h": "60a020", "w": "6b4a2a",
	"r": "5a4a48", "R": "7a6260", "p": "d8a0a0", "x": "d02020",
	"s": "8a9a6a", "S": "b0bc88", "t": "4a5a30", "c": "6a5a48",
	"o": "9aaa50", "O": "c8d070", "v": "6a7a28", "u": "e0e8a0",
	"m": "3a3040", "M": "5a4a60",
	"q": "6a7a30", "Q": "8a9a40", "z": "d8d040",
	"n": "5a3a20", "N": "8a6030",
	"F": "2a1e14", "f": "c8a060",
	"j": "d8d0b8", "J": "9a9280", "b": "4a1838", "a": "8a1010", "A": "c02020",
	"k": "0a0a0d", "H": "1c1a20", "i": "3a3640", "W": "8a8078", "P": "5a4a3a", "T": "c8c0b0",
}

# Plague doctor, facing right. Feet are on the last row.
const DOCTOR_A := [
	"....KKKK.....",
	"...KDDDDK....",
	"..KDDGGGDK...",
	"..KDGGEGGBB..",
	"..KDDGGGBBBBB",
	"..KDDDGGBBB..",
	"..KKDDDDK....",
	".KDDKDDDDK...",
	".KDDDKDDDDK..",
	".KDDDDKDDDK..",
	"KDDGDDKDDDDK.",
	"KDDGDDKDDDDK.",
	"KDGDDDKDDGDK.",
	"KDKDDKDDKDDK.",
	"K.K.KK.K.K.K.",
]
const DOCTOR_B := [
	"....KKKK.....",
	"...KDDDDK....",
	"..KDDGGGDK...",
	"..KDGGEGGBB..",
	"..KDDGGGBBBBB",
	"..KDDDGGBBB..",
	"..KKDDDDK....",
	".KDDKDDDDK...",
	".KDDDKDDDDK..",
	".KDDDDKDDDK..",
	".KDGDDKDDDDK.",
	".KDGDDKDDDK..",
	"KDGDDDKDDGDK.",
	"KKDDKDDKDDKK.",
	".K.KK.K.KK.K.",
]

const GUN := [
	".yY.......",
	"YggY.YYYYY",
	"YhgYYYYYY.",
	".YY.ww....",
	"....ww....",
]

# Gun frames. 'g'/'h' are the glass orb and get tinted by the potion inside.
const GUN_FRAMES := {
	"pepperbox": [
		".yY.......",
		"YggY.YYYYY",
		"YhgYYYYYY.",
		".YY.ww....",
		"....ww....",
	],
	"blunderbuss": [
		"..yY.........",
		".YggY.....YYY",
		"YYhgYYYYYYYYY",
		".YYY.ww...YYY",
		".....ww......",
	],
	"repeater": [
		"..yY..........",
		".YggYiiiYYYYYY",
		".YhgYiiiYYYYY.",
		"..YY.ww.......",
		".....ww.......",
	],
	"orb_pistol": [
		".yYYy.......",
		"YggggY......",
		"YgggggYYYYYY",
		"YhgggYYYYYY.",
		".YhhY.ww....",
		"......ww....",
	],
}

# Brass steam boiler worn on the doctor's back.
const JETPACK := [
	".ii..",
	"yYYy.",
	"YYEYi",
	"YYYYi",
	"yYYy.",
	"YYYYi",
	"yYYy.",
	".ii..",
	".i.i.",
]

const RAT_A := [
	"......rR.",
	".rrrrrRRx",
	"rRRRRRRR.",
	"p.r..r...",
]
const RAT_B := [
	"......rR.",
	".rrrrrRRx",
	"pRRRRRRR.",
	".r..r....",
]

# Plague victim: sackcloth rags, black buboes on pale skin.
const VICTIM_A := [
	"..TTTT..",
	".TWbWWT.",
	".TkWkWT.",
	"..TWWb..",
	".PPPPPP.",
	"TPPbPPPT",
	"T.PPPP.T",
	"b.PPPP..",
	"..PPPP..",
	"..P..P..",
	"..T..T..",
	"..T..T..",
	".TT..TT.",
]
const VICTIM_B := [
	"..TTTT..",
	".TWbWWT.",
	".TkWkWT.",
	"..TWWb..",
	".PPPPPP.",
	".PPbPPPT",
	"T.PPPP.T",
	".TPPPP.b",
	"..PPPP..",
	"..P..P..",
	"..T...T.",
	".T....T.",
	".T....TT",
]

# Flagellant: hooded zealot with a scourge, bloody back.
const FLAG_A := [
	"...nnn...",
	"..nNNNn..",
	"..nkkNn..",
	"..nkAkn..",
	".nNNNNNn.",
	"nNaNNNNn.",
	"nNNaNNNnw",
	".nNNNNNw.",
	".nNaNNnw.",
	".nNNNNn.w",
	".nNNNNn..",
	".nNNNNNn.",
	"nNNNNNNn.",
	"n.n..n.n.",
]
const FLAG_B := [
	"...nnn...",
	"..nNNNn..",
	"..nkkNn..",
	"..nkAkn..",
	".nNNNNNn.",
	"nNaNNNNnw",
	"nNNaNNNNw",
	".nNNNNNww",
	".nNaNNn.w",
	".nNNNNn..",
	".nNNNNn..",
	".nNNNNNn.",
	"nNNNNNNn.",
	".n.nn.n..",
]

# Risen dead: a skeleton from the ossuary.
const RISEN_A := [
	"..jjj..",
	".jkjkj.",
	".jjjjj.",
	"..jkj..",
	"...J...",
	".jjjjj.",
	"j.jJj.j",
	"j.j.j.J",
	"..jjj..",
	"..j.j..",
	"..J.J..",
	"..j.j..",
	".jj.jj.",
]
const RISEN_B := [
	"..jjj..",
	".jkjkj.",
	".jjjjj.",
	"..jkj..",
	"...J...",
	".jjjjj.",
	"j.jJj.j",
	"J.j.j.j",
	"..jjj..",
	"..j.j..",
	".J...J.",
	".j...j.",
	"jj...jj",
]

const BLOATER_A := [
	"....vvv....",
	"..voOOOov..",
	".voOOuOOov.",
	".oOxOOOxOo.",
	"voOOOOOOOov",
	"voOuOOOOOov",
	"voOOOOOuOov",
	".oOOOOOOOo.",
	".voOOuOOov.",
	"..vo...ov..",
	"..v.....v..",
]

# Carrion crow, facing right.
const CROW_A := [
	".k....k...",
	".kk..kk...",
	"..kkkkkkA.",
	"...kkkkkii",
	"....k..k..",
]
const CROW_B := [
	"..........",
	"......kkA.",
	"..kkkkkkii",
	".kk.kkkk..",
	"kk..k..k..",
]
const CROW_PERCH := [
	"......kk..",
	".....kkkA.",
	"..kkkkkkii",
	"kkkkkkk...",
	"....k.k...",
]

# Black funeral horse with a red plume and burning eyes, facing right.
const HORSE_A := [
	"...............aa.....",
	"..............aKK.....",
	"..............KKKK....",
	".............KKKAKK...",
	".............KKK.KKK..",
	"............KKKK..KKK.",
	"...........KKKK....KK.",
	"..KKKKKKKKKKKKK.......",
	".KKKKKKKKKKKKKK.......",
	"KKKHKKKKKKKKKKK.......",
	"K.KKKKKKKKKKKKK.......",
	"K.KKKKKKKKKKKK........",
	"..KK.K.....K.KK.......",
	"..K..K.....K..K.......",
	"..K..K.....K..K.......",
	".kk.kk....kk.kk.......",
]
const HORSE_B := [
	"...............aa.....",
	"..............aKK.....",
	"..............KKKK....",
	".............KKKAKK...",
	".............KKK.KKK..",
	"............KKKK..KKK.",
	"...........KKKK....KK.",
	"..KKKKKKKKKKKKK.......",
	".KKKKKKKKKKKKKK.......",
	"KKKHKKKKKKKKKKK.......",
	"K.KKKKKKKKKKKKK.......",
	"K.KKKKKKKKKKKK........",
	"...KK.K...KK.K........",
	"...K...K..K...K.......",
	"..K....K.K....K.......",
	".kk...kk.kk...kk......",
]

const TOAD_A := [
	"...QQQ....",
	"..QzQQQ...",
	".QQQQQQQ..",
	"QqQQQQQQQ.",
	"QqqQQQQQQQ",
	"QqqqqQQQQQ",
	".qq.qqq.q.",
	"qq.....qq.",
]

const CHEST := [
	".nnnnnnnn.",
	"nNNNNNNNNn",
	"nNNfNNfNNn",
	"FFFFffFFFF",
	"nNNNffNNNn",
	"nNNNNNNNNn",
	"nnnnnnnnnn",
]

const ART := {
	"RAT_A": RAT_A, "RAT_B": RAT_B, "VICTIM_A": VICTIM_A, "VICTIM_B": VICTIM_B,
	"BLOATER_A": BLOATER_A, "CROW_A": CROW_A, "CROW_B": CROW_B, "CROW_PERCH": CROW_PERCH,
	"TOAD_A": TOAD_A, "FLAG_A": FLAG_A, "FLAG_B": FLAG_B, "RISEN_A": RISEN_A, "RISEN_B": RISEN_B,
	"HORSE_A": HORSE_A, "HORSE_B": HORSE_B,
}

static var _cache := {}


static func tex(key: String, rows: Array) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, (r as String).length())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if ch == "." or not PAL.has(ch):
				continue
			img.set_pixel(x, y, Color.html(PAL[ch]))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func gun_tex(frame: String, orb: Color, has_orb: bool) -> ImageTexture:
	var key := "gun_%s_%s_%s" % [frame, orb.to_html(), has_orb]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = GUN_FRAMES.get(frame, GUN_FRAMES["pepperbox"])
	var w := 0
	for r in rows:
		w = maxi(w, (r as String).length())
	var img := Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var lite := orb.lightened(0.2) if has_orb else Color("24302a")
	var dark := orb.darkened(0.35) if has_orb else Color("161c18")
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if ch == "g":
				img.set_pixel(x, y, lite)
			elif ch == "h":
				img.set_pixel(x, y, dark)
			elif ch != "." and PAL.has(ch):
				img.set_pixel(x, y, Color.html(PAL[ch]))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func flask(color: Color) -> ImageTexture:
	var key := "flask_" + color.to_html()
	if _cache.has(key):
		return _cache[key]
	var rows := [
		"..ff..",
		"..KK..",
		".K..K.",
		"KccccK",
		"KccccK",
		".KKKK.",
	]
	var img := Image.create(6, 6, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 6:
		for x in 6:
			var ch: String = rows[y][x]
			if ch == "K":
				img.set_pixel(x, y, Color(0.55, 0.6, 0.62))
			elif ch == "f":
				img.set_pixel(x, y, Color(0.6, 0.45, 0.3))
			elif ch == "c":
				img.set_pixel(x, y, color.darkened(0.1 if y == 3 else 0.3))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func herb(color: Color) -> ImageTexture:
	var key := "herb_" + color.to_html()
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(5, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pts := [Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(2, 4)]
	for p in pts:
		img.set_pixelv(p, color.lightened(0.25) if p.y < 2 else color)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func coin() -> ImageTexture:
	if _cache.has("coin"):
		return _cache["coin"]
	var img := Image.create(3, 3, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for p in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]:
		img.set_pixelv(p, Color("f0d050"))
	img.set_pixel(1, 1, Color("fff0a0"))
	var t := ImageTexture.create_from_image(img)
	_cache["coin"] = t
	return t


static func crosshair() -> Image:
	var img := Image.create(17, 17, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in 17:
		if absi(i - 8) >= 3:
			img.set_pixel(i, 8, Color(0.95, 0.92, 0.8, 0.9))
			img.set_pixel(8, i, Color(0.95, 0.92, 0.8, 0.9))
	img.set_pixel(8, 8, Color(0.9, 0.3, 0.2))
	return img
