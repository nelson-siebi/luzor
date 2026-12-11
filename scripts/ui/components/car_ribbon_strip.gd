extends Control
class_name CarRibbonStrip

## LUZOR Top Vehicle Photo Ribbon (Real Car Thumbnails — ZERO drawn icons!)
## Shows real high-res car photos across the top of the Garage with active Electric #22E64A highlight.

signal car_clicked(car_id: String)

const COL_ELECTRIC := Color(0.133, 0.902, 0.290, 1.0)
const COL_SILVER := Color(0.949, 0.961, 0.973, 1.0)
const COL_STEEL := Color(0.553, 0.600, 0.682, 1.0)

var cars_data: Array[Dictionary] = []
var selected_id: String = ""
var _hit_rects: Array[Dictionary] = []
var _tex_cache: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, 92)


func set_cars(cars: Array[Dictionary], active_id: String) -> void:
	cars_data = cars
	selected_id = active_id
	for c in cars_data:
		var cid: String = str(c.get("id", ""))
		if not _tex_cache.has(cid):
			var p := "res://assets/ui/cars/%s.webp" % cid
			if ResourceLoader.exists(p):
				_tex_cache[cid] = load(p) as Texture2D
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			for h in _hit_rects:
				if (h["rect"] as Rect2).has_point(mb.position):
					emit_signal("car_clicked", str(h["id"]))
					accept_event()
					return


func _draw() -> void:
	_hit_rects.clear()
	if cars_data.is_empty():
		return

	var n := cars_data.size()
	var w := size.x
	var h := size.y
	var gap := 8.0
	var slot_w := minf(142.0, (w - 40.0 - gap * float(n - 1)) / float(max(1, n)))
	var total_w := slot_w * float(n) + gap * float(n - 1)
	var start_x := (w - total_w) * 0.5
	var font := ThemeDB.fallback_font

	for i in range(n):
		var c: Dictionary = cars_data[i]
		var cid: String = str(c.get("id", ""))
		var owned: bool = bool(c.get("owned", false))
		var is_sel: bool = (cid == selected_id)
		var price: int = int(c.get("price", 0))

		var rx := start_x + float(i) * (slot_w + gap)
		var top_pad := 2.0 if is_sel else 8.0
		var bot_pad := 2.0 if is_sel else 6.0
		var rect := Rect2(rx, top_pad, slot_w, h - top_pad - bot_pad)
		_hit_rects.append({"id": cid, "rect": rect})

		# Dark card base
		draw_rect(rect, Color(0.04, 0.05, 0.075, 0.88), true)

		# Real vehicle photo thumbnail!
		var tex: Texture2D = _tex_cache.get(cid) as Texture2D
		var img_rect := Rect2(rect.position.x + 2.0, rect.position.y + 2.0, rect.size.x - 4.0, rect.size.y - 22.0)
		if tex != null:
			var tint := Color.WHITE if is_sel else (Color(0.82, 0.86, 0.90, 0.88) if owned else Color(0.32, 0.36, 0.42, 0.72))
			draw_texture_rect(tex, img_rect, false, tint)

		# Subtle bottom caption strip
		var cap_rect := Rect2(rect.position.x, rect.end.y - 20.0, rect.size.x, 20.0)
		draw_rect(cap_rect, Color(0.03, 0.04, 0.06, 0.92), true)

		var short_name := str(c.get("name", "")).split("•")[-1].strip_edges()
		if owned or is_sel:
			var lbl_col := COL_SILVER if is_sel else Color(0.75, 0.80, 0.86, 0.85)
			draw_string(font, Vector2(rect.position.x + 4.0, rect.end.y - 6.0), short_name, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0, 10, lbl_col)
		else:
			draw_string(font, Vector2(rect.position.x + 4.0, rect.end.y - 6.0), "%d CR" % price, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0, 10, Color(0.70, 0.76, 0.82, 0.80))

		# Active Electric Green frame + bottom accent bar + flanking arrows
		if is_sel:
			draw_rect(rect, COL_ELECTRIC, false, 2.2)
			draw_rect(Rect2(rect.position.x, rect.end.y - 3.0, rect.size.x, 3.0), COL_ELECTRIC, true)
		else:
			draw_rect(rect, Color(0.55, 0.60, 0.68, 0.28), false, 1.0)
