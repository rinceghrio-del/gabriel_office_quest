extends Node3D
# FIBER INSTALLATION MISSION
# 1) Magmaneho ng multicab (may ladder sa bubong) ng 5 km mula sa
#    Fiber Ops Barracks papunta sa Brgy. Maharlika Subdivision.
# 2) Pagdating sa site: kunin ang ladder sa multicab, ikasa sa poste,
#    umakyat, ikabit ang fiber, tapos ikabit ang internet sa mga bahay.

signal exit_requested
signal restart_requested

const TouchScript := preload("res://scripts/touch_controls.gd")
const PlayerScript := preload("res://scripts/player.gd")
const MulticabScript := preload("res://scripts/multicab.gd")

const DEST_Z := -5000.0
const ROUTE_M := 5000.0
const ROAD_HALF := 3.25
const MAX_SPEED := 46.0
const BOOST_MULT := 1.45
const ACCEL := 12.0
const BRAKE := 26.0
const REV_MAX := 8.0
const REV_ACCEL := 7.0
const COAST := 2.2
const STEER_RATE := 1.25
const MAX_YAW := 0.42
const ROAD_LIMIT_X := 2.3
const CHUNK_LEN := 100.0
const CHUNK_MIN := -1
const CHUNK_MAX := 49
const CHUNK_CLEAR_Z := -4970.0

const PARK_POS := Vector3(6.2, 0.0, -5012.0)
const PLAYER_START := Vector3(4.2, 0.15, -5013.2)

const POLE_H := 7.6
const POLE_TOP_Y := 7.7
const CLIMB_TOP_Y := 6.55
const LADDER_BASE := 1.3
const LADDER_TOP_OFF := 0.14
const LADDER_LEN := 7.79
const CAR_LADDER_DIST := 4.6
const POLE_ACTION_DIST := 2.65
const HOUSE_ACTION_DIST := 3.2

const INSTALL_FIBER_TIME := 1.6
const INSTALL_HOUSE_TIME := 1.4
const CLIMB_UP_TIME := 1.2
const CLIMB_DOWN_TIME := 1.0

const LADDER_COLOR := Color(0.96, 0.72, 0.12)
const ASPHALT := Color(0.23, 0.24, 0.26)
const GRASS := Color(0.4, 0.58, 0.27)

# mode: "drive" | "arrive" | "fade" | "work" | "done"
var mode := "drive"
var finished := false
var t := 0.0
var mission_time := 0.0
var km_milestone := 0

var world: Node3D
var vehicle
var player
var cam: Camera3D
var cam_pivot: Node3D
var pitch_node: Node3D
var yaw := 0.0
var cam_yaw_offset := 0.0
var pitch := -0.42
var cam_dist := 8.5

var veh_yaw := 0.0
var veh_speed := 0.0
var wheel_spin := 0.0
var veh_roll := 0.0
var turbo_btn_down := false
var boosting := false

var poles: Array = []
var houses: Array = []
var poles_done := 0
var houses_done := 0

var ladder_state := "roof"   # "roof" | "player"
var ladder_mounted := -1     # -1 o index ng poste
var carry_ladder: Node3D

var climb := "none"          # none / up / top / down
var climb_t := 0.0
var climb_pole := -1

var task := ""               # "" / "fiber" / "house"
var task_t := 0.0
var task_pole := -1
var task_house := -1

var action_id := ""
var action_text := ""
var action_pole := -1
var action_house := -1

var chunks := {}
var mat_cache := {}
var mesh_cache := {}
var prism_cache := {}
var sphere_cache := {}
var cyl_cache := {}
var rng := RandomNumberGenerator.new()

var hud: CanvasLayer
var touch
var fade_rect: ColorRect
var phase_label: Label
var drive_info: Label
var check_label: Label
var hint_label: Label
var gauge_panel: PanelContainer
var dist_label: Label
var speed_label: Label
var bar_fill: ColorRect
var action_btn: Button
var action_prompt: Label
var turbo_btn: Button
var toast: Label
var toast_tween: Tween


# ------------------------------------------------------------------ helpers
func _lbl(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	mat_cache[key] = m
	return m


func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _led_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.2
	return m


func _set_led(m: StandardMaterial3D, on: bool) -> void:
	var c := Color(0.25, 1.0, 0.4) if on else Color(1.0, 0.25, 0.15)
	m.albedo_color = c
	m.emission = c


func _box_mesh(size: Vector3) -> BoxMesh:
	var key := str(size)
	if not mesh_cache.has(key):
		var bm := BoxMesh.new()
		bm.size = size
		mesh_cache[key] = bm
	return mesh_cache[key]


func _box(parent: Node, pos: Vector3, size: Vector3, c: Color, solid: bool = false) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size)
	mi.material_override = _mat(c)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(mi)
		body.add_child(cs)
		parent.add_child(body)
		return body
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(parent: Node, pos: Vector3, radius: float, height: float, c: Color, solid: bool = false, top_radius: float = -1.0, rot: Vector3 = Vector3.ZERO) -> Node3D:
	var key := "%s|%s|%s" % [radius, height, top_radius]
	if not cyl_cache.has(key):
		var cm := CylinderMesh.new()
		cm.top_radius = radius if top_radius < 0.0 else top_radius
		cm.bottom_radius = radius
		cm.height = height
		cm.radial_segments = 12
		cyl_cache[key] = cm
	var mi := MeshInstance3D.new()
	mi.mesh = cyl_cache[key]
	mi.material_override = _mat(c)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation = rot
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = radius
		sh.height = height
		cs.shape = sh
		body.add_child(mi)
		body.add_child(cs)
		parent.add_child(body)
		return body
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _solid(parent: Node, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	parent.add_child(body)
	return body


func _ball(parent: Node, pos: Vector3, radius: float, c: Color) -> MeshInstance3D:
	var key := str(radius)
	if not sphere_cache.has(key):
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 2.0
		sm.radial_segments = 10
		sm.rings = 6
		sphere_cache[key] = sm
	var mi := MeshInstance3D.new()
	mi.mesh = sphere_cache[key]
	mi.material_override = _mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _prism(parent: Node, pos: Vector3, size: Vector3, c: Color, rot_y: float = 0.0) -> MeshInstance3D:
	var key := str(size)
	if not prism_cache.has(key):
		var pm := PrismMesh.new()
		pm.size = size
		prism_cache[key] = pm
	var mi := MeshInstance3D.new()
	mi.mesh = prism_cache[key]
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi


func _label3d(parent: Node, text: String, pos: Vector3, font_size: int, px: float, color: Color, billboard: bool = true, rot_y: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = px
	l.modulate = color
	l.outline_size = 10
	l.outline_modulate = Color(0.08, 0.06, 0.04, 0.9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = pos
	l.rotation.y = rot_y
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l

func _beam(parent: Node, a: Vector3, b: Vector3, thick: float, c: Color) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.01:
		return
	var mi := _box(parent, (a + b) * 0.5, Vector3(thick, length, thick), c)
	(mi as Node3D).transform.basis = _basis_y(d)


func _basis_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


func _make_ladder(length: float) -> Node3D:
	var n := Node3D.new()
	var dark := Color(0.12, 0.13, 0.16)
	_box(n, Vector3(-0.28, length * 0.5, 0), Vector3(0.08, length, 0.09), LADDER_COLOR)
	_box(n, Vector3(0.28, length * 0.5, 0), Vector3(0.08, length, 0.09), LADDER_COLOR)
	var rungs := int(length / 0.36)
	for i in range(1, rungs):
		_box(n, Vector3(0, i * (length / float(rungs)), 0), Vector3(0.6, 0.055, 0.08), LADDER_COLOR)
	_box(n, Vector3(-0.28, 0.05, 0), Vector3(0.12, 0.1, 0.14), dark)
	_box(n, Vector3(0.28, 0.05, 0), Vector3(0.12, 0.1, 0.14), dark)
	_box(n, Vector3(-0.28, length + 0.06, 0.03), Vector3(0.11, 0.16, 0.2), dark)
	_box(n, Vector3(0.28, length + 0.06, 0.03), Vector3(0.11, 0.16, 0.2), dark)
	return n


func _add_tree(parent: Node, x: float, z: float, scale_f: float = 1.0, kind: int = 0) -> void:
	var root := Node3D.new()
	root.position = Vector3(x, 0.0, z)
	parent.add_child(root)
	var trunk_c := Color(0.42, 0.3, 0.2)
	if kind == 0:
		# puno ng mangga
		_cyl(root, Vector3(0, 1.1 * scale_f, 0), 0.2 * scale_f, 2.2 * scale_f, trunk_c)
		_ball(root, Vector3(0, 3.1 * scale_f, 0), 1.7 * scale_f, Color(0.2, 0.45, 0.2))
		_ball(root, Vector3(0.9 * scale_f, 2.6 * scale_f, 0.3 * scale_f), 1.15 * scale_f, Color(0.25, 0.52, 0.22))
		_ball(root, Vector3(-0.8 * scale_f, 2.7 * scale_f, -0.4 * scale_f), 1.1 * scale_f, Color(0.22, 0.48, 0.21))
	else:
		# niyog
		_cyl(root, Vector3(0, 2.6 * scale_f, 0), 0.14 * scale_f, 5.2 * scale_f, Color(0.5, 0.4, 0.28), false, 0.1 * scale_f)
		for k in 5:
			var a := k * TAU / 5.0
			_ball(root, Vector3(cos(a) * 1.0 * scale_f, 5.2 * scale_f, sin(a) * 1.0 * scale_f), 0.95 * scale_f, Color(0.2, 0.5, 0.24))


func _add_lamp(parent: Node, x: float, z: float, toward: float) -> void:
	var pole_c := Color(0.52, 0.55, 0.6)
	_cyl(parent, Vector3(x, 2.7, z), 0.09, 5.4, pole_c)
	_box(parent, Vector3(x + toward * 0.65, 5.36, z), Vector3(1.3, 0.09, 0.09), pole_c)
	var head := _box(parent, Vector3(x + toward * 1.3, 5.26, z), Vector3(0.55, 0.14, 0.28), Color.WHITE) as MeshInstance3D
	head.material_override = _glow(Color(1.0, 0.93, 0.62))
	_box(parent, Vector3(x, 0.25, z), Vector3(0.34, 0.5, 0.34), Color(0.6, 0.62, 0.66))


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.56, 0.76, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.88, 0.93)
	env.ambient_light_energy = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.8, 0.93)
	env.fog_density = 0.0032
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -30, 0)
	sun.light_energy = 0.95
	sun.shadow_enabled = false
	add_child(sun)


