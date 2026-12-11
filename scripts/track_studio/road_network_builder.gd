extends Node3D
class_name RoadNetworkBuilder

## LUZOR Real-World Track Studio — Road Network Builder
## Extrudes photorealistic multi-layer main road, 3D curbs & sidewalks,
## connected secondary neighborhood streets, police/race intersection barriers,
## and streetlamps from a track_manifest.json + Curve3D.

const ROAD_SHADER = preload("res://assets/shaders/road_photoreal_asphalt.gdshader")
const ASPHALT_DIFF = preload("res://assets/textures/pbr_2k/city_asphalt_diff.jpg")
const ASPHALT_NOR = preload("res://assets/textures/pbr_2k/city_asphalt_nor.jpg")
const ASPHALT_ROUGH = preload("res://assets/textures/pbr_2k/city_asphalt_rough.jpg")

const CONC_DIFF = preload("res://assets/textures/pbr/concrete_diff.jpg")
const CONC_NOR = preload("res://assets/textures/pbr/concrete_nor.jpg")
const CONC_ROUGH = preload("res://assets/textures/pbr/concrete_rough.jpg")

var main_road_mat: ShaderMaterial
var secondary_road_mat: ShaderMaterial
var night_lights: Array[Light3D] = []
var night_emissives: Array[StandardMaterial3D] = []
var secondary_junctions: Array[Dictionary] = []


func build_network(curve: Curve3D, manifest: Dictionary, wetness: float = 0.18, night_factor: float = 0.0) -> void:
	name = "RoadNetworkStudio"
	var road_w: float = float(manifest.get("road_width_m", 16.0))
	var sw_w: float = float(manifest.get("sidewalk_width_m", 4.2))
	var sec_roads: Array = manifest.get("secondary_roads", [])

	_init_road_materials(road_w, wetness)
	_build_ground_base()
	_build_main_road_and_sidewalks(curve, road_w, sw_w)
	_build_secondary_roads(curve, road_w, sw_w, sec_roads)
	_build_streetlights(curve, road_w, sec_roads, night_factor)


func apply_lighting_state(wetness: float, night_factor: float) -> void:
	if main_road_mat != null:
		main_road_mat.set_shader_parameter("wetness", wetness)
	if secondary_road_mat != null:
		secondary_road_mat.set_shader_parameter("wetness", wetness)
	for l in night_lights:
		if is_instance_valid(l):
			l.light_energy = night_factor * 24.0
	for em in night_emissives:
		if em != null:
			em.emission_energy_multiplier = 0.35 + night_factor * 3.8


func _init_road_materials(road_w: float, wetness: float) -> void:
	main_road_mat = ShaderMaterial.new()
	main_road_mat.shader = ROAD_SHADER
	main_road_mat.set_shader_parameter("albedo_tex", ASPHALT_DIFF)
	main_road_mat.set_shader_parameter("normal_tex", ASPHALT_NOR)
	main_road_mat.set_shader_parameter("roughness_tex", ASPHALT_ROUGH)
	main_road_mat.set_shader_parameter("road_width_m", road_w)
	main_road_mat.set_shader_parameter("tile_size_m", 3.4)
	main_road_mat.set_shader_parameter("wetness", wetness)
	main_road_mat.set_shader_parameter("enable_markings", true)
	main_road_mat.set_shader_parameter("enable_crosswalk", true)
	main_road_mat.set_shader_parameter("crosswalk_z_m", 48.0)

	secondary_road_mat = main_road_mat.duplicate() as ShaderMaterial
	secondary_road_mat.set_shader_parameter("road_width_m", 11.5)
	secondary_road_mat.set_shader_parameter("enable_crosswalk", true)
	secondary_road_mat.set_shader_parameter("crosswalk_z_m", 6.5)


func _build_ground_base() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "UrbanBaseGround"
	var gp := PlaneMesh.new()
	gp.size = Vector2(1800.0, 1800.0)
	ground.mesh = gp
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.24, 0.21, 0.17)
	gmat.roughness = 0.95
	gmat.metallic = 0.0
	ground.material_override = gmat
	ground.position = Vector3(140.0, -0.06, -40.0)
	add_child(ground)


