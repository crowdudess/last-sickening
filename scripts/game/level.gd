class_name Level
extends Node2D
## One depth of the plague pits: world, monsters, loot, lights, camera.

signal completed
signal player_died

const WORLD_W := 768
const WORLD_H := 512

var depth := 1
var world: PixelWorld
var fx: FX
var player: Player
var camera: Camera2D
var enemies: Array = []
var light_list: Array = []
var flashes: Array = []
var shake := 0.0
var done := false
var rng := RandomNumberGenerator.new()
var overlay: LightOverlay
var entity_layer: Node2D
var proj_layer: Node2D


func build(d: int) -> void:
	depth = d
	rng.seed = hash(GameState.seed_base + d * 7919)
	add_child(_make_backdrop())
	world = PixelWorld.new()
	add_child(world)
	world.setup(WORLD_W, WORLD_H)
	entity_layer = Node2D.new()
	add_child(entity_layer)
	proj_layer = Node2D.new()
	add_child(proj_layer)
	fx = FX.new()
	fx.world = world
	world.fx = fx
	add_child(fx)

	var info := LevelGen.generate(world, depth, rng)

	player = Player.new()
	player.level = self
	player.world = world
	player.place(info["spawn"])
	player.died.connect(_on_player_died)
	entity_layer.add_child(player)

	var ex := Prop.new()
	ex.kind = "exit"
	ex.level = self
	ex.position = info["exit"]
	add_child(ex)
	for lp in info["lanterns"]:
		var ln := Prop.new()
		ln.kind = "lantern"
		ln.level = self
		ln.position = lp
		add_child(ln)

	var types := [["rat", 30], ["ghoul", 28], ["bat", 18], ["bloater", 14]]
	if depth >= 2:
		types.append(["toad", 14])
	for spot in info["enemies"]:
		var t: String = _weighted(types)
		var count := 1
		if t == "rat" and rng.randf() < 0.5:
			count = rng.randi_range(2, 4)
		for c in count:
			spawn_enemy(t, Vector2(spot) + Vector2(c * 5, 0))

	var ing_pool := ["garlic", "wormwood", "sulfur", "mercury", "vinegar_salts", "ember_moss", "mandrake"]
	var items: Array = info["items"]
	for k in items.size():
		var p: Vector2 = Vector2(items[k])
		if k < 2:
			spawn_pickup("attachment", Attachments.random_id(rng), 1, p)
		elif k < 3:
			spawn_pickup("potion", ["theriac", "four_thieves", "quicksilver", "greek_fire_flask"][rng.randi() % 4], 1, p)
		elif k < 11:
			spawn_pickup("ingredient", ing_pool[rng.randi() % ing_pool.size()], 1, p)
		else:
			spawn_pickup("gold", "", rng.randi_range(5, 15) + depth * 2, p)
	for cp in info["crypts"]:
		spawn_pickup("attachment", Attachments.random_id(rng), 1, Vector2(cp))

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = WORLD_W
	camera.limit_bottom = WORLD_H
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	add_child(camera)
	camera.position = player.center()
	camera.reset_smoothing()

	overlay = LightOverlay.new()
	overlay.level = self
	var a := clampf(0.2 - depth * 0.015, 0.1, 0.2)
	overlay.ambient = Color(a, a * 0.97, a * 1.1)
	add_child(overlay)

	# Let pockets & pools settle a little before the doctor arrives.
	for k in 20:
		world.step()


func _make_backdrop() -> Sprite2D:
	var w := WORLD_W / 2
	var h := WORLD_H / 2
	var n := FastNoiseLite.new()
	n.seed = rng.randi()
	n.frequency = 0.04
	n.fractal_octaves = 3
	var img := n.get_image(w, h, false, false, true)
	img.convert(Image.FORMAT_RGBA8)
	var dark := Color("09080c")
	var lite := Color("15131a")
	for y in h:
		for x in w:
			var v := img.get_pixel(x, y).r
			v = floor(v * 4.0) / 4.0
			img.set_pixel(x, y, dark.lerp(lite, v))
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = false
	s.scale = Vector2(2, 2)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s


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


func explode(pos: Vector2, radius: int, damage: float, power: int, fire: float, from_player: bool) -> void:
	world.explode(int(pos.x), int(pos.y), radius, power, fire, 0.18 if radius > 4 else 0.08)
	if radius >= 4:
		fx.burst(pos, Color(1.0, 0.8, 0.4), radius * 2, radius * 14.0, 0.35, 0.2)
		add_flash(pos, radius * 5.0, Color(1.0, 0.7, 0.35), 0.15)
		shake = maxf(shake, radius * 0.45)
	if damage <= 0.0:
		return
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
	var t0 := Time.get_ticks_usec()
	world.step()
	sim_usec += Time.get_ticks_usec() - t0
	sim_frames += 1
	var n := 0
	while not world.pending_explosions.is_empty() and n < 4:
		var e: Vector2i = world.pending_explosions.pop_front()
		explode(Vector2(e), 9, 30.0, 4, 0.35, false)
		n += 1
	if player != null and not player.dead and not done:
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
