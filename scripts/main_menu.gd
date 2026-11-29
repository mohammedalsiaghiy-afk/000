extends Control

var menu_box: MarginContainer
var settings_box: CenterContainer
var _grad: GradientTexture2D

func _ready() -> void:
	theme = UIKit.make_theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("0b1030"), Color("43205f"), Color("d2566a")])
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	_grad = GradientTexture2D.new()
	_grad.gradient = g
	_grad.fill_from = Vector2(0, 0)
	_grad.fill_to = Vector2(0, 1)
	resized.connect(queue_redraw)

	menu_box = MarginContainer.new()
	menu_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		menu_box.add_theme_constant_override("margin_" + side, 80)
	add_child(menu_box)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vb.add_theme_constant_override("separation", 14)
	menu_box.add_child(vb)
	var title := Label.new()
	title.text = "TITLE"
	title.add_theme_font_size_override("font_size", 88)
	vb.add_child(title)
	var sub := Label.new()
	sub.text = "SUBTITLE"
	sub.add_theme_font_size_override("font_size", 30)
	sub.modulate = Color(1, 1, 1, 0.75)
	vb.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	vb.add_child(spacer)
	vb.add_child(_btn("PLAY", func(): get_tree().change_scene_to_file("res://scenes/game.tscn")))
	vb.add_child(_btn("SETTINGS", _open_settings))
	if not OS.has_feature("mobile"):
		vb.add_child(_btn("QUIT", func(): get_tree().quit()))

	settings_box = CenterContainer.new()
	settings_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_box.hide()
	add_child(settings_box)
	var sp := SettingsPanel.new()
	sp.closed.connect(func():
		settings_box.hide()
		menu_box.show())
	settings_box.add_child(sp)

func _btn(key: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = key
	b.custom_minimum_size = Vector2(340, 64)
	b.pressed.connect(cb)
	return b

func _open_settings() -> void:
	menu_box.hide()
	settings_box.show()

func _draw() -> void:
	draw_texture_rect(_grad, Rect2(Vector2.ZERO, size), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var x := -20.0
	while x < size.x:
		var w := rng.randf_range(50.0, 120.0)
		var h := rng.randf_range(140.0, 460.0)
		draw_rect(Rect2(x, size.y - h, w, h), Color("0a0c1f"))
		var wy := size.y - h + 14.0
		while wy < size.y - 10.0:
			var wx := x + 10.0
			while wx < x + w - 14.0:
				if rng.randf() > 0.68:
					draw_rect(Rect2(wx, wy, 8, 11), Color(1.0, 0.82, 0.48, 0.8))
				wx += 20.0
			wy += 26.0
		x += w + rng.randf_range(2.0, 14.0)
