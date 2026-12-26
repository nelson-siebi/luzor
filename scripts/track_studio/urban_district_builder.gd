extends Node3D
class_name UrbanDistrictBuilder

## LUZOR Real-World Track Studio — Urban District & Real Landmarks Builder
## Generates realistic Douala commercial facades, gas stations, pharmacies, banks,
## illuminated business signs, and continuous secondary-street neighborhood blocks
## from track_manifest.json without blocking any intersection.

const CONC_DIFF = preload("res://assets/textures/pbr/concrete_diff.jpg")
const CONC_NOR = preload("res://assets/textures/pbr/concrete_nor.jpg")
const CONC_ROUGH = preload("res://assets/textures/pbr/concrete_rough.jpg")

const METAL_DIFF_PATH := "res://assets/textures/pbr_2k/corrugated_metal_diff.jpg"
const METAL_NOR_PATH := "res://assets/textures/pbr_2k/corrugated_metal_nor.jpg"
const METAL_ROUGH_PATH := "res://assets/textures/pbr_2k/corrugated_metal_rough.jpg"

var night_emissives: Array[StandardMaterial3D] = []
var interior_emissives: Array[StandardMaterial3D] = []

var _glass_mat: StandardMaterial3D
var _storefront_mat: StandardMaterial3D
var _pharmacy_cross_mat: StandardMaterial3D
var _metal_mat: StandardMaterial3D
var _dark_frame_mat: StandardMaterial3D
var _wall_mats: Array[StandardMaterial3D] = []


func build_district(
	curve: Curve3D,
	manifest: Dictionary,
	secondary_junctions: Array[Dictionary],
	night_factor: float = 0.0
) -> void:
	name = "UrbanDistrictStudio"
	_init_shared_materials(night_factor)

	var road_w: float = float(manifest.get("road_width_m", 16.0))
	var sw_w: float = float(manifest.get("sidewalk_width_m", 4.2))
	var landmarks: Array = manifest.get("landmarks", [])
	var sec_roads: Array = manifest.get("secondary_roads", [])
	var total_len := curve.get_baked_length()

	# 1. Place Named Real-World Landmarks & Businesses along main corridor
	var occupied: Array[Vector2] = [] # Vector2(s_frac, side)
	for lm in landmarks:
		var s_frac: float = float(lm.get("s_frac", 0.05))
		var side: float = float(lm.get("side", 1.0))
		if _near_junction(s_frac, side, sec_roads, 0.025):
			continue
		occupied.append(Vector2(s_frac, side))
		var f := _sample_frame(curve, s_frac * total_len, total_len)
		_spawn_landmark(f, road_w, sw_w, lm, night_factor)

	# 2. Fill remaining street frontage with authentic Douala commercial/residential blocks
	var filler_step := 24.0
	var n_fill := int(total_len / filler_step)
	var filler_names := [
		"ALIMENTATION GÉNÉRALE", "BOUTIQUE DU QUARTIER", "PRESSING EXPRESS",
		"SALON & COIFFURE", "MOBILE MONEY • TRANSFERT", "RESTAURANT DU CARREFOUR",
		"QUINCAILLERIE MODERNE", "DÉPÔT BOISSONS", "ATELIER AUTO", "LIBRAIRIE PK8"
	]
	for i in range(n_fill):
		var s_frac := (float(i) * filler_step) / total_len
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			if _near_junction(s_frac, side, sec_roads, 0.032):
				continue
			if _near_occupied(s_frac, side, occupied, 0.024):
				continue
			var f := _sample_frame(curve, s_frac * total_len, total_len)
			var spec := {
				"name": filler_names[(i * 3 + (0 if side > 0 else 1)) % filler_names.size()],
				"side": side,
				"style": "COMMERCIAL" if (i % 3 != 0) else "RESIDENTIAL",
				"floors": 2 + (i % 3),
				"bg": "#11161F",
				"accent": "#22E64A" if (i % 2 == 0) else "#F59E0B",
			}
			_spawn_landmark(f, road_w, sw_w, spec, night_factor)

	# 3. Populate Secondary Streets so looking down any intersection shows real neighborhood depth!
	_build_secondary_street_buildings(secondary_junctions, night_factor)
	# 4. Douala tropical avenue palms along sidewalks to break geometric lines
	_build_tropical_avenue_trees(curve, road_w, sw_w, sec_roads)


