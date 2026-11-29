class_name HUD
extends CanvasLayer

var speed_fx: ColorRect
var arrow: Polygon2D
var speed_lbl: Label
var fps_lbl: Label
var obj_title: Label
var obj_desc: Label
var dist_lbl: Label
var story_box: CenterContainer
var story_lbl: Label
var toast: Label
var pause_root: Control
var pause_menu: PanelContainer
var settings: SettingsPanel

var _title_key := ""
var _desc_key := ""
var _desc_arg := -1
var _story_key := ""
var _story_id := 0
var _toast_id := 0
var _speed := 0.0

const SPEED_FX := """
shader_type canvas_item;
uniform float intensity = 0.0;
float h(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void fragment() {
	vec2 uv = UV - 0.5;
	float r = length(uv);
	float a = atan(uv.y, uv.x);
	float streak = h(floor(a * 60.0) + floor(TIME * 12.0));
	float m = smoothstep(0.25, 0.7, r) * step(0.8, streak) * intensity;
	COLOR = vec4(1.0, 1.0, 1.0, m * 0.35);
}
"""

func place_arrow(pos: Vector2, rot: float, vis: bool) -> void:
	arrow.visible = vis
	arrow.position = pos
	arrow.rotation = rot

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.make_theme()
	add_child(root)

	speed_fx = ColorRect.new()
	speed_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	speed_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fx_shader := Shader.new()
	fx_shader.code = SPEED_FX
	var fx_mat := ShaderMaterial.new()
	fx_mat.shader = fx_shader
	speed_fx.material = fx_mat
	root.add_child(speed_fx)

	arrow = Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(0, -18), Vector2(14, 14), Vector2(0, 7), Vector2(-14, 14)])
	arrow.color = Color("19c3b1")
	arrow.hide()
	root.add_child(arrow)

	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 16
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)

	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.custom_minimum_size = Vector2(220, 0)
	top.add_child(left)
	speed_lbl = Label.new()
	speed_lbl.add_theme_font_size_override("font_size", 34)
	left.add_child(speed_lbl)
	fps_lbl = Label.new()
	fps_lbl.add_theme_font_size_override("font_size", 20)
	left.add_child(fps_lbl)

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(mid)
	obj_title = Label.new()
	obj_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	obj_title.add_theme_font_size_override("font_size", 32)
	mid.add_child(obj_title)
	obj_desc = Label.new()
	obj_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	obj_desc.add_theme_font_size_override("font_size", 22)
	obj_desc.modulate = Color(1, 1, 1, 0.8)
	mid.add_child(obj_desc)
	dist_lbl = Label.new()
	dist_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dist_lbl.add_theme_font_size_override("font_size", 26)
	dist_lbl.modulate = Color("19c3b1")
	mid.add_child(dist_lbl)

	var pb := Button.new()
	pb.text = "II"
	pb.custom_minimum_size = Vector2(70, 70)
	pb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pb.pressed.connect(toggle_pause)
	top.add_child(pb)

	story_box = CenterContainer.new()
	story_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	story_box.offset_top = -190
	story_box.offset_bottom = -24
	story_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_box.hide()
	root.add_child(story_box)
	var sp := PanelContainer.new()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_box.add_child(sp)
	story_lbl = Label.new()
	story_lbl.custom_minimum_size = Vector2(860, 0)
	story_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp.add_child(story_lbl)

	toast = Label.new()
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.offset_top = 210
	toast.add_theme_font_size_override("font_size", 28)
	toast.modulate = Color("ffb27a")
	toast.hide()
	root.add_child(toast)

	pause_root = Control.new()
	pause_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_root.hide()
	root.add_child(pause_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(cc)
	pause_menu = PanelContainer.new()
	cc.add_child(pause_menu)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(420, 0)
	vb.add_theme_constant_override("separation", 12)
	pause_menu.add_child(vb)
	var pt := Label.new()
	pt.text = "PAUSED"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 38)
	vb.add_child(pt)
	vb.add_child(_btn("RESUME", toggle_pause))
	vb.add_child(_btn("SETTINGS", func():
		pause_menu.hide()
		settings.show()))
	vb.add_child(_btn("MAIN_MENU", func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))
	settings = SettingsPanel.new()
	settings.hide()
	settings.closed.connect(func():
		settings.hide()
		pause_menu.show())
	cc.add_child(settings)
	_refresh()

func _btn(key: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = key
	b.custom_minimum_size = Vector2(0, 60)
	b.pressed.connect(cb)
	return b

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		toggle_pause()

func toggle_pause() -> void:
	var p := not get_tree().paused
	get_tree().paused = p
	pause_root.visible = p
	settings.hide()
	pause_menu.show()
	if p:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_dt: float) -> void:
	fps_lbl.visible = Settings.data["show_fps"]
	fps_lbl.text = "%d FPS" % Engine.get_frames_per_second()

func update_speed(kmh: float) -> void:
	_speed = kmh
	if speed_fx:
		(speed_fx.material as ShaderMaterial).set_shader_parameter("intensity", clampf((kmh - 60.0) / 60.0, 0.0, 1.0))
	speed_lbl.text = "%d %s" % [int(kmh), tr("KMH")]

func set_distance(m: float) -> void:
	dist_lbl.visible = m >= 0.0
	if m >= 0.0:
		dist_lbl.text = "%d %s" % [int(m), tr("METER")]

func set_objective(title_key: String, desc_key: String, arg: int = -1) -> void:
	_title_key = title_key
	_desc_key = desc_key
	_desc_arg = arg
	_refresh()

func _refresh() -> void:
	if obj_title == null:
		return
	obj_title.text = tr(_title_key) if _title_key != "" else ""
	if _desc_key == "":
		obj_desc.text = ""
	elif _desc_arg >= 0:
		obj_desc.text = tr(_desc_key) % _desc_arg
	else:
		obj_desc.text = tr(_desc_key)
	if _story_key != "":
		story_lbl.text = tr(_story_key)
	update_speed(_speed)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh()

func show_story(key: String, secs: float = 6.0) -> void:
	_story_key = key
	story_lbl.text = tr(key)
	story_box.show()
	_story_id += 1
	var id := _story_id
	await get_tree().create_timer(secs).timeout
	if id == _story_id:
		story_box.hide()
		_story_key = ""

func flash(key: String) -> void:
	toast.text = tr(key)
	toast.show()
	_toast_id += 1
	var id := _toast_id
	await get_tree().create_timer(1.4).timeout
	if id == _toast_id:
		toast.hide()
