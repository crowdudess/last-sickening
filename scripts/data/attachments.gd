class_name Attachments
extends RefCounted
## Gun attachments. A gun is a chain of attachment slots read left to right:
##   round   -> fires a projectile, consuming all fittings collected before it
##   fitting -> modifies the next round(s)
##   barrel  -> the next N rounds fire together (multicast)
##   coupler -> the next round is carried inside the one after it and
##              released where that one hits (trigger / payload)

const DEFS := {
	# ---------------------------------------------------------- rounds
	"iron_shot": {
		"name": "Iron Shot", "kind": "round", "abbr": "IS", "color": "c8b890", "cost": 4, "delay": 0.0, "price": 25,
		"desc": "A plain lead ball. Fast, cheap, chips at soft earth.",
		"proj": {"speed": 330.0, "damage": 9.0, "life": 0.9, "explode": 2, "power": 1, "color": "f0e0a0", "size": 1, "light": 18.0},
	},
	"brimstone": {
		"name": "Brimstone Ball", "kind": "round", "abbr": "BB", "color": "ff9a30", "cost": 22, "delay": 0.25, "price": 55,
		"desc": "Lobbed sulfur that bursts into flame. Blasts through rock.",
		"proj": {"speed": 175.0, "gravity": 260.0, "damage": 24.0, "life": 3.0, "explode": 11, "power": 5, "fire": 0.25, "color": "ffb040", "size": 2, "light": 45.0},
	},
	"vinegar_spray": {
		"name": "Vinegar Atomizer", "kind": "round", "abbr": "VA", "color": "e8dca8", "cost": 3, "delay": -0.04, "price": 30,
		"desc": "Sprays thieves' vinegar. Burns plague flesh, cleanses ichor.",
		"proj": {"speed": 165.0, "gravity": 200.0, "damage": 5.0, "holy": 2.0, "life": 0.45, "count": 4, "spread": 9.0, "spawn_mat": Mat.VINEGAR, "spawn_count": 2, "color": "e8dca8", "size": 1, "light": 0.0},
	},
	"greek_fire": {
		"name": "Greek Fire Siphon", "kind": "round", "abbr": "GF", "color": "ff6020", "cost": 8, "delay": 0.0, "price": 45,
		"desc": "Spits burning naphtha that clings and spreads.",
		"proj": {"speed": 150.0, "gravity": 150.0, "damage": 4.0, "life": 0.6, "count": 3, "spread": 8.0, "spawn_mat": Mat.FIRE, "spawn_count": 3, "ignite": true, "trail": Mat.FIRE, "color": "ffa030", "size": 1, "light": 30.0},
	},
	"acid_glob": {
		"name": "Aqua Fortis Glob", "kind": "round", "abbr": "AF", "color": "a8ff40", "cost": 18, "delay": 0.15, "price": 50,
		"desc": "A glob of acid that eats through almost anything.",
		"proj": {"speed": 190.0, "gravity": 240.0, "damage": 10.0, "life": 2.5, "spawn_mat": Mat.ACID, "spawn_count": 30, "color": "b8ff50", "size": 2, "light": 22.0},
	},
	"silver_needle": {
		"name": "Silver Needle", "kind": "round", "abbr": "SN", "color": "dde6ff", "cost": 9, "delay": 0.05, "price": 60,
		"desc": "Blessed silver. Pierces several monsters.",
		"proj": {"speed": 480.0, "damage": 17.0, "life": 0.7, "pierce": 3, "color": "e8f0ff", "size": 1, "light": 16.0},
	},
	"quarry_chisel": {
		"name": "Quarry Chisel", "kind": "round", "abbr": "QC", "color": "b08858", "cost": 2, "delay": 0.0, "price": 35,
		"desc": "Bores a tunnel through earth and rock. Barely hurts.",
		"proj": {"speed": 210.0, "damage": 3.0, "life": 0.35, "dig": 3, "power": 5, "color": "d0a070", "size": 1, "light": 10.0},
	},
	"leech_dart": {
		"name": "Leech Dart", "kind": "round", "abbr": "LD", "color": "c03040", "cost": 7, "delay": 0.03, "price": 55,
		"desc": "Drinks from what it strikes and returns it to you.",
		"proj": {"speed": 280.0, "damage": 8.0, "life": 0.8, "leech": 2.0, "color": "e04050", "size": 1, "light": 14.0},
	},
	# ---------------------------------------------------------- barrels (multicast)
	"twin_barrel": {
		"name": "Twin Barrel", "kind": "barrel", "abbr": "x2", "color": "7aa0d0", "cost": 2, "delay": 0.04, "price": 40, "count": 2,
		"desc": "The next 2 rounds fire at once.",
	},
	"triple_barrel": {
		"name": "Triple Barrel", "kind": "barrel", "abbr": "x3", "color": "5a80c0", "cost": 4, "delay": 0.1, "price": 70, "count": 3,
		"desc": "The next 3 rounds fire at once.",
	},
	# ---------------------------------------------------------- fittings (modifiers)
	"rifled_barrel": {
		"name": "Rifled Barrel", "kind": "fitting", "abbr": "RB", "color": "9a9aa8", "cost": 2, "delay": 0.0, "price": 30,
		"desc": "Faster rounds, tighter grouping.", "mods": {"speed_mul": 1.6, "spread_add": -5.0},
	},
	"powder_charge": {
		"name": "Powder Charge", "kind": "fitting", "abbr": "PC", "color": "d05030", "cost": 8, "delay": 0.08, "price": 45,
		"desc": "+8 damage and a bigger bang on impact.", "mods": {"damage_add": 8.0, "explode_add": 3, "power_add": 1},
	},
	"ricochet_spring": {
		"name": "Ricochet Spring", "kind": "fitting", "abbr": "RS", "color": "c0c060", "cost": 3, "delay": 0.0, "price": 35,
		"desc": "Rounds bounce off walls 3 more times.", "mods": {"bounce_add": 3, "life_mul": 1.6},
	},
	"lodestone": {
		"name": "Lodestone Sight", "kind": "fitting", "abbr": "LS", "color": "8060c0", "cost": 6, "delay": 0.0, "price": 60,
		"desc": "Rounds curve toward the nearest monster.", "mods": {"homing": true},
	},
	"ember_coil": {
		"name": "Ember Coil", "kind": "fitting", "abbr": "EC", "color": "ff7a30", "cost": 6, "delay": 0.0, "price": 40,
		"desc": "Rounds leave fire behind and set targets alight.", "mods": {"trail": Mat.FIRE, "ignite": true},
	},
	"scatter_choke": {
		"name": "Scatter Choke", "kind": "fitting", "abbr": "SC", "color": "a07050", "cost": 1, "delay": -0.08, "price": 25,
		"desc": "Wild spread, but the gun cycles faster.", "mods": {"spread_add": 12.0},
	},
	"clockwork": {
		"name": "Clockwork Hastener", "kind": "fitting", "abbr": "CH", "color": "d0b060", "cost": 2, "delay": -0.15, "price": 50,
		"desc": "Gears and springs. Much shorter cast delay.", "mods": {},
	},
	"heavy_slug": {
		"name": "Heavy Slug", "kind": "fitting", "abbr": "HS", "color": "60605a", "cost": 4, "delay": 0.06, "price": 35,
		"desc": "Double damage, slower and drops faster.", "mods": {"damage_mul": 2.0, "speed_mul": 0.7, "gravity_add": 120.0},
	},
	# ---------------------------------------------------------- coupler (trigger)
	"fuse_coupler": {
		"name": "Fuse Coupler", "kind": "coupler", "abbr": "FC", "color": "50e0c0", "cost": 5, "delay": 0.0, "price": 65,
		"desc": "Links the next round to the one after it: that second round is carried as a payload and released on impact.",
	},
}

