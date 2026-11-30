class_name Level
extends Node2D
## One depth of the descent: world, monsters, loot, lights, camera.

signal completed
signal player_died
signal open_station(kind: String)   # "cauldron" or "bench" in the Sanctuary

const WORLD_W := 1280
const WORLD_H := 1920

var world_w := WORLD_W
var world_h := WORLD_H
var is_hub := false
var interactables: Array = []       # Sanctuary props you can press E on

var depth := 1
var biome := "sewers"
var surface_y := -1
var world: PixelWorld
var fx: FX
var player: Player
var camera: Camera2D
var carriage: Prop
var enemies: Array = []
var light_list: Array = []
var flashes: Array = []
var shake := 0.0
var done := false
var rng := RandomNumberGenerator.new()
var overlay: LightOverlay
var entity_layer: Node2D
var proj_layer: Node2D


func build(d: int, hub: bool = false) -> void:
	depth = d
	is_hub = hub
	biome = "hub" if hub else LevelGen.biome_of(d)
	rng.seed = hash(GameState.seed_base + d * 7919 + (1 if hub else 0))
	if hub:
		world_w = LevelGen.HUB_W
		world_h = LevelGen.HUB_H
	world = PixelWorld.new()
	world.setup(world_w, world_h)
	fx = FX.new()
	fx.world = world
	world.fx = fx

	var info := LevelGen.generate_hub(world, rng) if hub else LevelGen.generate(world, depth, rng)
	surface_y = info["surface_y"]

	add_child(_make_backdrop())
	add_child(world)
	entity_layer = Node2D.new()
	add_child(entity_layer)
	proj_layer = Node2D.new()
	add_child(proj_layer)
	add_child(fx)

	player = Player.new()
	player.level = self
	player.world = world
	player.place(info["spawn"])
	player.died.connect(_on_player_died)
	entity_layer.add_child(player)

	_add_prop("exit", info["exit"])
	for p in info["lanterns"]:
		_add_prop("lantern", p)
	for p in info["torches"]:
		_add_prop("torch", p)
	for p in info["candles"]:
		_add_prop("candle", p)
	if info["carriage"].x >= 0.0:
		carriage = _add_prop("carriage", info["carriage"])
		carriage.arrived.connect(_on_carriage_arrived)
		player.frozen = true
		player.visible = false

	var types := LevelGen.monster_table(biome, depth)
	for spot in info["enemies"]:
		var t: String = _weighted(types)
		var count := 1
		if t == "rat" and rng.randf() < 0.5:
			count = rng.randi_range(2, 4)
		elif t == "risen" and rng.randf() < 0.3:
			count = 2
		for c in count:
			spawn_enemy(t, Vector2(spot) + Vector2(c * 6, 0))
	for p in info["perches"]:
		var crow := spawn_enemy("crow", Vector2(p))
		crow.perched = true
		crow.flying = false

	var ing_pool := ["garlic", "wormwood", "sulfur", "mercury", "vinegar_salts", "ember_moss", "mandrake"]
	var items: Array = info["items"]
	for k in items.size():
		var p: Vector2 = Vector2(items[k])
		if k < 5:
			spawn_pickup("attachment", Attachments.random_id(rng), 1, p)
		elif k < 10:
			spawn_pickup("potion", ["theriac", "four_thieves", "quicksilver", "greek_fire_flask", "acid_flask", "salamander"][rng.randi() % 6], 1, p)
		elif k < 50:
			spawn_pickup("ingredient", ing_pool[rng.randi() % ing_pool.size()], 1, p)
		else:
			spawn_pickup("gold", "", rng.randi_range(5, 15) + depth * 2, p)
	for cp in info["crypts"]:
		spawn_pickup("attachment", Attachments.random_id(rng), 1, Vector2(cp))
	for gp in info["armory_guns"]:
		spawn_gun(Attachments.random_gun(rng, depth), Vector2(gp))
	for gp in info["loose_guns"]:
		spawn_gun(Attachments.random_gun(rng, depth), Vector2(gp))
	for ap in info["armories"]:
		_add_prop("banner", Vector2(ap))
	if hub:
		_build_sanctuary(info)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = world_w
	camera.limit_bottom = world_h
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	add_child(camera)
	camera.position = player.center()
	camera.reset_smoothing()

	overlay = LightOverlay.new()
	overlay.level = self
	var a := clampf(0.19 - depth * 0.015, 0.09, 0.19)
	match biome:
		"hub": overlay.ambient = Color(0.3, 0.25, 0.2)
		"sewers": overlay.ambient = Color(a * 0.95, a, a * 0.85)
		"catacombs": overlay.ambient = Color(a * 1.05, a * 0.95, a * 0.85)
		_: overlay.ambient = Color(a * 1.1, a * 0.9, a * 0.9)
	overlay.sky_y = surface_y
	add_child(overlay)

	# Let pockets & pools settle a little before the doctor arrives.
	for k in 20:
		world.step()


