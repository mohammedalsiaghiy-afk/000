extends Node3D
## Procedural city, river, trees, leaves, missions. Everything is generated in code.

const CELL := 64.0
const GRID := 11
const HALF := 5
const EXTENT := 700.0
const RIVER_HALF := 35.0
const WATER_Y := -1.5

const BUILDING_SHADER := """
shader_type spatial;
uniform float lit_threshold = 0.62;
varying vec3 wpos;
varying vec3 wnorm;
varying vec3 tint;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tint = INSTANCE_CUSTOM.rgb;
}
void fragment() {
	float side = 1.0 - step(0.5, abs(wnorm.y));
	float u = abs(wnorm.x) > 0.5 ? wpos.z : wpos.x;
	vec2 cell = vec2(u / 3.2, wpos.y / 3.6);
	vec2 id = floor(cell);
	vec2 f = fract(cell);
	float win = step(0.18, f.x) * step(f.x, 0.82) * step(0.22, f.y) * step(f.y, 0.78) * side * step(3.0, wpos.y);
	float lit = step(lit_threshold, h21(id + floor(wpos.xz * 0.07)));
	float warm = h21(id * 1.7);
	vec3 wcol = mix(vec3(1.0, 0.78, 0.45), vec3(0.55, 0.85, 1.0), step(0.85, warm));
	ALBEDO = mix(tint, vec3(0.02, 0.03, 0.05), win);
	ROUGHNESS = mix(0.85, 0.15, win);
	METALLIC = win * 0.6;
	EMISSION = wcol * win * lit * 1.6;
}
"""

const WATER_SHADER := """
shader_type spatial;
uniform vec3 deep_color : source_color = vec3(0.02, 0.10, 0.18);
uniform vec3 shallow_color : source_color = vec3(0.06, 0.32, 0.40);
void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float a1 = dot(p, vec2(1.0, 0.2)) * 0.6 + TIME * 1.4;
	float a2 = dot(p, vec2(-0.4, 1.0)) * 0.9 + TIME * 1.9;
	float a3 = dot(p, vec2(0.7, 0.7)) * 1.7 + TIME * 2.6;
	VERTEX.y += sin(a1) * 0.18 + sin(a2) * 0.10 + sin(a3) * 0.05;
	float dx = cos(a1) * 0.6 * 0.18 * 1.0 + cos(a2) * 0.9 * 0.10 * -0.4 + cos(a3) * 1.7 * 0.05 * 0.7;
	float dz = cos(a1) * 0.6 * 0.18 * 0.2 + cos(a2) * 0.9 * 0.10 * 1.0 + cos(a3) * 1.7 * 0.05 * 0.7;
	NORMAL = normalize(vec3(-dx, 1.0, -dz));
}
void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_color, shallow_color, fres * 0.6);
	ROUGHNESS = 0.06;
	METALLIC = 0.2;
	SPECULAR = 0.9;
}
"""

const FOLIAGE_SHADER := """
shader_type spatial;
varying vec3 vcol;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.8 + wp.x * 0.7 + wp.z * 0.5) * 0.12 + sin(TIME * 3.1 + wp.z * 1.3) * 0.05;
	float w = clamp(VERTEX.y * 0.5 + 0.5, 0.0, 1.0);
	VERTEX.x += sway * w;
	VERTEX.z += sway * 0.6 * w;
	vcol = INSTANCE_CUSTOM.rgb;
}
void fragment() {
	ALBEDO = vcol;
	ROUGHNESS = 0.9;
}
"""

var rng := RandomNumberGenerator.new()
var buildings: Array[Dictionary] = []
var park_cells: Array[Vector3] = []
var tree_pos: Array[Vector3] = []
var player: Player
var hud: HUD
var sun: DirectionalLight3D
var env: Environment
var leaves: GPUParticles3D
var beep_player: AudioStreamPlayer

var stage := -1
var objective_pos := Vector3.ZERO
var objective_node: Area3D
var rings: Array[Area3D] = []
var beacon1_pos := Vector3.ZERO
var tower_pos := Vector3.ZERO
var orbs: Array[Area3D] = []
var orb_pos: Array[Vector3] = []
var timed_pos := Vector3.ZERO
var final_pos := Vector3.ZERO
var time_left := 90.0
var _last_sec := -1
var building_mat: ShaderMaterial
var detail: CityDetail

