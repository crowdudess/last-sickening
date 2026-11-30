class_name Icons
extends RefCounted
## 10x10 pixel-art icons for gun attachments and relics (perks).
## Letters index ICON_PAL; '.' is transparent.

const ICON_PAL := {
	"K": "121216", "Y": "c8a858", "y": "7a6430", "W": "f4f0e0", "O": "ff9a30", "R": "d03020",
	"G": "a8ef40", "g": "5a8a20", "B": "6a90d0", "b": "3a5a90", "S": "d0d8e8", "s": "7a7a88",
	"P": "8060c0", "C": "50e0c0", "F": "ffe070", "N": "8a6038", "n": "4a3018", "V": "e8dca8",
	"p": "e0a0a0", "D": "2a2a32", "L": "4c4c5a",
}

const ATTACH := {
	"iron_shot": [
		"..........", "..........", "......ss..", "ss...sWSs.", "....sSSSSs",
		"ss..sSSSSs", ".....sSSs.", "ss....ss..", "..........", ".........."],
	"brimstone": [
		"....F.....", "...FOF.F..", "..FOOOFOF.", ".FOORROOF.", ".FORRRROF.",
		".FOORRROF.", "..FOORROF.", "...FOOOF..", "....FFF...", ".........."],
	"vinegar_spray": [
		"..........", ".......V..", "....V.....", "K.V....V..", "KYY..V....",
		"KYYYV...V.", "KYY..V....", "K.V....V..", "....V.....", ".......V.."],
	"greek_fire": [
		"..........", ".......F..", "......FOF.", "....FFOOF.", "KYYFOORO..",
		"KYYYOOR...", "KYY.FF....", "..........", "..........", ".........."],
	"acid_glob": [
		"..........", "...GGG....", "..GGWGG...", ".GGGGGGG..", ".GgGGGgG..",
		"..GgGgG...", "...g.g....", "...g......", "......g...", ".........."],
	"silver_needle": [
		".........W", "........WS", ".......SS.", "......SS..", ".....SS...",
		"....SS....", "...SS.....", "..sS......", ".ss.......", "s........."],
	"quarry_chisel": [
		"..........", "....ssss..", "...sWSSSs.", "..sSSSSs..", ".nNNs.....",
		"nNNn......", "NNn.......", "Nn........", "..........", ".........."],
	"leech_dart": [
		"..........", "........R.", ".......RR.", "......RR..", "..K..RR...",
		"..KKRR....", "...KKR....", "..K..K....", ".........R", "........RR"],
	"twin_barrel": [
		"..........", "..........", "YYYYYYYYK.", "yyyyyyyyK.", "..........",
		"YYYYYYYYK.", "yyyyyyyyK.", "..........", "..........", ".........."],
	"triple_barrel": [
		"..........", "YYYYYYYYK.", "yyyyyyyyK.", "..........", "YYYYYYYYK.",
		"yyyyyyyyK.", "..........", "YYYYYYYYK.", "yyyyyyyyK.", ".........."],
	"rifled_barrel": [
		"..........", "..........", "sSsSsSsSK.", "SsSsSsSsK.", "sSsSsSsSK.",
		"..........", "......W...", "....WWWWW.", "......W...", ".........."],
	"powder_charge": [
		".......F..", "......F...", ".....n....", "...KKKK...", "..KRRRRK..",
		"..KRRRRK..", "..KnnnnK..", "..KRRRRK..", "...KKKK...", ".........."],
	"ricochet_spring": [
		"..........", "..YYYYYY..", "......Y...", "....YY....", "...Y......",
		"..YYYYYY..", "......Y...", "....YY....", "...Y......", "..YYYYYY.."],
	"lodestone": [
		"..........", "..RR..BB..", "..RR..BB..", "..PP..PP..", "..PP..PP..",
		"..PP..PP..", "..PPPPPP..", "...PPPP...", "..........", ".........."],
	"ember_coil": [
		"....F.....", "...FOF....", "...FOF....", "..YYYYYY..", "..y....y..",
		"..YYYYYY..", "..y....y..", "..YYYYYY..", "..........", ".........."],
	"scatter_choke": [
		".......W..", "....W.....", "KYY....W..", "KYYYW.....", "KYYYY..W..",
		"KYYYW.....", "KYY....W..", "....W.....", ".......W..", ".........."],
	"clockwork": [
		"....YY....", "..Y.YY.Y..", "...YYYY...", ".YYYyyYYY.", "YYYy..yYYY",
		"YYYy..yYYY", ".YYYyyYYY.", "...YYYY...", "..Y.YY.Y..", "....YY...."],
	"heavy_slug": [
		"..........", "...ssss...", "..sSSSSs..", ".sSWSSSSs.", ".sSSSSSSs.",
		".sSSSSSSs.", ".ssSSSSss.", "..ssssss..", "..........", ".........."],
	"fuse_coupler": [
		"..........", ".CC.......", "CWCC......", "CCCC......", ".CC.Y.....",
		".....Y....", "......Y.CC", ".......CWC", "........CC", ".........."],
}

