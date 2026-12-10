extends Node3D
# Isang tauhan sa opisina na pwedeng kausapin ni Gabriel.
# Low-poly na gawa sa code, may pangalan sa ulo, at lumilingon sa player.

const TALK_RANGE := 4.0
const SKIN_DEFAULT := Color(0.88, 0.7, 0.55)
const HEAD_Y := 1.82
const LIE_ARM_X := 1.15

var npc_id := "staff"
var display_name := "Staff"
var room_id := ""
var floor_index := 0

var accent := Color(0.9, 0.8, 0.5)
var shirt := Color(0.4, 0.55, 0.8)
var pants := Color(0.16, 0.18, 0.24)
var skin := SKIN_DEFAULT
var hair_color := Color(0.08, 0.06, 0.05)
var hair_style := "short"
var has_skirt := false
var has_glasses := false
var has_cap := false
var has_tie := false
var build_scale := 1.0
var pose := "stand"
var holding := "none"
var has_belly := false

var player: Node3D = null
var base_yaw := 0.0
var base_model_y := 0.0
var icon_base := Vector3(0, 2.62, 0)
var talk_count := 0
var is_talking := false

var model: Node3D
var arm_l: Node3D
var arm_r: Node3D
var chat_icon: Label3D
var t := 0.0
var phase := 0.0

static var _char_mat: StandardMaterial3D = null


func setup(def: Dictionary, p_room: String, p_floor: int, p_player: Node3D, pos: Vector3, look_point: Vector3) -> void:
	npc_id = def.get("id", "staff")
	display_name = def.get("name", "Staff")
	accent = def.get("accent", accent)
	shirt = def.get("shirt", shirt)
	pants = def.get("pants", pants)
	skin = def.get("skin", SKIN_DEFAULT)
	hair_color = def.get("hair", hair_color)
	hair_style = def.get("hair_style", "short")
	has_skirt = def.get("skirt", false)
	has_glasses = def.get("glasses", false)
	has_cap = def.get("cap", false)
	has_tie = def.get("tie", false)
	build_scale = def.get("scale", 1.0)
	pose = def.get("pose", "stand")
	holding = def.get("holding", "none")
	has_belly = def.get("belly", false)
	room_id = p_room
	floor_index = p_floor
	player = p_player
	position = pos
	var d := look_point - pos
	base_yaw = atan2(-d.x, -d.z)
	phase = float(pos.x * 0.7 + pos.z * 1.3)


func _ready() -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	if pose == "lie":
		var box := BoxShape3D.new()
		box.size = Vector3(2.0, 0.55, 0.95)
		cs.shape = box
		cs.position = Vector3(0.9, 0.28, 0)
	else:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = 1.7
		cs.shape = cap
		cs.position.y = 0.85
	body.add_child(cs)
	add_child(body)

	_build_character()

	var tag := Label3D.new()
	tag.text = display_name
	tag.font_size = 56
	tag.pixel_size = 0.0055
	tag.outline_size = 14
	tag.modulate = accent
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = false
	if pose == "lie":
		tag.position = Vector3(0.7, 1.35, 0)
	else:
		tag.position.y = 2.2
	tag.visibility_range_end = 15.0
	add_child(tag)

	chat_icon = Label3D.new()
	chat_icon.text = "..."
	chat_icon.font_size = 64
	chat_icon.pixel_size = 0.005
	chat_icon.outline_size = 10
	chat_icon.modulate = Color(1, 1, 1, 0.95)
	chat_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	chat_icon.no_depth_test = true
	icon_base = Vector3(0.7, 1.75, 0) if pose == "lie" else Vector3(0, 2.62, 0)
	chat_icon.position = icon_base
	chat_icon.visible = false
	add_child(chat_icon)


# ------------------------------------------------------------------ mesh helpers
func _char_material() -> StandardMaterial3D:
	if _char_mat == null:
		_char_mat = StandardMaterial3D.new()
		_char_mat.vertex_color_use_as_albedo = true
		_char_mat.roughness = 0.85
		_char_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _char_mat