func _build_sanctuary(info: Dictionary) -> void:
	interactables.append(_add_prop("bench", info["bench"]))
	interactables.append(_add_prop("cauldron", info["cauldron"]))
	interactables.append(_add_prop("font", info["font"]))
	# Shop stock: four attachments, one gun, one potion.
	var stock: Array = []
	var keys := Attachments.DEFS.keys()
	stock.append({"type": "bomb", "id": "", "price": 25 + depth * 5})
	for k in 3:
		var id: String = keys[rng.randi() % keys.size()]
		keys.erase(id)
		stock.append({"type": "attachment", "id": id, "price": int(Attachments.DEFS[id]["price"] * (1.0 + depth * 0.1))})
	var g := Attachments.random_gun(rng, depth)
	stock.append({"type": "gun", "id": "", "gun": g, "price": Attachments.gun_price(g)})
	var pots := ["theriac", "four_thieves", "greek_fire_flask", "acid_flask", "salamander", "wrath", "blast_powder"]
	var pid: String = pots[rng.randi() % pots.size()]
	stock.append({"type": "potion", "id": pid, "price": 30 + depth * 4})
	var spots: Array = info["shop"]
	for k in spots.size():
		var pr := _add_prop("shop", spots[k])
		pr.item = stock[k]
		interactables.append(pr)
	var choices := Perks.random_choices(rng, GameState.perks, 3)
	var perk_spots: Array = info["perks"]
	for k in choices.size():
		var pr := _add_prop("perk", perk_spots[k])
		pr.item = {"id": choices[k]}
		interactables.append(pr)


func _add_prop(kind: String, p: Vector2) -> Prop:
	var pr := Prop.new()
	pr.kind = kind
	pr.level = self
	pr.position = p
	add_child(pr)
	return pr


func _on_carriage_arrived() -> void:
	player.place(Vector2(carriage.position.x + 19, surface_y))
	player.frozen = false
	player.visible = true
	fx.burst(player.center(), Color(0.3, 0.3, 0.35), 10, 30.0, 0.6, -0.1)
	GameState.say("Anno Domini 1348. The pestilence is in the city.", Color("c8b088"))
	GameState.say("Descend into the sewers. Find where the sickness breeds.", Color("9a8f7a"))


func intro_running() -> bool:
	return player != null and player.frozen


# ------------------------------------------------------------------ backdrop

func _make_backdrop() -> Node2D:
	var root := Node2D.new()
	# Biome wall pattern at quarter resolution: big, dim masonry far behind.
	var w := world_w / 4
	var h := world_h / 4
	var n := FastNoiseLite.new()
	n.seed = rng.randi()
	n.frequency = 0.05
	n.fractal_octaves = 3
	var noise := n.get_image(w, h, false, false, true)
	noise.convert(Image.FORMAT_L8)
	var nd := noise.get_data()
	var bytes := PackedByteArray()
	bytes.resize(w * h * 3)
	var c := Color()
	for y in h:
		for x in w:
			var v: float = nd[y * w + x] / 255.0
			match biome:
				"sewers", "hub":
					var row := y >> 2
					var xo := x + (row & 1) * 4
					if (y & 3) == 3 or (xo & 7) == 7:
						c = Color("060606")
					else:
						c = Color("0f0e0c").lerp(Color("181612"), float(LevelGen._hash(xo >> 3, row) % 4) / 3.0)
					c = c.darkened(v * 0.35)
				"catacombs":
					var trow := y >> 3
					var xo := x + (trow & 1) * 4
					var digit: int = LevelGen.SKULL_TILE[y & 7].unicode_at(xo & 7) - 48
					c = Color("070605").lerp(Color("241f19"), digit / 7.0).darkened(0.3 + v * 0.3)
				_:
					c = Color("09080c").lerp(Color("15131a"), floor(v * 4.0) / 4.0)
			var o := (y * w + x) * 3
			bytes[o] = c.r8
			bytes[o + 1] = c.g8
			bytes[o + 2] = c.b8
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGB8, bytes)
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = false
	s.scale = Vector2(4, 4)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(s)
	# Night sky and the town skyline above the street (depth 1 only).
	if surface_y >= 0:
		var sw := world_w / 2
		var sh := surface_y / 2 + 1
		var sky := Image.create(sw, sh, false, Image.FORMAT_RGBA8)
		for y in sh:
			var col := Color("06070c").lerp(Color("161a28"), float(y) / sh)
			for x in sw:
				sky.set_pixel(x, y, col)
		_draw_town(sky, sw, sh - 1)
		var ss := Sprite2D.new()
		ss.texture = ImageTexture.create_from_image(sky)
		ss.centered = false
		ss.scale = Vector2(2, 2)
		ss.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		root.add_child(ss)
	return root


