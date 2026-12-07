extends Node3D
# Isang level: binubuo ang opisina, si Gabriel, mga gamit, at HUD.

signal completed(level_index: int)
signal exit_requested
signal next_requested(level_index: int)

const TouchScript := preload("res://scripts/touch_controls.gd")
const PlayerScript := preload("res://scripts/player.gd")
const PICKUP_DIST := 1.2

var level_index: int = 0
var total_levels: int = 1
var data: Dictionary = {}
var room := Vector2(26, 18)

var obstacles: Array = []
var items: Array = []
var collected: int = 0
var finished := false
var t := 0.0
var yaw := 0.0
var pitch := -0.5

var player
var touch
var cam_pivot: Node3D
var pitch_node: Node3D
var hud: CanvasLayer
var progress_label: Label
var hint_label: Label
var toast: Label
var toast_tween: Tween
var item_labels := {}
var mat_cache := {}


func setup(idx: int, d: Dictionary, total: int) -> void:
	level_index = idx
	data = d
	total_levels = total
	room = d["size"]


func _ready() -> void:
	_build_environment()
	_build_room()
	_build_furniture()
	_spawn_player()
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


func _box(parent: Node, pos: Vector3, size: Vector3, c: Color, solid: bool = false) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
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
	cm.radial_segments = 16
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


func _add_obstacle(center_x: float, center_z: float, w: float, d: float) -> void:
	obstacles.append(Rect2(Vector2(center_x - w * 0.5, center_z - d * 0.5), Vector2(w, d)))


func _blocked(p: Vector2) -> bool:
	for r in obstacles:
		var rr: Rect2 = r
		if rr.grow(1.3).has_point(p):
			return true
	return false


# ------------------------------------------------------------------ world
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.86, 0.92)
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 0.9
	add_child(sun)


func _build_room() -> void:
	var w := room.x
	var d := room.y
	var th := 0.4
	var hgt := 3.2
	var wall_c: Color = data.get("wall", Color(0.9, 0.9, 0.9))
	var floor_c: Color = data.get("floor", Color(0.7, 0.7, 0.7))
	_box(self, Vector3(0, -0.1, 0), Vector3(w + 0.4, 0.2, d + 0.4), floor_c, true)
	_box(self, Vector3(0, hgt * 0.5, -d * 0.5 - th * 0.5), Vector3(w + th * 2.0, hgt, th), wall_c, true)
	_box(self, Vector3(0, hgt * 0.5, d * 0.5 + th * 0.5), Vector3(w + th * 2.0, hgt, th), wall_c, true)
	_box(self, Vector3(-w * 0.5 - th * 0.5, hgt * 0.5, 0), Vector3(th, hgt, d), wall_c, true)
	_box(self, Vector3(w * 0.5 + th * 0.5, hgt * 0.5, 0), Vector3(th, hgt, d), wall_c, true)
	# carpet sa gitna
	_box(self, Vector3(0, 0.011, 0), Vector3(w * 0.7, 0.02, 3.0), Color(0.25, 0.3, 0.45))
	# mga bintana
	var n := 3
	if w > 30.0:
		n = 4
	for i in n:
		var z := lerpf(-d * 0.5 + 4.0, d * 0.5 - 4.0, float(i) / float(n - 1))
		_box(self, Vector3(-w * 0.5 + 0.03, 1.9, z), Vector3(0.05, 1.3, 2.4), Color(0.6, 0.82, 1.0))
		_box(self, Vector3(w * 0.5 - 0.03, 1.9, z), Vector3(0.05, 1.3, 2.4), Color(0.6, 0.82, 1.0))
	# sign sa pader
	var sign3d := Label3D.new()
	sign3d.text = "RUSTECH NET SOLUTIONS"
	sign3d.font_size = 96
	sign3d.pixel_size = 0.012
	sign3d.outline_size = 12
	sign3d.modulate = Color(1.0, 0.85, 0.3)
	sign3d.position = Vector3(0, 2.6, -d * 0.5 + 0.05)
	add_child(sign3d)


