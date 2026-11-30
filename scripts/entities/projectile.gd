class_name Projectile
extends Node2D
## A round in flight. Moves one pixel at a time so it never tunnels through walls.

var level: Level
var p: Dictionary
var vel := Vector2.ZERO
var life := 1.0
var from_player := true
var bounces := 0
var pierce := 0
var payload: Array = []
var color := Color.WHITE
var size := 1
var hit_list: Array = []
var trail: PackedVector2Array = PackedVector2Array()
var potion_id := ""     # thrown flasks
var spit := false       # enemy plague glob
var _sub := 0.0


func setup(lv: Level, params: Dictionary, origin: Vector2, dir: Vector2, player_owned: bool) -> void:
	level = lv
	p = params
	position = origin
	vel = dir.normalized() * float(p.get("speed", 200.0))
	life = float(p.get("life", 1.0))
	from_player = player_owned
	bounces = int(p.get("bounce", 0))
	pierce = int(p.get("pierce", 0))
	color = Color.html(p.get("color", "ffffff"))
	size = int(p.get("size", 1))
	if p.has("infused"):
		color = color.lerp(Color.html(Alchemy.POTIONS[p["infused"]]["color"]), 0.65)
		size = maxi(size, 2)
		if float(p.get("light", 0.0)) < 18.0:
			p["light"] = 18.0


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		_impact(false)
		return
	vel.y += float(p.get("gravity", 0.0)) * delta
	if p.get("homing", false):
		var t := level.nearest_enemy(position, 140.0)
		if t != null:
			var want := (t.center() - position).normalized() * vel.length()
			vel = vel.lerp(want, clampf(6.0 * delta, 0.0, 1.0))
	var dist := vel.length() * delta
	var dir := vel.normalized()
	_sub += dist
	var world := level.world
	var trail_mat: int = p.get("trail", 0)
	var dig: int = p.get("dig", 0)
	while _sub >= 1.0:
		_sub -= 1.0
		var np := position + dir
		var cx := int(np.x)
		var cy := int(np.y)
		if dig > 0:
			world.explode(cx, cy, dig, int(p.get("power", 3)), 0.0, 0.06)
		elif world.solid_at(cx, cy):
			if bounces > 0:
				bounces -= 1
				var bx := world.solid_at(int(position.x + signf(dir.x)), int(position.y))
				var by := world.solid_at(int(position.x), int(position.y + signf(dir.y)))
				if bx or not by:
					vel.x = -vel.x
				if by or not bx:
					vel.y = -vel.y
				vel *= 0.85
				dir = vel.normalized()
				continue
			_impact(true)
			return
		position = np
		if trail_mat != 0 and randi() % 5 == 0 and world.get_mat(cx, cy) == 0:
			world.set_cell(cx, cy, trail_mat, 10 + randi() % 15)
		if _check_hits():
			return
	trail.append(position)
	if trail.size() > 5:
		trail.remove_at(0)
	queue_redraw()


func _check_hits() -> bool:
	if from_player:
		for e in level.enemies:
			if e.dead or hit_list.has(e):
				continue
			if e.rect().grow(1.0).has_point(position):
				_hit_body(e)
				if pierce > 0:
					pierce -= 1
					hit_list.append(e)
				else:
					_impact(true)
					return true
	else:
		var pl := level.player
		if pl != null and not pl.dead and pl.rect().has_point(position):
			_hit_body(pl)
			_impact(true)
			return true
	return false


func _hit_body(b: PixelBody) -> void:
	var dmg: float = p.get("damage", 5.0)
	var holy: float = p.get("holy", 0.0)
	if holy > 0.0 and b is Enemy:
		dmg *= holy
	b.take_damage(dmg, "shot", vel.normalized() * 60.0)
	if p.get("ignite", false):
		b.burning = maxf(b.burning, 3.0)
	if p.has("leech") and from_player and level.player != null:
		level.player.heal(float(p["leech"]))
	level.fx.burst(position, Color(0.6, 0.05, 0.05), 4, 60.0, 0.4)


func _impact(_hit_wall: bool) -> void:
	var world := level.world
	var cx := int(position.x)
	var cy := int(position.y)
	var ex: int = p.get("explode", 0)
	if ex > 0:
		level.explode(position, ex, float(p.get("damage", 0.0)) if ex > 4 else 0.0, int(p.get("power", 1)), float(p.get("fire", 0.0)), from_player)
	var sm: int = p.get("spawn_mat", 0)
	if sm != 0:
		var back := position - vel.normalized() * 2.0
		world.spawn_blob(int(back.x), int(back.y), sm, int(p.get("spawn_count", 1)), 2.0 + sqrt(float(p.get("spawn_count", 1))))
	if potion_id != "":
		level.shatter_potion(potion_id, position - vel.normalized() * 3.0)
	if p.get("ignite", false):
		world.ignite_at(cx, cy)
	if not payload.is_empty():
		var back_dir := -vel.normalized() if _hit_wall else vel.normalized()
		var origin := position - vel.normalized() * 3.0
		for shot in payload:
			level.fire_shot(shot, origin, back_dir.rotated(randf_range(-0.6, 0.6)), from_player)
	level.fx.burst(position, color, 3, 50.0, 0.25)
	queue_free()


func _process(_delta: float) -> void:
	var lr: float = p.get("light", 0.0)
	if lr > 0.0:
		level.add_light(position, lr, color, 0.8)


func _draw() -> void:
	for k in trail.size():
		var a := float(k + 1) / float(trail.size() + 1)
		var c := color
		c.a = a * 0.5
		draw_rect(Rect2((trail[k] - position).floor(), Vector2.ONE), c)
	var s := float(size)
	draw_rect(Rect2(Vector2(-floor(s / 2.0), -floor(s / 2.0)), Vector2(s, s)), color)
	if potion_id != "":
		draw_texture(Sprites.flask(color), Vector2(-3, -3))
