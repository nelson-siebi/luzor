extends Control
class_name GamepadVisualizer

## LUZOR Live Interactive Gamepad Preview (Settings -> Contrôles)
## Renders a clean Racing Cinematic controller silhouette showing real-time
## Left/Right Stick deflection, LT/RT analog trigger pressure, LB/RB, D-Pad, and A/B/X/Y.

const COL_ELECTRIC := Color(0.133, 0.902, 0.290, 1.0)
const COL_BODY := Color(0.08, 0.10, 0.13, 0.95)
const COL_BORDER := Color(0.55, 0.62, 0.70, 0.45)
const COL_OFF := Color(0.18, 0.21, 0.27, 0.90)
const COL_TEXT := Color(0.94, 0.96, 0.98, 1.0)


func _ready() -> void:
	custom_minimum_size = Vector2(300, 134)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var pads := Input.get_connected_joypads()
	var has_pad := not pads.is_empty()
	var pid: int = pads[0] if has_pad else -1
	var font := ThemeDB.fallback_font

	var cx := size.x * 0.5
	var cy := size.y * 0.54

	# Analog triggers LT / RT bars at top
	var lt := clampf(Input.get_joy_axis(pid, JOY_AXIS_TRIGGER_LEFT), 0.0, 1.0) if has_pad else 0.0
	var rt := clampf(Input.get_joy_axis(pid, JOY_AXIS_TRIGGER_RIGHT), 0.0, 1.0) if has_pad else 0.0
	var lb := Input.is_joy_button_pressed(pid, JOY_BUTTON_LEFT_SHOULDER) if has_pad else false
	var rb := Input.is_joy_button_pressed(pid, JOY_BUTTON_RIGHT_SHOULDER) if has_pad else false

	# LT & RT bars
	_draw_trigger_bar(Rect2(cx - 118, 8, 66, 12), lt, "LT FREIN", Color(1.0, 0.25, 0.22), font)
	_draw_trigger_bar(Rect2(cx + 52, 8, 66, 12), rt, "RT GAZ", COL_ELECTRIC, font)

	# LB / RB bumpers
	draw_rect(Rect2(cx - 112, 24, 54, 10), COL_ELECTRIC if lb else COL_OFF, true)
	draw_rect(Rect2(cx + 58, 24, 54, 10), COL_ELECTRIC if rb else COL_OFF, true)

	# Stylized Controller Chassis
	var body_r := Rect2(cx - 122, 36, 244, 78)
	draw_rect(body_r, COL_BODY, true)
	draw_rect(body_r, COL_ELECTRIC if has_pad else COL_BORDER, false, 1.6)

	# Left Stick (Steering)
	var lx := Input.get_joy_axis(pid, JOY_AXIS_LEFT_X) if has_pad else 0.0
	var ly := Input.get_joy_axis(pid, JOY_AXIS_LEFT_Y) if has_pad else 0.0
	var ls_press := Input.is_joy_button_pressed(pid, JOY_BUTTON_LEFT_STICK) if has_pad else false
	_draw_stick(Vector2(cx - 78, cy + 4), lx, ly, ls_press, "L", font)

	# D-Pad (Left-center)
	var dp_c := Vector2(cx - 28, cy + 16)
	var dp_u := Input.is_joy_button_pressed(pid, JOY_BUTTON_DPAD_UP) if has_pad else false
	var dp_d := Input.is_joy_button_pressed(pid, JOY_BUTTON_DPAD_DOWN) if has_pad else false
	var dp_l := Input.is_joy_button_pressed(pid, JOY_BUTTON_DPAD_LEFT) if has_pad else false
	var dp_r := Input.is_joy_button_pressed(pid, JOY_BUTTON_DPAD_RIGHT) if has_pad else false
	draw_rect(Rect2(dp_c.x - 5, dp_c.y - 16, 10, 12), COL_ELECTRIC if dp_u else COL_OFF, true)
	draw_rect(Rect2(dp_c.x - 5, dp_c.y + 4, 10, 12), COL_ELECTRIC if dp_d else COL_OFF, true)
	draw_rect(Rect2(dp_c.x - 16, dp_c.y - 5, 12, 10), COL_ELECTRIC if dp_l else COL_OFF, true)
	draw_rect(Rect2(dp_c.x + 4, dp_c.y - 5, 12, 10), COL_ELECTRIC if dp_r else COL_OFF, true)

	# Right Stick
	var rx := Input.get_joy_axis(pid, JOY_AXIS_RIGHT_X) if has_pad else 0.0
	var ry := Input.get_joy_axis(pid, JOY_AXIS_RIGHT_Y) if has_pad else 0.0
	var rs_press := Input.is_joy_button_pressed(pid, JOY_BUTTON_RIGHT_STICK) if has_pad else false
	_draw_stick(Vector2(cx + 28, cy + 16), rx, ry, rs_press, "R", font)

	# Face Buttons A / B / X / Y (Right)
	var fc := Vector2(cx + 82, cy + 4)
	_draw_face_btn(fc + Vector2(0, 16), "A", Input.is_joy_button_pressed(pid, JOY_BUTTON_A) if has_pad else false, font)
	_draw_face_btn(fc + Vector2(18, 0), "B", Input.is_joy_button_pressed(pid, JOY_BUTTON_B) if has_pad else false, font)
	_draw_face_btn(fc + Vector2(-18, 0), "X", Input.is_joy_button_pressed(pid, JOY_BUTTON_X) if has_pad else false, font)
	_draw_face_btn(fc + Vector2(0, -16), "Y", Input.is_joy_button_pressed(pid, JOY_BUTTON_Y) if has_pad else false, font)

	# Status Caption at bottom
	var st_txt := ("MANETTE CONNECTÉE : %s" % Input.get_joy_name(pid).substr(0, 32)) if has_pad else "APERÇU MANETTE (BRANCHEZ UNE MANETTE USB / BLUETOOTH POUR TESTER)"
	draw_string(font, Vector2(0, size.y - 4), st_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, COL_ELECTRIC if has_pad else Color(0.65, 0.72, 0.80))


