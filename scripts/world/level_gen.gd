class_name LevelGen
extends RefCounted
## Procedural cave generation. Builds a material buffer, then hands it to the world.

static func generate(world: PixelWorld, depth: int, rng: RandomNumberGenerator) -> Dictionary:
	var W := world.W
	var H := world.H
	var N := W * H
	var mats := PackedByteArray()
	mats.resize(N)

	var cave := _noise_bytes(rng.randi(), W, H, 0.011, 4, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	var matn := _noise_bytes(rng.randi(), W, H, 0.02, 3, FastNoiseLite.TYPE_SIMPLEX)
	var grain := _noise_bytes(rng.randi(), W, H, 0.12, 2, FastNoiseLite.TYPE_VALUE)

	var rock_bias := clampi(90 + depth * 18, 90, 200)
	var threshold := 148 - mini(depth, 5) * 2
	for y in H:
		var row := y * W
		for x in W:
			var i := row + x
			var v: int = cave[i]
			if v > threshold:
				mats[i] = Mat.AIR
			else:
				mats[i] = Mat.ROCK if matn[i] < rock_bias else Mat.EARTH

	# Guaranteed winding path from spawn to the exit.
	var spawn := Vector2i(40, 50)
	var exit := Vector2i(W - 50, H - 50)
	var pts: Array[Vector2i] = [spawn]
	var legs := 5
	for k in range(1, legs):
		var t := float(k) / legs
		pts.append(Vector2i(int(lerpf(spawn.x, exit.x, t)) + rng.randi_range(-60, 60), rng.randi_range(60, H - 60)))
	pts.append(exit)
	for k in pts.size() - 1:
		var a := Vector2(pts[k])
		var b := Vector2(pts[k + 1])
		var steps := int(a.distance_to(b) / 3.0)
		for s in steps:
			var p := a.lerp(b, float(s) / steps)
			p += Vector2(sin(s * 0.13 + k) * 14.0, cos(s * 0.09 + k * 2.0) * 10.0)
			_disc(mats, W, H, int(p.x), int(p.y), rng.randi_range(9, 13), Mat.AIR)

	_disc(mats, W, H, spawn.x, spawn.y, 20, Mat.AIR)
	_disc(mats, W, H, exit.x, exit.y, 22, Mat.AIR)
	_fill_rect(mats, W, H, Rect2i(spawn.x - 18, spawn.y + 10, 36, 5), Mat.EARTH)
	_fill_rect(mats, W, H, Rect2i(exit.x - 20, exit.y + 12, 40, 5), Mat.BRICK)

	# Crypt rooms deeper down.
	var crypts := 0 if depth < 2 else rng.randi_range(1, 2 + depth / 2)
	var crypt_spots: Array[Vector2i] = []
	for c in crypts:
		var rw := rng.randi_range(36, 60)
		var rh := rng.randi_range(24, 34)
		var rx := rng.randi_range(80, W - 80 - rw)
		var ry := rng.randi_range(60, H - 40 - rh)
		_fill_rect(mats, W, H, Rect2i(rx, ry, rw, rh), Mat.BRICK)
		_fill_rect(mats, W, H, Rect2i(rx + 3, ry + 3, rw - 6, rh - 6), Mat.AIR)
		_fill_rect(mats, W, H, Rect2i(rx, ry + rh - 15, 3, 11), Mat.AIR)
		_fill_rect(mats, W, H, Rect2i(rx + rw - 3, ry + rh - 15, 3, 11), Mat.AIR)
		crypt_spots.append(Vector2i(rx + rw / 2, ry + rh - 4))

	# Material pockets buried in the rock: liquids and powders that spill when broken.
	var pocket_table := [[Mat.WATER, 30], [Mat.SAND, 22], [Mat.PLAGUE, 16], [Mat.OIL, 10], [Mat.GRAVEL, 10]]
	if depth >= 2:
		pocket_table.append([Mat.GUNPOWDER, 7])
		pocket_table.append([Mat.LAVA, 6 + depth])
	if depth >= 3:
		pocket_table.append([Mat.ACID, 5])
	var pockets := 30 + depth * 4
	for k in pockets:
		var x := rng.randi_range(10, W - 10)
		var y := rng.randi_range(10, H - 10)
		if mats[y * W + x] == Mat.AIR:
			continue
		var m: int = _weighted(pocket_table, rng)
		var r := rng.randi_range(4, 11)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy * 2 > r * r:
					continue
				var xx := x + dx
				var yy := y + dy
				if xx < 0 or yy < 0 or xx >= W or yy >= H:
					continue
				var j := yy * W + xx
				var o: int = mats[j]
				if o == Mat.ROCK or o == Mat.EARTH:
					mats[j] = m

	# Wooden scaffolding spanning cave gaps.
	var beams := 14 + rng.randi_range(0, 8)
	var lanterns: Array[Vector2] = []
	for k in beams * 4:
		if beams <= 0:
			break
		var x := rng.randi_range(20, W - 20)
		var y := rng.randi_range(20, H - 20)
		if mats[y * W + x] != Mat.AIR:
			continue
		var l := x
		while l > 0 and mats[y * W + l] == Mat.AIR and x - l < 90:
			l -= 1
		var r := x
		while r < W - 1 and mats[y * W + r] == Mat.AIR and r - x < 90:
			r += 1
		if mats[y * W + l] == Mat.AIR or mats[y * W + r] == Mat.AIR or r - l < 16:
			continue
		for xx in range(l, r + 1):
			for t in 3:
				var j := (y + t) * W + xx
				if y + t < H and mats[j] == Mat.AIR:
					mats[j] = Mat.WOOD
		# support posts
		for post in [l + 4, r - 4]:
			var yy := y + 3
			while yy < H and mats[yy * W + post] == Mat.AIR and yy - y < 60:
				mats[yy * W + post] = Mat.WOOD
				mats[yy * W + post + 1] = Mat.WOOD
				yy += 1
		if rng.randf() < 0.6:
			lanterns.append(Vector2((l + r) / 2, y + 10))
		beams -= 1

	# Moss / growth on upward-facing earth.
	for y in range(1, H):
		var row := y * W
		for x in W:
			var i := row + x
			if mats[i] == Mat.EARTH and mats[i - W] == Mat.AIR:
				mats[i] = Mat.MOSS
				if y + 1 < H and mats[i + W] == Mat.EARTH and grain[i] > 128:
					mats[i + W] = Mat.MOSS

	# Clear the spawn & exit again so pockets/beams can't block them.
	_disc(mats, W, H, spawn.x, spawn.y, 12, Mat.AIR)
	_disc(mats, W, H, exit.x, exit.y, 12, Mat.AIR)

	world.load_cells(mats, _shades(grain))

	# Free-floating pools that settle on the first ticks.
	for k in 6 + depth:
		var p := _floor_spot(mats, W, H, rng, 6)
		if p.x < 0:
			continue
		var m: int = [Mat.WATER, Mat.WATER, Mat.PLAGUE, Mat.OIL, Mat.SAND][rng.randi() % 5]
		world.spawn_blob(p.x, p.y - 5, m, 90, 7.0)

	# Spawn points for monsters & loot.
	var enemy_spots: Array[Vector2i] = []
	for k in 12 + depth * 4:
		var p := _floor_spot(mats, W, H, rng, 14)
		if p.x >= 0 and Vector2(p).distance_to(Vector2(spawn)) > 110.0:
			enemy_spots.append(p)
	var item_spots: Array[Vector2i] = []
	for k in 16:
		var p := _floor_spot(mats, W, H, rng, 6)
		if p.x >= 0:
			item_spots.append(p)
	return {
		"spawn": Vector2(spawn.x, spawn.y + 9),
		"exit": Vector2(exit.x, exit.y + 4),
		"enemies": enemy_spots,
		"items": item_spots,
		"crypts": crypt_spots,
		"lanterns": lanterns,
	}


static func _noise_bytes(seed_: int, w: int, h: int, freq: float, octaves: int, type: int) -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.noise_type = type
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	var img := n.get_image(w, h, false, false, true)
	img.convert(Image.FORMAT_L8)
	return img.get_data()


static func _shades(grain: PackedByteArray) -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(grain.size())
	for i in grain.size():
		s[i] = clampi((grain[i] >> 5) + (randi() % 3) - 1, 0, 7)
	return s


static func _disc(mats: PackedByteArray, W: int, H: int, cx: int, cy: int, r: int, m: int) -> void:
	for dy in range(-r, r + 1):
		var y := cy + dy
		if y < 0 or y >= H:
			continue
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > r * r:
				continue
			var x := cx + dx
			if x < 0 or x >= W:
				continue
			mats[y * W + x] = m


static func _fill_rect(mats: PackedByteArray, W: int, H: int, r: Rect2i, m: int) -> void:
	for y in range(maxi(r.position.y, 0), mini(r.end.y, H)):
		for x in range(maxi(r.position.x, 0), mini(r.end.x, W)):
			mats[y * W + x] = m


static func _weighted(table: Array, rng: RandomNumberGenerator) -> int:
	var total := 0
	for e in table:
		total += e[1]
	var r := rng.randi() % total
	for e in table:
		r -= e[1]
		if r < 0:
			return e[0]
	return table[0][0]


## Random air cell standing on solid ground with `clear` cells of headroom.
static func _floor_spot(mats: PackedByteArray, W: int, H: int, rng: RandomNumberGenerator, clear: int) -> Vector2i:
	for attempt in 30:
		var x := rng.randi_range(12, W - 12)
		var y := rng.randi_range(12, H - 12)
		if mats[y * W + x] != Mat.AIR:
			continue
		while y + 1 < H and mats[(y + 1) * W + x] == Mat.AIR:
			y += 1
		if y + 1 >= H:
			continue
		var ok := true
		for c in clear:
			if y - c < 0 or mats[(y - c) * W + x] != Mat.AIR or mats[(y - c) * W + x - 3] != Mat.AIR or mats[(y - c) * W + x + 3] != Mat.AIR:
				ok = false
				break
		if ok:
			return Vector2i(x, y)
	return Vector2i(-1, -1)