func _ready() -> void:
	rng.seed = 20260
	_environment()
	_ground_and_water()
	_city()
	_trees()
	detail = CityDetail.new()
	add_child(detail)
	detail.setup(buildings, rng)
	_plan_missions()
	_spawn_player()
	_leaves()
	_ui()
	_audio()
	_apply_quality()
	Settings.changed.connect(_apply_quality)
	_start_stage(0)

# ---------- environment ----------
func _environment() -> void:
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("1a1f4d")
	sm.sky_horizon_color = Color("e8785f")
	sm.ground_horizon_color = Color("6b3a58")
	sm.ground_bottom_color = Color("1a1030")
	var sky := Sky.new()
	sky.sky_material = sm
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color("b86a78")
	env.fog_density = 0.0012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-12, -60, 0)
	sun.light_color = Color("ffb27a")
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)

func _shader_mat(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

func _strip(x0: float, x1: float, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3((x0 + x1) * 0.5, -1.5, 0.0)
	add_child(body)
	var sh := BoxShape3D.new()
	sh.size = Vector3(x1 - x0, 3.0, EXTENT * 2.0)
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)
	var bm := BoxMesh.new()
	bm.size = sh.size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)

func _ground_and_water() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.08, 0.08, 0.10)
	asphalt.roughness = 0.4
	_strip(-EXTENT, -RIVER_HALF, asphalt)
	_strip(RIVER_HALF, EXTENT, asphalt)
	var pm := PlaneMesh.new()
	pm.size = Vector2(RIVER_HALF * 2.0, EXTENT * 2.0)
	pm.subdivide_width = 35
	pm.subdivide_depth = 280
	var water := MeshInstance3D.new()
	water.mesh = pm
	water.material_override = _shader_mat(WATER_SHADER)
	water.position = Vector3(0, WATER_Y, 0)
	add_child(water)

# ---------- city ----------
func _city() -> void:
	for i in GRID:
		for j in GRID:
			if i == HALF:
				continue
			var c := Vector3((i - HALF) * CELL, 0.0, (j - HALF) * CELL)
			if rng.randf() < 0.1:
				park_cells.append(c)
				continue
			var dist := Vector2(c.x, c.z).length() / (HALF * CELL * 1.45)
			var hmax := lerpf(190.0, 55.0, clampf(dist, 0.0, 1.0))
			var s := Vector3(rng.randf_range(34.0, 50.0), rng.randf_range(35.0, hmax), rng.randf_range(34.0, 50.0))
			buildings.append({"c": c, "s": s})
	var body := StaticBody3D.new()
	add_child(body)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	mm.mesh = box
	mm.instance_count = buildings.size()
	mm.custom_aabb = AABB(Vector3(-800, 0, -800), Vector3(1600, 400, 1600))
	for k in buildings.size():
		var b: Dictionary = buildings[k]
		var s: Vector3 = b["s"]
		var c: Vector3 = b["c"]
		var mid := c + Vector3(0, s.y * 0.5, 0)
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(s), mid))
		var g := rng.randf_range(0.16, 0.38)
		mm.set_instance_custom_data(k, Color(g, g * 1.03, g * 1.12, 1.0))
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = s
		cs.shape = sh
		cs.position = mid
		body.add_child(cs)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	building_mat = _shader_mat(BUILDING_SHADER)
	building_mat.set_shader_parameter("lit_threshold", 0.93)
	mmi.material_override = building_mat
	add_child(mmi)

