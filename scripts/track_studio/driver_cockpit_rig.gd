extends Node3D
class_name DriverCockpitRig

## LUZOR 3D Driver, Animated Hands & Sport Steering Cockpit Rig
## Visible from outside through tinted glass AND from inside in COCKPIT camera mode.
## Steering wheel + driver hands rotate dynamically with steering input.

var steering_pivot: Node3D
var head_node: Node3D
var torso_node: Node3D
var left_upper_arm: Node3D
var right_upper_arm: Node3D
var left_hand_anchor: Node3D
var right_hand_anchor: Node3D
var rpm_leds: Array[StandardMaterial3D] = []

var _current_steer: float = 0.0
var _cockpit_active: bool = false


func _ready() -> void:
	name = "DriverCockpitRig"
	_build_dashboard_and_wheel()
	_build_driver_body_and_hands()


func _build_dashboard_and_wheel() -> void:
	# Left-hand drive cabin layout (Cameroon / Douala standard: driver at x = -0.37)
	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = Color(0.055, 0.06, 0.07)
	dash_mat.roughness = 0.78
	dash_mat.metallic = 0.05

	var carbon_mat := StandardMaterial3D.new()
	carbon_mat.albedo_color = Color(0.08, 0.09, 0.105)
	carbon_mat.roughness = 0.36
	carbon_mat.metallic = 0.35

	var leather_mat := StandardMaterial3D.new()
	leather_mat.albedo_color = Color(0.07, 0.072, 0.078)
	leather_mat.roughness = 0.62

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = Color(0.13, 0.90, 0.29)
	accent_mat.emission_enabled = true
	accent_mat.emission = Color(0.13, 0.90, 0.29)
	accent_mat.emission_energy_multiplier = 1.8

	# Compact slim digital instrument cluster (fits cleanly on top of sport_car.glb's real dashboard!)
	var cowl := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.32, 0.055, 0.06)
	cowl.mesh = cm
	cowl.material_override = dash_mat
	cowl.position = Vector3(-0.37, 0.80, -0.48)
	add_child(cowl)

	# Digital RPM LED strip inside instrument hood
	for i in range(7):
		var lm := StandardMaterial3D.new()
		var col := Color(0.13, 0.90, 0.29) if i < 4 else (Color(0.96, 0.72, 0.12) if i < 6 else Color(0.95, 0.16, 0.14))
		lm.albedo_color = col
		lm.emission_enabled = true
		lm.emission = col
		lm.emission_energy_multiplier = 1.4
		rpm_leds.append(lm)

		var led := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(0.024, 0.012, 0.008)
		led.mesh = lb
		led.material_override = lm
		led.position = Vector3(-0.46 + float(i) * 0.030, 0.812, -0.445)
		add_child(led)

	# Steering column
	var col_mesh := MeshInstance3D.new()
	var col_cyl := CylinderMesh.new()
	col_cyl.top_radius = 0.032
	col_cyl.bottom_radius = 0.036
	col_cyl.height = 0.28
	col_mesh.mesh = col_cyl
	col_mesh.material_override = carbon_mat
	col_mesh.position = Vector3(-0.37, 0.77, -0.45)
	col_mesh.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	add_child(col_mesh)

	# Rotating Steering Wheel Pivot
	steering_pivot = Node3D.new()
	steering_pivot.name = "SteeringWheelPivot"
	steering_pivot.position = Vector3(-0.37, 0.81, -0.33)
	steering_pivot.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	add_child(steering_pivot)

	# Wheel rim (TorusMesh)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.138
	torus.outer_radius = 0.168
	torus.rings = 24
	torus.ring_segments = 12
	rim.mesh = torus
	rim.material_override = leather_mat
	rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	steering_pivot.add_child(rim)

	# Top-center racing marker (Electric Green)
	var marker := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.022, 0.034, 0.034)
	marker.mesh = mm
	marker.material_override = accent_mat
	marker.position = Vector3(0.0, 0.153, 0.0)
	steering_pivot.add_child(marker)

	# Hub + 3 spokes
	var hub := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.048
	hc.bottom_radius = 0.052
	hc.height = 0.035
	hub.mesh = hc
	hub.material_override = carbon_mat
	hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	steering_pivot.add_child(hub)

	for angle_deg in [0.0, 180.0, -90.0]:
		var spoke := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.145, 0.024, 0.016)
		spoke.mesh = sb
		spoke.material_override = carbon_mat
		var rad := deg_to_rad(float(angle_deg))
		spoke.position = Vector3(cos(rad) * 0.072, sin(rad) * 0.072, 0.0)
		spoke.rotation.z = rad
		steering_pivot.add_child(spoke)

	# Gloved Hand Anchors on the wheel at 9 o'clock and 3 o'clock
	var glove_mat := StandardMaterial3D.new()
	glove_mat.albedo_color = Color(0.09, 0.095, 0.11)
	glove_mat.roughness = 0.58

	var glove_trim := StandardMaterial3D.new()
	glove_trim.albedo_color = Color(0.13, 0.90, 0.29)
	glove_trim.roughness = 0.45

	left_hand_anchor = _make_gloved_hand(-1.0, glove_mat, glove_trim)
	left_hand_anchor.position = Vector3(-0.152, 0.01, 0.012)
	steering_pivot.add_child(left_hand_anchor)

	right_hand_anchor = _make_gloved_hand(1.0, glove_mat, glove_trim)
	right_hand_anchor.position = Vector3(0.152, 0.01, 0.012)
	steering_pivot.add_child(right_hand_anchor)