const FRAMES := {
	"pepperbox": {"name": "Rusty Pepperbox", "slots": 4, "cast_delay": 0.18, "recharge": 0.45, "ether": 120.0, "regen": 40.0, "spread": 4.0, "price": 0,
		"desc": "A battered pistol. It still fires."},
	"blunderbuss": {"name": "Brass Blunderbuss", "slots": 6, "cast_delay": 0.22, "recharge": 0.6, "ether": 200.0, "regen": 55.0, "spread": 8.0, "price": 120,
		"desc": "Wide bore, many fittings."},
	"repeater": {"name": "Gearwork Repeater", "slots": 7, "cast_delay": 0.08, "recharge": 0.35, "ether": 170.0, "regen": 70.0, "spread": 2.5, "price": 180,
		"desc": "Clockwork feed. Very fast cycling."},
	"orb_pistol": {"name": "Verdigris Orb-Pistol", "slots": 10, "cast_delay": 0.12, "recharge": 0.5, "ether": 320.0, "regen": 95.0, "spread": 3.0, "price": 300,
		"desc": "A glowing green reservoir feeds a ten-slot chain."},
}


const ADJECTIVES := ["Rusted", "Blessed", "Heretic's", "Gilded", "Plague-touched", "Monk's",
	"Smuggler's", "Black", "Bone-inlaid", "Templar", "Grave-robber's", "Alchemist's", "Inquisitor's"]


