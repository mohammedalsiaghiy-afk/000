class_name CityDetail
extends Node3D
## Part 2: roof props, blinking antennas, street lamps, moving traffic.

var lamp_mat: StandardMaterial3D
var blink_mat: StandardMaterial3D
var car_mm: MultiMesh
var front_mm: MultiMesh
var rear_mm: MultiMesh
var cars: Array[Dictionary] = []

static func road_xs() -> Array[float]:
	var out: Array[float] = []
	for i in 10:
		var x := (i - 5) * 64.0 + 32.0
		if absf(x) > 45.0:
			out.append(x)
	return out

func setup(buildings: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	_roof_props(buildings, rng)
	_lamps()
	_cars(rng)
	set_power(false)

func _mat(c: Color, rough: float = 0.7, emis: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	return m

func _multi(xf: Array[Transform3D], mesh: Mesh, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)
	return mm

func _cyl(top: float, bottom: float, h: float, seg: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	return c

func _roof_props(buildings: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	var ant: Array[Transform3D] = []
	var tanks: Array[Transform3D] = []
	var blink: Array[Transform3D] = []
	for b in buildings:
		var c: Vector3 = b["c"]
		var s: Vector3 = b["s"]
		if rng.randf() < 0.55:
			var p := Vector3(c.x + rng.randf_range(-s.x * 0.3, s.x * 0.3), s.y, c.z + rng.randf_range(-s.z * 0.3, s.z * 0.3))
			ant.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 5.0, 0)))
			blink.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 10.3, 0)))
		if rng.randf() < 0.35:
			var q := Vector3(c.x + rng.randf_range(-s.x * 0.3, s.x * 0.3), s.y, c.z + rng.randf_range(-s.z * 0.3, s.z * 0.3))
			tanks.append(Transform3D(Basis.IDENTITY, q + Vector3(0, 1.75, 0)))
	_multi(ant, _cyl(0.15, 0.15, 10.0, 6), _mat(Color(0.3, 0.3, 0.34)))
	_multi(tanks, _cyl(2.2, 2.2, 3.5, 10), _mat(Color(0.35, 0.22, 0.16), 0.8))
	blink_mat = _mat(Color(1.0, 0.1, 0.1), 0.4, 2.0)
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	sm.radial_segments = 8
	sm.rings = 4
	_multi(blink, sm, blink_mat)

func _lamps() -> void:
	var poles: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	for rx in road_xs():
		for k in range(-9, 9):
			var z := k * 36.0 + 18.0
			poles.append(Transform3D(Basis.IDENTITY, Vector3(rx + 5.0, 4.0, z)))
			heads.append(Transform3D(Basis.IDENTITY, Vector3(rx + 5.0, 8.2, z)))
	_multi(poles, _cyl(0.1, 0.14, 8.0, 6), _mat(Color(0.15, 0.15, 0.18)))
	lamp_mat = _mat(Color(1.0, 0.8, 0.5), 0.4, 2.5)
	var hm := SphereMesh.new()
	hm.radius = 0.35
	hm.height = 0.7
	hm.radial_segments = 8
	hm.rings = 4
	_multi(heads, hm, lamp_mat)

func _cars(rng: RandomNumberGenerator) -> void:
	for rx in road_xs():
		for lane in 2:
			var dir := 1.0 if lane == 0 else -1.0
			var lx := rx - 2.5 if lane == 0 else rx + 2.0
			for n in 5:
				cars.append({"x": lx, "z": rng.randf_range(-320.0, 320.0), "dir": dir, "spd": rng.randf_range(9.0, 16.0)})
	car_mm = MultiMesh.new()
	car_mm.transform_format = MultiMesh.TRANSFORM_3D
	car_mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3(1.9, 1.3, 4.4)
	car_mm.mesh = bm
	car_mm.instance_count = cars.size()
	for i in cars.size():
		var h := rng.randf()
		car_mm.set_instance_color(i, Color.from_hsv(h, 0.5, 0.55))
	var cm := _mat(Color.WHITE, 0.35)
	cm.vertex_color_use_as_albedo = true
	cm.metallic = 0.5
	var cmi := MultiMeshInstance3D.new()
	cmi.multimesh = car_mm
	cmi.material_override = cm
	add_child(cmi)
	var lb := BoxMesh.new()
	lb.size = Vector3(1.6, 0.25, 0.15)
	front_mm = _bar_mm(lb, _mat(Color(1.0, 0.95, 0.8), 0.3, 3.0))
	rear_mm = _bar_mm(lb, _mat(Color(1.0, 0.1, 0.05), 0.3, 2.5))
	_update_cars()

func _bar_mm(mesh: Mesh, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = cars.size()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)
	return mm

func _update_cars() -> void:
	for i in cars.size():
		var c: Dictionary = cars[i]
		var dir: float = c["dir"]
		var basis := Basis(Vector3.UP, PI if dir < 0.0 else 0.0)
		var p := Vector3(c["x"], 0.65, c["z"])
		car_mm.set_instance_transform(i, Transform3D(basis, p))
		front_mm.set_instance_transform(i, Transform3D(basis, p + Vector3(0, 0.05, 2.25 * dir)))
		rear_mm.set_instance_transform(i, Transform3D(basis, p + Vector3(0, 0.05, -2.25 * dir)))

func _process(dt: float) -> void:
	for c in cars:
		var z: float = c["z"] + c["dir"] * c["spd"] * dt
		if z > 330.0:
			z = -330.0
		elif z < -330.0:
			z = 330.0
		c["z"] = z
	_update_cars()
	if blink_mat:
		blink_mat.emission_energy_multiplier = 0.4 + 3.0 * step(0.0, sin(Time.get_ticks_msec() / 1000.0 * 2.5))

func set_power(on: bool) -> void:
	lamp_mat.emission_energy_multiplier = 2.5 if on else 0.0
	lamp_mat.albedo_color = Color(1.0, 0.8, 0.5) if on else Color(0.12, 0.12, 0.14)
