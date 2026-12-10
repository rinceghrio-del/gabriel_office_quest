extends Node3D
# Ang buong gusali (2 palapag), si Gabriel, mga gamit, at HUD.
#
# GROUND FLOOR : Lobby, Conference Room, Opisina, Warehouse, Hagdan, CR
# 2ND FLOOR    : Pasilyo, 4 na Kwarto ng stay-in, CR

signal completed(level_index: int)
signal exit_requested
signal next_requested(level_index: int)

const TouchScript := preload("res://scripts/touch_controls.gd")
const PlayerScript := preload("res://scripts/player.gd")
const NpcScript := preload("res://scripts/npc.gd")
const Dialogue := preload("res://scripts/dialogue_data.gd")

const PICKUP_DIST := 1.2
const TALK_DIST := 2.9
const FLOOR_H := 3.4
const WALL_H := 3.0
const TH := 0.3
const DOOR_W := 2.4
const WALL_COLOR := Color(0.93, 0.94, 0.96)
const WOOD := Color(0.55, 0.38, 0.22)
const SPAWN := Vector3(-4.0, 0.1, 12.0)

var level_index: int = 0
var total_levels: int = 1
var data: Dictionary = {}

var rooms := {}
var root_f: Array = []
var obstacles: Array = [[], []]
var items: Array = []
var collected: int = 0
var finished := false
var t := 0.0
var yaw := 0.0
var pitch := -0.55
var cam_dist := 6.5
var rng := RandomNumberGenerator.new()

var player
var touch
var cam: Camera3D
var cam_pivot: Node3D
var pitch_node: Node3D
var hud: CanvasLayer
var progress_label: Label
var room_label: Label
var hint_label: Label
var toast: Label
var toast_tween: Tween
var item_labels := {}
var mat_cache := {}
var mesh_cache := {}

var npcs: Array = []
var npcs_by_floor: Array = [[], []]
var near_npc = null
var talk_btn: Button
var talk_prompt: Label
var dialogue_panel: PanelContainer
var dialogue_name: Label
var dialogue_text: Label
var dialogue_hint: Label
var dialogue_next: Button
var dialogue_lines: Array = []
var dialogue_idx := 0
var dialogue_open := false
var active_npc = null
var talked_rooms := {}
var rooms_done := {}
var room_cast_size := {}


func setup(idx: int, d: Dictionary, total: int) -> void:
	level_index = idx
	data = d
	total_levels = total


func _ready() -> void:
	rng.randomize()
	_define_rooms()
	_build_environment()
	root_f = [Node3D.new(), Node3D.new()]
	for r in root_f:
		add_child(r)
	_build_shell()
	_build_ground_rooms()
	_build_upper_rooms()
	_build_ramp()
	_build_room_labels()
	_spawn_player()
	_spawn_npcs()
	_spawn_items()
	_build_hud()
	_toast("Hanapin ang %d gamit!" % items.size(), 2.5)


# ------------------------------------------------------------------ helpers
func _mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	mat_cache[key] = m
	return m


func _box_mesh(size: Vector3) -> BoxMesh:
	var key := str(size)
	if mesh_cache.has(key):
		return mesh_cache[key]
	var bm := BoxMesh.new()
	bm.size = size
	mesh_cache[key] = bm
	return bm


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


func _cyl(parent: Node, pos: Vector3, radius: float, height: float, c: Color, solid: bool = false, rot_x: float = 0.0) -> Node3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = _mat(c)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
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
	mi.rotation_degrees.x = rot_x
	parent.add_child(mi)
	return mi


func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _text3d(parent: Node, text: String, pos: Vector3, px: float, color: Color = Color(1, 1, 1), billboard: bool = true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = px
	l.outline_size = 12
	l.modulate = color
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	parent.add_child(l)
	return l


func _add_obstacle(f: int, cx: float, cz: float, w: float, d: float) -> void:
	obstacles[f].append(Rect2(Vector2(cx - w * 0.5, cz - d * 0.5), Vector2(w, d)))


func _blocked(p: Vector2, f: int) -> bool:
	for r in obstacles[f]:
		var rr: Rect2 = r
		if rr.grow(1.2).has_point(p):
			return true
	return false


# ------------------------------------------------------------------ rooms
func _room(id: String, rname: String, f: int, x: float, z: float, w: float, d: float, c: Color) -> void:
	rooms[id] = {"name": rname, "f": f, "r": Rect2(x, z, w, d), "c": c}


func _define_rooms() -> void:
	# Ground floor
	_room("lobby", "Reception / Lobby", 0, -24, 2, 32, 12, Color(0.76, 0.72, 0.64))
	_room("conference", "Conference Room", 0, -24, -14, 16, 16, Color(0.5, 0.4, 0.32))
	_room("office", "Opisina", 0, -8, -14, 16, 16, Color(0.6, 0.64, 0.7))
	_room("warehouse", "Warehouse", 0, 8, -14, 16, 16, Color(0.5, 0.5, 0.47))
	_room("stairs", "Hagdan", 0, 8, 2, 8, 12, Color(0.7, 0.66, 0.6))
	_room("cr1", "CR (Ground Floor)", 0, 16, 2, 8, 12, Color(0.8, 0.9, 0.93))
	# 2nd floor
	_room("hall_up", "Pasilyo (2F)", 1, -24, 2, 48, 4, Color(0.72, 0.68, 0.6))
	_room("bed1", "Kwarto 1", 1, -24, -14, 16, 16, Color(0.55, 0.62, 0.78))
	_room("bed2", "Kwarto 2", 1, -8, -14, 16, 16, Color(0.78, 0.6, 0.6))
	_room("bed3", "Kwarto 3", 1, 8, -14, 16, 16, Color(0.6, 0.76, 0.6))
	_room("cr2", "CR (2nd Floor)", 1, -24, 6, 12, 8, Color(0.8, 0.9, 0.93))


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.87, 0.93)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 0.85
	add_child(sun)


# ------------------------------------------------------------------ walls
func _segments(a: float, b: float, gaps: Array) -> Array:
	var g := gaps.duplicate()
	g.sort()
	var out: Array = []
	var cur := a
	for c in g:
		var cc: float = c
		out.append(Vector2(cur, cc - DOOR_W * 0.5))
		cur = cc + DOOR_W * 0.5
	out.append(Vector2(cur, b))
	return out


