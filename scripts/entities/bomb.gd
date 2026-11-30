class_name Bomb
extends PixelBody
## A thrown black-powder bomb. Bounces, burns its fuse, then blasts a big
## crater through anything — rock, brick and bone alike.

const FUSE := 2.0
const RADIUS := 24
const POWER := 9      # harder than any material, so nothing survives the blast
const DAMAGE := 70.0

var fuse := FUSE
var t := 0.0


func _ready() -> void:
	half_w = 2
	height = 5
	gravity = 420.0
	step_up = 0


func _physics_process(delta: float) -> void:
	if level == null:
		return
	t += delta
	fuse -= delta
	var vy_before := vel.y
	physics_move(delta)
	if hit_wall:
		vel.x = -vel.x * 0.5
	if on_floor:
		if vy_before > 60.0:
			vel.y = -vy_before * 0.35
		vel.x = move_toward(vel.x, 0.0, 200.0 * delta)
	# Fuse sparks
	if randi() % 2 == 0:
		level.fx.spawn(position + Vector2(1, -6), Vector2(randf_range(-20, 20), randf_range(-40, -10)), Color(1.0, 0.8, 0.3), 0.25, 0, 0.5)
	if fuse <= 0.0:
		_detonate()
	queue_redraw()


func _detonate() -> void:
	var c := center()
	var hard_before := 0
	for dy in range(-12, 13):
		for dx in range(-12, 13):
			if world.solid_at(int(c.x) + dx, int(c.y) + dy):
				hard_before += 1
	var killed := level.explode(c, RADIUS, DAMAGE, POWER, 0.3, true)
	if OS.get_cmdline_user_args().has("--smoke"):
		print("[smoke] bomb destroyed %d cells (%d solid near the centre before)" % [killed, hard_before])
	level.shake = maxf(level.shake, 9.0)
	level.add_flash(center(), 140.0, Color(1.0, 0.75, 0.4), 0.35)
	level.fx.burst(center(), Color(0.25, 0.22, 0.2), 30, 90.0, 1.4, -0.1)
	queue_free()


func _process(_delta: float) -> void:
	if level != null:
		level.add_light(position + Vector2(1, -6), 20.0, Color(1.0, 0.7, 0.3), 0.7)


func _draw() -> void:
	var blink := fuse < 0.7 and int(t * 16.0) % 2 == 0
	var body := Color(0.55, 0.15, 0.1) if blink else Color("1a1a20")
	draw_rect(Rect2(-2, -4, 5, 4), body)
	draw_rect(Rect2(-1, -5, 3, 6), body)
	draw_rect(Rect2(-1, -3, 1, 1), Color("4a4a56"))
	draw_rect(Rect2(0, -7, 1, 2), Color("7a6430"))
	draw_rect(Rect2(1, -8, 1, 1), Color(1.0, 0.9, 0.4))