## Moon, stars and a silhouetted medieval town with a church spire.
func _draw_town(img: Image, w: int, ground: int) -> void:
	for k in 40:
		img.set_pixel(rng.randi_range(0, w - 1), rng.randi_range(0, ground - 20), Color(0.6, 0.6, 0.7, 1) * rng.randf_range(0.4, 1.0))
	var mc := Vector2(w * 0.78, 12)
	for y in range(0, 30):
		for x in range(int(mc.x) - 16, int(mc.x) + 17):
			var d := Vector2(x, y).distance_to(mc)
			if x < 0 or x >= w:
				continue
			if d <= 5.5:
				img.set_pixel(x, y, Color("d8d2b8") if Vector2(x, y).distance_to(mc + Vector2(2, -1)) > 2.0 else Color("b8b098"))
			elif d < 16.0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color("4a4c5a"), 0.35 * (1.0 - d / 16.0)))
	var sil := Color("040406")
	var x := 0
	var church := int(w * 0.55)
	while x < w:
		var hw := rng.randi_range(10, 18)
		var hh := rng.randi_range(8, 16)
		var is_church := x <= church and church < x + hw
		if is_church:
			hw = 16
			hh = 22
		for yy in range(ground - hh, ground + 1):
			for xx in range(x, mini(x + hw, w)):
				img.set_pixel(xx, yy, sil)
		var peak := hw / 2 + 2
		for r in peak:
			for xx in range(x + r, mini(x + hw - r, w)):
				var yy := ground - hh - r
				if yy >= 0:
					img.set_pixel(xx, yy, sil)
		if is_church:
			for yy in range(maxi(ground - hh - peak - 18, 0), ground - hh - peak + 1):
				img.set_pixel(x + hw / 2, yy, sil)
				if yy < ground - hh - peak - 6:
					continue
				img.set_pixel(x + hw / 2 - 1, yy, sil)
				img.set_pixel(x + hw / 2 + 1, yy, sil)
			var cy := maxi(ground - hh - peak - 15, 1)
			img.set_pixel(x + hw / 2 - 1, cy, sil)
			img.set_pixel(x + hw / 2 + 1, cy, sil)
		for k in rng.randi_range(0, 2):
			var wx := x + rng.randi_range(2, maxi(2, hw - 3))
			var wy := ground - rng.randi_range(3, maxi(3, hh - 2))
			if wx < w - 1:
				img.set_pixel(wx, wy, Color("b8782a"))
				img.set_pixel(wx, wy + 1, Color("8a5820"))
		x += hw + rng.randi_range(0, 3)


func _weighted(table: Array) -> String:
	var total := 0
	for e in table:
		total += e[1]
	var r := rng.randi() % total
	for e in table:
		r -= e[1]
		if r < 0:
			return e[0]
	return table[0][0]


func spawn_enemy(t: String, p: Vector2) -> Enemy:
	var e := Enemy.new()
	e.level = self
	e.world = world
	e.setup(t, depth)
	e.place(p)
	entity_layer.add_child(e)
	enemies.append(e)
	return e


func spawn_pickup(kind: String, id: String, amount: int, p: Vector2) -> void:
	var pk := Pickup.new()
	pk.kind = kind
	pk.id = id
	pk.amount = amount
	pk.level = self
	pk.world = world
	pk.place(p)
	pk.vel = Vector2(randf_range(-40, 40), -80)
	entity_layer.add_child(pk)


func spawn_projectile(params: Dictionary, origin: Vector2, dir: Vector2, from_player: bool) -> Projectile:
	var pr := Projectile.new()
	pr.setup(self, params, origin, dir, from_player)
	proj_layer.add_child(pr)
	return pr


