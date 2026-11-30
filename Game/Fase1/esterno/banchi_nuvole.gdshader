// Banchi di nuvole basse che passano tra le torri (esterno.gd, `_banchi`): quad grandi, dritti verso la
// camera, che il vertex shader fa scorrere col vento e ricomincia dall'altra parte (niente lavoro sulla CPU).
// Si sfumano quando sono vicini alla camera, ai capi del giro e nella nebbia lontana.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 colore : source_color = vec3(0.6, 0.66, 0.63);
uniform vec3 ombra : source_color = vec3(0.42, 0.48, 0.46);
uniform float velocita = 2.2;
// Lunghezza del giro lungo X (m): un banco esce da una parte e rientra dall'altra.
uniform float giro = 1400.0;
uniform float forza = 0.55;

varying float sfuma;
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
	vec3 centro = MODEL_MATRIX[3].xyz;
	seme = INSTANCE_CUSTOM.x;
	float x = mod(centro.x + TIME * velocita * (0.7 + INSTANCE_CUSTOM.y * 0.6) + giro * 0.5, giro) - giro * 0.5;
	centro.x = x;
	vec2 misura = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	// Dritto (gira solo attorno al verticale): visti da sopra restano banchi, non dischi.
	vec3 avanti = centro - CAMERA_POSITION_WORLD;
	vec3 destra = normalize(vec3(avanti.z, 0.0, -avanti.x) + vec3(1e-4, 0.0, 0.0));
	vec3 p = centro + destra * VERTEX.x * misura.x + vec3(0.0, VERTEX.y * misura.y, 0.0);
	float d = length(p - CAMERA_POSITION_WORLD);
	sfuma = (1.0 - smoothstep(giro * 0.36, giro * 0.5, abs(x))) * smoothstep(45.0, 140.0, d);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, 2.0);
	float n = rumore(UV * vec2(5.0, 2.5) + seme * 17.0) * 0.6 + rumore(UV * vec2(11.0, 5.0) - seme * 5.0 + TIME * 0.01) * 0.4;
	float forma = 1.0 - smoothstep(0.25, 1.0, length(q * vec2(1.0, 1.25)) + (n - 0.5) * 0.7);
	ALBEDO = mix(ombra, colore, smoothstep(-0.6, 0.6, -q.y + (n - 0.5)));
	ALPHA = clamp(forma * sfuma * forza, 0.0, 1.0);
}