func _trees() -> void:
	for c in park_cells:
		for n in 14:
			tree_pos.append(c + Vector3(rng.randf_range(-26.0, 26.0), 0.0, rng.randf_range(-26.0, 26.0)))
	for i in GRID:
		if i == HALF:
			continue
		var cx := (i - HALF) * CELL + 28.0
		for k in range(-8, 9):
			tree_pos.append(Vector3(cx, 0.0, k * 36.0))
	for k in range(-15, 16):
		tree_pos.append(Vector3(-RIVER_HALF - 4.0, 0.0, k * 20.0))
		tree_pos.append(Vector3(RIVER_HALF + 4.0, 0.0, k * 20.0))
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	var tm := CylinderMesh.new()
	tm.top_radius = 0.2
	tm.bottom_radius = 0.3
	tm.height = 4.0
	tm.radial_segments = 6
	trunk_mm.mesh = tm
	trunk_mm.instance_count = tree_pos.size()
	var leaf_mm := MultiMesh.new()
	leaf_mm.transform_format = MultiMesh.TRANSFORM_3D
	leaf_mm.use_custom_data = true
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 8
	sm.rings = 5
	leaf_mm.mesh = sm
	leaf_mm.instance_count = tree_pos.size()
	for k in tree_pos.size():
		var p := tree_pos[k]
		trunk_mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.0, 0)))
		var sc := rng.randf_range(2.2, 3.2)
		leaf_mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(sc, sc * 0.85, sc)), p + Vector3(0, 5.2, 0)))
		var r := rng.randf()
		leaf_mm.set_instance_custom_data(k, Color(0.12 + r * 0.12, 0.34 + r * 0.2, 0.10, 1.0))
	var tmi := MultiMeshInstance3D.new()
	tmi.multimesh = trunk_mm
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.22, 0.14, 0.09)
	tmi.material_override = bark
	add_child(tmi)
	var lmi := MultiMeshInstance3D.new()
	lmi.multimesh = leaf_mm
	lmi.material_override = _shader_mat(FOLIAGE_SHADER)
	add_child(lmi)

func _leaves() -> void:
	leaves = GPUParticles3D.new()
	leaves.amount = 70
	leaves.lifetime = 9.0
	leaves.preprocess = 4.0
	leaves.local_coords = false
	leaves.visibility_aabb = AABB(Vector3(-45, -45, -45), Vector3(90, 90, 90))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(30, 20, 30)
	pm.direction = Vector3(1, 0, 0.3)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0.6, -0.7, 0.3)
	pm.angular_velocity_min = -180.0
	pm.angular_velocity_max = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.5
	leaves.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.28, 0.28)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.85, 0.5, 0.16)
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = lm
	leaves.draw_pass_1 = qm
	player.add_child(leaves)

# ---------- player & missions ----------
func _roof(b: Dictionary) -> Vector3:
	var c: Vector3 = b["c"]
	var s: Vector3 = b["s"]
	return Vector3(c.x, s.y, c.z)

func _nearest(p: Vector2, min_h: float = 0.0, max_h: float = 9999.0) -> Dictionary:
	var best: Dictionary = {}
	var bd := 1.0e9
	for b in buildings:
		var c: Vector3 = b["c"]
		var s: Vector3 = b["s"]
		if s.y < min_h or s.y > max_h:
			continue
		var d := Vector2(c.x, c.z).distance_to(p)
		if d < bd:
			bd = d
			best = b
	return best

func _clear_height(x: float, z: float) -> float:
	var h := 0.0
	for b in buildings:
		var c: Vector3 = b["c"]
		var s: Vector3 = b["s"]
		if absf(c.x - x) < s.x * 0.5 + 14.0 and absf(c.z - z) < s.z * 0.5 + 14.0:
			h = maxf(h, s.y)
	return h

var spawn_pos := Vector3.ZERO

func _plan_missions() -> void:
	var sb := _nearest(Vector2(-192, 0), 110.0)
	if sb.is_empty():
		sb = _nearest(Vector2(-192, 0))
	var sroof := _roof(sb)
	spawn_pos = sroof + Vector3(0, 0.5, 0)
	var s_h := sroof.y
	var b1 := _nearest(Vector2(-250, -230), 30.0, s_h - 15.0)
	if b1.is_empty():
		b1 = _nearest(Vector2(-250, -230))
	beacon1_pos = _roof(b1) + Vector3(0, 0.5, 0)
	var tb := _nearest(Vector2(190, beacon1_pos.z), 60.0)
	if tb.is_empty():
		tb = _nearest(Vector2(190, beacon1_pos.z))
	tower_pos = _roof(tb) + Vector3(0, 0.5, 0)
	var cands: Array[Dictionary] = []
	for b in buildings:
		var bs: Vector3 = b["s"]
		if bs.y > 45.0:
			cands.append(b)
	for n in 8:
		if cands.is_empty():
			break
		var idx := rng.randi_range(0, cands.size() - 1)
		var ob: Dictionary = cands[idx]
		cands.remove_at(idx)
		var oc: Vector3 = ob["c"]
		var os: Vector3 = ob["s"]
		orb_pos.append(Vector3(oc.x + rng.randf_range(-os.x * 0.25, os.x * 0.25), os.y + 3.0, oc.z + rng.randf_range(-os.z * 0.25, os.z * 0.25)))
	var timed := _nearest(Vector2(260, -250), 40.0)
	if timed.is_empty():
		timed = _nearest(Vector2(260, -250))
	timed_pos = _roof(timed) + Vector3(0, 0.5, 0)
	var tall: Dictionary = buildings[0]
	for b in buildings:
		var ts: Vector3 = b["s"]
		var tbs: Vector3 = tall["s"]
		if ts.y > tbs.y:
			tall = b
	final_pos = _roof(tall) + Vector3(0, 0.5, 0)

