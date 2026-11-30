class_name UiKit
extends RefCounted
## Small helpers so the UI can be built entirely from code.

const INK := Color("e8dcc0")
const DIM := Color("9a8f7a")
const BRASS := Color("c8a858")
const BLOOD := Color("c03838")
const PLAGUE := Color("9ab040")
const BG := Color("141218")
const PANEL := Color("1e1a20")
const EDGE := Color("4a3c30")


static func box(bg: Color = PANEL, edge: Color = EDGE, border: int = 2, pad: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_content_margin_all(pad)
	return s


static func make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 18
	th.set_color("font_color", "Label", INK)
	th.set_stylebox("normal", "Button", box(Color("2a2228"), EDGE, 2, 6))
	th.set_stylebox("hover", "Button", box(Color("3a2e30"), BRASS, 2, 6))
	th.set_stylebox("pressed", "Button", box(Color("4a3a30"), BRASS, 2, 6))
	th.set_stylebox("disabled", "Button", box(Color("1a1618"), Color("2a2420"), 2, 6))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", INK)
	th.set_color("font_hover_color", "Button", Color("fff0c8"))
	th.set_color("font_disabled_color", "Button", Color("5a5048"))
	th.set_stylebox("panel", "PanelContainer", box())
	th.set_stylebox("panel", "TooltipPanel", box(Color("100e12"), BRASS, 1, 6))
	th.set_color("font_color", "TooltipLabel", INK)
	return th


static func label(text: String, size: int = 18, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, cb: Callable, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func chip(text: String, color: Color, cb: Callable, tip: String = "", w: int = 56) -> Button:
	## A square slot button tinted by item color.
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, w)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	var n := box(color.darkened(0.7), color.darkened(0.2), 2, 2)
	var h := box(color.darkened(0.55), color.lightened(0.2), 2, 2)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_color_override("font_color", color.lightened(0.35))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func empty_slot(cb: Callable, w: int = 56) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, w)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", box(Color("18141a"), Color("3a3028"), 2, 2))
	b.add_theme_stylebox_override("hover", box(Color("221c22"), BRASS, 2, 2))
	b.add_theme_stylebox_override("pressed", box(Color("221c22"), BRASS, 2, 2))
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