func _build_main_road_and_sidewalks(curve: Curve3D, road_w: float, sw_w: float) -> void:
	var total_len := curve.get_baked_length()
	var step := 2.5
	var samples := int(ceil(total_len / step))
	var half_w := road_w * 0.5
	var curb_w := 0.30
	var curb_h := 0.18

	var st_road := SurfaceTool.new()
	st_road.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_conc := SurfaceTool.new()
	st_conc.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(samples):
		var s0 := (float(i) / float(samples)) * total_len
		var s1 := (float(i + 1) / float(samples)) * total_len
		var f0 := _sample_frame(curve, s0, total_len)
		var f1 := _sample_frame(curve, s1, total_len)
		var p0: Vector3 = f0["pos"]
		var r0: Vector3 = f0["right"]
		var p1: Vector3 = f1["pos"]
		var r1: Vector3 = f1["right"]

		# Main Asphalt Ribbon (metric UV.y = s0..s1)
		_add_quad_uv(
			st_road,
			p0 - r0 * half_w, Vector2(0.0, s0),
			p0 + r0 * half_w, Vector2(1.0, s0),
			p1 + r1 * half_w, Vector2(1.0, s1),
			p1 - r1 * half_w, Vector2(0.0, s1),
			Vector3.UP
		)

		# 3D Concrete Curbs + Raised Sidewalks on both sides
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var inner0 := p0 + r0 * (side * half_w)
			var inner1 := p1 + r1 * (side * half_w)
			var curb_top0 := p0 + r0 * (side * (half_w + curb_w)) + Vector3(0.0, curb_h, 0.0)
			var curb_top1 := p1 + r1 * (side * (half_w + curb_w)) + Vector3(0.0, curb_h, 0.0)
			var outer0 := p0 + r0 * (side * (half_w + curb_w + sw_w)) + Vector3(0.0, curb_h, 0.0)
			var outer1 := p1 + r1 * (side * (half_w + curb_w + sw_w)) + Vector3(0.0, curb_h, 0.0)

			# Curb vertical riser
			var riser_n := -r0 * side
			if side > 0.0:
				_add_quad_uv(st_conc, inner0, Vector2(0, s0 * 0.25), curb_top0, Vector2(0.2, s0 * 0.25), curb_top1, Vector2(0.2, s1 * 0.25), inner1, Vector2(0, s1 * 0.25), riser_n)
				_add_quad_uv(st_conc, curb_top0, Vector2(0, s0 * 0.25), outer0, Vector2(sw_w * 0.25, s0 * 0.25), outer1, Vector2(sw_w * 0.25, s1 * 0.25), curb_top1, Vector2(0, s1 * 0.25), Vector3.UP)
			else:
				_add_quad_uv(st_conc, curb_top0, Vector2(0.2, s0 * 0.25), inner0, Vector2(0, s0 * 0.25), inner1, Vector2(0, s1 * 0.25), curb_top1, Vector2(0.2, s1 * 0.25), riser_n)
				_add_quad_uv(st_conc, outer0, Vector2(sw_w * 0.25, s0 * 0.25), curb_top0, Vector2(0, s0 * 0.25), curb_top1, Vector2(0, s1 * 0.25), outer1, Vector2(sw_w * 0.25, s1 * 0.25), Vector3.UP)

	st_road.generate_tangents()
	var road_mi := MeshInstance3D.new()
	road_mi.name = "MainPhotorealRoad"
	road_mi.mesh = st_road.commit()
	road_mi.material_override = main_road_mat
	add_child(road_mi)

	var conc_mat := StandardMaterial3D.new()
	conc_mat.albedo_texture = CONC_DIFF
	conc_mat.normal_enabled = true
	conc_mat.normal_texture = CONC_NOR
	conc_mat.normal_scale = 0.8
	conc_mat.roughness_texture = CONC_ROUGH
	conc_mat.roughness = 0.88
	conc_mat.metallic = 0.0
	conc_mat.albedo_color = Color(0.75, 0.73, 0.69)

	st_conc.generate_tangents()
	var conc_mi := MeshInstance3D.new()
	conc_mi.name = "MainCurbsAndSidewalks"
	conc_mi.mesh = st_conc.commit()
	conc_mi.material_override = conc_mat
	add_child(conc_mi)


