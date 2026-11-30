class_name Prop
extends Node2D
## Decorations that light or matter: exit hatch, lanterns, wall torches,
## ossuary candles, and the black carriage that brings the doctor to the city.

signal arrived

var level: Level
var kind := "lantern"   # lantern | torch | candle | exit | carriage | banner | bench | cauldron | font | shop | perk
var item: Dictionary = {}   # shop: {type, id, gun, price}; perk: {id}
var used := false

const DIGITS := {
	"0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
	"2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "111", "001", "111"],
	"4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "111", "001", "111"],
	"6": ["111", "100", "111", "101", "111"], "7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "111"],
	"g": ["000", "111", "101", "111", "001"],
}
var t := 0.0
var seed_ := 0.0

# carriage
var rest_x := 0.0
var travel := 0.0
var moving := false
var wheel_angle := 0.0
const ARRIVE_TIME := 3.2
const ARRIVE_DIST := 230.0


func _ready() -> void:
	seed_ = randf() * 10.0
	if kind == "carriage":
		rest_x = position.x
		position.x = rest_x - ARRIVE_DIST
		moving = true


func _process(delta: float) -> void:
	t += delta
	if level == null:
		return
	var w := level.world
	match kind:
		"lantern":
			if not w.solid_at(int(position.x), int(position.y) - 7) and w.get_mat(int(position.x), int(position.y) + 1) == 0:
				position.y += 1
			level.add_light(position, 70.0 + sin(t * 3.0) * 3.0, Color(1.0, 0.7, 0.35), 0.8)
		"torch":
			if randi() % 4 == 0:
				level.fx.spawn(position + Vector2(randf_range(-1, 1), -4), Vector2(randf_range(-6, 6), -25), Color(1.0, 0.55 + randf() * 0.3, 0.15), 0.35, 0, -0.3)
			level.add_light(position, 78.0 + sin(t * 11.0 + seed_) * 4.0 + randf() * 3.0, Color(1.0, 0.6, 0.28), 0.85)
		"candle":
			if w.get_mat(int(position.x), int(position.y) + 1) == 0:
				position.y += 1
			level.add_light(position + Vector2(0, -4), 44.0 + sin(t * 7.0 + seed_) * 2.0, Color(1.0, 0.78, 0.45), 0.7)
		"exit":
			level.add_light(position, 60.0, Color(0.5, 1.0, 0.6), 0.9)
			var pl := level.player
			if pl != null and not pl.dead and not pl.frozen and pl.center().distance_to(position) < 10.0:
				level.complete()
		"carriage":
			_carriage(delta)
		"banner":
			level.add_light(position + Vector2(0, 10), 90.0, Color(1.0, 0.7, 0.4), 0.7)
		"cauldron":
			level.add_light(position + Vector2(0, -6), 60.0, Color(0.6, 1.0, 0.4), 0.8)
			if randi() % 6 == 0:
				level.fx.spawn(position + Vector2(randf_range(-5, 5), -10), Vector2(randf_range(-4, 4), -18), Color(0.6, 0.9, 0.3, 0.7), 0.8, 0, -0.1)
		"bench":
			level.add_light(position + Vector2(0, -14), 45.0, Color(1.0, 0.8, 0.5), 0.6)
		"font":
			level.add_light(position, 70.0, Color(0.6, 0.8, 1.0) if not used else Color(0.3, 0.35, 0.4), 0.9 if not used else 0.3)
			if not used and randi() % 8 == 0:
				level.fx.spawn(position + Vector2(randf_range(-9, 9), 2), Vector2(0, -15), Color(0.8, 0.9, 1.0, 0.8), 0.7, 0, -0.1)
		"shop", "perk":
			var c := Color(1.0, 0.85, 0.5) if kind == "shop" else Color(0.85, 0.6, 1.0)
			level.add_light(position + Vector2(0, -8), 36.0, c, 0.75)
	queue_redraw()


func _carriage(delta: float) -> void:
	if moving:
		travel = minf(travel + delta / ARRIVE_TIME, 1.0)
		var e := 1.0 - pow(1.0 - travel, 3.0)
		var nx := rest_x - ARRIVE_DIST * (1.0 - e)
		wheel_angle += (nx - position.x) / 6.0
		position.x = nx
		if travel >= 1.0:
			moving = false
			arrived.emit()
	level.add_light(position + Vector2(42, -20), 55.0, Color(1.0, 0.7, 0.35), 0.9)
	level.add_light(position + Vector2(8, -18), 28.0, Color(1.0, 0.6, 0.3), 0.6)