func _build_ground() -> void:
	# damuhan (hindi kasama ang kalsada)
	_box(world, Vector3(0, -0.12, -2480), Vector3(1200, 0.1, 6200), GRASS)
	# highway mula sa barracks (z=40) hanggang sa plaza (z=-4983)
	_box(world, Vector3(0, -0.05, -2471.5), Vector3(ROAD_HALF * 2.0, 0.1, 5023.0), ASPHALT)
	# gilid na puting linya
	var line_c := Color(0.9, 0.9, 0.86)
	_box(world, Vector3(-3.02, 0.012, -2471.5), Vector3(0.1, 0.02, 5023.0), line_c)
	_box(world, Vector3(3.02, 0.012, -2471.5), Vector3(0.1, 0.02, 5023.0), line_c)


func _build_barracks() -> void:
	var bz := 18.0
	var yard := Color(0.62, 0.63, 0.65)
	_box(world, Vector3(-8.625, -0.05, bz), Vector3(10.75, 0.1, 36.0), yard)
	_box(world, Vector3(8.625, -0.05, bz), Vector3(10.75, 0.1, 36.0), yard)

	# gate arch papasok sa barracks
	var post_c := Color(0.8, 0.82, 0.85)
	for sx in [-4.7, 4.7]:
		_box(world, Vector3(sx, 2.7, -3.0), Vector3(0.55, 5.4, 0.55), post_c)
		_box(world, Vector3(sx, 0.3, -3.0), Vector3(0.8, 0.6, 0.8), Color(0.62, 0.64, 0.67))
	_box(world, Vector3(0, 5.78, -3.0), Vector3(10.7, 1.2, 0.5), Color(0.1, 0.2, 0.45))
	_label3d(world, "FIBER OPS BARRACKS", Vector3(0, 5.9, -2.73), 96, 0.0055, Color(1.0, 0.9, 0.55), false)
	_label3d(world, "FIBER INSTALL TEAM", Vector3(0, 5.47, -2.73), 44, 0.0042, Color(0.85, 0.93, 1.0), false)

	# barracks building (kaliwa)
	var b1 := Vector3(-11.5, 0.0, 20.0)
	_box(world, b1 + Vector3(0, 2.2, 0), Vector3(10.0, 4.4, 12.0), Color(0.9, 0.88, 0.8))
	_box(world, b1 + Vector3(0, 4.62, 0), Vector3(11.0, 0.36, 13.0), Color(0.12, 0.22, 0.46))
	for i in 3:
		_box(world, b1 + Vector3(5.04, 2.6, -3.6 + i * 3.6), Vector3(0.1, 1.2, 1.9), Color(0.55, 0.72, 0.88))
	_box(world, b1 + Vector3(5.05, 1.2, 0.0), Vector3(0.12, 2.4, 1.5), Color(0.35, 0.23, 0.15))
	_label3d(world, "FIBER OPS BARRACKS", b1 + Vector3(5.1, 3.8, 0), 72, 0.0052, Color(1.0, 0.88, 0.5), false, PI * 0.5)

	# bodega (kanan)
	var b2 := Vector3(11.5, 0.0, 22.0)
	_box(world, b2 + Vector3(0, 2.0, 0), Vector3(10.0, 4.0, 14.0), Color(0.78, 0.82, 0.86))
	_box(world, b2 + Vector3(0, 4.2, 0), Vector3(11.0, 0.36, 15.0), Color(0.3, 0.45, 0.6))
	_box(world, b2 + Vector3(-5.04, 1.7, 0.0), Vector3(0.12, 3.0, 3.4), Color(0.42, 0.45, 0.5))
	for i in 2:
		_box(world, b2 + Vector3(-5.04, 2.6, -4.8 + i * 9.6), Vector3(0.1, 1.0, 1.4), Color(0.55, 0.72, 0.88))
	_label3d(world, "FIBER WAREHOUSE", b2 + Vector3(-5.1, 3.5, 0), 72, 0.0052, Color(0.85, 0.93, 1.0), false, -PI * 0.5)

	# flagpole
	_cyl(world, Vector3(-5.6, 3.6, 6.0), 0.07, 7.2, Color(0.8, 0.82, 0.85))
	_box(world, Vector3(-5.6, 6.75, 6.0), Vector3(0.05, 0.5, 1.0), Color(1.0, 0.82, 0.2))
	_box(world, Vector3(-5.6, 7.1, 6.0), Vector3(0.05, 0.5, 1.0), Color(0.1, 0.3, 0.75))
	_box(world, Vector3(-5.6, 7.45, 6.0), Vector3(0.05, 0.5, 1.0), Color(0.85, 0.15, 0.15))

	_add_tree(world, 8.2, 10.0, 0.9, 0)
	_add_tree(world, -8.4, 11.0, 1.0, 0)
	_add_tree(world, 8.6, 31.0, 1.1, 0)
	_add_tree(world, -8.6, 31.5, 0.9, 0)

