class_name Pickup
extends PixelBody
## Gold, ingredients, potions and attachment reliquaries lying in the world.

var kind := "gold"     # gold | ingredient | potion | attachment | gun
var gun_data: Dictionary = {}
var id := ""
var amount := 1
var bob := 0.0
var spr: Sprite2D
var grace := 0.4


func _ready() -> void:
	half_w = 2
	height = 4
	gravity = 300.0
	step_up = 1
	bob = randf() * TAU
	spr = Sprite2D.new()
	spr.centered = false
	match kind:
		"gold":
			spr.texture = Sprites.coin()
		"ingredient":
			spr.texture = Sprites.herb(Color.html(Alchemy.INGREDIENTS[id]["color"]))
		"potion":
			spr.texture = Sprites.flask(Color.html(Alchemy.POTIONS[id]["color"]))
		"attachment":
			spr.texture = Sprites.tex("chest", Sprites.CHEST)
			half_w = 4
			height = 7
		"gun":
			var orb: String = gun_data["orb"]
			spr.texture = Sprites.gun_tex(gun_data["frame"], Color.html(Alchemy.POTIONS[orb]["color"]) if orb != "" else Color.BLACK, orb != "")
			half_w = 5
			height = 6
	spr.position = Vector2(-spr.texture.get_width() / 2, -spr.texture.get_height() + 1)
	add_child(spr)


func _physics_process(delta: float) -> void:
	if level == null:
		return
	grace -= delta
	var f := level.world.focus
	if absf(position.x - f.x) > 460.0 or absf(position.y - f.y) > 340.0:
		return
	vel.x = move_toward(vel.x, 0.0, 120.0 * delta)
	physics_move(delta)
	bob += delta * 3.0
	spr.position.y = -spr.texture.get_height() + 1 + (round(sin(bob)) if kind != "attachment" else 0.0)
	var pl := level.player
	if kind == "gun":
		return   # guns are taken deliberately with [E]
	if grace <= 0.0 and pl != null and not pl.dead and rect().grow(2.0).intersects(pl.rect()):
		_collect()


func _collect() -> void:
	match kind:
		"gold":
			GameState.add_gold(amount)
		"ingredient":
			GameState.add_ingredient(id, amount)
			GameState.say("+ " + Alchemy.ingredient_name(id), Color.html(Alchemy.INGREDIENTS[id]["color"]))
		"potion":
			if not GameState.add_potion(id):
				return
			GameState.say("+ " + Alchemy.potion_name(id), Color.html(Alchemy.POTIONS[id]["color"]))
		"attachment":
			GameState.add_attachment(id)
			GameState.say("Reliquary: " + Attachments.get_def(id)["name"] + " (fit it at the Apothecary)", Color.html(Attachments.get_def(id)["color"]))
			level.fx.burst(center(), Color(1.0, 0.85, 0.4), 16, 70.0, 0.7, -0.2)
	level.fx.burst(center(), Color(1.0, 0.9, 0.5), 4, 30.0, 0.3)
	queue_free()


func _process(_delta: float) -> void:
	if level != null and kind == "attachment":
		level.add_light(center(), 30.0, Color(1.0, 0.8, 0.4), 0.6)
	elif level != null and kind == "gun":
		var c := Color(1.0, 0.85, 0.5)
		if gun_data["orb"] != "":
			c = Color.html(Alchemy.POTIONS[gun_data["orb"]]["color"])
		level.add_light(center(), 34.0 + sin(bob * 1.5) * 4.0, c, 0.75)
