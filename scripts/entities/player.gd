class_name Player
extends PixelBody
## The plague doctor.

signal died

const SPEED := 72.0
const JUMP := 150.0
const FLY_ACCEL := 520.0
const FLY_MAX := 95.0

var gun := Gun.new()
var flight := 1.0
var effects := {}     # status name -> seconds remaining
var invuln := 0.0
var facing := 1
var aim := Vector2.RIGHT
var anim_t := 0.0
var body_sprite: Sprite2D
var gun_sprite: Sprite2D
var throw_cd := 0.0
var frozen := false   # sitting in the carriage during the intro


func _ready() -> void:
	half_w = 3
	height = 14
	gravity = 400.0
	step_up = 3
	max_hp = GameState.max_hp
	hp = GameState.hp
	gun.ether = gun.ether_max()
	body_sprite = Sprite2D.new()
	body_sprite.texture = Sprites.tex("doctor_a", Sprites.DOCTOR_A)
	body_sprite.centered = false
	add_child(body_sprite)
	gun_sprite = Sprite2D.new()
	gun_sprite.texture = Sprites.tex("gun", Sprites.GUN)
	gun_sprite.offset = Vector2(0, -2)
	gun_sprite.centered = false
	add_child(gun_sprite)


func has_effect(n: String) -> bool:
	return effects.get(n, 0.0) > 0.0


func heal(n: float) -> void:
	hp = minf(max_hp, hp + n)
	GameState.hp = hp


func take_damage(amount: float, type: String = "", knock: Vector2 = Vector2.ZERO) -> void:
	if dead or frozen:
		return
	if (type == "plague") and has_effect("ward"):
		return
	if (type == "fire") and has_effect("fireproof"):
		return
	if type == "contact":
		if invuln > 0.0:
			return
		invuln = 0.6
	hp -= amount
	flash = 0.12
	vel += knock
	GameState.hp = maxf(hp, 0.0)
	if amount >= 4.0:
		level.fx.burst(center(), Color(0.55, 0.05, 0.05), int(clampf(amount / 2.0, 2, 10)), 60.0, 0.5)
		level.world.spawn_blob(ix, iy - 4, Mat.BLOOD, int(amount / 6.0), 3.0)
	if hp <= 0.0:
		dead = true
		GameState.hp = 0.0
		level.fx.burst(center(), Color(0.1, 0.1, 0.12), 40, 120.0, 1.2)
		level.world.spawn_blob(ix, iy - 6, Mat.BLOOD, 40, 6.0)
		visible = false
		died.emit()


func _physics_process(delta: float) -> void:
	if dead or level == null:
		return
	visible = not frozen
	if frozen:
		return
	for k in effects.keys():
		effects[k] -= delta
		if effects[k] <= 0.0:
			effects.erase(k)
	invuln = maxf(0.0, invuln - delta)
	throw_cd = maxf(0.0, throw_cd - delta)
	flash = maxf(0.0, flash - delta)

	var speed := SPEED * (1.5 if has_effect("haste") else 1.0)
	var mv := Input.get_axis("move_left", "move_right")
	var accel := 900.0 if on_floor else 520.0
	vel.x = move_toward(vel.x, mv * speed, accel * delta)
	var up_held := Input.is_action_pressed("fly")
	if Input.is_action_just_pressed("fly") and on_floor:
		vel.y = -JUMP
	elif up_held and not on_floor and vel.y > -FLY_MAX * 0.5 and (flight > 0.0 or has_effect("flight")):
		vel.y = maxf(vel.y - FLY_ACCEL * delta, -FLY_MAX)
		if not has_effect("flight"):
			flight = maxf(0.0, flight - delta * 0.42)
		if randi() % 3 == 0:
			level.fx.spawn(Vector2(ix + randi_range(-3, 3), iy), Vector2(randf_range(-10, 10), 30), Color(0.3, 0.3, 0.35, 0.6), 0.4, 0, 0.0)
	if Input.is_action_pressed("move_down") and not on_floor:
		vel.y += 300.0 * delta
	if on_floor:
		flight = minf(1.0, flight + delta * 1.2)
	if in_liquid and up_held:
		vel.y = maxf(vel.y - 500.0 * delta, -70.0)
	physics_move(delta)

	# Aim & gun
	var mouse := get_global_mouse_position()
	aim = (mouse - center()).normalized()
	if absf(mouse.x - ix) > 1.0:
		facing = 1 if mouse.x > ix else -1
	var regen := 3.0 if has_effect("ether") else 1.0
	gun.update(delta, regen)
	if Input.is_action_pressed("fire") and gun.ready_to_fire():
		var shots := gun.cast(2.0 if has_effect("wrath") else 1.0)
		var muzzle := center() + Vector2(0, 1) + aim * 7.0
		for s in shots:
			level.fire_shot(s, muzzle, aim, true)
		if not shots.is_empty():
			vel -= aim * 12.0
			level.add_flash(muzzle, 26.0, Color(1.0, 0.85, 0.5), 0.06)
		GameState.changed.emit()

	# Potions
	for n in 4:
		if Input.is_action_just_pressed("belt_%d" % (n + 1)):
			GameState.selected_potion = n
			GameState.changed.emit()
	if Input.is_action_just_pressed("drink"):
		var id := GameState.take_selected_potion()
		if id != "":
			drink(id)
	if Input.is_action_just_pressed("throw") and throw_cd <= 0.0:
		var id := GameState.take_selected_potion()
		if id != "":
			throw_cd = 0.4
			level.throw_potion(id, center() + aim * 5.0, aim, true)

	_environment(delta)
	_animate(delta)