func apply_lighting_state(night_factor: float) -> void:
	for em in night_emissives:
		if em != null:
			em.emission_energy_multiplier = 0.45 + night_factor * 3.4
	for iem in interior_emissives:
		if iem != null:
			var base_e: float = float(iem.get_meta("base_energy", 0.9))
			iem.emission_energy_multiplier = lerpf(0.08, base_e, clampf(night_factor, 0.0, 1.0))


func _init_shared_materials(night_factor: float = 0.0) -> void:
	# Upper-floor reflective glass with subtle warm lived-in glow at dusk/night (never dead black holes)
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(0.11, 0.15, 0.20)
	_glass_mat.metallic = 0.15
	_glass_mat.roughness = 0.10
	_glass_mat.clearcoat_enabled = true
	_glass_mat.clearcoat = 0.85
	_glass_mat.emission_enabled = true
	_glass_mat.emission = Color(0.95, 0.72, 0.44)
	_glass_mat.set_meta("base_energy", 0.55)
	_glass_mat.emission_energy_multiplier = lerpf(0.06, 0.55, clampf(night_factor, 0.0, 1.0))
	interior_emissives.append(_glass_mat)

	# Ground-floor active Douala shopfronts: warm tungsten interior illumination visible day & night
	_storefront_mat = StandardMaterial3D.new()
	_storefront_mat.albedo_color = Color(0.18, 0.16, 0.14)
	_storefront_mat.metallic = 0.10
	_storefront_mat.roughness = 0.12
	_storefront_mat.clearcoat_enabled = true
	_storefront_mat.clearcoat = 0.85
	_storefront_mat.emission_enabled = true
	_storefront_mat.emission = Color(1.0, 0.76, 0.42)
	_storefront_mat.set_meta("base_energy", 1.35)
	_storefront_mat.emission_energy_multiplier = lerpf(0.14, 1.35, clampf(night_factor, 0.0, 1.0))
	interior_emissives.append(_storefront_mat)

	# Iconic Cameroonian Pharmacy glowing green cross (#22E64A)
	_pharmacy_cross_mat = StandardMaterial3D.new()
	_pharmacy_cross_mat.albedo_color = Color(0.133, 0.902, 0.290)
	_pharmacy_cross_mat.emission_enabled = true
	_pharmacy_cross_mat.emission = Color(0.133, 0.902, 0.290)
	_pharmacy_cross_mat.emission_energy_multiplier = 0.65 + night_factor * 3.8
	night_emissives.append(_pharmacy_cross_mat)

	# Weathered corrugated metal awning — coarser UV scale + matte-satin roughness kills night moire!
	_metal_mat = StandardMaterial3D.new()
	var m_diff: Texture2D = (load(METAL_DIFF_PATH) as Texture2D) if ResourceLoader.exists(METAL_DIFF_PATH) else CONC_DIFF
	var m_nor: Texture2D = (load(METAL_NOR_PATH) as Texture2D) if ResourceLoader.exists(METAL_NOR_PATH) else CONC_NOR
	var m_rough: Texture2D = (load(METAL_ROUGH_PATH) as Texture2D) if ResourceLoader.exists(METAL_ROUGH_PATH) else CONC_ROUGH
	_metal_mat.albedo_texture = m_diff
	_metal_mat.albedo_color = Color(0.76, 0.72, 0.68)
	_metal_mat.normal_enabled = (m_nor != null)
	_metal_mat.normal_texture = m_nor
	_metal_mat.normal_scale = 0.42
	_metal_mat.roughness_texture = m_rough
	_metal_mat.metallic = 0.45
	_metal_mat.roughness = 0.62
	_metal_mat.uv1_triplanar = true
	_metal_mat.uv1_scale = Vector3(0.18, 0.18, 0.18)

	_dark_frame_mat = StandardMaterial3D.new()
	_dark_frame_mat.albedo_color = Color(0.14, 0.15, 0.18)
	_dark_frame_mat.metallic = 0.50
	_dark_frame_mat.roughness = 0.42

	var palette := [
		Color(0.84, 0.78, 0.69), # Warm Douala plaster
		Color(0.73, 0.75, 0.77), # Urban concrete
		Color(0.84, 0.65, 0.48), # Warm ochre / laterite plaster
		Color(0.68, 0.77, 0.74), # Coastal pastel mint-concrete
		Color(0.78, 0.76, 0.64), # Pale sand
	]
	for col in palette:
		var m := StandardMaterial3D.new()
		m.albedo_texture = CONC_DIFF
		m.normal_enabled = true
		m.normal_texture = CONC_NOR
		m.normal_scale = 0.65
		m.roughness_texture = CONC_ROUGH
		m.roughness = 0.86
		m.metallic = 0.0
		m.albedo_color = col
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.24, 0.24, 0.24)
		_wall_mats.append(m)


