extends CharacterBody3D
# Si Gabriel. Low-poly na character na gawa sa code.
#
# GUSTO MONG PALITAN NG TOTOONG ITSURA?
#  1) Ilagay ang 3D model sa:   res://assets/gabriel.glb
#     (kusa itong gagamitin sa halip na itong low-poly)
#  2) O ilagay ang litrato ng mukha sa:  res://assets/gabriel_face.png
#     (lalabas sa mukha ng low-poly na si Gabriel)

const SPEED := 5.5
const NAME_TAG := "Gabriel"
const SKIN := Color(0.87, 0.68, 0.52)
const HAIR := Color(0.07, 0.05, 0.04)
const SHIRT := Color(0.1, 0.35, 0.8)
const PANTS := Color(0.14, 0.15, 0.2)
const SHOES := Color(0.08, 0.08, 0.08)

var wish_dir := Vector3.ZERO
var model: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var walk_t := 0.0


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)

	model = Node3D.new()
	add_child(model)
	if ResourceLoader.exists("res://assets/gabriel.glb"):
		var ps = load("res://assets/gabriel.glb")
		if ps is PackedScene:
			model.add_child(ps.instantiate())
	else:
		_build_low_poly()

	var tag := Label3D.new()
	tag.text = NAME_TAG
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.pixel_size = 0.006
	tag.font_size = 64
	tag.outline_size = 16
	tag.modulate = Color(1, 1, 1)
	tag.position.y = 2.25
	add_child(tag)


func _mesh_box(parent: Node3D, pos: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _limb(pos: Vector3, size: Vector3, c: Color, tip_color: Color = Color(0, 0, 0, 0)) -> Node3D:
	# pivot sa balikat/balakang para umindayog ang braso at binti
	var pivot := Node3D.new()
	pivot.position = pos
	model.add_child(pivot)
	_mesh_box(pivot, Vector3(0, -size.y * 0.5, 0), size, c)
	if tip_color.a > 0.0:
		_mesh_box(pivot, Vector3(0, -size.y + 0.07, 0), Vector3(size.x * 0.95, 0.16, size.z * 0.95), tip_color)
	return pivot


func _build_low_poly() -> void:
	leg_l = _limb(Vector3(-0.14, 0.85, 0), Vector3(0.22, 0.85, 0.25), PANTS, SHOES)
	leg_r = _limb(Vector3(0.14, 0.85, 0), Vector3(0.22, 0.85, 0.25), PANTS, SHOES)
	_mesh_box(model, Vector3(0, 1.18, 0), Vector3(0.58, 0.66, 0.32), SHIRT)
	arm_l = _limb(Vector3(-0.38, 1.46, 0), Vector3(0.16, 0.62, 0.17), SKIN)
	arm_r = _limb(Vector3(0.38, 1.46, 0), Vector3(0.16, 0.62, 0.17), SKIN)
	_mesh_box(arm_l, Vector3(0, -0.15, 0), Vector3(0.19, 0.3, 0.2), SHIRT)
	_mesh_box(arm_r, Vector3(0, -0.15, 0), Vector3(0.19, 0.3, 0.2), SHIRT)

	# ulo
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.23
	sm.height = 0.46
	head.mesh = sm
	var hm := StandardMaterial3D.new()
	hm.albedo_color = SKIN
	head.material_override = hm
	head.position = Vector3(0, 1.72, 0)
	model.add_child(head)

	# buhok
	var hair := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.245
	hs.height = 0.4
	hair.mesh = hs
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = HAIR
	hair.material_override = hmat
	hair.position = Vector3(0, 1.80, 0.03)
	model.add_child(hair)

	# mata (ang harap ay -Z)
	_mesh_box(model, Vector3(-0.08, 1.72, -0.2), Vector3(0.05, 0.05, 0.03), Color(0.05, 0.05, 0.05))
	_mesh_box(model, Vector3(0.08, 1.72, -0.2), Vector3(0.05, 0.05, 0.03), Color(0.05, 0.05, 0.05))
	# ID at lanyard
	_mesh_box(model, Vector3(0, 1.28, -0.17), Vector3(0.05, 0.4, 0.02), Color(0.9, 0.7, 0.1))
	_mesh_box(model, Vector3(0, 1.08, -0.18), Vector3(0.14, 0.18, 0.02), Color(0.95, 0.95, 0.95))

	# opsyonal na mukha mula sa litrato
	if ResourceLoader.exists("res://assets/gabriel_face.png"):
		var tex = load("res://assets/gabriel_face.png")
		if tex is Texture2D:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.4, 0.4)
			q.mesh = qm
			var qmat := StandardMaterial3D.new()
			qmat.albedo_texture = tex
			qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			q.material_override = qmat
			q.position = Vector3(0, 1.72, -0.225)
			q.rotation_degrees.y = 180.0
			model.add_child(q)


func _physics_process(delta: float) -> void:
	var target := wish_dir * SPEED
	velocity.x = move_toward(velocity.x, target.x, 45.0 * delta)
	velocity.z = move_toward(velocity.z, target.z, 45.0 * delta)
	if is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= 25.0 * delta
	move_and_slide()

	var spd := Vector2(velocity.x, velocity.z).length()
	if spd > 0.4:
		var target_yaw := atan2(-velocity.x, -velocity.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_yaw, clampf(12.0 * delta, 0.0, 1.0))
		walk_t += delta * spd * 1.8
		_swing(sin(walk_t) * 0.9)
	else:
		_swing(lerpf(arm_l.rotation.x if arm_l else 0.0, 0.0, clampf(10.0 * delta, 0.0, 1.0)))


func _swing(a: float) -> void:
	if arm_l == null:
		return
	arm_l.rotation.x = a
	arm_r.rotation.x = -a
	leg_l.rotation.x = -a
	leg_r.rotation.x = a
