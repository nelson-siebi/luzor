extends Area3D
class_name PowerupPickup

# High-Visibility Blur-Style Power-up Pickups:
# - Huge 14m emissive light beacon visible across the entire straightaway
# - 2.2x scaled 3D rotating core with unique geometric silhouette per type
# - Bold high-contrast 2.2m holographic billboard icon
# - 3D glowing text banner readable from 160m away
# - Wide tarmac aura with dynamic colored lighting

@export_enum("NITRO", "SHIELD", "SHOCKWAVE", "LIGHTNING", "MINE", "REPAIR", "THUNDER") var powerup_type: String = "NITRO"
@export var respawn_time: float = 5.5

static var _icon_shader: Shader
static var _beam_shader: Shader

var holder: Node3D
var core: Node3D
var beam: MeshInstance3D
var ring: MeshInstance3D
var ring_mat: StandardMaterial3D
var light: OmniLight3D
var label: Label3D
var is_active: bool = true
var time_acc: float = 0.0


static func display_name(t: String) -> String:
	match t:
		"NITRO": return "NITRO"
		"SHIELD": return "BOUCLIER"
		"SHOCKWAVE": return "BARGE 360°"
		"LIGHTNING": return "ÉCLAIR"
		"MINE": return "MINE"
		"REPAIR": return "RÉPARATION"
		"THUNDER": return "TONNERRE"
	return ""


static func type_color(t: String) -> Color:
	match t:
		"NITRO": return Color(1.0, 0.42, 0.05)       # Fiery Neon Orange
		"SHIELD": return Color(0.10, 0.85, 0.95)      # Protective Ice Cyan-Green
		"SHOCKWAVE": return Color(0.85, 0.18, 1.0)    # Electric Royal Violet
		"LIGHTNING": return Color(0.18, 0.72, 1.0)    # High-Voltage Electric Blue
		"MINE": return Color(1.0, 0.15, 0.22)         # Danger Hazard Red
		"REPAIR": return Color(0.133, 0.902, 0.290)   # LUZOR Electric Repair Green
		"THUNDER": return Color(0.32, 0.82, 1.0)      # Storm Lightning Sky-Blue
	return Color(0.75, 0.85, 1.0)


