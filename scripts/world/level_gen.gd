class_name LevelGen
extends RefCounted
## Procedural level generation. Each depth belongs to a biome:
##   depth 1-2  The Sewers     brick vaults with sewage channels (depth 1 starts on the street)
##   depth 3-4  The Catacombs  skull-lined corridors, ossuary halls, coffins, stairways
##   depth 5+   The Plague Pits raw caves with lava and ichor
## The level always runs from the top (spawn) down to the bottom (exit).

const SURFACE_Y := 100

const SKULL_TILE := [
	"25666520",
	"56777650",
	"60770670",
	"67777760",
	"36707630",
	"05676500",
	"34444443",
	"23333332",
]

var W := 0
var H := 0
var depth := 1
var biome := "sewers"
var rng: RandomNumberGenerator
var mats := PackedByteArray()
var grain := PackedByteArray()
var spawn := Vector2i(40, 50)
var exit := Vector2i(600, 680)
var surface_y := -1
var carriage := Vector2(-1, -1)
var torches: Array[Vector2] = []
var candles: Array[Vector2] = []
var lanterns: Array[Vector2] = []
var crypts: Array[Vector2i] = []
var perches: Array[Vector2i] = []
var armories: Array[Vector2i] = []
var armory_guns: Array[Vector2i] = []


static func biome_of(d: int) -> String:
	if d <= 2:
		return "sewers"
	if d <= 4:
		return "catacombs"
	return "pits"


static func biome_title(b: String) -> String:
	match b:
		"hub": return "The Sanctuary"
		"sewers": return "The Sewers"
		"catacombs": return "The Catacombs"
	return "The Plague Pits"


static func monster_table(b: String, d: int) -> Array:
	match b:
		"sewers":
			var t := [["rat", 40], ["victim", 22], ["toad", 12], ["bloater", 12], ["crow", 4]]
			if d >= 2:
				t.append(["flagellant", 10])
			return t
		"catacombs":
			return [["risen", 32], ["victim", 14], ["rat", 14], ["flagellant", 14], ["bloater", 10], ["crow", 6]]
	return [["rat", 18], ["victim", 16], ["crow", 12], ["bloater", 14], ["toad", 12], ["flagellant", 14], ["risen", 14]]


const HUB_W := 760
const HUB_H := 300


## The Sanctuary between depths: a candlelit chapel with the gunsmith's bench,
## cauldron, healing font, shop pedestals, relic shrine and the way down.
static func generate_hub(world: PixelWorld, r: RandomNumberGenerator) -> Dictionary:
	var g := LevelGen.new()
	return g._run_hub(world, r)


