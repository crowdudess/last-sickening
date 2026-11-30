class_name Enemy
extends PixelBody
## Plague monsters. One script, behaviour picked by `type`.

const DEFS := {
	"rat": {"name": "Plague Rat", "hp": 8.0, "speed": 78.0, "half_w": 3, "height": 4, "damage": 5.0, "jump": 150.0,
		"art": ["RAT_A", "RAT_B"], "drops": [["rat_tail", 0.4]], "gold": 2},
	"victim": {"name": "Plague Victim", "hp": 34.0, "speed": 30.0, "half_w": 3, "height": 13, "damage": 12.0, "jump": 175.0,
		"art": ["VICTIM_A", "VICTIM_B"], "drops": [["bone_dust", 0.3], ["garlic", 0.2]], "gold": 6},
	"bloater": {"name": "Bloated Corpse", "hp": 26.0, "speed": 16.0, "half_w": 5, "height": 11, "damage": 0.0, "jump": 0.0,
		"art": ["BLOATER_A", "BLOATER_A"], "drops": [["bloat_gland", 0.7]], "gold": 4},
	"crow": {"name": "Carrion Crow", "hp": 12.0, "speed": 64.0, "half_w": 4, "height": 4, "damage": 6.0, "jump": 0.0, "flying": true,
		"art": ["CROW_A", "CROW_B"], "drops": [["crow_feather", 0.5]], "gold": 3},
	"toad": {"name": "Sewer Toad", "hp": 30.0, "speed": 22.0, "half_w": 4, "height": 8, "damage": 8.0, "jump": 160.0,
		"art": ["TOAD_A", "TOAD_A"], "drops": [["toad_eye", 0.5], ["mercury", 0.15]], "gold": 6},
	"flagellant": {"name": "Flagellant", "hp": 42.0, "speed": 40.0, "half_w": 3, "height": 14, "damage": 14.0, "jump": 180.0,
		"art": ["FLAG_A", "FLAG_B"], "drops": [["wormwood", 0.35], ["vinegar_salts", 0.2]], "gold": 9},
	"risen": {"name": "Risen Dead", "hp": 30.0, "speed": 34.0, "half_w": 3, "height": 13, "damage": 10.0, "jump": 170.0,
		"art": ["RISEN_A", "RISEN_B"], "drops": [["bone_dust", 0.6]], "gold": 5},
}

var type := "rat"
var def: Dictionary
var speed := 40.0
var aware := false
var los_t := 0.0
var attack_cd := 0.0
var wander_t := 0.0
var wander_dir := 1
var facing := 1
var anim_t := 0.0
var fuse := -1.0
var spit_cd := 2.0
var lunge_cd := 1.0
var perched := false
var sprite: Sprite2D
var tex_a: Texture2D
var tex_b: Texture2D


func setup(t: String, depth: int) -> void:
	type = t
	def = DEFS[t]
	var scale_hp := 1.0 + 0.18 * (depth - 1)
	max_hp = def["hp"] * scale_hp
	hp = max_hp
	speed = def["speed"] * randf_range(0.85, 1.15)
	half_w = def["half_w"]
	height = def["height"]
	flying = def.get("flying", false)
	if t == "crow" and randf() < 0.7:
		perched = true
		flying = false
	step_up = 2 if height < 6 else 3
	wander_dir = 1 if randf() < 0.5 else -1


func _ready() -> void:
	var art: Array = def["art"]
	tex_a = Sprites.tex(art[0], Sprites.ART[art[0]])
	tex_b = Sprites.tex(art[1], Sprites.ART[art[1]])
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture = tex_a
	add_child(sprite)


func take_damage(amount: float, type_: String = "", knock: Vector2 = Vector2.ZERO) -> void:
	if dead:
		return
	if type_ == "plague":
		return
	hp -= amount
	flash = 0.1
	vel += knock
	aware = true
	if hp <= 0.0:
		die()