func _build_site_base() -> void:
	# collision na sahig para sa buong subdivision (top sa y = 0.0)
	_solid(world, Vector3(0, -0.05, -5061.5), Vector3(52.0, 0.1, 158.0))
	var plaza_c := Color(0.7, 0.71, 0.73)
	# plaza (z -5033..-4983)
	_box(world, Vector3(0, -0.05, -5008.0), Vector3(46.0, 0.1, 50.0), plaza_c)
	# barangay street papunta sa mga bahay (z -5033..-5116)
	_box(world, Vector3(0, -0.05, -5074.5), Vector3(ROAD_HALF * 2.0, 0.1, 83.0), ASPHALT)
	_box(world, Vector3(-3.02, 0.012, -5074.5), Vector3(0.1, 0.02, 83.0), Color(0.9, 0.9, 0.86))
	_box(world, Vector3(3.02, 0.012, -5074.5), Vector3(0.1, 0.02, 83.0), Color(0.9, 0.9, 0.86))
	# dead-end plaza sa harap ng barangay hall (z -5116..-5136)
	_box(world, Vector3(0, -0.05, -5126.0), Vector3(30.0, 0.1, 20.0), plaza_c)

	# welcome arch (z = -5004)
	var post_c := Color(0.82, 0.84, 0.86)
	for sx in [-4.75, 4.75]:
		_box(world, Vector3(sx, 2.7, -5004.0), Vector3(0.55, 5.4, 0.55), post_c)
		_box(world, Vector3(sx, 0.3, -5004.0), Vector3(0.8, 0.6, 0.8), Color(0.62, 0.64, 0.67))
	_box(world, Vector3(0, 5.8, -5004.0), Vector3(10.8, 1.25, 0.45), Color(0.78, 0.2, 0.16))
	_label3d(world, "BRGY. MAHARLIKA", Vector3(0, 5.95, -5004.28), 96, 0.0058, Color(1.0, 0.92, 0.6), false)
	_label3d(world, "FIBER INTERNET SITE", Vector3(0, 5.47, -5004.28), 44, 0.0042, Color(1.0, 0.95, 0.85), false)

	# barangay hall (z = -5134)
	var hz := -5134.0
	var hall_wall := Color(0.94, 0.9, 0.78)
	_box(world, Vector3(0, 2.1, hz), Vector3(18.0, 4.2, 10.0), hall_wall)
	_prism(world, Vector3(0, 4.2 + 1.1, hz), Vector3(11.6, 2.2, 19.6), Color(0.55, 0.22, 0.16), PI * 0.5)
	for px in [-8.2, -3.0, 3.0, 8.2]:
		_box(world, Vector3(px, 2.1, hz + 5.25), Vector3(0.5, 4.2, 0.45), Color(0.97, 0.96, 0.92))
	_box(world, Vector3(0, 1.5, hz + 5.04), Vector3(2.4, 3.0, 0.14), Color(0.38, 0.24, 0.14))
	_box(world, Vector3(-6.0, 2.2, hz + 5.04), Vector3(1.8, 1.4, 0.1), Color(0.55, 0.72, 0.88))
	_box(world, Vector3(6.0, 2.2, hz + 5.04), Vector3(1.8, 1.4, 0.1), Color(0.55, 0.72, 0.88))
	_box(world, Vector3(0, 0.1, hz + 6.4), Vector3(5.0, 0.2, 2.2), Color(0.78, 0.79, 0.81))
	_label3d(world, "BARANGAY HALL", Vector3(0, 4.55, hz + 5.35), 96, 0.0085, Color(1.0, 0.88, 0.45), false)
	_cyl(world, Vector3(-12.5, 3.2, hz + 4.0), 0.08, 6.4, Color(0.8, 0.82, 0.85))
	_box(world, Vector3(-12.5, 6.05, hz + 4.0), Vector3(0.05, 0.5, 1.1), Color(0.1, 0.3, 0.75))
	_box(world, Vector3(-12.5, 5.55, hz + 4.0), Vector3(0.05, 0.5, 1.1), Color(0.85, 0.15, 0.15))

	# fiber NAP cabinet (kaliwa ng plaza)
	var nap := Vector3(-9.0, 0.0, -5001.0)
	_box(world, nap + Vector3(0, 0.08, 0), Vector3(1.9, 0.16, 1.2), Color(0.6, 0.62, 0.65))
	_box(world, nap + Vector3(0, 1.12, 0), Vector3(1.4, 1.9, 0.8), Color(0.18, 0.52, 0.3), true)
	_box(world, nap + Vector3(0, 2.12, 0), Vector3(1.55, 0.12, 0.95), Color(0.12, 0.36, 0.22))
	_box(world, nap + Vector3(0.5, 1.15, 0.42), Vector3(0.08, 0.3, 0.06), Color(0.85, 0.87, 0.9))
	_label3d(world, "FIBER NAP", nap + Vector3(0, 1.55, 0.42), 64, 0.006, Color(1.0, 0.95, 0.8), false)
	_label3d(world, "FIBER NAP", nap + Vector3(0, 2.55, 0), 64, 0.006, Color(0.95, 0.85, 0.4), true)
	# fiber cables papasok sa NAP mula sa lupa
	_box(world, nap + Vector3(0, 0.45, 0.5), Vector3(0.5, 0.06, 0.9), Color(0.95, 0.5, 0.1))

	# sari-sari store (kanan ng plaza)
	var st := Vector3(17.5, 0.0, -5001.0)
	_box(world, st + Vector3(0, 0.05, 0), Vector3(7.6, 0.1, 6.6), Color(0.72, 0.73, 0.75))
	_box(world, st + Vector3(0, 1.6, 0), Vector3(6.2, 3.2, 5.4), Color(0.74, 0.9, 0.8), true)
	_prism(world, st + Vector3(0, 3.2 + 0.8, 0), Vector3(6.2, 1.6, 7.0), Color(0.45, 0.3, 0.2), PI * 0.5)
	_box(world, st + Vector3(-3.14, 1.45, 0.0), Vector3(0.12, 2.3, 3.2), Color(0.2, 0.18, 0.16))
	_box(world, st + Vector3(-3.75, 2.72, 0.0), Vector3(1.3, 0.1, 5.6), Color(0.78, 0.24, 0.2))
	_label3d(world, "SARI-SARI STORE", st + Vector3(-3.78, 3.3, 0.0), 72, 0.0055, Color(1.0, 0.9, 0.4), false, -PI * 0.5)
	for kz in [-1.8, -0.6, 0.6, 1.8]:
		_box(world, st + Vector3(-3.22, 0.55, kz), Vector3(0.16, 0.5, 0.7), [Color(0.9, 0.3, 0.25), Color(0.95, 0.75, 0.2), Color(0.3, 0.6, 0.9), Color(0.4, 0.75, 0.4)][int(absf(kz) * 10.0) % 4])

	# waiting shed (kaliwa, tabi ng street)
	var ws := Vector3(-9.5, 0.0, -5038.5)
	_box(world, ws + Vector3(0, 0.04, 0), Vector3(4.4, 0.08, 2.4), Color(0.68, 0.69, 0.71))
	for wx in [-1.9, 1.9]:
		for wz in [-0.9, 0.9]:
			_box(world, ws + Vector3(wx, 1.3, wz), Vector3(0.16, 2.6, 0.16), Color(0.55, 0.57, 0.6))
	_box(world, ws + Vector3(0, 2.7, 0), Vector3(4.8, 0.14, 2.8), Color(0.2, 0.42, 0.3))
	_box(world, ws + Vector3(0, 0.5, -0.75), Vector3(3.4, 0.12, 0.45), Color(0.5, 0.36, 0.22))
	_box(world, ws + Vector3(0, 0.25, -0.75), Vector3(3.2, 0.5, 0.12), Color(0.45, 0.32, 0.2))

	# street lamps sa plaza
	_add_lamp(world, -4.4, -4992.0, 1.0)
	_add_lamp(world, 4.4, -4992.0, -1.0)
	_add_lamp(world, -6.2, -5027.0, 1.0)
	_add_lamp(world, 6.2, -5027.0, -1.0)
	_add_lamp(world, -6.0, -5112.0, 1.0)
	_add_lamp(world, 6.0, -5112.0, -1.0)

	# mga puno sa paligid ng plaza at subdivision
	var tree_spots := [
		[-20.0, -4994.0, 1.15, 0], [20.0, -4990.0, 1.0, 1], [-19.5, -5018.0, 1.0, 0],
		[20.5, -5024.0, 1.1, 0], [-19.0, -5052.0, 1.1, 0], [19.0, -5046.0, 1.0, 1],
		[-19.5, -5068.0, 1.0, 0], [19.5, -5072.0, 1.1, 0], [-19.5, -5088.0, 1.1, 0],
		[19.5, -5106.0, 1.0, 0], [-11.0, -5113.0, 1.0, 1], [11.0, -5113.0, 1.0, 1],
		[-15.5, -5122.0, 1.1, 0], [15.0, -5124.0, 1.1, 1], [-22.0, -5100.0, 1.0, 0],
		[22.0, -5084.0, 1.0, 0], [-13.0, -5024.0, 0.95, 0], [14.0, -4968.0, 1.0, 0],
		[-14.0, -4966.0, 1.0, 1],
	]
	for ts in tree_spots:
		_add_tree(world, ts[0], ts[1], ts[2], ts[3])

func _build_pole(i: int, pos: Vector3, app: Vector3, side: int) -> Dictionary:
	var root := Node3D.new()
	root.name = "Poste%d" % (i + 1)
	root.position = pos
	world.add_child(root)
	# poste (may collision)
	_cyl(root, Vector3(0, POLE_H * 0.5, 0), 0.17, POLE_H, Color(0.63, 0.65, 0.68), true, 0.11)
	# crossarm at insulators
	_box(root, Vector3(0, 7.05, 0), Vector3(0.1, 0.12, 1.95), Color(0.32, 0.34, 0.38))
	for dz in [-0.78, -0.3, 0.3, 0.78]:
		_cyl(root, Vector3(0, 7.2, dz), 0.06, 0.18, Color(0.86, 0.88, 0.9))
	# transformer
	_cyl(root, Vector3(side * 0.38, 6.05, 0.0), 0.26, 0.78, Color(0.5, 0.53, 0.57))
	_box(root, Vector3(side * 0.2, 6.45, 0.0), Vector3(0.2, 0.08, 0.3), Color(0.35, 0.37, 0.4))
	# fiber terminal box (nakaharap sa kalsada, katabi ng poste)
	var tz := 0.46
	_box(root, app * 0.34 + Vector3(0, 5.5, tz), Vector3(0.26, 0.46, 0.38), Color(0.82, 0.84, 0.86))
	_box(root, app * 0.47 + Vector3(0, 5.5, tz), Vector3(0.04, 0.16, 0.28), Color(0.95, 0.52, 0.12))
	var led_mat := _led_mat(Color(1.0, 0.25, 0.15))
	var led := _box(root, app * 0.485 + Vector3(0, 5.64, tz), Vector3(0.06, 0.1, 0.1), Color.WHITE) as MeshInstance3D
	led.material_override = led_mat
	# fiber coil sa poste (dekorasyon)
	_cyl(root, app * 0.24 + Vector3(0, 4.75, -0.3), 0.14, 0.08, Color(0.95, 0.5, 0.1), false, -1.0, Vector3(PI * 0.5, 0, 0))
	var lbl := _label3d(root, "POSTE %d" % (i + 1), app * 0.66 + Vector3(0, 4.35, 0.2), 60, 0.006, Color(1.0, 0.9, 0.45))
	# ladder na nakasa (nakatago pa)
	var lad := _make_ladder(LADDER_LEN)
	var base_local := app * LADDER_BASE + Vector3(0, 0.0, 0)
	var top_local := app * LADDER_TOP_OFF + Vector3(0, POLE_TOP_Y, 0)
	lad.transform = Transform3D(_basis_y(top_local - base_local), base_local)
	lad.visible = false
	root.add_child(lad)
	return {
		"root": root, "pos": pos, "approach": app, "side": side,
		"installed": false, "led": led_mat, "label": lbl, "ladder": lad, "cable": null,
	}


