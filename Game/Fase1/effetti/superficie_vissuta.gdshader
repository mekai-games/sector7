// Superficie "vissuta" per pareti, pavimenti e soffitti della torre: PBR triplanare nelle coordinate
// del mondo (le scatole unite non hanno UV) con tutto ciò che rende un muro abbandonato credibile:
//   - variazione ampia di colore e rugosità (rompe la ripetizione della texture)
//   - sporco in basso lungo i muri e sotto il soffitto, a ogni piano (quota relativa al solaio)
//   - colature verticali e aloni d'umido sparsi
//   - pavimenti: polvere e opacità, chiazze più lucide e scure dove si è camminato o è entrata acqua
// Muro, pavimento o soffitto si decide dalla normale di ogni faccia: un solo materiale va bene ovunque.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tinta : source_color = vec4(1.0);
uniform float metri = 2.0;
uniform float forza_normale = 1.25;
uniform float sporco = 1.35;
uniform float colature = 1.25;
uniform float altezza_piano = 3.5;
uniform float quota_base = 0.0;
uniform vec3 colore_sporco : source_color = vec3(0.16, 0.14, 0.11);
uniform vec3 colore_umido : source_color = vec3(0.22, 0.2, 0.15);

varying vec3 mondo;
varying vec3 n_mondo;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += rumore(p) * a;
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_mondo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Campionamento triplanare: pesi dalle componenti della normale.
vec4 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}

// Voronoi: distanza dal bordo tra due celle (0 sul bordo). Serve per le crepe.
vec2 h22(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float bordo_celle(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + h22(i + g) - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return sqrt(d2) - sqrt(d1);
}

// Crepe sottili e frastagliate, solo in alcune zone (maschera a macchie).
float crepe(vec2 p, float zona) {
	// Prima la maschera (economica): il Voronoi si calcola solo dove ci sono crepe.
	float maschera = smoothstep(0.52, 0.68, fbm(p * 0.35 + zona));
	if (maschera <= 0.0) {
		return 0.0;
	}
	vec2 q = p * 1.3 + vec2(rumore(p * 3.0), rumore(p * 3.0 + 5.0)) * 0.3;
	float linea = 1.0 - smoothstep(0.0, 0.018, bordo_celle(q));
	return linea * maschera;
}

void fragment() {
	vec3 w = pow(abs(n_mondo), vec3(6.0));
	w /= (w.x + w.y + w.z);
	vec3 p = mondo / metri;
	vec3 albedo = tri(albedo_tex, p, w).rgb * tinta.rgb;
	float rough = tri(rough_tex, p, w).r;
	vec3 nm = tri(normal_tex, p, w).rgb;

	// Coordinate lungo la superficie per gli effetti (muro: lungo + quota; piano: x z).
	vec2 sup = abs(n_mondo.y) > 0.5 ? mondo.xz : vec2(mondo.x + mondo.z, mondo.y);
	float quota = mod(mondo.y - quota_base, altezza_piano);

	// Variazione ampia: macchie di tono e di rugosità a scala di metri.
	float macro = fbm(sup * 0.35);
	float micro = fbm(sup * 2.7);
	albedo *= mix(0.62, 1.12, macro) * mix(0.88, 1.06, micro);
	rough = clamp(rough * mix(0.85, 1.15, macro), 0.0, 1.0);
	float profondita = forza_normale;

	int tipo = n_mondo.y > 0.7 ? 1 : (n_mondo.y < -0.7 ? 2 : 0);
	if (tipo == 0) {
		// Muri: sporco che sale dal pavimento (fino a ~1 m, bordo irregolare) e fumo sotto il soffitto.
		float limite = 0.25 + 0.75 * fbm(sup * vec2(0.9, 0.25) + 3.0);
		float bordo_basso = 1.0 - smoothstep(limite * 0.4, limite, quota);
		float bordo_alto = smoothstep(altezza_piano - 1.1, altezza_piano - 0.3, quota) * (0.4 + 0.6 * fbm(sup * 0.9));
		// Colature: strisce verticali che scendono dal soffitto, di lunghezza diversa, sfrangiate.
		float colonna = rumore(vec2(sup.x * 2.4, 3.1));
		float lunghezza = rumore(vec2(sup.x * 1.3, 8.7));
		float colata = smoothstep(0.5, 0.8, colonna)
				* smoothstep(altezza_piano * (1.0 - lunghezza * 0.9), altezza_piano, quota)
				* (0.5 + 0.5 * rumore(vec2(sup.x * 14.0, sup.y * 0.5)));
		// Aloni d'umido: macchie grandi con il bordo (la linea dell'acqua asciugata) più scuro.
		float alone = fbm(sup * 0.22 + 4.0);
		float umido = smoothstep(0.5, 0.58, alone) * 0.55 + (smoothstep(0.55, 0.58, alone) - smoothstep(0.58, 0.62, alone)) * 0.6;
		// Muffa: puntini scuri raggruppati in alto e in basso.
		float punti = smoothstep(0.62, 0.75, rumore(sup * 38.0)) * smoothstep(0.45, 0.7, fbm(sup * 1.6 + 9.0));
		float muffa = punti * clamp(bordo_alto * 1.5 + bordo_basso, 0.0, 1.0);
		float s = clamp(bordo_basso * 0.9 + bordo_alto * 0.6, 0.0, 1.0) * sporco;
		albedo = mix(albedo, colore_sporco * (0.7 + 0.5 * micro), s * 0.75);
		albedo = mix(albedo, colore_umido * (0.7 + 0.4 * macro), clamp(colata * 0.6 + umido * 0.5, 0.0, 1.0) * colature);
		albedo = mix(albedo, vec3(0.05, 0.06, 0.04), muffa * 0.8 * sporco);
		albedo *= 1.0 - crepe(sup, 1.0) * 0.75;
		rough = mix(rough, 1.0, s * 0.4);
		rough = mix(rough, 0.4, colata * 0.45 * colature);
	} else if (tipo == 1) {
		// Pavimenti: polvere opaca a chiazze, zone più scure e lucide (acqua, passaggi).
		float polvere = smoothstep(0.42, 0.75, fbm(sup * 0.5 + 11.0));
		float bagnato = smoothstep(0.6, 0.76, fbm(sup * 0.3 + 23.0));
		albedo = mix(albedo, albedo * vec3(1.1, 1.07, 1.0) + vec3(0.05), polvere * 0.55 * sporco);
		rough = mix(rough, 1.0, polvere * 0.55 * sporco);
		albedo *= mix(1.0, 0.55, bagnato * colature);
		rough = mix(rough, 0.15, bagnato * colature);
		albedo *= 1.0 - crepe(sup * 0.8, 17.0) * 0.5;
	} else {
		// Soffitti: aloni gialli d'infiltrazione, annerimenti, crepe; rilievo più morbido.
		float alone = fbm(sup * 0.3 + 7.0);
		float anello = smoothstep(0.48, 0.56, alone) * (1.0 - smoothstep(0.56, 0.7, alone));
		albedo = mix(albedo, vec3(0.42, 0.34, 0.2) * albedo * 2.0, anello * 0.75 * colature);
		albedo = mix(albedo, colore_sporco, smoothstep(0.58, 0.82, alone) * 0.6 * sporco);
		albedo *= 1.0 - crepe(sup, 29.0) * 0.7;
		profondita *= 0.55;
	}

	ALBEDO = albedo;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = profondita;
}
