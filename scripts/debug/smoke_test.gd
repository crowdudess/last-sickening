extends Node
## Automated playthrough used for testing: `godot --path . -- --smoke [outdir]`
## Starts a run, walks/flies/shoots, visits the apothecary, saves screenshots, quits.

var main: Node
var out_dir := "user://smoke"
var t := 0.0
var step := 0
var frames := 0
var fps_samples: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var i := args.find("--smoke")
	if i >= 0 and i + 1 < args.size():
		out_dir = args[i + 1]
	DirAccess.make_dir_recursive_absolute(out_dir)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("[smoke] saved ", name)


func _process(delta: float) -> void:
	t += delta
	frames += 1
	if main.level != null:
		fps_samples.append(Engine.get_frames_per_second())
	match step:
		0:
			if t > 0.5:
				_shot("00_title")
				main._new_run()
				step = 1
				t = 0.0
		1:
			Input.action_press("move_right")
			Input.warp_mouse(Vector2(1100, 380))
			if t > 1.2:
				_shot("01_level_start")
				step = 2
				t = 0.0
		2:
			Input.action_press("fire")
			if t > 0.4 and t < 1.4:
				Input.action_press("fly")
			else:
				Input.action_release("fly")
			if t > 2.0:
				_shot("02_combat")
				Input.action_release("fire")
				# Swap in an explosive build and blast the terrain.
				GameState.gun_slots[0] = "twin_barrel"
				GameState.gun_slots[1] = "brimstone"
				GameState.gun_slots[2] = "greek_fire"
				GameState.gun_slots[3] = "fuse_coupler"
				GameState.deck_index = 0
				step = 3
				t = 0.0
		3:
			Input.action_release("move_right")
			Input.action_press("fire")
			Input.warp_mouse(Vector2(900, 700))
			if t > 2.5:
				Input.action_release("fire")
				_shot("03_explosions")
				GameState.selected_potion = 0
				GameState.potions[1] = "greek_fire_flask"
				GameState.selected_potion = 1
				Input.action_press("throw")
				step = 4
				t = 0.0
		4:
			Input.action_release("throw")
			if t > 1.5:
				_shot("04_fire_spread")
				var lv: Level = main.level
				print("[smoke] avg world.step ms: ", lv.sim_usec / 1000.0 / maxf(1, lv.sim_frames))
				print("[smoke] enemies alive: ", lv.enemies.size(), "  player hp: ", lv.player.hp)
				lv.player.place(lv.get_children().filter(func(c): return c is Prop and c.kind == "exit")[0].position)
				step = 5
				t = 0.0
		5:
			if t > 1.0 and main.screen != null:
				GameState.add_ingredient("vinegar_salts")
				_shot("05_apothecary")
				var a: Apothecary = main.screen
				a._add_to_cauldron("garlic")
				a._add_to_cauldron("wormwood")
				a._on_brew()
				a._click_bag(0)
				a._click_slot(3)
				step = 6
				t = 0.0
		6:
			if t > 0.5:
				_shot("06_brewed")
				main.screen._on_descend()
				step = 7
				t = 0.0
		7:
			if t > 1.5:
				_shot("07_depth2")
				var avg := 0.0
				for f in fps_samples:
					avg += f
				print("[smoke] avg fps in levels: ", avg / maxf(1.0, fps_samples.size()))
				print("[smoke] done, depth=", GameState.depth)
				get_tree().quit()