## A gun is a plain dictionary so it can live in GameState, on the floor, or in a shop.
static func new_gun(frame_id: String) -> Dictionary:
	var f: Dictionary = FRAMES[frame_id]
	var slots: Array = []
	for i in f["slots"]:
		slots.append("")
	return {
		"frame": frame_id, "name": f["name"], "slots": slots,
		"cast_delay": f["cast_delay"], "recharge": f["recharge"], "ether": f["ether"],
		"regen": f["regen"], "spread": f["spread"], "orb": "", "charges": 0, "deck": 0,
	}


## A looted gun: random frame for the depth, jittered stats, random attachments,
## sometimes a potion already sloshing in its orb.
static func random_gun(rng: RandomNumberGenerator, depth: int) -> Dictionary:
	var pool := [["pepperbox", 30], ["blunderbuss", 30], ["repeater", 18 + depth * 3], ["orb_pistol", 4 + depth * 4]]
	var total := 0
	for e in pool:
		total += e[1]
	var r := rng.randi() % total
	var fid: String = pool[0][0]
	for e in pool:
		r -= e[1]
		if r < 0:
			fid = e[0]
			break
	var g := new_gun(fid)
	g["name"] = "%s %s" % [ADJECTIVES[rng.randi() % ADJECTIVES.size()], FRAMES[fid]["name"].split(" ")[-1]]
	g["cast_delay"] = snappedf(g["cast_delay"] * rng.randf_range(0.7, 1.3), 0.01)
	g["recharge"] = snappedf(g["recharge"] * rng.randf_range(0.7, 1.35), 0.01)
	g["ether"] = roundf(g["ether"] * rng.randf_range(0.8, 1.3) + depth * 10)
	g["regen"] = roundf(g["regen"] * rng.randf_range(0.8, 1.35))
	g["spread"] = snappedf(g["spread"] * rng.randf_range(0.5, 1.5), 0.1)
	var n_slots := clampi(g["slots"].size() + rng.randi_range(-1, 1 + depth / 3), 3, 12)
	var slots: Array = []
	for i in n_slots:
		slots.append("")
	var rounds := []
	var others := []
	for id in DEFS:
		if DEFS[id]["kind"] == "round":
			rounds.append(id)
		else:
			others.append(id)
	var fill := rng.randi_range(maxi(1, n_slots / 2), n_slots)
	for i in fill:
		if i == fill - 1 or rng.randf() < 0.55:
			slots[i] = rounds[rng.randi() % rounds.size()]
		else:
			slots[i] = others[rng.randi() % others.size()]
	g["slots"] = slots
	if rng.randf() < 0.3:
		var pots := Alchemy.POTIONS.keys()
		pots.erase("sludge")
		g["orb"] = pots[rng.randi() % pots.size()]
		g["charges"] = Alchemy.ORB_CHARGES / 2
	return g


static func gun_price(g: Dictionary) -> int:
	var p: int = FRAMES[g["frame"]]["price"] / 2 + 30
	for id in g["slots"]:
		if id != "":
			p += int(DEFS[id]["price"] * 0.4)
	return p


