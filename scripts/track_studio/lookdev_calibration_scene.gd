extends Node3D

## LUZOR PBR & Lighting Look-Dev Calibration Scene
## Validates physical asphalt + crisp markings, 3D curbs/sidewalks, realistic urban facades,
## automotive clearcoat reflections, ReflectionProbe IBL, and photographic camera lenses.
##
## Interactive keys:
##   1 / 2 / 3 : Switch lighting preset (Douala Day / Golden Hour / Night Wet)
##   C         : Cycle photographic camera lenses (35mm Hero / 85mm Street / 28mm Asphalt / 50mm Facade)
##   W         : Toggle dry / wet asphalt
##   B         : Toggle PBR calibration spheres
##
## Automated capture mode:
##   godot --path . res://scenes/lookdev_pbr_calibration.tscn -- --capture-lookdev=<output_dir>

const LookdevEnv = preload("res://scripts/track_studio/lookdev_environment.gd")
const CarFactory = preload("res://scripts/car_mesh_factory.gd")
const ROAD_SHADER = preload("res://assets/shaders/road_photoreal_asphalt.gdshader")
const CAR_PAINT_SHADER = preload("res://assets/shaders/car_paint_aaa.gdshader")

const ASPHALT_DIFF = preload("res://assets/textures/pbr_2k/city_asphalt_diff.jpg")
const ASPHALT_NOR = preload("res://assets/textures/pbr_2k/city_asphalt_nor.jpg")
const ASPHALT_ROUGH = preload("res://assets/textures/pbr_2k/city_asphalt_rough.jpg")

const CONC_DIFF = preload("res://assets/textures/pbr/concrete_diff.jpg")
const CONC_NOR = preload("res://assets/textures/pbr/concrete_nor.jpg")
const CONC_ROUGH = preload("res://assets/textures/pbr/concrete_rough.jpg")

const METAL_DIFF = preload("res://assets/textures/pbr_2k/corrugated_metal_diff.jpg")
const METAL_NOR = preload("res://assets/textures/pbr_2k/corrugated_metal_nor.jpg")
const METAL_ROUGH = preload("res://assets/textures/pbr_2k/corrugated_metal_rough.jpg")

const ROAD_WIDTH := 14.0
const ROAD_LENGTH := 110.0

var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _camera: Camera3D
var _road_mat: ShaderMaterial
var _night_lights: Array[Light3D] = []
var _night_emissive_mats: Array[StandardMaterial3D] = []
var _calib_rig: Node3D
var _hud_label: Label
var _refl_probe: ReflectionProbe
var _hero_car: Node3D
var _hero_driver_rig: Node3D

var _current_preset: String = "DOUALA_DAY"
var _camera_idx: int = 0
var _capture_dir: String = ""

const CAMERA_SHOTS := [
	{
		"name": "01_hero_35mm",
		"label": "35mm Automotive Hero",
		"pos": Vector3(-5.2, 1.48, 22.8),
		"target": Vector3(1.8, 0.92, 11.2),
		"fov": 42.0,
	},
	{
		"name": "02_road_closeup_28mm",
		"label": "28mm Asphalt, Markings & Curb",
		"pos": Vector3(-2.6, 1.05, 19.8),
		"target": Vector3(2.4, 0.12, 13.5),
		"fov": 50.0,
	},
	{
		"name": "03_telephoto_85mm",
		"label": "85mm Street Compression",
		"pos": Vector3(4.6, 1.85, 31.5),
		"target": Vector3(-0.5, 1.25, 6.0),
		"fov": 24.0,
	},
	{
		"name": "04_facade_50mm",
		"label": "50mm Facade & PBR Spheres",
		"pos": Vector3(-3.8, 2.2, 18.2),
		"target": Vector3(9.5, 2.8, 10.0),
		"fov": 38.0,
	},
	{
		"name": "05_cockpit_hands",
		"label": "Cockpit Intérieur & Mains sur Volant",
		"pos": Vector3(2.43, 1.04, 11.68),
		"target": Vector3(2.43, 0.86, 8.2),
		"fov": 58.0,
	}
]


