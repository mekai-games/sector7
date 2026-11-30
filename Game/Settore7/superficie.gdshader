shader_type spatial;
render_mode cull_disabled;

uniform sampler2D atlas : source_color, filter_linear, repeat_disable, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D surface_grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grain_scale = 1.3;
uniform float wear = 0.12;
uniform float relief = 0.0003;
uniform float saturation = 0.78;
uniform float exposure = 0.82;
uniform float roughness = 0.76;
uniform float metallic = 0.0;
uniform float weathering = 0.0;
uniform float waterline = 0.0;
uniform float floor_joints = 0.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 weights = pow(abs(normalize(world_normal)), vec3(4.0));
	weights /= weights.x + weights.y + weights.z;
	vec3 p = world_pos * grain_scale;
	float grain = dot(weights, vec3(
		texture(surface_grain, p.zy).r,
		texture(surface_grain, p.xz).r,
		texture(surface_grain, p.xy).r
	));
	float finish = clamp((grain - 0.66) * 1.65, -0.6, 0.36);
	vec3 base = texture(atlas, UV).rgb * tint.rgb;
	float luminance = dot(base.rgb, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(vec3(luminance), base, saturation) * exposure * (1.0 + finish * wear);
	ROUGHNESS = clamp(roughness + finish * wear, 0.18, 0.98);
	METALLIC = metallic;
	if (weathering > 0.0) {
		vec3 slow = world_pos * 0.24;
		float mottling = dot(weights, vec3(
			texture(surface_grain, slow.zy).r,
			texture(surface_grain, slow.xz).r,
			texture(surface_grain, slow.xy).r
		));
		float dirt = smoothstep(0.40, 0.78, mottling + finish * 0.24);
		vec3 oxidised = mix(vec3(luminance) * vec3(0.43, 0.43, 0.37),
			vec3(0.21, 0.106, 0.052), metallic * 0.48);
		ALBEDO = mix(ALBEDO, oxidised, dirt * 0.45 * weathering);
		if (waterline > 0.0) {
			float line = waterline + (mottling - 0.5) * 0.12;
			float damp = 1.0 - smoothstep(line - 0.14, line + 0.035, world_pos.y);
			ALBEDO *= mix(vec3(1.0), vec3(0.54, 0.60, 0.53), damp);
			ROUGHNESS = mix(ROUGHNESS, 0.54, damp * 0.62);
		}
	}

	if (floor_joints > 0.0 && abs(world_normal.y) > 0.8) {
		vec2 axis = abs(fract(world_pos.xz / vec2(1.28, 1.16)) - 0.5);
		float seam = max(axis.x, axis.y);
		ALBEDO *= 1.0 - floor_joints * smoothstep(0.477, 0.498, seam);
	}

	// Perturb the lit surface in view space from the metric height field.
	vec3 n = normalize(NORMAL);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 bx = cross(dy, n);
	vec3 by = cross(n, dx);
	float det = dot(dx, bx);
	if (abs(det) > 0.00000001) {
		vec3 slope = (bx * dFdx(finish) + by * dFdy(finish)) * (relief / det);
		NORMAL = normalize(n - slope / max(1.0, length(slope) * 4.0));
	}
}
