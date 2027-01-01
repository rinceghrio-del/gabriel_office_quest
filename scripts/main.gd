extends Node
# Main menu + level selector + save ng progress.

const SAVE_PATH := "user://save.cfg"
const LevelScript := preload("res://scripts/level.gd")
const LevelData := preload("res://scripts/level_data.gd")
const FiberScript := preload("res://scripts/fiber_mission.gd")
const UpdaterScript := preload("res://scripts/updater.gd")

var unlocked: int = 1
var current: Node = null
var menu_layer: CanvasLayer = null
var levels: Array = []
var updater: CanvasLayer = null
var update_button: Button = null


func _ready() -> void:
	levels = LevelData.get_levels()
	_load_save()
	updater = UpdaterScript.new()
	updater.name = "Updater"
	add_child(updater)
	updater.state_changed.connect(_on_updater_state_changed)
	show_menu()
	if OS.has_feature("android"):
		updater.call_deferred("auto_check")


func _notification(what: int) -> void:
	# Android back button
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if current != null:
			show_menu()
		else:
			get_tree().quit()


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		unlocked = int(cfg.get_value("progress", "unlocked", 1))
	unlocked = clampi(unlocked, 1, levels.size())


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.save(SAVE_PATH)


func _clear() -> void:
	if current != null:
		current.queue_free()
		current = null
	if menu_layer != null:
		menu_layer.queue_free()
		menu_layer = null
	update_button = null


func _label(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _button(text: String, size: Vector2, font_size: int = 30) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", font_size)
	return b


func show_menu() -> void:
	_clear()
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)

	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.11, 0.2)
	menu_layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	menu_layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	box.add_child(_label("GABRIEL'S OFFICE QUEST", 52, Color(1.0, 0.85, 0.3)))
	box.add_child(_label("Tulungan si Gabriel hanapin ang mga gamit!", 24, Color(0.8, 0.9, 1.0)))
	box.add_child(Control.new())

	for i in levels.size():
		var d: Dictionary = levels[i]
		var is_open: bool = i < unlocked
		var txt := "Level %d  -  %s" % [i + 1, d["name"]]
		if not is_open:
			txt = "Level %d  -  (Locked)" % (i + 1)
		var b := _button(txt, Vector2(620, 74))
		b.disabled = not is_open
		b.pressed.connect(start_level.bind(i))
		box.add_child(b)

	box.add_child(_label("-  SPECIAL MISSION  -", 20, Color(0.6, 0.85, 1.0)))
	var fb := _button("FIBER INSTALL  -  7 km Multicab Mission", Vector2(620, 74))
	fb.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	fb.pressed.connect(start_fiber_mission)
	box.add_child(fb)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var reset := _button("I-reset ang Progress", Vector2(300, 56), 22)
	reset.pressed.connect(_on_reset)
	row.add_child(reset)
	var ub := _button(updater.button_label(), Vector2(300, 56), 22)
	if updater.has_update():
		ub.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	ub.pressed.connect(updater.manual_check)
	row.add_child(ub)
	update_button = ub
	var quit := _button("Lumabas", Vector2(300, 56), 22)
	quit.pressed.connect(func(): get_tree().quit())
	row.add_child(quit)

	box.add_child(_label("Controls: kaliwang daliri = lakad, kanang daliri = ikot ng camera, pinch (2 daliri sa kanan) = zoom\n(PC: WASD = lakad, arrow keys = camera, E = kausapin ang tao / gumamit)\nFiber Mission: W/↑ = gas, S/↓ = preno, A D / ← → = manibela, SHIFT = turbo, E = aksyon (may stop light, tricycle, jeep, bus at kotse sa kalsada)", 18, Color(0.6, 0.7, 0.85)))
	box.add_child(_label("Gabriel's Office Quest  v%s" % updater.current_version, 16, Color(0.5, 0.6, 0.75)))


func _on_updater_state_changed(_new_state: int) -> void:
	if update_button == null or not is_instance_valid(update_button):
		return
	update_button.text = updater.button_label()
	if updater.has_update():
		update_button.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	else:
		update_button.add_theme_color_override("font_color", Color(0.875, 0.875, 0.875))


func _on_reset() -> void:
	unlocked = 1
	_save()
	show_menu()


func start_level(idx: int) -> void:
	_clear()
	var lvl = LevelScript.new()
	lvl.setup(idx, levels[idx], levels.size())
	lvl.completed.connect(_on_level_completed)
	lvl.exit_requested.connect(show_menu)
	lvl.next_requested.connect(start_level)
	add_child(lvl)
	current = lvl


func start_fiber_mission() -> void:
	_clear()
	var fm = FiberScript.new()
	fm.exit_requested.connect(show_menu)
	fm.restart_requested.connect(start_fiber_mission)
	add_child(fm)
	current = fm


func _on_level_completed(idx: int) -> void:
	unlocked = maxi(unlocked, mini(idx + 2, levels.size()))
	_save()
