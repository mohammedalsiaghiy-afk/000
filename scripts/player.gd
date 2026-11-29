class_name Player
extends CharacterBody3D

signal no_anchor

const GRAV := 24.0

var yaw := 0.0
var pitch := -0.2
var look_delta := Vector2.ZERO
var touch_move := Vector2.ZERO
var touch_swing := false
var jump_request := false

var swinging := false
var anchor := Vector3.ZERO
var rope_len := 0.0
var last_safe := Vector3(0, 2, 0)
var attach_cd := 0.0
var _msg_cd := 0.0
var phase := 0.0
var _desktop := true

var pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var model: Node3D
var torso: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var rope: MeshInstance3D
var scarf: Array[Node3D] = []
var trauma := 0.0
var _was_floor := false
var _pre_vy := 0.0
var wind_player: AudioStreamPlayer
var thwip_player: AudioStreamPlayer

func _ready() -> void:
	_desktop = not DisplayServer.is_touchscreen_available()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	_build_model()
	_build_camera()
	_build_rope()
	_build_audio()
	if _desktop:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ---------- construction ----------
func _mat(c: Color, rough: float = 0.6, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m

func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _limb(parent: Node3D, pos: Vector3, length: float, r: float, mat: Material, end_mat: Material = null) -> Node3D:
	var pv := Node3D.new()
	pv.position = pos
	parent.add_child(pv)
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = length
	_mesh(pv, cm, Vector3(0, -length * 0.5, 0), mat)
	if end_mat != null:
		var em := SphereMesh.new()
		em.radius = r * 1.3
		em.height = r * 2.6
		_mesh(pv, em, Vector3(0, -length, 0), end_mat)
	return pv

func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	var suit := _mat(Color("1fb8a8"), 0.45)
	var dark := _mat(Color("16203a"), 0.5)
	var accent := _mat(Color("ff6a4d"), 0.4, 0.6)
	torso = Node3D.new()
	torso.position = Vector3(0, 0.85, 0)
	model.add_child(torso)
	var tm := CapsuleMesh.new()
	tm.radius = 0.24
	tm.height = 0.8
	_mesh(torso, tm, Vector3(0, 0.4, 0), suit)
	var belt := CylinderMesh.new()
	belt.top_radius = 0.25
	belt.bottom_radius = 0.25
	belt.height = 0.08
	_mesh(torso, belt, Vector3(0, 0.05, 0), accent)
	var chest := SphereMesh.new()
	chest.radius = 0.09
	chest.height = 0.18
	var ch := _mesh(torso, chest, Vector3(0, 0.6, -0.2), accent)
	ch.scale = Vector3(1, 1, 0.3)
	var hm := SphereMesh.new()
	hm.radius = 0.19
	hm.height = 0.38
	_mesh(torso, hm, Vector3(0, 0.98, 0), dark)
	var eye := SphereMesh.new()
	eye.radius = 0.05
	eye.height = 0.1
	for sx in [-1.0, 1.0]:
		var e := _mesh(torso, eye, Vector3(sx * 0.08, 1.0, -0.15), _mat(Color.WHITE, 0.2, 2.0))
		e.scale = Vector3(1.3, 0.6, 0.6)
	arm_l = _limb(torso, Vector3(-0.32, 0.72, 0), 0.7, 0.08, suit, dark)
	arm_r = _limb(torso, Vector3(0.32, 0.72, 0), 0.7, 0.08, suit, dark)
	leg_l = _limb(model, Vector3(-0.12, 0.85, 0), 0.85, 0.1, dark, accent)
	leg_r = _limb(model, Vector3(0.12, 0.85, 0), 0.85, 0.1, dark, accent)
	_build_scarf(accent)

func _build_scarf(mat: Material) -> void:
	var parent: Node3D = torso
	var pos := Vector3(0, 0.82, 0.12)
	for i in 5:
		var pv := Node3D.new()
		pv.position = pos
		parent.add_child(pv)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.2, 0.02)
		_mesh(pv, bm, Vector3(0, -0.1, 0), mat)
		scarf.append(pv)
		parent = pv
		pos = Vector3(0, -0.2, 0)