func _ready() -> void:
	# Enable crisp MSAA 4x + Anisotropic filtering on desktop viewport
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().use_taa = false
	get_viewport().scaling_3d_scale = 1.0

	_build_environment_and_lights()
	_build_road_and_sidewalks()
	_build_urban_street_facades()
	_build_street_furniture()
	_build_hero_vehicles()
	_build_pbr_calibration_rig()
	_build_camera_and_hud()

	_apply_preset("DOUALA_DAY")
	_apply_camera(0)

	# Check CLI capture flag
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-lookdev="):
			_capture_dir = arg.split("=", false, 1)[1]
			break
	if _capture_dir != "":
		call_deferred("_run_automated_capture")


func _build_environment_and_lights() -> void:
	_world_env = WorldEnvironment.new()
	_world_env.name = "LookdevWorldEnvironment"
	add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.name = "LookdevSun"
	add_child(_sun)

	# Street ReflectionProbe so metallic car paint & storefront glass reflect real buildings & asphalt
	_refl_probe = ReflectionProbe.new()
	_refl_probe.name = "StreetReflectionProbe"
	_refl_probe.position = Vector3(0.0, 4.5, 10.0)
	_refl_probe.size = Vector3(42.0, 18.0, 90.0)
	_refl_probe.box_projection = true
	_refl_probe.interior = false
	_refl_probe.intensity = 1.0
	_refl_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(_refl_probe)


func _build_road_and_sidewalks() -> void:
	# 1. Multi-layer Photorealistic Asphalt Road with metric UV.y
	_road_mat = ShaderMaterial.new()
	_road_mat.shader = ROAD_SHADER
	_road_mat.set_shader_parameter("albedo_tex", ASPHALT_DIFF)
	_road_mat.set_shader_parameter("normal_tex", ASPHALT_NOR)
	_road_mat.set_shader_parameter("roughness_tex", ASPHALT_ROUGH)
	_road_mat.set_shader_parameter("road_width_m", ROAD_WIDTH)
	_road_mat.set_shader_parameter("tile_size_m", 3.4)
	_road_mat.set_shader_parameter("crosswalk_z_m", 16.5)
	_road_mat.set_shader_parameter("enable_crosswalk", true)
	_road_mat.set_shader_parameter("enable_markings", true)

	var road_mesh := _create_metric_road_mesh(ROAD_WIDTH, ROAD_LENGTH)
	var road_node := MeshInstance3D.new()
	road_node.name = "PhotorealRoad"
	road_node.mesh = road_mesh
	road_node.material_override = _road_mat
	add_child(road_node)

	# 2. 3D Concrete Curbs, Drainage Gutters & Raised Sidewalks (both sides)
	var conc_mat := StandardMaterial3D.new()
	conc_mat.albedo_texture = CONC_DIFF
	conc_mat.normal_enabled = true
	conc_mat.normal_texture = CONC_NOR
	conc_mat.normal_scale = 0.85
	conc_mat.roughness_texture = CONC_ROUGH
	conc_mat.roughness = 0.88
	conc_mat.metallic = 0.0
	conc_mat.albedo_color = Color(0.78, 0.76, 0.72)
	conc_mat.uv1_triplanar = true
	conc_mat.uv1_scale = Vector3(0.35, 0.35, 0.35)

	var curb_mat := conc_mat.duplicate() as StandardMaterial3D
	curb_mat.albedo_color = Color(0.68, 0.66, 0.62)

	var half_w := ROAD_WIDTH * 0.5
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		# Curb block (beveled look with concrete slab 0.18m high, 0.28m wide)
		var curb := MeshInstance3D.new()
		var curb_box := BoxMesh.new()
		curb_box.size = Vector3(0.28, 0.18, ROAD_LENGTH)
		curb.mesh = curb_box
		curb.material_override = curb_mat
		curb.position = Vector3(side * (half_w + 0.14), 0.09, ROAD_LENGTH * 0.5 - 20.0)
		add_child(curb)

		# Raised sidewalk (4.5m wide)
		var sw := MeshInstance3D.new()
		var sw_box := BoxMesh.new()
		sw_box.size = Vector3(4.5, 0.16, ROAD_LENGTH)
		sw.mesh = sw_box
		sw.material_override = conc_mat
		sw.position = Vector3(side * (half_w + 0.28 + 2.25), 0.08, ROAD_LENGTH * 0.5 - 20.0)
		add_child(sw)

	# 3. Storm drain grates embedded along the gutter (micro-detail)
	var grate_mat := StandardMaterial3D.new()
	grate_mat.albedo_color = Color(0.14, 0.15, 0.16)
	grate_mat.metallic = 0.85
	grate_mat.roughness = 0.42
	for z_pos_v in [4.0, 19.0, 34.0]:
		var z_pos: float = float(z_pos_v)
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var grate := MeshInstance3D.new()
			var gb := BoxMesh.new()
			gb.size = Vector3(0.45, 0.02, 0.72)
			grate.mesh = gb
			grate.material_override = grate_mat
			grate.position = Vector3(side * (half_w - 0.26), 0.008, z_pos)
			add_child(grate)

	# 4. Ground plane under entire street so no horizon void
	var ground := MeshInstance3D.new()
	var gp := PlaneMesh.new()
	gp.size = Vector2(260.0, 260.0)
	ground.mesh = gp
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.22, 0.20, 0.18)
	gmat.roughness = 0.94
	ground.material_override = gmat
	ground.position = Vector3(0.0, -0.02, 20.0)
	add_child(ground)