func _new_tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, c: Color) -> void:
	var h := size * 0.5
	var p := [
		center + Vector3(-h.x, -h.y, -h.z),
		center + Vector3(h.x, -h.y, -h.z),
		center + Vector3(h.x, h.y, -h.z),
		center + Vector3(-h.x, h.y, -h.z),
		center + Vector3(-h.x, -h.y, h.z),
		center + Vector3(h.x, -h.y, h.z),
		center + Vector3(h.x, h.y, h.z),
		center + Vector3(-h.x, h.y, h.z),
	]
	var tris := [
		[0, 1, 2, 0, 2, 3, Vector3(0, 0, -1)],
		[4, 6, 5, 4, 7, 6, Vector3(0, 0, 1)],
		[0, 7, 4, 0, 3, 7, Vector3(-1, 0, 0)],
		[1, 6, 2, 1, 5, 6, Vector3(1, 0, 0)],
		[3, 2, 6, 3, 6, 7, Vector3(0, 1, 0)],
		[0, 5, 1, 0, 4, 5, Vector3(0, -1, 0)],
	]
	for tri in tris:
		var n: Vector3 = tri[6]
		for k in 6:
			st.set_normal(n)
			st.set_color(c)
			st.add_vertex(p[tri[k]])


func _commit(st: SurfaceTool, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _char_material()
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, pos: Vector3, radius: float, height: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = height
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, height: float, c: Color, segs: int = 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


# ------------------------------------------------------------------ body
func _build_character() -> void:
	model = Node3D.new()
	if pose == "lie":
		base_model_y = 0.27
		model.rotation = Vector3(PI * 0.5, PI * 0.5, 0.0)
		model.position.y = base_model_y
	else:
		model.rotation.y = base_yaw
	model.scale = Vector3.ONE * build_scale
	add_child(model)

	var st := _new_tool()

	# sapatos
	_st_box(st, Vector3(-0.13, 0.07, -0.03), Vector3(0.24, 0.13, 0.36), Color(0.07, 0.07, 0.08))
	_st_box(st, Vector3(0.13, 0.07, -0.03), Vector3(0.24, 0.13, 0.36), Color(0.07, 0.07, 0.08))

	# binti
	if has_skirt:
		_st_box(st, Vector3(-0.13, 0.42, 0), Vector3(0.15, 0.62, 0.17), skin)
		_st_box(st, Vector3(0.13, 0.42, 0), Vector3(0.15, 0.62, 0.17), skin)
	else:
		_st_box(st, Vector3(-0.13, 0.54, 0), Vector3(0.2, 1.0, 0.24), pants)
		_st_box(st, Vector3(0.13, 0.54, 0), Vector3(0.2, 1.0, 0.24), pants)
		_st_box(st, Vector3(0, 0.93, 0), Vector3(0.52, 0.07, 0.34), Color(0.06, 0.05, 0.05))

	# balakang at katawan
	_st_box(st, Vector3(0, 0.97, 0), Vector3(0.48, 0.22, 0.3), pants)
	var tw := 0.5 if has_skirt else 0.56
	_st_box(st, Vector3(0, 1.23, 0), Vector3(tw, 0.62, 0.3), shirt)

	# kwelyo at ID lace
	_st_box(st, Vector3(0, 1.5, -0.15), Vector3(0.2, 0.1, 0.05), Color(0.95, 0.95, 0.97))
	_st_box(st, Vector3(0, 1.33, -0.17), Vector3(0.06, 0.4, 0.02), Color(0.9, 0.72, 0.15))
	_st_box(st, Vector3(0, 1.1, -0.18), Vector3(0.14, 0.2, 0.02), Color(0.96, 0.96, 0.98))
	_st_box(st, Vector3(0, 1.17, -0.19), Vector3(0.1, 0.04, 0.01), accent)

	if has_tie:
		_st_box(st, Vector3(0, 1.3, -0.17), Vector3(0.2, 0.5, 0.02), Color(0.94, 0.94, 0.96))
		_st_box(st, Vector3(0, 1.47, -0.19), Vector3(0.08, 0.08, 0.03), Color(0.62, 0.1, 0.12))
		_st_box(st, Vector3(0, 1.3, -0.19), Vector3(0.09, 0.28, 0.02), Color(0.62, 0.1, 0.12))

	# buhok sa likod (mahaba)
	if hair_style == "long":
		_st_box(st, Vector3(0, 1.6, 0.12), Vector3(0.38, 0.52, 0.16), hair_color)
		_st_box(st, Vector3(-0.19, 1.72, 0.04), Vector3(0.09, 0.44, 0.18), hair_color)
		_st_box(st, Vector3(0.19, 1.72, 0.04), Vector3(0.09, 0.44, 0.18), hair_color)

	# mukha: mata, kilay, ilong, bibig
	_st_box(st, Vector3(-0.08, HEAD_Y + 0.02, -0.212), Vector3(0.045, 0.055, 0.02), Color(0.06, 0.05, 0.05))
	_st_box(st, Vector3(0.08, HEAD_Y + 0.02, -0.212), Vector3(0.045, 0.055, 0.02), Color(0.06, 0.05, 0.05))
	_st_box(st, Vector3(-0.085, HEAD_Y + 0.085, -0.21), Vector3(0.1, 0.018, 0.02), hair_color)
	_st_box(st, Vector3(0.085, HEAD_Y + 0.085, -0.21), Vector3(0.1, 0.018, 0.02), hair_color)
	_st_box(st, Vector3(0, HEAD_Y - 0.03, -0.235), Vector3(0.045, 0.08, 0.045), skin.darkened(0.12))
	_st_box(st, Vector3(0, HEAD_Y - 0.1, -0.216), Vector3(0.07, 0.018, 0.02), Color(0.6, 0.34, 0.34))

	if has_glasses:
		var gm := Color(0.1, 0.1, 0.12)
		_st_box(st, Vector3(-0.08, HEAD_Y + 0.075, -0.232), Vector3(0.12, 0.014, 0.012), gm)
		_st_box(st, Vector3(0.08, HEAD_Y + 0.075, -0.232), Vector3(0.12, 0.014, 0.012), gm)
		_st_box(st, Vector3(-0.08, HEAD_Y - 0.005, -0.232), Vector3(0.12, 0.014, 0.012), gm)
		_st_box(st, Vector3(0.08, HEAD_Y - 0.005, -0.232), Vector3(0.12, 0.014, 0.012), gm)
		_st_box(st, Vector3(0, HEAD_Y + 0.035, -0.232), Vector3(0.05, 0.012, 0.012), gm)
		_st_box(st, Vector3(-0.14, HEAD_Y + 0.035, -0.232), Vector3(0.012, 0.08, 0.012), gm)
		_st_box(st, Vector3(0.14, HEAD_Y + 0.035, -0.232), Vector3(0.012, 0.08, 0.012), gm)

	# bangs / fringe
	_st_box(st, Vector3(0, HEAD_Y + 0.14, -0.185), Vector3(0.34, 0.09, 0.1), hair_color)

	_commit(st, model)

	# leeg at ulo
	_cyl(model, Vector3(0, 1.6, 0), 0.09, 0.1, 0.14, skin)
	_sphere(model, Vector3(0, HEAD_Y, 0), 0.225, 0.45, skin)

	# buhok sa ulo
	_sphere(model, Vector3(0, HEAD_Y + 0.11, 0.02), 0.238, 0.3, hair_color)
	if hair_style == "bun":
		_sphere(model, Vector3(0, HEAD_Y + 0.17, 0.14), 0.12, 0.24, hair_color)
	if has_cap:
		_cyl(model, Vector3(0, HEAD_Y + 0.16, 0), 0.235, 0.245, 0.12, Color(0.1, 0.18, 0.35))
		_st_box_cap_brim()

	# palda
	if has_skirt:
		_cyl(model, Vector3(0, 0.94, 0), 0.29, 0.42, 0.48, pants)

	# malaking tiyan (si Elvis)
	if has_belly:
		_sphere(model, Vector3(0, 1.17, -0.25), 0.36, 0.55, skin)
		_sphere(model, Vector3(0, 1.06, -0.585), 0.035, 0.05, skin.darkened(0.28))

	arm_l = _build_arm(-1.0)
	arm_r = _build_arm(1.0)

	match holding:
		"glass":
			_cyl(arm_r, Vector3(0.02, -0.74, -0.07), 0.045, 0.04, 0.14, Color(0.94, 0.84, 0.5))
			_cyl(arm_r, Vector3(0.02, -0.7, -0.07), 0.035, 0.03, 0.06, Color(0.72, 0.45, 0.15))
		"rooster":
			_build_rooster(model)
		"phone":
			_build_phone(arm_r)

	if pose == "lie":
		arm_l.rotation.z = -0.35
		arm_r.rotation.z = 0.35
		arm_r.rotation.x = LIE_ARM_X
		if holding == "phone":
			arm_r.rotation.z = 0.15


func _st_box_cap_brim() -> void:
	var st := _new_tool()
	_st_box(st, Vector3(0, HEAD_Y + 0.12, -0.22), Vector3(0.42, 0.045, 0.2), Color(0.08, 0.14, 0.28))
	_commit(st, model)


func _build_arm(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.37 * side, 1.46, 0)
	model.add_child(pivot)
	var st := _new_tool()
	_st_box(st, Vector3(0, -0.16, 0), Vector3(0.16, 0.34, 0.18), shirt)
	_st_box(st, Vector3(0, -0.46, 0), Vector3(0.13, 0.3, 0.15), skin)
	_st_box(st, Vector3(0, -0.64, 0), Vector3(0.12, 0.1, 0.14), skin)
	_commit(st, pivot)
	return pivot


func _build_rooster(parent: Node3D) -> void:
	var b := Vector3(0.45, 0.0, -0.03)
	var st := _new_tool()
	# binti at paa
	_st_box(st, b + Vector3(-0.07, 0.12, 0), Vector3(0.035, 0.24, 0.035), Color(0.85, 0.68, 0.2))
	_st_box(st, b + Vector3(0.07, 0.12, 0), Vector3(0.035, 0.24, 0.035), Color(0.85, 0.68, 0.2))
	_st_box(st, b + Vector3(-0.07, 0.02, -0.03), Vector3(0.09, 0.04, 0.12), Color(0.85, 0.68, 0.2))
	_st_box(st, b + Vector3(0.07, 0.02, -0.03), Vector3(0.09, 0.04, 0.12), Color(0.85, 0.68, 0.2))
	# buntot
	_st_box(st, b + Vector3(0, 0.5, 0.16), Vector3(0.07, 0.32, 0.05), Color(0.15, 0.35, 0.2))
	_st_box(st, b + Vector3(-0.07, 0.45, 0.18), Vector3(0.06, 0.26, 0.04), Color(0.1, 0.22, 0.3))
	_st_box(st, b + Vector3(0.07, 0.46, 0.18), Vector3(0.06, 0.26, 0.04), Color(0.25, 0.15, 0.1))
	# palong, tuka, wattle
	_st_box(st, b + Vector3(0, 0.8, -0.06), Vector3(0.06, 0.12, 0.14), Color(0.75, 0.1, 0.1))
	_st_box(st, b + Vector3(0, 0.66, -0.2), Vector3(0.06, 0.045, 0.12), Color(0.95, 0.75, 0.2))
	_st_box(st, b + Vector3(0, 0.58, -0.2), Vector3(0.045, 0.08, 0.045), Color(0.7, 0.08, 0.08))
	_commit(st, parent)
	_sphere(parent, b + Vector3(0, 0.34, 0), 0.18, 0.32, Color(0.55, 0.22, 0.15))
	_sphere(parent, b + Vector3(0, 0.52, -0.05), 0.13, 0.26, Color(0.8, 0.4, 0.15))
	_sphere(parent, b + Vector3(0, 0.67, -0.08), 0.1, 0.18, Color(0.65, 0.3, 0.16))
	_sphere(parent, b + Vector3(-0.07, 0.69, -0.14), 0.02, 0.035, Color(0.05, 0.05, 0.05))
	_sphere(parent, b + Vector3(0.07, 0.69, -0.14), 0.02, 0.035, Color(0.05, 0.05, 0.05))


func _build_phone(parent: Node3D) -> void:
	var hand := Node3D.new()
	hand.position = Vector3(0.02, -0.72, -0.06)
	# kanselahin ang pagkakabaluktot ng braso para flat ang cellphone
	hand.rotation = Vector3(-LIE_ARM_X, 0.0, -0.15)
	parent.add_child(hand)

	var body_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.2, 0.42, 0.03)
	body_mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.06, 0.06, 0.08)
	body_mi.material_override = m
	hand.add_child(body_mi)

	var screen := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.17, 0.37, 0.006)
	screen.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.55, 0.85, 1.0)
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.material_override = smat
	screen.position = Vector3(0, 0, -0.019)
	hand.add_child(screen)


# ------------------------------------------------------------------ idle
func _process(delta: float) -> void:
	t += delta
	if model == null:
		return
	var breathe := sin(t * 1.7 + phase) * 0.012
	if pose == "lie":
		model.position.y = base_model_y + breathe * 0.4
	else:
		model.position.y = breathe
		if arm_l != null:
			arm_l.rotation.z = -0.05 - sin(t * 1.3 + phase) * 0.02
			arm_r.rotation.z = 0.05 + sin(t * 1.3 + phase) * 0.02

	var dist := 999.0
	if player != null and is_instance_valid(player):
		var d := player.global_position - global_position
		dist = Vector2(d.x, d.z).length()
		if pose != "lie":
			if dist < TALK_RANGE and absf(d.y) < 2.0:
				var target := atan2(-d.x, -d.z)
				model.rotation.y = lerp_angle(model.rotation.y, target, clampf(delta * 6.0, 0.0, 1.0))
			else:
				model.rotation.y = lerp_angle(model.rotation.y, base_yaw, clampf(delta * 2.0, 0.0, 1.0))

	if chat_icon != null:
		chat_icon.visible = dist < 2.8 and not is_talking
		chat_icon.position = icon_base + Vector3(0, sin(t * 2.2 + phase) * 0.05, 0)
