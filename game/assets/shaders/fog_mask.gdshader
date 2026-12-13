shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never;

uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform vec4 fog_color : source_color = vec4(0.92, 0.94, 0.97, 0.86);
uniform float edge_softness : hint_range(0.05, 0.45) = 0.24;
uniform float drift_speed : hint_range(0.0, 2.0) = 0.22;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	float t = TIME * drift_speed;
	vec2 chunk_uv = UV * vec2(22.5, 12.0);

	float wave_x = sin(chunk_uv.x * 1.9 + t + cos(chunk_uv.y * 1.4 - t * 0.8) * 0.7);
	float wave_y = cos(chunk_uv.y * 2.1 - t * 0.9 + sin(chunk_uv.x * 1.6 + t * 0.6) * 0.7);
	float n1 = value_noise(chunk_uv * 1.6 + vec2(t * 0.45, -t * 0.35));
	float n2 = value_noise(chunk_uv * 3.2 - vec2(t * 0.3, t * 0.5));

	vec2 uv_offset = vec2(wave_x + (n1 - 0.5) * 1.4, wave_y + (n2 - 0.5) * 1.4) * vec2(0.011, 0.020);
	vec2 sample_uv = clamp(UV + uv_offset, vec2(0.0), vec2(1.0));

	float raw_mask = texture(mask_tex, sample_uv).r;
	float mist_grain = (n1 * 0.65 + n2 * 0.35) - 0.5;
	float edge_low = 0.5 - edge_softness;
	float edge_high = 0.5 + edge_softness;
	float fog_alpha = smoothstep(edge_low, edge_high, raw_mask + mist_grain * 0.22);

	float puff_shade = clamp(0.5 + mist_grain * 0.55 + (wave_x + wave_y) * 0.08, 0.0, 1.0);
	ALBEDO = mix(fog_color.rgb * 0.93, fog_color.rgb * 1.04, puff_shade);
	ALPHA = fog_color.a * fog_alpha;
}