func _create_metric_road_mesh(width: float, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var z_start := -20.0
	var z_end := length - 20.0
	var segs := 40
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var z0 := lerpf(z_start, z_end, t0)
		var z1 := lerpf(z_start, z_end, t1)
		var v0 := Vector3(-hw, 0.0, z0)
		var v1 := Vector3(hw, 0.0, z0)
		var v2 := Vector3(hw, 0.0, z1)
		var v3 := Vector3(-hw, 0.0, z1)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, z0))
		st.add_vertex(v0)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1.0, z0))
		st.add_vertex(v1)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1.0, z1))
		st.add_vertex(v2)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, z0))
		st.add_vertex(v0)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1.0, z1))
		st.add_vertex(v2)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, z1))
		st.add_vertex(v3)
	st.generate_tangents()
	return st.commit()


func _build_urban_street_facades() -> void:
	# Multi-story Douala-inspired commercial street blocks on both sides
	var wall_colors := [
		Color(0.84, 0.79, 0.71), # Warm plaster cream
		Color(0.72, 0.74, 0.76), # Concrete grey
		Color(0.82, 0.68, 0.54), # Ochre terracotta
		Color(0.24, 0.27, 0.31), # Modern dark graphite office
	]
	var sign_configs := [
		{"title": "NDOKOTI MOTORS", "bg": Color(0.06, 0.10, 0.14), "accent": Color(0.13, 0.90, 0.29)},
		{"title": "NELSIUS EXPRESS", "bg": Color(0.10, 0.11, 0.15), "accent": Color(0.95, 0.65, 0.12)},
		{"title": "PHARMACIE DU CARREFOUR", "bg": Color(0.04, 0.18, 0.10), "accent": Color(0.18, 0.92, 0.42)},
		{"title": "BANQUE ATLANTIQUE", "bg": Color(0.08, 0.12, 0.22), "accent": Color(0.95, 0.85, 0.35)},
	]

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.08, 0.12, 0.16)
	glass_mat.metallic = 0.08
	glass_mat.roughness = 0.06
	glass_mat.clearcoat_enabled = true
	glass_mat.clearcoat = 0.9

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_texture = METAL_DIFF
	metal_mat.normal_enabled = true
	metal_mat.normal_texture = METAL_NOR
	metal_mat.roughness_texture = METAL_ROUGH
	metal_mat.metallic = 0.72
	metal_mat.roughness = 0.45
	metal_mat.uv1_triplanar = true
	metal_mat.uv1_scale = Vector3(0.5, 0.5, 0.5)

	var dark_frame_mat := StandardMaterial3D.new()
	dark_frame_mat.albedo_color = Color(0.11, 0.12, 0.14)
	dark_frame_mat.metallic = 0.65
	dark_frame_mat.roughness = 0.38

	var half_w := ROAD_WIDTH * 0.5
	var bldg_x := half_w + 4.8

	for side_idx in range(2):
		var side := 1.0 if side_idx == 0 else -1.0
		var z_cursor := -10.0
		for i in range(6):
			var bw := 12.5
			var bd := 9.0
			var floors := 2 + ((i + side_idx) % 3)
			var bh := 4.0 + float(floors) * 3.2
			var cx := side * (bldg_x + bd * 0.5)
			var cz := z_cursor + bw * 0.5
			z_cursor += bw + 1.4

			var root := Node3D.new()
			root.position = Vector3(cx, 0.16, cz)
			add_child(root)

			# Main building concrete body
			var body_mat := StandardMaterial3D.new()
			body_mat.albedo_texture = CONC_DIFF
			body_mat.normal_enabled = true
			body_mat.normal_texture = CONC_NOR
			body_mat.normal_scale = 0.65
			body_mat.roughness_texture = CONC_ROUGH
			body_mat.roughness = 0.86
			body_mat.metallic = 0.0
			body_mat.albedo_color = wall_colors[(i + side_idx * 2) % wall_colors.size()]
			body_mat.uv1_triplanar = true
			body_mat.uv1_scale = Vector3(0.25, 0.25, 0.25)

			var body := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(bd, bh, bw)
			body.mesh = bm
			body.material_override = body_mat
			body.position = Vector3(0.0, bh * 0.5, 0.0)
			root.add_child(body)

			var face_x := -side * (bd * 0.5)

			# Recessed ground-floor storefront glass + dark aluminum frame + columns
			var storefront := MeshInstance3D.new()
			var sfm := BoxMesh.new()
			sfm.size = Vector3(0.08, 3.2, bw - 0.8)
			storefront.mesh = sfm
			storefront.material_override = glass_mat
			storefront.position = Vector3(face_x - side * 0.05, 1.65, 0.0)
			root.add_child(storefront)

			# Structural pillars framing the shopfront
			for p_idx in range(-2, 3):
				var pil := MeshInstance3D.new()
				var pm := BoxMesh.new()
				pm.size = Vector3(0.42, 3.6, 0.42)
				pil.mesh = pm
				pil.material_override = body_mat
				pil.position = Vector3(face_x - side * 0.15, 1.8, float(p_idx) * (bw * 0.22))
				root.add_child(pil)

			# Corrugated metal commercial awning over sidewalk (signature Douala detail!)
			var awning := MeshInstance3D.new()
			var awm := BoxMesh.new()
			awm.size = Vector3(1.85, 0.12, bw - 0.4)
			awning.mesh = awm
			awning.material_override = metal_mat
			awning.position = Vector3(face_x - side * 0.92, 3.55, 0.0)
			awning.rotation_degrees.z = side * -8.0
			root.add_child(awning)

			# Illuminated business fascia signboard above awning
			var scfg: Dictionary = sign_configs[(i + side_idx) % sign_configs.size()]
			var sign_mat := StandardMaterial3D.new()
			sign_mat.albedo_color = scfg["bg"] as Color
			sign_mat.roughness = 0.25
			sign_mat.metallic = 0.15
			var sbox := MeshInstance3D.new()
			var sbm := BoxMesh.new()
			sbm.size = Vector3(0.24, 1.05, bw - 1.6)
			sbox.mesh = sbm
			sbox.material_override = sign_mat
			sbox.position = Vector3(face_x - side * 0.22, 4.35, 0.0)
			root.add_child(sbox)

			# Accent LED strip on signboard (lights up at dusk/night)
			var led_mat := StandardMaterial3D.new()
			var acc: Color = scfg["accent"] as Color
			led_mat.albedo_color = acc
			led_mat.emission_enabled = true
			led_mat.emission = acc
			led_mat.emission_energy_multiplier = 0.4
			_night_emissive_mats.append(led_mat)

			var led := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.06, 0.14, bw - 1.8)
			led.mesh = lm
			led.material_override = led_mat
			led.position = Vector3(face_x - side * 0.36, 4.82, 0.0)
			root.add_child(led)

			# Crisp 3D Label on signboard
			var lbl := Label3D.new()
			lbl.text = str(scfg["title"])
			lbl.font_size = 76
			lbl.pixel_size = 0.0085
			lbl.modulate = Color(0.96, 0.98, 1.0)
			lbl.outline_size = 6
			lbl.outline_modulate = Color(0.04, 0.05, 0.07)
			lbl.position = Vector3(face_x - side * 0.36, 4.32, 0.0)
			lbl.rotation_degrees.y = -90.0 if side > 0.0 else 90.0
			root.add_child(lbl)

			# Upper-floor recessed windows + concrete balconies + AC units
			for f in range(floors):
				var fy := 5.6 + float(f) * 3.1
				# Balcony slab
				var balc := MeshInstance3D.new()
				var balcm := BoxMesh.new()
				balcm.size = Vector3(0.95, 0.16, bw - 1.2)
				balc.mesh = balcm
				balc.material_override = body_mat
				balc.position = Vector3(face_x - side * 0.45, fy - 0.85, 0.0)
				root.add_child(balc)

				# Balcony rail
				var rail := MeshInstance3D.new()
				var railm := BoxMesh.new()
				railm.size = Vector3(0.06, 0.85, bw - 1.3)
				rail.mesh = railm
				rail.material_override = dark_frame_mat
				rail.position = Vector3(face_x - side * 0.88, fy - 0.35, 0.0)
				root.add_child(rail)

				for w_idx in range(-2, 3):
					var wz := float(w_idx) * 2.2
					var win := MeshInstance3D.new()
					var wm := BoxMesh.new()
					wm.size = Vector3(0.1, 1.45, 1.35)
					win.mesh = wm
					win.material_override = glass_mat
					win.position = Vector3(face_x - side * 0.03, fy + 0.1, wz)
					root.add_child(win)

					# External AC condenser box on some windows (micro-realism!)
					if (w_idx + f + i) % 3 == 0:
						var ac := MeshInstance3D.new()
						var acm := BoxMesh.new()
						acm.size = Vector3(0.35, 0.48, 0.68)
						ac.mesh = acm
						ac.material_override = body_mat
						ac.position = Vector3(face_x - side * 0.22, fy - 0.25, wz + 0.78)
						root.add_child(ac)