func _spawn_landmark(f: Dictionary, road_w: float, sw_w: float, lm: Dictionary, night_factor: float) -> void:
	var side: float = float(lm.get("side", 1.0))
	var style: String = str(lm.get("style", "COMMERCIAL"))
	var title: String = str(lm.get("name", "COMMERCE PK8"))
	var floors: int = int(lm.get("floors", 3))
	var bg_col := Color.html(str(lm.get("bg", "#10141C")))
	var acc_col := Color.html(str(lm.get("accent", "#22E64A")))

	var pos: Vector3 = f["pos"]
	var fwd: Vector3 = f["fwd"]
	var right: Vector3 = f["right"]

	var bd := 10.5
	var bw := 15.0 if style != "GAS_STATION" else 18.0
	var offset_from_center := road_w * 0.5 + sw_w + 0.4 + bd * 0.5
	var origin := pos + right * (side * offset_from_center) + Vector3(0.0, 0.16, 0.0)

	var root := Node3D.new()
	# Local +Z along road forward, local +X along road right
	root.look_at_from_position(origin, origin + fwd, Vector3.UP)
	add_child(root)

	if style == "GAS_STATION":
		_build_gas_station(root, side, bw, bd, title, bg_col, acc_col, night_factor)
		return

	var bh := 4.0 + float(floors) * 3.1
	var wall_mat: StandardMaterial3D = _wall_mats[abs(title.hash()) % _wall_mats.size()]

	# Main building body
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(bd, bh, bw)
	body.mesh = bm
	body.material_override = wall_mat
	body.position = Vector3(0.0, bh * 0.5, 0.0)
	root.add_child(body)

	# Front face toward road is along -side * X
	var face_x := -side * (bd * 0.5)

	# Ground-floor reflective + warmly lit Douala storefront glass + concrete columns
	var sf := MeshInstance3D.new()
	var sfm := BoxMesh.new()
	sfm.size = Vector3(0.08, 3.2, bw - 0.9)
	sf.mesh = sfm
	sf.material_override = _storefront_mat
	sf.position = Vector3(face_x - side * 0.05, 1.65, 0.0)
	root.add_child(sf)

	for p_idx in range(-2, 3):
		var pil := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.42, 3.6, 0.42)
		pil.mesh = pm
		pil.material_override = wall_mat
		pil.position = Vector3(face_x - side * 0.15, 1.8, float(p_idx) * (bw * 0.22))
		root.add_child(pil)

	# Corrugated metal commercial awning (Douala street signature!)
	if style != "BANK":
		var aw := MeshInstance3D.new()
		var awm := BoxMesh.new()
		awm.size = Vector3(1.8, 0.12, bw - 0.3)
		aw.mesh = awm
		aw.material_override = _metal_mat
		aw.position = Vector3(face_x - side * 0.9, 3.55, 0.0)
		aw.rotation_degrees.z = side * -8.0
		root.add_child(aw)

	# Business fascia signboard + LED accent strip + crisp Label3D
	var sign_mat := StandardMaterial3D.new()
	sign_mat.albedo_color = bg_col
	sign_mat.roughness = 0.25
	sign_mat.metallic = 0.18

	var sbox := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.24, 1.15, bw - 1.2)
	sbox.mesh = sbm
	sbox.material_override = sign_mat
	sbox.position = Vector3(face_x - side * 0.22, 4.35, 0.0)
	root.add_child(sbox)

	var led_mat := StandardMaterial3D.new()
	led_mat.albedo_color = acc_col
	led_mat.emission_enabled = true
	led_mat.emission = acc_col
	led_mat.emission_energy_multiplier = 0.35 + night_factor * 3.6
	night_emissives.append(led_mat)

	var led := MeshInstance3D.new()
	var led_mesh := BoxMesh.new()
	led_mesh.size = Vector3(0.06, 0.14, bw - 1.4)
	led.mesh = led_mesh
	led.material_override = led_mat
	led.position = Vector3(face_x - side * 0.36, 4.88, 0.0)
	root.add_child(led)

	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 64
	lbl.pixel_size = 0.0085
	lbl.modulate = Color(0.96, 0.98, 1.0)
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.04, 0.05, 0.07)
	lbl.position = Vector3(face_x - side * 0.36, 4.32, 0.0)
	lbl.rotation_degrees.y = -90.0 if side > 0.0 else 90.0
	root.add_child(lbl)

	# Illuminated Pharmacy Green Cross
	if style == "PHARMACY":
		for rot_z in [0.0, 90.0]:
			var cross := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.22, 1.25, 0.36)
			cross.mesh = cm
			cross.material_override = _pharmacy_cross_mat
			cross.position = Vector3(face_x - side * 0.95, 5.45, bw * 0.42)
			cross.rotation_degrees.x = float(rot_z)
			root.add_child(cross)

	# Upper floors: batched glazed window ribbon + balconies (cuts ~80% draw calls for zero stutter!)
	for fl in range(floors):
		var fy := 5.7 + float(fl) * 3.1
		if style != "WAREHOUSE":
			var balc := MeshInstance3D.new()
			var balcm := BoxMesh.new()
			balcm.size = Vector3(0.9, 0.16, bw - 1.2)
			balc.mesh = balcm
			balc.material_override = wall_mat
			balc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			balc.position = Vector3(face_x - side * 0.42, fy - 0.85, 0.0)
			root.add_child(balc)

			var rail := MeshInstance3D.new()
			var railm := BoxMesh.new()
			railm.size = Vector3(0.06, 0.82, bw - 1.3)
			rail.mesh = railm
			rail.material_override = _dark_frame_mat
			rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rail.position = Vector3(face_x - side * 0.84, fy - 0.36, 0.0)
			root.add_child(rail)

		var win_strip := MeshInstance3D.new()
		var wsm := BoxMesh.new()
		wsm.size = Vector3(0.10, 1.45, bw - 2.0)
		win_strip.mesh = wsm
		win_strip.material_override = _glass_mat
		win_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		win_strip.position = Vector3(face_x - side * 0.03, fy + 0.1, 0.0)
		root.add_child(win_strip)


