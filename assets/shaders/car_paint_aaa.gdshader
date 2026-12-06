shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.86, 0.14, 0.16, 1.0);
uniform vec3 fresnel_tint : source_color = vec3(0.85, 0.94, 1.0);
uniform float metallic_amount : hint_range(0.0, 1.0) = 0.86;
uniform float base_roughness : hint_range(0.02, 0.6) = 0.14;
uniform float flake_strength : hint_range(0.0, 0.25) = 0.08;
uniform float fresnel_power : hint_range(1.0, 6.0) = 3.2;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, fresnel_power);

	// Fine automotive metallic flake shimmer
	vec3 cell = floor(local_pos * 180.0);
	float flake = hash31(cell);
	vec3 paint = mix(base_color.rgb * 0.78, base_color.rgb * 1.15, ndv);
	paint = mix(paint, fresnel_tint, fresnel * 0.28);
	paint += vec3(flake - 0.5) * flake_strength;

	ALBEDO = clamp(paint, vec3(0.0), vec3(1.0));
	METALLIC = metallic_amount;
	ROUGHNESS = clamp(base_roughness - fresnel * 0.06, 0.04, 0.45);
	SPECULAR = 0.72;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.04;
}