func _build_street_furniture() -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.24, 0.26, 0.29)
	pole_mat.metallic = 0.82
	pole_mat.roughness = 0.36

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.94, 0.82)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.86, 0.62)
	lamp_mat.emission_energy_multiplier = 0.2
	_night_emissive_mats.append(lamp_mat)

	var half_w := ROAD_WIDTH * 0.5
	for z_pos_v in [-2.0, 14.0, 30.0, 46.0]:
		var z_pos: float = float(z_pos_v)
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var px: float = side * (half_w + 0.65)
			# Pole
			var pole := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.08
			cyl.bottom_radius = 0.13
			cyl.height = 7.4
			pole.mesh = cyl
			pole.material_override = pole_mat
			pole.position = Vector3(px, 3.86, z_pos)
			add_child(pole)

			# Arm extending over road
			var arm := MeshInstance3D.new()
			var arm_box := BoxMesh.new()
			arm_box.size = Vector3(1.9, 0.10, 0.10)
			arm.mesh = arm_box
			arm.material_override = pole_mat
			arm.position = Vector3(px - side * 0.92, 7.45, z_pos)
			add_child(arm)

			# Lamp housing
			var lamp := MeshInstance3D.new()
			var lbox := BoxMesh.new()
			lbox.size = Vector3(0.55, 0.12, 0.28)
			lamp.mesh = lbox
			lamp.material_override = lamp_mat
			lamp.position = Vector3(px - side * 1.75, 7.36, z_pos)
			add_child(lamp)

			# Street SpotLight (activated at Golden Hour / Night Wet)
			var spot := SpotLight3D.new()
			spot.position = Vector3(px - side * 1.75, 7.22, z_pos)
			spot.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
			spot.light_color = Color(1.0, 0.84, 0.58)
			spot.light_energy = 0.0
			spot.spot_range = 24.0
			spot.spot_angle = 62.0
			spot.spot_attenuation = 1.4
			spot.shadow_enabled = (z_pos == 14.0) # Keep shadows fast: 2 key hero lamps cast shadows
			add_child(spot)
			_night_lights.append(spot)

	# Roadside pedestrian bollards near crosswalk
	var bollard_mat := StandardMaterial3D.new()
	bollard_mat.albedo_color = Color(0.16, 0.17, 0.19)
	bollard_mat.metallic = 0.78
	bollard_mat.roughness = 0.34
	for b_idx in range(5):
		var bz := 11.5 + float(b_idx) * 2.2
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var bol := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.075
			bc.bottom_radius = 0.085
			bc.height = 0.85
			bol.mesh = bc
			bol.material_override = bollard_mat
			bol.position = Vector3(side * (half_w + 0.42), 0.58, bz)
			add_child(bol)


