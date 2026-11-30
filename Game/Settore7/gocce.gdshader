shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

uniform float age = 1.0;

void fragment() {
	float dist = length(UV - 0.5);
	float radius = 0.016 + age * 0.41;
	float ring = 1.0 - smoothstep(0.003, 0.013, abs(dist - radius));
	float echo = 1.0 - smoothstep(0.004, 0.012, abs(dist - radius * 0.68));
	ALBEDO = vec3(0.47, 0.59, 0.53);
	ALPHA = (ring * 0.36 + echo * 0.09) * pow(1.0 - age, 1.45);
}
