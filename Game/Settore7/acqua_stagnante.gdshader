shader_type spatial;
render_mode cull_disabled, depth_draw_never;

uniform bool puddle = false;

void fragment() {
	vec2 p = UV * vec2(3.1, 12.0);
	float a = sin(p.x * 7.0 + p.y * 2.0 + TIME * 0.70);
	float b = sin(p.y * 6.0 - p.x * 3.0 - TIME * 0.49);
	float incidence = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = mix(vec3(0.08, 0.12, 0.093), vec3(0.15, 0.22, 0.17), 0.5 + 0.23 * a * b);
	ROUGHNESS = 0.21;
	SPECULAR = 0.63;
	float edge = 1.0;
	if (puddle) {
		float radius = length((UV - 0.5) * 2.0);
		edge = 1.0 - smoothstep(0.72, 0.99, radius + a * b * 0.065);
	}
	ALPHA = mix(0.35, 0.75, incidence) * edge;
	NORMAL = normalize(NORMAL + vec3(a, b, 0.0) * 0.019);
}