func _build_hero_vehicles() -> void:
	# Showcase the 5 user-selected HeyFiles 3D vehicles calibrated in Forward+ PBR!
	var lineup := [
		{"name": "AcuraNSX", "path": "res://assets/car/acura_nsx_2016.glb", "color": Color(0.78, 0.06, 0.08), "pos": Vector3(2.8, 0.0, 11.6), "yaw": -16.0},
		{"name": "AstonVanquish", "path": "res://assets/car/aston_vanquish_volante.glb", "color": Color(0.09, 0.12, 0.16), "pos": Vector3(-2.6, 0.0, 8.8), "yaw": 16.0},
		{"name": "MercedesGLS63", "path": "res://assets/car/mercedes_gls63_amg.glb", "color": Color(0.92, 0.94, 0.96), "pos": Vector3(3.1, 0.0, 3.2), "yaw": -8.0},
		{"name": "BACMono", "path": "res://assets/car/bac_mono_2020.glb", "color": Color(0.13, 0.86, 0.28), "pos": Vector3(-2.9, 0.0, 1.5), "yaw": 12.0},
		{"name": "Porsche356", "path": "res://assets/car/porsche_356_coupe.glb", "color": Color(0.84, 0.56, 0.10), "pos": Vector3(0.2, 0.0, -4.5), "yaw": 0.0},
	]
	for idx in range(lineup.size()):
		var spec: Dictionary = lineup[idx]
		var built: Dictionary = CarFactory.build_car_visuals(spec["color"] as Color, false, str(spec["path"]))
		var car := built["root"] as Node3D
		car.name = str(spec["name"])
		car.position = spec["pos"] as Vector3
		car.rotation_degrees.y = float(spec["yaw"])
		add_child(car)
		if idx == 0:
			_hero_car = car
			_hero_driver_rig = built.get("driver_rig") as Node3D
		var rig: Node3D = built.get("driver_rig") as Node3D
		if rig != null and rig.has_method("update_driver"):
			rig.call("update_driver", 0.25 if idx % 2 == 0 else -0.25, 0.6, 1.0)