func _spawn_player() -> void:
	player = Player.new()
	player.position = spawn_pos
	player.last_safe = spawn_pos
	add_child(player)

func _ui() -> void:
	hud = HUD.new()
	add_child(hud)
	player.no_anchor.connect(func(): hud.flash("NO_ANCHOR"))
	if DisplayServer.is_touchscreen_available():
		var cl := CanvasLayer.new()
		cl.layer = 5
		add_child(cl)
		var tc := TouchControls.new()
		tc.player = player
		tc.theme = UIKit.make_theme()
		cl.add_child(tc)

func _audio() -> void:
	var music := AudioStreamPlayer.new()
	music.stream = AudioGen.pad()
	music.bus = "Music"
	add_child(music)
	music.play()
	beep_player = AudioStreamPlayer.new()
	beep_player.stream = AudioGen.beep()
	beep_player.bus = "SFX"
	add_child(beep_player)

func _apply_quality() -> void:
	var q: int = Settings.data["quality"]
	sun.shadow_enabled = q >= 1
	sun.directional_shadow_max_distance = 120.0 if q == 1 else 220.0
	env.glow_enabled = q >= 1
	var amounts := [30, 70, 140]
	if leaves.amount != amounts[q]:
		leaves.amount = amounts[q]

# ---------- missions ----------
func _make_beacon(pos: Vector3, h: float = 90.0) -> Area3D:
	var a := Area3D.new()
	a.position = pos
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 8.0
	cs.shape = sh
	a.add_child(cs)
	var cm := CylinderMesh.new()
	cm.top_radius = 2.0
	cm.bottom_radius = 2.0
	cm.height = h
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.1, 0.9, 0.8, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = m
	mi.position = Vector3(0, h * 0.5, 0)
	a.add_child(mi)
	add_child(a)
	a.body_entered.connect(_on_beacon.bind(a))
	return a

func _spawn_rings() -> void:
	rings.clear()
	for k in range(1, 6):
		var t := k / 6.0
		var p := beacon1_pos.lerp(tower_pos, t)
		var y := maxf(_clear_height(p.x, p.z) + 22.0, lerpf(beacon1_pos.y, tower_pos.y, t) + 20.0)
		var a := Area3D.new()
		a.position = Vector3(p.x, y, p.z)
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 7.0
		cs.shape = sh
		a.add_child(cs)
		var tor := TorusMesh.new()
		tor.inner_radius = 5.0
		tor.outer_radius = 6.2
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("ff9a3c")
		var mi := MeshInstance3D.new()
		mi.mesh = tor
		mi.material_override = m
		mi.rotation_degrees = Vector3(90, 0, 0)
		a.add_child(mi)
		add_child(a)
		a.body_entered.connect(_on_ring.bind(a))
		rings.append(a)
	hud.set_objective("M2_TITLE", "RINGS_LEFT", rings.size())

func _spawn_orbs() -> void:
	orbs.clear()
	for p in orb_pos:
		var a := Area3D.new()
		a.position = p
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 5.0
		cs.shape = sh
		a.add_child(cs)
		var sm := SphereMesh.new()
		sm.radius = 1.4
		sm.height = 2.8
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("7dffb2")
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = m
		a.add_child(mi)
		add_child(a)
		a.body_entered.connect(_on_orb.bind(a))
		orbs.append(a)
	hud.set_objective("ORBS_TITLE", "ORBS_LEFT", orbs.size())