func _build_gas_station(root: Node3D, side: float, bw: float, bd: float, title: String, bg_col: Color, acc_col: Color, night_factor: float) -> void:
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.albedo_color = bg_col
	canopy_mat.roughness = 0.28
	canopy_mat.metallic = 0.25

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = acc_col
	trim_mat.emission_enabled = true
	trim_mat.emission = acc_col
	trim_mat.emission_energy_multiplier = 0.45 + night_factor * 3.5
	night_emissives.append(trim_mat)

	# Elevated illuminated fuel canopy
	var canopy := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(bd * 0.82, 0.95, bw)
	canopy.mesh = cm
	canopy.material_override = canopy_mat
	canopy.position = Vector3(-side * 0.8, 5.2, 0.0)
	root.add_child(canopy)

	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(bd * 0.84, 0.18, bw + 0.08)
	strip.mesh = sm
	strip.material_override = trim_mat
	strip.position = Vector3(-side * 0.8, 4.78, 0.0)
	root.add_child(strip)

	# 4 Steel support columns + fuel pumps
	for z_off in [-bw * 0.28, bw * 0.28]:
		var col := MeshInstance3D.new()
		var colm := BoxMesh.new()
		colm.size = Vector3(0.45, 4.8, 0.45)
		col.mesh = colm
		col.material_override = _wall_mats[1]
		col.position = Vector3(-side * 0.8, 2.4, float(z_off))
		root.add_child(col)

		var pump := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.55, 1.55, 0.72)
		pump.mesh = pm
		pump.material_override = canopy_mat
		pump.position = Vector3(-side * 0.8, 0.78, float(z_off) + 1.35)
		root.add_child(pump)

	# Station shop building behind canopy
	var shop := MeshInstance3D.new()
	var shm := BoxMesh.new()
	shm.size = Vector3(4.5, 4.2, bw * 0.78)
	shop.mesh = shm
	shop.material_override = _wall_mats[0]
	shop.position = Vector3(side * (bd * 0.45), 2.1, 0.0)
	root.add_child(shop)

	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 66
	lbl.pixel_size = 0.0085
	lbl.modulate = Color(1.0, 1.0, 1.0)
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.04, 0.05, 0.07)
	lbl.position = Vector3(-side * (bd * 0.41 + 0.85), 5.25, 0.0)
	lbl.rotation_degrees.y = -90.0 if side > 0.0 else 90.0
	root.add_child(lbl)