func _fit_and_ground_car(car: Node3D, target_len: float, world_pos: Vector3, yaw_deg: float) -> void:
	car.position = Vector3.ZERO
	car.rotation = Vector3.ZERO
	car.scale = Vector3.ONE
	var aabb := _compute_world_mesh_aabb(car)
	if aabb.size.length() > 0.01:
		var longest := maxf(aabb.size.x, aabb.size.z)
		var sc := target_len / maxf(longest, 0.1)
		car.scale = Vector3.ONE * sc
		var scaled_aabb := _compute_world_mesh_aabb(car)
		var center_xz := scaled_aabb.get_center()
		car.position = Vector3(world_pos.x - center_xz.x, -scaled_aabb.position.y, world_pos.z - center_xz.z)
	else:
		car.position = world_pos
	car.rotation_degrees.y = yaw_deg


func _compute_world_mesh_aabb(node: Node) -> AABB:
	var result := AABB()
	var has_any := false
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var transformed := mi.global_transform * mi.get_aabb()
			result = transformed if not has_any else result.merge(transformed)
			has_any = true
		var sub := _compute_world_mesh_aabb(child)
		if sub.size.length() > 0.001:
			result = sub if not has_any else result.merge(sub)
			has_any = true
	return result


func _apply_aaa_paint_to_car(root: Node, paint_color: Color) -> void:
	var paint_mat := ShaderMaterial.new()
	paint_mat.shader = CAR_PAINT_SHADER
	paint_mat.set_shader_parameter("base_color", paint_color)
	paint_mat.set_shader_parameter("metallic_amount", 0.84)
	paint_mat.set_shader_parameter("base_roughness", 0.12)
	paint_mat.set_shader_parameter("flake_strength", 0.07)

	_walk_paint(root, paint_mat)


