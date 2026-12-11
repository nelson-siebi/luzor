extends Node3D
class_name PreRaceDirector

## LUZOR Real-World Track Studio — Living City Pre-Race Director
## Plays a 3-shot cinematic sequence before 3-2-1-GO on REAL_WORLD_STUDIO tracks:
##   Shot 1: Progressive district sweep showing real urban traffic jam (Douala yellow taxis & cars)
##   Shot 2: Police units arrive with flashing blue/red strobes and clear the road into side streets
##   Shot 3: Fast low-angle track sweep onto the cleared start grid & player's vehicle
## Skippable at any time with Space / Enter / Gamepad A.

const CarFactory = preload("res://scripts/car_mesh_factory.gd")
const SPORT_CAR_GLB := "res://assets/car/acura_nsx_2016.glb"
const ARMORED_GLB := "res://assets/car/mercedes_gls63_amg.glb"

var _traffic_actors: Array[Dictionary] = []
var _police_actors: Array[Dictionary] = []
var _beacon_lights: Array[Dictionary] = []
var _skip_requested: bool = false

var _overlay_layer: CanvasLayer
var _title_lbl: Label
var _sub_lbl: Label
var _skip_lbl: Label


func play_intro(
	curve: Curve3D,
	player_car: Node3D,
	player_cam: Camera3D,
	track_name: String,
	junctions: Array[Dictionary] = [],
	capture_frame_path: String = ""
) -> void:
	name = "PreRaceDirector"
	_skip_requested = false
	_build_cinema_overlay(track_name)
	_spawn_pk8_traffic_and_police(curve, junctions)

	var total_len := curve.get_baked_length()
	var start_s := TrackBuilder.START_LINE_OFFSET
	var f0 := _sample_frame(curve, start_s + 52.0, total_len)
	var f_grid := _sample_frame(curve, start_s + 6.0, total_len)

	var cam := Camera3D.new()
	cam.name = "PreRaceCinemaCam"
	cam.fov = 44.0
	cam.far = 1400.0
	add_child(cam)
	cam.current = true

	var captured := false

	# --- SHOT 1: Progressive Neighborhood Sweep & Traffic Jam (3.2s) ---
	_set_caption("DOUALA III — %s" % track_name.to_upper(), "CIRCULATION URBAINE & EMBOUTEILLAGE AU CARREFOUR")
	cam.fov = 38.0
	var s1_start: Vector3 = f0["pos"] + f0["right"] * 6.8 + f0["fwd"] * 28.0 + Vector3(0.0, 4.8, 0.0)
	var s1_end: Vector3 = f0["pos"] + f0["right"] * 5.2 + f0["fwd"] * 12.0 + Vector3(0.0, 2.4, 0.0)
	var l1_start: Vector3 = f0["pos"] - f0["fwd"] * 8.0 + Vector3(0.0, 1.0, 0.0)
	var l1_end: Vector3 = f0["pos"] + f0["fwd"] * 6.0 + Vector3(0.0, 0.9, 0.0)

	var t := 0.0
	var dur1 := 3.2 if capture_frame_path == "" else 0.35
	while t < dur1 and not _skip_requested and is_inside_tree():
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		_check_skip_input()
		var u := smoothstep(0.0, 1.0, clampf(t / dur1, 0.0, 1.0))
		cam.global_position = s1_start.lerp(s1_end, u)
		cam.look_at(l1_start.lerp(l1_end, u), Vector3.UP)
		_tick_traffic_jam(curve, total_len, dt, false)
		_tick_police(curve, total_len, dt, false)
		_tick_beacons(t)

	# --- SHOT 2: Police Escort Clears the Road (3.0s) ---
	if not _skip_requested and is_inside_tree():
		_set_caption("POLICE NATIONALE • SÉCURISATION", "ÉVACUATION DU TRAFIC — LIBÉRATION DE LA PISTE")
		cam.fov = 42.0
		var s2_start: Vector3 = f0["pos"] - f0["right"] * 6.4 - f0["fwd"] * 20.0 + Vector3(0.0, 1.55, 0.0)
		var s2_end: Vector3 = f0["pos"] - f0["right"] * 5.8 + f0["fwd"] * 8.0 + Vector3(0.0, 1.85, 0.0)
		var l2_start: Vector3 = f0["pos"] + f0["fwd"] * 8.0 + Vector3(0.0, 0.9, 0.0)
		var l2_end: Vector3 = f0["pos"] + f0["fwd"] * 38.0 + Vector3(0.0, 1.0, 0.0)

		t = 0.0
		var dur2 := 3.0 if capture_frame_path == "" else 0.55
		while t < dur2 and not _skip_requested and is_inside_tree():
			await get_tree().process_frame
			var dt := get_process_delta_time()
			t += dt
			_check_skip_input()
			var u := smoothstep(0.0, 1.0, clampf(t / dur2, 0.0, 1.0))
			cam.global_position = s2_start.lerp(s2_end, u)
			cam.look_at(l2_start.lerp(l2_end, u), Vector3.UP)
			_tick_traffic_jam(curve, total_len, dt, true)
			_tick_police(curve, total_len, dt, true)
			_tick_beacons(t + 3.2)
			if capture_frame_path != "" and not captured and t >= 0.25:
				captured = true
				var img := get_viewport().get_texture().get_image()
				if img != null:
					img.save_png(capture_frame_path)
					print("INTRO_CAPTURE_SAVED:", capture_frame_path)
				break

	# --- SHOT 3: Cleared Track Sweep to Start Grid & Player Car (2.2s) ---
	if not _skip_requested and capture_frame_path == "" and is_inside_tree() and is_instance_valid(player_car) and is_instance_valid(player_cam):
		_set_caption(track_name.to_upper(), "PISTE LIBRE — PRÉPAREZ-VOUS AU DÉPART")
		cam.fov = 54.0
		var s3_start: Vector3 = f_grid["pos"] + f_grid["right"] * 7.2 + f_grid["fwd"] * 22.0 + Vector3(0.0, 4.4, 0.0)
		var s3_end: Vector3 = player_cam.global_position
		var l3_start: Vector3 = player_car.global_position + f_grid["fwd"] * 6.0 + Vector3(0.0, 0.9, 0.0)
		var l3_end: Vector3 = player_car.global_position - player_car.global_transform.basis.z * 6.0 + Vector3(0.0, 0.85, 0.0)

		t = 0.0
		var dur3 := 2.2
		while t < dur3 and not _skip_requested and is_inside_tree():
			await get_tree().process_frame
			var dt := get_process_delta_time()
			t += dt
			_check_skip_input()
			var u := smoothstep(0.0, 1.0, clampf(t / dur3, 0.0, 1.0))
			cam.global_position = s3_start.lerp(s3_end, u)
			cam.look_at(l3_start.lerp(l3_end, u), Vector3.UP)
			_tick_traffic_jam(curve, total_len, dt, true)
			_tick_beacons(t + 6.2)

	# Cleanup: remove civilian traffic from race path, park police units cleanly behind barriers
	for tr in _traffic_actors:
		var n: Node3D = tr["node"]
		if is_instance_valid(n):
			n.queue_free()
	_traffic_actors.clear()

	# Park police cruisers on side streets behind the barriers for race-long immersion!
	_park_police_at_junctions(junctions)

	if is_instance_valid(player_cam):
		player_cam.current = true
	if is_instance_valid(cam):
		cam.queue_free()
	if is_instance_valid(_overlay_layer):
		_overlay_layer.queue_free()