func _build_house(i: int, pos: Vector3, side: int, wall: Color, roof: Color) -> Dictionary:
	var root := Node3D.new()
	root.name = "Bahay%d" % (i + 1)
	root.position = pos
	world.add_child(root)
	var fx := -side * 3.8
	var door_dz := 0.9
	var frame_c := Color(0.96, 0.96, 0.94)
	var glass_c := Color(0.55, 0.75, 0.9)

	# bakuran / slab
	_box(root, Vector3(0, -0.052, 0), Vector3(10.6, 0.1, 9.6), Color(0.72, 0.73, 0.75))
	_box(root, Vector3(-side * 5.9, -0.02, door_dz), Vector3(2.6, 0.1, 1.5), Color(0.79, 0.8, 0.82))
	# dingding (may collision)
	_box(root, Vector3(0, 1.55, 0), Vector3(7.6, 3.1, 7.0), wall, true)
	_box(root, Vector3(0, 0.22, 0), Vector3(7.72, 0.44, 7.12), Color(0.55, 0.56, 0.6))
	# bubong
	_prism(root, Vector3(0, 3.1 + 0.85, 0), Vector3(7.9, 1.7, 8.5), roof, PI * 0.5)
	_box(root, Vector3(0, 3.1, 0), Vector3(8.0, 0.12, 7.5), Color(0.95, 0.95, 0.93))

	# pinto
	_box(root, Vector3(fx - side * 0.05, 1.1, door_dz), Vector3(0.1, 2.2, 1.05), Color(0.42, 0.26, 0.15))
	_box(root, Vector3(fx - side * 0.09, 2.24, door_dz), Vector3(0.16, 0.12, 1.3), frame_c)
	_box(root, Vector3(fx - side * 0.11, 1.1, door_dz - 0.38), Vector3(0.05, 0.2, 0.08), Color(0.9, 0.78, 0.3))
	_box(root, Vector3(fx - side * 0.42, 0.09, door_dz), Vector3(0.84, 0.18, 1.6), Color(0.74, 0.75, 0.77))

	# bintana sa harap
	for wz in [-1.55, 2.55]:
		_box(root, Vector3(fx - side * 0.04, 1.78, wz), Vector3(0.1, 1.3, 1.42), frame_c)
		_box(root, Vector3(fx - side * 0.08, 1.78, wz), Vector3(0.08, 1.08, 1.2), glass_c)
		_box(root, Vector3(fx - side * 0.1, 1.78, wz), Vector3(0.05, 1.08, 0.07), frame_c)
	# bintana sa gilid (nakikita paglapit)
	for wx in [-1.9, 1.9]:
		_box(root, Vector3(wx, 1.78, 3.54), Vector3(1.42, 1.3, 0.1), frame_c)
		_box(root, Vector3(wx, 1.78, 3.58), Vector3(1.2, 1.08, 0.08), glass_c)
		_box(root, Vector3(wx, 1.78, 3.6), Vector3(0.07, 1.08, 0.05), frame_c)
		_box(root, Vector3(wx, 1.78, 3.44), Vector3(1.42, 1.3, 0.1), frame_c)

	# modem / router sa tabi ng pinto
	var rz := door_dz + 1.02
	_box(root, Vector3(fx - side * 0.1, 1.42, rz), Vector3(0.16, 0.46, 0.36), Color(0.1, 0.1, 0.12))
	_box(root, Vector3(fx - side * 0.1, 1.78, rz - 0.11), Vector3(0.045, 0.3, 0.045), Color(0.1, 0.1, 0.12))
	_box(root, Vector3(fx - side * 0.1, 1.78, rz + 0.11), Vector3(0.045, 0.3, 0.045), Color(0.1, 0.1, 0.12))
	var led_mat := _led_mat(Color(1.0, 0.25, 0.15))
	var led := _box(root, Vector3(fx - side * 0.19, 1.55, rz), Vector3(0.06, 0.08, 0.3), Color.WHITE) as MeshInstance3D
	led.material_override = led_mat
	# maliit na fiber jack sa dingding
	_box(root, Vector3(fx - side * 0.08, 1.55, door_dz + 0.72), Vector3(0.1, 0.24, 0.2), Color(0.95, 0.5, 0.1))

	var lbl := _label3d(root, "BAHAY %d\nWALANG INTERNET" % (i + 1), Vector3(fx - side * 0.14, 2.82, 0.55), 58, 0.0042, Color(1.0, 0.62, 0.5), false, -side * PI * 0.5)
	var door_world := pos + Vector3(fx - side * 0.65, 0.0, door_dz)
	return {
		"root": root, "pos": pos, "door": door_world, "pole": i, "side": side,
		"installed": false, "led": led_mat, "label": lbl, "wire": null,
	}


func _build_poles_and_houses() -> void:
	var specs := [
		{"side": -1, "z": -5046.0, "wall": Color(0.96, 0.9, 0.76), "roof": Color(0.72, 0.2, 0.16)},
		{"side": 1, "z": -5062.0, "wall": Color(0.74, 0.9, 0.8), "roof": Color(0.18, 0.36, 0.62)},
		{"side": -1, "z": -5080.0, "wall": Color(0.97, 0.8, 0.68), "roof": Color(0.45, 0.3, 0.2)},
		{"side": 1, "z": -5098.0, "wall": Color(0.76, 0.86, 0.95), "roof": Color(0.2, 0.5, 0.32)},
	]
	for i in specs.size():
		var sp: Dictionary = specs[i]
		var side: int = sp["side"]
		var hz: float = sp["z"]
		var ppos := Vector3(side * 4.35, 0.0, hz)
		var app := Vector3(-side, 0.0, 0.0)
		poles.append(_build_pole(i, ppos, app, side))
		houses.append(_build_house(i, Vector3(side * 11.8, 0.0, hz), side, sp["wall"], sp["roof"]))
		# maliliit na halaman sa harap ng bahay
		_add_tree(world, side * 16.3, hz - 3.6, 0.55, 0)
		_add_tree(world, side * 7.4, hz - 4.1, 0.5, 1)


func _spawn_vehicle() -> void:
	vehicle = MulticabScript.new()
	vehicle.position = Vector3(0, 0, 0)
	world.add_child(vehicle)


func _spawn_player() -> void:
	player = PlayerScript.new()
	player.position = PLAYER_START
	add_child(player)
	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	pitch_node = Node3D.new()
	cam_pivot.add_child(pitch_node)
	cam = Camera3D.new()
	cam.position = Vector3(0, 0, cam_dist)
	cam.fov = 70.0
	cam.far = 900.0
	cam.current = true
	pitch_node.add_child(cam)
	cam_pivot.position = player.position + Vector3(0, 1.3, 0)
	cam_pivot.rotation.y = yaw
	pitch_node.rotation.x = pitch


func _build_ladders() -> void:
	# ladder na bitbit ni Gabriel
	carry_ladder = _make_ladder(3.3)
	carry_ladder.position = Vector3(0.46, 1.02, 0.66)
	carry_ladder.rotation = Vector3(-1.12, 0.12, 0.0)
	carry_ladder.visible = false
	player.model.add_child(carry_ladder)


func _ready() -> void:
	rng.seed = 20261230
	_build_environment()
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	_build_ground()
	_build_barracks()
	_build_site_base()
	_build_poles_and_houses()
	_spawn_vehicle()
	_spawn_player()
	_build_ladders()
	_build_hud()
	_update_checklist()
	_set_hud_for("drive")
	_snap_camera_drive()
	_update_chunks()
	_toast("I-drive ang multicab papuntang Brgy. Maharlika! 5 km ang layo.", 3.0)

# ------------------------------------------------------------------ chunks (scenery sa highway)
func _update_chunks() -> void:
	var focus_z := 0.0
	if (mode == "drive" or mode == "arrive") and vehicle != null:
		focus_z = vehicle.position.z
	var kc := int(floor(-focus_z / CHUNK_LEN))
	for k in range(kc - 1, kc + 2):
		if k < CHUNK_MIN or k > CHUNK_MAX:
			continue
		if not chunks.has(k):
			chunks[k] = _build_chunk(k)
	for k in chunks.keys():
		if int(k) < kc - 2 or int(k) > kc + 2:
			_free_chunk(int(k))


func _free_chunk(k: int) -> void:
	if chunks.has(k):
		var n: Node = chunks[k]
		chunks.erase(k)
		if is_instance_valid(n):
			n.queue_free()


func _free_all_chunks() -> void:
	for k in chunks.keys():
		_free_chunk(int(k))


func _roadside_house(parent: Node, x: float, z: float, side: int, r: RandomNumberGenerator) -> void:
	var w := r.randf_range(4.8, 6.2)
	var d := r.randf_range(5.2, 7.0)
	var wall_cols := [Color(0.95, 0.9, 0.78), Color(0.82, 0.9, 0.86), Color(0.96, 0.84, 0.74), Color(0.8, 0.87, 0.94), Color(0.93, 0.86, 0.9)]
	var roof_cols := [Color(0.66, 0.24, 0.2), Color(0.2, 0.36, 0.58), Color(0.42, 0.32, 0.24), Color(0.24, 0.48, 0.34), Color(0.56, 0.56, 0.6)]
	var wc: Color = wall_cols[r.randi() % wall_cols.size()]
	var rc: Color = roof_cols[r.randi() % roof_cols.size()]
	_box(parent, Vector3(x, 1.5, z), Vector3(w, 3.0, d), wc)
	_prism(parent, Vector3(x, 3.0 + 0.75, z), Vector3(d + 0.8, 1.5, w + 0.8), rc, PI * 0.5)
	var fx := x - side * w * 0.5
	_box(parent, Vector3(fx - side * 0.05, 1.05, z - d * 0.2), Vector3(0.1, 2.1, 0.95), Color(0.4, 0.26, 0.16))
	_box(parent, Vector3(fx - side * 0.04, 1.75, z + d * 0.22), Vector3(0.1, 1.0, 1.1), Color(0.55, 0.74, 0.9))
	if r.randf() < 0.32:
		_label3d(parent, "SARI-SARI", Vector3(fx - side * 0.12, 2.66, z + d * 0.22), 56, 0.0045, Color(1.0, 0.9, 0.4), false, -side * PI * 0.5)