func _wall_x(f: int, z: float, x0: float, x1: float, gaps: Array = [], h: float = WALL_H, c: Color = WALL_COLOR) -> void:
	var y0 := FLOOR_H * f
	for s in _segments(x0, x1, gaps):
		var seg: Vector2 = s
		if seg.y - seg.x < 0.05:
			continue
		_box(root_f[f], Vector3((seg.x + seg.y) * 0.5, y0 + h * 0.5, z), Vector3(seg.y - seg.x, h, TH), c, true)
	for g in gaps:
		var gg: float = g
		_box(root_f[f], Vector3(gg, y0 + h - 0.3, z), Vector3(DOOR_W, 0.6, TH), c)


func _wall_z(f: int, x: float, z0: float, z1: float, gaps: Array = [], h: float = WALL_H, c: Color = WALL_COLOR) -> void:
	var y0 := FLOOR_H * f
	for s in _segments(z0, z1, gaps):
		var seg: Vector2 = s
		if seg.y - seg.x < 0.05:
			continue
		_box(root_f[f], Vector3(x, y0 + h * 0.5, (seg.x + seg.y) * 0.5), Vector3(TH, h, seg.y - seg.x), c, true)
	for g in gaps:
		var gg: float = g
		_box(root_f[f], Vector3(x, y0 + h - 0.3, gg), Vector3(TH, 0.6, DOOR_W), c)


func _build_shell() -> void:
	# damo sa labas
	_box(self, Vector3(0, -0.45, 0), Vector3(300, 0.2, 300), Color(0.32, 0.52, 0.3))
	# sahig ng ground floor
	_box(root_f[0], Vector3(0, -0.1, 0), Vector3(48.6, 0.2, 28.6), Color(0.7, 0.7, 0.7), true)
	# sahig ng 2nd floor
	var uy := FLOOR_H - 0.1
	var ucol := Color(0.68, 0.68, 0.7)
	_box(root_f[1], Vector3(0, uy, 4), Vector3(48.6, 0.2, 4.0), ucol, true)
	_box(root_f[1], Vector3(0, uy, -6), Vector3(48.6, 0.2, 16.0), ucol, true)
	_box(root_f[1], Vector3(-18, uy, 10), Vector3(12.0, 0.2, 8.0), ucol, true)
	# kulay ng sahig ng bawat kwarto
	for id in rooms:
		var rm: Dictionary = rooms[id]
		var rect: Rect2 = rm["r"]
		var f: int = rm["f"]
		var cen := rect.get_center()
		_box(root_f[f], Vector3(cen.x, FLOOR_H * f + 0.011, cen.y), Vector3(rect.size.x, 0.02, rect.size.y), rm["c"])

	# --- ground floor walls
	_wall_x(0, -14, -24, 24)
	_wall_x(0, 14, -24, 24)
	_wall_z(0, -24, -14, 14)
	_wall_z(0, 24, -14, 14)
	_wall_x(0, 2, -24, 24, [-16.0, 0.0, 12.0])
	_wall_z(0, -8, -14, 2, [-6.0])
	_wall_z(0, 8, -14, 14, [-6.0, 4.0])
	_wall_z(0, 16, 2, 14, [4.0])

	# --- 2nd floor walls
	_wall_x(1, -14, -24, 24)
	_wall_z(1, -24, -14, 14)
	_wall_z(1, 24, -14, 6)
	_wall_x(1, 2, -24, 24, [-16.0, 0.0, 16.0])
	_wall_z(1, -8, -14, 2)
	_wall_z(1, 8, -14, 2)
	_wall_x(1, 14, -24, -12)
	_wall_z(1, -12, 6, 14)
	_wall_x(1, 6, -24, -12, [-18.0])
	# barandilya sa gilid ng pasilyo (bukas sa hagdan)
	_wall_x(1, 6, -12, 9.5, [], 1.0, WOOD)
	_wall_x(1, 6, 12.5, 24, [], 1.0, WOOD)


func _build_ramp() -> void:
	var run := 7.0
	var rise := FLOOR_H
	var ang := atan2(rise, run)
	var length := sqrt(run * run + rise * rise)
	var thick := 0.3
	var body := StaticBody3D.new()
	var n := Vector3(0, cos(ang), sin(ang))
	body.position = Vector3(11.0, rise * 0.5, 9.5) - n * (thick * 0.5)
	body.rotation.x = ang
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.0, thick, length)
	mi.mesh = bm
	mi.material_override = _mat(Color(0.62, 0.45, 0.28))
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.0, thick, length)
	cs.shape = sh
	body.add_child(cs)
	for i in 14:
		var zl := -length * 0.5 + (i + 0.5) * (length / 14.0)
		_box(body, Vector3(0, thick * 0.5 + 0.012, zl), Vector3(3.0, 0.02, 0.08), Color(0.3, 0.2, 0.12))
	add_child(body)
	# gilid ng hagdan
	_add_obstacle(0, 11.0, 9.5, 3.0, 7.0)


# ------------------------------------------------------------------ furniture
func _plant(f: int, x: float, z: float) -> void:
	var y0 := FLOOR_H * f
	_cyl(root_f[f], Vector3(x, y0 + 0.3, z), 0.35, 0.6, Color(0.5, 0.3, 0.2), true)
	var leaf := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 1.1
	sm.radial_segments = 12
	sm.rings = 6
	leaf.mesh = sm
	leaf.material_override = _mat(Color(0.2, 0.55, 0.25))
	leaf.position = Vector3(x, y0 + 1.1, z)
	root_f[f].add_child(leaf)
	_add_obstacle(f, x, z, 1.0, 1.0)


