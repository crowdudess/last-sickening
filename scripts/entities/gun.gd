class_name Gun
extends RefCounted
## Runtime side of one gun dictionary (see Attachments.new_gun): reads its
## attachment chain left to right and turns it into shots. A potion poured
## into the gun's glass orb infuses every shot until its charges run out.

var data: Dictionary
var ether := 0.0
var cooldown := 0.0
var recharging := false


func _init(d: Dictionary) -> void:
	data = d
	ether = d["ether"]


func ether_max() -> float:
	return data["ether"]


func update(delta: float, regen_mult: float) -> void:
	ether = minf(ether_max(), ether + data["regen"] * regen_mult * delta)
	if cooldown > 0.0:
		cooldown -= delta
		if cooldown <= 0.0:
			recharging = false


func ready_to_fire() -> bool:
	return cooldown <= 0.0


func infusion() -> Dictionary:
	if data["orb"] == "" or data["charges"] <= 0:
		return {}
	return Alchemy.INFUSE.get(data["orb"], {})


## Draws the next cast from the chain. Returns an Array of shots:
## {"params": Dictionary, "payload": Array(of shots)}. Empty if nothing fired.
func cast(damage_mult: float) -> Array:
	var slots: Array = data["slots"]
	var start_index: int = data["deck"]
	var inf := infusion()
	var mods: Array = []
	var needed := 1
	var cost := 0.0
	var delay: float = data["cast_delay"]
	var shots: Array = []
	var couple_next := false
	var carrier: Dictionary = {}
	var wrapped := false
	var guard := 0
	while needed > 0 and guard < 64:
		guard += 1
		if data["deck"] >= slots.size():
			wrapped = true
			break
		var id: String = slots[data["deck"]]
		data["deck"] += 1
		if id == "":
			continue
		var d := Attachments.get_def(id)
		cost += d["cost"]
		delay += d.get("delay", 0.0)
		match d["kind"]:
			"fitting":
				mods.append(d)
			"barrel":
				needed += int(d["count"]) - 1
			"coupler":
				couple_next = true
				needed += 1
			"round":
				var shot := {"params": _params(d, mods, damage_mult, inf), "payload": []}
				needed -= 1
				if not carrier.is_empty():
					carrier["payload"].append(shot)
					carrier = {}
				else:
					shots.append(shot)
				if couple_next:
					couple_next = false
					carrier = shot
	if data["deck"] >= slots.size():
		wrapped = true
	if shots.is_empty():
		if wrapped:
			data["deck"] = 0
			cooldown = data["recharge"]
			recharging = true
		return []
	if inf.get("ether_free", false):
		cost = 0.0
	if cost > ether:
		data["deck"] = start_index
		cooldown = 0.12
		return []
	ether -= cost
	delay *= inf.get("delay_mul", 1.0)
	var haste := 0.8 if GameState.has_perk("quick_hands") else 1.0
	delay *= haste
	if not inf.is_empty():
		data["charges"] -= 1
		if data["charges"] <= 0:
			data["orb"] = ""
			GameState.say("The orb runs dry.", Color(0.7, 0.7, 0.6))
	if wrapped:
		data["deck"] = 0
		cooldown = maxf(delay, 0.03) + data["recharge"] * haste
		recharging = true
	else:
		cooldown = maxf(delay, 0.03)
	return shots


func _params(d: Dictionary, mods: Array, damage_mult: float, inf: Dictionary) -> Dictionary:
	var p: Dictionary = d["proj"].duplicate()
	p["damage"] = p.get("damage", 5.0)
	p["spread"] = p.get("spread", 0.0) + data["spread"]
	var all_mods: Array = []
	for md in mods:
		all_mods.append(md.get("mods", {}))
	if not inf.is_empty():
		all_mods.append(inf)
	for mm in all_mods:
		if mm.has("speed_mul"): p["speed"] *= mm["speed_mul"]
		if mm.has("damage_add"): p["damage"] += mm["damage_add"]
		if mm.has("damage_mul"): p["damage"] *= mm["damage_mul"]
		if mm.has("spread_add"): p["spread"] = maxf(0.0, p["spread"] + mm["spread_add"])
		if mm.has("explode_add"):
			p["explode"] = p.get("explode", 0) + mm["explode_add"]
			p["power"] = p.get("power", 1) + mm.get("power_add", 0)
		if mm.has("bounce_add"): p["bounce"] = p.get("bounce", 0) + mm["bounce_add"]
		if mm.has("life_mul"): p["life"] *= mm["life_mul"]
		if mm.has("gravity_add"): p["gravity"] = p.get("gravity", 0.0) + mm["gravity_add"]
		if mm.has("gravity_mul"): p["gravity"] = p.get("gravity", 0.0) * mm["gravity_mul"]
		if mm.get("homing", false): p["homing"] = true
		if mm.get("ignite", false): p["ignite"] = true
		if mm.has("trail"): p["trail"] = mm["trail"]
		if mm.has("leech"): p["leech"] = p.get("leech", 0.0) + mm["leech"]
		if mm.has("holy"): p["holy"] = maxf(p.get("holy", 1.0), mm["holy"])
		if mm.has("spawn_mat"):
			p["spawn_mat"] = mm["spawn_mat"]
			p["spawn_count"] = mm["spawn_count"]
	if not inf.is_empty():
		p["infused"] = data["orb"]
	if GameState.has_perk("ricochet_faith"):
		p["bounce"] = p.get("bounce", 0) + 1
	p["damage"] *= damage_mult
	return p
