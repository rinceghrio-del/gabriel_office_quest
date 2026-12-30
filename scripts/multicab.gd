extends Node3D
# Filipino multicab na may ladder sa bubong para sa fiber installation.
# Ang harap ng sasakyan ay nakaharap sa -Z (pareho sa player).

const BODY := Color(0.93, 0.95, 0.97)
const BLUE := Color(0.08, 0.38, 0.78)
const DARK := Color(0.12, 0.13, 0.16)
const GLASS := Color(0.16, 0.3, 0.45)
const LADDER_COLOR := Color(0.96, 0.72, 0.12)
const BEACON_DIM := Color(0.95, 0.5, 0.05)
const BEACON_LIT := Color(1.0, 0.92, 0.35)

var wheels: Array = []
var roof_ladder: Node3D
var beacon_mat: StandardMaterial3D
var beacon_on := true
var _t := 0.0
var _meshes := {}


func _box_mesh(size: Vector3) -> BoxMesh:
	var key := str(size)
	if not _meshes.has(key):
		var bm := BoxMesh.new()
		bm.size = size
		_meshes[key] = bm
	return _meshes[key]


func _box(parent: Node3D, pos: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _unshaded(parent: Node3D, pos: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, pos: Vector3, radius: float, height: float, c: Color, rot_z: float = 0.0, rot_x: float = 0.0, top_radius: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius if top_radius < 0.0 else top_radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 14
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	mi.material_override = m
	mi.position = pos
	mi.rotation = Vector3(rot_x, 0.0, rot_z)
	parent.add_child(mi)
	return mi


func _ready() -> void:
	_build()


func _build() -> void:
	# chassis
	_box(self, Vector3(0, 0.52, 0), Vector3(1.82, 0.28, 4.15), DARK)

	# cab (harap)
	_box(self, Vector3(0, 1.18, -1.35), Vector3(1.82, 1.05, 1.35), BODY)
	_box(self, Vector3(0, 0.8, -1.35), Vector3(1.84, 0.28, 1.37), BLUE)
	_box(self, Vector3(0, 1.52, -2.035), Vector3(1.56, 0.55, 0.06), GLASS)
	_box(self, Vector3(-0.915, 1.52, -1.32), Vector3(0.05, 0.5, 0.92), GLASS)
	_box(self, Vector3(0.915, 1.52, -1.32), Vector3(0.05, 0.5, 0.92), GLASS)
	_box(self, Vector3(0, 0.82, -2.035), Vector3(1.5, 0.2, 0.05), DARK)
	_unshaded(self, Vector3(-0.62, 0.86, -2.07), Vector3(0.26, 0.16, 0.06), Color(1.0, 0.95, 0.65))
	_unshaded(self, Vector3(0.62, 0.86, -2.07), Vector3(0.26, 0.16, 0.06), Color(1.0, 0.95, 0.65))
	_box(self, Vector3(0, 0.5, -2.08), Vector3(1.86, 0.18, 0.12), DARK)
	_box(self, Vector3(-0.98, 1.45, -1.78), Vector3(0.12, 0.18, 0.08), DARK)
	_box(self, Vector3(0.98, 1.45, -1.78), Vector3(0.12, 0.18, 0.08), DARK)

	# cargo box (likod)
	_box(self, Vector3(0, 1.52, 0.72), Vector3(1.9, 1.38, 2.55), BODY)
	_box(self, Vector3(0, 0.95, 0.72), Vector3(1.92, 0.36, 2.57), BLUE)
	_box(self, Vector3(0, 2.18, 0.72), Vector3(1.94, 0.08, 2.6), BLUE)
	# pinto sa likod
	_box(self, Vector3(-0.45, 1.55, 2.0), Vector3(0.82, 1.18, 0.04), Color(0.86, 0.88, 0.92))
	_box(self, Vector3(0.45, 1.55, 2.0), Vector3(0.82, 1.18, 0.04), Color(0.86, 0.88, 0.92))
	_box(self, Vector3(-0.1, 1.5, 2.03), Vector3(0.06, 0.22, 0.04), DARK)
	_box(self, Vector3(0.1, 1.5, 2.03), Vector3(0.06, 0.22, 0.04), DARK)
	_unshaded(self, Vector3(-0.74, 0.8, 2.06), Vector3(0.22, 0.14, 0.05), Color(0.95, 0.12, 0.12))
	_unshaded(self, Vector3(0.74, 0.8, 2.06), Vector3(0.22, 0.14, 0.05), Color(0.95, 0.12, 0.12))
	_box(self, Vector3(0, 0.52, 2.07), Vector3(1.86, 0.16, 0.12), DARK)

	# mga gulong
	for z in [-1.28, 1.35]:
		for x in [-0.92, 0.92]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x, 0.4, z)
			add_child(pivot)
			_cyl(pivot, Vector3.ZERO, 0.4, 0.26, DARK, PI * 0.5)
			_cyl(pivot, Vector3.ZERO, 0.17, 0.28, Color(0.75, 0.77, 0.8), PI * 0.5)
			_box(pivot, Vector3.ZERO, Vector3(0.3, 0.52, 0.13), Color(0.82, 0.84, 0.88))
			wheels.append(pivot)

	# roof rack + ladder sa bubong
	_box(self, Vector3(0, 2.26, -0.75), Vector3(1.92, 0.06, 0.07), DARK)
	_box(self, Vector3(0, 2.26, 1.35), Vector3(1.92, 0.06, 0.07), DARK)
	_box(self, Vector3(-0.88, 2.26, 0.3), Vector3(0.06, 0.06, 2.25), DARK)
	_box(self, Vector3(0.88, 2.26, 0.3), Vector3(0.06, 0.06, 2.25), DARK)

	roof_ladder = Node3D.new()
	roof_ladder.position = Vector3(0.0, 2.34, 0.2)
	add_child(roof_ladder)
	_box(roof_ladder, Vector3(-0.26, 0, 0), Vector3(0.07, 0.07, 3.05), LADDER_COLOR)
	_box(roof_ladder, Vector3(0.26, 0, 0), Vector3(0.07, 0.07, 3.05), LADDER_COLOR)
	for i in 8:
		var z := -1.3 + i * 0.37
		_box(roof_ladder, Vector3(0, 0, z), Vector3(0.52, 0.05, 0.07), LADDER_COLOR)
	_box(roof_ladder, Vector3(-0.26, 0, -1.55), Vector3(0.09, 0.09, 0.1), Color(0.6, 0.62, 0.66))
	_box(roof_ladder, Vector3(0.26, 0, -1.55), Vector3(0.09, 0.09, 0.1), Color(0.6, 0.62, 0.66))

	# beacon sa bubong ng cab
	_box(self, Vector3(0, 2.16, -1.2), Vector3(0.5, 0.08, 0.2), DARK)
	var beacon := _unshaded(self, Vector3(0, 2.28, -1.2), Vector3(0.34, 0.14, 0.16), BEACON_LIT)
	beacon_mat = beacon.material_override

	# mga tatak
	_label("FIBER\nINSTALL", Vector3(0.968, 1.48, 0.72), Vector3(0, PI * 0.5, 0), BLUE, 0.0042)
	_label("FIBER\nINSTALL", Vector3(-0.968, 1.48, 0.72), Vector3(0, -PI * 0.5, 0), BLUE, 0.0042)
	_label("FIBER INSTALL", Vector3(0, 1.75, 2.035), Vector3.ZERO, BLUE, 0.0035)
	_label("MULTICAB", Vector3(0, 0.72, -2.075), Vector3(0, PI, 0), Color(0.9, 0.9, 0.92), 0.003)

	# collision para hindi mabangga ng player kapag naka-park
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.95, 2.2, 4.3)
	cs.shape = sh
	cs.position.y = 1.1
	body.add_child(cs)
	add_child(body)


func _label(text: String, pos: Vector3, rot: Vector3, color: Color, px: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = color
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.rotation = rot
	l.position = pos
	add_child(l)
	return l


func set_roof_ladder_visible(v: bool) -> void:
	if roof_ladder != null:
		roof_ladder.visible = v


func _process(delta: float) -> void:
	_t += delta
	if beacon_mat != null:
		var k := 0.5 + 0.5 * sin(_t * 7.0)
		beacon_mat.albedo_color = BEACON_DIM.lerp(BEACON_LIT, k if beacon_on else 0.0)