func _build_chunk(k: int) -> Node3D:
	var node := Node3D.new()
	node.name = "Chunk_%d" % k
	world.add_child(node)
	var r := RandomNumberGenerator.new()
	r.seed = 7717 + k * 7919
	var z_hi := -k * CHUNK_LEN
	var z_lo := -(k + 1) * CHUNK_LEN
	var z_start := z_hi - 2.0
	var z_end := maxf(z_lo + 2.0, CHUNK_CLEAR_Z)
	if z_start <= z_end:
		return node

	# gitnang guhit ng kalsada
	var dz := z_start
	var dash_c := Color(0.94, 0.94, 0.88)
	while dz > z_end:
		_box(node, Vector3(0, 0.02, dz), Vector3(0.14, 0.03, 2.7), dash_c)
		dz -= 8.0

	# mga poste ng ilaw
	for side in [-1, 1]:
		var lz := z_hi - 14.0 - (0.0 if side < 0 else 22.0)
		while lz > z_end + 3.0:
			_add_lamp(node, side * 4.15, lz, -side)
			lz -= 46.0

	# palayan / bukid sa likod
	var field_cols := [Color(0.6, 0.68, 0.3), Color(0.72, 0.64, 0.35), Color(0.46, 0.6, 0.3), Color(0.66, 0.7, 0.36)]
	for side in [-1, 1]:
		for f in 2:
			var fx: float = side * r.randf_range(34.0, 58.0)
			var fz := r.randf_range(z_end + 10.0, z_start - 10.0)
			var fw := r.randf_range(24.0, 38.0)
			var fd := r.randf_range(50.0, 84.0)
			var fc: Color = field_cols[r.randi() % field_cols.size()]
			_box(node, Vector3(fx, -0.055, fz), Vector3(fw, 0.06, fd), fc)

	# mga puno
	for side in [-1, 1]:
		var count := 8
		for i in count:
			var tx: float = side * r.randf_range(6.8, 22.0)
			var tz := r.randf_range(z_end + 2.0, z_start)
			var sc := r.randf_range(0.85, 1.3)
			var kind := 0 if r.randf() < 0.68 else 1
			_add_tree(node, tx, tz, sc, kind)

	# mga bahay sa tabi ng kalsada
	for side in [-1, 1]:
		for i in 2:
			var hz := r.randf_range(z_end + 6.0, z_start - 6.0)
			if i == 1:
				hz = clampf(hz - 40.0, z_end + 4.0, z_start - 4.0)
			var hx: float = side * r.randf_range(10.8, 14.5)
			_roadside_house(node, hx, hz, side, r)

	# bakod / pader sa gilid
	for side in [-1, 1]:
		for i in 2:
			var fz := r.randf_range(z_end + 8.0, z_start - 8.0)
			var fl := r.randf_range(9.0, 18.0)
			if r.randf() < 0.5:
				_box(node, Vector3(side * 5.3, 0.42, fz), Vector3(0.16, 0.85, fl), Color(0.78, 0.78, 0.76))
			else:
				for p in int(fl / 2.2):
					_box(node, Vector3(side * 5.3, 0.55, fz - fl * 0.5 + p * 2.2 + 1.0), Vector3(0.14, 1.1, 0.14), Color(0.45, 0.33, 0.22))
				_box(node, Vector3(side * 5.3, 0.8, fz), Vector3(0.08, 0.12, fl), Color(0.5, 0.37, 0.24))
				_box(node, Vector3(side * 5.3, 0.45, fz), Vector3(0.08, 0.12, fl), Color(0.5, 0.37, 0.24))

	# kilometer markers tuwing 500 m
	if k >= 5 and k <= 45 and k % 5 == 0:
		var km := float(-z_hi) / 1000.0
		var txt := ("%d km" % int(round(km))) if absf(km - round(km)) < 0.01 else ("%.1f km" % km)
		var mz := z_hi - 0.9
		_box(node, Vector3(4.65, 0.8, mz), Vector3(0.22, 1.6, 0.22), Color(0.95, 0.95, 0.92))
		_box(node, Vector3(4.65, 0.35, mz), Vector3(0.26, 0.35, 0.26), Color(0.2, 0.55, 0.3))
		_box(node, Vector3(4.65, 1.72, mz + 0.1), Vector3(1.05, 0.62, 0.08), Color(0.16, 0.5, 0.3))
		_label3d(node, txt, Vector3(4.65, 1.72, mz + 0.16), 64, 0.0058, Color(1.0, 0.96, 0.8), false)
	return node

# ------------------------------------------------------------------ HUD
func _panel_box(alpha: float = 0.52) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, alpha)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	touch = TouchScript.new()
	hud.add_child(touch)

	# ---- misyon panel (top-left)
	var panel := _panel_box(0.52)
	panel.position = Vector2(16, 16)
	hud.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)
	vb.add_child(_lbl("FIBER INSTALL MISSION", 22, Color(1, 0.85, 0.3)))
	phase_label = _lbl("", 20, Color(0.75, 0.88, 1.0))
	vb.add_child(phase_label)
	drive_info = _lbl("", 18, Color(0.9, 0.95, 1.0))
	vb.add_child(drive_info)
	check_label = _lbl("", 18, Color(0.92, 0.96, 1.0))
	vb.add_child(check_label)
	hint_label = _lbl("", 19, Color(0.65, 1.0, 0.7))
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.custom_minimum_size = Vector2(340, 0)
	vb.add_child(hint_label)

	# ---- drive gauge (top-right, sa ilalim ng MENU button)
	gauge_panel = _panel_box(0.52)
	hud.add_child(gauge_panel)
	gauge_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gauge_panel.offset_left = -326.0
	gauge_panel.offset_right = -16.0
	gauge_panel.offset_top = 112.0
	gauge_panel.offset_bottom = 276.0
	var gvb := VBoxContainer.new()
	gvb.alignment = BoxContainer.ALIGNMENT_CENTER
	gvb.add_theme_constant_override("separation", 4)
	gauge_panel.add_child(gvb)
	dist_label = _lbl("5.00 km", 40, Color(1, 0.88, 0.4))
	dist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gvb.add_child(dist_label)
	speed_label = _lbl("0 km/h", 26, Color.WHITE)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gvb.add_child(speed_label)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(1, 1, 1, 0.18)
	bar_bg.custom_minimum_size = Vector2(260, 16)
	gvb.add_child(bar_bg)
	bar_fill = ColorRect.new()
	bar_fill.color = Color(1.0, 0.78, 0.25)
	bar_fill.position = Vector2(0, 0)
	bar_fill.size = Vector2(0, 16)
	bar_bg.add_child(bar_fill)
	var g_hint := _lbl("W/↑ gas • S/↓ preno • A D / ← → manibela", 15, Color(0.75, 0.85, 0.95))
	g_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gvb.add_child(g_hint)

	# ---- MENU button (top-right)
	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.add_theme_font_size_override("font_size", 26)
	hud.add_child(menu_btn)
	menu_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu_btn.offset_left = -156.0
	menu_btn.offset_right = -16.0
	menu_btn.offset_top = 16.0
	menu_btn.offset_bottom = 76.0
	menu_btn.pressed.connect(func(): exit_requested.emit())

	# ---- toast (bottom center)
	toast = Label.new()
	toast.add_theme_font_size_override("font_size", 32)
	toast.add_theme_color_override("font_outline_color", Color.BLACK)
	toast.add_theme_constant_override("outline_size", 8)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.modulate.a = 0.0
	hud.add_child(toast)
	toast.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	toast.offset_left = 40.0
	toast.offset_right = -40.0
	toast.offset_top = -200.0
	toast.offset_bottom = -110.0

	# ---- prompt
	action_prompt = Label.new()
	action_prompt.add_theme_font_size_override("font_size", 22)
	action_prompt.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	action_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	action_prompt.add_theme_constant_override("outline_size", 6)
	action_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action_prompt.text = ""
	hud.add_child(action_prompt)
	action_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	action_prompt.offset_top = -88.0
	action_prompt.offset_bottom = -48.0

	# ---- action button (bottom-right, yellow)
	action_btn = _big_button("AZYON", Color(1.0, 0.82, 0.32), Color(0.1, 0.08, 0.03))
	action_btn.visible = false
	action_btn.pressed.connect(_on_action_pressed)
	hud.add_child(action_btn)
	action_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action_btn.offset_left = -330.0
	action_btn.offset_right = -24.0
	action_btn.offset_top = -152.0
	action_btn.offset_bottom = -92.0

	# ---- turbo button (drive mode, bottom-right)
	turbo_btn = _big_button("TURBO!", Color(1.0, 0.55, 0.2), Color(0.12, 0.05, 0.02))
	turbo_btn.pressed.connect(func(): turbo_btn_down = true)
	turbo_btn.button_up.connect(func(): turbo_btn_down = false)
	hud.add_child(turbo_btn)
	turbo_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	turbo_btn.offset_left = -260.0
	turbo_btn.offset_right = -24.0
	turbo_btn.offset_top = -152.0
	turbo_btn.offset_bottom = -92.0

	# ---- fade
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 1)
	fade_rect.modulate.a = 0.0
	fade_rect.visible = false
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fade_rect)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _big_button(text: String, bg: Color, fg: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(10)
	b.add_theme_stylebox_override("normal", sb)
	var sb2 := sb.duplicate()
	sb2.bg_color = bg.lightened(0.25)
	b.add_theme_stylebox_override("hover", sb2)
	b.add_theme_stylebox_override("pressed", sb2)
	return b


func _set_hud_for(ph: String) -> void:
	var driving := ph == "drive" or ph == "arrive" or ph == "fade"
	gauge_panel.visible = driving
	drive_info.visible = driving
	check_label.visible = not driving
	turbo_btn.visible = ph == "drive"
	if driving:
		phase_label.text = "Mula sa: Fiber Ops Barracks"
		drive_info.text = "Layo: 5.00 km papuntang Brgy. Maharlika\nSHIFT o TURBO = bibilis ang takbo"
		hint_label.text = "Sundan ang kalsada. Pagdating sa site, kunin ang ladder sa bubong ng multicab."
	else:
		phase_label.text = "Lokasyon: Brgy. Maharlika Subdivision"
	_update_checklist()


func _update_checklist() -> void:
	if check_label == null:
		return
	var lines: Array = []
	for i in poles.size():
		var pf := "[X]" if poles[i]["installed"] else "[ ]"
		var hf := "[X]" if houses[i]["installed"] else "[ ]"
		lines.append("%s Poste %d fiber  |  %s Bahay %d internet" % [pf, i + 1, hf, i + 1])
	check_label.text = "\n".join(lines)


func _toast(text: String, secs: float = 1.8) -> void:
	toast.text = text
	toast.modulate.a = 1.0
	if toast_tween != null:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_interval(secs)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.6)