func _run_hub(world: PixelWorld, r: RandomNumberGenerator) -> Dictionary:
	W = world.W
	H = world.H
	rng = r
	biome = "hub"
	mats.resize(W * H)
	grain = _noise_bytes(rng.randi(), 0.12, 2, FastNoiseLite.TYPE_VALUE)
	_base_rock(255, 140)
	var fy := 200
	_vault(14, W - 14, fy, 140, Mat.BRICK, 8, 60)
	# Floor of cobbles.
	_fill_rect(Rect2i(14, fy + 1, W - 28, 4), Mat.COBBLE)
	spawn = Vector2i(44, fy)
	exit = Vector2i(W - 40, fy)
	var info := {}
	# Workstations on the left.
	info["bench"] = Vector2(100, fy)
	info["cauldron"] = Vector2(150, fy)
	# Healing font: a stone basin full of clear water.
	var fx := 215
	_fill_rect(Rect2i(fx - 12, fy - 7, 25, 8), Mat.COBBLE)
	_fill_rect(Rect2i(fx - 10, fy - 7, 21, 6), Mat.AIR)
	info["font"] = Vector2(fx, fy - 8)
	# Shop: six pedestals.
	var shop: Array = []
	for k in 6:
		var px := 290 + k * 44
		_fill_rect(Rect2i(px - 6, fy - 5, 13, 6), Mat.BRICK)
		shop.append(Vector2(px, fy - 6))
		candles.append(Vector2(px + 9, fy))
	info["shop"] = shop
	# Relic shrine on a raised dais.
	var dx := 600
	_fill_rect(Rect2i(dx - 50, fy - 5, 100, 6), Mat.OSSUARY)
	_fill_rect(Rect2i(dx - 40, fy - 9, 80, 4), Mat.OSSUARY)
	var perks_at: Array = []
	for k in 3:
		perks_at.append(Vector2(dx - 26 + k * 26, fy - 22))
	info["perks"] = perks_at
	candles.append(Vector2(dx - 44, fy - 6))
	candles.append(Vector2(dx + 44, fy - 6))
	for tx in [70, 250, 470, 690]:
		torches.append(Vector2(tx, fy - 60))
	armories.append(Vector2i(560, fy - 110))
	armories.append(Vector2i(250, fy - 110))
	world.load_cells(mats, _shades())
	world.spawn_blob(fx, fy - 4, Mat.WATER, 90, 6.0)
	info.merge({
		"biome": "hub",
		"spawn": Vector2(spawn),
		"exit": Vector2(exit.x, exit.y - 8),
		"enemies": [], "items": [], "crypts": [], "lanterns": [],
		"torches": torches, "candles": candles, "surface_y": -1,
		"carriage": Vector2(-1, -1), "perches": [], "armories": armories,
		"armory_guns": [], "loose_guns": [],
	})
	return info


static func generate(world: PixelWorld, d: int, r: RandomNumberGenerator) -> Dictionary:
	var g := LevelGen.new()
	return g._run(world, d, r)


func _run(world: PixelWorld, d: int, r: RandomNumberGenerator) -> Dictionary:
	W = world.W
	H = world.H
	depth = d
	rng = r
	biome = biome_of(d)
	mats.resize(W * H)
	grain = _noise_bytes(rng.randi(), 0.12, 2, FastNoiseLite.TYPE_VALUE)

	match biome:
		"sewers":
			_base_rock(178, 120)
			_sewers()
		"catacombs":
			_base_rock(182, 170)
			_catacombs()
		_:
			_base_rock(148 - mini(depth, 8), 200)
			_pits()

	_pockets()
	_moss()
	_disc(spawn.x, spawn.y - 8, 7, Mat.AIR)
	_disc(exit.x, exit.y - 8, 9, Mat.AIR)
	world.load_cells(mats, _shades())

	# Loose liquid that settles during the first ticks.
	var pool_mats := [Mat.WATER, Mat.PLAGUE, Mat.OIL]
	if biome == "sewers":
		pool_mats = [Mat.SEWAGE, Mat.SEWAGE, Mat.PLAGUE, Mat.WATER]
	elif biome == "catacombs":
		pool_mats = [Mat.WATER, Mat.PLAGUE, Mat.BLOOD]
	for k in 16 + depth * 2:
		var p := _floor_spot(6)
		if p.x >= 0 and (surface_y < 0 or p.y > surface_y + 20):
			world.spawn_blob(p.x, p.y - 5, pool_mats[rng.randi() % pool_mats.size()], 70, 6.0)

	var enemy_spots: Array[Vector2i] = []
	for k in 55 + depth * 10:
		var p := _floor_spot(14)
		if p.x >= 0 and Vector2(p).distance_to(Vector2(spawn)) > 120.0 and (surface_y < 0 or p.y > surface_y + 20):
			enemy_spots.append(p)
	var loose_guns: Array[Vector2i] = []
	for k in 3:
		var p := _floor_spot(8)
		if p.x >= 0 and (surface_y < 0 or p.y > surface_y + 20):
			loose_guns.append(p)
	var item_spots: Array[Vector2i] = []
	for k in 75:
		var p := _floor_spot(6)
		if p.x >= 0 and (surface_y < 0 or p.y > surface_y + 20):
			item_spots.append(p)
	return {
		"biome": biome,
		"spawn": Vector2(spawn),
		"exit": Vector2(exit.x, exit.y - 8),
		"enemies": enemy_spots,
		"items": item_spots,
		"crypts": crypts,
		"lanterns": lanterns,
		"torches": torches,
		"candles": candles,
		"surface_y": surface_y,
		"carriage": carriage,
		"perches": perches,
		"armories": armories,
		"armory_guns": armory_guns,
		"loose_guns": loose_guns,
	}