func _add_desk(x: float, z: float) -> void:
	var p: Node = root_f[0]
	_box(p, Vector3(x, 0.4, z), Vector3(3.0, 0.8, 1.4), WOOD, true)
	_box(p, Vector3(x, 0.825, z), Vector3(3.0, 0.05, 1.4), Color(0.8, 0.65, 0.45))
	_box(p, Vector3(x, 1.0, z - 0.3), Vector3(0.12, 0.3, 0.12), Color(0.15, 0.15, 0.15))
	_box(p, Vector3(x, 1.3, z - 0.3), Vector3(0.95, 0.55, 0.06), Color(0.08, 0.1, 0.14))
	_box(p, Vector3(x, 0.87, z + 0.25), Vector3(0.6, 0.03, 0.2), Color(0.2, 0.2, 0.22))
	_box(p, Vector3(x, 0.5, z + 1.3), Vector3(0.6, 0.1, 0.6), Color(0.15, 0.2, 0.3))
	_box(p, Vector3(x, 0.95, z + 1.62), Vector3(0.6, 0.7, 0.1), Color(0.15, 0.2, 0.3))
	_add_obstacle(0, x, z + 0.8, 3.0, 2.6)


func _shelf(x: float, z: float) -> void:
	var p: Node = root_f[0]
	_box(p, Vector3(x, 1.2, z), Vector3(6.0, 2.4, 0.9), Color(0.25, 0.35, 0.55), true)
	for k in 3:
		_box(p, Vector3(x, 0.6 + k * 0.7, z), Vector3(6.05, 0.08, 0.95), Color(0.8, 0.8, 0.82))
	for k in 3:
		var cx := x - 2.0 + k * 2.0
		_box(p, Vector3(cx, 0.9, z), Vector3(0.9, 0.5, 0.65), Color(0.7, 0.55, 0.35))
	_add_obstacle(0, x, z, 6.0, 0.9)


func _stall(f: int, cx: float, cz: float, wall_sign: float) -> void:
	var y0 := FLOOR_H * f
	var par: Node = root_f[f]
	var pc := Color(0.55, 0.65, 0.75)
	_box(par, Vector3(cx, y0 + 0.95, cz - 1.2), Vector3(2.2, 1.9, 0.08), pc, true)
	_box(par, Vector3(cx, y0 + 0.95, cz + 1.2), Vector3(2.2, 1.9, 0.08), pc, true)
	_box(par, Vector3(cx - wall_sign * 1.1, y0 + 0.95, cz - 0.8), Vector3(0.08, 1.9, 0.8), pc, true)
	_box(par, Vector3(cx + wall_sign * 0.7, y0 + 0.2, cz), Vector3(0.6, 0.4, 0.45), Color.WHITE)
	_box(par, Vector3(cx + wall_sign * 0.95, y0 + 0.55, cz), Vector3(0.2, 0.7, 0.45), Color.WHITE)
	_add_obstacle(f, cx, cz, 2.2, 2.4)


func _sink(f: int, x: float, z: float, wall_sign: float) -> void:
	var y0 := FLOOR_H * f
	var par: Node = root_f[f]
	_box(par, Vector3(x, y0 + 0.45, z), Vector3(1.5, 0.9, 0.55), Color(0.92, 0.92, 0.95), true)
	_box(par, Vector3(x, y0 + 0.92, z), Vector3(0.7, 0.04, 0.4), Color(0.25, 0.3, 0.35))
	_box(par, Vector3(x, y0 + 1.9, z + wall_sign * 0.3), Vector3(1.3, 1.0, 0.05), Color(0.7, 0.88, 1.0))
	_add_obstacle(f, x, z, 1.5, 0.6)


func _bed(x: float, z: float, blanket: Color) -> void:
	var p: Node = root_f[1]
	var y0 := FLOOR_H
	_box(p, Vector3(x, y0 + 0.3, z), Vector3(2.0, 0.6, 1.1), Color(0.45, 0.3, 0.2), true)
	_box(p, Vector3(x, y0 + 0.65, z), Vector3(1.95, 0.15, 1.05), blanket)
	_box(p, Vector3(x - 0.75, y0 + 0.78, z), Vector3(0.4, 0.12, 0.7), Color.WHITE)
	_add_obstacle(1, x, z, 2.0, 1.1)


