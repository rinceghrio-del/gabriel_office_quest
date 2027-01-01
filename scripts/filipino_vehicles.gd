extends RefCounted
# Mga sasakyang Pilipino para sa traffic sa kalsada: tricycle, jeepney, bus,
# van/FX at kotse. Ang harap ng bawat sasakyan ay nakaharap sa -Z at ang
# pinagmulan (origin) ay nasa gitna sa lebel ng kalsada (y = 0).
# Bawat build_* ay nagbabalik ng Node3D na may meta:
#   "wheels" (Array ng Node3D na pinaiikot), "wheel_radius", "half_len", "kind"

const WHEEL_DARK := Color(0.09, 0.09, 0.1)
const RIM := Color(0.74, 0.76, 0.79)
const CHROME := Color(0.82, 0.85, 0.88)
const GLASS := Color(0.16, 0.27, 0.39)
const HEADLIGHT := Color(1.0, 0.96, 0.72)
const TAILLIGHT := Color(0.95, 0.12, 0.1)
const BLACK := Color(0.1, 0.11, 0.13)
const SKIN := Color(0.84, 0.65, 0.5)

static var _box_cache := {}
static var _cyl_cache := {}
static var _sphere_cache := {}
static var _mat_cache := {}


static func _get_mat(c: Color, rough: float, unshaded: bool, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%s|%.1f" % [c.to_html(), rough, unshaded, glow]
	if not _mat_cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		_mat_cache[key] = m
	return _mat_cache[key]


static func _box(parent: Node3D, pos: Vector3, size: Vector3, c: Color, rot: Vector3 = Vector3.ZERO, unshaded: bool = false, rough: float = 0.72, glow: float = 0.0) -> MeshInstance3D:
	var key := str(size)
	if not _box_cache.has(key):
		var bm := BoxMesh.new()
		bm.size = size
		_box_cache[key] = bm
	var mi := MeshInstance3D.new()
	mi.mesh = _box_cache[key]
	mi.material_override = _get_mat(c, rough, unshaded, glow)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, pos: Vector3, radius: float, height: float, c: Color, rot: Vector3 = Vector3.ZERO, top_radius: float = -1.0) -> MeshInstance3D:
	var tr := radius if top_radius < 0.0 else top_radius
	var key := "%.3f|%.3f|%.3f" % [radius, tr, height]
	if not _cyl_cache.has(key):
		var cm := CylinderMesh.new()
		cm.top_radius = tr
		cm.bottom_radius = radius
		cm.height = height
		cm.radial_segments = 14
		_cyl_cache[key] = cm
	var mi := MeshInstance3D.new()
	mi.mesh = _cyl_cache[key]
	mi.material_override = _get_mat(c, 0.7, false)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _sphere(parent: Node3D, pos: Vector3, radius: float, c: Color) -> MeshInstance3D:
	var key := "%.3f" % radius
	if not _sphere_cache.has(key):
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 2.0
		sm.radial_segments = 14
		sm.rings = 8
		_sphere_cache[key] = sm
	var mi := MeshInstance3D.new()
	mi.mesh = _sphere_cache[key]
	mi.material_override = _get_mat(c, 0.7, false)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _label(parent: Node3D, text: String, pos: Vector3, rot: Vector3, c: Color, px: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = c
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.rotation = rot
	l.position = pos
	parent.add_child(l)
	return l


static func _wheel(wheels: Array, parent: Node3D, x: float, z: float, r: float, w: float) -> void:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, r, z)
	parent.add_child(pivot)
	_cyl(pivot, Vector3.ZERO, r, w, WHEEL_DARK, Vector3(0, 0, PI * 0.5))
	_cyl(pivot, Vector3.ZERO, r * 0.55, w + 0.03, RIM, Vector3(0, 0, PI * 0.5))
	_box(pivot, Vector3.ZERO, Vector3(w + 0.035, r * 0.22, r * 0.9), Color(0.5, 0.52, 0.55))
	wheels.append(pivot)