static func glyph_id(t: String) -> int:
	match t:
		"SHOCKWAVE": return 1
		"NITRO": return 2
		"SHIELD": return 3
		"LIGHTNING": return 4
		"MINE": return 5
		"REPAIR": return 6
		"THUNDER": return 4
	return 0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	time_acc = randf() * TAU

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.4
	col.shape = sphere
	col.position = Vector3(0, 1.0, 0)
	add_child(col)

	var color := type_color(powerup_type)
	holder = Node3D.new()
	add_child(holder)

	# 1. Sleek low-profile tactical ground aura (integrates cleanly on wet asphalt)
	beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.42
	cyl.height = 2.6
	cyl.cap_top = false
	cyl.cap_bottom = false
	beam.mesh = cyl
	beam.position = Vector3(0, 0.55, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bm := ShaderMaterial.new()
	bm.shader = _get_beam_shader()
	bm.set_shader_parameter("beam_color", color)
	beam.material_override = bm
	add_child(beam)

	# 2. Grounded tactical tarmac ring
	ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.45
	tor.outer_radius = 1.72
	ring.mesh = tor
	ring.position = Vector3(0, -0.85, 0)
	ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.albedo_color = Color(color.r, color.g, color.b, 0.72)
	ring.material_override = ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

	# 3. Compact 3D rotating core
	core = _build_core(powerup_type, color)
	core.position = Vector3(0, 0.12, 0)
	core.scale = Vector3(0.72, 0.72, 0.72)
	holder.add_child(core)

	# 4. Crisp 1.35m tactical holographic icon
	var icon := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.35, 1.35)
	icon.mesh = quad
	icon.position = Vector3(0, 1.35, 0)
	icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var im := ShaderMaterial.new()
	im.shader = _get_icon_shader()
	im.set_shader_parameter("glow_color", Color(color.r, color.g, color.b, 1.0))
	im.set_shader_parameter("glyph_id", glyph_id(powerup_type))
	icon.material_override = im
	holder.add_child(icon)

	# 5. Subtle clean tactical label (visible at mid-range, zero arcade brackets)
	label = Label3D.new()
	label.text = display_name(powerup_type)
	label.position = Vector3(0, 2.28, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 44
	label.pixel_size = 0.0062
	label.outline_size = 10
	label.modulate = Color(0.95, 0.97, 0.99, 0.92)
	label.outline_modulate = Color(0.03, 0.04, 0.06, 0.92)
	label.visibility_range_end = 82.0
	holder.add_child(label)

	light = OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.0
	light.omni_range = 7.2
	light.shadow_enabled = false
	add_child(light)

	body_entered.connect(_on_body_entered)


func _build_core(t: String, color: Color) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.2
	mat.metallic = 0.5
	mat.roughness = 0.2

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.12, 0.14, 0.18)
	dark_mat.metallic = 0.8
	dark_mat.roughness = 0.2

	match t:
		"NITRO":
			# Twin large glowing aerodynamic speed chevrons pointing up
			for i in range(2):
				var m := MeshInstance3D.new()
				var pm := PrismMesh.new()
				pm.size = Vector3(1.4, 0.65, 0.35)
				m.mesh = pm
				m.position = Vector3(0, -0.3 + i * 0.55, 0)
				m.material_override = mat
				root.add_child(m)
		"SHIELD":
			# Glowing faceted hexagonal energy sphere + orbiting shield ring
			var m := MeshInstance3D.new()
			var hex := CylinderMesh.new()
			hex.radial_segments = 6
			hex.rings = 1
			hex.top_radius = 0.85
			hex.bottom_radius = 0.85
			hex.height = 0.3
			m.mesh = hex
			m.rotation_degrees = Vector3(90, 0, 0)
			m.material_override = mat
			root.add_child(m)

			var core_sph := MeshInstance3D.new()
			var cs := SphereMesh.new()
			cs.radius = 0.45
			cs.height = 0.9
			core_sph.mesh = cs
			core_sph.material_override = mat
			root.add_child(core_sph)
		"SHOCKWAVE":
			# Double diamond / octahedron energy crystal
			var m := MeshInstance3D.new()
			var oct := SphereMesh.new()
			oct.radial_segments = 4
			oct.rings = 2
			oct.radius = 0.75
			oct.height = 1.7
			m.mesh = oct
			m.material_override = mat
			root.add_child(m)

			var pulse_ring := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.9
			tor.outer_radius = 1.05
			pulse_ring.mesh = tor
			pulse_ring.material_override = mat
			root.add_child(pulse_ring)
		"LIGHTNING":
			# Sharp 3D jagged electric bolt
			var segs := [Vector3(0.25, 0.55, 0), Vector3(-0.15, 0.05, 0), Vector3(0.20, -0.50, 0)]
			var angs := [-32.0, 32.0, -32.0]
			for i in range(3):
				var m := MeshInstance3D.new()
				var b := BoxMesh.new()
				b.size = Vector3(0.24, 0.65, 0.24)
				m.mesh = b
				m.position = segs[i]
				m.rotation_degrees = Vector3(0, 0, angs[i])
				m.material_override = mat
				root.add_child(m)
		"MINE":
			# Spiked naval hazard sphere with red core and dark alloy spikes
			var disc := MeshInstance3D.new()
			var dm := SphereMesh.new()
			dm.radius = 0.55
			dm.height = 1.1
			disc.mesh = dm
			disc.material_override = dark_mat
			root.add_child(disc)

			for i in range(8):
				var spike := MeshInstance3D.new()
				var sp := CylinderMesh.new()
				sp.top_radius = 0.0
				sp.bottom_radius = 0.12
				sp.height = 0.42
				spike.mesh = sp
				var a := TAU * float(i) / 8.0
				spike.position = Vector3(cos(a) * 0.65, sin(float(i) * 1.5) * 0.2, sin(a) * 0.65)
				spike.rotation = Vector3(0, -a, -PI * 0.5)
				spike.material_override = dark_mat
				root.add_child(spike)

			var glow := MeshInstance3D.new()
			var gs := SphereMesh.new()
			gs.radius = 0.32
			gs.height = 0.64
			glow.mesh = gs
			glow.material_override = mat
			root.add_child(glow)
		"REPAIR":
			# Iconic Blur Mechanic Wrench + Repair Cross (Emerald Electric Green)
			var handle := MeshInstance3D.new()
			var hb := BoxMesh.new()
			hb.size = Vector3(0.24, 1.35, 0.20)
			handle.mesh = hb
			handle.rotation_degrees = Vector3(0.0, 0.0, 38.0)
			handle.material_override = mat
			root.add_child(handle)

			var cross_h := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(0.88, 0.24, 0.20)
			cross_h.mesh = cb
			cross_h.rotation_degrees = Vector3(0.0, 0.0, 38.0)
			cross_h.position = Vector3(-0.36, 0.44, 0.0)
			cross_h.material_override = mat
			root.add_child(cross_h)

	return root


func _process(delta: float) -> void:
	if not is_active:
		return
	time_acc += delta
	core.rotate_y(delta * 2.2)
	holder.position.y = sin(time_acc * 2.6) * 0.14
	var pulse := 1.0 + 0.08 * sin(time_acc * 4.2)
	ring.scale = Vector3(pulse, 1.0, pulse)


