shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;

uniform vec4 tint : source_color = vec4(1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.28;
varying float visibility;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float age = TIME * mix(0.16, 0.39, seed.g) + seed.r * TAU;
	vec3 drift = vec3(
		sin(age) * 0.12 + sin(age * 0.37 + seed.b * TAU) * 0.08,
		sin(age * 0.72 + seed.a * TAU) * 0.12,
		cos(age * 0.81) * 0.17
	);
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	center += (VIEW_MATRIX * vec4(drift, 0.0)).xyz;
	float distance_from_eye = length(center);
	visibility = smoothstep(0.45, 0.90, distance_from_eye)
		* (1.0 - smoothstep(9.0, 18.0, distance_from_eye))
		* mix(0.48, 0.95, seed.a)
		* mix(0.70, 1.0, 0.5 + 0.5 * sin(age * 0.88 + seed.b * TAU));
	float size = mix(0.010, 0.0225, seed.b);
	VERTEX = center + vec3(VERTEX.xy * size, 0.0);
}

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	ALBEDO = tint.rgb;
	ALPHA = (1.0 - smoothstep(0.10, 0.98, radius)) * visibility * strength;
}