static func _finish(root: Node3D, wheels: Array, kind: String, wheel_radius: float, half_len: float) -> Node3D:
	root.set_meta("wheels", wheels)
	root.set_meta("kind", kind)
	root.set_meta("wheel_radius", wheel_radius)
	root.set_meta("half_len", half_len)
	return root


# ------------------------------------------------------------------ tricycle
static func build_tricycle(body_color: Color = Color(0.86, 0.18, 0.16)) -> Node3D:
	var root := Node3D.new()
	root.name = "Tricycle"
	var wheels: Array = []
	var mx := -0.42
	# --- motorsiklo
	_wheel(wheels, root, mx, -0.8, 0.32, 0.1)
	_wheel(wheels, root, mx + 0.02, 0.72, 0.3, 0.13)
	_box(root, Vector3(mx, 0.66, -0.72), Vector3(0.11, 0.74, 0.11), CHROME, Vector3(-0.26, 0, 0))
	_box(root, Vector3(mx, 0.46, -0.72), Vector3(0.2, 0.1, 0.34), body_color)
	_box(root, Vector3(mx, 0.9, -0.86), Vector3(0.22, 0.2, 0.1), body_color)
	_box(root, Vector3(mx, 0.9, -0.92), Vector3(0.15, 0.13, 0.05), HEADLIGHT, Vector3.ZERO, true)
	_box(root, Vector3(mx, 1.1, -0.62), Vector3(0.66, 0.06, 0.07), BLACK)
	_box(root, Vector3(mx, 0.84, -0.58), Vector3(0.28, 0.34, 0.22), body_color)
	_box(root, Vector3(mx, 0.7, -0.12), Vector3(0.24, 0.26, 0.86), body_color)
	_box(root, Vector3(mx, 0.42, -0.02), Vector3(0.32, 0.3, 0.52), Color(0.27, 0.28, 0.31))
	_box(root, Vector3(mx, 0.62, 0.66), Vector3(0.3, 0.24, 0.56), Color(0.2, 0.2, 0.22))
	_cyl(root, Vector3(mx + 0.17, 0.5, 0.42), 0.055, 0.95, CHROME, Vector3(PI * 0.5, 0, 0))
	_box(root, Vector3(mx, 0.9, 0.36), Vector3(0.26, 0.09, 0.66), BLACK)
	_box(root, Vector3(mx, 0.62, 1.0), Vector3(0.22, 0.09, 0.05), TAILLIGHT, Vector3.ZERO, true)
	# rider
	_box(root, Vector3(mx, 0.86, 0.12), Vector3(0.36, 0.18, 0.46), Color(0.2, 0.24, 0.34))
	_box(root, Vector3(mx, 1.26, 0.3), Vector3(0.38, 0.52, 0.26), Color(0.9, 0.9, 0.92))
	for sx in [-0.22, 0.22]:
		_box(root, Vector3(mx + sx, 1.2, 0.02), Vector3(0.09, 0.09, 0.62), Color(0.9, 0.9, 0.92), Vector3(-0.3, 0, 0))
	_sphere(root, Vector3(mx, 1.64, 0.26), 0.15, SKIN)
	_sphere(root, Vector3(mx, 1.7, 0.29), 0.175, body_color.darkened(0.2))
	# --- sidecar (kanan)
	var sx0 := mx + 0.57
	_wheel(wheels, root, mx + 1.0, 0.3, 0.28, 0.1)
	_box(root, Vector3(sx0, 0.45, 0.3), Vector3(0.95, 0.16, 1.66), Color(0.2, 0.21, 0.24))
	_box(root, Vector3(sx0, 0.95, 0.32), Vector3(0.86, 0.84, 1.5), body_color)
	_box(root, Vector3(mx + 1.0, 0.72, 0.3), Vector3(0.2, 0.08, 0.78), body_color)
	_box(root, Vector3(sx0, 1.4, 0.3), Vector3(1.0, 0.08, 1.74), Color(0.13, 0.14, 0.17))
	for px in [-0.42, 0.42]:
		for pz in [-0.74, 0.74]:
			_box(root, Vector3(sx0 + px, 1.17, 0.3 + pz), Vector3(0.06, 0.42, 0.06), body_color)
	for px in [-0.44, 0.44]:
		_box(root, Vector3(sx0 + px, 1.14, 0.3), Vector3(0.04, 0.4, 1.3), GLASS, Vector3.ZERO, false, 0.2)
	_box(root, Vector3(sx0, 1.12, -0.44), Vector3(0.78, 0.44, 0.05), GLASS, Vector3.ZERO, false, 0.2)
	_box(root, Vector3(sx0, 0.74, -0.45), Vector3(0.22, 0.15, 0.05), HEADLIGHT, Vector3.ZERO, true)
	_box(root, Vector3(sx0, 0.8, 1.09), Vector3(0.2, 0.11, 0.05), TAILLIGHT, Vector3.ZERO, true)
	_box(root, Vector3(sx0, 0.56, 1.1), Vector3(0.9, 0.1, 0.08), CHROME)
	_label(root, "TRICYCLE", Vector3(sx0, 1.72, -0.5), Vector3(0, PI, 0), Color(1.0, 0.92, 0.5), 0.0022)
	return _finish(root, wheels, "tricycle", 0.32, 1.5)


