class_name Hud
extends Control
## In-run overlay: health/steam/ether bars, guns, orb, potion belt, prompts, toasts.

var level: Level
var bars: Control
var info: Label
var status_label: Label
var belt_row: HBoxContainer
var guns_row: HBoxContainer
var gun_row: HBoxContainer
var gun_title: Label
var prompt: PanelContainer
var prompt_icon: TextureRect
var prompt_title: Label
var prompt_desc: Label
var prompt_chain: HBoxContainer
var toast_box: VBoxContainer
var perk_row: HBoxContainer
var bomb_label: Label
var _dirty := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	bars = Control.new()
	bars.position = Vector2(20, 16)
	bars.size = Vector2(320, 80)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(_draw_bars)
	add_child(bars)

	info = UiKit.label("", 18)
	info.position = Vector2(1140, 14)
	info.size = Vector2(280, 110)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(info)

	status_label = UiKit.label("", 16, UiKit.PLAGUE)
	status_label.position = Vector2(1140, 124)
	status_label.size = Vector2(280, 200)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(status_label)

	var belt_wrap := VBoxContainer.new()
	belt_wrap.position = Vector2(20, 672)
	belt_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(belt_wrap)
	bomb_label = UiKit.label("", 15, UiKit.INK)
	belt_wrap.add_child(bomb_label)
	belt_wrap.add_child(UiKit.label("Potions  [Tab] pick  [Q] drink  [R] pour into gun", 14, UiKit.DIM))
	belt_row = HBoxContainer.new()
	belt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	belt_wrap.add_child(belt_row)

	var gun_wrap := VBoxContainer.new()
	gun_wrap.position = Vector2(420, 640)
	gun_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gun_wrap)
	guns_row = HBoxContainer.new()
	guns_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gun_wrap.add_child(guns_row)
	gun_title = UiKit.label("", 14, UiKit.DIM)
	gun_wrap.add_child(gun_title)
	gun_row = HBoxContainer.new()
	gun_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gun_row.add_theme_constant_override("separation", 0)
	gun_wrap.add_child(gun_row)

	# Item prompt: picture + name + what it does.
	prompt = PanelContainer.new()
	prompt.add_theme_stylebox_override("panel", UiKit.box(Color(0.07, 0.06, 0.08, 0.92), UiKit.BRASS, 2, 10))
	prompt.position = Vector2(370, 380)
	prompt.custom_minimum_size = Vector2(700, 0)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.visible = false
	add_child(prompt)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 14)
	prompt.add_child(ph)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box(Color("18141a"), Color("4a3c30"), 2, 6))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ph.add_child(frame)
	prompt_icon = TextureRect.new()
	prompt_icon.custom_minimum_size = Vector2(80, 80)
	prompt_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prompt_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prompt_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(prompt_icon)
	var pv := VBoxContainer.new()
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(pv)
	prompt_title = UiKit.label("", 19, UiKit.BRASS)
	pv.add_child(prompt_title)
	prompt_desc = UiKit.label("", 15, UiKit.INK)
	prompt_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_desc.custom_minimum_size = Vector2(580, 0)
	pv.add_child(prompt_desc)
	prompt_chain = HBoxContainer.new()
	prompt_chain.add_theme_constant_override("separation", 2)
	pv.add_child(prompt_chain)

	perk_row = HBoxContainer.new()
	perk_row.position = Vector2(20, 92)
	perk_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(perk_row)

	toast_box = VBoxContainer.new()
	toast_box.position = Vector2(420, 120)
	toast_box.size = Vector2(600, 200)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)

	GameState.changed.connect(func(): _dirty = true)
	GameState.toast.connect(_on_toast)


func _on_toast(text: String, color: Color) -> void:
	var l := UiKit.label(text, 18, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(600, 0)
	toast_box.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)
	if toast_box.get_child_count() > 5:
		toast_box.get_child(0).queue_free()


func _process(_delta: float) -> void:
	if level == null or level.player == null or level.player.gun == null:
		return
	bars.queue_redraw()
	var pl := level.player
	info.text = "%s\nDepth %d\nGold %d\nSlain %d" % [LevelGen.biome_title(level.biome), GameState.depth, GameState.gold, GameState.kills]
	var st := ""
	var names := {"ward": "Plague Ward", "haste": "Haste", "fireproof": "Fireproof", "flight": "Phlogiston (endless steam)", "wrath": "Wrath", "ether": "Ether Flow", "regen": "Regenerating"}
	for k in pl.effects:
		st += "%s %ds\n" % [names.get(k, k), ceili(pl.effects[k])]
	if pl.burning > 0.0:
		st += "BURNING\n"
	status_label.text = st
	var target := level.interact_target()
	if target != null:
		var inf := level.interact_info(target)
		prompt.visible = not inf.is_empty()
		if not inf.is_empty():
			prompt_icon.texture = inf["icon"]
			prompt_title.text = inf["title"]
			prompt_desc.text = inf["desc"]
			var chain: Array = inf.get("chain", [])
			if prompt_chain.get_meta("ids", []) != chain:
				prompt_chain.set_meta("ids", chain.duplicate())
				UiKit.clear(prompt_chain)
				for id in chain:
					var cell := PanelContainer.new()
					cell.add_theme_stylebox_override("panel", UiKit.box(Color("18141a"), Color(Attachments.get_def(id)["color"]) if id != "" else Color("3a3028"), 1, 2))
					var tr := TextureRect.new()
					tr.custom_minimum_size = Vector2(30, 30)
					tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					if id != "":
						tr.texture = Icons.attachment(id)
					cell.add_child(tr)
					prompt_chain.add_child(cell)
			prompt.reset_size()
			prompt.position = Vector2(720 - prompt.size.x / 2, 600 - prompt.size.y - 60)
	else:
		prompt.visible = false
	if _dirty:
		_dirty = false
		_rebuild()
	_highlight_gun()