# ------------------------------------------------------------------ loop
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if key == KEY_E and mode == "work":
			_on_action_pressed()
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist - 0.8, 3.0, 14.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist + 0.8, 3.0, 14.0)


func _move_input() -> Vector2:
	var mv: Vector2 = touch.move_vec
	if Input.is_key_pressed(KEY_W):
		mv.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		mv.y += 1.0
	if Input.is_key_pressed(KEY_A):
		mv.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		mv.x += 1.0
	return mv.limit_length(1.0)


func _process(delta: float) -> void:
	t += delta
	var look: Vector2 = touch.consume_look()
	var zoom: float = touch.consume_zoom()
	if mode == "drive" or mode == "arrive" or mode == "fade":
		_camera_input_drive(look, zoom, delta)
		if mode != "fade":
			_update_drive(delta)
		if mode == "drive" or mode == "arrive":
			var target: Vector3 = vehicle.position + Vector3(0, 2.5, 0)
			cam_pivot.position = cam_pivot.position.lerp(target, clampf(delta * 9.0, 0.0, 1.0))
			cam_pivot.rotation.y = veh_yaw + cam_yaw_offset
			pitch_node.rotation.x = pitch
			cam.position.z = lerpf(cam.position.z, cam_dist, clampf(delta * 8.0, 0.0, 1.0))
			cam.fov = lerpf(cam.fov, 80.0 if boosting else 70.0, clampf(delta * 3.0, 0.0, 1.0))
	else:
		_camera_input_work(look, zoom, delta)
		_update_work(delta)
		cam_pivot.rotation.y = yaw
		pitch_node.rotation.x = pitch
		cam.position.z = lerpf(cam.position.z, cam_dist, clampf(delta * 10.0, 0.0, 1.0))
		cam_pivot.position = cam_pivot.position.lerp(player.position + Vector3(0, 1.3, 0), clampf(delta * 12.0, 0.0, 1.0))
		cam.fov = lerpf(cam.fov, 70.0, clampf(delta * 4.0, 0.0, 1.0))


func _camera_input_drive(look: Vector2, zoom: float, delta: float) -> void:
	cam_yaw_offset -= look.x * 0.006
	pitch = clampf(pitch - look.y * 0.004, -1.05, -0.12)
	var kl := Input.is_key_pressed(KEY_LEFT)
	var kr := Input.is_key_pressed(KEY_RIGHT)
	if kl:
		cam_yaw_offset += 1.8 * delta
	if kr:
		cam_yaw_offset -= 1.8 * delta
	cam_yaw_offset = wrapf(cam_yaw_offset, -PI, PI)
	if not kl and not kr and absf(look.x) < 0.01:
		cam_yaw_offset = lerp_angle(cam_yaw_offset, 0.0, clampf(delta * 2.2, 0.0, 1.0))
	if Input.is_key_pressed(KEY_UP):
		pitch = clampf(pitch + 0.9 * delta, -1.05, -0.12)
	if Input.is_key_pressed(KEY_DOWN):
		pitch = clampf(pitch - 0.9 * delta, -1.05, -0.12)
	cam_dist = clampf(cam_dist + zoom * 0.016, 5.5, 14.0)


func _camera_input_work(look: Vector2, zoom: float, delta: float) -> void:
	yaw -= look.x * 0.006
	pitch = clampf(pitch - look.y * 0.004, -1.2, -0.22)
	if Input.is_key_pressed(KEY_LEFT):
		yaw += 1.8 * delta
	if Input.is_key_pressed(KEY_RIGHT):
		yaw -= 1.8 * delta
	if Input.is_key_pressed(KEY_UP):
		pitch = clampf(pitch + 1.0 * delta, -1.2, -0.22)
	if Input.is_key_pressed(KEY_DOWN):
		pitch = clampf(pitch - 1.0 * delta, -1.2, -0.22)
	if Input.is_key_pressed(KEY_EQUAL):
		cam_dist = clampf(cam_dist - 5.0 * delta, 3.0, 14.0)
	if Input.is_key_pressed(KEY_MINUS):
		cam_dist = clampf(cam_dist + 5.0 * delta, 3.0, 14.0)
	cam_dist = clampf(cam_dist + zoom * 0.016, 3.0, 14.0)


func _snap_camera_drive() -> void:
	cam_pivot.position = vehicle.position + Vector3(0, 2.5, 0)
	cam_pivot.rotation.y = veh_yaw + cam_yaw_offset
	pitch_node.rotation.x = pitch
	cam.position.z = cam_dist
	cam.fov = 70.0


# ------------------------------------------------------------------ drive phase
func _update_drive(delta: float) -> void:
	mission_time += delta
	var gas := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var brk := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var key_steer := 0.0
	if Input.is_key_pressed(KEY_A):
		key_steer -= 1.0
	if Input.is_key_pressed(KEY_D):
		key_steer += 1.0
	var mv: Vector2 = touch.move_vec
	var throttle := 1.0 if gas else 0.0
	var brake := 1.0 if brk else 0.0
	if mv.y < -0.2:
		throttle = maxf(throttle, clampf(-mv.y, 0.0, 1.0))
	elif mv.y > 0.2:
		brake = maxf(brake, clampf(mv.y, 0.0, 1.0))
	var steer_in := clampf(mv.x + key_steer, -1.0, 1.0)
	boosting = (Input.is_key_pressed(KEY_SHIFT) or turbo_btn_down) and throttle > 0.0 and mode == "drive" and veh_speed > 1.0

	if mode == "arrive":
		boosting = false
		steer_in = 0.0
		veh_speed = move_toward(veh_speed, 0.0, 42.0 * delta)
	elif throttle > 0.0:
		var top := MAX_SPEED * (BOOST_MULT if boosting else 1.0)
		if veh_speed < 0.0:
			veh_speed = move_toward(veh_speed, 0.0, BRAKE * throttle * delta)
		else:
			var k := 1.0 - pow(clampf(veh_speed / top, 0.0, 1.0), 2.0)
			veh_speed = minf(veh_speed + ACCEL * throttle * (0.3 + 0.7 * k) * (1.35 if boosting else 1.0) * delta, top)
	elif brake > 0.0:
		if veh_speed > 0.25:
			veh_speed = move_toward(veh_speed, 0.0, BRAKE * brake * delta)
		else:
			veh_speed = move_toward(veh_speed, -REV_MAX, REV_ACCEL * brake * delta)
	else:
		veh_speed = move_toward(veh_speed, 0.0, (COAST + absf(veh_speed) * 0.1) * delta)

	if mode == "arrive":
		veh_yaw = lerp_angle(veh_yaw, 0.0, clampf(delta * 3.0, 0.0, 1.0))
	else:
		var grip := clampf(absf(veh_speed) / 16.0, 0.0, 1.0)
		var dirn := 1.0 if veh_speed >= 0.0 else -1.0
		veh_yaw -= steer_in * STEER_RATE * grip * dirn * delta
		if absf(steer_in) < 0.05:
			veh_yaw = lerp_angle(veh_yaw, 0.0, clampf(delta * 1.4, 0.0, 1.0))
		veh_yaw = clampf(veh_yaw, -MAX_YAW, MAX_YAW)

	var fwd := Vector3(-sin(veh_yaw), 0.0, -cos(veh_yaw))
	vehicle.position += fwd * veh_speed * delta
	if absf(vehicle.position.x) > ROAD_LIMIT_X:
		vehicle.position.x = clampf(vehicle.position.x, -ROAD_LIMIT_X, ROAD_LIMIT_X)
		veh_speed = move_toward(veh_speed, 0.0, (6.0 + absf(veh_speed) * 0.5) * delta)
		veh_yaw = lerp_angle(veh_yaw, 0.0, clampf(delta * 2.5, 0.0, 1.0))
	if mode == "arrive" and vehicle.position.z < -5026.0:
		vehicle.position.z = -5026.0
		veh_speed = 0.0
	vehicle.position.y = 0.0
	vehicle.rotation = Vector3(0.0, veh_yaw, 0.0)

	wheel_spin -= veh_speed * delta / 0.4
	for w in vehicle.wheels:
		w.rotation.x = wheel_spin
	var roll_t := -steer_in * clampf(absf(veh_speed) / 20.0, 0.0, 1.0) * 0.04
	veh_roll = lerpf(veh_roll, roll_t, clampf(delta * 6.0, 0.0, 1.0))
	vehicle.rotation = Vector3(0.0, veh_yaw, veh_roll)

	_update_chunks()

	var remaining := clampf(vehicle.position.z - DEST_Z, 0.0, ROUTE_M)
	dist_label.text = "%.2f km na lang" % (remaining / 1000.0)
	speed_label.text = "%d km/h%s" % [int(round(absf(veh_speed) * 3.6)), "   TURBO!" if boosting else ""]
	bar_fill.size = Vector2(260.0 * (1.0 - remaining / ROUTE_M), 16.0)

	if mode == "drive":
		var km_done := int(floor((ROUTE_M - remaining) / 1000.0))
		if km_done > km_milestone and km_done < 5:
			km_milestone = km_done
			_toast("%d km na! %d km pa papuntang Brgy. Maharlika." % [km_done, 5 - km_done], 2.0)
		if vehicle.position.z <= DEST_Z:
			mode = "arrive"
			boosting = false
			turbo_btn.visible = false
			_toast("Narating mo ang Brgy. Maharlika Subdivision!", 2.2)
			_set_hud_for("arrive")
	elif mode == "arrive":
		if absf(veh_speed) < 0.4:
			veh_speed = 0.0
			_begin_arrive_fade()