func _make_gloved_hand(side: float, glove_mat: StandardMaterial3D, trim_mat: StandardMaterial3D) -> Node3D:
	var h := Node3D.new()
	# Palm gripping the rim
	var palm := MeshInstance3D.new()
	var pm := CapsuleMesh.new()
	pm.radius = 0.028
	pm.height = 0.088
	palm.mesh = pm
	palm.material_override = glove_mat
	palm.rotation_degrees = Vector3(12.0, 0.0, side * 12.0)
	h.add_child(palm)

	# Thumb tucked inside wheel
	var thumb := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.013
	tm.height = 0.048
	thumb.mesh = tm
	thumb.material_override = glove_mat
	thumb.position = Vector3(-side * 0.022, 0.024, 0.014)
	thumb.rotation_degrees = Vector3(0.0, 0.0, side * 52.0)
	h.add_child(thumb)

	# Racing glove wrist cuff accent
	var cuff := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.028
	cm.bottom_radius = 0.032
	cm.height = 0.045
	cuff.mesh = cm
	cuff.material_override = trim_mat
	cuff.position = Vector3(side * 0.012, -0.025, 0.048)
	cuff.rotation_degrees = Vector3(76.0, side * -12.0, 0.0)
	h.add_child(cuff)

	return h


func _build_driver_body_and_hands() -> void:
	var suit_mat := StandardMaterial3D.new()
	suit_mat.albedo_color = Color(0.11, 0.12, 0.145)
	suit_mat.roughness = 0.72

	var helmet_mat := StandardMaterial3D.new()
	helmet_mat.albedo_color = Color(0.10, 0.11, 0.13)
	helmet_mat.metallic = 0.35
	helmet_mat.roughness = 0.16
	helmet_mat.clearcoat_enabled = true
	helmet_mat.clearcoat = 1.0

	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color(0.03, 0.05, 0.08)
	visor_mat.metallic = 0.85
	visor_mat.roughness = 0.06

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.13, 0.90, 0.29)
	stripe_mat.roughness = 0.3

	# Torso seated behind steering wheel
	torso_node = Node3D.new()
	torso_node.name = "DriverTorso"
	torso_node.position = Vector3(-0.37, 0.72, 0.14)
	add_child(torso_node)

	var chest := MeshInstance3D.new()
	var chm := CapsuleMesh.new()
	chm.radius = 0.155
	chm.height = 0.46
	chest.mesh = chm
	chest.material_override = suit_mat
	chest.rotation_degrees = Vector3(14.0, 0.0, 0.0)
	torso_node.add_child(chest)

	# Racing Helmet + Visor (seated cleanly under roofline; hidden when camera is in COCKPIT mode)
	head_node = Node3D.new()
	head_node.name = "DriverHelmet"
	head_node.position = Vector3(-0.37, 0.95, 0.15)
	add_child(head_node)

	var helmet := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.125
	hm.height = 0.26
	helmet.mesh = hm
	helmet.material_override = helmet_mat
	head_node.add_child(helmet)

	var visor := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.19, 0.075, 0.09)
	visor.mesh = vm
	visor.material_override = visor_mat
	visor.position = Vector3(0.0, 0.005, -0.092)
	head_node.add_child(visor)

	var stripe := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.032, 0.025, 0.22)
	stripe.mesh = sm
	stripe.material_override = stripe_mat
	stripe.position = Vector3(0.0, 0.12, 0.0)
	head_node.add_child(stripe)

	# Articulated Forearms connecting shoulders to the moving wheel hand anchors
	left_upper_arm = _make_arm_segment(suit_mat)
	left_upper_arm.position = Vector3(-0.54, 0.84, 0.08)
	add_child(left_upper_arm)

	right_upper_arm = _make_arm_segment(suit_mat)
	right_upper_arm.position = Vector3(-0.20, 0.84, 0.08)
	add_child(right_upper_arm)

	_update_arm_aim()


func _make_arm_segment(mat: StandardMaterial3D) -> Node3D:
	var pivot := Node3D.new()
	var limb := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.038
	cap.height = 0.44
	limb.mesh = cap
	limb.material_override = mat
	# Extend along -Z from shoulder toward steering wheel
	limb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	limb.position = Vector3(0.0, 0.0, -0.21)
	pivot.add_child(limb)
	return pivot


func set_cockpit_camera_active(active: bool) -> void:
	_cockpit_active = active
	if head_node != null:
		head_node.visible = not active
	if torso_node != null:
		torso_node.visible = not active


func update_driver(steer_norm: float, rpm_norm: float, delta: float) -> void:
	_current_steer = lerpf(_current_steer, clampf(steer_norm, -1.0, 1.0), minf(1.0, delta * 14.0))
	if steering_pivot != null:
		# Left steer (+1) rotates wheel counter-clockwise (+Z)
		steering_pivot.rotation.z = _current_steer * deg_to_rad(58.0)
	_update_arm_aim()

	# Slight natural head turn into corners when viewed from outside
	if head_node != null and head_node.visible:
		head_node.rotation.y = _current_steer * deg_to_rad(14.0)

	# Live dashboard RPM LEDs
	var active_leds := int(round(clampf(rpm_norm, 0.0, 1.0) * float(rpm_leds.size())))
	for i in range(rpm_leds.size()):
		rpm_leds[i].emission_energy_multiplier = 2.6 if i < active_leds else 0.12


func _update_arm_aim() -> void:
	if left_upper_arm != null and left_hand_anchor != null and left_upper_arm.is_inside_tree():
		var target_l := left_hand_anchor.global_position
		if target_l.distance_squared_to(left_upper_arm.global_position) > 0.001:
			left_upper_arm.look_at(target_l, Vector3.UP)
	if right_upper_arm != null and right_hand_anchor != null and right_upper_arm.is_inside_tree():
		var target_r := right_hand_anchor.global_position
		if target_r.distance_squared_to(right_upper_arm.global_position) > 0.001:
			right_upper_arm.look_at(target_r, Vector3.UP)