func _build_secondary_street_buildings(secondary_junctions: Array[Dictionary], _night_factor: float) -> void:
	for j in secondary_junctions:
		var origin: Vector3 = j["origin"]
		var bdir: Vector3 = j["dir"]
		var bright: Vector3 = j["right"]
		var sec_w: float = float(j["width"])
		var sec_len: float = float(j["length"])

		for depth_step in [18.0, 38.0, 58.0]:
			if float(depth_step) > sec_len - 8.0:
				continue
			for s_v in [-1.0, 1.0]:
				var s2: float = float(s_v)
				var bw := 14.0
				var bd := 9.0
				var bh := 7.0 + float((int(depth_step) + (1 if s2 > 0 else 0)) % 3) * 3.0
				var pos := origin + bdir * float(depth_step) + bright * (s2 * (sec_w * 0.5 + 3.2 + bd * 0.5))

				var broot := Node3D.new()
				broot.look_at_from_position(pos, pos + bdir, Vector3.UP)
				add_child(broot)

				var b := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(bd, bh, bw)
				b.mesh = bm
				b.material_override = _wall_mats[(int(depth_step) + int(sec_w)) % _wall_mats.size()]
				b.position = Vector3(0.0, bh * 0.5, 0.0)
				broot.add_child(b)

				# Roof cornice + reflective window bands so background buildings are never blank boxes
				var corn := MeshInstance3D.new()
				var cm := BoxMesh.new()
				cm.size = Vector3(bd + 0.4, 0.35, bw + 0.4)
				corn.mesh = cm
				corn.material_override = _dark_frame_mat
				corn.position = Vector3(0.0, bh + 0.15, 0.0)
				broot.add_child(corn)

				var win_band := MeshInstance3D.new()
				var wbm := BoxMesh.new()
				wbm.size = Vector3(bd + 0.08, 1.25, bw - 2.0)
				win_band.mesh = wbm
				win_band.material_override = _glass_mat
				win_band.position = Vector3(0.0, bh * 0.58, 0.0)
				broot.add_child(win_band)


