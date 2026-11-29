class_name TouchControls
extends Control

var player: Player
var move_id := -1
var look_id := -1
var swing_id := -1
var jump_id := -1
var move_origin := Vector2.ZERO
var move_pos := Vector2.ZERO
var swing_lbl: Label
var jump_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	swing_lbl = _lbl("SWING")
	jump_lbl = _lbl("JUMP")
	resized.connect(_layout)
	_layout()

func _lbl(key: String) -> Label:
	var l := Label.new()
	l.text = key
	l.custom_minimum_size = Vector2(160, 50)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 26)
	add_child(l)
	return l

func _swing_c() -> Vector2:
	return Vector2(size.x - 160.0, size.y - 170.0)

func _jump_c() -> Vector2:
	return Vector2(size.x - 340.0, size.y - 90.0)

func _layout() -> void:
	swing_lbl.position = _swing_c() - Vector2(80, 25)
	jump_lbl.position = _jump_c() - Vector2(80, 25)
	queue_redraw()

func _input(e: InputEvent) -> void:
	if player == null:
		return
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position
		if e.pressed:
			if p.distance_to(_swing_c()) < 110.0 and swing_id == -1:
				swing_id = e.index
				player.touch_swing = true
			elif p.distance_to(_jump_c()) < 90.0 and jump_id == -1:
				jump_id = e.index
				player.jump_request = true
			elif p.x < size.x * 0.4 and move_id == -1:
				move_id = e.index
				move_origin = p
				move_pos = p
			elif look_id == -1:
				look_id = e.index
		else:
			if e.index == swing_id:
				swing_id = -1
				player.touch_swing = false
			elif e.index == jump_id:
				jump_id = -1
			elif e.index == move_id:
				move_id = -1
				player.touch_move = Vector2.ZERO
			elif e.index == look_id:
				look_id = -1
		queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index == move_id:
			move_pos = e.position
			player.touch_move = ((move_pos - move_origin) / 90.0).limit_length(1.0)
			queue_redraw()
		elif e.index == look_id:
			player.look_delta += e.relative * 1.8

func _draw() -> void:
	var o := move_origin if move_id != -1 else Vector2(170, size.y - 150)
	var kp := move_pos if move_id != -1 else o
	draw_circle(o, 90.0, Color(1, 1, 1, 0.10))
	draw_arc(o, 90.0, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	draw_circle(o + (kp - o).limit_length(90.0), 38.0, Color(1, 1, 1, 0.35))
	draw_circle(_swing_c(), 100.0, Color(0.1, 0.76, 0.69, 0.55 if swing_id != -1 else 0.28))
	draw_circle(_jump_c(), 78.0, Color(1.0, 0.42, 0.3, 0.55 if jump_id != -1 else 0.28))