func _environment(delta: float) -> void:
	var env := sample_env()
	if env[0] > 0.0:
		take_damage(env[0] * 14.0 * delta, "fire")
		if not has_effect("fireproof"):
			burning = maxf(burning, 1.5)
	if env[1] > 0.0:
		take_damage(env[1] * 22.0 * delta, "acid")
	if env[2] > 0.0:
		take_damage(env[2] * 9.0 * delta, "plague")
	if burning > 0.0:
		burning -= delta
		if has_effect("fireproof") or in_liquid:
			burning = 0.0
		else:
			take_damage(7.0 * delta, "fire")
			if randi() % 3 == 0:
				level.fx.spawn(center() + Vector2(randf_range(-3, 3), randf_range(-5, 5)), Vector2(0, -30), Color(1.0, 0.6, 0.15), 0.4, 0, -0.2)
	if has_effect("regen"):
		heal(2.5 * delta)


func drink(id: String) -> void:
	var d: Dictionary = Alchemy.POTIONS.get(id, {})
	var e: Dictionary = d.get("drink", {})
	GameState.say("Drank " + Alchemy.potion_name(id), Color.html(d.get("color", "ffffff")))
	if e.has("max_hp"):
		max_hp += e["max_hp"]
		GameState.max_hp = max_hp
	if e.has("heal"):
		heal(e["heal"])
	if e.has("hurt"):
		take_damage(e["hurt"], "poison")
	var st: Dictionary = e.get("status", {})
	for k in st:
		if k == "burning":
			burning = st[k]
		else:
			effects[k] = maxf(effects.get(k, 0.0), st[k])
	level.fx.burst(center(), Color.html(d.get("color", "ffffff")), 14, 50.0, 0.6, -0.3)
	GameState.changed.emit()


func _animate(delta: float) -> void:
	var moving := absf(vel.x) > 5.0 and on_floor
	if moving:
		anim_t += delta * 8.0
	var frame_b := moving and int(anim_t) % 2 == 1
	body_sprite.texture = Sprites.tex("doctor_b", Sprites.DOCTOR_B) if frame_b else Sprites.tex("doctor_a", Sprites.DOCTOR_A)
	body_sprite.flip_h = facing < 0
	var bw := body_sprite.texture.get_width()
	body_sprite.position = Vector2(-bw / 2 - (1 if facing < 0 else -1), -height - 1)
	var bob := 1.0 if frame_b else 0.0
	gun_sprite.position = Vector2(0, -height / 2 + 1 + bob)
	gun_sprite.rotation = aim.angle()
	gun_sprite.flip_v = aim.x < 0
	gun_sprite.offset = Vector2(1, -2 if aim.x >= 0 else -3)
	var m := Color(1, 1, 1)
	if flash > 0.0:
		m = Color(3, 2, 2)
	elif invuln > 0.0 and int(invuln * 20) % 2 == 0:
		m = Color(1, 1, 1, 0.5)
	modulate = m


func _process(_delta: float) -> void:
	if dead or level == null or frozen:
		return
	level.add_light(center(), 125.0, Color(1.0, 0.92, 0.78), 1.0)
	level.add_light(center() + aim * 6.0, 18.0, Color(0.6, 1.0, 0.3), 0.45)
