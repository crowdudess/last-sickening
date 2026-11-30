class_name Apothecary
extends Control
## Cauldron & gunsmith's bench screen, opened from the Sanctuary.

signal closed

var held := ""
var shop: Array = []         # [{type, id, price, sold}]
var healed := false
var last_brew := ""
var rng := RandomNumberGenerator.new()

var satchel: GridContainer
var cauldron_row: HBoxContainer
var cauldron: Array = []
var brew_btn: Button
var brew_result: Label
var book: Label
var frame_label: Label
var gun_tabs: HBoxContainer
var orb_row: HBoxContainer
var chain_row: HFlowContainer
var held_label: Label
var bag_flow: HFlowContainer
var shop_box: VBoxContainer
var relic_box: VBoxContainer
var belt_row: HBoxContainer
var gold_label: Label
var desc: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("0e0c10")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 16
	root.offset_bottom = -16
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := UiKit.label("THE APOTHECARY", 34, UiKit.BRASS)
	head.add_child(title)
	var sub := UiKit.label("   a candlelit refuge between the depths", 18, UiKit.DIM)
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(sub)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	gold_label = UiKit.label("", 22, Color("f0d050"))
	head.add_child(gold_label)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	root.add_child(cols)
	cols.add_child(_cauldron_panel())
	cols.add_child(_workbench_panel())
	cols.add_child(_peddler_panel())

	var foot := HBoxContainer.new()
	root.add_child(foot)
	var dp := PanelContainer.new()
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dp.custom_minimum_size = Vector2(0, 84)
	foot.add_child(dp)
	desc = UiKit.label("Hover over anything to read about it.", 17, UiKit.INK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dp.add_child(desc)
	var go := UiKit.button("  Back to the Sanctuary  ", _on_descend, 22)
	go.custom_minimum_size = Vector2(240, 64)
	foot.add_child(go)

	GameState.changed.connect(refresh)


func open(depth: int) -> void:
	rng.seed = hash(GameState.seed_base * 31 + depth)
	held = ""
	cauldron.clear()
	healed = false
	last_brew = ""
	shop.clear()
	refresh()


# ------------------------------------------------------------------ panels

func _panel(title: String, w: int) -> Array:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(w, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UiKit.label(title, 22, UiKit.BRASS))
	return [p, v]


func _cauldron_panel() -> Control:
	var pv := _panel("Cauldron", 430)
	var v: VBoxContainer = pv[1]
	v.add_child(UiKit.label("Satchel — click to add (2 or 3 ingredients)", 14, UiKit.DIM))
	satchel = GridContainer.new()
	satchel.columns = 6
	v.add_child(satchel)
	cauldron_row = HBoxContainer.new()
	v.add_child(cauldron_row)
	brew_btn = UiKit.button("Brew", _on_brew, 20)
	v.add_child(brew_btn)
	brew_result = UiKit.label("", 16, UiKit.PLAGUE)
	brew_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(brew_result)
	v.add_child(UiKit.label("Recipe book", 18, UiKit.BRASS))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	book = UiKit.label("", 14, UiKit.INK)
	book.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	book.custom_minimum_size = Vector2(400, 0)
	sc.add_child(book)
	return pv[0]


func _workbench_panel() -> Control:
	var pv := _panel("Gunsmith's Bench", 520)
	var v: VBoxContainer = pv[1]
	gun_tabs = HBoxContainer.new()
	v.add_child(gun_tabs)
	frame_label = UiKit.label("", 15, UiKit.INK)
	frame_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(frame_label)
	orb_row = HBoxContainer.new()
	v.add_child(orb_row)
	v.add_child(UiKit.label("Attachment chain — fires left to right, then reloads", 14, UiKit.DIM))
	chain_row = HFlowContainer.new()
	chain_row.add_theme_constant_override("h_separation", 0)
	chain_row.add_theme_constant_override("v_separation", 6)
	v.add_child(chain_row)
	var hr := HBoxContainer.new()
	v.add_child(hr)
	held_label = UiKit.label("", 16, UiKit.BRASS)
	held_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(held_label)
	hr.add_child(UiKit.button("Stow", _stow, 16))
	v.add_child(UiKit.label("Spare parts — click to pick up, then click a slot", 14, UiKit.DIM))
	bag_flow = HFlowContainer.new()
	v.add_child(bag_flow)
	var help := UiKit.label(
		"ROUND fires a projectile.  FITTING changes the next round.\n" +
		"BARREL fires the next 2-3 rounds together.\n" +
		"COUPLER makes the next round carry the one after it,\nreleasing it where it lands.", 14, UiKit.DIM)
	v.add_child(help)
	return pv[0]


func _peddler_panel() -> Control:
	var pv := _panel("Relics & Belt", 400)
	var v: VBoxContainer = pv[1]
	shop_box = VBoxContainer.new()
	shop_box.add_theme_constant_override("separation", 4)
	v.add_child(shop_box)
	relic_box = VBoxContainer.new()
	relic_box.add_theme_constant_override("separation", 6)
	v.add_child(relic_box)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	v.add_child(UiKit.label("Potion belt — click to pour into the bench gun's orb", 14, UiKit.DIM))
	belt_row = HBoxContainer.new()
	v.add_child(belt_row)
	return pv[0]


# ------------------------------------------------------------------ refresh

func refresh() -> void:
	if not is_inside_tree():
		return
	gold_label.text = "Gold: %d    HP: %d/%d" % [GameState.gold, ceili(GameState.hp), int(GameState.max_hp)]
	# satchel
	UiKit.clear(satchel)
	var ids := GameState.ingredients.keys()
	ids.sort()
	for id in ids:
		var d: Dictionary = Alchemy.INGREDIENTS[id]
		var b := UiKit.chip("x%d" % GameState.ingredients[id], Color.html(d["color"]), _add_to_cauldron.bind(id), "", 60)
		b.icon = Sprites.herb(Color.html(d["color"]))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 14)
		_hover(b, "%s — %s" % [d["name"], d["desc"]])
		satchel.add_child(b)
	if ids.is_empty():
		satchel.add_child(UiKit.label("(empty — slay monsters and search the caves)", 14, UiKit.DIM))
	# cauldron
	UiKit.clear(cauldron_row)
	for i in 3:
		if i < cauldron.size():
			var d: Dictionary = Alchemy.INGREDIENTS[cauldron[i]]
			var b := UiKit.chip(d["name"].substr(0, 7), Color.html(d["color"]), _remove_from_cauldron.bind(i), "", 80)
			_hover(b, d["name"] + " (click to take back)")
			cauldron_row.add_child(b)
		else:
			cauldron_row.add_child(UiKit.empty_slot(Callable(), 80))
		if i < 2:
			cauldron_row.add_child(UiKit.label(" + ", 22, UiKit.DIM))
	brew_btn.disabled = cauldron.size() < 2
	# recipe book
	var t := ""
	for key in GameState.known_recipes:
		var pid: String = GameState.known_recipes[key]
		var parts: PackedStringArray = []
		for ing in key.split("+"):
			parts.append(Alchemy.ingredient_name(ing))
		t += "• %s = %s\n" % [" + ".join(parts), Alchemy.potion_name(pid)]
	if t == "":
		t = "(no recipes discovered yet)\n"
	t += "\nRumours overheard:\n"
	var n := mini(Alchemy.RUMORS.size(), 3 + GameState.depth)
	for i in n:
		t += "“%s”\n" % Alchemy.RUMORS[i]
	book.text = t
	# gun
	var g := GameState.gun()
	UiKit.clear(gun_tabs)
	for gi in GameState.guns.size():
		var gd: Dictionary = GameState.guns[gi]
		var oc := Color.html(Alchemy.POTIONS[gd["orb"]]["color"]) if gd["orb"] != "" else Color("3a4038")
		var tb := UiKit.chip("", oc, _select_gun.bind(gi), "", 0)
		tb.custom_minimum_size = Vector2(76, 40)
		tb.icon = Sprites.gun_tex(gd["frame"], oc, gd["orb"] != "")
		tb.expand_icon = true
		if gi == GameState.current_gun:
			tb.add_theme_stylebox_override("normal", UiKit.box(Color("2a2228"), UiKit.BRASS, 3, 2))
		_hover(tb, Attachments.gun_summary(gd))
		gun_tabs.add_child(tb)
	var scrap := UiKit.button("Scrap", _scrap_gun, 14)
	scrap.disabled = GameState.guns.size() <= 1
	_hover(scrap, "Break down the selected gun. Its attachments go to your spare parts; any potion in the orb is lost.")
	gun_tabs.add_child(scrap)
	frame_label.text = "%s — %d slots\nCast delay %.2fs · Reload %.2fs · Ether %d (+%d/s) · Spread %.1f°" % [
		g["name"], g["slots"].size(), g["cast_delay"], g["recharge"], int(g["ether"]), int(g["regen"]), g["spread"]]
	UiKit.clear(orb_row)
	if g["orb"] == "":
		orb_row.add_child(UiKit.label("Orb: empty — click a potion on your belt to pour it in", 14, UiKit.DIM))
	else:
		var ol := UiKit.label("Orb: %s (%d shots) — %s" % [Alchemy.potion_name(g["orb"]), g["charges"], Alchemy.INFUSE[g["orb"]]["desc"]], 14, Color.html(Alchemy.POTIONS[g["orb"]]["color"]))
		ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		orb_row.add_child(ol)
		orb_row.add_child(UiKit.button("Empty", _empty_orb, 14))
	UiKit.clear(chain_row)
	for i in g["slots"].size():
		var id: String = g["slots"][i]
		var b: Button
		if id == "":
			b = UiKit.empty_slot(_click_slot.bind(i), 52)
			_hover(b, "Empty slot %d" % (i + 1))
		else:
			b = _attachment_chip(id, _click_slot.bind(i), 52)
		chain_row.add_child(b)
		if i < g["slots"].size() - 1:
			var link := ColorRect.new()
			link.color = UiKit.BRASS.darkened(0.25)
			link.custom_minimum_size = Vector2(10, 4)
			link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			chain_row.add_child(link)
	if held == "":
		held_label.text = "In hand: nothing"
	else:
		held_label.text = "In hand: " + Attachments.get_def(held)["name"]
	UiKit.clear(bag_flow)
	for i in GameState.bag.size():
		bag_flow.add_child(_attachment_chip(GameState.bag[i], _click_bag.bind(i), 52))
	if GameState.bag.is_empty():
		bag_flow.add_child(UiKit.label("(no spare parts)", 14, UiKit.DIM))
	# shop
	UiKit.clear(shop_box)
	for i in shop.size():
		var it: Dictionary = shop[i]
		var row := HBoxContainer.new()
		var name_ := ""
		var tip := ""
		var col := UiKit.INK
		match it["type"]:
			"attachment":
				var d := Attachments.get_def(it["id"])
				name_ = d["name"]
				tip = "%s [%s] — %s  (ether %d)" % [d["name"], Attachments.kind_label(d["kind"]), d["desc"], d["cost"]]
				col = Color.html(d["color"])
			"ingredient":
				var d: Dictionary = Alchemy.INGREDIENTS[it["id"]]
				name_ = d["name"]
				tip = d["name"] + " — " + d["desc"]
				col = Color.html(d["color"])
			"potion":
				var d: Dictionary = Alchemy.POTIONS[it["id"]]
				name_ = d["name"]
				tip = d["name"] + " — " + d["desc"]
				col = Color.html(d["color"])
			"gun":
				name_ = "Gun: " + it["gun"]["name"]
				tip = Attachments.gun_summary(it["gun"]) + "\n(You can carry 4 guns.)"
				col = UiKit.BRASS
			"heal":
				name_ = "Bloodletting & rest (full heal)"
				tip = "The peddler insists it works."
				col = UiKit.BLOOD
		var l := UiKit.label(name_, 16, col if not it["sold"] else UiKit.DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(l)
		var b := UiKit.button("SOLD" if it["sold"] else "%dg" % it["price"], _buy.bind(i), 15)
		b.custom_minimum_size = Vector2(70, 0)
		b.disabled = it["sold"] or GameState.gold < it["price"]
		_hover(b, tip)
		_hover(l, tip)
		row.add_child(b)
		shop_box.add_child(row)
	# relics
	UiKit.clear(relic_box)
	if GameState.perks.is_empty():
		relic_box.add_child(UiKit.label("No relics yet — take one at the Sanctuary shrine.", 14, UiKit.DIM))
	for pid in GameState.perks:
		var row := HBoxContainer.new()
		var tr := TextureRect.new()
		tr.texture = Icons.perk(pid)
		tr.custom_minimum_size = Vector2(32, 32)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(tr)
		var l := UiKit.label(Perks.DEFS[pid]["name"], 15, Color("d0a0ff"))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		_hover(row, Perks.DEFS[pid]["name"] + " — " + Perks.DEFS[pid]["desc"])
		relic_box.add_child(row)
	# belt
	UiKit.clear(belt_row)
	for i in GameState.potions.size():
		var id: String = GameState.potions[i]
		if id == "":
			belt_row.add_child(UiKit.empty_slot(Callable(), 52))
		else:
			var d: Dictionary = Alchemy.POTIONS[id]
			var b := UiKit.chip("", Color.html(d["color"]), _pour.bind(i), "", 52)
			b.icon = Sprites.flask(Color.html(d["color"]))
			b.expand_icon = true
			_hover(b, "%s — drink: %s  ·  in a gun: %s  (click to pour into the bench gun)" % [d["name"], d["desc"], Alchemy.INFUSE[id]["desc"]])
			belt_row.add_child(b)


func _attachment_chip(id: String, cb: Callable, w: int) -> Button:
	var d := Attachments.get_def(id)
	var b := UiKit.chip("", Color.html(d["color"]), cb, "", w)
	b.icon = Icons.attachment(id)
	b.expand_icon = true
	_hover(b, "%s — %s\n%s" % [d["name"], d["desc"], Attachments.describe(id).replace("\n", "   ")])
	return b


func _hover(c: Control, text: String) -> void:
	c.mouse_entered.connect(func(): desc.text = text)


# ------------------------------------------------------------------ actions

func _add_to_cauldron(id: String) -> void:
	if cauldron.size() >= 3:
		return
	if GameState.take_ingredient(id):
		cauldron.append(id)
		refresh()


func _remove_from_cauldron(i: int) -> void:
	GameState.add_ingredient(cauldron[i])
	cauldron.remove_at(i)
	refresh()


func _on_brew() -> void:
	if cauldron.size() < 2:
		return
	if not GameState.potions.has(""):
		brew_result.text = "Your belt is full. Pour something out first."
		return
	var pid := Alchemy.brew(cauldron)
	var key := Alchemy.recipe_key(cauldron)
	cauldron.clear()
	GameState.add_potion(pid)
	if pid == "sludge":
		brew_result.text = "The mixture curdles into Murky Sludge. Still... it could be thrown."
	else:
		var fresh := not GameState.known_recipes.has(key)
		GameState.known_recipes[key] = pid
		brew_result.text = ("New recipe! " if fresh else "") + "You brewed " + Alchemy.potion_name(pid) + ". " + Alchemy.POTIONS[pid]["desc"]
	refresh()


func _click_slot(i: int) -> void:
	var g := GameState.gun()
	var cur: String = g["slots"][i]
	g["slots"][i] = held
	held = cur
	g["deck"] = 0
	GameState.changed.emit()


func _select_gun(i: int) -> void:
	GameState.select_gun(i)
	GameState.changed.emit()


func _scrap_gun() -> void:
	if GameState.guns.size() <= 1:
		return
	var g := GameState.gun()
	for id in g["slots"]:
		if id != "":
			GameState.bag.append(id)
	GameState.guns.remove_at(GameState.current_gun)
	GameState.current_gun = 0
	desc.text = "Scrapped the %s. Its parts are in your spare parts." % g["name"]
	GameState.changed.emit()


func _empty_orb() -> void:
	var g := GameState.gun()
	g["orb"] = ""
	g["charges"] = 0
	GameState.changed.emit()


func _click_bag(i: int) -> void:
	var id: String = GameState.bag[i]
	GameState.bag.remove_at(i)
	if held != "":
		GameState.bag.append(held)
	held = id
	GameState.changed.emit()


func _stow() -> void:
	if held != "":
		GameState.bag.append(held)
		held = ""
		GameState.changed.emit()


func _pour(i: int) -> void:
	var id: String = GameState.potions[i]
	var g := GameState.gun()
	g["orb"] = id
	g["charges"] = Alchemy.ORB_CHARGES
	GameState.potions[i] = ""
	desc.text = "Poured %s into the %s: %s." % [Alchemy.potion_name(id), g["name"], Alchemy.INFUSE[id]["desc"]]
	GameState.changed.emit()


func _roll_shop(depth: int) -> void:
	shop.clear()
	var keys := Attachments.DEFS.keys()
	for k in 4:
		var id: String = keys[rng.randi() % keys.size()]
		keys.erase(id)
		shop.append({"type": "attachment", "id": id, "price": int(Attachments.DEFS[id]["price"] * (1.0 + depth * 0.1)), "sold": false})
	var ing := Alchemy.INGREDIENTS.keys()
	for k in 3:
		shop.append({"type": "ingredient", "id": ing[rng.randi() % ing.size()], "price": 8 + depth * 2, "sold": false})
	var pots := ["theriac", "four_thieves", "greek_fire_flask", "quicksilver"]
	shop.append({"type": "potion", "id": pots[rng.randi() % pots.size()], "price": 30 + depth * 4, "sold": false})
	for k in 2:
		var g := Attachments.random_gun(rng, depth + 1)
		shop.append({"type": "gun", "id": "", "gun": g, "price": Attachments.gun_price(g), "sold": false})
	shop.append({"type": "heal", "id": "", "price": 15 + depth * 5, "sold": false})


func _buy(i: int) -> void:
	var it: Dictionary = shop[i]
	if it["sold"] or GameState.gold < it["price"]:
		return
	match it["type"]:
		"attachment":
			GameState.bag.append(it["id"])
		"ingredient":
			GameState.add_ingredient(it["id"])
		"potion":
			if not GameState.add_potion(it["id"]):
				desc.text = "Your belt is full."
				return
		"gun":
			if not GameState.add_gun(it["gun"]):
				desc.text = "You can only carry 4 guns. Scrap one at the bench first."
				return
		"heal":
			GameState.hp = GameState.max_hp
	GameState.gold -= it["price"]
	it["sold"] = true
	GameState.changed.emit()


func _on_descend() -> void:
	_stow()
	for id in cauldron:
		GameState.add_ingredient(id)
	cauldron.clear()
	closed.emit()