# ------------------------------------------------------------------ base

func _base_rock(cave_threshold: int, rock_bias: int) -> void:
	var cave := _noise_bytes(rng.randi(), 0.011, 4, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	var matn := _noise_bytes(rng.randi(), 0.02, 3, FastNoiseLite.TYPE_SIMPLEX)
	for i in W * H:
		if cave[i] > cave_threshold:
			mats[i] = Mat.AIR
		else:
			mats[i] = Mat.ROCK if matn[i] < rock_bias else Mat.EARTH


# ------------------------------------------------------------------ sewers

func _surface() -> void:
	surface_y = SURFACE_Y
	_fill_rect(Rect2i(0, 0, W, surface_y + 1), Mat.AIR)
	_fill_rect(Rect2i(0, surface_y + 1, W, 34), Mat.EARTH)
	_fill_rect(Rect2i(0, surface_y + 1, W, 6), Mat.COBBLE)
	carriage = Vector2(120, surface_y)
	spawn = Vector2i(150, surface_y)
	# A gibbet and some barrels on the street.
	var gx := rng.randi_range(380, 460)
	_fill_rect(Rect2i(gx, surface_y - 44, 3, 44), Mat.WOOD)
	_fill_rect(Rect2i(gx - 18, surface_y - 44, 21, 3), Mat.WOOD)
	_fill_rect(Rect2i(gx - 4, surface_y - 41, 4, 4), Mat.WOOD)
	for bx in [rng.randi_range(300, 340), rng.randi_range(520, 600)]:
		_fill_rect(Rect2i(bx, surface_y - 7, 7, 7), Mat.WOOD)
		_fill_rect(Rect2i(bx + 8, surface_y - 7, 7, 7), Mat.WOOD)
		_fill_rect(Rect2i(bx + 4, surface_y - 14, 7, 7), Mat.WOOD)
	for k in 4:
		perches.append(Vector2i(rng.randi_range(330, W - 30), surface_y))
	perches.append(Vector2i(gx - 14, surface_y - 45))


func _sewers() -> void:
	var top := 40
	if depth == 1:
		_surface()
		top = surface_y + 48
	var spans: Array = []
	var fy := top + 36
	while fy < H - 30:
		var x0 := rng.randi_range(14, int(W * 0.28))
		var x1 := rng.randi_range(int(W * 0.72), W - 14)
		var h := rng.randi_range(30, 38)
		_vault(x0, x1, fy, h, Mat.SEWER_BRICK, 5, 40)
		_liquid_floor(x0 + 26, x1 - 26, fy, 4, Mat.SEWAGE)
		var tx := x0 + 30
		while tx < x1 - 24:
			torches.append(Vector2(tx, fy - h + 14))
			tx += rng.randi_range(80, 120)
		spans.append([x0, x1, fy, h])
		fy += rng.randi_range(104, 126)
	for k in spans.size() - 1:
		var a: Array = spans[k]
		var b: Array = spans[k + 1]
		var lo := maxi(a[0], b[0]) + 20
		var hi := mini(a[1], b[1]) - 20
		for s in rng.randi_range(1, 2):
			_shaft(rng.randi_range(lo, hi), a[2] - 3, b[2] - b[3] + 6, rng.randi_range(11, 15), Mat.SEWER_BRICK)
	var first: Array = spans[0]
	if depth == 1:
		var mx := maxi(first[0] + 24, 250)
		_shaft(mx, surface_y - 2, first[2] - first[3] + 6, 13, Mat.SEWER_BRICK)
		_fill_rect(Rect2i(mx - 10, surface_y + 1, 4, 6), Mat.COBBLE)
		_fill_rect(Rect2i(mx + 7, surface_y + 1, 4, 6), Mat.COBBLE)
	else:
		var sx := rng.randi_range(first[0] + 30, first[0] + 120)
		_vault(sx - 26, sx + 26, 56, 30, Mat.SEWER_BRICK, 5, 26)
		_shaft(sx + 12, 54, first[2] - first[3] + 6, 12, Mat.SEWER_BRICK)
		spawn = Vector2i(sx - 10, 56)
		torches.append(Vector2(sx - 18, 38))
	var last: Array = spans[spans.size() - 1]
	exit = Vector2i(last[1] - 14, last[2])
	crypts.append(Vector2i(rng.randi_range(last[0] + 30, last[1] - 60), last[2]))
	_armories_in(spans)


## A horizontal vaulted tunnel. Ceiling dips between arches every `period` px.
func _vault(x0: int, x1: int, floor_y: int, h: int, lining: int, thick: int, period: int) -> void:
	for x in range(x0, x1 + 1):
		var t := float((x - x0) % period) / period
		var ceil_y := floor_y - h + int(8.0 * (1.0 - sqrt(sin(PI * t))))
		for y in range(maxi(ceil_y, 0), mini(floor_y + 1, H)):
			_mset(x, y, Mat.AIR)
		for dd in range(1, thick + 1):
			_line(x, ceil_y - dd, lining)
			_line(x, floor_y + dd, lining)
	for y in range(floor_y - h - thick, floor_y + thick + 1):
		for dd in range(1, thick + 1):
			_line(x0 - dd, y, lining)
			_line(x1 + dd, y, lining)


func _shaft(cx: int, y_top: int, y_bot: int, w: int, lining: int) -> void:
	var half := w / 2
	for y in range(maxi(y_top, 0), mini(y_bot + 1, H)):
		for x in range(cx - half, cx + half + 1):
			_mset(x, y, Mat.AIR)
		for dd in range(1, 5):
			_line(cx - half - dd, y, lining)
			_line(cx + half + dd, y, lining)


func _liquid_floor(x0: int, x1: int, floor_y: int, rows: int, m: int) -> void:
	for x in range(x0, x1 + 1):
		var r := mini(rows, mini(x - x0, x1 - x) / 4 + 1)
		for y in range(floor_y - r + 1, floor_y + 1):
			if _mget(x, y) == Mat.AIR:
				_mset(x, y, m)


# ------------------------------------------------------------------ catacombs

func _catacombs() -> void:
	var spans: Array = []
	var fy := 70
	while fy < H - 30:
		var x0 := rng.randi_range(14, int(W * 0.28))
		var x1 := rng.randi_range(int(W * 0.72), W - 14)
		var h := rng.randi_range(22, 26)
		_vault(x0, x1, fy, h, Mat.OSSUARY, 8, 1000)
		spans.append([x0, x1, fy, h])
		# ossuary halls
		for k in rng.randi_range(1, 2):
			var hx := rng.randi_range(x0 + 50, x1 - 50)
			_vault(hx - 38, hx + 38, fy, 52, Mat.OSSUARY, 8, 25)
			crypts.append(Vector2i(hx, fy))
			candles.append(Vector2(hx - 30, fy))
			candles.append(Vector2(hx + 30, fy))
		# coffins with bones inside
		var cx := x0 + 30
		while cx < x1 - 30:
			cx += rng.randi_range(40, 90)
			if cx < x1 - 30 and rng.randf() < 0.6:
				_fill_rect(Rect2i(cx - 8, fy - 5, 17, 6), Mat.WOOD)
				_fill_rect(Rect2i(cx - 6, fy - 4, 13, 3), Mat.BONE)
				candles.append(Vector2(cx + rng.randi_range(-5, 5), fy - 6))
			elif cx < x1 - 30:
				candles.append(Vector2(cx, fy))
		fy += rng.randi_range(88, 104)
	for k in spans.size() - 1:
		var a: Array = spans[k]
		var b: Array = spans[k + 1]
		var dir := 1 if rng.randf() < 0.5 else -1
		var xs := rng.randi_range(int(W * 0.3), int(W * 0.42)) if dir == 1 else rng.randi_range(int(W * 0.58), int(W * 0.7))
		_stairs(xs, a[2], b[2], dir)
		if rng.randf() < 0.5:
			var lo := maxi(a[0], b[0]) + 20
			var hi := mini(a[1], b[1]) - 20
			_shaft(rng.randi_range(lo, hi), a[2] - 3, b[2] - b[3] + 6, 11, Mat.OSSUARY)
	var first: Array = spans[0]
	spawn = Vector2i(first[0] + 16, first[2])
	var last: Array = spans[spans.size() - 1]
	exit = Vector2i(last[1] - 14, last[2])
	_armories_in(spans)


## Staircase from floor y_a down to floor y_b, stepping 3 down every 5 across.
func _stairs(xs: int, y_a: int, y_b: int, dir: int) -> void:
	var x := xs
	var k := 0
	var fl := y_a
	while fl < y_b:
		fl = mini(y_a + (k / 5) * 3, y_b)
		for y in range(fl - 22, fl + 1):
			_mset(x, y, Mat.AIR)
		for dd in range(1, 5):
			_mset(x, fl + dd, Mat.BRICK)
		for dd in range(1, 5):
			_line(x, fl - 22 - dd, Mat.BRICK)
		x += dir
		k += 1
	for e in 12:
		for y in range(y_b - 22, y_b + 1):
			_mset(x, y, Mat.AIR)
		x += dir


# ------------------------------------------------------------------ armouries

## Two gun vaults in tunnel spans away from the start: red-brick halls with
## guns laid out on pedestals under a banner.
func _armories_in(spans: Array) -> void:
	if spans.size() < 3:
		return
	var picks := [rng.randi_range(1, spans.size() / 2), rng.randi_range(spans.size() / 2 + 1, spans.size() - 1)]
	for k in picks:
		var sp: Array = spans[k]
		var hx := rng.randi_range(sp[0] + 60, sp[1] - 60)
		_armory(hx, sp[2])


func _armory(hx: int, fy: int) -> void:
	_vault(hx - 46, hx + 46, fy, 50, Mat.BRICK, 6, 31)
	_liquid_clear(hx - 46, hx + 46, fy)
	for k in 3:
		var px := hx - 26 + k * 26
		_fill_rect(Rect2i(px - 4, fy - 3, 9, 4), Mat.BRICK)
		armory_guns.append(Vector2i(px, fy - 4))
	candles.append(Vector2(hx - 38, fy))
	candles.append(Vector2(hx + 38, fy))
	armories.append(Vector2i(hx, fy - 30))


func _liquid_clear(x0: int, x1: int, fy: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(fy - 6, fy + 1):
			if _mget(x, y) == Mat.SEWAGE:
				_mset(x, y, Mat.AIR)


# ------------------------------------------------------------------ plague pits

func _pits() -> void:
	spawn = Vector2i(int(W * 0.15), 56)
	exit = Vector2i(int(W * 0.85), H - 40)
	var pts: Array[Vector2i] = [spawn + Vector2i(0, -8)]
	var legs := 9
	for k in range(1, legs):
		var t := float(k) / legs
		pts.append(Vector2i(rng.randi_range(60, W - 60), int(lerpf(spawn.y, exit.y, t)) + rng.randi_range(-30, 30)))
	pts.append(exit + Vector2i(0, -8))
	for k in pts.size() - 1:
		var a := Vector2(pts[k])
		var b := Vector2(pts[k + 1])
		var steps := int(a.distance_to(b) / 3.0)
		for s in steps:
			var p := a.lerp(b, float(s) / steps)
			p += Vector2(sin(s * 0.13 + k) * 14.0, cos(s * 0.09 + k * 2.0) * 10.0)
			_disc(int(p.x), int(p.y), rng.randi_range(9, 13), Mat.AIR)
	_disc(spawn.x, spawn.y - 8, 18, Mat.AIR)
	_fill_rect(Rect2i(spawn.x - 16, spawn.y + 1, 32, 5), Mat.EARTH)
	_disc(exit.x, exit.y - 10, 20, Mat.AIR)
	_fill_rect(Rect2i(exit.x - 20, exit.y + 1, 40, 5), Mat.BRICK)
	for c in rng.randi_range(3, 6):
		var rw := rng.randi_range(36, 60)
		var rh := rng.randi_range(24, 34)
		var rx := rng.randi_range(60, W - 60 - rw)
		var ry := rng.randi_range(100, H - 40 - rh)
		_fill_rect(Rect2i(rx, ry, rw, rh), Mat.BRICK)
		_fill_rect(Rect2i(rx + 3, ry + 3, rw - 6, rh - 6), Mat.AIR)
		_fill_rect(Rect2i(rx, ry + rh - 15, 3, 11), Mat.AIR)
		_fill_rect(Rect2i(rx + rw - 3, ry + rh - 15, 3, 11), Mat.AIR)
		crypts.append(Vector2i(rx + rw / 2, ry + rh - 4))
	_beams(40 + rng.randi_range(0, 15))
	var mid: Vector2i = pts[pts.size() / 2]
	_armory(mid.x, mid.y + 6)


func _beams(count: int) -> void:
	for k in count * 4:
		if count <= 0:
			break
		var x := rng.randi_range(20, W - 20)
		var y := rng.randi_range(80, H - 20)
		if _mget(x, y) != Mat.AIR:
			continue
		var l := x
		while l > 0 and _mget(l, y) == Mat.AIR and x - l < 90:
			l -= 1
		var r := x
		while r < W - 1 and _mget(r, y) == Mat.AIR and r - x < 90:
			r += 1
		if _mget(l, y) == Mat.AIR or _mget(r, y) == Mat.AIR or r - l < 16:
			continue
		for xx in range(l, r + 1):
			for t in 3:
				if _mget(xx, y + t) == Mat.AIR:
					_mset(xx, y + t, Mat.WOOD)
		for post in [l + 4, r - 4]:
			var yy := y + 3
			while yy < H and _mget(post, yy) == Mat.AIR and yy - y < 60:
				_mset(post, yy, Mat.WOOD)
				_mset(post + 1, yy, Mat.WOOD)
				yy += 1
		if rng.randf() < 0.6:
			lanterns.append(Vector2((l + r) / 2, y + 10))
		count -= 1


# ------------------------------------------------------------------ shared passes

func _pockets() -> void:
	var table: Array
	match biome:
		"sewers":
			table = [[Mat.SEWAGE, 30], [Mat.WATER, 15], [Mat.PLAGUE, 15], [Mat.SAND, 10], [Mat.GRAVEL, 10], [Mat.OIL, 8]]
			if depth >= 2:
				table.append([Mat.GUNPOWDER, 6])
		"catacombs":
			table = [[Mat.BONE, 25], [Mat.SAND, 10], [Mat.GRAVEL, 10], [Mat.PLAGUE, 12], [Mat.WATER, 12], [Mat.OIL, 8], [Mat.GUNPOWDER, 8], [Mat.ACID, 4]]
		_:
			table = [[Mat.WATER, 20], [Mat.SAND, 15], [Mat.PLAGUE, 18], [Mat.OIL, 10], [Mat.GRAVEL, 8], [Mat.GUNPOWDER, 8], [Mat.LAVA, 10 + depth], [Mat.ACID, 6]]
	for k in (30 + depth * 4) * 4:
		var x := rng.randi_range(10, W - 10)
		var y := rng.randi_range(10, H - 10)
		if surface_y >= 0 and y < surface_y + 30:
			continue
		if _mget(x, y) == Mat.AIR:
			continue
		var m: int = _weighted(table)
		var r := rng.randi_range(4, 11)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy * 2 > r * r:
					continue
				var o := _mget(x + dx, y + dy)
				if o == Mat.ROCK or o == Mat.EARTH:
					_mset(x + dx, y + dy, m)


func _moss() -> void:
	for y in range(1, H):
		var row := y * W
		for x in W:
			var i := row + x
			if mats[i] == Mat.EARTH and mats[i - W] == Mat.AIR:
				mats[i] = Mat.MOSS
				if y + 1 < H and mats[i + W] == Mat.EARTH and grain[i] > 128:
					mats[i + W] = Mat.MOSS


## Masonry patterns: bricks, cobbles and stacked skulls are baked into the shades.
func _shades() -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(W * H)
	for y in H:
		var row := y >> 2
		var odd := row & 1
		for x in W:
			var i := y * W + x
			var m: int = mats[i]
			if m == Mat.BRICK or m == Mat.SEWER_BRICK:
				var xo := x + odd * 4
				if (y & 3) == 3 or (xo & 7) == 7:
					s[i] = 0
				else:
					s[i] = 3 + (_hash(xo >> 3, row) % 4)
			elif m == Mat.COBBLE:
				var xo := x + odd * 3
				var lx := xo % 6
				var ly := y & 3
				if ly == 3 or lx == 5:
					s[i] = 0
				elif (lx == 0 or lx == 4) and (ly == 0 or ly == 2):
					s[i] = 1
				else:
					s[i] = 3 + (_hash(xo / 6, row) % 4)
			elif m == Mat.OSSUARY:
				var trow := y >> 3
				var xo := x + (trow & 1) * 4
				var line: String = SKULL_TILE[y & 7]
				s[i] = line.unicode_at(xo & 7) - 48
			else:
				s[i] = clampi((grain[i] >> 5) + (randi() % 3) - 1, 0, 7)
	return s


static func _hash(a: int, b: int) -> int:
	return ((a * 73856093) ^ (b * 19349663)) & 0x7fffffff


# ------------------------------------------------------------------ helpers

func _noise_bytes(seed_: int, freq: float, octaves: int, type: int) -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.noise_type = type
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	var img := n.get_image(W, H, false, false, true)
	img.convert(Image.FORMAT_L8)
	return img.get_data()


func _mget(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H:
		return Mat.ROCK
	return mats[y * W + x]


func _mset(x: int, y: int, m: int) -> void:
	if x < 0 or y < 0 or x >= W or y >= H:
		return
	mats[y * W + x] = m


## Lining: only turns solid ground into masonry, never fills open space.
func _line(x: int, y: int, m: int) -> void:
	var o := _mget(x, y)
	if o != Mat.AIR and o != Mat.SEWAGE and x >= 0 and y >= 0 and x < W and y < H:
		mats[y * W + x] = m


func _disc(cx: int, cy: int, r: int, m: int) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				_mset(cx + dx, cy + dy, m)


func _fill_rect(r: Rect2i, m: int) -> void:
	for y in range(maxi(r.position.y, 0), mini(r.end.y, H)):
		for x in range(maxi(r.position.x, 0), mini(r.end.x, W)):
			mats[y * W + x] = m


func _weighted(table: Array) -> int:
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
func _floor_spot(clear: int) -> Vector2i:
	for attempt in 40:
		var x := rng.randi_range(12, W - 12)
		var y := rng.randi_range(12, H - 12)
		if mats[y * W + x] != Mat.AIR:
			continue
		while y + 1 < H and mats[(y + 1) * W + x] == Mat.AIR:
			y += 1
		if y + 1 >= H:
			continue
		var below: int = mats[(y + 1) * W + x]
		if below == Mat.SEWAGE or below == Mat.WATER or below == Mat.PLAGUE:
			continue
		var ok := true
		for c in clear:
			if y - c < 0 or mats[(y - c) * W + x] != Mat.AIR or mats[(y - c) * W + x - 3] != Mat.AIR or mats[(y - c) * W + x + 3] != Mat.AIR:
				ok = false
				break
		if ok:
			return Vector2i(x, y)
	return Vector2i(-1, -1)
