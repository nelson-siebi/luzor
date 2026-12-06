shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_tex : filter_linear_mipmap, repeat_enable;

uniform vec4 road_tint : source_color = vec4(0.68, 0.70, 0.76, 1.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.55;
uniform float base_roughness : hint_range(0.08, 1.0) = 0.52;
uniform float puddle_scale : hint_range(0.05, 4.0) = 0.35;
uniform float normal_strength : hint_range(0.0, 1.5) = 0.38;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec3 alb = texture(albedo_tex, UV).rgb * road_tint.rgb;
	float r_map = texture(roughness_tex, UV).r;

	// Procedural rain-puddle mask (smooth reflective patches + darkened wet asphalt)
	float n1 = value_noise(UV * vec2(3.5, 1.2) * puddle_scale * 10.0);
	float n2 = value_noise(UV * vec2(7.5, 2.4) * puddle_scale * 10.0);
	float puddle = smoothstep(0.56 - wetness * 0.24, 0.74 - wetness * 0.16, n1 * 0.65 + n2 * 0.35) * wetness;

	// Darken wet asphalt slightly for realistic dampness
	ALBEDO = alb * mix(1.0, 0.66, puddle);
	ROUGHNESS = mix(clamp(r_map * base_roughness, 0.18, 0.92), 0.07, puddle);
	METALLIC = mix(0.06, 0.26, puddle);
	SPECULAR = mix(0.45, 0.85, puddle);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = mix(normal_strength, 0.04, puddle);
}