func _build_ground_rooms() -> void:
	var p: Node = root_f[0]
	# ---------- LOBBY
	_box(p, Vector3(-4, 0.55, 6.5), Vector3(5, 1.1, 1.2), Color(0.35, 0.25, 0.18), true)
	_box(p, Vector3(-4, 1.13, 6.5), Vector3(5.1, 0.06, 1.3), Color(0.85, 0.85, 0.88))
	_box(p, Vector3(-3, 1.45, 6.4), Vector3(0.7, 0.45, 0.06), Color(0.08, 0.1, 0.14))
	_add_obstacle(0, -4, 6.5, 5, 1.2)
	_text3d(p, "RECEPTION", Vector3(-4, 2.2, 6.5), 0.008, Color(1, 0.85, 0.3))
	_box(p, Vector3(-22.0, 0.4, 9), Vector3(1.2, 0.8, 4), Color(0.2, 0.3, 0.5), true)
	_box(p, Vector3(-22.6, 0.85, 9), Vector3(0.3, 0.7, 4), Color(0.2, 0.3, 0.5))
	_add_obstacle(0, -22, 9, 1.4, 4)
	_box(p, Vector3(-19.5, 0.25, 9), Vector3(1.0, 0.5, 1.8), Color(0.5, 0.35, 0.2), true)
	_add_obstacle(0, -19.5, 9, 1.0, 1.8)
	_plant(0, -23, 3)
	_plant(0, 7, 3)
	_plant(0, -23, 13)
	_plant(0, 7, 13)
	# ---------- CONFERENCE ROOM
	_box(p, Vector3(-16, 0.75, -6), Vector3(8, 0.15, 2.6), Color(0.35, 0.25, 0.18), true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(p, Vector3(-16 + sx * 3.6, 0.37, -6 + sz * 1.0), Vector3(0.15, 0.74, 0.15), Color(0.2, 0.2, 0.2))
	_add_obstacle(0, -16, -6, 9.5, 5.2)
	for i in 5:
		var cx := -19.0 + i * 1.5
		_box(p, Vector3(cx, 0.5, -6 - 1.9), Vector3(0.6, 0.1, 0.6), Color(0.15, 0.2, 0.3))
		_box(p, Vector3(cx, 0.9, -6 - 2.2), Vector3(0.6, 0.7, 0.1), Color(0.15, 0.2, 0.3))
		_box(p, Vector3(cx, 0.5, -6 + 1.9), Vector3(0.6, 0.1, 0.6), Color(0.15, 0.2, 0.3))
		_box(p, Vector3(cx, 0.9, -6 + 2.2), Vector3(0.6, 0.7, 0.1), Color(0.15, 0.2, 0.3))
	_box(p, Vector3(-16, 1.9, -13.75), Vector3(7, 2.0, 0.08), Color(0.97, 0.97, 0.97))
	_box(p, Vector3(-16, 1.9, -13.7), Vector3(7.2, 2.2, 0.04), Color(0.3, 0.3, 0.35))
	_plant(0, -23, -13)
	_plant(0, -9, -13)
	# ---------- OPISINA
	for dx in [-3.5, 3.5]:
		for dz in [-10.0, -4.0]:
			_add_desk(dx, dz)
	for i in 4:
		var cx := -6.5 + i * 4.3
		_box(p, Vector3(cx, 1.0, -13.4), Vector3(1.8, 2.0, 0.9), Color(0.45, 0.5, 0.58), true)
		_add_obstacle(0, cx, -13.4, 1.8, 0.9)
	_plant(0, 7, 1)
	# ---------- WAREHOUSE
	_shelf(13.5, -12.5)
	_shelf(20.5, -12.5)
	_shelf(13.5, -9.0)
	_shelf(20.5, -9.0)
	var placed := 0
	var tries := 0
	while placed < 9 and tries < 300:
		tries += 1
		var cp := Vector2(rng.randf_range(10.0, 22.5), rng.randf_range(-6.5, 0.2))
		if _blocked(cp, 0):
			continue
		var sz := rng.randf_range(0.8, 1.3)
		_box(p, Vector3(cp.x, sz * 0.5, cp.y), Vector3(sz, sz, sz), Color(0.7, 0.55, 0.35), true)
		_add_obstacle(0, cp.x, cp.y, sz, sz)
		placed += 1
	# ---------- CR (ground): stalls sa silangan, lababo sa hilaga
	for i in 3:
		_stall(0, 22.9, 7.6 + i * 2.4, 1.0)
	for sx in [18.5, 20.5, 22.5]:
		_sink(0, sx, 2.6, -1.0)
	_text3d(p, "CR", Vector3(16, 2.6, 4), 0.012, Color(0.5, 0.9, 1.0))


func _build_upper_rooms() -> void:
	var p: Node = root_f[1]
	var y0 := FLOOR_H
	# ---------- KWARTO NG MGA STAY-IN
	var blankets := {
		"bed1": Color(0.3, 0.45, 0.8), "bed2": Color(0.85, 0.35, 0.35),
		"bed3": Color(0.3, 0.7, 0.4)}
	for id in ["bed1", "bed2", "bed3"]:
		var rect: Rect2 = rooms[id]["r"]
		var rx := rect.position.x
		_bed(rx + 2.4, -12.4, blankets[id])
		_bed(rx + 5.4, -12.4, blankets[id])
		_box(p, Vector3(rx + 10.4, y0 + 1.1, -13.3), Vector3(1.8, 2.2, 0.7), Color(0.5, 0.38, 0.28), true)
		_add_obstacle(1, rx + 10.4, -13.3, 1.8, 0.7)
		_box(p, Vector3(rx + 8.0, y0 + 0.35, -13.2), Vector3(1.0, 0.7, 0.8), WOOD, true)
		_add_obstacle(1, rx + 8.0, -13.2, 1.0, 0.8)
		_box(p, Vector3(rx + 6.0, y0 + 0.03, -5.0), Vector3(4.0, 0.03, 3.0), Color(0.9, 0.9, 0.85))
		if id == "bed3":
			# higaan ni Elvis: manipis na kutson at unan
			_box(p, Vector3(rx + 6.0, y0 + 0.09, -5.0), Vector3(3.4, 0.14, 2.3), Color(0.86, 0.88, 0.95))
			_box(p, Vector3(rx + 7.8, y0 + 0.2, -5.0), Vector3(0.55, 0.18, 0.95), Color.WHITE)
			_box(p, Vector3(rx + 5.15, y0 + 0.16, -5.0), Vector3(0.7, 0.1, 2.1), Color(0.55, 0.7, 0.95))
		_box(p, Vector3(rx + 1.5, y0 + 0.4, -4.0), Vector3(1.0, 0.8, 1.0), WOOD, true)
		_add_obstacle(1, rx + 1.5, -4.0, 1.0, 1.0)
	# ---------- CR (2nd floor): stalls sa kanluran, lababo sa timog
	for i in 3:
		_stall(1, -22.9, 7.6 + i * 2.4, -1.0)
	for sx in [-18.0, -16.0, -14.0]:
		_sink(1, sx, 13.4, 1.0)
	_text3d(p, "CR", Vector3(-18, y0 + 2.6, 6), 0.012, Color(0.5, 0.9, 1.0))
	# pasilyo
	_plant(1, 22.5, 3.9)
	_plant(1, -22.5, 3.9)


func _build_room_labels() -> void:
	for id in rooms:
		var rm: Dictionary = rooms[id]
		if id == "stairs":
			continue
		var rect: Rect2 = rm["r"]
		var f: int = rm["f"]
		var cen := rect.get_center()
		var z := rect.position.y + 1.4
		if id == "hall_up":
			z = 4.0
		var l := _text3d(root_f[f], rm["name"], Vector3(cen.x, FLOOR_H * f + 2.7, z), 0.008, Color(1, 1, 1))
		l.visibility_range_end = 18.0


# ------------------------------------------------------------------ player
func _spawn_player() -> void:
	player = PlayerScript.new()
	player.position = SPAWN
	add_child(player)

	cam_pivot = Node3D.new()
	cam_pivot.position = player.position + Vector3(0, 1.3, 0)
	add_child(cam_pivot)
	pitch_node = Node3D.new()
	cam_pivot.add_child(pitch_node)
	cam = Camera3D.new()
	cam.position = Vector3(0, 0, cam_dist)
	cam.fov = 70.0
	cam.current = true
	pitch_node.add_child(cam)


# ------------------------------------------------------------------ mga tao
func _spawn_npcs() -> void:
	for id in rooms:
		talked_rooms[id] = {}

	# Sa Opisina lang ang 5 staff
	var office_rect: Rect2 = rooms["office"]["r"]
	var office_center := Vector3(office_rect.get_center().x, 0.0, office_rect.get_center().y)
	var office_cast: Array = Dialogue.get_office_cast()
	var office_spots := _find_npc_spots(office_rect, 0, office_cast.size())
	for i in office_cast.size():
		if i >= office_spots.size():
			break
		_make_npc(office_cast[i], "office", office_spots[i], office_center)

	# 2nd floor: 3 kwarto lang
	var upstairs: Dictionary = Dialogue.get_upstairs_cast()
	for rid in upstairs:
		var cast: Array = upstairs[rid]
		var rm: Dictionary = rooms[rid]
		var f: int = int(rm["f"])
		var rect: Rect2 = rm["r"]
		var mid := rect.get_center()
		var center := Vector3(mid.x, FLOOR_H * f, mid.y)
		if rid == "bed2":
			# gitnang kwarto: inuman barkada
			_build_drink_table(rid, center)
			var offs := [
				Vector3(2.1, 0, 0), Vector3(0, 0, 2.1),
				Vector3(-2.1, 0, 0), Vector3(0, 0, -2.1)]
			for i in cast.size():
				var pos: Vector3 = center + offs[i % offs.size()]
				_make_npc(cast[i], rid, pos, center)
		elif rid == "bed3":
			# si Elvis, nakahiga sa rug
			var pos := Vector3(rect.position.x + 6.0, FLOOR_H * f, rect.position.y + 9.0)
			_make_npc(cast[0], rid, pos, pos + Vector3(0, 0, -4))
		elif rid == "bed1":
			# si Alas, nasa gitna habang hinihimas ang manok
			var pos := Vector3(rect.position.x + 8.0, FLOOR_H * f, rect.position.y + 9.0)
			_make_npc(cast[0], rid, pos, center)
		else:
			var spots := _find_npc_spots(rect, f, cast.size())
			for i in cast.size():
				if i >= spots.size():
					break
				_make_npc(cast[i], rid, spots[i], center)


func _make_npc(def: Dictionary, rid: String, pos: Vector3, look_point: Vector3) -> void:
	var f: int = int(rooms[rid]["f"])
	var npc = NpcScript.new()
	npc.setup(def, rid, f, player, pos, look_point)
	root_f[f].add_child(npc)
	npcs.append(npc)
	npcs_by_floor[f].append(npc)
	room_cast_size[rid] = int(room_cast_size.get(rid, 0)) + 1
	if String(def.get("pose", "stand")) == "lie":
		_add_obstacle(f, pos.x + 0.9, pos.z, 2.2, 1.1)
	else:
		_add_obstacle(f, pos.x, pos.z, 0.9, 0.9)


func _build_drink_table(rid: String, center: Vector3) -> void:
	var f: int = int(rooms[rid]["f"])
	var p: Node = root_f[f]
	_cyl(p, center + Vector3(0, 0.45, 0), 0.72, 0.9, Color(0.42, 0.28, 0.16), true)
	_cyl(p, center + Vector3(0, 0.92, 0), 0.8, 0.08, Color(0.58, 0.4, 0.24))
	var bottle_colors := [Color(0.2, 0.5, 0.25), Color(0.62, 0.42, 0.16), Color(0.9, 0.9, 0.85)]
	for i in 3:
		_cyl(p, center + Vector3(-0.38 + i * 0.38, 1.15, -0.18), 0.06, 0.4, bottle_colors[i])
	for i in 4:
		var ang := TAU * float(i) / 4.0
		_cyl(p, center + Vector3(cos(ang) * 0.62, 1.0, sin(ang) * 0.62), 0.05, 0.14, Color(0.9, 0.75, 0.35))
	_cyl(p, center + Vector3(0.12, 1.005, 0.32), 0.3, 0.05, Color(0.92, 0.92, 0.95))
	_add_obstacle(f, center.x, center.z, 1.8, 1.8)


func _find_npc_spots(rect: Rect2, f: int, count: int) -> Array:
	var candidates: Array = []
	var inset := 1.5
	var step := 0.75
	var z := rect.position.y + inset
	while z <= rect.end.y - inset + 0.01:
		var x := rect.position.x + inset
		while x <= rect.end.x - inset + 0.01:
			var p := Vector2(x, z)
			var ok := not _blocked(p, f)
			if ok and f == 0 and p.distance_to(Vector2(SPAWN.x, SPAWN.z)) < 3.5:
				ok = false
			if ok:
				candidates.append(Vector3(x, FLOOR_H * f, z))
			x += step
		z += step

	if candidates.is_empty():
		var c := rect.get_center()
		return [Vector3(c.x, FLOOR_H * f, c.y)]

	var spots: Array = [candidates[rng.randi() % candidates.size()]]
	while spots.size() < count:
		var best = null
		var best_d := -1.0
		for cand in candidates:
			var closest := INF
			for s in spots:
				closest = minf(closest, (cand as Vector3).distance_to(s))
			if closest > best_d:
				best_d = closest
				best = cand
		if best == null:
			break
		spots.append(best)
		candidates.erase(best)
	return spots


# ------------------------------------------------------------------ items
func _spawn_items() -> void:
	var placed: Array = []
	var all_ids: Array = []
	for id in rooms:
		if id != "stairs" and id != "hall_up":
			all_ids.append(id)
	for def in data["items"]:
		var ids: Array = def.get("rooms", all_ids)
		var pos := Vector3(SPAWN.x, 0.0, SPAWN.z - 3.0)
		for attempt in 800:
			var rid: String = ids[rng.randi() % ids.size()]
			var rm: Dictionary = rooms[rid]
			var rect: Rect2 = rm["r"]
			var f: int = rm["f"]
			var p := Vector2(
				rng.randf_range(rect.position.x + 1.6, rect.end.x - 1.6),
				rng.randf_range(rect.position.y + 1.6, rect.end.y - 1.6))
			if _blocked(p, f):
				continue
			var cand := Vector3(p.x, FLOOR_H * f, p.y)
			if f == 0 and p.distance_to(Vector2(SPAWN.x, SPAWN.z)) < 4.0:
				continue
			var ok := true
			for q in placed:
				var qq: Vector3 = q
				if cand.distance_to(qq) < 3.5:
					ok = false
					break
			if not ok:
				continue
			pos = cand
			break
		placed.append(pos)
		_make_item(def, pos)


func _make_item(def: Dictionary, pos: Vector3) -> void:
	var f := 1 if pos.y > 1.0 else 0
	var root := Node3D.new()
	root.position = pos
	root_f[f].add_child(root)
	var vis := Node3D.new()
	vis.position.y = 0.9
	root.add_child(vis)
	_build_item_visual(vis, def)

	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.65
	rm.bottom_radius = 0.65
	rm.height = 0.03
	ring.mesh = rm
	ring.material_override = _glow_mat(Color(1.0, 0.9, 0.2, 0.45))
	ring.position.y = 0.05
	root.add_child(ring)

	if data.get("beacon", false):
		var beam := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.1
		bm.bottom_radius = 0.1
		bm.height = 9.0
		beam.mesh = bm
		beam.material_override = _glow_mat(Color(1.0, 0.9, 0.2, 0.3))
		beam.position.y = 4.5
		root.add_child(beam)

	var tag := _text3d(root, def["name"], Vector3(0, 1.7, 0), 0.005, Color(1.0, 0.95, 0.5))
	tag.no_depth_test = true
	tag.visibility_range_end = 20.0

	items.append({"root": root, "vis": vis, "name": def["name"], "got": false, "floor": f})


func _build_item_visual(n: Node3D, def: Dictionary) -> void:
	var style: String = def.get("style", "box")
	var col: Color = def.get("color", Color(0.8, 0.3, 0.3))
	match style:
		"modem":
			_box(n, Vector3.ZERO, Vector3(0.6, 0.16, 0.4), Color(0.95, 0.95, 0.95))
			_box(n, Vector3(-0.22, 0.22, -0.12), Vector3(0.04, 0.32, 0.04), Color(0.1, 0.1, 0.1))
			_box(n, Vector3(0.22, 0.22, -0.12), Vector3(0.04, 0.32, 0.04), Color(0.1, 0.1, 0.1))
			for i in 4:
				_box(n, Vector3(-0.18 + i * 0.12, 0.0, 0.2), Vector3(0.06, 0.05, 0.02), Color(0.2, 1.0, 0.3))
		"adaptor":
			_box(n, Vector3.ZERO, Vector3(0.34, 0.34, 0.2), Color(0.12, 0.12, 0.14))
			_box(n, Vector3(-0.07, 0.0, -0.15), Vector3(0.04, 0.12, 0.1), Color(0.8, 0.8, 0.8))
			_box(n, Vector3(0.07, 0.0, -0.15), Vector3(0.04, 0.12, 0.1), Color(0.8, 0.8, 0.8))
			_cyl(n, Vector3(0, 0.0, 0.3), 0.025, 0.45, Color(0.05, 0.05, 0.05), false, 90.0)
		"connector":
			_box(n, Vector3.ZERO, Vector3(0.16, 0.16, 0.34), Color(0.1, 0.35, 0.9))
			_cyl(n, Vector3(0, 0.0, -0.24), 0.035, 0.18, Color(0.95, 0.95, 0.95), false, 90.0)
			_cyl(n, Vector3(0, 0.0, 0.3), 0.05, 0.3, Color(0.2, 0.7, 0.3), false, 90.0)
		"toolbox":
			_box(n, Vector3.ZERO, Vector3(0.75, 0.42, 0.36), Color(0.85, 0.15, 0.12))
			_box(n, Vector3(0, 0.3, 0), Vector3(0.4, 0.06, 0.06), Color(0.3, 0.3, 0.3))
			_box(n, Vector3(0, 0.08, -0.19), Vector3(0.14, 0.1, 0.03), Color(0.95, 0.8, 0.1))
		"cylinder":
			_cyl(n, Vector3.ZERO, 0.3, 0.35, col)
			_cyl(n, Vector3.ZERO, 0.12, 0.38, Color(0.15, 0.15, 0.15))
		_:
			_box(n, Vector3.ZERO, Vector3(0.5, 0.4, 0.4), col)


# ------------------------------------------------------------------ HUD
func _lbl(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	touch = TouchScript.new()
	hud.add_child(touch)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.5)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(16, 16)
	hud.add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	vb.add_child(_lbl("Level %d: %s" % [level_index + 1, data["name"]], 22, Color(1, 0.85, 0.3)))
	progress_label = _lbl("", 24)
	vb.add_child(progress_label)
	room_label = _lbl("", 20, Color(0.7, 0.85, 1.0))
	vb.add_child(room_label)
	for it in items:
		var l := _lbl("[ ]  " + it["name"], 20, Color(0.9, 0.95, 1.0))
		vb.add_child(l)
		item_labels[it["name"]] = l
	hint_label = _lbl("", 20, Color(0.7, 1.0, 0.7))
	vb.add_child(hint_label)
	_update_progress()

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

	toast = Label.new()
	toast.add_theme_font_size_override("font_size", 34)
	toast.add_theme_color_override("font_outline_color", Color.BLACK)
	toast.add_theme_constant_override("outline_size", 8)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.modulate.a = 0.0
	hud.add_child(toast)
	toast.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	toast.offset_top = -190.0
	toast.offset_bottom = -130.0

	_build_talk_ui()


func _build_talk_ui() -> void:
	talk_prompt = Label.new()
	talk_prompt.add_theme_font_size_override("font_size", 21)
	talk_prompt.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	talk_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	talk_prompt.add_theme_constant_override("outline_size", 6)
	talk_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	talk_prompt.text = ""
	hud.add_child(talk_prompt)
	talk_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	talk_prompt.offset_top = -86.0
	talk_prompt.offset_bottom = -48.0

	talk_btn = Button.new()
	talk_btn.text = "KAUSAPIN"
	talk_btn.add_theme_font_size_override("font_size", 20)
	talk_btn.add_theme_color_override("font_color", Color(0.1, 0.08, 0.03))
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(1.0, 0.82, 0.32)
	tsb.set_corner_radius_all(14)
	tsb.set_content_margin_all(8)
	talk_btn.add_theme_stylebox_override("normal", tsb)
	var tsb_h := tsb.duplicate()
	tsb_h.bg_color = Color(1.0, 0.9, 0.55)
	talk_btn.add_theme_stylebox_override("hover", tsb_h)
	talk_btn.add_theme_stylebox_override("pressed", tsb_h)
	talk_btn.visible = false
	talk_btn.pressed.connect(_on_talk_pressed)
	hud.add_child(talk_btn)
	talk_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	talk_btn.offset_left = -286.0
	talk_btn.offset_right = -24.0
	talk_btn.offset_top = -150.0
	talk_btn.offset_bottom = -92.0

	dialogue_panel = PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.05, 0.07, 0.12, 0.92)
	psb.set_corner_radius_all(14)
	psb.set_content_margin_all(18)
	psb.border_width_left = 3
	psb.border_width_top = 3
	psb.border_width_right = 3
	psb.border_width_bottom = 3
	psb.border_color = Color(1.0, 0.82, 0.35, 0.8)
	dialogue_panel.add_theme_stylebox_override("panel", psb)
	dialogue_panel.visible = false
	hud.add_child(dialogue_panel)
	dialogue_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue_panel.offset_left = 16.0
	dialogue_panel.offset_right = -16.0
	dialogue_panel.offset_top = -250.0
	dialogue_panel.offset_bottom = -18.0

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	dialogue_panel.add_child(box)
	dialogue_name = _lbl("", 26, Color(1, 0.85, 0.4))
	box.add_child(dialogue_name)
	dialogue_text = _lbl("", 24, Color.WHITE)
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.custom_minimum_size = Vector2(0, 78)
	dialogue_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	box.add_child(dialogue_text)
	dialogue_hint = _lbl("", 16, Color(0.65, 0.75, 0.9))
	box.add_child(dialogue_hint)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	dialogue_next = Button.new()
	dialogue_next.text = "SUSUNOD"
	dialogue_next.custom_minimum_size = Vector2(190, 48)
	dialogue_next.add_theme_font_size_override("font_size", 20)
	dialogue_next.pressed.connect(_advance_dialogue)
	row.add_child(dialogue_next)