func die() -> void:
	if dead:
		return
	dead = true
	GameState.kills += 1
	var c := center()
	if GameState.has_perk("leech_beak") and level.player != null and not level.player.dead:
		level.player.heal(4.0)
	if GameState.has_perk("exploding_corpses") and type != "bloater":
		level.call_deferred("explode", c, 8, 22.0, 3, 0.2, true)
	if type == "bloater":
		level.world.spawn_blob(int(c.x), int(c.y), Mat.PLAGUE, 70, 9.0)
		level.world.spawn_blob(int(c.x), int(c.y) - 4, Mat.MIASMA, 50, 10.0)
		level.explode(c, 9, 18.0, 2, 0.0, false)
	elif type == "risen":
		level.world.spawn_blob(int(c.x), int(c.y), Mat.BONE, 30, 5.0)
		level.fx.burst(c, Color(0.85, 0.8, 0.7), 14, 90.0, 0.6)
	elif type == "crow":
		level.fx.burst(c, Color(0.05, 0.05, 0.07), 16, 70.0, 1.0, 0.15)
		level.world.spawn_blob(int(c.x), int(c.y), Mat.BLOOD, 4, 2.0)
	else:
		level.world.spawn_blob(int(c.x), int(c.y), Mat.BLOOD, 8 + height, 4.0)
		level.fx.burst(c, Color(0.45, 0.05, 0.05), 10, 80.0, 0.6)
	for dr in def["drops"]:
		if randf() < dr[1]:
			level.spawn_pickup("ingredient", dr[0], 1, c)
	var g: int = int(def["gold"] * (1.5 if GameState.has_perk("greed") else 1.0))
	if g > 0:
		level.spawn_pickup("gold", "", g + randi() % (g + 1), c)
	level.enemies.erase(self)
	queue_free()


func _physics_process(delta: float) -> void:
	if dead or level == null:
		return
	# Sleep while far from the doctor (big levels have hundreds of monsters).
	var f := level.world.focus
	if absf(position.x - f.x) > 460.0 or absf(position.y - f.y) > 340.0:
		aware = false
		return
	var pl := level.player
	attack_cd = maxf(0.0, attack_cd - delta)
	flash = maxf(0.0, flash - delta)
	var to := Vector2.ZERO
	var dist := 9999.0
	if pl != null and not pl.dead:
		to = pl.center() - center()
		dist = to.length()
		los_t -= delta
		if los_t <= 0.0:
			los_t = 0.35 + randf() * 0.2
			if dist < 170.0:
				var sees := level.world.clear_line(Vector2i(center()), Vector2i(pl.center()))
				if sees:
					aware = true
			if dist > 260.0:
				aware = false
	if perched and aware:
		perched = false
		flying = true
		vel = Vector2(randf_range(-30, 30), -60)
		level.fx.burst(center(), Color(0.05, 0.05, 0.07), 6, 40.0, 0.8, 0.1)
	match type:
		"crow":
			if perched:
				vel.x = 0.0
			else:
				_fly_ai(delta, to, dist)
		"flagellant":
			_walk_ai(delta, to, dist)
			lunge_cd -= delta
			if aware and on_floor and lunge_cd <= 0.0 and absf(to.x) < 50.0 and absf(to.y) < 20.0:
				lunge_cd = randf_range(1.4, 2.2)
				vel = Vector2(signf(to.x) * 210.0, -70.0)
				flash = 0.05
		"bloater":
			_walk_ai(delta, to, dist)
			if aware and dist < 18.0 and fuse < 0.0:
				fuse = 0.8
			if fuse >= 0.0:
				fuse -= delta
				flash = 0.05 if int(fuse * 15) % 2 == 0 else 0.0
				if fuse <= 0.0:
					die()
					return
		"toad":
			_toad_ai(delta, to, dist)
		_:
			_walk_ai(delta, to, dist)
	physics_move(delta)
	# Contact damage
	if pl != null and not pl.dead and def["damage"] > 0.0 and attack_cd <= 0.0:
		if rect().grow(1.0).intersects(pl.rect()):
			pl.take_damage(def["damage"], "contact", Vector2(signf(to.x) * 90.0, -60.0))
			attack_cd = 0.7
	_environment(delta)
	_animate(delta)