func _walk_paint(node: Node, paint_mat: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				var mname := (mat.resource_name if mat != null else "").to_lower()
				var nname := mi.name.to_lower()
				if "body" in mname or "paint" in mname or "carros" in mname or "chassis" in nname or "body" in nname:
					mi.set_surface_override_material(s, paint_mat)
	for child in node.get_children():
		_walk_paint(child, paint_mat)


func _build_pbr_calibration_rig() -> void:
	# Industry-standard Look-Dev PBR calibration spheres (Chrome, Gloss Dielectric, 18% Matte Grey, Clearcoat Red)
	_calib_rig = Node3D.new()
	_calib_rig.name = "PBRCalibrationRig"
	_calib_rig.position = Vector3(8.2, 0.16, 13.8)
	add_child(_calib_rig)

	var stand_mat := StandardMaterial3D.new()
	stand_mat.albedo_color = Color(0.10, 0.11, 0.13)
	stand_mat.roughness = 0.55

	var stand := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(0.45, 0.95, 2.35)
	stand.mesh = sbox
	stand.material_override = stand_mat
	stand.position = Vector3(0.0, 0.475, 0.0)
	_calib_rig.add_child(stand)

	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = 0.22
	sphere_mesh.height = 0.44
	sphere_mesh.radial_segments = 32
	sphere_mesh.rings = 16

	# 1. Chrome Mirror (M=1.0, R=0.04)
	var m_chrome := StandardMaterial3D.new()
	m_chrome.albedo_color = Color(0.95, 0.96, 0.98)
	m_chrome.metallic = 1.0
	m_chrome.roughness = 0.04

	# 2. 18% Middle Grey Matte (M=0.0, R=0.85) — checks exposure
	var m_grey := StandardMaterial3D.new()
	m_grey.albedo_color = Color(0.46, 0.46, 0.46) # ~0.18 linear reflectance
	m_grey.metallic = 0.0
	m_grey.roughness = 0.85

	# 3. Gloss Dielectric Black (M=0.0, R=0.10) — checks Fresnel reflection
	var m_gloss := StandardMaterial3D.new()
	m_gloss.albedo_color = Color(0.04, 0.04, 0.05)
	m_gloss.metallic = 0.0
	m_gloss.roughness = 0.10

	# 4. Automotive Clearcoat Electric Green
	var m_paint := ShaderMaterial.new()
	m_paint.shader = CAR_PAINT_SHADER
	m_paint.set_shader_parameter("base_color", Color(0.13, 0.88, 0.28))

	var mats: Array[Material] = [m_chrome, m_grey, m_gloss, m_paint]
	for idx in range(mats.size()):
		var sp := MeshInstance3D.new()
		sp.mesh = sphere_mesh
		sp.material_override = mats[idx]
		sp.position = Vector3(0.0, 1.22, -0.84 + float(idx) * 0.56)
		_calib_rig.add_child(sp)


func _build_camera_and_hud() -> void:
	_camera = Camera3D.new()
	_camera.name = "LookdevCamera"
	_camera.current = true
	_camera.near = 0.1
	_camera.far = 350.0
	add_child(_camera)

	var canvas := CanvasLayer.new()
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.position = Vector2(20, 18)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.055, 0.78)
	sb.border_color = Color(0.13, 0.90, 0.29, 0.75)
	sb.set_border_width_all(1)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	canvas.add_child(panel)

	_hud_label = Label.new()
	_hud_label.add_theme_font_size_override("font_size", 14)
	_hud_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.97))
	panel.add_child(_hud_label)


