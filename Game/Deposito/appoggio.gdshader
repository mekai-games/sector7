shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, unshaded;

void fragment() {
	vec2 d = abs(UV - 0.5);
	float sagoma = max(d.x,d.y) + min(d.x,d.y)*0.17;
	ALBEDO = vec3(0.017,0.019,0.015);
	ALPHA = 0.42 * (1.0 - smoothstep(0.33,0.47,sagoma));
}
