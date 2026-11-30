shader_type spatial;
// Pelle e vestiti dei cadaveri (Game/Fase1/effetti/cadaveri.gd), sulla texture del modello Rocketbox.
// Pelle cerea, grigia e verdastra, con i lividi viola dove il sangue è sceso (le parti rivolte a terra);
// vestiti sporchi e scoloriti. Attorno a una o due ferite (punti nel mondo) il sangue inzuppa tutto con
// un bordo irregolare, cola verso il basso in rivoli e schizza attorno: bruno e opaco dove è secco,
// quasi nero e lucido dove è spesso. Al centro delle ferite aperte la carne viva, con l'osso qua e là.
// Le macchie seguono il corpo nel mondo (fermo), non le cuciture delle UV.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float rugosita = 0.8;
// 1 sulla testa: quasi tutta pelle (capelli a parte).
uniform float pelle_testa = 0.0;
uniform vec3 ferita_a = vec3(0.0);
uniform float raggio_a = 0.0;
uniform float aperta_a = 0.0;
uniform vec3 ferita_b = vec3(0.0);
uniform float raggio_b = 0.0;
uniform float aperta_b = 0.0;
// Moncherini: fino a due punti dove l'arto è stato strappato (sangue e carne attorno).
uniform vec3 strappo_a = vec3(0.0);
uniform float strappo_a_r = 0.0;
uniform vec3 strappo_b = vec3(0.0);
uniform float strappo_b_r = 0.0;
// Macchie sparse di sangue e sporco su tutto il corpo (0..1).
uniform float sporco = 0.6;
uniform float seme = 0.0;

