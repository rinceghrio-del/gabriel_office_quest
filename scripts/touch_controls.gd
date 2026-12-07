extends Control
# Virtual joystick (kaliwang kalahati ng screen), camera look (kanang kalahati),
# PINCH ZOOM (dalawang daliri sa kanang kalahati), at arrow na tumuturo sa gamit.

const JOY_RADIUS := 110.0

var move_vec := Vector2.ZERO
var look_delta := Vector2.ZERO
var zoom_delta := 0.0
var arrow_visible := false
var arrow_angle := 0.0

var joy_id := -1
var look_id := -1
var joy_origin := Vector2.ZERO
var joy_pos := Vector2.ZERO
var right_touches := {}
var pinch_prev := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func consume_look() -> Vector2:
	var l := look_delta
	look_delta = Vector2.ZERO
	return l


func consume_zoom() -> float:
	var z := zoom_delta
	zoom_delta = 0.0
	return z


func _pinch_dist() -> float:
	var k: Array = right_touches.keys()
	var a: Vector2 = right_touches[k[0]]
	var b: Vector2 = right_touches[k[1]]
	return a.distance_to(b)


func _input(event: InputEvent) -> void:
	var half := get_viewport_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < half:
				if joy_id == -1:
					joy_id = event.index
					joy_origin = event.position
					joy_pos = event.position
					move_vec = Vector2.ZERO
			else:
				right_touches[event.index] = event.position
				if right_touches.size() == 1:
					look_id = event.index
				elif right_touches.size() == 2:
					look_id = -1
					pinch_prev = _pinch_dist()
		else:
			if event.index == joy_id:
				joy_id = -1
				move_vec = Vector2.ZERO
			if right_touches.has(event.index):
				right_touches.erase(event.index)
				if right_touches.size() == 1:
					look_id = right_touches.keys()[0]
				elif right_touches.size() == 0:
					look_id = -1
				else:
					pinch_prev = _pinch_dist()
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == joy_id:
			var off: Vector2 = (event.position - joy_origin).limit_length(JOY_RADIUS)
			joy_pos = joy_origin + off
			move_vec = off / JOY_RADIUS
		elif right_touches.has(event.index):
			right_touches[event.index] = event.position
			if right_touches.size() >= 2:
				var d := _pinch_dist()
				zoom_delta += pinch_prev - d
				pinch_prev = d
			elif event.index == look_id:
				look_delta += event.relative
		queue_redraw()


func _draw() -> void:
	if joy_id != -1:
		draw_circle(joy_origin, JOY_RADIUS, Color(1, 1, 1, 0.12))
		draw_arc(joy_origin, JOY_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)
		draw_circle(joy_pos, 45.0, Color(1, 1, 1, 0.45))
	else:
		var rest := Vector2(190.0, size.y - 170.0)
		draw_arc(rest, JOY_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 3.0)
		draw_circle(rest, 45.0, Color(1, 1, 1, 0.18))
	if arrow_visible:
		draw_set_transform(Vector2(size.x * 0.5, 120.0), arrow_angle, Vector2.ONE)
		var pts := PackedVector2Array([Vector2(0, -34), Vector2(24, 24), Vector2(0, 10), Vector2(-24, 24)])
		draw_colored_polygon(pts, Color(1.0, 0.85, 0.2, 0.9))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