func _apply_preset(preset_name: String) -> void:
	_current_preset = preset_name
	var cfg := LookdevEnv.apply_preset(preset_name, _world_env, _sun, "ULTRA")

	var wet: float = float(cfg.get("wetness", 0.2))
	if _road_mat != null:
		_road_mat.set_shader_parameter("wetness", wet)

	var nl: float = float(cfg.get("night_lights", 0.0))
	for light in _night_lights:
		light.light_energy = nl * 28.0
	for em in _night_emissive_mats:
		em.emission_energy_multiplier = 0.45 + nl * 4.5

	if _refl_probe != null:
		_refl_probe.update_mode = ReflectionProbe.UPDATE_ONCE

	_refresh_hud()


func _apply_camera(idx: int) -> void:
	_camera_idx = posmod(idx, CAMERA_SHOTS.size())
	var shot: Dictionary = CAMERA_SHOTS[_camera_idx]
	_camera.fov = float(shot["fov"])
	var is_cockpit := (_camera_idx == 4)
	if _hero_driver_rig != null and _hero_driver_rig.has_method("set_cockpit_camera_active"):
		_hero_driver_rig.call("set_cockpit_camera_active", is_cockpit)
	if is_cockpit and _hero_car != null:
		var eye_pos := _hero_car.to_global(Vector3(-0.37, 0.94, -0.02))
		var look_pos := _hero_car.to_global(Vector3(-0.37, 0.82, -5.0))
		_camera.look_at_from_position(eye_pos, look_pos, Vector3.UP)
	else:
		_camera.look_at_from_position(shot["pos"] as Vector3, shot["target"] as Vector3, Vector3.UP)
	_refresh_hud()


func _refresh_hud() -> void:
	if _hud_label == null:
		return
	var p_label: String = str(LookdevEnv.PRESETS[_current_preset]["label"])
	var c_label: String = str(CAMERA_SHOTS[_camera_idx]["label"])
	var wet_val: float = float(_road_mat.get_shader_parameter("wetness")) if _road_mat != null else 0.0
	_hud_label.text = "LUZOR LOOK-DEV PBR | %s | Caméra: %s | Humidité: %.0f%%  [1/2/3: Ambiance | C: Caméra | W: Pluie | B: Sphères]" % [
		p_label, c_label, wet_val * 100.0
	]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_1:
			_apply_preset("DOUALA_DAY")
		elif k == KEY_2:
			_apply_preset("GOLDEN_HOUR")
		elif k == KEY_3:
			_apply_preset("NIGHT_WET")
		elif k == KEY_C:
			_apply_camera(_camera_idx + 1)
		elif k == KEY_W and _road_mat != null:
			var cur_w: float = float(_road_mat.get_shader_parameter("wetness"))
			_road_mat.set_shader_parameter("wetness", 0.78 if cur_w < 0.4 else 0.12)
			_refresh_hud()
		elif k == KEY_B and _calib_rig != null:
			_calib_rig.visible = not _calib_rig.visible


func _run_automated_capture() -> void:
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	var plan := [
		{"preset": "GOLDEN_HOUR", "cam": 0, "file": "heyfiles_5cars_golden_hour.png"},
		{"preset": "NIGHT_WET", "cam": 0, "file": "heyfiles_5cars_night_wet.png"},
		{"preset": "DOUALA_DAY", "cam": 2, "file": "heyfiles_5cars_telephoto_day.png"},
	]
	for step in plan:
		_apply_preset(str(step["preset"]))
		_apply_camera(int(step["cam"]))
		# Wait a few frames so Forward+ ReflectionProbe, SSAO, and shadows settle cleanly
		for _f in range(10):
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		if img != null:
			var out_path := _capture_dir.path_join(str(step["file"]))
			img.save_png(out_path)
			print("CAPTURED:", out_path)
	print("LOOKDEV_CAPTURE_DONE")
	get_tree().quit(0)