func _update_progress() -> void:
	progress_label.text = "Nakuha: %d / %d" % [collected, items.size()]


func _toast(text: String, secs: float = 1.6) -> void:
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
		if key == KEY_E or key == KEY_ENTER or key == KEY_SPACE:
			if dialogue_open:
				_advance_dialogue()
				get_viewport().set_input_as_handled()
			elif near_npc != null:
				_start_dialogue(near_npc)
				get_viewport().set_input_as_handled()
		elif key == KEY_ESCAPE and dialogue_open:
			_close_dialogue()
			get_viewport().set_input_as_handled()
	# PC: mouse wheel para sa zoom
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist - 0.8, 2.5, 14.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist + 0.8, 2.5, 14.0)


func _player_floor() -> int:
	return 1 if player.position.y > 1.7 else 0


func _current_room_name() -> String:
	var pf := _player_floor()
	var pp := Vector2(player.position.x, player.position.z)
	for id in rooms:
		var rm: Dictionary = rooms[id]
		var rect: Rect2 = rm["r"]
		if int(rm["f"]) == pf and rect.has_point(pp):
			return rm["name"]
	return "Hagdan"


func _process(delta: float) -> void:
	t += delta

	var look: Vector2 = touch.consume_look()
	yaw -= look.x * 0.006
	pitch = clampf(pitch - look.y * 0.004, -1.2, -0.3)
	cam_dist = clampf(cam_dist + touch.consume_zoom() * 0.016, 2.5, 14.0)
	if Input.is_key_pressed(KEY_LEFT):
		yaw += 1.8 * delta
	if Input.is_key_pressed(KEY_RIGHT):
		yaw -= 1.8 * delta
	if Input.is_key_pressed(KEY_UP):
		pitch = clampf(pitch + 1.0 * delta, -1.2, -0.3)
	if Input.is_key_pressed(KEY_DOWN):
		pitch = clampf(pitch - 1.0 * delta, -1.2, -0.3)
	if Input.is_key_pressed(KEY_EQUAL):
		cam_dist = clampf(cam_dist - 5.0 * delta, 2.5, 14.0)
	if Input.is_key_pressed(KEY_MINUS):
		cam_dist = clampf(cam_dist + 5.0 * delta, 2.5, 14.0)

	var mv: Vector2 = touch.move_vec
	if Input.is_key_pressed(KEY_W):
		mv.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		mv.y += 1.0
	if Input.is_key_pressed(KEY_A):
		mv.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		mv.x += 1.0
	mv = mv.limit_length(1.0)
	if finished or dialogue_open:
		mv = Vector2.ZERO
	player.wish_dir = Basis(Vector3.UP, yaw) * Vector3(mv.x, 0.0, mv.y)

	cam_pivot.rotation.y = yaw
	pitch_node.rotation.x = pitch
	cam.position.z = lerpf(cam.position.z, cam_dist, clampf(delta * 10.0, 0.0, 1.0))
	cam_pivot.position = cam_pivot.position.lerp(player.position + Vector3(0, 1.3, 0), clampf(delta * 12.0, 0.0, 1.0))

	# itago ang 2nd floor kapag nasa ground floor (para kita ang loob)
	root_f[1].visible = _player_floor() == 1
	room_label.text = "Nasa: " + _current_room_name()

	_update_items(delta)
	_update_talk_target()


