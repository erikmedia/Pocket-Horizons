shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 ribbon_color : source_color = vec4(0.96, 0.98, 1.0, 0.55);
uniform float scroll_speed = 1.4;
uniform float dash_repeat = 2.0;

void fragment() {
	float scrolled = fract(UV.x * dash_repeat - TIME * scroll_speed);
	float dash = smoothstep(0.0, 0.2, scrolled) * (1.0 - smoothstep(0.55, 0.85, scrolled));

	float end_fade = smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x));
	float edge_fade = smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.65, 1.0, UV.y));

	ALBEDO = ribbon_color.rgb;
	ALPHA = ribbon_color.a * dash * end_fade * edge_fade;
}
