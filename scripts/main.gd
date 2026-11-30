extends Node
## Top-level flow: title -> level -> apothecary -> level ... -> death -> title.

const VIEW_SHRINK := 3   # 1440x810 window -> 480x270 game pixels

var ui: CanvasLayer
var container: SubViewportContainer
var viewport: SubViewport
var level: Level
var hud: Hud
var screen: Control
var pause_label: Label


func _ready() -> void:
	_setup_input()
	_fit_window_to_screen()
	container = SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = VIEW_SHRINK
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(container)
	viewport = SubViewport.new()
	viewport.snap_2d_transforms_to_pixel = true
	viewport.snap_2d_vertices_to_pixel = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	container.add_child(viewport)

	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.make_theme()
	ui.add_child(root)
	ui.set_meta("root", root)

	pause_label = UiKit.label("PAUSED — Esc to resume", 32, UiKit.BRASS)
	pause_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pause_label.visible = false
	root.add_child(pause_label)
	process_mode = Node.PROCESS_MODE_ALWAYS
	container.process_mode = Node.PROCESS_MODE_PAUSABLE
	show_title()
	if OS.get_cmdline_user_args().has("--smoke"):
		var st: Node = load("res://scripts/debug/smoke_test.gd").new()
		st.main = self
		add_child(st)


## The game is laid out for 1440x810 and scaled to whatever the window is.
## Shrink the window if the screen is too small (laptops, 125-150% display scaling).
func _fit_window_to_screen() -> void:
	var win := get_window()
	if win.mode != Window.MODE_WINDOWED:
		return
	var screen := DisplayServer.screen_get_usable_rect(win.current_screen)
	if screen.size.x <= 0 or screen.size.y <= 0:
		return
	var max_size := Vector2(screen.size) * 0.9
	var want := Vector2(win.size)
	var k := minf(1.0, minf(max_size.x / want.x, max_size.y / want.y))
	if k < 1.0:
		win.size = Vector2i(want * k)
		win.position = screen.position + (screen.size - win.size) / 2


func _ui_root() -> Control:
	return ui.get_meta("root")