func _update_talk_target() -> void:
	if dialogue_open or finished:
		near_npc = null
		if talk_btn != null:
			talk_btn.visible = false
		if talk_prompt != null:
			talk_prompt.text = ""
		return

	var pf := _player_floor()
	var best = null
	var best_d := TALK_DIST
	for npc in npcs_by_floor[pf]:
		if not is_instance_valid(npc):
			continue
		var d := Vector2(npc.position.x - player.position.x, npc.position.z - player.position.z).length()
		if d < best_d:
			best_d = d
			best = npc
	near_npc = best

	if talk_btn == null:
		return
	if near_npc != null:
		talk_btn.visible = true
		talk_btn.text = "KAUSAPIN SI " + String(near_npc.display_name).to_upper()
		talk_prompt.text = "Pindutin ang KAUSAPIN (o E) para kausapin si %s" % near_npc.display_name
	else:
		talk_btn.visible = false
		talk_prompt.text = ""


func _on_talk_pressed() -> void:
	if dialogue_open:
		_advance_dialogue()
	elif near_npc != null:
		_start_dialogue(near_npc)


func _start_dialogue(npc) -> void:
	active_npc = npc
	dialogue_open = true
	npc.talk_count += 1
	npc.is_talking = true
	dialogue_lines = Dialogue.get_lines(npc.npc_id, npc.room_id, npc.talk_count == 1, rng)
	if rng.randf() < 0.4:
		var hint := _pick_hint_line()
		if hint != "":
			dialogue_lines.append(hint)
	dialogue_idx = 0
	dialogue_name.text = npc.display_name
	dialogue_name.add_theme_color_override("font_color", npc.accent)
	dialogue_panel.visible = true
	talk_btn.visible = false
	talk_prompt.text = ""
	toast.offset_top = -330.0
	toast.offset_bottom = -270.0

	var rid: String = npc.room_id
	if not talked_rooms.has(rid):
		talked_rooms[rid] = {}
	talked_rooms[rid][npc.npc_id] = true
	var need: int = int(room_cast_size.get(rid, 1))
	if not rooms_done.has(rid) and talked_rooms[rid].size() >= need:
		rooms_done[rid] = true
		_toast("Nakausap mo ang lahat ng tao sa kwarto na ito!", 2.2)
	_show_dialogue_line()


