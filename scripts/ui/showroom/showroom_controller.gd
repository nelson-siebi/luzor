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
	arch_mat.metallic = 0.45
	arch_mat.roughness = 0.42
	var led_mat := StandardMaterial3D.new()
	led_mat.albedo_color = LuzorTheme.COL_TEXT
	led_mat.emission_enabled = true
	led_mat.emission = Color(0.86, 0.92, 0.96)
	led_mat.emission_energy_multiplier = 0.95
	# Architectural hangar columns placed cleanly on the studio perimeter (never crossing car centerline!)
	for ang_deg in [-132.0, -76.0, 76.0, 132.0]:
		var ang := deg_to_rad(float(ang_deg))
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.1, 9.0, 1.4)
		pillar.mesh = pm
		pillar.position = Vector3(sin(ang) * 18.0, 4.2, cos(ang) * 18.0)
		pillar.rotation.y = ang
		pillar.material_override = arch_mat
		add_child(pillar)

	# Overhead architectural studio softbox light panels
	for bar_z in [-3.6, 0.0, 3.6]:
		var ceil_bar := MeshInstance3D.new()
		var cbm := BoxMesh.new()
		cbm.size = Vector3(9.5, 0.10, 0.42)
		ceil_bar.mesh = cbm
		ceil_bar.position = Vector3(0.0, 6.4, bar_z)
		ceil_bar.material_override = led_mat
		add_child(ceil_bar)

	turntable = Node3D.new()
	add_child(turntable)

	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 3.15
	cyl.bottom_radius = 3.35
	cyl.height = 0.14
	cyl.radial_segments = 48
	disc.mesh = cyl
	disc.position = Vector3(0, -0.10, 0)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.06, 0.072, 0.095)
	dmat.metallic = 0.62
	dmat.roughness = 0.24
	disc.material_override = dmat
	turntable.add_child(disc)

	# Subtle brushed-steel & electric trim ring flush with studio floor (never bleeds over bottom UI!)
	var rim := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 3.12
	tor.outer_radius = 3.155
	tor.rings = 48
	rim.mesh = tor
	rim.position = Vector3(0, -0.025, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.18, 0.42, 0.28)
	rmat.metallic = 0.75
	rmat.roughness = 0.30
	rmat.emission_enabled = true
	rmat.emission = LuzorTheme.COL_ACCENT
	rmat.emission_energy_multiplier = 0.32
	rim.material_override = rmat
	turntable.add_child(rim)

	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	camera = Camera3D.new()
	camera.fov = 46.0
	camera.current = true
	cam_pivot.add_child(camera)
