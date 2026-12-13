shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo_color : source_color = vec4(0.8, 0.75, 0.7, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.78;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.25;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.75;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.28;
uniform float rim_power : hint_range(1.0, 8.0) = 3.2;
uniform vec3 rim_color : source_color = vec3(1.0, 0.96, 0.9);
uniform float micro_noise_scale = 28.0;
uniform float micro_noise_strength : hint_range(0.0, 0.2) = 0.04;

varying vec3 local_pos;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float value_noise_3d(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);

	float n000 = hash3(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash3(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash3(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash3(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash3(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash3(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash3(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash3(i + vec3(1.0, 1.0, 1.0));

	float nx00 = mix(n000, n100, u.x);
	float nx10 = mix(n010, n110, u.x);
	float nx01 = mix(n001, n101, u.x);
	float nx11 = mix(n011, n111, u.x);

	float nxy0 = mix(nx00, nx10, u.y);
	float nxy1 = mix(nx01, nx11, u.y);

	return mix(nxy0, nxy1, u.z);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 ao_tint = mix(vec3(1.0), COLOR.rgb, ao_strength);
	ALBEDO = albedo_color.rgb * ao_tint;
	ROUGHNESS = roughness;
	SPECULAR = specular_strength;

	if (micro_noise_strength > 0.0001) {
		vec3 sample_pos = local_pos * micro_noise_scale;
		float eps = 0.05;
		float center = value_noise_3d(sample_pos);
		vec3 grad_local = vec3(
			value_noise_3d(sample_pos + vec3(eps, 0.0, 0.0)) - center,
			value_noise_3d(sample_pos + vec3(0.0, eps, 0.0)) - center,
			value_noise_3d(sample_pos + vec3(0.0, 0.0, eps)) - center
		) / eps;
		vec3 grad_view = mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * grad_local);
		NORMAL = normalize(NORMAL + grad_view * micro_noise_strength);
	}

	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	EMISSION = rim_color * fresnel * rim_strength;
}