func _begin_arrive_fade() -> void:
	if mode == "fade":
		return
	mode = "fade"
	turbo_btn.visible = false
	fade_rect.visible = true
	fade_rect.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.3)
	tw.tween_callback(_do_arrive_setup)
	tw.tween_interval(0.25)
	tw.tween_property(fade_rect, "modulate:a", 0.0, 0.45)
	tw.tween_callback(_finish_arrive_fade)


func _do_arrive_setup() -> void:
	vehicle.position = PARK_POS
	vehicle.rotation = Vector3.ZERO
	veh_yaw = 0.0
	veh_speed = 0.0
	veh_roll = 0.0
	wheel_spin = 0.0
	for w in vehicle.wheels:
		w.rotation.x = 0.0
	player.position = PLAYER_START
	player.velocity = Vector3.ZERO
	player.wish_dir = Vector3.ZERO
	player.model.rotation.y = 0.0
	player.set_physics_process(true)
	_free_all_chunks()
	yaw = 0.0
	pitch = -0.42
	cam_dist = 6.8
	cam_pivot.position = player.position + Vector3(0, 1.3, 0)
	cam_pivot.rotation.y = yaw
	pitch_node.rotation.x = pitch
	cam.position.z = cam_dist
	cam.fov = 70.0
	_set_hud_for("work")


func _finish_arrive_fade() -> void:
	fade_rect.visible = false
	mode = "work"
	_toast("Narating mo ang Brgy. Maharlika! Kunin ang ladder sa bubong ng multicab at mag-install ng fiber.", 3.4)

# ------------------------------------------------------------------ work phase
func _pole_base(pi: int) -> Vector3:
	var p: Dictionary = poles[pi]
	var pos: Vector3 = p["pos"]
	var ap: Vector3 = p["approach"]
	return pos + ap * LADDER_BASE


func _ladder_point(pi: int, f: float) -> Vector3:
	var p: Dictionary = poles[pi]
	var pos: Vector3 = p["pos"]
	var ap: Vector3 = p["approach"]
	var off := lerpf(LADDER_BASE, 0.55, f)
	return Vector3(pos.x + ap.x * off, f * CLIMB_TOP_Y, pos.z + ap.z * off)


func _update_work(delta: float) -> void:
	mission_time += delta
	if player.position.y < -4.0 and climb == "none" and task == "":
		player.position = PLAYER_START
		player.velocity = Vector3.ZERO
	var busy_climb := climb == "up" or climb == "down"
	var can_walk := mode == "work" and not finished and climb == "none" and task == ""
	if can_walk:
		var mv := _move_input()
		player.wish_dir = Basis(Vector3.UP, yaw) * Vector3(mv.x, 0.0, mv.y)
	else:
		player.wish_dir = Vector3.ZERO
	if mode != "work":
		touch.arrow_visible = false
		return
	if busy_climb:
		_advance_climb(delta)
	elif task != "":
		_advance_task(delta)
	_update_action()
	_refresh_action_ui()
	_update_guide_arrow()