func _draw_trigger_bar(r: Rect2, val: float, lbl: String, col: Color, font: Font) -> void:
	draw_rect(r, COL_OFF, true)
	if val > 0.02:
		draw_rect(Rect2(r.position, Vector2(r.size.x * val, r.size.y)), col, true)
	draw_rect(r, COL_BORDER, false, 1.0)
	draw_string(font, Vector2(r.position.x, r.end.y - 2), lbl, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 9, COL_TEXT)


func _draw_stick(center: Vector2, ax: float, ay: float, pressed: bool, lbl: String, font: Font) -> void:
	draw_circle(center, 18.0, Color(0.05, 0.06, 0.08, 1.0))
	draw_arc(center, 18.0, 0.0, TAU, 20, COL_ELECTRIC if (pressed or Vector2(ax, ay).length() > 0.15) else COL_BORDER, 1.4, true)
	var knob := center + Vector2(clampf(ax, -1.0, 1.0), clampf(ay, -1.0, 1.0)) * 10.0
	draw_circle(knob, 8.5, COL_ELECTRIC if pressed else Color(0.28, 0.34, 0.42, 1.0))
	draw_string(font, Vector2(knob.x - 4, knob.y + 3), lbl, HORIZONTAL_ALIGNMENT_LEFT, 12, 9, COL_TEXT)


func _draw_face_btn(center: Vector2, lbl: String, active: bool, font: Font) -> void:
	draw_circle(center, 8.5, COL_ELECTRIC if active else COL_OFF)
	draw_arc(center, 8.5, 0.0, TAU, 14, COL_ELECTRIC if active else COL_BORDER, 1.2, true)
	draw_string(font, Vector2(center.x - 3.5, center.y + 3.5), lbl, HORIZONTAL_ALIGNMENT_LEFT, 12, 10, Color(0.03, 0.04, 0.06) if active else COL_TEXT)