const BOMB := [
	"......F...", ".....F.F..", "....y.....", "...yy.....", "..KKKK....",
	".KDDDDK...", "KDLDDDDK..", "KDDDDDDK..", "KDDDDDDK..", ".KKKKKK..."]

const PERK := {
	"iron_lungs": [
		"..........", "...K..K...", "..pKppKp..", ".ppKppKpp.", ".ppppppppp",
		".pppp.ppp.", ".ppp..ppp.", "..p....p..", "G.G..G.G.G", ".G.G.G.G.G"],
	"salamander_blood": [
		"....F.....", "...FOF....", "...ORO....", "..RRRRR...", ".RRRRRRR..",
		".RRWRRRR..", ".RRRRRRR..", "..RRRRR...", "...RRR....", ".........."],
	"big_boiler": [
		"...ss.....", "..YYYY....", ".YYYYYY.W.", ".YYWYYY..W", ".YYYYYYW..",
		".yYYYYy...", ".YYYYYY...", ".yYYYYy...", "..ssss....", "..s..s...."],
	"leech_beak": [
		"..DDD.....", ".DLLLD....", ".DLWLLLLL.", ".DLLLLLLLL", "..DLLLL...",
		"..DD......", "......R...", ".....RRR..", ".....RRR..", "......R..."],
	"thick_hide": [
		"..........", ".RR...RR..", "RRRR.RRRR.", "RRWRRRRRR.", "RRRRRRRRR.",
		".RRRRRRR..", "..RRRRR.WW", "...RRR..WW", "....R..WWW", ".......WW."],
	"quick_hands": [
		"......F...", ".....FF...", "....FF....", "...FFFFF..", "....FFF...",
		"...FF.....", "..FF......", "..F.......", ".F........", ".........."],
	"ether_well": [
		"....G.....", "...GGG....", "..GGWGG...", "..GGGGG...", ".GGGGGGG..",
		".GgGGGgG..", ".gGgggGg..", "..ggggg...", "...ggg....", ".........."],
	"ricochet_faith": [
		"..........", "W.........", ".W.....W..", "..W...W.W.", "...W.W...W",
		"....W....W", "..........", "SSSSSSSSSS", "ssssssssss", ".........."],
	"exploding_corpses": [
		"..F..O..F.", ".FOFOOFOF.", "..VVVVV...", ".VVVVVVV..", ".VKVVVKV..",
		".VKVVVKV..", ".VVVKVVV..", "..VVVVV...", "..V.V.V...", ".........."],
	"plague_mask": [
		"..KKKK....", ".KDDDDK...", "KDDWDDDLL.", "KDDDDDDLLL", "KDDDDDLLL.",
		".KDDDDK...", "..KDDK....", "...KK.....", "..........", ".........."],
	"greed": [
		"..........", "....FF....", "...FYYF...", "...FYYF...", "..FF..FF..",
		".FYYFFYYF.", ".FYYFFYYF.", "..FF..FF..", "..........", ".........."],
	"thrift": [
		"....n.....", "....s.....", "...sss....", "..s...s...", ".sGGGGGs..",
		".sGGWGGs.W", ".sGGGGGsWW", "..sssss.W.", "........WW", ".........."],
	"swift_feet": [
		"..........", "..WW......", ".WWWW.....", "..WWnn....", "....nn....",
		"....nn....", "....nnn...", "...nnnnnn.", "...nnnnnn.", ".........."],
	"extra_vial": [
		"....n.....", "....s.....", "...sss....", "..s...s...", ".sRRRRRs..",
		".sRRRRRs.G", ".sRRRRRsGG", "..sssss.G.", "..........", ".........."],
}

static var _cache := {}


static func _build(key: String, rows: Array) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var r: String = rows[y]
		for x in mini(r.length(), 10):
			var ch := r[x]
			if ch != "." and ICON_PAL.has(ch):
				img.set_pixel(x, y, Color.html(ICON_PAL[ch]))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func attachment(id: String) -> ImageTexture:
	return _build("a_" + id, ATTACH.get(id, ATTACH["iron_shot"]))


static func bomb() -> ImageTexture:
	return _build("bomb", BOMB)


static func perk(id: String) -> ImageTexture:
	return _build("p_" + id, PERK.get(id, PERK["thick_hide"]))
