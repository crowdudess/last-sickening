class_name PixelWorld
extends Node2D
## Chunked falling-sand simulation. One cell == one screen pixel.
## Cells are stored as interleaved [material, shade] bytes so the whole buffer
## can be uploaded straight into an RG8 texture; a shader maps it to colors.

const CHUNK := 32
const CSHIFT := 5
const CMASK := 31
const DX4 := [1, -1, 0, 0]
const DY4 := [0, 0, 1, -1]

var W := 0
var H := 0
var CW := 0
var CH := 0
var cells := PackedByteArray()      # 2 bytes per cell: material, shade (0-7)
var life := PackedByteArray()       # lifetime for fire / gas
var stamp := PackedByteArray()      # tick a cell was last updated
var active := PackedByteArray()     # chunks to update this tick
var next_active := PackedByteArray()
var glow := PackedInt32Array()      # emissive cells per chunk (for lighting)
var tick := 0
var dirty := true
var pending_explosions: Array[Vector2i] = []
var fx: FX = null

var kind := PackedByteArray()
var dens := PackedByteArray()
var flam := PackedByteArray()
var hard := PackedByteArray()
var spread := PackedByteArray()
var base_life := PackedByteArray()
var burn_life := PackedByteArray()
var palette := PackedColorArray()   # COUNT * 8 shades

var _image: Image
var _tex: ImageTexture
var _sprite: Sprite2D


func setup(w: int, h: int) -> void:
	W = w
	H = h
	CW = (w + CHUNK - 1) / CHUNK
	CH = (h + CHUNK - 1) / CHUNK
	cells.resize(W * H * 2)
	cells.fill(0)
	life.resize(W * H)
	life.fill(0)
	stamp.resize(W * H)
	stamp.fill(0)
	active.resize(CW * CH)
	active.fill(1)
	next_active.resize(CW * CH)
	next_active.fill(1)
	glow.resize(CW * CH)
	glow.fill(0)
	_build_tables()
	_image = Image.create_from_data(W, H, false, Image.FORMAT_RG8, cells)
	_tex = ImageTexture.create_from_image(_image)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = _tex
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sm := ShaderMaterial.new()
	sm.shader = _make_shader()
	sm.set_shader_parameter("palette", _palette_texture())
	_sprite.material = sm
	add_child(_sprite)


func _build_tables() -> void:
	var n := Mat.COUNT
	kind.resize(n)
	dens.resize(n)
	flam.resize(n)
	hard.resize(n)
	spread.resize(n)
	base_life.resize(n)
	burn_life.resize(n)
	palette.resize(n * 8)
	for m in n:
		var d: Array = Mat.DEFS[m]
		kind[m] = d[1]
		dens[m] = d[2]
		flam[m] = d[3]
		hard[m] = d[4]
		spread[m] = d[5]
		base_life[m] = d[6]
		burn_life[m] = d[7]
		var a := Color.html(d[8])
		var b := Color.html(d[9])
		for s in 8:
			palette[m * 8 + s] = a.lerp(b, s / 7.0)


func _palette_texture() -> ImageTexture:
	# Columns 0-7: shades. Column 8: material kind (for edge shading in the shader).
	var img := Image.create(9, Mat.COUNT, false, Image.FORMAT_RGBA8)
	for m in Mat.COUNT:
		for s in 8:
			img.set_pixel(s, m, palette[m * 8 + s])
		img.set_pixel(8, m, Color(kind[m] / 8.0, 0, 0, 1))
	return ImageTexture.create_from_image(img)


