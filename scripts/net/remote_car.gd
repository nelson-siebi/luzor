extends Node3D
class_name RemoteCar

## LUZOR Blur-Grade Synchronized Remote Player Car (LAN & Online)
## - Velocity-based dead reckoning + jitter-resistant smoothing (no Wi-Fi rubber-banding)
## - Authentic chassis roll/pitch, brake glow, damage smoke, shield & nitro VFX
## - Blur-style floating Driver Name + 5-segment glowing Health Bar
## - Real mutual collision & weapon hit forwarding over LAN/Online

var peer_id: int = 0
var driver_name: String = "Pilote"
var paint_color: Color = Color(0.12, 0.44, 0.92)
var model_path: String = "res://assets/car/sport_car.glb"
var yaw_angle: float = 0.0
var forward_speed: float = 0.0
var current_lap: int = 1
var last_checkpoint: int = 0
var body_mass: float = 1.0
var health: float = 100.0
var wrecked_timer: float = 0.0

var target_pos: Vector3 = Vector3.ZERO
var target_vel: Vector3 = Vector3.ZERO
var target_yaw: float = 0.0
var target_steer: float = 0.0
var is_braking: bool = false
var active_powerup: String = ""
var has_received_state: bool = false
var _time_since_packet: float = 0.0
var _visual_roll: float = 0.0
var _visual_pitch: float = 0.0
var _collision_hit_cd: float = 0.0

var visuals: Node3D
var wheel_pivots: Dictionary = {}
var steer_pivots: Dictionary = {}
var brake_mats: Array = []
var shield_mesh: MeshInstance3D
var nitro_glow: Node3D
var drift_particles: GPUParticles3D
var damage_smoke: GPUParticles3D
var driver_rig: Node3D = null
var name_label: Label3D
var hp_label: Label3D
var sticker_label: Label3D
var sticker_timer: float = 0.0


func setup(p_id: int, p_name: String, m_path: String, col: Color, spawn_xf: Transform3D) -> void:
	peer_id = p_id
	driver_name = p_name
	model_path = m_path
	paint_color = col
	global_transform = spawn_xf
	target_pos = spawn_xf.origin
	yaw_angle = spawn_xf.basis.get_euler().y
	target_yaw = yaw_angle

	var built := CarMeshFactory.build_car_visuals(paint_color, false, model_path)
	visuals = built["root"]
	wheel_pivots = built["wheel_pivots"]
	steer_pivots = built["steer_pivots"]
	brake_mats = built.get("brake_mats", [])
	shield_mesh = built["shield"]
	nitro_glow = built["nitro_glow"]
	drift_particles = built["drift_particles"]
	damage_smoke = built.get("damage_smoke") as GPUParticles3D
	driver_rig = built.get("driver_rig") as Node3D
	add_child(visuals)

	# Blur-style floating Driver Name + 5-segment glowing Health Bar (like "Natalya |||||")
	name_label = Label3D.new()
	name_label.text = driver_name
	name_label.position = Vector3(0.0, 2.28, 0.0)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.no_depth_test = true
	name_label.font_size = 42
	name_label.pixel_size = 0.0055
	name_label.outline_size = 10
	name_label.outline_modulate = Color(0.02, 0.04, 0.08, 0.92)
	name_label.modulate = Color(0.98, 0.99, 1.0)
	add_child(name_label)

	hp_label = Label3D.new()
	hp_label.text = "▮▮▮▮▮"
	hp_label.position = Vector3(0.0, 1.98, 0.0)
	hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_label.no_depth_test = true
	hp_label.font_size = 38
	hp_label.pixel_size = 0.0052
	hp_label.outline_size = 8
	hp_label.outline_modulate = Color(0.02, 0.06, 0.04, 0.92)
	hp_label.modulate = Color(0.18, 0.98, 0.38)
	add_child(hp_label)

	sticker_label = Label3D.new()
	sticker_label.text = ""
	sticker_label.position = Vector3(0.0, 2.68, 0.0)
	sticker_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sticker_label.no_depth_test = true
	sticker_label.font_size = 38
	sticker_label.pixel_size = 0.0052
	sticker_label.outline_size = 10
	sticker_label.modulate = Color(0.14, 0.90, 0.30)
	sticker_label.visible = false
	add_child(sticker_label)


func show_sticker_bubble(txt: String) -> void:
	if sticker_label:
		sticker_label.text = "[ %s ]" % txt.to_upper()
		sticker_label.visible = true
		sticker_timer = 2.8


func _update_blur_health_tag() -> void:
	if hp_label == null:
		return
	var segs := clampi(int(ceil(health / 20.0)), 0, 5)
	var filled := ""
	for i in range(5):
		filled += "▮" if i < segs else "▯"
	hp_label.text = filled
	if segs >= 4:
		hp_label.modulate = Color(0.18, 0.98, 0.38)
	elif segs >= 2:
		hp_label.modulate = Color(1.0, 0.78, 0.16)
	else:
		hp_label.modulate = Color(1.0, 0.22, 0.20)