func _build_camera() -> void:
	pivot = Node3D.new()
	pivot.position = Vector3(0, 1.5, 0)
	add_child(pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 6.0
	arm.margin = 0.3
	var ss := SphereShape3D.new()
	ss.radius = 0.3
	arm.shape = ss
	arm.add_excluded_object(get_rid())
	pivot.add_child(arm)
	cam = Camera3D.new()
	cam.fov = Settings.data["fov"]
	cam.far = 1500.0
	arm.add_child(cam)
	cam.current = true

func _build_rope() -> void:
	rope = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 1.0)
	rope.mesh = bm
	rope.material_override = _mat(Color("e9fffb"), 0.3, 1.5)
	rope.top_level = true
	rope.visible = false
	add_child(rope)

func _build_audio() -> void:
	wind_player = AudioStreamPlayer.new()
	wind_player.stream = AudioGen.wind()
	wind_player.bus = "SFX"
	wind_player.volume_db = -60.0
	add_child(wind_player)
	wind_player.play()
	thwip_player = AudioStreamPlayer.new()
	thwip_player.stream = AudioGen.thwip()
	thwip_player.bus = "SFX"
	add_child(thwip_player)

# ---------- input ----------
func _unhandled_input(e: InputEvent) -> void:
	if not _desktop:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_delta += e.relative
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ---------- physics ----------
func _physics_process(dt: float) -> void:
	attach_cd = maxf(0.0, attach_cd - dt)
	_msg_cd = maxf(0.0, _msg_cd - dt)
	var held := touch_swing or Input.is_action_pressed("swing")
	var jump_pressed := Input.is_action_just_pressed("jump") or jump_request
	jump_request = false
	var mv := Input.get_vector("left", "right", "forward", "back")
	if touch_move.length() > 0.05:
		mv = touch_move
	var s: float = Settings.data["sens"]
	var inv := -1.0 if Settings.data["invert_y"] else 1.0
	yaw -= look_delta.x * 0.0025 * s
	pitch = clampf(pitch - look_delta.y * 0.0025 * s * inv, -1.3, 0.9)
	look_delta = Vector2.ZERO
	var dir := Basis(Vector3.UP, yaw) * Vector3(mv.x, 0.0, mv.y)

	if swinging and not held:
		_release()
	if swinging:
		_swing_step(dt, dir)
	elif is_on_floor():
		var run := 16.0 if (Input.is_action_pressed("sprint") or touch_move.length() > 0.9) else 10.0
		var hv := Vector3(velocity.x, 0.0, velocity.z).move_toward(dir * run, 70.0 * dt)
		velocity.x = hv.x
		velocity.z = hv.z
		velocity.y = 0.0
		if jump_pressed or (held and attach_cd <= 0.0):
			velocity.y = 11.0
			attach_cd = 0.2
	else:
		velocity.y -= GRAV * dt
		var hv2 := Vector3(velocity.x, 0.0, velocity.z) + dir * 7.0 * dt
		velocity.x = hv2.x
		velocity.z = hv2.z
		if held:
			_try_attach()

	_pre_vy = velocity.y
	move_and_slide()
	if is_on_floor() and not _was_floor and _pre_vy < -14.0:
		trauma = clampf(-_pre_vy / 40.0, 0.0, 0.6)
		Settings.vibrate(40)
	_was_floor = is_on_floor()
	if swinging:
		_constrain()
		if is_on_floor():
			_release()
	if is_on_floor() and global_position.y > -0.5:
		last_safe = global_position + Vector3(0, 1.0, 0)
	if global_position.y < -3.5:
		global_position = last_safe
		velocity = Vector3.ZERO
		if swinging:
			_release()

func _swing_step(dt: float, dir: Vector3) -> void:
	velocity.y -= GRAV * dt
	velocity += dir * 9.0 * dt
	rope_len = maxf(10.0, rope_len - 1.5 * dt)
	var off := global_position - anchor
	var d := off.length()
	if d >= rope_len - 0.05 and d > 0.001:
		var n := off / d
		var vr := velocity.dot(n)
		if vr > 0.0:
			velocity -= n * vr

func _constrain() -> void:
	var off := global_position - anchor
	var d := off.length()
	if d > rope_len and d > 0.001:
		var n := off / d
		global_position = anchor + n * rope_len
		var vr := velocity.dot(n)
		if vr > 0.0:
			velocity -= n * vr

func _release() -> void:
	swinging = false
	rope.visible = false
	velocity.y += 4.0
	velocity.x *= 1.06
	velocity.z *= 1.06