func fire_shot(shot: Dictionary, origin: Vector2, dir: Vector2, from_player: bool) -> void:
	var p: Dictionary = shot["params"]
	var count := int(p.get("count", 1))
	var spread := deg_to_rad(float(p.get("spread", 0.0)))
	for c in count:
		var d := dir.rotated(randf_range(-spread, spread))
		var pr := spawn_projectile(p, origin, d, from_player)
		pr.vel *= randf_range(0.92, 1.08) if count > 1 else 1.0
		if c == 0:
			pr.payload = shot["payload"]


func spawn_gun(g: Dictionary, p: Vector2) -> Pickup:
	var pk := Pickup.new()
	pk.kind = "gun"
	pk.gun_data = g
	pk.level = self
	pk.world = world
	pk.place(p)
	entity_layer.add_child(pk)
	return pk


## The gun lying closest to the doctor, if within reach.
func nearby_gun() -> Pickup:
	if player == null or player.dead:
		return null
	var best: Pickup = null
	var bd := 16.0
	for c in entity_layer.get_children():
		if c is Pickup and c.kind == "gun" and not c.is_queued_for_deletion():
			var d: float = c.center().distance_to(player.center())
			if d < bd:
				bd = d
				best = c
	return best


## What the doctor is standing next to: a gun on the floor or a Sanctuary prop.
func interact_target() -> Node2D:
	if player == null or player.dead:
		return null
	var best: Node2D = nearby_gun()
	var bd: float = 16.0 if best == null else (best as Pickup).center().distance_to(player.center())
	for pr in interactables:
		if not is_instance_valid(pr) or pr.used:
			continue
		var anchor: Vector2 = pr.position + (Vector2(0, 8) if pr.kind == "perk" else Vector2(0, -6))
		var d: float = anchor.distance_to(player.center())
		var reach := 20.0 if pr.kind in ["bench", "cauldron", "font", "perk"] else 14.0
		if d < reach and d < bd + 4.0:
			bd = d
			best = pr
	return best


## Icon, title and description for the HUD prompt.
func interact_info(n: Node2D) -> Dictionary:
	if n is Pickup:
		var full := GameState.guns.size() >= GameState.MAX_GUNS
		return {"icon": n.spr.texture, "title": ("[E] Swap for " if full else "[E] Take ") + n.gun_data["name"],
			"desc": Attachments.gun_summary(n.gun_data), "chain": n.gun_data["slots"]}
	var pr: Prop = n
	match pr.kind:
		"bench":
			return {"icon": Sprites.gun_tex("blunderbuss", Color.BLACK, false), "title": "[E] Gunsmith's Bench",
				"desc": "Rearrange the attachments on your guns, pour potions into their orbs, or scrap a gun for parts."}
		"cauldron":
			return {"icon": Sprites.flask(Color(0.55, 0.9, 0.3)), "title": "[E] Cauldron",
				"desc": "Brew potions from the ingredients in your satchel."}
		"font":
			return {"icon": Sprites.flask(Color(0.6, 0.8, 1.0)), "title": "[E] Healing Font",
				"desc": "Drink the blessed water: restores all your health. The font runs dry after one drink."}
		"perk":
			var p: Dictionary = Perks.DEFS[pr.item["id"]]
			return {"icon": Icons.perk(pr.item["id"]), "title": "[E] Relic: " + p["name"],
				"desc": p["desc"] + "\nPermanent for this run. Taking one relic makes the other two crumble."}
		"shop":
			var it: Dictionary = pr.item
			var price := "   —   %d gold%s" % [it["price"], "" if GameState.gold >= it["price"] else " (not enough gold)"]
			match it["type"]:
				"attachment":
					var d := Attachments.get_def(it["id"])
					return {"icon": Icons.attachment(it["id"]), "title": "[E] Buy " + d["name"] + price,
						"desc": d["desc"] + "\n" + Attachments.describe(it["id"])}
				"gun":
					return {"icon": pr._item_texture(), "title": "[E] Buy " + it["gun"]["name"] + price,
						"desc": Attachments.gun_summary(it["gun"]), "chain": it["gun"]["slots"]}
				"bomb":
					return {"icon": Icons.bomb(), "title": "[E] Buy a Bomb" + price,
						"desc": "Black-powder bomb. Throw with [G]: it bounces, the fuse burns for 2 seconds, then it blasts a big crater through anything — rock, brick and bone. Mind your own beak. You have %d." % GameState.bombs}
				"potion":
					var d: Dictionary = Alchemy.POTIONS[it["id"]]
					return {"icon": pr._item_texture(), "title": "[E] Buy " + d["name"] + price,
						"desc": "Drink: %s\nIn a gun's orb: %s" % [d["desc"], Alchemy.INFUSE[it["id"]]["desc"]]}
	return {}


