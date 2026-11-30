// Fumo delle rovine che bruciano (esterno.gd, `_fumo`): sbuffi scuri e morbidi rivolti alla camera, la
// parte bassa tinta dal fuoco. Si sfumano nella nebbia lontana come lo skyline.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 colore : source_color = vec3(0.2, 0.2, 0.2);
uniform vec3 nebbia : source_color = vec3(0.5, 0.57, 0.54);
uniform float densita = 0.0075;

varying float vita;
varying float seme;

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5);
	float b = fract(sin(dot(i + vec2(1, 0), vec2(127.1, 311.7))) * 43758.5);
	float c = fract(sin(dot(i + vec2(0, 1), vec2(127.1, 311.7))) * 43758.5);
	float d = fract(sin(dot(i + vec2(1, 1), vec2(127.1, 311.7))) * 43758.5);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	// Billboard che tiene la scala della particella.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
			MODEL_MATRIX[3]);
	vita = COLOR.a;
	seme = float(INSTANCE_ID);
}

void fragment() {
	vec2 q = UV - 0.5;
	float r = length(q) * 2.0;
	float n = rumore(UV * 4.0 + seme * 1.7) * 0.6 + rumore(UV * 9.0 - seme * 0.9) * 0.4;
	float a = (1.0 - smoothstep(0.35, 1.0, r + (n - 0.5) * 0.55)) * vita * 0.5;
	float d = length(VERTEX);
	float f = 1.0 - exp(-d * densita);
	ALBEDO = mix(colore, nebbia, f * 0.85);
	ALPHA = a * (1.0 - f * 0.6);
}