func _build_secondary_roads(curve: Curve3D, main_road_w: float, sw_w: float, sec_roads: Array) -> void:
	var total_len := curve.get_baked_length()
	var conc_mat := StandardMaterial3D.new()
	conc_mat.albedo_texture = CONC_DIFF
	conc_mat.normal_enabled = true
	conc_mat.normal_texture = CONC_NOR
	conc_mat.roughness = 0.88
	conc_mat.albedo_color = Color(0.72, 0.70, 0.66)
	conc_mat.uv1_triplanar = true
	conc_mat.uv1_scale = Vector3(0.35, 0.35, 0.35)

	var barrier_mat := StandardMaterial3D.new()
	barrier_mat.albedo_color = Color(0.92, 0.94, 0.96)
	barrier_mat.roughness = 0.35

	var police_stripe_mat := StandardMaterial3D.new()
	police_stripe_mat.albedo_color = Color(0.08, 0.32, 0.88)
	police_stripe_mat.emission_enabled = true
	police_stripe_mat.emission = Color(0.10, 0.45, 1.0)
	police_stripe_mat.emission_energy_multiplier = 0.6
	night_emissives.append(police_stripe_mat)

	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.albedo_color = Color(0.96, 0.16, 0.14)
	beacon_mat.emission_enabled = true
	beacon_mat.emission = Color(1.0, 0.18, 0.14)
	beacon_mat.emission_energy_multiplier = 1.6
	night_emissives.append(beacon_mat)

	for sr in sec_roads:
		var s_frac: float = float(sr.get("s_frac", 0.1))
		var side: float = float(sr.get("side", 1.0))
		var angle_deg: float = float(sr.get("angle_deg", 90.0))
		var sec_w: float = float(sr.get("width_m", 11.5))
		var sec_len: float = float(sr.get("length_m", 75.0))
		var s_name: String = str(sr.get("name", "Rue Secondaire"))

		var f := _sample_frame(curve, s_frac * total_len, total_len)
		var pos: Vector3 = f["pos"]
		var fwd: Vector3 = f["fwd"]
		var right: Vector3 = f["right"]

		# Direction extending outward from main road edge
		var branch_dir := fwd.rotated(Vector3.UP, deg_to_rad(-angle_deg)).normalized()
		if branch_dir.dot(right * side) < 0.25:
			branch_dir = (right * side).normalized()
		var branch_right := branch_dir.cross(Vector3.UP).normalized()
		var start_origin := pos + right * (side * (main_road_w * 0.5 - 1.2)) + Vector3(0.0, 0.015, 0.0)

		var j_root := Node3D.new()
		j_root.name = "SecondaryRoad_" + s_name.replace(" ", "_")
		add_child(j_root)

		# Secondary road asphalt mesh (metric UV)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var hw := sec_w * 0.5
		var segs := 10
		for k in range(segs):
			var d0 := (float(k) / float(segs)) * sec_len
			var d1 := (float(k + 1) / float(segs)) * sec_len
			var c0 := start_origin + branch_dir * d0
			var c1 := start_origin + branch_dir * d1
			_add_quad_uv(
				st,
				c0 - branch_right * hw, Vector2(0.0, d0),
				c0 + branch_right * hw, Vector2(1.0, d0),
				c1 + branch_right * hw, Vector2(1.0, d1),
				c1 - branch_right * hw, Vector2(0.0, d1),
				Vector3.UP
			)
		st.generate_tangents()
		var smi := MeshInstance3D.new()
		smi.mesh = st.commit()
		smi.material_override = secondary_road_mat
		j_root.add_child(smi)

		# Sidewalks flanking secondary street
		for s2_v in [-1.0, 1.0]:
			var s2: float = float(s2_v)
			var sw_mesh := MeshInstance3D.new()
			var sw_box := BoxMesh.new()
			sw_box.size = Vector3(2.8, 0.16, sec_len - 4.0)
			sw_mesh.mesh = sw_box
			sw_mesh.material_override = conc_mat
			var sw_center := start_origin + branch_dir * (sec_len * 0.5 + 2.0) + branch_right * (s2 * (hw + 1.4)) + Vector3(0.0, 0.08, 0.0)
			sw_mesh.look_at_from_position(sw_center, sw_center + branch_dir, Vector3.UP)
			j_root.add_child(sw_mesh)

		# Police / Race safety barrier closing the side street cleanly at the junction edge
		if bool(sr.get("police_barrier", true)):
			var bar_pos := start_origin + branch_dir * (sw_w + 1.4)
			var bar_root := Node3D.new()
			bar_root.look_at_from_position(bar_pos, bar_pos + branch_dir, Vector3.UP)
			j_root.add_child(bar_root)

			var b_body := MeshInstance3D.new()
			var b_box := BoxMesh.new()
			b_box.size = Vector3(sec_w - 0.6, 0.92, 0.42)
			b_body.mesh = b_box
			b_body.material_override = barrier_mat
			b_body.position = Vector3(0.0, 0.46, 0.0)
			bar_root.add_child(b_body)

			var b_stripe := MeshInstance3D.new()
			var bs_box := BoxMesh.new()
			bs_box.size = Vector3(sec_w - 0.5, 0.24, 0.45)
			b_stripe.mesh = bs_box
			b_stripe.material_override = police_stripe_mat
			b_stripe.position = Vector3(0.0, 0.58, 0.0)
			bar_root.add_child(b_stripe)

			# Flashing hazard beacons at each end of the barrier
			for bx_v in [-sec_w * 0.42, 0.0, sec_w * 0.42]:
				var bx: float = float(bx_v)
				var bcn := MeshInstance3D.new()
				var bc_cyl := CylinderMesh.new()
				bc_cyl.top_radius = 0.11
				bc_cyl.bottom_radius = 0.13
				bc_cyl.height = 0.22
				bcn.mesh = bc_cyl
				bcn.material_override = beacon_mat
				bcn.position = Vector3(bx, 1.03, 0.0)
				bar_root.add_child(bcn)

			# Crisp street sign above barrier
			var lbl := Label3D.new()
			lbl.text = "POLICE • %s" % s_name.to_upper()
			lbl.font_size = 42
			lbl.pixel_size = 0.008
			lbl.modulate = Color(0.96, 0.98, 1.0)
			lbl.outline_size = 6
			lbl.outline_modulate = Color(0.04, 0.06, 0.12)
			lbl.position = Vector3(0.0, 1.38, -0.25)
			lbl.rotation_degrees.y = 180.0
			bar_root.add_child(lbl)

		# Record junction metadata for UrbanDistrictBuilder & PreRaceDirector (Étape 3)
		secondary_junctions.append({
			"name": s_name,
			"s_frac": s_frac,
			"side": side,
			"origin": start_origin,
			"dir": branch_dir,
			"right": branch_right,
			"width": sec_w,
			"length": sec_len,
		})