func interact() -> void:
	var n := interact_target()
	if n == null:
		return
	if n is Pickup:
		_take_gun(n)
		return
	var pr: Prop = n
	match pr.kind:
		"bench", "cauldron":
			open_station.emit(pr.kind)
		"font":
			player.heal(player.max_hp)
			pr.used = true
			GameState.say("The blessed water restores you.", Color(0.7, 0.85, 1.0))
			fx.burst(player.center(), Color(0.7, 0.85, 1.0), 20, 50.0, 0.8, -0.3)
		"perk":
			GameState.add_perk(pr.item["id"])
			player.max_hp = GameState.max_hp
			player.hp = GameState.hp
			GameState.say("Relic taken: " + Perks.DEFS[pr.item["id"]]["name"], Color(0.85, 0.6, 1.0))
			for other in interactables:
				if other.kind == "perk" and not other.used:
					other.used = true
					fx.burst(other.position, Color(0.6, 0.4, 0.8), 12, 40.0, 0.6)
		"shop":
			_buy(pr)


func _buy(pr: Prop) -> void:
	var it: Dictionary = pr.item
	if GameState.gold < it["price"]:
		GameState.say("Not enough gold.", Color(0.8, 0.4, 0.3))
		return
	match it["type"]:
		"bomb":
			GameState.bombs += 1
			GameState.say("Bought a bomb (%d)." % GameState.bombs, UiKit.BRASS)
		"attachment":
			GameState.bag.append(it["id"])
			GameState.say("Bought %s — fit it at the Gunsmith's Bench." % Attachments.get_def(it["id"])["name"], UiKit.BRASS)
		"gun":
			if not GameState.add_gun(it["gun"]):
				GameState.say("You carry 4 guns already. Scrap one at the bench.", Color(0.8, 0.4, 0.3))
				return
			GameState.say("Bought the " + it["gun"]["name"], UiKit.BRASS)
		"potion":
			if not GameState.add_potion(it["id"]):
				GameState.say("Your potion belt is full.", Color(0.8, 0.4, 0.3))
				return
			GameState.say("Bought " + Alchemy.potion_name(it["id"]), UiKit.BRASS)
	GameState.gold -= it["price"]
	pr.used = true
	fx.burst(pr.position + Vector2(0, -10), Color(1.0, 0.85, 0.4), 14, 50.0, 0.6, -0.2)
	GameState.changed.emit()


func _take_gun(pk: Pickup) -> void:
	var g: Dictionary = pk.gun_data
	if GameState.add_gun(g):
		GameState.select_gun(GameState.guns.size() - 1)
		GameState.say("Took the " + g["name"], UiKit.BRASS)
	else:
		# Arsenal full: swap with the gun in hand.
		var old: Dictionary = GameState.gun()
		GameState.guns[GameState.current_gun] = g
		spawn_gun(old, pk.position)
		GameState.say("Swapped for the " + g["name"], UiKit.BRASS)
		GameState.changed.emit()
	fx.burst(pk.center(), Color(1.0, 0.85, 0.5), 10, 40.0, 0.5, -0.2)
	pk.queue_free()


func throw_potion(id: String, origin: Vector2, dir: Vector2, from_player: bool) -> void:
	var d: Dictionary = Alchemy.POTIONS[id]
	var params := {"speed": 210.0, "gravity": 300.0, "damage": 6.0, "life": 3.0, "color": d["color"], "size": 0, "light": 10.0}
	var pr := spawn_projectile(params, origin, dir + Vector2(0, -0.25), from_player)
	pr.potion_id = id