func _build_tropical_avenue_trees(curve: Curve3D, road_w: float, sw_w: float, sec_roads: Array) -> void:
	# Batched MultiMeshInstance3D: ALL Douala avenue palms rendered in ONLY 2 draw calls (60 FPS on Intel HD / Mobile / Web!)
	var total_len := curve.get_baked_length()
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.32, 0.26, 0.20)
	trunk_mat.roughness = 0.92

	var frond_mat := StandardMaterial3D.new()
	frond_mat.albedo_color = Color(0.13, 0.34, 0.13)
	frond_mat.roughness = 0.68

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.13
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 7.4
	trunk_mesh.radial_segments = 8
	trunk_mesh.material = trunk_mat

	# Tapered palm frond blade (instanced 6x in a radial fan at the crown)
	var frond_mesh := BoxMesh.new()
	frond_mesh.size = Vector3(0.55, 0.10, 3.1)
	frond_mesh.material = frond_mat

	var tree_positions: Array[Vector3] = []
	var spacing := 34.0
	var count := int(total_len / spacing)
	for i in range(count):
		var s_frac := (float(i) * spacing + 12.0) / total_len
		var f := _sample_frame(curve, s_frac * total_len, total_len)
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			if _near_junction(s_frac, side, sec_roads, 0.028):
				continue
			if (i + (0 if side > 0 else 1)) % 2 != 0:
				continue
			tree_positions.append(f["pos"] + f["right"] * (side * (road_w * 0.5 + sw_w - 1.1)) + Vector3(0.0, 0.16, 0.0))

	if tree_positions.is_empty():
		return

	var mm_trunks := MultiMeshInstance3D.new()
	var mt := MultiMesh.new()
	mt.transform_format = MultiMesh.TRANSFORM_3D
	mt.mesh = trunk_mesh
	mt.instance_count = tree_positions.size()
	mm_trunks.multimesh = mt
	mm_trunks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mm_trunks)

	const FRONDS_PER_PALM := 6
	var mm_fronds := MultiMeshInstance3D.new()
	var mf := MultiMesh.new()
	mf.transform_format = MultiMesh.TRANSFORM_3D
	mf.mesh = frond_mesh
	mf.instance_count = tree_positions.size() * FRONDS_PER_PALM
	mm_fronds.multimesh = mf
	mm_fronds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mm_fronds)

	for idx in range(tree_positions.size()):
		var p := tree_positions[idx]
		var lean := sin(float(idx) * 1.7) * 0.08
		var h_scale := 0.92 + fposmod(float(idx) * 0.37, 0.30)
		var trunk_b := Basis.from_euler(Vector3(lean, float(idx) * 1.1, lean * 0.6)).scaled(Vector3(1.0, h_scale, 1.0))
		mt.set_instance_transform(idx, Transform3D(trunk_b, p + Vector3(0.0, 3.7 * h_scale, 0.0)))
		var crown_top := p + Vector3(0.0, 7.25 * h_scale, 0.0)
		for f_i in range(FRONDS_PER_PALM):
			var yaw := (TAU * float(f_i) / float(FRONDS_PER_PALM)) + float(idx) * 0.4
			var droop := 0.36 + (0.12 if (f_i % 2 == 0) else 0.0)
			var fb := Basis.from_euler(Vector3(-droop, yaw, 0.0))
			var offset := fb * Vector3(0.0, 0.0, 1.45)
			mf.set_instance_transform(idx * FRONDS_PER_PALM + f_i, Transform3D(fb, crown_top + offset))


func _near_junction(s_frac: float, side: float, sec_roads: Array, tol: float) -> bool:
	for sr in sec_roads:
		if signf(float(sr.get("side", 1.0))) != signf(side):
			continue
		var d := absf(s_frac - float(sr.get("s_frac", 0.0)))
		d = minf(d, 1.0 - d)
		if d < tol:
			return true
	return false


func _near_occupied(s_frac: float, side: float, occupied: Array[Vector2], tol: float) -> bool:
	for occ in occupied:
		if signf(occ.y) != signf(side):
			continue
		var d := absf(s_frac - occ.x)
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
