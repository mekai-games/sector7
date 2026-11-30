// Mare di nuvole sotto la torre: tre strati a quote diverse (esterno.gd, `_mare_di_nuvole`) che scorrono
// col vento a velocità diverse. Ogni strato è rumore frattale deformato: banchi che si gonfiano e si
// sfilacciano, più scuri dove sono densi. Lontano gli strati sfumano nel cielo: niente riga netta
// all'orizzonte (Fabio, 26/11: "uno strato troppo definito"). Costa poco: sette rumori a pixel per strato,
// e dentro la torre i muri li coprono prima di disegnarli.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 colore : source_color = vec3(0.5, 0.57, 0.54);
uniform vec3 colore_alto : source_color = vec3(0.66, 0.71, 0.69);
// Grandezza dei banchi (1 / metri) e vento (unità del rumore al secondo).
uniform float scala = 0.01;
uniform vec2 vento = vec2(0.012, 0.005);
// Soglia del rumore oltre cui c'è nuvola: più alta = strato più rotto.
uniform float copertura = 0.45;
uniform float forza = 1.0;
uniform float seme = 0.0;

varying vec3 mondo;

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

float frattale(vec2 p, int ottave) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < ottave; i++) {
		v += a * rumore(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v / (1.0 - pow(0.5, float(ottave)));
}

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mondo.xz * scala + vento * TIME + vec2(seme * 13.1, seme * 7.7);
	// I banchi si deformano piano mentre scorrono: non è una texture che trasla.
	vec2 deforma = vec2(frattale(p * 0.55 + vec2(3.1, TIME * 0.004), 2), frattale(p * 0.55 - vec2(1.7, TIME * 0.003), 2));
	float n = frattale(p + (deforma - 0.5) * 2.2, 3);
	float d = length(mondo.xz - CAMERA_POSITION_WORLD.xz);
	float lontano = smoothstep(40.0, 460.0, d);
	float nuvola = smoothstep(copertura, copertura + 0.3, n + lontano * 0.2);
	// Al bordo del piano lo strato si scioglie nel cielo.
	float bordo = 1.0 - smoothstep(650.0, 1150.0, d);
	ALBEDO = mix(colore * 0.8, colore_alto, smoothstep(0.35, 0.9, n));
	ALPHA = clamp(nuvola * mix(0.4, 1.0, lontano) * bordo * forza, 0.0, 1.0);
}