func _add_desk(x: float, z: float) -> void:
	_box(self, Vector3(x, 0.4, z), Vector3(3.0, 0.8, 1.4), Color(0.55, 0.38, 0.22), true)
	_box(self, Vector3(x, 0.825, z), Vector3(3.0, 0.05, 1.4), Color(0.8, 0.65, 0.45))
	_box(self, Vector3(x, 1.0, z - 0.3), Vector3(0.12, 0.3, 0.12), Color(0.15, 0.15, 0.15))
	_box(self, Vector3(x, 1.3, z - 0.3), Vector3(0.95, 0.55, 0.06), Color(0.08, 0.1, 0.14))
	_box(self, Vector3(x, 0.87, z + 0.25), Vector3(0.6, 0.03, 0.2), Color(0.2, 0.2, 0.22))
	_box(self, Vector3(x, 0.5, z + 1.3), Vector3(0.6, 0.1, 0.6), Color(0.15, 0.2, 0.3))
	_box(self, Vector3(x, 0.95, z + 1.62), Vector3(0.6, 0.7, 0.1), Color(0.15, 0.2, 0.3))
	_add_obstacle(x, z + 0.9, 3.0, 2.6)


func _build_furniture() -> void:
	var w := room.x
	var d := room.y
	var cols: int = data.get("desk_cols", 3)
	var rows: int = data.get("desk_rows", 2)
	var xmin := -w * 0.5 + 4.5
	var xmax := w * 0.5 - 4.5
	var zmin := -d * 0.5 + 4.5
	var zmax := d * 0.5 - 6.5
	for r in rows:
		for c in cols:
			var fx := 0.5
			var fz := 0.5
			if cols > 1:
				fx = float(c) / float(cols - 1)
			if rows > 1:
				fz = float(r) / float(rows - 1)
			_add_desk(lerpf(xmin, xmax, fx), lerpf(zmin, zmax, fz))

	# cabinet sa hilagang pader
	var cab := int(w / 4.0)
	for i in cab:
		var cx := lerpf(-w * 0.5 + 3.0, w * 0.5 - 3.0, float(i) / float(maxi(cab - 1, 1)))
		_box(self, Vector3(cx, 1.0, -d * 0.5 + 0.7), Vector3(1.8, 2.0, 0.9), Color(0.45, 0.5, 0.58), true)
		_add_obstacle(cx, -d * 0.5 + 0.7, 1.8, 0.9)

	# halaman sa mga sulok
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var px: float = sx * (w * 0.5 - 1.0)
			var pz: float = sz * (d * 0.5 - 1.0)
			_cyl(self, Vector3(px, 0.3, pz), 0.35, 0.6, Color(0.5, 0.3, 0.2), true)
			var leaf := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.55
			sm.height = 1.1
			leaf.mesh = sm
			leaf.material_override = _mat(Color(0.2, 0.55, 0.25))
			leaf.position = Vector3(px, 1.1, pz)
			add_child(leaf)
			_add_obstacle(px, pz, 1.0, 1.0)

	# server racks sa silangang pader
	var racks: int = data.get("racks", 0)
	for i in racks:
		var rz := lerpf(-d * 0.5 + 5.0, d * 0.5 - 5.0, float(i) / float(maxi(racks - 1, 1)))
		var rx := w * 0.5 - 1.0
		_box(self, Vector3(rx, 1.1, rz), Vector3(1.0, 2.2, 1.2), Color(0.1, 0.11, 0.14), true)
		for k in 5:
			var lc := Color(0.2, 1.0, 0.4)
			if (i + k) % 3 == 0:
				lc = Color(1.0, 0.6, 0.1)
			_box(self, Vector3(rx - 0.51, 0.5 + k * 0.35, rz), Vector3(0.03, 0.08, 0.7), lc)
		_add_obstacle(rx, rz, 1.0, 1.2)

	# kahon na nakakalat
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var crates: int = data.get("crates", 0)
	var placed := 0
	var tries := 0
	while placed < crates and tries < 300:
		tries += 1
		var p := Vector2(rng.randf_range(-w * 0.5 + 2.0, w * 0.5 - 2.5), rng.randf_range(-d * 0.5 + 3.0, d * 0.5 - 4.5))
		if _blocked(p):
			continue
		var sz := rng.randf_range(0.8, 1.3)
		_box(self, Vector3(p.x, sz * 0.5, p.y), Vector3(sz, sz, sz), Color(0.7, 0.55, 0.35), true)
		_add_obstacle(p.x, p.y, sz, sz)
		placed += 1