# ------------------------------------------------------------------ jeepney
static func build_jeepney(body_color: Color = Color(0.86, 0.2, 0.14), stripe: Color = Color(0.98, 0.8, 0.16)) -> Node3D:
	var root := Node3D.new()
	root.name = "Jeepney"
	var wheels: Array = []
	# chassis
	_box(root, Vector3(0, 0.56, 0), Vector3(1.7, 0.22, 5.3), BLACK)
	# hood (harap)
	_box(root, Vector3(0, 1.0, -2.28), Vector3(1.62, 0.56, 0.95), body_color)
	_box(root, Vector3(0, 1.3, -2.28), Vector3(1.3, 0.05, 0.95), stripe)
	_box(root, Vector3(0, 0.98, -2.77), Vector3(1.5, 0.42, 0.1), body_color)
	for i in 3:
		_box(root, Vector3(0, 0.89 + i * 0.07, -2.83), Vector3(0.95, 0.045, 0.05), CHROME)
	_box(root, Vector3(0, 0.52, -2.86), Vector3(1.94, 0.16, 0.14), CHROME)
	_box(root, Vector3(0, 0.52, 2.8), Vector3(1.94, 0.16, 0.14), CHROME)
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(sx * 0.9, 0.88, -1.82), Vector3(0.24, 0.1, 1.16), body_color)
	for sx in [-0.68, 0.68]:
		_box(root, Vector3(sx, 1.0, -2.82), Vector3(0.32, 0.32, 0.05), CHROME)
		_box(root, Vector3(sx, 1.0, -2.85), Vector3(0.24, 0.24, 0.06), HEADLIGHT, Vector3.ZERO, true)
		_box(root, Vector3(sx, 1.0, -2.86), Vector3(0.1, 0.1, 0.07), CHROME)
	# windshield
	_box(root, Vector3(0, 1.7, -1.7), Vector3(1.62, 0.62, 0.06), GLASS, Vector3(0.16, 0, 0), false, 0.2)
	for sx in [-0.84, 0.84]:
		_box(root, Vector3(sx, 1.7, -1.7), Vector3(0.09, 0.72, 0.1), body_color, Vector3(0.16, 0, 0))
	_box(root, Vector3(0, 2.08, -1.62), Vector3(1.96, 0.11, 0.38), CHROME)
	# cabin
	_box(root, Vector3(0, 1.35, 0.58), Vector3(1.9, 1.46, 4.3), body_color)
	_box(root, Vector3(0, 0.88, 0.58), Vector3(1.94, 0.22, 4.32), stripe)
	_box(root, Vector3(0, 1.1, 0.58), Vector3(1.93, 0.07, 4.32), body_color.darkened(0.25))
	# mga bintana sa gilid
	for sx in [-0.955, 0.955]:
		_box(root, Vector3(sx, 1.68, 0.72), Vector3(0.04, 0.6, 3.42), GLASS, Vector3.ZERO, false, 0.2)
		for pz in [-1.0, -0.28, 0.44, 1.16, 1.88, 2.44]:
			_box(root, Vector3(sx, 1.68, pz), Vector3(0.06, 0.64, 0.12), body_color)
	# likod
	_box(root, Vector3(0, 1.68, 2.73), Vector3(1.46, 0.56, 0.04), GLASS, Vector3.ZERO, false, 0.2)
	for sx in [-0.72, 0.72]:
		_box(root, Vector3(sx, 0.92, 2.74), Vector3(0.2, 0.24, 0.05), TAILLIGHT, Vector3.ZERO, true)
	_box(root, Vector3(0, 2.2, 0.58), Vector3(2.0, 0.12, 4.42), Color(0.94, 0.94, 0.9))
	# roof rack
	for sx in [-0.82, 0.82]:
		_box(root, Vector3(sx, 2.36, 0.5), Vector3(0.05, 0.06, 3.3), CHROME)
		for pz in [-1.1, 2.1]:
			_box(root, Vector3(sx, 2.3, pz), Vector3(0.05, 0.12, 0.05), CHROME)
	for pz in [-1.0, -0.2, 0.6, 1.4, 2.1]:
		_box(root, Vector3(0, 2.37, pz), Vector3(1.66, 0.05, 0.06), CHROME)
	# side mirrors
	for sx in [-0.99, 0.99]:
		_box(root, Vector3(sx, 1.72, -1.52), Vector3(0.14, 0.1, 0.06), BLACK)
	_label(root, "JEEPNEY", Vector3(0, 1.3, -2.83), Vector3(0, PI, 0), Color(1.0, 0.95, 0.7), 0.0024)
	for sx in [-0.88, 0.88]:
		_wheel(wheels, root, sx, -1.78, 0.4, 0.3)
		_wheel(wheels, root, sx, 1.82, 0.4, 0.3)
	return _finish(root, wheels, "jeepney", 0.4, 2.95)