func _draw_bars() -> void:
	var pl := level.player if level else null
	if pl == null or pl.gun == null:
		return
	_bar(0, "HP", pl.hp / pl.max_hp, UiKit.BLOOD, "%d/%d" % [ceili(maxf(pl.hp, 0)), int(pl.max_hp)])
	var steam_c := Color("c8ccd4") if pl.flight > 0.2 else Color("c87a40")
	_bar(24, "Steam", pl.flight, steam_c, "endless" if pl.has_effect("flight") else "")
	_bar(48, "Ether", pl.gun.ether / pl.gun.ether_max(), Color("8ad040"), "%d" % int(pl.gun.ether))


func _bar(y: float, title: String, f: float, c: Color, txt: String) -> void:
	var font := bars.get_theme_default_font()
	bars.draw_string(font, Vector2(0, y + 15), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.DIM)
	var r := Rect2(56, y + 3, 200, 14)
	bars.draw_rect(r, Color("120f12"))
	bars.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(f, 0.0, 1.0), r.size.y)), c)
	bars.draw_rect(r, Color("4a3c30"), false, 2.0)
	if txt != "":
		bars.draw_string(font, Vector2(264, y + 15), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.INK)


func _rebuild() -> void:
	UiKit.clear(belt_row)
	for i in GameState.potions.size():
		var id: String = GameState.potions[i]
		var b: Button
		if id == "":
			b = UiKit.empty_slot(Callable(), 48)
		else:
			var d: Dictionary = Alchemy.POTIONS[id]
			b = UiKit.chip("", Color.html(d["color"]), Callable(), "", 48)
			b.icon = Sprites.flask(Color.html(d["color"]))
			b.expand_icon = true
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i == GameState.selected_potion:
			b.add_theme_stylebox_override("normal", UiKit.box(Color("2a2228"), UiKit.BRASS, 3, 2))
		belt_row.add_child(b)
	bomb_label.text = "Bombs  %s  [G] throw" % ("●".repeat(GameState.bombs) if GameState.bombs > 0 else "none")
	UiKit.clear(perk_row)
	for pid in GameState.perks:
		var tr := TextureRect.new()
		tr.texture = Icons.perk(pid)
		tr.custom_minimum_size = Vector2(30, 30)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		perk_row.add_child(tr)
	UiKit.clear(guns_row)
	for i in GameState.guns.size():
		var g: Dictionary = GameState.guns[i]
		var orb: String = g["orb"]
		var oc := Color.html(Alchemy.POTIONS[orb]["color"]) if orb != "" else Color("3a4038")
		var b := UiKit.chip(("%d" % (i + 1)) + (("  %d" % g["charges"]) if orb != "" else ""), oc, Callable(), "", 0)
		b.custom_minimum_size = Vector2(90, 34)
		b.icon = Sprites.gun_tex(g["frame"], oc, orb != "")
		b.expand_icon = true
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i == GameState.current_gun:
			b.add_theme_stylebox_override("normal", UiKit.box(Color("2a2228"), UiKit.BRASS, 3, 2))
		guns_row.add_child(b)
	UiKit.clear(gun_row)
	var g := GameState.gun()
	var orb_txt := ""
	if g["orb"] != "":
		orb_txt = "   ·   orb: %s (%d shots) — %s" % [Alchemy.potion_name(g["orb"]), g["charges"], Alchemy.INFUSE[g["orb"]]["desc"]]
	gun_title.text = g["name"] + orb_txt
	for i in g["slots"].size():
		var id: String = g["slots"][i]
		var b: Button
		if id == "":
			b = UiKit.empty_slot(Callable(), 40)
		else:
			var d := Attachments.get_def(id)
			b = UiKit.chip("", Color.html(d["color"]), Callable(), "", 40)
			b.icon = Icons.attachment(id)
			b.expand_icon = true
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gun_row.add_child(b)
		if i < g["slots"].size() - 1:
			var link := ColorRect.new()
			link.color = UiKit.BRASS.darkened(0.3)
			link.custom_minimum_size = Vector2(6, 4)
			link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			link.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gun_row.add_child(link)


func _highlight_gun() -> void:
	var idx: int = GameState.gun()["deck"]
	var k := 0
	for c in gun_row.get_children():
		if c is Button:
			c.modulate = Color(1.4, 1.3, 1.0) if k == idx else Color(0.85, 0.85, 0.85)
			k += 1
	gun_row.modulate = Color(0.6, 0.6, 0.6) if level.player.gun.recharging else Color(1, 1, 1)