func _build_streetlights(curve: Curve3D, road_w: float, sec_roads: Array, night_factor: float) -> void:
	var total_len := curve.get_baked_length()
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.24, 0.26, 0.29)
	pole_mat.metallic = 0.80
	pole_mat.roughness = 0.36

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.94, 0.80)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.86, 0.60)
	lamp_mat.emission_energy_multiplier = 0.35 + night_factor * 3.8
	night_emissives.append(lamp_mat)

	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.08
	pole_mesh.bottom_radius = 0.13
	pole_mesh.height = 7.4

	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(1.85, 0.10, 0.10)

	var lamp_mesh := BoxMesh.new()
	lamp_mesh.size = Vector3(0.55, 0.12, 0.26)

	var half_w := road_w * 0.5
	var spacing := 30.0
	var count := int(total_len / spacing)
	var spot_budget := 0

	for i in range(count):
		var s := float(i) * spacing
		var s_frac := s / total_len
		var f := _sample_frame(curve, s, total_len)
		var pos: Vector3 = f["pos"]
		var fwd: Vector3 = f["fwd"]
		var right: Vector3 = f["right"]

		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			# Skip lamp if sitting inside a secondary road opening
			if _is_near_secondary_opening(s_frac, side, sec_roads, 0.022):
				continue
			var base_p := pos + right * (side * (half_w + 0.72)) + Vector3(0.0, 0.18, 0.0)
			var l_root := Node3D.new()
			l_root.look_at_from_position(base_p, base_p + fwd, Vector3.UP)
			add_child(l_root)

			var pole := MeshInstance3D.new()
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = Vector3(0.0, 3.7, 0.0)
			l_root.add_child(pole)

			var arm := MeshInstance3D.new()
			arm.mesh = arm_mesh
			arm.material_override = pole_mat
			arm.position = Vector3(-side * 0.9, 7.35, 0.0)
			l_root.add_child(arm)

			var lamp := MeshInstance3D.new()
			lamp.mesh = lamp_mesh
			lamp.material_override = lamp_mat
			lamp.position = Vector3(-side * 1.72, 7.26, 0.0)
			l_root.add_child(lamp)

			# Place real SpotLights every 3rd lamp on alternating sides (keeps FPS silky on modest PCs!)
			if i % 3 == 0 and ((i + (0 if side > 0 else 1)) % 2 == 0) and spot_budget < 24:
				var spot := SpotLight3D.new()
				spot.position = Vector3(-side * 1.72, 7.10, 0.0)
				spot.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
				spot.light_color = Color(1.0, 0.84, 0.56)
				spot.light_energy = night_factor * 24.0
				spot.spot_range = 24.0
				spot.spot_angle = 65.0
				spot.spot_attenuation = 1.35
				spot.shadow_enabled = false
				l_root.add_child(spot)
				night_lights.append(spot)
				spot_budget += 1


func _is_near_secondary_opening(s_frac: float, side: float, sec_roads: Array, tol: float) -> bool:
	for sr in sec_roads:
		if signf(float(sr.get("side", 1.0))) != signf(side):
			continue
		var d := absf(s_frac - float(sr.get("s_frac", 0.0)))
		d = minf(d, 1.0 - d)
		if d < tol:
			return true
	return false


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


func _add_quad_uv(
	st: SurfaceTool,
	p0: Vector3, uv0: Vector2,
	p1: Vector3, uv1: Vector2,
	p2: Vector3, uv2: Vector2,
	p3: Vector3, uv3: Vector2,
	n: Vector3
) -> void:
	# Godot front-face winding is clockwise when viewed from outside (+n)
	var cross_n := (p1 - p0).cross(p2 - p0)
	if cross_n.dot(n) >= 0.0:
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)

		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	else:
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)

		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