# ------------------------------------------------------------------ bus
static func build_bus(body_color: Color = Color(0.86, 0.22, 0.16), stripe: Color = Color(0.98, 0.82, 0.2), route_text: String = "QUIAPO") -> Node3D:
	var root := Node3D.new()
	root.name = "Bus"
	var wheels: Array = []
	_box(root, Vector3(0, 0.58, 0), Vector3(2.36, 0.3, 10.0), BLACK)
	# main body (y 0.55 .. 3.12)
	_box(root, Vector3(0, 1.84, 0), Vector3(2.48, 2.58, 10.4), body_color)
	# roof at AC units
	_box(root, Vector3(0, 3.17, 0), Vector3(2.34, 0.1, 10.2), Color(0.9, 0.91, 0.92))
	for az in [-2.2, 1.5]:
		_box(root, Vector3(0, 3.32, az), Vector3(1.5, 0.22, 2.3), Color(0.82, 0.84, 0.86))
	# stripes
	_box(root, Vector3(0, 0.98, 0), Vector3(2.51, 0.3, 10.42), stripe)
	_box(root, Vector3(0, 1.32, 0), Vector3(2.51, 0.1, 10.42), stripe.lightened(0.3))
	# window band + pillars
	for sx in [-1.245, 1.245]:
		_box(root, Vector3(sx, 2.3, 0.1), Vector3(0.04, 1.05, 9.3), GLASS, Vector3.ZERO, false, 0.2)
		for pz in [-4.3, -2.9, -1.5, -0.1, 1.3, 2.7, 4.1, 4.72]:
			_box(root, Vector3(sx, 2.3, pz), Vector3(0.06, 1.1, 0.17), body_color)
	# windshield
	_box(root, Vector3(0, 2.22, -5.22), Vector3(2.28, 1.28, 0.06), GLASS, Vector3(0.06, 0, 0), false, 0.2)
	# destination board
	_box(root, Vector3(0, 3.0, -5.23), Vector3(1.66, 0.32, 0.06), BLACK, Vector3.ZERO, true)
	_label(root, route_text, Vector3(0, 3.0, -5.27), Vector3(0, PI, 0), Color(1.0, 0.82, 0.25), 0.0042)
	# bumpers, headlights, taillights
	_box(root, Vector3(0, 0.66, -5.25), Vector3(2.44, 0.24, 0.14), CHROME)
	_box(root, Vector3(0, 0.66, 5.25), Vector3(2.44, 0.24, 0.14), CHROME)
	for sx in [-0.92, 0.92]:
		_box(root, Vector3(sx, 0.98, -5.22), Vector3(0.32, 0.18, 0.06), HEADLIGHT, Vector3.ZERO, true)
		_box(root, Vector3(sx, 1.05, 5.22), Vector3(0.24, 0.36, 0.06), TAILLIGHT, Vector3.ZERO, true)
	# rear window at pinto
	_box(root, Vector3(0, 2.36, 5.21), Vector3(2.14, 0.92, 0.04), GLASS, Vector3.ZERO, false, 0.2)
	# pinto sa kanan (harap)
	_box(root, Vector3(1.26, 1.72, -3.85), Vector3(0.05, 2.0, 0.95), GLASS, Vector3.ZERO, false, 0.2)
	# mga gulong
	for sx in [-1.08, 1.08]:
		_wheel(wheels, root, sx, -3.35, 0.5, 0.34)
		_wheel(wheels, root, sx, 3.25, 0.5, 0.34)
		_wheel(wheels, root, sx, 3.92, 0.5, 0.34)
	return _finish(root, wheels, "bus", 0.5, 5.25)


