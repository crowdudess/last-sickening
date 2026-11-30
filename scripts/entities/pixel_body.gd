class_name PixelBody
extends Node2D
## Axis-aligned body that collides with the cell world pixel by pixel.
## `position` is the bottom-center (feet) of the box.

var level: Level
var world: PixelWorld
var vel := Vector2.ZERO
var half_w := 3
var height := 12
var gravity := 420.0
var step_up := 3
var on_floor := false
var hit_wall := false
var in_liquid := false
var flying := false
var ix := 0
var iy := 0
var rem := Vector2.ZERO
var hp := 10.0
var max_hp := 10.0
var dead := false
var burning := 0.0
var flash := 0.0


func place(p: Vector2) -> void:
	ix = int(p.x)
	iy = int(p.y)
	rem = Vector2.ZERO
	position = Vector2(ix, iy)


func center() -> Vector2:
	return Vector2(ix, iy - height / 2)


func rect() -> Rect2:
	return Rect2(ix - half_w, iy - height + 1, half_w * 2 + 1, height)


func collides(px: int, py: int) -> bool:
	for yy in range(py - height + 1, py + 1):
		for xx in range(px - half_w, px + half_w + 1):
			if world.solid_at(xx, yy):
				return true
	return false


func _col_free(x: int, py: int) -> bool:
	for yy in range(py - height + 1, py + 1):
		if world.solid_at(x, yy):
			return false
	return true


func _row_free(y: int, px: int) -> bool:
	for xx in range(px - half_w, px + half_w + 1):
		if world.solid_at(xx, y):
			return false
	return true


func physics_move(delta: float) -> void:
	hit_wall = false
	# Unstick if sand/rubble filled into us.
	if collides(ix, iy):
		for up in range(1, 4):
			if not collides(ix, iy - up):
				iy -= up
				break
		if collides(ix, iy):
			iy -= 1
	in_liquid = world.liquid_at(ix, iy - height / 2)
	if not flying:
		vel.y += gravity * delta * (0.35 if in_liquid else 1.0)
	if in_liquid:
		vel *= pow(0.12, delta)
	vel.y = clampf(vel.y, -400.0, 400.0)
	rem += vel * delta
	var mx := int(rem.x)
	rem.x -= mx
	var my := int(rem.y)
	rem.y -= my
	var dir := signi(mx)
	for s in absi(mx):
		var edge := ix + dir * (half_w + 1)
		if _col_free(edge, iy):
			ix += dir
			continue
		var stepped := false
		if on_floor or flying:
			for up in range(1, step_up + 1):
				if not collides(ix + dir, iy - up):
					ix += dir
					iy -= up
					stepped = true
					break
		if not stepped:
			vel.x = 0.0
			rem.x = 0.0
			hit_wall = true
			break
	on_floor = false
	dir = signi(my)
	for s in absi(my):
		var edge_y := iy + 1 if dir > 0 else iy - height
		if _row_free(edge_y, ix):
			iy += dir
		else:
			if dir > 0:
				on_floor = true
			vel.y = 0.0
			rem.y = 0.0
			break
	if not on_floor and my == 0:
		on_floor = not _row_free(iy + 1, ix)
	if iy > world.H + 40:
		iy = world.H + 40
	position = Vector2(ix, iy)


## Damage from the materials the body is touching. Returns [fire, acid, plague, holy] amounts per second.
func sample_env() -> Array:
	var fire := 0.0
	var acid := 0.0
	var plague := 0.0
	var holy := 0.0
	var pts := [Vector2i(ix, iy), Vector2i(ix, iy - height / 2), Vector2i(ix - half_w, iy - 1), Vector2i(ix + half_w, iy - 1), Vector2i(ix, iy - height + 1)]
	for p in pts:
		var m := world.get_mat(p.x, p.y)
		match m:
			Mat.FIRE: fire += 1.0
			Mat.LAVA: fire += 6.0
			Mat.ACID: acid += 1.0
			Mat.PLAGUE: plague += 1.0
			Mat.MIASMA: plague += 0.6
			Mat.VINEGAR: holy += 1.0
			Mat.WATER, Mat.SEWAGE: burning = 0.0
	return [fire, acid, plague, holy]


func take_damage(_amount: float, _type: String = "", _knock: Vector2 = Vector2.ZERO) -> void:
	pass