func _process(delta: float) -> void:
	# Keep parked police strobes gently flashing throughout the race!
	if not _beacon_lights.is_empty():
		_tick_beacons(Time.get_ticks_msec() * 0.001)


func _check_skip_input() -> void:
	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_ESCAPE):
		_skip_requested = true
		return
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		if Input.is_joy_button_pressed(pads[0], JOY_BUTTON_A) or Input.is_joy_button_pressed(pads[0], JOY_BUTTON_START):
			_skip_requested = true


func _build_cinema_overlay(track_name: String) -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 15
	add_child(_overlay_layer)

	# Subtle cinematic letterbox bars (top & bottom)
	for is_top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.02, 0.025, 0.035, 0.88)
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if is_top else Control.PRESET_BOTTOM_WIDE)
		if is_top:
			bar.offset_bottom = 52
		else:
			bar.offset_top = -76
		_overlay_layer.add_child(bar)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	box.offset_left = 36
	box.offset_top = -66
	box.offset_right = 860
	box.offset_bottom = -10
	_overlay_layer.add_child(box)

	_title_lbl = Label.new()
	_title_lbl.text = track_name.to_upper()
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", Color(0.13, 0.90, 0.29))
	box.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.text = ""
	_sub_lbl.add_theme_font_size_override("font_size", 14)
	_sub_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98))
	box.add_child(_sub_lbl)

	_skip_lbl = Label.new()
	_skip_lbl.text = "[ESPACE / A] PASSER L'INTRO"
	_skip_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_lbl.offset_left = -260
	_skip_lbl.offset_top = -48
	_skip_lbl.offset_right = -28
	_skip_lbl.offset_bottom = -18
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_lbl.add_theme_font_size_override("font_size", 13)
	_skip_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.80))
	_overlay_layer.add_child(_skip_lbl)