func _advance_climb(delta: float) -> void:
	climb_t += delta / (CLIMB_UP_TIME if climb == "up" else CLIMB_DOWN_TIME)
	var k := clampf(climb_t, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	var p: Dictionary = poles[climb_pole]
	var ap: Vector3 = p["approach"]
	player.model.rotation.y = atan2(-ap.x, -ap.z)
	if climb == "up":
		player.position = _ladder_point(climb_pole, e)
		player._swing(sin(t * 11.0) * 0.5)
		if k >= 1.0:
			climb = "top"
			player.position = _ladder_point(climb_pole, 1.0)
			player._swing(0.3)
			_toast("Nasa tuktok ka na ng Poste %d! Ikabit ang fiber." % (climb_pole + 1), 2.2)
	else:
		player.position = _ladder_point(climb_pole, 1.0 - e)
		player._swing(sin(t * 11.0) * 0.5)
		if k >= 1.0:
			var pi := climb_pole
			player.position = _pole_base(pi)
			player.velocity = Vector3.ZERO
			player.set_physics_process(true)
			climb = "none"
			climb_pole = -1
			player._swing(0.0)


func _advance_task(delta: float) -> void:
	task_t += delta
	var need := INSTALL_FIBER_TIME if task == "fiber" else INSTALL_HOUSE_TIME
	if task_t < need:
		return
	if task == "fiber":
		_finish_fiber(task_pole)
	else:
		_finish_house(task_house)
	task = ""
	task_t = 0.0
	task_pole = -1
	task_house = -1


func _finish_fiber(pi: int) -> void:
	var p: Dictionary = poles[pi]
	p["installed"] = true
	poles_done += 1
	_set_led(p["led"], true)
	var lbl: Label3D = p["label"]
	lbl.text = "POSTE %d  OK" % (pi + 1)
	lbl.modulate = Color(0.55, 1.0, 0.6)
	_make_site_cable(pi)
	_update_checklist()
	_toast("Nakabit na ang fiber sa Poste %d! Bumaba ka na at kunin ang ladder." % (pi + 1), 2.6)


func _make_site_cable(pi: int) -> void:
	var p: Dictionary = poles[pi]
	var h: Dictionary = houses[pi]
	var ppos: Vector3 = p["pos"]
	var hpos: Vector3 = h["pos"]
	var side: int = h["side"]
	var ap: Vector3 = p["approach"]
	var a := ppos + Vector3(0, 7.15, 0)
	var b := hpos + Vector3(-side * 3.92, 3.12, 1.4)
	var mid := (a + b) * 0.5 + Vector3(0, -0.75, 0)
	var cc := Color(0.06, 0.06, 0.07)
	_beam(world, a, mid, 0.05, cc)
	_beam(world, mid, b, 0.05, cc)
	_beam(world, a, ppos + ap * 0.42 + Vector3(0, 5.74, 0.46), 0.045, cc)
	# maliit na fiber coil sa dulo ng cable sa bahay
	h["cable"] = true


func _finish_house(hi: int) -> void:
	var h: Dictionary = houses[hi]
	h["installed"] = true
	houses_done += 1
	_set_led(h["led"], true)
	var l: Label3D = h["label"]
	l.text = "BAHAY %d\nFIBER ONLINE!" % (hi + 1)
	l.modulate = Color(0.5, 1.0, 0.55)
	_update_checklist()
	_toast("May fiber internet na ang Bahay %d!" % (hi + 1), 2.4)
	if houses_done >= houses.size():
		_finish()


func _update_action() -> void:
	action_id = ""
	action_text = ""
	action_pole = -1
	action_house = -1
	if mode != "work" or finished or climb == "up" or climb == "down" or task != "":
		return
	if climb == "top":
		var p: Dictionary = poles[climb_pole]
		if not p["installed"]:
			action_id = "fiber"
			action_pole = climb_pole
			action_text = "IKABIT ANG FIBER"
		else:
			action_id = "down"
			action_text = "BUMABA"
		return
	var ppos := Vector2(player.position.x, player.position.z)
	var best := INF
	if ladder_mounted == -1 and ladder_state == "roof":
		var d := Vector2(vehicle.position.x - ppos.x, vehicle.position.z - ppos.y).length()
		if d <= CAR_LADDER_DIST and d < best:
			best = d
			action_id = "ladder_from_car"
			action_text = "KUNIN ANG LADDER"
	for i in poles.size():
		var p: Dictionary = poles[i]
		var base := _pole_base(i)
		var d := Vector2(base.x - ppos.x, base.z - ppos.y).length()
		if d > POLE_ACTION_DIST:
			continue
		if ladder_mounted == i:
			if p["installed"]:
				if d < best:
					best = d
					action_id = "ladder_from_pole"
					action_pole = i
					action_text = "KUNIN ANG LADDER"
			else:
				if d < best:
					best = d
					action_id = "climb_up"
					action_pole = i
					action_text = "UMAKYAT SA POSTE"
		elif ladder_state == "player" and not p["installed"] and d < best:
			best = d
			action_id = "mount_ladder"
			action_pole = i
			action_text = "IKASA ANG LADDER"
	for i in houses.size():
		var h: Dictionary = houses[i]
		if h["installed"]:
			continue
		var dp: Vector3 = h["door"]
		var d := Vector2(dp.x - ppos.x, dp.z - ppos.y).length()
		if d <= HOUSE_ACTION_DIST and d < best:
			best = d
			action_id = "house"
			action_house = i
			action_text = "IKABIT ANG INTERNET"


func _refresh_action_ui() -> void:
	if action_btn == null:
		return
	var show_btn := mode == "work" and not finished and action_id != "" and task == "" and climb != "up" and climb != "down"
	action_btn.visible = show_btn
	if mode != "work":
		action_prompt.text = ""
		return
	if climb == "up":
		action_prompt.text = "Umaakyat sa poste..."
	elif climb == "down":
		action_prompt.text = "Bumababa sa poste..."
	elif task == "fiber":
		action_prompt.text = "Ini-install ang fiber cable... %d%%" % int(100.0 * clampf(task_t / INSTALL_FIBER_TIME, 0.0, 1.0))
	elif task == "house":
		action_prompt.text = "Kinakabit ang fiber internet... %d%%" % int(100.0 * clampf(task_t / INSTALL_HOUSE_TIME, 0.0, 1.0))
	elif show_btn:
		action_btn.text = action_text
		var extra := ""
		if action_id == "house":
			var h: Dictionary = houses[action_house]
			var hpi: int = int(h["pole"])
			if not poles[hpi]["installed"]:
				extra = "  (kailangan muna ng fiber sa Poste %d)" % (hpi + 1)
		elif action_id == "mount_ladder":
			extra = " sa Poste %d" % (action_pole + 1)
		elif action_id == "climb_up":
			extra = " %d" % (action_pole + 1)
		action_prompt.text = "Pindutin ang %s (o E)%s" % [action_text, extra]
	else:
		action_prompt.text = ""

func _on_action_pressed() -> void:
	if mode != "work" or finished or task != "" or climb == "up" or climb == "down":
		return
	match action_id:
		"ladder_from_car":
			ladder_state = "player"
			vehicle.set_roof_ladder_visible(false)
			carry_ladder.visible = true
			_toast("Nakuha ang ladder! Dalhin sa poste at ikasa.", 2.2)
		"ladder_from_pole":
			var pi := action_pole
			ladder_mounted = -1
			ladder_state = "player"
			(poles[pi]["ladder"] as Node3D).visible = false
			carry_ladder.visible = true
			_toast("Nakuha ulit ang ladder.", 1.8)
		"mount_ladder":
			var pi := action_pole
			ladder_mounted = pi
			ladder_state = "pole"
			carry_ladder.visible = false
			(poles[pi]["ladder"] as Node3D).visible = true
			_toast("Nakasa na ang ladder sa Poste %d! Umakyat ka na." % (pi + 1), 2.2)
		"climb_up":
			climb = "up"
			climb_t = 0.0
			climb_pole = action_pole
			player.wish_dir = Vector3.ZERO
			player.velocity = Vector3.ZERO
			player.set_physics_process(false)
		"fiber":
			task = "fiber"
			task_t = 0.0
			task_pole = climb_pole
			task_house = -1
			player.wish_dir = Vector3.ZERO
		"down":
			climb = "down"
			climb_t = 0.0
			player.position = _ladder_point(climb_pole, 1.0)
			player.wish_dir = Vector3.ZERO
			player.velocity = Vector3.ZERO
			player.set_physics_process(false)
		"house":
			var hi := action_house
			var h: Dictionary = houses[hi]
			var hpi: int = int(h["pole"])
			if not poles[hpi]["installed"]:
				_toast("Wala pang fiber sa Poste %d! Umakyat muna at magkabit ng fiber." % (hpi + 1), 2.6)
				return
			task = "house"
			task_t = 0.0
			task_pole = -1
			task_house = hi
			player.wish_dir = Vector3.ZERO
	action_id = ""
	_update_action()
	_refresh_action_ui()


func _update_guide_arrow() -> void:
	if mode != "work" or finished:
		touch.arrow_visible = false
		return
	hint_label.text = _guide_hint()
	var target = _guide_target()
	if target == null:
		touch.arrow_visible = false
		touch.queue_redraw()
		return
	var tv: Vector3 = target
	var vec := Vector2(tv.x - player.position.x, tv.z - player.position.z)
	if vec.length() < 1.3:
		touch.arrow_visible = false
	else:
		touch.arrow_visible = true
		var bearing := atan2(-vec.x, -vec.y)
		touch.arrow_angle = -(bearing - yaw)
	touch.queue_redraw()


func _guide_target():
	if climb == "up" or climb == "top" or climb == "down":
		return poles[climb_pole]["pos"]
	if ladder_mounted == -1 and ladder_state == "roof":
		return vehicle.position
	if ladder_mounted == -1:
		var best = null
		var bd := INF
		for i in poles.size():
			if poles[i]["installed"]:
				continue
			var b := _pole_base(i)
			var d := Vector2(b.x - player.position.x, b.z - player.position.z).length()
			if d < bd:
				bd = d
				best = b
		return best
	var pi: int = ladder_mounted
	if not poles[pi]["installed"]:
		return _pole_base(pi)
	var base := _pole_base(pi)
	var db := Vector2(base.x - player.position.x, base.z - player.position.z).length()
	var own: Dictionary = houses[pi]
	if not own["installed"] and db > 4.6:
		return own["door"]
	if db <= 4.6:
		return base
	var bh = null
	var bd2 := INF
	for i in houses.size():
		var h: Dictionary = houses[i]
		if h["installed"] or not poles[h["pole"]]["installed"]:
			continue
		var dp: Vector3 = h["door"]
		var d := Vector2(dp.x - player.position.x, dp.z - player.position.z).length()
		if d < bd2:
			bd2 = d
			bh = dp
	if bh != null:
		return bh
	return base


func _guide_hint() -> String:
	if climb == "top":
		if poles[climb_pole]["installed"]:
			return "Bumaba na sa poste."
		return "Ikabit ang fiber cable sa terminal box sa tuktok ng poste."
	if climb == "up" or climb == "down":
		return "Maghintay lang..."
	if ladder_state == "roof" and ladder_mounted == -1:
		return "Lumapit sa multicab at kunin ang ladder sa bubong nito."
	if ladder_mounted == -1:
		return "Ikasa ang ladder sa isang poste na wala pang fiber."
	var pi: int = ladder_mounted
	if not poles[pi]["installed"]:
		return "Umakyat sa Poste %d at ikabit ang fiber cable." % (pi + 1)
	if houses[pi]["installed"]:
		if houses_done >= houses.size():
			return "Kumpleto na ang lahat!"
		return "Kunin ang ladder sa Poste %d at dalhin sa susunod na poste." % (pi + 1)
	if poles_done >= poles.size():
		return "Ikabit ang internet sa Bahay %d." % (pi + 1)
	return "Bumaba, kunin ang ladder, o ikabit ang internet sa Bahay %d." % (pi + 1)


func _finish() -> void:
	if finished:
		return
	finished = true
	mode = "done"
	boosting = false
	player.wish_dir = Vector3.ZERO
	action_btn.visible = false
	action_prompt.text = ""
	touch.arrow_visible = false
	touch.queue_redraw()
	touch.visible = false
	hint_label.text = "Kumpleto na ang lahat ng fiber install!"
	if toast_tween != null:
		toast_tween.kill()
	toast.text = ""
	var secs := int(round(mission_time))
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.58)
	hud.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	hud.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var title := _lbl("MISSION COMPLETE!", 56, Color(1, 0.85, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var msg := _lbl("Nakabitan ni Gabriel ng fiber internet ang 4 na bahay!\n5 km ang binyahe mula sa Fiber Ops Barracks.\nKabuuang oras: %d:%02d" % [secs / 60, secs % 60], 26)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(msg)
	var rb := _big_button("Mag-drive Muli", Color(1.0, 0.82, 0.32), Color(0.1, 0.08, 0.03))
	rb.add_theme_font_size_override("font_size", 28)
	rb.custom_minimum_size = Vector2(420, 72)
	rb.pressed.connect(func(): restart_requested.emit())
	box.add_child(rb)
	var mb := _big_button("Menu", Color(0.26, 0.36, 0.52), Color(0.95, 0.97, 1.0))
	mb.add_theme_font_size_override("font_size", 26)
	mb.custom_minimum_size = Vector2(420, 62)
	mb.pressed.connect(func(): exit_requested.emit())
	box.add_child(mb)

