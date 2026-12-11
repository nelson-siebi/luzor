extends Control
class_name TrackOutlineView
## Gran Turismo 7-style clean white vector track layout renderer with Electric start marker.

var _points_2d: PackedVector2Array = PackedVector2Array()
var _is_selected: bool = false
var _track_len_m: int = 0


func set_track_spec(spec: Dictionary, selected: bool = false) -> void:
	_is_selected = selected
	_points_2d.clear()
	var pts: Array = spec.get("points", [])
	if pts.size() < 3:
		queue_redraw()
		return
	var total_len := 0.0
	for i in range(pts.size()):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % pts.size()]
		total_len += a.distance_to(b)
		_points_2d.append(Vector2(a.x, a.z))
	_track_len_m = int(round(total_len))
	queue_redraw()


func set_selected(selected: bool) -> void:
	_is_selected = selected
	queue_redraw()


func get_track_length_meters() -> int:
	return _track_len_m


func _draw() -> void:
	if _points_2d.size() < 3:
		return
	var min_v := _points_2d[0]
	var max_v := _points_2d[0]
	for p in _points_2d:
		min_v.x = minf(min_v.x, p.x)
		min_v.y = minf(min_v.y, p.y)
		max_v.x = maxf(max_v.x, p.x)
		max_v.y = maxf(max_v.y, p.y)

	var span := Vector2(maxf(1.0, max_v.x - min_v.x), maxf(1.0, max_v.y - min_v.y))
	var pad := 14.0
	var avail := Vector2(maxf(10.0, size.x - pad * 2.0), maxf(10.0, size.y - pad * 2.0))
	var sc := minf(avail.x / span.x, avail.y / span.y)
	var center_raw := (min_v + max_v) * 0.5
	var center_ui := size * 0.5

	var poly := PackedVector2Array()
	for p in _points_2d:
		poly.append(center_ui + (p - center_raw) * sc)
	poly.append(poly[0])

	var line_col := Color(0.95, 0.96, 0.98, 1.0) if _is_selected else Color(0.76, 0.80, 0.86, 0.72)
	var width := 3.2 if _is_selected else 2.2
	draw_polyline(poly, line_col, width, true)

	# Start/Finish Electric marker
	var start_pt := poly[0]
	draw_circle(start_pt, 4.5 if _is_selected else 3.5, Color(0.133, 0.902, 0.290, 1.0))