func _set_caption(title: String, sub: String) -> void:
	if _title_lbl != null:
		_title_lbl.text = title
	if _sub_lbl != null:
		_sub_lbl.text = sub


func _spawn_pk8_traffic_and_police(curve: Curve3D, _junctions: Array[Dictionary]) -> void:
	var total_len := curve.get_baked_length()
	var base_s := TrackBuilder.START_LINE_OFFSET + 32.0

	# 6 Realistic Douala urban traffic vehicles (iconic yellow taxis + sedans + minibus, VRAM-friendly!)
	var colors: Array[Color] = [
		Color(0.95, 0.76, 0.06), # Iconic Douala Yellow Taxi
		Color(0.95, 0.76, 0.06), # Douala Yellow Taxi
		Color(0.86, 0.88, 0.90), # White Sedan
		Color(0.22, 0.26, 0.32), # Dark Grey SUV
		Color(0.95, 0.76, 0.06), # Douala Yellow Taxi
		Color(0.90, 0.90, 0.88), # White Minibus
	]

	for i in range(colors.size()):
		var lane_side: float = -3.4 if (i % 2 == 0) else 3.4
		var s_pos: float = base_s + float(i / 2) * 10.5 + (2.5 if i % 2 == 1 else 0.0)
		var c: Color = colors[i]
		var is_taxi: bool = (c.r > 0.9 and c.g > 0.7 and c.b < 0.2)
		var is_van := (i == 5)
		var car_node := _build_civilian_car(colors[i], is_taxi, is_van)
		add_child(car_node)
		var f := _sample_frame(curve, s_pos, total_len)
		var wpos: Vector3 = f["pos"] + f["right"] * lane_side
		car_node.look_at_from_position(wpos, wpos + f["fwd"], Vector3.UP)
		_traffic_actors.append({
			"node": car_node,
			"s": s_pos,
			"lane": lane_side,
			"speed": 2.2 + float(i % 3) * 0.4,
			"clear_speed": 22.0 + float(i % 4) * 3.5,
		})

	# 2 Police Cruisers clearing the avenue with active blue/red lightbars!
	for p_idx in range(2):
		var p_node := _build_police_cruiser()
		add_child(p_node)
		var ps := base_s - 10.0 - float(p_idx) * 8.5
		var plane := -3.6 if p_idx == 0 else 3.6
		var f := _sample_frame(curve, ps, total_len)
		var wpos: Vector3 = f["pos"] + f["right"] * plane
		p_node.look_at_from_position(wpos, wpos + f["fwd"], Vector3.UP)
		_police_actors.append({
			"node": p_node,
			"s": ps,
			"lane": plane,
		})


func _build_civilian_car(body_col: Color, is_taxi: bool, is_van: bool) -> Node3D:
	# Use REAL 3D GLB vehicles in lightweight mode (zero wasted GPUParticles/OmniLight VRAM!)
	var glb_path := ARMORED_GLB if is_van else SPORT_CAR_GLB
	var built: Dictionary = CarFactory.build_car_visuals(body_col, false, glb_path, true)
	var root := built["root"] as Node3D

	if is_taxi:
		var sign_m := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.46, 0.14, 0.18)
		sign_m.mesh = sm
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.08, 0.09, 0.10)
		smat.emission_enabled = true
		smat.emission = Color(1.0, 0.82, 0.15)
		smat.emission_energy_multiplier = 2.0
		sign_m.material_override = smat
		sign_m.position = Vector3(0.0, 1.32, 0.0)
		root.add_child(sign_m)

	# Activate red brake glow during traffic jam
	var b_lights: Array = built.get("brake_lights", [])
	for bl in b_lights:
		if bl is OmniLight3D:
			(bl as OmniLight3D).light_energy = 1.8

	return root