func apply_network_state(st: Dictionary) -> void:
	var new_pos: Vector3 = st.get("pos", target_pos)
	target_yaw = float(st.get("yaw", target_yaw))
	forward_speed = float(st.get("speed", forward_speed))
	var v_raw: Variant = st.get("vel", null)
	if v_raw is Vector3:
		target_vel = v_raw as Vector3
	elif v_raw is Array and (v_raw as Array).size() >= 3:
		var va := v_raw as Array
		target_vel = Vector3(float(va[0]), float(va[1]), float(va[2]))
	else:
		target_vel = Vector3(-sin(target_yaw), 0.0, -cos(target_yaw)) * forward_speed

	# Half-RTT lead compensation using TRUE 3D velocity (stays accurate in drifts & corners!)
	var half_rtt_s := clampf(float(NetworkManager.online_ping_ms) * 0.0005, 0.0, 0.12) if NetworkManager.is_online_active else 0.012
	target_pos = new_pos + target_vel * half_rtt_s
	target_steer = float(st.get("steer", 0.0))
	is_braking = bool(st.get("braking", false))
	health = float(st.get("hp", health))
	active_powerup = str(st.get("pwr", ""))
	current_lap = int(st.get("lap", current_lap))
	_time_since_packet = 0.0
	_update_blur_health_tag()

	if shield_mesh:
		shield_mesh.visible = bool(st.get("shield", false))
	if nitro_glow:
		nitro_glow.visible = bool(st.get("nitro", false))
	if drift_particles:
		drift_particles.emitting = bool(st.get("drifting", false))
	if damage_smoke:
		damage_smoke.emitting = (health < 45.0)
	for bm in brake_mats:
		if bm is StandardMaterial3D:
			(bm as StandardMaterial3D).emission_energy_multiplier = 4.2 if is_braking else 1.4

	if not has_received_state:
		has_received_state = true
		global_position = target_pos
		yaw_angle = target_yaw


func _physics_process(delta: float) -> void:
	if _collision_hit_cd > 0.0:
		_collision_hit_cd -= delta
	if sticker_timer > 0.0:
		sticker_timer -= delta
		if sticker_timer <= 0.0 and sticker_label:
			sticker_label.visible = false
	if not has_received_state:
		return

	# Extrapolate along true 3D velocity between packets (capped at 0.35s so stale Wi-Fi spikes never fly off-track!)
	_time_since_packet += delta
	if _time_since_packet < 0.35 and target_vel.length_squared() > 0.15:
		target_pos += target_vel * delta

	var err_dist := global_position.distance_to(target_pos)
	if err_dist > 24.0:
		global_position = target_pos
		yaw_angle = target_yaw
	else:
		# Adaptive smoothing: tight & responsive close-up, silky smooth over minor Wi-Fi jitter
		var pos_alpha := clampf(delta * (18.0 if err_dist > 2.5 else 13.0), 0.0, 1.0)
		global_position = global_position.lerp(target_pos, pos_alpha)
		yaw_angle = lerp_angle(yaw_angle, target_yaw, clampf(delta * 15.0, 0.0, 1.0))

	# Realistic Blur chassis body-roll & brake dive!
	var want_roll := clampf(-target_steer * clampf(absf(forward_speed) / 26.0, 0.0, 1.0) * 0.095, -0.11, 0.11)
	var want_pitch := -0.032 if is_braking else (0.025 if (nitro_glow != null and nitro_glow.visible) else 0.0)
	_visual_roll = lerpf(_visual_roll, want_roll, clampf(delta * 10.0, 0.0, 1.0))
	_visual_pitch = lerpf(_visual_pitch, want_pitch, clampf(delta * 10.0, 0.0, 1.0))
	global_transform.basis = Basis.from_euler(Vector3(0.0, yaw_angle, 0.0))
	if visuals:
		visuals.rotation = Vector3(_visual_pitch, 0.0, _visual_roll)

	for k in steer_pivots.keys():
		(steer_pivots[k] as Node3D).rotation.y = target_steer * 0.38
	for k in wheel_pivots.keys():
		(wheel_pivots[k] as Node3D).rotate_x(-forward_speed * delta / 0.34)
	if driver_rig != null and driver_rig.has_method("update_driver"):
		driver_rig.call("update_driver", target_steer, clampf(absf(forward_speed) / 28.0, 0.1, 1.0), delta)


func get_planar_velocity() -> Vector3:
	if target_vel.length_squared() > 0.1:
		return Vector3(target_vel.x, 0.0, target_vel.z)
	var fwd := Vector3(-sin(yaw_angle), 0.0, -cos(yaw_angle)).normalized()
	return fwd * forward_speed


func apply_collision_response(_push: Vector3, impulse: Vector3, torque: float, intensity: float, _contact: Vector3, _rub: float) -> void:
	# Forward strong car-to-car door-banging impacts directly to the remote peer!
	if peer_id > 0 and intensity > 0.30 and _collision_hit_cd <= 0.0:
		_collision_hit_cd = 0.28
		var dmg := clampf(intensity * 9.0, 2.0, 16.0)
		NetworkManager.send_player_hit(peer_id, dmg, impulse * 0.85, torque * 0.65, 0.12)


func take_weapon_hit(dmg: float, impulse: Vector3, spin: float, stun: float) -> void:
	# Forward weapon hits (Shockwave, Lightning, Mine) directly to the remote peer so LAN combat is 100% real!
	if peer_id > 0:
		NetworkManager.send_player_hit(peer_id, dmg, impulse, spin, stun)