func _pick_hint_line() -> String:
	var remaining: Array = []
	for it in items:
		if not it["got"]:
			remaining.append(it)
	if remaining.is_empty():
		return ""
	var it: Dictionary = remaining[rng.randi() % remaining.size()]
	var rn: Node3D = it["root"]
	var f := 1 if rn.position.y > 1.0 else 0
	var rname := _room_name_at(Vector2(rn.position.x, rn.position.z), f)
	if rname == "":
		return ""
	return "Tsismis lang: may nakita akong %s sa %s. Baka kailangan mo." % [it["name"], rname]


func _room_name_at(p: Vector2, f: int) -> String:
	for id in rooms:
		var rm: Dictionary = rooms[id]
		if int(rm["f"]) != f:
			continue
		var rect: Rect2 = rm["r"]
		if rect.has_point(p):
			return rm["name"]
	return ""


func _show_dialogue_line() -> void:
	if dialogue_idx >= dialogue_lines.size():
		_close_dialogue()
		return
	dialogue_text.text = str(dialogue_lines[dialogue_idx])
	var last := dialogue_idx >= dialogue_lines.size() - 1
	dialogue_next.text = "TAPOS" if last else "SUSUNOD"
	if last:
		dialogue_hint.text = "Pindutin ang TAPOS, E, o ESC para isara"
	else:
		dialogue_hint.text = "Pindutin ang SUSUNOD o E para magpatuloy"


