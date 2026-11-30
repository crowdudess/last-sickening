class_name Gun
extends RefCounted
## Reads the attachment chain in GameState.gun_slots and turns it into shots.

var ether := 0.0
var cooldown := 0.0
var recharging := false


func frame() -> Dictionary:
	return GameState.frame_def()


func ether_max() -> float:
	return frame()["ether"]


func update(delta: float, regen_mult: float) -> void:
	ether = minf(ether_max(), ether + frame()["regen"] * regen_mult * delta)
	if cooldown > 0.0:
		cooldown -= delta
		if cooldown <= 0.0:
			recharging = false


func ready_to_fire() -> bool:
	return cooldown <= 0.0


## Draws the next cast from the chain. Returns an Array of shots:
## {"params": Dictionary, "payload": Array(of shots)}. Empty if nothing fired.
func cast(damage_mult: float) -> Array:
	var slots: Array = GameState.gun_slots
	var start_index := GameState.deck_index
	var fr := frame()
	var mods: Array = []
	var needed := 1
	var cost := 0.0
	var delay: float = fr["cast_delay"]
	var shots: Array = []
	var couple_next := false
	var carrier: Dictionary = {}
	var wrapped := false
	var guard := 0
	while needed > 0 and guard < 64:
		guard += 1
		if GameState.deck_index >= slots.size():
			wrapped = true
			break
		var id: String = slots[GameState.deck_index]
		GameState.deck_index += 1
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
				var shot := {"params": _params(d, mods, damage_mult), "payload": []}
				needed -= 1
				if not carrier.is_empty():
					# This round becomes the payload of the coupled one.
					carrier["payload"].append(shot)
					carrier = {}
				else:
					shots.append(shot)
				if couple_next:
					couple_next = false
					carrier = shot
	if GameState.deck_index >= slots.size():
		wrapped = true
	if shots.is_empty():
		if wrapped:
			GameState.deck_index = 0
			cooldown = fr["recharge"]
			recharging = true
		return []
	if cost > ether:
		GameState.deck_index = start_index
		cooldown = 0.12
		return []
	ether -= cost
	if wrapped:
		GameState.deck_index = 0
		cooldown = maxf(delay, 0.03) + fr["recharge"]
		recharging = true
	else:
		cooldown = maxf(delay, 0.03)
	return shots


func _params(d: Dictionary, mods: Array, damage_mult: float) -> Dictionary:
	var p: Dictionary = d["proj"].duplicate()
	p["damage"] = p.get("damage", 5.0)
	p["spread"] = p.get("spread", 0.0) + frame()["spread"]
	for md in mods:
		var mm: Dictionary = md.get("mods", {})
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
		if mm.get("homing", false): p["homing"] = true
		if mm.get("ignite", false): p["ignite"] = true
		if mm.has("trail"): p["trail"] = mm["trail"]
	p["damage"] *= damage_mult
	return p