func _make_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D palette : filter_nearest;
int kind_of(int mat) {
	return int(texelFetch(palette, ivec2(8, mat), 0).r * 8.0 + 0.5);
}
void fragment() {
	vec2 d = texture(TEXTURE, UV).rg;
	int m = int(d.r * 255.0 + 0.5);
	int s = int(d.g * 255.0 + 0.5);
	vec4 c = texelFetch(palette, ivec2(s & 7, m), 0);
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	// Rim shading: solids get a lit top edge and a dark outline where exposed.
	vec2 tp = TEXTURE_PIXEL_SIZE;
	int kd = kind_of(m);
	int up = kind_of(int(texture(TEXTURE, UV - vec2(0.0, tp.y)).r * 255.0 + 0.5));
	if (kd == 1 || kd == 2) {
		int dn = kind_of(int(texture(TEXTURE, UV + vec2(0.0, tp.y)).r * 255.0 + 0.5));
		int lf = kind_of(int(texture(TEXTURE, UV - vec2(tp.x, 0.0)).r * 255.0 + 0.5));
		int rt = kind_of(int(texture(TEXTURE, UV + vec2(tp.x, 0.0)).r * 255.0 + 0.5));
		if (up == 0 || up >= 3) { c.rgb *= 1.3; }
		else if (dn == 0 || dn >= 3 || lf == 0 || lf >= 3 || rt == 0 || rt >= 3) { c.rgb *= 0.55; }
	} else if (kd == 3 && (up == 0 || up >= 4)) {
		c.rgb *= 1.3;
		c.a = min(1.0, c.a + 0.1);
	}
	if (m == %d) {
		float f = sin(TIME * 1.7 + px.x * 0.21 + px.y * 0.33) * 0.5 + 0.5;
		c.rgb += vec3(0.18, 0.09, 0.0) * f;
	} else if (m == %d || m == %d || m == %d) {
		float f = sin(TIME * 2.3 + px.x * 0.5 - px.y * 0.4) * 0.5 + 0.5;
		c.rgb += vec3(0.04, 0.07, 0.0) * f;
	}
	COLOR = c;
}
""" % [Mat.LAVA, Mat.PLAGUE, Mat.ACID, Mat.SEWAGE]
	return sh


func _process(_delta: float) -> void:
	if dirty:
		_image.set_data(W, H, false, Image.FORMAT_RG8, cells)
		_tex.update(_image)
		dirty = false


# ---------------------------------------------------------------- access

func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H


func get_mat(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H:
		return Mat.ROCK
	return cells[(y * W + x) * 2]


func solid_at(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= W or y >= H:
		return true
	var k: int = kind[cells[(y * W + x) * 2]]
	return k == Mat.K_STATIC or k == Mat.K_POWDER


func liquid_at(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= W or y >= H:
		return false
	return kind[cells[(y * W + x) * 2]] == Mat.K_LIQUID


func color_of(m: int, shade: int = 4) -> Color:
	return palette[m * 8 + (shade & 7)]


func set_cell(x: int, y: int, m: int, l: int = -1) -> void:
	if x < 0 or y < 0 or x >= W or y >= H:
		return
	set_i(y * W + x, m, l)


func set_i(i: int, m: int, l: int = -1) -> void:
	cells[i * 2] = m
	cells[i * 2 + 1] = randi() & 7
	if l < 0:
		var bl: int = base_life[m]
		l = mini(255, bl + (randi() % (bl / 2 + 1))) if bl > 0 else 0
	life[i] = mini(l, 255)
	_wake(i % W, i / W)
	dirty = true


## Bulk-load a generated level. `shades` may be empty for random shading.
func load_cells(mats: PackedByteArray, shades: PackedByteArray) -> void:
	var has_shades := shades.size() == W * H
	for i in W * H:
		var m: int = mats[i]
		cells[i * 2] = m
		cells[i * 2 + 1] = (shades[i] if has_shades else randi()) & 7
		var bl: int = base_life[m]
		life[i] = bl + (randi() % (bl / 2 + 1)) if bl > 0 else 0
	active.fill(1)
	next_active.fill(1)
	dirty = true


func _wake(x: int, y: int) -> void:
	var cx := x >> CSHIFT
	var cy := y >> CSHIFT
	next_active[cy * CW + cx] = 1
	var lx := x & CMASK
	var ly := y & CMASK
	if lx == 0 and cx > 0:
		next_active[cy * CW + cx - 1] = 1
	elif lx == CMASK and cx < CW - 1:
		next_active[cy * CW + cx + 1] = 1
	if ly == 0 and cy > 0:
		next_active[(cy - 1) * CW + cx] = 1
	elif ly == CMASK and cy < CH - 1:
		next_active[(cy + 1) * CW + cx] = 1


func wake_rect(r: Rect2i) -> void:
	var x0 := clampi(r.position.x, 0, W - 1) >> CSHIFT
	var y0 := clampi(r.position.y, 0, H - 1) >> CSHIFT
	var x1 := clampi(r.end.x, 0, W - 1) >> CSHIFT
	var y1 := clampi(r.end.y, 0, H - 1) >> CSHIFT
	for cy in range(maxi(y0 - 1, 0), mini(y1 + 2, CH)):
		for cx in range(maxi(x0 - 1, 0), mini(x1 + 2, CW)):
			next_active[cy * CW + cx] = 1


func _swap(i: int, j: int, t: int) -> void:
	var a := i * 2
	var b := j * 2
	var m: int = cells[a]
	var s: int = cells[a + 1]
	cells[a] = cells[b]
	cells[a + 1] = cells[b + 1]
	cells[b] = m
	cells[b + 1] = s
	var l: int = life[i]
	life[i] = life[j]
	life[j] = l
	stamp[j] = t
	_wake(i % W, i / W)
	_wake(j % W, j / W)
	dirty = true


# ---------------------------------------------------------------- simulation

func step() -> void:
	tick += 1
	if tick > 255:
		tick = 1
	var t := tick
	var tmp := active
	active = next_active
	next_active = tmp
	next_active.fill(0)
	var lf := (t & 1) == 0
	for cy in range(CH - 1, -1, -1):
		for k in CW:
			var cx: int = k if lf else CW - 1 - k
			var ci := cy * CW + cx
			if active[ci] == 0:
				continue
			glow[ci] = _update_chunk(cx, cy, t, lf)


func _update_chunk(cx: int, cy: int, t: int, lf: bool) -> int:
	var x0 := cx << CSHIFT
	var y0 := cy << CSHIFT
	var x1 := mini(x0 + CHUNK, W)
	var y1 := mini(y0 + CHUNK, H)
	var span := x1 - x0
	var g := 0
	for y in range(y1 - 1, y0 - 1, -1):
		var row := y * W
		for k in span:
			var x: int = x0 + k if lf else x1 - 1 - k
			var i := row + x
			var m: int = cells[i * 2]
			if m == 0:
				continue
			var kd: int = kind[m]
			if kd == Mat.K_STATIC:
				continue
			if stamp[i] == t:
				continue
			stamp[i] = t
			if kd == Mat.K_POWDER:
				_powder(x, y, i, m, t)
			elif kd == Mat.K_LIQUID:
				if m == Mat.LAVA:
					g += 1
				_liquid(x, y, i, m, t)
			elif kd == Mat.K_GAS:
				_gas(x, y, i, m, t)
			else:
				g += 1
				_fire(x, y, i, t)
	return g


func _displaceable(m: int, o: int) -> bool:
	if o == 0:
		return true
	var ko: int = kind[o]
	if ko == Mat.K_STATIC or ko == Mat.K_POWDER:
		return false
	return dens[o] < dens[m]


func _diag(x: int, y: int, i: int, m: int, dx: int, dy: int, t: int) -> bool:
	var nx := x + dx
	var ny := y + dy
	if nx < 0 or nx >= W or ny < 0 or ny >= H:
		return false
	if not _displaceable(m, cells[(y * W + nx) * 2]):
		return false
	var j := ny * W + nx
	if not _displaceable(m, cells[j * 2]):
		return false
	_swap(i, j, t)
	return true


func _powder(x: int, y: int, i: int, m: int, t: int) -> void:
	if y + 1 >= H:
		return
	var b := i + W
	if _displaceable(m, cells[b * 2]):
		_swap(i, b, t)
		return
	var dx := 1 if (randi() & 1) == 1 else -1
	if _diag(x, y, i, m, dx, 1, t):
		return
	_diag(x, y, i, m, -dx, 1, t)


func _liquid(x: int, y: int, i: int, m: int, t: int) -> void:
	if m == Mat.LAVA or m == Mat.ACID or m == Mat.PLAGUE or m == Mat.SEWAGE:
		_react(x, y, i, m)
		if cells[i * 2] != m:
			return
	if y + 1 < H:
		var b := i + W
		if _displaceable(m, cells[b * 2]):
			_swap(i, b, t)
			return
		var dx := 1 if (randi() & 1) == 1 else -1
		if _diag(x, y, i, m, dx, 1, t):
			return
		if _diag(x, y, i, m, -dx, 1, t):
			return
	var sp: int = spread[m]
	var dir := 1 if (randi() & 1) == 1 else -1
	if _flow(x, y, i, m, dir, sp, t):
		return
	_flow(x, y, i, m, -dir, sp, t)


## Sideways spread. Liquid only moves toward a spot where it can fall further,
## so thin films and settled pools come to rest and their chunks go to sleep.
func _flow(x: int, y: int, i: int, m: int, dir: int, sp: int, t: int) -> bool:
	if y + 1 >= H:
		return false
	var nx := x
	for s in sp:
		nx += dir
		if nx < 0 or nx >= W:
			return false
		var j := y * W + nx
		if not _displaceable(m, cells[j * 2]):
			return false
		if _displaceable(m, cells[(j + W) * 2]):
			_swap(i, j, t)
			return true
	return false


func _react(x: int, y: int, i: int, m: int) -> void:
	if m == Mat.LAVA:
		for n in 4:
			var nx: int = x + DX4[n]
			var ny: int = y + DY4[n]
			if nx < 0 or ny < 0 or nx >= W or ny >= H:
				continue
			var j := ny * W + nx
			var o: int = cells[j * 2]
			if o == Mat.WATER or o == Mat.VINEGAR or o == Mat.BLOOD:
				set_i(j, Mat.STEAM)
				set_i(i, Mat.ROCK)
				return
			if flam[o] > 0 and randi() % 100 < flam[o]:
				_ignite(j, nx, ny, o)
	elif m == Mat.ACID:
		if randi() % 5 != 0:
			return
		for n in 4:
			var nx: int = x + DX4[n]
			var ny: int = y + DY4[n]
			if nx < 0 or ny < 0 or nx >= W or ny >= H:
				continue
			var j := ny * W + nx
			var o: int = cells[j * 2]
			if o == 0 or o == Mat.ACID:
				continue
			var ko: int = kind[o]
			if ko == Mat.K_GAS or ko == Mat.K_FIRE or hard[o] > 5:
				continue
			set_i(j, Mat.SMOKE if randi() % 6 == 0 else Mat.AIR)
			if randi() % 3 == 0:
				set_i(i, Mat.AIR)
			return
		_wake(x, y)
	elif m == Mat.SEWAGE:
		if y > 0 and randi() % 2500 == 0 and cells[(i - W) * 2] == 0:
			set_i(i - W, Mat.MIASMA, 60 + randi() % 60)
	elif m == Mat.PLAGUE:
		if y > 0 and randi() % 500 == 0 and cells[(i - W) * 2] == 0:
			set_i(i - W, Mat.MIASMA)
		for n in 4:
			var nx: int = x + DX4[n]
			var ny: int = y + DY4[n]
			if nx < 0 or ny < 0 or nx >= W or ny >= H:
				continue
			var j := ny * W + nx
			if cells[j * 2] == Mat.VINEGAR:
				set_i(i, Mat.WATER)
				set_i(j, Mat.STEAM)
				return


func _gas(x: int, y: int, i: int, m: int, t: int) -> void:
	var l: int = life[i]
	if l <= 1:
		if m == Mat.STEAM and randi() % 4 == 0:
			set_i(i, Mat.WATER)
		else:
			set_i(i, Mat.AIR)
		return
	life[i] = l - 1
	_wake(x, y)
	if y > 0 and randi() % 4 != 0:
		var u := i - W
		if _displaceable(m, cells[u * 2]):
			_swap(i, u, t)
			return
	var dx := 1 if (randi() & 1) == 1 else -1
	if y > 0 and _diag(x, y, i, m, dx, -1, t):
		return
	var nx := x + dx
	if nx >= 0 and nx < W:
		var j := y * W + nx
		if cells[j * 2] == 0:
			_swap(i, j, t)


func _fire(x: int, y: int, i: int, t: int) -> void:
	var l: int = life[i]
	if l <= 1:
		set_i(i, Mat.SMOKE if randi() % 3 == 0 else Mat.AIR)
		return
	life[i] = l - 1
	cells[i * 2 + 1] = clampi((l >> 2) - 2 + (randi() % 4), 0, 7)
	dirty = true
	_wake(x, y)
	for n in 4:
		var nx: int = x + DX4[n]
		var ny: int = y + DY4[n]
		if nx < 0 or ny < 0 or nx >= W or ny >= H:
			continue
		var j := ny * W + nx
		var o: int = cells[j * 2]
		if o == Mat.WATER or o == Mat.VINEGAR:
			if randi() % 3 == 0:
				set_i(j, Mat.STEAM)
			set_i(i, Mat.AIR)
			return
		var f: int = flam[o]
		if f > 0 and randi() % 100 < f:
			_ignite(j, nx, ny, o)
	if y > 0 and randi() % 7 == 0:
		var u := i - W
		if cells[u * 2] == 0:
			if randi() % 4 == 0:
				set_i(u, Mat.SMOKE)
			elif l < 40:
				_swap(i, u, t)


func _ignite(j: int, x: int, y: int, o: int) -> void:
	if o == Mat.GUNPOWDER:
		set_i(j, Mat.FIRE, 8)
		queue_explosion(x, y)
		return
	var bl: int = burn_life[o]
	set_i(j, Mat.FIRE, mini(255, bl + randi() % (bl / 3 + 1)))


func queue_explosion(x: int, y: int) -> void:
	for p in pending_explosions:
		if absi(p.x - x) < 9 and absi(p.y - y) < 9:
			return
	if pending_explosions.size() < 24:
		pending_explosions.append(Vector2i(x, y))


# ---------------------------------------------------------------- effects

## Carve a circle out of the world. Cells harder than `power` survive.
## Returns how many cells were destroyed.
func explode(cx: int, cy: int, r: int, power: int, fire_chance: float = 0.0, debris: float = 0.15) -> int:
	var r2 := r * r
	var killed := 0
	for dy in range(-r, r + 1):
		var y := cy + dy
		if y < 0 or y >= H:
			continue
		for dx in range(-r, r + 1):
			var d2 := dx * dx + dy * dy
			if d2 > r2:
				continue
			var x := cx + dx
			if x < 0 or x >= W:
				continue
			var i := y * W + x
			var m: int = cells[i * 2]
			if m == 0:
				if fire_chance > 0.0 and randf() < fire_chance * 0.5:
					set_i(i, Mat.FIRE, 6 + randi() % 14)
				continue
			if hard[m] > power:
				continue
			if d2 * 10 > r2 * 7 and randi() % 3 == 0:
				continue
			if m == Mat.GUNPOWDER:
				queue_explosion(x, y)
			if fx != null and randf() < debris:
				var dep := m
				var km: int = kind[m]
				if km == Mat.K_STATIC:
					if m == Mat.OSSUARY:
						dep = Mat.BONE
					elif hard[m] >= 3:
						dep = Mat.GRAVEL
					else:
						dep = Mat.SAND if m == Mat.EARTH else 0
				elif km == Mat.K_GAS or km == Mat.K_FIRE:
					dep = 0
				var dir := Vector2(dx, dy)
				dir = dir.normalized() if dir.length_squared() > 0.0 else Vector2.UP
				fx.spawn(Vector2(x, y), dir * randf_range(50, 170) + Vector2(0, -50), color_of(m, cells[i * 2 + 1]), randf_range(0.5, 1.6), dep)
			killed += 1
			if fire_chance > 0.0 and randf() < fire_chance:
				set_i(i, Mat.FIRE, 10 + randi() % 30)
			else:
				set_i(i, Mat.AIR)
	return killed


## Scatter `count` cells of a material in a disc, only into empty/gas cells.
func spawn_blob(cx: int, cy: int, m: int, count: int, radius: float) -> void:
	for n in count:
		var a := randf() * TAU
		var d := sqrt(randf()) * radius
		var x := cx + int(round(cos(a) * d))
		var y := cy + int(round(sin(a) * d))
		if not in_bounds(x, y):
			continue
		var o := get_mat(x, y)
		if o == 0 or kind[o] == Mat.K_GAS:
			set_cell(x, y, m)


func ignite_at(x: int, y: int) -> void:
	if not in_bounds(x, y):
		return
	var o := get_mat(x, y)
	if o == 0:
		set_cell(x, y, Mat.FIRE, 20 + randi() % 20)
	elif flam[o] > 0:
		_ignite(y * W + x, x, y, o)


## Bresenham line-of-sight through solid cells.
func clear_line(a: Vector2i, b: Vector2i) -> bool:
	var x0 := a.x
	var y0 := a.y
	var dx := absi(b.x - x0)
	var dy := -absi(b.y - y0)
	var sx := 1 if x0 < b.x else -1
	var sy := 1 if y0 < b.y else -1
	var err := dx + dy
	var guard := 0
	while guard < 2000:
		guard += 1
		if solid_at(x0, y0):
			return false
		if x0 == b.x and y0 == b.y:
			return true
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy
	return true


func glow_lights() -> Array:
	## Returns [world_pos, strength] for chunks with emissive cells.
	var out := []
	for ci in glow.size():
		var g: int = glow[ci]
		if g > 3:
			var cx := ci % CW
			var cy := ci / CW
			out.append([Vector2(cx * CHUNK + CHUNK / 2, cy * CHUNK + CHUNK / 2), g])
	return out
