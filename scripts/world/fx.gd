class_name FX
extends Node2D
## Lightweight pixel particles. Particles carrying a material re-enter the
## simulation where they land (flying debris turns back into sand, water...).

const MAX := 1600
const GRAVITY := 300.0
const RAIN := 254   # material marker: vanishes on impact, never deposits

var world: PixelWorld
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var col := PackedColorArray()
var life := PackedFloat32Array()
var mat := PackedByteArray()
var grav := PackedFloat32Array()


func spawn(p: Vector2, v: Vector2, c: Color, l: float, m: int = 0, g: float = 1.0) -> void:
	if pos.size() >= MAX:
		return
	pos.append(p)
	vel.append(v)
	col.append(c)
	life.append(l)
	mat.append(m)
	grav.append(g)


func burst(p: Vector2, c: Color, n: int, speed: float = 80.0, l: float = 0.5, g: float = 0.6) -> void:
	for k in n:
		var a := randf() * TAU
		spawn(p, Vector2(cos(a), sin(a)) * randf_range(speed * 0.3, speed), c, randf_range(l * 0.5, l), 0, g)


func _remove(k: int) -> void:
	var last := pos.size() - 1
	pos[k] = pos[last]
	vel[k] = vel[last]
	col[k] = col[last]
	life[k] = life[last]
	mat[k] = mat[last]
	grav[k] = grav[last]
	pos.resize(last)
	vel.resize(last)
	col.resize(last)
	life.resize(last)
	mat.resize(last)
	grav.resize(last)


func _physics_process(delta: float) -> void:
	var k := pos.size() - 1
	while k >= 0:
		var l := life[k] - delta
		var p := pos[k]
		var v := vel[k]
		v.y += GRAVITY * grav[k] * delta
		var np := p + v * delta
		var m: int = mat[k]
		var hit := world.get_mat(int(np.x), int(np.y)) != 0 and world.solid_at(int(np.x), int(np.y))
		if m == RAIN:
			if hit or l <= 0.0 or world.liquid_at(int(np.x), int(np.y)):
				_remove(k)
			else:
				pos[k] = np
				vel[k] = v
				life[k] = l
			k -= 1
			continue
		if m != 0 and (hit or world.liquid_at(int(np.x), int(np.y))):
			var px := int(p.x)
			var py := int(p.y)
			if world.get_mat(px, py) == 0:
				world.set_cell(px, py, m)
			_remove(k)
		elif l <= 0.0:
			if m != 0 and world.get_mat(int(p.x), int(p.y)) == 0:
				world.set_cell(int(p.x), int(p.y), m)
			_remove(k)
		elif hit:
			v = v * -0.3
			vel[k] = v
			life[k] = l
		else:
			pos[k] = np
			vel[k] = v
			life[k] = l
		k -= 1
	queue_redraw()


func _draw() -> void:
	for k in pos.size():
		var c := col[k]
		if mat[k] == 0:
			c.a *= clampf(life[k] * 3.0, 0.0, 1.0)
		if mat[k] == RAIN:
			draw_rect(Rect2(pos[k].floor(), Vector2(1, 3)), c)
		else:
			draw_rect(Rect2(pos[k].floor(), Vector2.ONE), c)