# ------------------------------------------------------------------ player
func _spawn_player() -> void:
	player = PlayerScript.new()
	player.position = Vector3(0, 0.1, room.y * 0.5 - 2.0)
	add_child(player)

	cam_pivot = Node3D.new()
	cam_pivot.position = player.position + Vector3(0, 1.3, 0)
	add_child(cam_pivot)
	pitch_node = Node3D.new()
	cam_pivot.add_child(pitch_node)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 6.0)
	cam.fov = 70.0
	cam.current = true
	pitch_node.add_child(cam)


# ------------------------------------------------------------------ items
func _spawn_items() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var spawn := Vector2(0, room.y * 0.5 - 2.0)
	var placed: Array = []
	for def in data["items"]:
		var p := Vector2.ZERO
		var min_sep := 6.0
		for attempt in 500:
			if attempt == 300:
				min_sep = 3.0
			p = Vector2(
				rng.randf_range(-room.x * 0.5 + 1.8, room.x * 0.5 - 1.8),
				rng.randf_range(-room.y * 0.5 + 2.5, room.y * 0.5 - 1.8))
			if p.distance_to(spawn) < 6.0:
				continue
			if _blocked(p):
				continue
			var far := true
			for q in placed:
				var qq: Vector2 = q
				if p.distance_to(qq) < min_sep:
					far = false
					break
			if far:
				break
		placed.append(p)
		_make_item(def, p)


func _make_item(def: Dictionary, p: Vector2) -> void:
	var root := Node3D.new()
	root.position = Vector3(p.x, 0, p.y)
	add_child(root)
	var vis := Node3D.new()
	vis.position.y = 0.9
	root.add_child(vis)
	_build_item_visual(vis, def)

	# bilog sa sahig
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.65
	rm.bottom_radius = 0.65
	rm.height = 0.03
	ring.mesh = rm
	ring.material_override = _glow_mat(Color(1.0, 0.9, 0.2, 0.45))
	ring.position.y = 0.04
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

	var tag := Label3D.new()
	tag.text = def["name"]
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.pixel_size = 0.005
	tag.font_size = 64
	tag.outline_size = 14
	tag.modulate = Color(1.0, 0.95, 0.5)
	tag.position.y = 1.7
	root.add_child(tag)

	items.append({"root": root, "vis": vis, "name": def["name"], "got": false})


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
	vb.add_child(_lbl("Level %d: %s" % [level_index + 1, data["name"]], 24, Color(1, 0.85, 0.3)))
	progress_label = _lbl("", 24)
	vb.add_child(progress_label)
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
	toast.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	toast.offset_top = -190.0
	toast.offset_bottom = -130.0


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
func _process(delta: float) -> void:
	t += delta

	var look: Vector2 = touch.consume_look()
	yaw -= look.x * 0.006
	pitch = clampf(pitch - look.y * 0.004, -1.2, -0.2)
	if Input.is_key_pressed(KEY_LEFT):
		yaw += 1.8 * delta
	if Input.is_key_pressed(KEY_RIGHT):
		yaw -= 1.8 * delta
	if Input.is_key_pressed(KEY_UP):
		pitch = clampf(pitch + 1.0 * delta, -1.2, -0.2)
	if Input.is_key_pressed(KEY_DOWN):
		pitch = clampf(pitch - 1.0 * delta, -1.2, -0.2)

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
	if finished:
		mv = Vector2.ZERO
	player.wish_dir = Basis(Vector3.UP, yaw) * Vector3(mv.x, 0.0, mv.y)

	cam_pivot.rotation.y = yaw
	pitch_node.rotation.x = pitch
	cam_pivot.position = cam_pivot.position.lerp(player.position + Vector3(0, 1.3, 0), clampf(delta * 12.0, 0.0, 1.0))

	_update_items(delta)


func _update_items(delta: float) -> void:
	var best := INF
	var best_vec := Vector2.ZERO
	var idx := 0
	for it in items:
		idx += 1
		if it["got"]:
			continue
		var vis: Node3D = it["vis"]
		var root: Node3D = it["root"]
		vis.rotation.y += delta * 1.6
		vis.position.y = 0.9 + sin(t * 2.5 + idx) * 0.12
		var vec := Vector2(root.position.x - player.position.x, root.position.z - player.position.z)
		var dist := vec.length()
		if dist < PICKUP_DIST:
			_collect(it)
			continue
		if dist < best:
			best = dist
			best_vec = vec

	if finished or best == INF:
		touch.arrow_visible = false
		touch.queue_redraw()
		hint_label.text = ""
		return
	hint_label.text = "Pinakamalapit: %d m" % int(round(best))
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