func _on_body_entered(body: Node3D) -> void:
	if not is_active:
		return
	if body.has_method("collect_powerup") and body.collect_powerup(powerup_type):
		is_active = false
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(holder, "scale", Vector3(1.8, 1.8, 1.8), 0.14)
		tw.tween_property(light, "light_energy", 7.5, 0.08)
		tw.chain().tween_callback(_hide_pickup_visuals)
		await get_tree().create_timer(respawn_time).timeout
		if not is_inside_tree():
			return
		if is_instance_valid(holder) and is_instance_valid(ring) and is_instance_valid(light):
			holder.scale = Vector3(0.01, 0.01, 0.01)
			holder.visible = true
			if is_instance_valid(beam):
				beam.visible = true
			var col := type_color(powerup_type)
			if ring_mat != null:
				ring_mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
			var tw2 := create_tween()
			tw2.set_parallel(true)
			tw2.tween_property(holder, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw2.tween_property(light, "light_energy", 3.2, 0.45)
			is_active = true


func _hide_pickup_visuals() -> void:
	if is_instance_valid(holder):
		holder.visible = false
	if is_instance_valid(beam):
		beam.visible = false
	# Keep a dimmed recharging pad ring on the tarmac so players see it is on cooldown!
	if ring_mat != null:
		ring_mat.albedo_color = Color(0.45, 0.50, 0.58, 0.24)
	if is_instance_valid(light):
		light.light_energy = 0.0


static func _get_beam_shader() -> Shader:
	if _beam_shader == null:
		_beam_shader = Shader.new()
		_beam_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 beam_color : source_color = vec4(1.0);
varying float vy;
void vertex() { vy = VERTEX.y; }
void fragment() {
	float t = clamp((vy + 1.3) / 2.6, 0.0, 1.0);
	float fade = pow(1.0 - t, 1.8);
	float soft = pow(abs(dot(NORMAL, VIEW)), 1.4);
	ALBEDO = beam_color.rgb * 1.45;
	ALPHA = fade * soft * 0.36 * (0.88 + 0.12 * sin(TIME * 3.5 + vy * 1.2));
}
"""
	return _beam_shader


static func _get_icon_shader() -> Shader:
	if _icon_shader == null:
		_icon_shader = Shader.new()
		_icon_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 glow_color : source_color = vec4(1.0);
uniform int glyph_id = 0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float dist_c = length(p);

	// Dark semi-transparent backing plate for maximum contrast against sunny sky/road
	float disc_bg = smoothstep(0.92, 0.86, dist_c) * 0.65;

	// Bright outer neon framing ring
	float outer_ring = smoothstep(0.08, 0.0, abs(dist_c - 0.88));

	float glyph = 0.0;
	if (glyph_id == 1) { // SHOCKWAVE: concentric sonic shock rings
		float r1 = abs(dist_c - 0.32);
		float r2 = abs(dist_c - 0.62);
		float d_diamond = abs(p.x) + abs(p.y);
		glyph = smoothstep(0.12, 0.0, r1) * 0.9 + smoothstep(0.10, 0.0, r2) * 0.7 + smoothstep(0.24, 0.0, d_diamond);
	} else if (glyph_id == 2) { // NITRO: double speed chevrons >>
		float c1 = abs((p.y + 0.22) - abs(p.x) * 1.05);
		float c2 = abs((p.y - 0.22) - abs(p.x) * 1.05);
		glyph = (smoothstep(0.14, 0.01, c1) + smoothstep(0.14, 0.01, c2)) * step(abs(p.x), 0.62);
	} else if (glyph_id == 3) { // SHIELD: heraldic shield crest
		vec2 q = abs(p);
		float hex = max(q.x * 0.866 + q.y * 0.5, q.y) - 0.55;
		float border = smoothstep(0.14, 0.02, abs(hex));
		float inner = smoothstep(0.0, -0.15, hex) * 0.45;
		glyph = border + inner;
	} else if (glyph_id == 4) { // LIGHTNING / THUNDER: sharp jagged thunderbolt
		float seg1 = abs(p.x - p.y * 0.55 + 0.12);
		float seg2 = abs(p.x + p.y * 0.55 - 0.12);
		glyph = (smoothstep(0.16, 0.02, seg1) + smoothstep(0.16, 0.02, seg2)) * step(abs(p.y), 0.68);
	} else if (glyph_id == 5) { // MINE: danger hazard star
		float r_circ = abs(dist_c - 0.48);
		float cross1 = min(abs(p.x), abs(p.y));
		float cross2 = min(abs(p.x + p.y), abs(p.x - p.y)) * 0.707;
		float prongs = min(cross1, cross2);
		glyph = smoothstep(0.12, 0.01, r_circ) + smoothstep(0.14, 0.01, prongs) * step(dist_c, 0.78) + smoothstep(0.22, 0.08, dist_c);
	} else if (glyph_id == 6) { // REPAIR: crisp medical/mechanic cross
		float bar_v = sd_round_box(p, vec2(0.16, 0.52), 0.04);
		float bar_h = sd_round_box(p, vec2(0.52, 0.16), 0.04);
		glyph = smoothstep(0.05, -0.02, min(bar_v, bar_h));
	}

	float pulse = 0.90 + 0.10 * sin(TIME * 4.5);
	vec3 neon_color = mix(glow_color.rgb, vec3(1.0), clamp(glyph * 0.5, 0.0, 1.0));
	vec3 final_color = mix(vec3(0.03, 0.05, 0.08), neon_color * 1.45, clamp(outer_ring + glyph, 0.0, 1.0));

	float total_alpha = clamp(disc_bg + outer_ring * 0.95 + glyph * 1.0, 0.0, 1.0) * pulse;
	ALBEDO = final_color;
	ALPHA = total_alpha;
}
"""
	return _icon_shader
