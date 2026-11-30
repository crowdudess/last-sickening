extends Node
## Automated playthrough used for testing: `godot --path . -- --smoke [outdir]`
## Starts a run, walks/flies/shoots, visits the apothecary, saves screenshots, quits.

var main: Node
var out_dir := "user://smoke"
var t := 0.0
var step := 0
var frames := 0
var fps_samples: Array = []
var level_frames := 0


func _settled() -> bool:
	if main.level == null:
		return false
	level_frames += 1
	return level_frames > 40


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var i := args.find("--smoke")
	if i >= 0 and i + 1 < args.size():
		out_dir = args[i + 1]
	DirAccess.make_dir_recursive_absolute(out_dir)


func _shot(name: String) -> void:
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
			if main.level == null:
				return
			if main.level.intro_running():
				if t > 1.6 and t < 1.7:
					_shot("01a_carriage_arriving")
				return
			if t > 0.3 and fps_samples.size() > 0 and not has_meta("shot_street"):
				set_meta("shot_street", true)
				_shot("01b_street")
			Input.action_press("move_right")
			Input.warp_mouse(Vector2(1100, 380))
			if t > 2.5:
				_shot("01c_walking")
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
				# Swap in an explosive build, load an orb, and blast the terrain.
				var g := GameState.gun()
				g["slots"] = ["twin_barrel", "brimstone", "greek_fire", "fuse_coupler"]
				g["deck"] = 0
				GameState.potions[1] = "acid_flask"
				GameState.selected_potion = 1
				main.level.player.load_orb()
				main.level.player.throw_bomb()
				print("[smoke] bombs left: ", GameState.bombs)
				step = 3
				t = 0.0
		3:
			Input.action_release("move_right")
			Input.action_press("fire")
			Input.warp_mouse(Vector2(900, 700))
			if t > 2.5:
				Input.action_release("fire")
				_shot("03_explosions")
				# Pick up a looted gun from the floor.
				var lv0: Level = main.level
				var rg := Attachments.random_gun(RandomNumberGenerator.new(), 3)
				lv0.spawn_gun(rg, lv0.player.position)
				Input.action_press("interact")
				step = 4
				t = 0.0
		4:
			Input.action_release("interact")
			if t > 0.2 and not has_meta("checked_gun"):
				set_meta("checked_gun", true)
				print("[smoke] guns carried: ", GameState.guns.size(), "  current: ", GameState.gun()["name"])
				Input.action_press("fly")
			if t > 1.0:
				Input.action_release("fly")
			if t > 1.5:
				_shot("04_fire_spread")
				var lv: Level = main.level
				print("[smoke] avg world.step ms: ", lv.sim_usec / 1000.0 / maxf(1, lv.sim_frames))
				print("[smoke] enemies alive: ", lv.enemies.size(), "  player hp: ", lv.player.hp)
				lv.player.place(lv.get_children().filter(func(c): return c is Prop and c.kind == "exit")[0].position)
				step = 5
				t = 0.0
		5:
			# Sanctuary: wait for it to load.
			if main.level == null or not main.level.is_hub or not _settled():
				return
			if not has_meta("hub_shot"):
				set_meta("hub_shot", true)
				GameState.gold = 600
				_shot("05a_sanctuary")
				t = 0.0
				return
			var lv: Level = main.level
			var shops := lv.interactables.filter(func(p): return p.kind == "shop")
			var perks := lv.interactables.filter(func(p): return p.kind == "perk")
			var font = lv.interactables.filter(func(p): return p.kind == "font")[0]
			var bench = lv.interactables.filter(func(p): return p.kind == "bench")[0]
			if t > 0.2 and not has_meta("s1"):
				set_meta("s1", true)
				lv.player.place(shops[0].position + Vector2(0, 6))
			elif t > 0.6 and not has_meta("s2"):
				set_meta("s2", true)
				_shot("05b_shop_prompt")
				lv.interact()
				lv.player.place(shops[4].position + Vector2(0, 6))
			elif t > 1.0 and not has_meta("s3"):
				set_meta("s3", true)
				_shot("05c_gun_prompt")
				lv.player.place(perks[1].position + Vector2(0, 20))
			elif t > 1.4 and not has_meta("s4"):
				set_meta("s4", true)
				_shot("05d_relic_prompt")
				lv.interact()
				print("[smoke] relics: ", GameState.perks)
				lv.player.place(font.position + Vector2(0, 8))
			elif t > 1.8 and not has_meta("s5"):
				set_meta("s5", true)
				lv.interact()
				lv.player.place(bench.position)
			elif t > 2.2 and not has_meta("s6"):
				set_meta("s6", true)
				_shot("05e_bench_prompt")
				lv.interact()
			elif t > 2.6 and main.screen != null:
				GameState.add_ingredient("vinegar_salts")
				_shot("06_bench_screen")
				var a: Apothecary = main.screen
				a._add_to_cauldron("garlic")
				a._add_to_cauldron("wormwood")
				a._on_brew()
				a._click_bag(0)
				a._click_slot(0)
				step = 6
				t = 0.0
		6:
			if t > 0.5:
				_shot("06b_brewed")
				main.screen._on_descend()
				var lv: Level = main.level
				lv.player.place(lv.get_children().filter(func(c): return c is Prop and c.kind == "exit")[0].position + Vector2(0, 8))
				level_frames = 0
				step = 7
				t = 0.0
		7:
			if main.level != null and main.level.is_hub:
				return
			if _settled():
				_shot("07_sewers_depth2")
				GameState.depth = 3
				main.start_level()
				level_frames = 0
				step = 8
				t = 0.0
		8:
			if _settled():
				_shot("08_catacombs")
				GameState.depth = 5
				main.start_level()
				level_frames = 0
				step = 9
				t = 0.0
		9:
			if _settled():
				_shot("09_plague_pits")
				var avg := 0.0
				for f in fps_samples:
					avg += f
				print("[smoke] avg fps in levels: ", avg / maxf(1.0, fps_samples.size()))
				print("[smoke] done, depth=", GameState.depth)
				get_tree().quit()