func _setup_input() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"fly": [KEY_W, KEY_SPACE, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"drink": [KEY_Q],
		"load_orb": [KEY_R],
		"potion_next": [KEY_TAB],
		"interact": [KEY_E],
		"bomb": [KEY_G],
		"gun_1": [KEY_1], "gun_2": [KEY_2], "gun_3": [KEY_3], "gun_4": [KEY_4],
		"pause": [KEY_ESCAPE],
		"fullscreen": [KEY_F11],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", mb)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		var win := get_window()
		win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if event.is_action_pressed("pause") and level != null and screen == null:
		get_tree().paused = not get_tree().paused
		pause_label.visible = get_tree().paused


func _clear_screen() -> void:
	if screen != null:
		screen.queue_free()
		screen = null


func _set_cursor(game: bool) -> void:
	if game:
		var img := Sprites.crosshair()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		Input.set_custom_mouse_cursor(ImageTexture.create_from_image(img), Input.CURSOR_ARROW, Vector2(17, 17))
	else:
		Input.set_custom_mouse_cursor(null)


# ------------------------------------------------------------------ screens

func show_title() -> void:
	_end_level()
	_clear_screen()
	_set_cursor(false)
	var s := Control.new()
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("0b0a0e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(center)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	center.add_child(v)
	var doc := TextureRect.new()
	doc.texture = Sprites.tex("doctor_a", Sprites.DOCTOR_A)
	doc.custom_minimum_size = Vector2(13 * 8, 15 * 8)
	doc.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	doc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	doc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.add_child(doc)
	var t := UiKit.label("LAST SICKENING", 56, UiKit.BRASS)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := UiKit.label("Anno Domini 1348. The Black Death has come to the city.\nDescend through sewers and catacombs to the root of the pestilence.", 18, UiKit.DIM)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var b := UiKit.button("Take the Carriage", _new_run, 26)
	v.add_child(b)
	var c := UiKit.label(
		"A / D  move      W / Space  jump, hold for steam jetpack      S  drop      E  take gun      G  throw bomb\n" +
		"Mouse  aim      LMB  fire      1-4 / wheel  switch gun      Tab  pick potion      Q  drink      R  pour potion into gun      Esc  pause", 15, UiKit.INK)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(c)
	_ui_root().add_child(s)
	screen = s


func _new_run() -> void:
	GameState.reset_run()
	start_level()


var loading := false


func start_level(hub: bool = false) -> void:
	if loading:
		return
	loading = true
	_clear_screen()
	_end_level()
	get_tree().paused = false
	_set_cursor(false)
	# Big levels take a moment to carve: show a card first.
	var card := Control.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("0b0a0e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(center)
	var v := VBoxContainer.new()
	center.add_child(v)
	var biome := "The Sanctuary" if hub else LevelGen.biome_title(LevelGen.biome_of(GameState.depth))
	var t := UiKit.label(biome, 40, UiKit.BRASS)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := UiKit.label(("A moment's rest before depth %d..." if hub else "Depth %d — descending...") % GameState.depth, 20, UiKit.DIM)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	_ui_root().add_child(card)
	screen = card
	await get_tree().process_frame
	await get_tree().process_frame
	var lv := Level.new()
	viewport.add_child(lv)
	var t0 := Time.get_ticks_msec()
	lv.build(GameState.depth, hub)
	print("Level %d (%s) generated in %d ms" % [GameState.depth, lv.biome, Time.get_ticks_msec() - t0])
	level = lv
	_clear_screen()
	loading = false
	level.completed.connect(_on_level_completed)
	level.player_died.connect(_on_player_died)
	level.open_station.connect(open_station)
	hud = Hud.new()
	hud.level = level
	_ui_root().add_child(hud)
	_ui_root().move_child(pause_label, -1)
	_set_cursor(true)
	if hub:
		GameState.say("The Sanctuary — shop, relic shrine, healing font, cauldron & bench", UiKit.BRASS)
		GameState.say("Take the glowing portal on the right to descend to depth %d." % GameState.depth, UiKit.DIM)
	elif not level.intro_running():
		GameState.say("%s — Depth %d" % [LevelGen.biome_title(level.biome), GameState.depth], UiKit.BRASS)
	GameState.changed.emit()


func _end_level() -> void:
	if level != null:
		level.queue_free()
		level = null
	if hud != null:
		hud.queue_free()
		hud = null


func _on_level_completed() -> void:
	GameState.hp = level.player.hp
	if level.is_hub:
		call_deferred("start_level", false)
	else:
		GameState.depth += 1
		call_deferred("start_level", true)


## Cauldron / gunsmith's bench in the Sanctuary: opens over the paused game.
func open_station(_kind: String) -> void:
	if screen != null:
		return
	get_tree().paused = true
	_set_cursor(false)
	var a := Apothecary.new()
	_ui_root().add_child(a)
	a.open(GameState.depth)
	a.closed.connect(_close_station)
	screen = a
	if hud != null:
		hud.visible = false


func _close_station() -> void:
	_clear_screen()
	if hud != null:
		hud.visible = true
	get_tree().paused = false
	_set_cursor(true)
	if level != null and level.player != null:
		level.player.hp = GameState.hp
		level.player.max_hp = GameState.max_hp


func _on_player_died() -> void:
	get_tree().create_timer(1.6).timeout.connect(show_death)


func show_death() -> void:
	_clear_screen()
	_set_cursor(false)
	var s := Control.new()
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.0, 0.0, 0.85)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.add_child(center)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(600, 0)
	v.add_theme_constant_override("separation", 16)
	center.add_child(v)
	var t := UiKit.label("THE SICKNESS TAKES YOU", 44, UiKit.BLOOD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := UiKit.label("Reached depth %d · %d monsters slain · %d gold" % [GameState.depth, GameState.kills, GameState.gold], 20, UiKit.INK)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	v.add_child(UiKit.button("Try again", _new_run, 24))
	v.add_child(UiKit.button("Title", show_title, 20))
	_ui_root().add_child(s)
	screen = s
