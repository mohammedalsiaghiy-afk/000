class_name SettingsPanel
extends PanelContainer

signal closed

var box: VBoxContainer

func _ready() -> void:
	custom_minimum_size = Vector2(780, 560)
	var outer := VBoxContainer.new()
	add_child(outer)
	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	outer.add_child(title)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	sc.add_child(box)
	_language_row()
	_slider("master", "MASTER", 0.0, 1.0, 0.05)
	_slider("music", "MUSIC", 0.0, 1.0, 0.05)
	_slider("sfx", "SFX", 0.0, 1.0, 0.05)
	_option("quality", "QUALITY", ["Q_LOW", "Q_MED", "Q_HIGH"])
	_slider("fov", "FOV", 60.0, 100.0, 1.0)
	_slider("sens", "SENS", 0.3, 2.5, 0.05)
	_toggle("invert_y", "INVERT_Y")
	_toggle("show_fps", "SHOW_FPS")
	_toggle("vibration", "VIBRATION")
	var back := Button.new()
	back.text = "BACK"
	back.pressed.connect(func(): closed.emit())
	outer.add_child(back)

func _row(label_key: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = label_key
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	box.add_child(h)
	return h

func _language_row() -> void:
	var h := _row("LANGUAGE")
	var ob := OptionButton.new()
	ob.add_item("English")
	ob.add_item("العربية")
	ob.selected = 0 if Settings.data["lang"] == "en" else 1
	ob.item_selected.connect(func(i: int): Settings.set_value("lang", ["en", "ar"][i]))
	h.add_child(ob)

func _slider(key: String, label: String, mn: float, mx: float, step: float) -> void:
	var h := _row(label)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.value = Settings.data[key]
	s.custom_minimum_size = Vector2(320, 44)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v: float): Settings.set_value(key, v))
	h.add_child(s)

func _option(key: String, label: String, items: Array) -> void:
	var h := _row(label)
	var ob := OptionButton.new()
	for it in items:
		ob.add_item(it)
	ob.selected = Settings.data[key]
	ob.item_selected.connect(func(i: int): Settings.set_value(key, i))
	h.add_child(ob)

func _toggle(key: String, label: String) -> void:
	var h := _row(label)
	var cb := CheckButton.new()
	cb.button_pressed = Settings.data[key]
	cb.toggled.connect(func(on: bool): Settings.set_value(key, on))
	h.add_child(cb)
