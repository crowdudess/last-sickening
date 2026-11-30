class_name Hud
extends Control
## In-run overlay: health/flight/ether bars, gold, potion belt, gun chain, statuses, toasts.

var level: Level
var bars: Control
var info: Label
var status_label: Label
var belt_row: HBoxContainer
var gun_row: HBoxContainer
var gun_title: Label
var toast_box: VBoxContainer
var _dirty := true


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	bars = Control.new()
	bars.position = Vector2(20, 16)
	bars.size = Vector2(300, 80)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(_draw_bars)
	add_child(bars)

	info = UiKit.label("", 18)
	info.position = Vector2(1180, 14)
	info.size = Vector2(240, 80)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(info)

	status_label = UiKit.label("", 16, UiKit.PLAGUE)
	status_label.position = Vector2(1180, 120)
	status_label.size = Vector2(240, 200)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(status_label)

	var belt_wrap := VBoxContainer.new()
	belt_wrap.position = Vector2(20, 700)
	belt_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(belt_wrap)
	belt_wrap.add_child(UiKit.label("Potions  [1-4] select  [Q] drink  [F] throw", 14, UiKit.DIM))
	belt_row = HBoxContainer.new()
	belt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	belt_wrap.add_child(belt_row)

	var gun_wrap := VBoxContainer.new()
	gun_wrap.position = Vector2(470, 700)
	gun_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gun_wrap)
	gun_title = UiKit.label("", 14, UiKit.DIM)
	gun_wrap.add_child(gun_title)
	gun_row = HBoxContainer.new()
	gun_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gun_row.add_theme_constant_override("separation", 0)
	gun_wrap.add_child(gun_row)

	toast_box = VBoxContainer.new()
	toast_box.position = Vector2(470, 120)
	toast_box.size = Vector2(500, 200)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)

	GameState.changed.connect(func(): _dirty = true)
	GameState.toast.connect(_on_toast)


func _on_toast(text: String, color: Color) -> void:
	var l := UiKit.label(text, 18, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(500, 0)
	toast_box.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)
	if toast_box.get_child_count() > 5:
		toast_box.get_child(0).queue_free()


func _process(_delta: float) -> void:
	if level == null or level.player == null:
		return
	bars.queue_redraw()
	var pl := level.player
	info.text = "%s\nDepth %d\nGold %d\nSlain %d" % [LevelGen.biome_title(level.biome), GameState.depth, GameState.gold, GameState.kills]
	var st := ""
	var names := {"ward": "Plague Ward", "haste": "Haste", "fireproof": "Fireproof", "flight": "Featherfall", "wrath": "Wrath", "ether": "Ether Flow", "regen": "Regenerating"}
	for k in pl.effects:
		st += "%s %ds\n" % [names.get(k, k), ceili(pl.effects[k])]
	if pl.burning > 0.0:
		st += "BURNING\n"
	status_label.text = st
	if _dirty:
		_dirty = false
		_rebuild()
	_highlight_gun()


func _draw_bars() -> void:
	var pl := level.player if level else null
	if pl == null:
		return
	_bar(0, "HP", pl.hp / pl.max_hp, UiKit.BLOOD, "%d/%d" % [ceili(maxf(pl.hp, 0)), int(pl.max_hp)])
	_bar(24, "Wings", pl.flight, Color("7a9ac8"), "")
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
			b = UiKit.chip(str(i + 1), Color.html(d["color"]), Callable(), d["name"] + "\n" + d["desc"], 48)
			b.icon = Sprites.flask(Color.html(d["color"]))
			b.expand_icon = true
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i == GameState.selected_potion:
			b.add_theme_stylebox_override("normal", UiKit.box(Color("2a2228"), UiKit.BRASS, 3, 2))
		belt_row.add_child(b)
	UiKit.clear(gun_row)
	var fr := GameState.frame_def()
	gun_title.text = "%s   [LMB] fire — chain reads left to right" % fr["name"]
	for i in GameState.gun_slots.size():
		var id: String = GameState.gun_slots[i]
		var b: Button
		if id == "":
			b = UiKit.empty_slot(Callable(), 44)
		else:
			var d := Attachments.get_def(id)
			b = UiKit.chip(d["abbr"], Color.html(d["color"]), Callable(), "", 44)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gun_row.add_child(b)
		if i < GameState.gun_slots.size() - 1:
			var link := ColorRect.new()
			link.color = UiKit.BRASS.darkened(0.3)
			link.custom_minimum_size = Vector2(8, 4)
			link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			link.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gun_row.add_child(link)


func _highlight_gun() -> void:
	var idx := GameState.deck_index
	var k := 0
	for c in gun_row.get_children():
		if c is Button:
			c.modulate = Color(1.4, 1.3, 1.0) if k == idx else Color(0.85, 0.85, 0.85)
			k += 1
	if level.player.gun.recharging:
		gun_row.modulate = Color(0.6, 0.6, 0.6)
	else:
		gun_row.modulate = Color(1, 1, 1)