func shatter_potion(id: String, at: Vector2) -> void:
	var d: Dictionary = Alchemy.POTIONS[id]
	var c := Color.html(d["color"])
	world.spawn_blob(int(at.x), int(at.y), d["splash"], d["splash_count"], 4.0 + sqrt(float(d["splash_count"])) * 0.7)
	fx.burst(at, Color(0.7, 0.8, 0.85), 10, 90.0, 0.4)
	fx.burst(at, c, 12, 60.0, 0.6)
	if d.get("ignite", false):
		for k in 6:
			world.ignite_at(int(at.x) + randi_range(-5, 5), int(at.y) + randi_range(-5, 5))
	# Splashing a drinkable potion on yourself still helps a little.
	if player != null and not player.dead and player.center().distance_to(at) < 16.0:
		var dr: Dictionary = d.get("drink", {})
		if dr.has("heal"):
			player.heal(dr["heal"] * 0.5)
		for k in dr.get("status", {}):
			if k != "burning":
				player.effects[k] = maxf(player.effects.get(k, 0.0), dr["status"][k] * 0.5)


func explode(pos: Vector2, radius: int, damage: float, power: int, fire: float, from_player: bool) -> int:
	var killed := world.explode(int(pos.x), int(pos.y), radius, power, fire, 0.18 if radius > 4 else 0.08)
	if radius >= 4:
		fx.burst(pos, Color(1.0, 0.8, 0.4), radius * 2, radius * 14.0, 0.35, 0.2)
		add_flash(pos, radius * 5.0, Color(1.0, 0.7, 0.35), 0.15)
		shake = maxf(shake, radius * 0.45)
	if damage <= 0.0:
		return killed
	var reach := radius + 5.0
	for e in enemies.duplicate():
		var d: float = e.center().distance_to(pos)
		if d < reach:
			var f := 1.0 - d / (reach * 1.3)
			e.take_damage(damage * f, "explosion", (e.center() - pos).normalized() * 140.0 * f)
			if fire > 0.0:
				e.burning = maxf(e.burning, 2.0)
	if player != null and not player.dead:
		var d := player.center().distance_to(pos)
		if d < reach:
			var f := 1.0 - d / (reach * 1.3)
			player.take_damage(damage * f * (0.5 if from_player else 1.0), "explosion", (player.center() - pos).normalized() * 160.0 * f)
	return killed


func nearest_enemy(p: Vector2, max_d: float) -> Enemy:
	var best: Enemy = null
	var bd := max_d
	for e in enemies:
		if e.dead:
			continue
		var d: float = e.center().distance_to(p)
		if d < bd:
			bd = d
			best = e
	return best


func add_light(p: Vector2, radius: float, c: Color, intensity: float) -> void:
	light_list.append([p, radius, c, intensity])


func add_flash(p: Vector2, radius: float, c: Color, t: float) -> void:
	flashes.append([p, radius, c, t, t])


var sim_usec := 0
var sim_frames := 0


func _physics_process(delta: float) -> void:
	world.focus = camera.get_screen_center_position() if camera != null else Vector2.ZERO
	var t0 := Time.get_ticks_usec()
	world.step()
	sim_usec += Time.get_ticks_usec() - t0
	sim_frames += 1
	var n := 0
	while not world.pending_explosions.is_empty() and n < 4:
		var e: Vector2i = world.pending_explosions.pop_front()
		explode(Vector2(e), 9, 30.0, 4, 0.35, false)
		n += 1
	if intro_running():
		camera.position = carriage.position + Vector2(30, -40)
		if Input.is_action_just_pressed("fire") or Input.is_action_just_pressed("fly"):
			carriage.travel = 0.999
	elif player != null and not player.dead and not done:
		var mouse := get_global_mouse_position()
		var target := player.center() + (mouse - player.center()) * 0.22
		camera.position = target
	shake = maxf(0.0, shake - delta * 18.0)
	camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)).round()


func _process(delta: float) -> void:
	for f in flashes:
		f[3] -= delta
		add_light(f[0], f[1], f[2], 1.4 * maxf(f[3], 0.0) / f[4])
	flashes = flashes.filter(func(f): return f[3] > 0.0)
	if surface_y >= 0:
		var cc := camera.get_screen_center_position()
		if cc.y - 140.0 < surface_y:
			for k in 5:
				fx.spawn(Vector2(cc.x + randf_range(-260, 280), cc.y - 140.0), Vector2(-45, 320), Color(0.45, 0.5, 0.65, 0.5), 1.2, FX.RAIN, 1.0)
	for g in world.glow_lights():
		var strength: float = clampf(g[1] / 60.0, 0.25, 1.0)
		add_light(g[0], 40.0 + 50.0 * strength, Color(1.0, 0.55, 0.2), 0.55 + 0.35 * strength)


func complete() -> void:
	if done:
		return
	done = true
	GameState.hp = player.hp
	completed.emit()


func _on_player_died() -> void:
	shake = 6.0
	player_died.emit()
