shader_type spatial;
render_mode cull_disabled;

void fragment() {
	vec2 p = UV;
	vec2 grid = max(vec2(0.0), 1.0 - abs(fract(p * vec2(12.0, 7.0)) - 0.5) * 37.0);
	float base_grid = max(grid.x, grid.y) * 0.09;
	float signal = 0.53 + 0.11 * sin(p.x * 18.0 + TIME * 2.0)
		+ 0.10 * pow(max(0.0, sin(p.x * 22.0 - TIME * 1.8)), 6.0);
	float trace = 1.0 - smoothstep(0.008, 0.025, abs(p.y - signal));
	float sweep = 1.0 - smoothstep(0.0, 0.20, fract(TIME * 0.42 - p.x));
	vec3 phosphor = vec3(0.19, 0.70, 0.50);
	ALBEDO = vec3(0.019, 0.036, 0.031);
	ROUGHNESS = 0.33;
	EMISSION = phosphor * (base_grid + trace * (0.26 + 0.40 * sweep));
}