func _build_police_cruiser() -> Node3D:
	# Real 3D Police vehicle in crisp Police White + flashing blue/red roof lightbar (lightweight mode)
	var built: Dictionary = CarFactory.build_car_visuals(Color(0.92, 0.95, 0.98), false, ARMORED_GLB, true)
	var root := built["root"] as Node3D

	# Roof Lightbar (Left Blue + Right Red alternating strobes!)
	var mat_b := StandardMaterial3D.new()
	mat_b.albedo_color = Color(0.10, 0.45, 1.0)
	mat_b.emission_enabled = true
	mat_b.emission = Color(0.12, 0.52, 1.0)
	mat_b.emission_energy_multiplier = 5.5

	var mat_r := StandardMaterial3D.new()
	mat_r.albedo_color = Color(1.0, 0.12, 0.12)
	mat_r.emission_enabled = true
	mat_r.emission = Color(1.0, 0.14, 0.12)
	mat_r.emission_energy_multiplier = 5.5

	var lb_b := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.52, 0.13, 0.22)
	lb_b.mesh = lbm
	lb_b.material_override = mat_b
	lb_b.position = Vector3(-0.28, 1.88, 0.05)
	root.add_child(lb_b)

	var lb_r := MeshInstance3D.new()
	lb_r.mesh = lbm
	lb_r.material_override = mat_r
	lb_r.position = Vector3(0.28, 1.88, 0.05)
	root.add_child(lb_r)

	var omni_b := OmniLight3D.new()
	omni_b.light_color = Color(0.14, 0.52, 1.0)
	omni_b.light_energy = 6.0
	omni_b.omni_range = 18.0
	omni_b.position = Vector3(-0.35, 2.08, 0.05)
	root.add_child(omni_b)

	var omni_r := OmniLight3D.new()
	omni_r.light_color = Color(1.0, 0.15, 0.12)
	omni_r.light_energy = 6.0
	omni_r.omni_range = 18.0
	omni_r.position = Vector3(0.35, 2.08, 0.05)
	root.add_child(omni_r)

	_beacon_lights.append({
		"mat_b": mat_b,
		"mat_r": mat_r,
		"omni_b": omni_b,
		"omni_r": omni_r,
	})
	return root


func _tick_traffic_jam(curve: Curve3D, total_len: float, dt: float, clearing: bool) -> void:
	for tr in _traffic_actors:
		var node: Node3D = tr["node"]
		if not is_instance_valid(node):
			continue
		var spd: float = float(tr["clear_speed"]) if clearing else float(tr["speed"])
		tr["s"] = float(tr["s"]) + spd * dt
		if clearing:
			# Pull smoothly outward toward side streets / shoulder while clearing
			var lane_dir := -1.0 if float(tr["lane"]) < 0.0 else 1.0
			tr["lane"] = float(tr["lane"]) + lane_dir * dt * 1.4
		var f := _sample_frame(curve, float(tr["s"]), total_len)
		var wpos: Vector3 = f["pos"] + f["right"] * float(tr["lane"])
		node.look_at_from_position(wpos, wpos + f["fwd"], Vector3.UP)


func _tick_police(curve: Curve3D, total_len: float, dt: float, clearing: bool) -> void:
	for p in _police_actors:
		var node: Node3D = p["node"]
		if not is_instance_valid(node):
			continue
		var spd := 18.0 if clearing else 6.5
		p["s"] = float(p["s"]) + spd * dt
		var f := _sample_frame(curve, float(p["s"]), total_len)
		var wpos: Vector3 = f["pos"] + f["right"] * float(p["lane"])
		node.look_at_from_position(wpos, wpos + f["fwd"], Vector3.UP)


func _park_police_at_junctions(junctions: Array[Dictionary]) -> void:
	for i in range(_police_actors.size()):
		var node: Node3D = _police_actors[i]["node"]
		if not is_instance_valid(node):
			continue
		if i < junctions.size():
			var j: Dictionary = junctions[i]
			var j_pos: Vector3 = j["origin"] + j["dir"] * 9.5 + j["right"] * 2.2
			node.look_at_from_position(j_pos, j_pos - j["dir"] + j["right"] * 0.6, Vector3.UP)
		else:
			node.visible = false


func _tick_beacons(time_s: float) -> void:
	var flash_b := 1.0 if fmod(time_s * 5.5, 1.0) < 0.5 else 0.08
	var flash_r := 1.0 - flash_b + 0.08
	for b in _beacon_lights:
		var mb: StandardMaterial3D = b["mat_b"]
		var mr: StandardMaterial3D = b["mat_r"]
		var ob: OmniLight3D = b["omni_b"]
		var or_l: OmniLight3D = b["omni_r"]
		if mb != null:
			mb.emission_energy_multiplier = 6.5 * flash_b
		if mr != null:
			mr.emission_energy_multiplier = 6.5 * flash_r
		if is_instance_valid(ob):
			ob.light_energy = 7.5 * flash_b
		if is_instance_valid(or_l):
			or_l.light_energy = 7.5 * flash_r


func _sample_frame(curve: Curve3D, s: float, total_len: float) -> Dictionary:
	var sm := fposmod(s, total_len)
	var p := curve.sample_baked(sm)
	var p_next := curve.sample_baked(fposmod(sm + 1.5, total_len))
	var fwd := (p_next - p)
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	return {"pos": p, "fwd": fwd, "right": right}
