// Pozzanghera sotto i buchi del tetto: acqua scura e lucida con i cerchi delle gocce che cadono.
// I bordi sfumano su una maschera di rumore (niente quadrati), la riflessione la dà lo SSR.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, shadows_disabled;

uniform vec3 colore : source_color = vec3(0.03, 0.035, 0.032);
uniform float densita_gocce = 9.0;
uniform float seme = 0.0;

float caso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seme) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1, 0)), f.x), mix(caso(i + vec2(0, 1)), caso(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV - 0.5;
	float bordo = 0.42 + (rumore(UV * 5.0) - 0.5) * 0.22 + (rumore(UV * 13.0) - 0.5) * 0.08;
	float maschera = smoothstep(bordo, bordo - 0.06, length(uv));
	if (maschera < 0.01) {
		discard;
	}
	// Cerchi: per ogni cella una goccia che cade a un istante a caso e si allarga.
	vec2 p = UV * densita_gocce;
	vec2 onda = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 cella = floor(p + float(k) * 0.5);
		vec2 f = fract(p + float(k) * 0.5) - 0.5;
		float t = fract(TIME * 0.9 + caso(cella + float(k)));
		vec2 d = f - (vec2(caso(cella * 1.7), caso(cella * 2.3)) - 0.5) * 0.6;
		float r = length(d);
		float anello = sin((r - t * 0.45) * 60.0) * smoothstep(0.0, 0.08, t * 0.45 - r + 0.08) * (1.0 - t);
		onda += normalize(d + 1e-4) * anello * smoothstep(0.5, 0.0, r);
	}
	ALBEDO = colore;
	ALPHA = maschera;
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.35;
	NORMAL_MAP = vec3(0.5 + onda * 0.35, 1.0);
}