func _advance_dialogue() -> void:
	if not dialogue_open:
		return
	dialogue_idx += 1
	_show_dialogue_line()


func _close_dialogue() -> void:
	if active_npc != null and is_instance_valid(active_npc):
		active_npc.is_talking = false
	active_npc = null
	dialogue_open = false
	dialogue_panel.visible = false
	dialogue_idx = 0
	dialogue_lines = []
	toast.offset_top = -190.0
	toast.offset_bottom = -130.0


func _update_items(delta: float) -> void:
	var pf := _player_floor()
	var best := INF
	var best_dist := 0.0
	var best_vec := Vector2.ZERO
	var best_floor := pf
	var idx := 0
	for it in items:
		idx += 1
		if it["got"]:
			continue
		var vis: Node3D = it["vis"]
		var rn: Node3D = it["root"]
		vis.rotation.y += delta * 1.6
		vis.position.y = 0.9 + sin(t * 2.5 + idx) * 0.12
		var vec := Vector2(rn.position.x - player.position.x, rn.position.z - player.position.z)
		var dist := vec.length()
		var dy := absf(rn.position.y - player.position.y)
		if dist < PICKUP_DIST and dy < 1.6:
			_collect(it)
			continue
		var score := dist
		if int(it["floor"]) != pf:
			score += 40.0
		if score < best:
			best = score
			best_dist = dist
			best_vec = vec
			best_floor = int(it["floor"])

	if finished or best == INF:
		touch.arrow_visible = false
		touch.queue_redraw()
		hint_label.text = ""
		return

	if best_floor == pf:
		hint_label.text = "Pinakamalapit: %d m" % int(round(best_dist))
	else:
		if best_floor == 1:
			hint_label.text = "May gamit sa 2nd floor - hanapin ang hagdan"
			best_vec = Vector2(11.0 - player.position.x, 13.0 - player.position.z)
		else:
			hint_label.text = "May gamit sa ground floor - bumaba sa hagdan"
			best_vec = Vector2(11.0 - player.position.x, 6.5 - player.position.z)

	if data.get("arrow", true):
		touch.arrow_visible = true
		var bearing := atan2(-best_vec.x, -best_vec.y)
		touch.arrow_angle = -(bearing - yaw)
	else:
		touch.arrow_visible = false
	touch.queue_redraw()


func _collect(it: Dictionary) -> void:
	it["got"] = true
	(it["root"] as Node3D).queue_free()
	collected += 1
	_update_progress()
	var l: Label = item_labels[it["name"]]
	l.text = "[X]  " + it["name"]
	l.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
	_toast("Nakuha: %s!" % it["name"])
	if collected >= items.size():
		_finish()


func _finish() -> void:
	finished = true
	completed.emit(level_index)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	hud.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	hud.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var title := _lbl("LEVEL COMPLETE!", 56, Color(1, 0.85, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var has_next := level_index + 1 < total_levels
	var msg := "Nakumpleto ni Gabriel ang lahat ng gamit!"
	if has_next:
		msg += "\nNa-unlock na ang Level %d" % (level_index + 2)
	else:
		msg += "\nTapos mo na ang lahat ng level!"
	var m := _lbl(msg, 26)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(m)
	if has_next:
		var nb := Button.new()
		nb.text = "Susunod na Level"
		nb.custom_minimum_size = Vector2(420, 76)
		nb.add_theme_font_size_override("font_size", 30)
		nb.pressed.connect(func(): next_requested.emit(level_index + 1))
		box.add_child(nb)
	var mb := Button.new()
	mb.text = "Menu"
	mb.custom_minimum_size = Vector2(420, 66)
	mb.add_theme_font_size_override("font_size", 28)
	mb.pressed.connect(func(): exit_requested.emit())
	box.add_child(mb)
