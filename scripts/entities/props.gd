class_name Prop
extends Node2D
## Static decorations that matter: the exit hatch and hanging lanterns.

var level: Level
var kind := "lantern"   # lantern | exit
var t := 0.0


func _process(delta: float) -> void:
	t += delta
	if level == null:
		return
	if kind == "lantern":
		# Lanterns fall if the ceiling above them is destroyed.
		if not level.world.solid_at(int(position.x), int(position.y) - 7) and level.world.get_mat(int(position.x), int(position.y) + 1) == 0:
			position.y += 1
		level.add_light(position, 70.0 + sin(t * 3.0) * 3.0, Color(1.0, 0.7, 0.35), 0.8)
	else:
		level.add_light(position, 60.0, Color(0.5, 1.0, 0.6), 0.9)
		var pl := level.player
		if pl != null and not pl.dead and pl.center().distance_to(position) < 10.0:
			level.complete()
	queue_redraw()


func _draw() -> void:
	if kind == "lantern":
		draw_line(Vector2(0, -7), Vector2(0, -4), Color(0.25, 0.22, 0.2))
		draw_rect(Rect2(-2, -4, 5, 1), Color(0.3, 0.25, 0.2))
		draw_rect(Rect2(-1, -3, 3, 4), Color(1.0, 0.75 + sin(t * 9.0) * 0.1, 0.35))
		draw_rect(Rect2(-2, 1, 5, 1), Color(0.3, 0.25, 0.2))
	else:
		for k in 3:
			var r := 9.0 - k * 2.5 + sin(t * 2.0 + k) * 1.0
			draw_arc(Vector2.ZERO, r, t * (1.0 + k) , t * (1.0 + k) + TAU * 0.75, 16, Color(0.55, 1.0, 0.6, 0.8 - k * 0.2), 1.0)
		draw_rect(Rect2(-1, -1, 2, 2), Color(0.9, 1.0, 0.9))
