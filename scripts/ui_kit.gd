class_name UIKit
extends RefCounted
## Shared UI theme. SystemFont picks an Arabic-capable font installed on the device.

static func make_theme() -> Theme:
	var t := Theme.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Noto Sans Arabic", "Noto Naskh Arabic", "Droid Arabic Naskh", "Roboto", "Arial", "sans-serif"])
	t.default_font = f
	t.default_font_size = 26
	for cls in ["Button", "OptionButton"]:
		t.set_stylebox("normal", cls, _box(Color(0.10, 0.12, 0.25, 0.88)))
		t.set_stylebox("hover", cls, _box(Color(0.08, 0.45, 0.46, 0.95)))
		t.set_stylebox("pressed", cls, _box(Color(0.10, 0.76, 0.69, 1.0)))
		t.set_stylebox("focus", cls, StyleBoxEmpty.new())
		t.set_color("font_color", cls, Color.WHITE)
		t.set_color("font_hover_color", cls, Color.WHITE)
		t.set_color("font_pressed_color", cls, Color(0.02, 0.1, 0.1))
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.04, 0.05, 0.15, 0.93), 20))
	t.set_color("font_color", "Label", Color(0.95, 0.93, 1.0))
	return t

static func _box(c: Color, radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(14)
	return s