varying vec3 mondo;
varying vec3 n_mondo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_mondo = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float caso(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float rumore(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(caso(i), caso(i + vec3(1, 0, 0)), f.x), mix(caso(i + vec3(0, 1, 0)), caso(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(caso(i + vec3(0, 0, 1)), caso(i + vec3(1, 0, 1)), f.x), mix(caso(i + vec3(0, 1, 1)), caso(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float frattale(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * rumore(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return s / 0.9375;
}

// Sangue attorno a un punto: inzuppato (bordo frastagliato), rivoli che scendono sotto, schizzi attorno.
float zuppo(vec3 f, float r, float n) {
	if (r <= 0.0) {
		return 0.0;
	}
	float d = distance(mondo, f);
	float attorno = 1.0 - smoothstep(r * (0.5 + 0.7 * n), r * (1.0 + 0.6 * n), d);
	vec3 q = mondo - f;
	float rivoli = smoothstep(0.5, 0.7, rumore(vec3(mondo.x * 24.0, mondo.y * 2.2, mondo.z * 24.0) + seme));
	float sotto = (1.0 - step(0.03, q.y)) * (1.0 - smoothstep(r * 1.1, r * 3.0, length(q.xz))) * (1.0 - smoothstep(0.0, 1.2, -q.y));
	float schizzi = smoothstep(0.8, 0.86, rumore(mondo * 36.0 + seme * 3.0)) * (1.0 - smoothstep(r, r * 3.8, d));
	return clamp(attorno + rivoli * sotto + schizzi, 0.0, 1.0);
}

// Carne viva al centro di una ferita aperta.
float viva(vec3 f, float r, float aperta, float n) {
	if (r <= 0.0 || aperta <= 0.0) {
		return 0.0;
	}
	float d = distance(mondo, f);
	float dentro = r * 0.42 * aperta * (0.6 + 0.8 * n);
	return 1.0 - smoothstep(dentro * 0.7, dentro, d);
}

void fragment() {
	vec4 a = texture(albedo_tex, UV);
	vec3 c = a.rgb;
	float n = frattale(mondo * 6.0 + seme);
	float n2 = frattale(mondo * 17.0 - seme);
	vec3 nm = normalize(n_mondo);
	// Pelle: calda e poco satura nella texture (mani, viso, braccia). Sulla testa quasi tutto.
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / max(mx, 0.001);
	// Il rosso più del verde, il verde più del blu, né troppo scura né troppo satura (capelli e vestiti no).
	float gr = c.g / max(c.r, 0.001);
	float tono = step(c.b, c.g + 0.02) * step(c.g, c.r) * smoothstep(0.45, 0.55, gr) * (1.0 - smoothstep(0.86, 0.95, gr));
	float pelle = tono * smoothstep(0.22, 0.34, mx) * smoothstep(0.14, 0.24, sat) * (1.0 - smoothstep(0.55, 0.7, sat));
	pelle = max(pelle, pelle_testa * tono * smoothstep(0.16, 0.28, mx) * smoothstep(0.1, 0.2, sat));
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	// Morto da ore: pelle cerea, grigia e verdastra, più scura nelle pieghe.
	vec3 cerea = lum * vec3(0.66, 0.72, 0.68) * (0.8 + 0.3 * n2);
	// Lividi: il sangue sceso nelle parti rivolte a terra, viola e rosso scuro.
	float giu = smoothstep(-0.05, -0.55, nm.y) * (0.5 + 0.5 * n);
	vec3 livido = vec3(0.1, 0.03, 0.05) * (0.6 + 0.6 * n2);
	vec3 pel = mix(mix(c * 0.8, cerea, 0.65), livido, giu * 0.8);
	// Vestiti: sporchi, scoloriti, impolverati, più scuri.
	vec3 ves = mix(c, vec3(lum), 0.3) * (0.42 + 0.25 * n);
	vec3 base = mix(ves, pel, pelle);
	// Sangue.
	float s = max(zuppo(ferita_a, raggio_a, n), zuppo(ferita_b, raggio_b, n));
	s = max(s, max(zuppo(strappo_a, strappo_a_r, n), zuppo(strappo_b, strappo_b_r, n)));
	s = max(s, smoothstep(0.74, 0.8, n) * sporco * 0.6);
	s = clamp(s, 0.0, 1.0);
	float spesso = s * smoothstep(0.35, 0.85, n2 + s * 0.35);
	// Sulla stoffa il sangue si assorbe: più scuro, umido ma non lucido. Sulla pelle resta in superficie.
	vec3 sangue = mix(vec3(0.055, 0.016, 0.011), vec3(0.024, 0.0018, 0.0012), spesso);
	sangue = mix(sangue * vec3(0.6, 0.45, 0.45), sangue, pelle);
	vec3 col = mix(base, sangue, s * 0.96);
	// Carne viva: rosso cupo, pieghe nere, l'osso che si vede.
	float k = max(viva(ferita_a, raggio_a, aperta_a, n), viva(ferita_b, raggio_b, aperta_b, n));
	k = max(k, max(viva(strappo_a, strappo_a_r, 1.0, n), viva(strappo_b, strappo_b_r, 1.0, n)));
	vec3 carne = mix(vec3(0.11, 0.009, 0.007), vec3(0.022, 0.0015, 0.001), smoothstep(0.42, 0.72, n2));
	carne = mix(carne, vec3(0.36, 0.32, 0.25), smoothstep(0.87, 0.91, rumore(mondo * 48.0)) * 0.7);
	col = mix(col, carne, k);
	ALBEDO = col;
	float r = mix(0.92, rugosita, pelle);
	// Lucido solo dove è spesso e in superficie (pelle, carne); la stoffa zuppa è solo un po' umida.
	float bagnato = spesso * mix(0.35, 1.0, pelle) * smoothstep(0.55, 0.85, spesso);
	r = mix(r, 0.62, s * (1.0 - pelle) * 0.6);
	r = mix(r, 0.12, clamp(bagnato + k * 0.6, 0.0, 1.0));
	ROUGHNESS = clamp(r, 0.08, 1.0);
	SPECULAR = 0.35 + bagnato * 0.3 + k * 0.2;
}