# ------------------------------------------------------------------ kotse
static func build_car(body_color: Color = Color(0.2, 0.45, 0.8)) -> Node3D:
	var root := Node3D.new()
	root.name = "Kotse"
	var wheels: Array = []
	_box(root, Vector3(0, 0.66, 0), Vector3(1.8, 0.56, 4.3), body_color)
	_box(root, Vector3(0, 0.84, -1.52), Vector3(1.72, 0.22, 1.0), body_color)
	_box(root, Vector3(0, 0.86, 1.7), Vector3(1.74, 0.24, 0.86), body_color)
	_box(root, Vector3(0, 0.5, -2.16), Vector3(1.84, 0.2, 0.14), BLACK)
	_box(root, Vector3(0, 0.5, 2.16), Vector3(1.84, 0.2, 0.14), BLACK)
	_box(root, Vector3(0, 0.68, -2.16), Vector3(0.72, 0.14, 0.06), BLACK)
	for sx in [-0.62, 0.62]:
		_box(root, Vector3(sx, 0.76, -2.15), Vector3(0.34, 0.14, 0.06), HEADLIGHT, Vector3.ZERO, true)
		_box(root, Vector3(sx, 0.8, 2.15), Vector3(0.34, 0.14, 0.06), TAILLIGHT, Vector3.ZERO, true)
	# cabin glass + roof
	_box(root, Vector3(0, 1.18, 0.2), Vector3(1.62, 0.56, 2.3), GLASS, Vector3.ZERO, false, 0.2)
	_box(root, Vector3(0, 1.5, 0.24), Vector3(1.56, 0.08, 1.86), body_color)
	for sx in [-0.79, 0.79]:
		for pz in [-0.82, 0.2, 1.2]:
			_box(root, Vector3(sx, 1.2, pz), Vector3(0.07, 0.6, 0.12), body_color, Vector3(-0.25 if pz < 0.0 else 0.0, 0, 0))
		_box(root, Vector3(sx * 1.2, 1.1, -0.72), Vector3(0.13, 0.08, 0.09), body_color)
	# plate sa likod
	_box(root, Vector3(0, 0.62, 2.17), Vector3(0.42, 0.16, 0.03), Color(0.95, 0.95, 0.9))
	for sx in [-0.82, 0.82]:
		_wheel(wheels, root, sx, -1.38, 0.32, 0.22)
		_wheel(wheels, root, sx, 1.42, 0.32, 0.22)
	return _finish(root, wheels, "kotse", 0.32, 2.18)