func _draw() -> void:
	match kind:
		"lantern":
			draw_line(Vector2(0, -7), Vector2(0, -4), Color(0.25, 0.22, 0.2))
			draw_rect(Rect2(-2, -4, 5, 1), Color(0.3, 0.25, 0.2))
			draw_rect(Rect2(-1, -3, 3, 4), Color(1.0, 0.75 + sin(t * 9.0) * 0.1, 0.35))
			draw_rect(Rect2(-2, 1, 5, 1), Color(0.3, 0.25, 0.2))
		"torch":
			draw_rect(Rect2(-2, 2, 4, 1), Color(0.25, 0.22, 0.24))
			draw_rect(Rect2(-1, -1, 2, 6), Color(0.35, 0.22, 0.12))
			var f := sin(t * 13.0 + seed_)
			draw_rect(Rect2(-1, -4, 3, 3), Color(1.0, 0.5, 0.12))
			draw_rect(Rect2(0 if f > 0 else -1, -6, 2, 2), Color(1.0, 0.8, 0.3))
			draw_rect(Rect2(0, -3, 1, 1), Color(1.0, 0.95, 0.7))
		"candle":
			draw_rect(Rect2(-1, -3, 2, 3), Color(0.85, 0.8, 0.68))
			draw_rect(Rect2(0, -5 + (1 if sin(t * 9.0 + seed_) > 0.7 else 0), 1, 2), Color(1.0, 0.85, 0.4))
		"exit":
			for k in 3:
				var r := 9.0 - k * 2.5 + sin(t * 2.0 + k) * 1.0
				draw_arc(Vector2.ZERO, r, t * (1.0 + k), t * (1.0 + k) + TAU * 0.75, 16, Color(0.55, 1.0, 0.6, 0.8 - k * 0.2), 1.0)
			draw_rect(Rect2(-1, -1, 2, 2), Color(0.9, 1.0, 0.9))
		"carriage":
			_draw_carriage()
		"bench":
			# Gunsmith's bench: oak table, vise, a half-built gun and tools.
			draw_rect(Rect2(-14, -10, 28, 3), Color("5a3a20"))
			draw_rect(Rect2(-13, -7, 2, 7), Color("3a2414"))
			draw_rect(Rect2(11, -7, 2, 7), Color("3a2414"))
			draw_rect(Rect2(-10, -14, 4, 4), Color("4a4c56"))
			draw_rect(Rect2(-9, -16, 2, 2), Color("6a6c76"))
			draw_texture(Sprites.gun_tex("blunderbuss", Color.BLACK, false), Vector2(-3, -15))
			draw_rect(Rect2(8, -12, 1, 2), Color("8a8a98"))
			draw_rect(Rect2(10, -13, 2, 3), Color("c8a858"))
		"cauldron":
			# Black iron cauldron bubbling green over embers.
			for k in 5:
				draw_rect(Rect2(-6 + k * 3, -2, 2, 2), Color(1.0, 0.4 + 0.3 * sin(t * 6.0 + k), 0.1))
			draw_rect(Rect2(-9, -12, 18, 9), Color("1a1a20"))
			draw_rect(Rect2(-10, -13, 20, 2), Color("2a2a32"))
			draw_rect(Rect2(-8, -13, 16, 1), Color(0.5, 0.85, 0.25))
			for k in 3:
				var bx := -6 + k * 5 + int(sin(t * 3.0 + k * 2.0) * 1.5)
				draw_rect(Rect2(bx, -15 - int(fmod(t * 4.0 + k, 3.0)), 2, 2), Color(0.6, 0.95, 0.35, 0.8))
			draw_rect(Rect2(-8, -3, 2, 3), Color("1a1a20"))
			draw_rect(Rect2(6, -3, 2, 3), Color("1a1a20"))
		"font":
			# Stone cross above the healing basin.
			draw_rect(Rect2(-1, -22, 3, 13), Color("6a6870"))
			draw_rect(Rect2(-5, -18, 11, 3), Color("6a6870"))
			if not used:
				draw_rect(Rect2(0, -21, 1, 11), Color("b8d0ff"))
		"shop":
			if used:
				return
			var bob := roundf(sin(t * 2.5 + seed_) * 1.5)
			var tex: Texture2D = _item_texture()
			draw_texture(tex, Vector2(-tex.get_width() / 2, -tex.get_height() - 3 + bob))
			_draw_price(Vector2(0, -tex.get_height() - 11), item["price"], Color(1.0, 0.85, 0.3) if GameState.gold >= item["price"] else Color(0.6, 0.3, 0.25))
		"perk":
			if used:
				return
			var bob := roundf(sin(t * 2.0 + seed_) * 2.0)
			draw_rect(Rect2(-7, -7 + bob, 14, 14), Color(0.25, 0.12, 0.35, 0.6))
			draw_texture(Icons.perk(item["id"]), Vector2(-5, -5 + bob))
		"banner":
			# Armoury banner: crimson cloth with two crossed brass guns.
			var sway := sin(t * 1.3 + seed_) * 0.6
			draw_rect(Rect2(-7, -1, 15, 1), Color("4a3020"))
			for y in 16:
				var off := roundf(sway * y / 16.0)
				var wdt := 11 if y < 13 else 11 - (y - 12) * 2
				draw_rect(Rect2(-5 + off + (11 - wdt) / 2, y, wdt, 1), Color("6a1012") if y % 5 else Color("7a1a1a"))
			draw_rect(Rect2(-5, 0, 11, 1), Color("a8873e"))
			for k in 5:
				draw_rect(Rect2(-3 + k, 4 + k, 1, 1), Color("c8a858"))
				draw_rect(Rect2(3 - k, 4 + k, 1, 1), Color("c8a858"))
			draw_rect(Rect2(-1, 9, 3, 2), Color("8ad040"))