func _try_attach() -> void:
	if attach_cd > 0.0:
		return
	attach_cd = 0.15
	var space := get_world_3d().direct_space_state
	var head := global_position + Vector3(0, 1.6, 0)
	var f := -pivot.global_transform.basis.z
	f.y = 0.0
	if f.length() < 0.01:
		f = Vector3.FORWARD
	f = f.normalized()
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if hv.length() > 4.0:
		f = (f + hv.normalized()).normalized()
	var ex: Array[RID] = [get_rid()]
	var best := Vector3.ZERO
	var best_score := -999.0
	for yo in [0.0, 0.4, -0.4, 0.8, -0.8]:
		for el in [0.95, 1.2, 0.7]:
			var d := (f.rotated(Vector3.UP, yo) * cos(el) + Vector3.UP * sin(el)).normalized()
			var q := PhysicsRayQueryParameters3D.create(head, head + d * 120.0)
			q.exclude = ex
			var h := space.intersect_ray(q)
			if h.is_empty():
				continue
			var p: Vector3 = h["position"]
			var nrm: Vector3 = h["normal"]
			var dist := head.distance_to(p)
			if p.y < global_position.y + 6.0 or dist < 14.0 or nrm.y > 0.6:
				continue
			var score := 1.0 - absf(yo) * 0.5 - absf(dist - 55.0) / 120.0
			if score > best_score:
				best_score = score
				best = p
	if best_score > -900.0:
		anchor = best
		rope_len = global_position.distance_to(best)
		swinging = true
		thwip_player.play()
		Settings.vibrate(25)
	elif _msg_cd <= 0.0:
		_msg_cd = 1.8
		no_anchor.emit()

# ---------- visuals ----------
func _process(dt: float) -> void:
	pivot.rotation = Vector3(pitch, yaw, 0.0)
	trauma = maxf(0.0, trauma - dt * 1.5)
	cam.h_offset = randf_range(-1.0, 1.0) * trauma * 0.4
	cam.v_offset = randf_range(-1.0, 1.0) * trauma * 0.4
	var speed := velocity.length()
	var base_fov: float = Settings.data["fov"]
	cam.fov = lerpf(cam.fov, base_fov + clampf(speed - 14.0, 0.0, 30.0) * 0.5, minf(1.0, 4.0 * dt))
	var target_db := linear_to_db(clampf((speed - 6.0) / 40.0, 0.001, 1.0))
	wind_player.volume_db = lerpf(wind_player.volume_db, target_db, minf(1.0, 6.0 * dt))
	_animate(dt)
	_update_rope()

func _animate(dt: float) -> void:
	var sp := Vector2(velocity.x, velocity.z).length()
	if sp > 1.0:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-velocity.x, -velocity.z), minf(1.0, 10.0 * dt))
	var ll := 0.0
	var lr := 0.0
	var al := 0.0
	var ar := 0.0
	var lean := 0.0
	var tilt := 0.0
	if swinging:
		ar = 2.9
		al = 0.7
		ll = 0.7
		lr = 0.2
		lean = -0.3
		tilt = -0.35
	elif is_on_floor():
		phase += sp * dt * 0.9
		var k := clampf(sp / 9.0, 0.0, 1.0)
		ll = sin(phase) * 0.9 * k
		lr = -ll
		al = -sin(phase) * 0.8 * k
		ar = -al
		lean = -0.25 * clampf(sp / 14.0, 0.0, 1.0)
	else:
		ll = -0.6
		lr = 0.4
		al = 2.2
		ar = 2.2
		tilt = -0.2
	var a := minf(1.0, 14.0 * dt)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, ll, a)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, lr, a)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, al, a)
	arm_r.rotation.x = lerpf(arm_r.rotation.x, ar, a)
	torso.rotation.x = lerpf(torso.rotation.x, lean, a)
	model.rotation.x = lerpf(model.rotation.x, tilt, a)
	var wind := clampf(velocity.length() / 18.0, 0.0, 1.0)
	var tt := Time.get_ticks_msec() / 1000.0
	for i in scarf.size():
		var tg := -(0.1 + wind * 0.3) + sin(tt * 9.0 + i * 0.9) * 0.1 * (0.3 + wind)
		scarf[i].rotation.x = lerpf(scarf[i].rotation.x, tg, a)

func _update_rope() -> void:
	if not swinging:
		rope.visible = false
		return
	var hand := arm_r.global_transform * Vector3(0, -0.7, 0)
	var d := anchor - hand
	var len := d.length()
	if len < 0.5:
		return
	rope.visible = true
	rope.global_position = hand + d * 0.5
	rope.look_at(anchor, Vector3.UP)
	rope.scale = Vector3(1, 1, len)
