shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.18, 0.62, 0.68, 1.0);
uniform vec4 deep_color : source_color = vec4(0.08, 0.36, 0.52, 1.0);
uniform vec4 foam_color : source_color = vec4(0.88, 0.96, 0.98, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.38;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.35;
uniform float wave_amplitude : hint_range(0.0, 0.5) = 0.08;
uniform float wave_speed : hint_range(0.0, 5.0) = 1.1;
uniform float wave_frequency : hint_range(0.05, 4.0) = 0.45;
uniform float foam_threshold : hint_range(0.0, 1.0) = 0.68;
uniform float foam_softness : hint_range(0.01, 0.4) = 0.14;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.22;
uniform float rim_power : hint_range(1.0, 8.0) = 3.5;

varying vec3 world_pos;

float sample_wave(vec2 xz, float t) {
	float w1 = sin(xz.x * wave_frequency + t + cos(xz.y * wave_frequency * 0.7) * 0.6);
	float w2 = cos(xz.y * wave_frequency * 1.3 - t * 0.85 + xz.x * wave_frequency * 0.4);
	return (w1 + w2 * 0.6) * 0.5;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float h = sample_wave(wp.xz, t);
	VERTEX.y += h * wave_amplitude;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	float h = sample_wave(world_pos.xz, t);

	float eps = 0.15;
	float hx = sample_wave(world_pos.xz + vec2(eps, 0.0), t);
	float hz = sample_wave(world_pos.xz + vec2(0.0, eps), t);
	vec3 wave_normal_world = normalize(vec3(
		(h - hx) * wave_amplitude / eps,
		1.0,
		(h - hz) * wave_amplitude / eps
	));
	NORMAL = normalize((VIEW_MATRIX * vec4(wave_normal_world, 0.0)).xyz);

	float crest_factor = clamp(h * 0.5 + 0.5, 0.0, 1.0);
	vec3 water_color = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.2, 0.85, crest_factor));

	float foam = smoothstep(foam_threshold, foam_threshold + foam_softness, crest_factor);
	ALBEDO = mix(water_color, foam_color.rgb, foam * 0.65);
	ROUGHNESS = roughness;
	SPECULAR = specular_strength;

	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	EMISSION = shallow_color.rgb * fresnel * rim_strength;
}