func _walk_ai(delta: float, to: Vector2, _dist: float) -> void:
	var dir := wander_dir
	var spd := speed * 0.5
	if aware:
		dir = signi(int(to.x)) if absf(to.x) > 2.0 else 0
		spd = speed
	else:
		wander_t -= delta
		if wander_t <= 0.0 or hit_wall:
			wander_t = randf_range(1.0, 3.0)
			wander_dir = -wander_dir if hit_wall else (1 if randf() < 0.5 else -1)
	if dir != 0:
		facing = dir
	vel.x = move_toward(vel.x, dir * spd, 400.0 * delta)
	var jump: float = def["jump"]
	if jump > 0.0 and on_floor:
		if hit_wall or (aware and to.y < -20.0 and randf() < 0.02) or (type == "rat" and aware and randf() < 0.015):
			vel.y = -jump


func _fly_ai(delta: float, to: Vector2, _dist: float) -> void:
	anim_t += delta
	var want: Vector2
	if aware:
		want = to.normalized() * speed + Vector2(0, sin(anim_t * 5.0) * 30.0)
	else:
		wander_t -= delta
		if wander_t <= 0.0 or hit_wall:
			wander_t = randf_range(1.0, 2.5)
			wander_dir = -wander_dir
		want = Vector2(wander_dir * speed * 0.4, sin(anim_t * 2.0) * 15.0)
	vel = vel.lerp(want, clampf(3.0 * delta, 0.0, 1.0))
	if hit_wall:
		vel.y -= 20.0
	if absf(vel.x) > 1.0:
		facing = signi(int(vel.x))


func _toad_ai(delta: float, to: Vector2, dist: float) -> void:
	if aware:
		facing = 1 if to.x > 0 else -1
		vel.x = move_toward(vel.x, 0.0, 300.0 * delta)
		spit_cd -= delta
		if spit_cd <= 0.0 and dist < 200.0:
			spit_cd = randf_range(1.8, 2.8)
			var t := 0.7
			var v := Vector2(to.x / t, to.y / t - 0.5 * 220.0 * t)
			var params := {"speed": v.length(), "gravity": 220.0, "damage": 9.0, "life": 2.5, "spawn_mat": Mat.PLAGUE, "spawn_count": 14, "color": "8aaa30", "size": 2, "light": 14.0}
			level.spawn_projectile(params, center() + Vector2(facing * 4, -2), v, false)
		if on_floor and randf() < 0.01:
			vel = Vector2(facing * speed * 2.0, -def["jump"])
	else:
		_walk_ai(delta, to, dist)


func _environment(delta: float) -> void:
	var env := sample_env()
	if env[0] > 0.0:
		take_damage(env[0] * 16.0 * delta, "fire")
		burning = maxf(burning, 2.0)
	if env[1] > 0.0:
		take_damage(env[1] * 22.0 * delta, "acid")
	if env[3] > 0.0:
		take_damage(env[3] * 18.0 * delta, "holy")
	if burning > 0.0 and not dead:
		burning -= delta
		take_damage(8.0 * delta, "fire")
		if randi() % 3 == 0:
			level.fx.spawn(center() + Vector2(randf_range(-3, 3), randf_range(-3, 3)), Vector2(0, -30), Color(1.0, 0.6, 0.15), 0.4, 0, -0.2)
		if randi() % 40 == 0:
			level.world.ignite_at(ix, iy + 1)


func _animate(delta: float) -> void:
	if dead:
		return
	if absf(vel.x) > 4.0 or flying:
		anim_t += delta * (10.0 if flying else 7.0)
	if perched:
		sprite.texture = Sprites.tex("CROW_PERCH", Sprites.CROW_PERCH)
	else:
		sprite.texture = tex_b if int(anim_t) % 2 == 1 else tex_a
	sprite.flip_h = facing < 0
	var w := sprite.texture.get_width()
	sprite.position = Vector2(-w / 2, -sprite.texture.get_height() + 1)
	modulate = Color(3, 3, 3) if flash > 0.0 else Color(1, 1, 1)