static func gun_summary(g: Dictionary) -> String:
	var abbrs: PackedStringArray = []
	for id in g["slots"]:
		abbrs.append(DEFS[id]["abbr"] if id != "" else "--")
	var orb := ""
	if g["orb"] != "":
		orb = "  ·  orb: %s (%d)" % [Alchemy.potion_name(g["orb"]), g["charges"]]
	var names: PackedStringArray = []
	for id in g["slots"]:
		if id != "":
			names.append(DEFS[id]["name"])
	return "%d slots: %s\ncast %.2fs · reload %.2fs · ether %d (+%d/s) · spread %.1f°%s" % [
		g["slots"].size(), ", ".join(names) if not names.is_empty() else "empty", g["cast_delay"], g["recharge"], int(g["ether"]), int(g["regen"]), g["spread"], orb]


## Plain-language explanation of exactly what an attachment does to the gun.
static func describe(id: String) -> String:
	var d := get_def(id)
	var lines: PackedStringArray = []
	match d["kind"]:
		"round":
			var p: Dictionary = d["proj"]
			lines.append("ROUND — fires a projectile when the chain reaches it.")
			var parts: PackedStringArray = []
			parts.append("%d damage" % int(p.get("damage", 0)))
			if p.get("count", 1) > 1:
				parts.append("%d pellets" % p["count"])
			parts.append("speed %d" % int(p.get("speed", 0)))
			if p.get("gravity", 0.0) > 0.0:
				parts.append("arcs downward")
			lines.append("• " + ", ".join(parts))
			if p.get("explode", 0) > 4:
				lines.append("• Explodes (radius %d), breaks terrain up to hardness %d" % [p["explode"], p.get("power", 1)])
			elif p.get("explode", 0) > 0:
				lines.append("• Chips soft earth where it lands")
			if p.get("dig", 0) > 0:
				lines.append("• Bores a tunnel through rock as it flies")
			if p.has("spawn_mat"):
				lines.append("• Leaves %s where it lands" % Mat.name_of(p["spawn_mat"]).to_lower())
			if p.get("pierce", 0) > 0:
				lines.append("• Passes through %d monsters" % p["pierce"])
			if p.has("holy"):
				lines.append("• x%.0f damage against plague monsters" % p["holy"])
			if p.has("leech"):
				lines.append("• Heals you %d per hit" % int(p["leech"]))
			if p.get("ignite", false):
				lines.append("• Sets things alight")
		"barrel":
			lines.append("BARREL — the next %d rounds in the chain fire at the same time." % d["count"])
		"coupler":
			lines.append("COUPLER — links the next two rounds: the first carries the second inside it, and the second fires from wherever the first one hits.")
		"fitting":
			lines.append("FITTING — changes the next round in the chain:")
			var m: Dictionary = d["mods"]
			if m.has("speed_mul"): lines.append("• Speed x%.1f" % m["speed_mul"])
			if m.has("damage_add"): lines.append("• +%d damage" % int(m["damage_add"]))
			if m.has("damage_mul"): lines.append("• Damage x%.1f" % m["damage_mul"])
			if m.has("spread_add"): lines.append("• Spread %+d°" % int(m["spread_add"]))
			if m.has("explode_add"): lines.append("• Explosion radius +%d" % m["explode_add"])
			if m.has("bounce_add"): lines.append("• Bounces off walls %d times" % m["bounce_add"])
			if m.has("life_mul"): lines.append("• Flies %d%% longer" % int((m["life_mul"] - 1.0) * 100))
			if m.has("gravity_add"): lines.append("• Drops faster")
			if m.get("homing", false): lines.append("• Curves toward the nearest monster")
			if m.has("trail"): lines.append("• Leaves a trail of fire")
			if m.get("ignite", false): lines.append("• Sets monsters alight")
	var dl: float = d.get("delay", 0.0)
	var cost_line := "Ether cost %d" % d["cost"]
	if dl != 0.0:
		cost_line += "  ·  cast delay %+.2fs (%s)" % [dl, "faster" if dl < 0.0 else "slower"]
	lines.append(cost_line)
	return "\n".join(lines)


static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, {})


static func random_id(rng: RandomNumberGenerator) -> String:
	var keys := DEFS.keys()
	return keys[rng.randi() % keys.size()]


static func kind_label(k: String) -> String:
	match k:
		"round": return "Round"
		"barrel": return "Barrel (multicast)"
		"fitting": return "Fitting (modifier)"
		"coupler": return "Coupler (payload)"
	return k