func _start_stage(s: int) -> void:
	stage = s
	if is_instance_valid(objective_node):
		objective_node.queue_free()
	match s:
		0:
			hud.set_objective("M1_TITLE", "M1_DESC")
			hud.show_story("STORY_0", 9.0)
			objective_pos = beacon1_pos
			objective_node = _make_beacon(beacon1_pos)
		1:
			hud.show_story("STORY_1", 6.0)
			_spawn_rings()
		2:
			hud.set_objective("M3_TITLE", "M3_DESC")
			hud.show_story("STORY_2", 6.0)
			objective_pos = tower_pos
			objective_node = _make_beacon(tower_pos, 140.0)
		3:
			hud.show_story("STORY_3", 6.0)
			_spawn_orbs()
		4:
			time_left = 90.0
			_last_sec = -1
			hud.set_objective("M5_TITLE", "TIMER_DESC", 90)
			hud.show_story("STORY_4", 5.0)
			objective_pos = timed_pos
			objective_node = _make_beacon(timed_pos)
		5:
			hud.set_objective("M6_TITLE", "M6_DESC")
			hud.show_story("STORY_5", 6.0)
			objective_pos = final_pos
			objective_node = _make_beacon(final_pos, 200.0)
		6:
			hud.set_objective("DONE", "")
			hud.show_story("STORY_6", 10.0)
			_restore_power()

func _restore_power() -> void:
	detail.set_power(true)
	var tw := create_tween()
	tw.tween_method(func(v: float): building_mat.set_shader_parameter("lit_threshold", v), 0.93, 0.45, 4.0)

func _on_beacon(body: Node3D, area: Area3D) -> void:
	if not (body is Player) or area != objective_node:
		return
	beep_player.play()
	Settings.vibrate(60)
	match stage:
		0:
			_start_stage(1)
		2:
			_start_stage(3)
		4:
			_start_stage(5)
		5:
			_start_stage(6)

func _on_ring(body: Node3D, ring: Area3D) -> void:
	if not (body is Player) or not rings.has(ring):
		return
	rings.erase(ring)
	ring.queue_free()
	beep_player.play()
	Settings.vibrate(30)
	if rings.is_empty():
		_start_stage(2)
	else:
		hud.set_objective("M2_TITLE", "RINGS_LEFT", rings.size())

func _on_orb(body: Node3D, orb: Area3D) -> void:
	if not (body is Player) or not orbs.has(orb):
		return
	orbs.erase(orb)
	orb.queue_free()
	beep_player.play()
	Settings.vibrate(30)
	if orbs.is_empty():
		_start_stage(4)
	else:
		hud.set_objective("ORBS_TITLE", "ORBS_LEFT", orbs.size())

func _nearest_node(arr: Array[Area3D]) -> Vector3:
	var best := Vector3.INF
	var bd := 1.0e9
	for a in arr:
		var d := player.global_position.distance_to(a.global_position)
		if d < bd:
			bd = d
			best = a.global_position
	return best

func _current_target() -> Vector3:
	match stage:
		0:
			return beacon1_pos
		1:
			return _nearest_node(rings)
		2:
			return tower_pos
		3:
			return _nearest_node(orbs)
		4:
			return timed_pos
		5:
			return final_pos
	return Vector3.INF

func _process(dt: float) -> void:
	hud.update_speed(player.velocity.length() * 3.6)
	if stage == 4:
		time_left -= dt
		var sec := int(ceil(time_left))
		if sec != _last_sec:
			_last_sec = sec
			hud.set_objective("M5_TITLE", "TIMER_DESC", maxi(sec, 0))
		if time_left <= 0.0:
			hud.flash("TIME_UP")
			time_left = 90.0
	var t := _current_target()
	if t == Vector3.INF:
		hud.set_distance(-1.0)
		hud.place_arrow(Vector2.ZERO, 0.0, false)
		return
	hud.set_distance(player.global_position.distance_to(t))
	var cam := player.cam
	var vp := get_viewport().get_visible_rect().size
	var behind := cam.is_position_behind(t)
	var sp := cam.unproject_position(t)
	if not behind and Rect2(Vector2(60, 60), vp - Vector2(120, 120)).has_point(sp):
		hud.place_arrow(Vector2.ZERO, 0.0, false)
		return
	var c := vp * 0.5
	var d := sp - c
	if behind:
		d = -d
	if d.length() < 1.0:
		d = Vector2(0, 1)
	d = d.normalized()
	var half := vp * 0.5 - Vector2(70, 70)
	var k := minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
	hud.place_arrow(c + d * k, d.angle() + PI / 2.0, true)
