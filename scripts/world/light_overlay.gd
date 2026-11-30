class_name LightOverlay
extends CanvasLayer
## Full-screen multiply pass: darkness everywhere except near light sources.

const MAX_LIGHTS := 64

var level: Level
var rect: ColorRect
var mat: ShaderMaterial
var ambient := Color(0.18, 0.17, 0.2)
var sky_y := -1          # world y of the street (depth 1), moonlight above it
var moon := Color(0.26, 0.28, 0.4)


func _init() -> void:
	layer = 1
	process_priority = 100
	rect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
render_mode blend_mul;
uniform vec2 view_size = vec2(480.0, 270.0);
uniform int light_count = 0;
uniform vec4 lights[%d];
uniform vec4 light_cols[%d];
uniform vec3 ambient = vec3(0.3);
uniform float sky_screen_y = -10000.0;
uniform vec3 moon = vec3(0.25);
void fragment() {
	vec2 p = floor(UV * view_size);
	vec3 acc = ambient + moon * clamp((sky_screen_y - p.y) / 30.0 + 0.3, 0.0, 1.0);
	for (int i = 0; i < %d; i++) {
		if (i >= light_count) { break; }
		vec4 L = lights[i];
		float d = distance(p, L.xy);
		float f = clamp(1.0 - d / L.z, 0.0, 1.0);
		acc += light_cols[i].rgb * (f * f) * L.w;
	}
	COLOR = vec4(min(acc, vec3(1.0)), 1.0);
}
""" % [MAX_LIGHTS, MAX_LIGHTS, MAX_LIGHTS]
	mat.shader = sh
	rect.material = mat
	add_child(rect)


func _process(_delta: float) -> void:
	if level == null:
		return
	var vp := level.get_viewport()
	var size := Vector2(vp.get_visible_rect().size)
	var xf := vp.get_canvas_transform()
	var screen := Rect2(Vector2.ZERO, size).grow(80.0)
	var ls: Array = []
	var cs: Array = []
	for L in level.light_list:
		if ls.size() >= MAX_LIGHTS:
			break
		var sp: Vector2 = xf * (L[0] as Vector2)
		if not screen.has_point(sp):
			continue
		ls.append(Vector4(sp.x, sp.y, L[1], L[3]))
		var c: Color = L[2]
		cs.append(Vector4(c.r, c.g, c.b, 1.0))
	var n := ls.size()
	while ls.size() < MAX_LIGHTS:
		ls.append(Vector4.ZERO)
		cs.append(Vector4.ZERO)
	mat.set_shader_parameter("view_size", size)
	mat.set_shader_parameter("light_count", n)
	mat.set_shader_parameter("lights", ls)
	mat.set_shader_parameter("light_cols", cs)
	mat.set_shader_parameter("ambient", Vector3(ambient.r, ambient.g, ambient.b))
	mat.set_shader_parameter("sky_screen_y", (xf * Vector2(0, sky_y)).y if sky_y >= 0 else -10000.0)
	mat.set_shader_parameter("moon", Vector3(moon.r, moon.g, moon.b))
	level.light_list.clear()
