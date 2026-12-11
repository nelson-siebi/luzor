extends Node3D
class_name ShowroomController
## Modular 3D Racing Cinematic Showroom (Night studio, Electric rim ring, overhead hero spot, particles).

var showroom_env: Environment
var showroom_sun: DirectionalLight3D
var showroom_sky_mat: PanoramaSkyMaterial
var turntable: Node3D
var cam_pivot: Node3D
var camera: Camera3D


func build(harbor_hdri: Texture2D) -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = LuzorTheme.COL_NIGHT
	var sky := Sky.new()
	showroom_sky_mat = PanoramaSkyMaterial.new()
	showroom_sky_mat.panorama = harbor_hdri
	showroom_sky_mat.energy_multiplier = 0.72
	sky.sky_material = showroom_sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.10
	env.fog_enabled = true
	env.fog_light_color = Color(0.031, 0.039, 0.055)
	env.fog_density = 0.018
	showroom_env = env
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -128, 0)
	sun.light_color = Color(1.0, 0.95, 0.88)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	showroom_sun = sun
	add_child(sun)
	GameState.apply_graphics_to_env(showroom_env, showroom_sun)

	var hero_spot := SpotLight3D.new()
	hero_spot.position = Vector3(0.0, 6.0, 0.4)
	hero_spot.rotation_degrees = Vector3(-86, 0, 0)
	hero_spot.light_color = Color(0.95, 0.97, 1.0)
	hero_spot.light_energy = 9.5
	hero_spot.spot_range = 14.0
	hero_spot.spot_angle = 46.0
	hero_spot.spot_attenuation = 0.72
	add_child(hero_spot)

	var rim_l := OmniLight3D.new()
	rim_l.position = Vector3(-4.2, 2.6, -3.2)
	rim_l.light_color = Color(0.75, 0.96, 0.82)
	rim_l.light_energy = 4.6
	rim_l.omni_range = 18.0
	add_child(rim_l)

	var warm_rim := OmniLight3D.new()
	warm_rim.position = Vector3(4.5, 2.2, 3.4)
	warm_rim.light_color = Color(0.92, 0.94, 1.0)
	warm_rim.light_energy = 3.8
	warm_rim.omni_range = 16.0
	add_child(warm_rim)

	var floor_m := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = Vector2(95, 95)
	floor_m.mesh = fp
	floor_m.position = Vector3(0, -0.18, 0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.04, 0.048, 0.064)
	fmat.metallic = 0.68
	fmat.roughness = 0.12
	floor_m.material_override = fmat
	add_child(floor_m)

	var arch_mat := StandardMaterial3D.new()
	arch_mat.albedo_color = LuzorTheme.COL_GRAPHITE
	arch_mat.metallic = 0.60
	arch_mat.roughness = 0.34
	var led_mat := StandardMaterial3D.new()
	led_mat.albedo_color = LuzorTheme.COL_TEXT
	led_mat.emission_enabled = true
	led_mat.emission = Color(0.86, 0.94, 0.90)
	led_mat.emission_energy_multiplier = 2.0
	for arch_i in range(6):
		var ang := deg_to_rad(-110.0 + float(arch_i) * 44.0)
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.75, 8.5, 1.2)
		pillar.mesh = pm
		pillar.position = Vector3(sin(ang) * 14.5, 4.0, cos(ang) * 14.5)
		pillar.rotation.y = ang
		pillar.material_override = arch_mat
		add_child(pillar)

		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.12, 5.2, 0.12)
		strip.mesh = sm
		strip.position = Vector3(sin(ang) * 13.7, 3.2, cos(ang) * 13.7)
		strip.rotation.y = ang
		strip.material_override = led_mat
		add_child(strip)

	for bar_z in [-3.5, 0.0, 3.5]:
		var ceil_bar := MeshInstance3D.new()
		var cbm := BoxMesh.new()
		cbm.size = Vector3(9.5, 0.12, 0.34)
		ceil_bar.mesh = cbm
		ceil_bar.position = Vector3(0.0, 6.2, bar_z)
		ceil_bar.material_override = led_mat
		add_child(ceil_bar)

	turntable = Node3D.new()
	add_child(turntable)

	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 3.45
	cyl.bottom_radius = 3.72
	cyl.height = 0.18
	cyl.radial_segments = 48
	disc.mesh = cyl
	disc.position = Vector3(0, -0.09, 0)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.075, 0.088, 0.115)
	dmat.metallic = 0.80
	dmat.roughness = 0.18
	disc.material_override = dmat
	turntable.add_child(disc)

	var rim := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 3.43
	tor.outer_radius = 3.49
	tor.rings = 48
	rim.mesh = tor
	rim.position = Vector3(0, 0.01, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = LuzorTheme.COL_ACCENT
	rmat.emission_enabled = true
	rmat.emission = LuzorTheme.COL_ACCENT
	rmat.emission_energy_multiplier = 2.0
	rim.material_override = rmat
	turntable.add_child(rim)

	var studio_fx := GPUParticles3D.new()
	studio_fx.amount = 36
	studio_fx.lifetime = 4.5
	studio_fx.position = Vector3(0.0, 1.4, 0.0)
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spm.emission_box_extents = Vector3(6.5, 2.2, 6.5)
	spm.gravity = Vector3(0.0, 0.12, 0.0)
	spm.initial_velocity_min = 0.06
	spm.initial_velocity_max = 0.22
	spm.scale_min = 0.022
	spm.scale_max = 0.055
	spm.color = Color(0.75, 0.96, 0.84, 0.55)
	studio_fx.process_material = spm
	var s_quad := QuadMesh.new()
	s_quad.size = Vector2(0.07, 0.07)
	var s_qmat := StandardMaterial3D.new()
	s_qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	s_qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_qmat.albedo_color = Color(0.85, 0.97, 0.90, 0.65)
	s_quad.material = s_qmat
	studio_fx.draw_pass_1 = s_quad
	add_child(studio_fx)

	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	camera = Camera3D.new()
	camera.fov = 46.0
	camera.current = true
	cam_pivot.add_child(camera)