# ------------------------------------------------------------------ van / FX
static func build_van(body_color: Color = Color(0.93, 0.93, 0.9), route_text: String = "FX  UV EXPRESS") -> Node3D:
	var root := Node3D.new()
	root.name = "Van"
	var wheels: Array = []
	# main body (y 0.45 .. 1.95)
	_box(root, Vector3(0, 1.2, 0.25), Vector3(1.96, 1.5, 4.1), body_color)
	_box(root, Vector3(0, 0.9, -2.0), Vector3(1.86, 0.64, 0.52), body_color)
	_box(root, Vector3(0, 0.5, -2.3), Vector3(1.94, 0.2, 0.14), BLACK)
	_box(root, Vector3(0, 0.5, 2.34), Vector3(1.94, 0.2, 0.14), BLACK)
	_box(root, Vector3(0, 0.86, -2.27), Vector3(0.78, 0.16, 0.06), BLACK)
	for sx in [-0.66, 0.66]:
		_box(root, Vector3(sx, 0.88, -2.26), Vector3(0.32, 0.14, 0.06), HEADLIGHT, Vector3.ZERO, true)
		_box(root, Vector3(sx, 1.0, 2.31), Vector3(0.16, 0.4, 0.06), TAILLIGHT, Vector3.ZERO, true)
	_box(root, Vector3(0, 0.86, 0.25), Vector3(1.99, 0.16, 4.12), Color(0.95, 0.78, 0.2))
	# windshield (nakaharap sa -Z, nakahilig paharap sa itaas) + side windows
	_box(root, Vector3(0, 1.56, -1.86), Vector3(1.8, 0.72, 0.08), GLASS, Vector3(0.3, 0, 0), false, 0.2)
	for sx in [-0.985, 0.985]:
		for wz in [[-1.28, 0.72], [-0.32, 1.02], [0.86, 0.98]]:
			_box(root, Vector3(sx, 1.5, wz[0]), Vector3(0.04, 0.56, wz[1]), GLASS, Vector3.ZERO, false, 0.2)
		_box(root, Vector3(sx * 0.98, 0.86, 0.25), Vector3(0.06, 0.16, 4.0), body_color.darkened(0.18))
		_box(root, Vector3(sx * 1.13, 1.2, -1.46), Vector3(0.14, 0.1, 0.09), BLACK)
	# roof + FX signage sa harap ng bubong
	_box(root, Vector3(0, 1.99, 0.32), Vector3(1.9, 0.08, 3.94), Color(0.92, 0.93, 0.94))
	_box(root, Vector3(0, 2.1, -1.72), Vector3(1.2, 0.2, 0.16), Color(0.12, 0.3, 0.56))
	_label(root, route_text, Vector3(0, 2.1, -1.81), Vector3(0, PI, 0), Color(1.0, 0.92, 0.5), 0.0024)
	for sx in [-0.88, 0.88]:
		_wheel(wheels, root, sx, -1.42, 0.36, 0.24)
		_wheel(wheels, root, sx, 1.45, 0.36, 0.24)
	return _finish(root, wheels, "van", 0.36, 2.42)