func _draw_carriage() -> void:
	var black := Color("0e0d11")
	var dark := Color("1c1a22")
	var gold := Color("a8873e")
	var wood := Color("2a1c12")
	# shaft and harness
	draw_rect(Rect2(36, -9, 14, 1), wood)
	draw_line(Vector2(40, -18), Vector2(52, -11), Color("2a2420"))
	# body
	draw_rect(Rect2(1, -25, 32, 15), black)
	draw_rect(Rect2(3, -28, 28, 3), black)
	draw_rect(Rect2(5, -29, 24, 1), gold)
	draw_rect(Rect2(1, -25, 32, 1), gold)
	draw_rect(Rect2(1, -11, 32, 1), gold)
	for px in [4, 30]:
		draw_rect(Rect2(px, -31, 1, 2), gold)
	# window with candlelight inside
	draw_rect(Rect2(4, -22, 8, 7), gold)
	draw_rect(Rect2(5, -21, 6, 5), Color(0.85, 0.5, 0.18).lerp(Color(1.0, 0.7, 0.3), 0.5 + 0.5 * sin(t * 5.0)))
	draw_rect(Rect2(8, -21, 1, 5), gold.darkened(0.4))
	# door
	draw_rect(Rect2(15, -23, 9, 12), dark)
	draw_rect(Rect2(15, -23, 9, 1), gold)
	draw_rect(Rect2(22, -17, 1, 2), gold)
	draw_rect(Rect2(17, -21, 5, 4), Color("2a2430"))
	# crest: a red cross of the plague doctors
	draw_rect(Rect2(27, -20, 3, 1), Color("8a1010"))
	draw_rect(Rect2(28, -21, 1, 3), Color("8a1010"))
	# coach box & hooded driver
	draw_rect(Rect2(33, -16, 8, 3), wood)
	draw_rect(Rect2(35, -26, 5, 10), black)
	draw_rect(Rect2(36, -28, 3, 2), black)
	draw_rect(Rect2(37, -24, 2, 2), Color("2a2a30"))
	draw_line(Vector2(39, -22), Vector2(48, -32), Color("3a3028"))
	# coach lantern
	draw_rect(Rect2(41, -22, 2, 3), Color(1.0, 0.75, 0.35))
	# wheels with spokes
	_wheel(Vector2(8, -7), 7.0, gold)
	_wheel(Vector2(29, -5), 5.0, gold)
	# horses
	var moving_frame := moving and int(t * 9.0) % 2 == 1
	var idle_frame := not moving and int(t * 0.7 + seed_) % 5 == 0
	var tex: Texture2D = Sprites.tex("HORSE_B", Sprites.HORSE_B) if (moving_frame or idle_frame) else Sprites.tex("HORSE_A", Sprites.HORSE_A)
	var tex2: Texture2D = Sprites.tex("HORSE_A", Sprites.HORSE_A) if moving_frame else tex
	draw_texture(tex2, Vector2(49, -16), Color(0.75, 0.75, 0.8))
	draw_texture(tex, Vector2(70, -16))


func _wheel(c: Vector2, r: float, gold: Color) -> void:
	draw_arc(c, r, 0.0, TAU, 20, Color("2a1c12"), 2.0)
	draw_arc(c, r - 1.0, 0.0, TAU, 20, gold.darkened(0.3), 1.0)
	for k in 4:
		var a := wheel_angle + k * PI / 4.0
		draw_line(c - Vector2(cos(a), sin(a)) * (r - 1.0), c + Vector2(cos(a), sin(a)) * (r - 1.0), Color("3a2a1a"))
	draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), gold)


func _item_texture() -> Texture2D:
	match item["type"]:
		"attachment":
			return Icons.attachment(item["id"])
		"gun":
			var g: Dictionary = item["gun"]
			var orb: String = g["orb"]
			return Sprites.gun_tex(g["frame"], Color.html(Alchemy.POTIONS[orb]["color"]) if orb != "" else Color.BLACK, orb != "")
		"potion":
			return Sprites.flask(Color.html(Alchemy.POTIONS[item["id"]]["color"]))
		"bomb":
			return Icons.bomb()
	return Sprites.herb(Color.html(Alchemy.INGREDIENTS[item["id"]]["color"]))


## Price in a tiny pixel font, centred on `at`.
func _draw_price(at: Vector2, price: int, c: Color) -> void:
	var txt := str(price) + "g"
	var x := at.x - (txt.length() * 4 - 1) / 2.0
	for ch in txt:
		var rows: Array = DIGITS.get(ch, DIGITS["0"])
		for yy in 5:
			for xx in 3:
				if rows[yy][xx] == "1":
					draw_rect(Rect2(floor(x) + xx, at.y + yy, 1, 1), c)
		x += 4
