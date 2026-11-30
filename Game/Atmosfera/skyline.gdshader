// Torri lontane dello skyline (mesh LOD2 del kit in MultiMesh).
// PRIMA: torri intatte, qualche finestra accesa. DOPO: cime spezzate e verde sulle facciate.
// La nebbia è calcolata qui (più leggera in alto) perché le sagome si leggano come profondità.
shader_type spatial;
render_mode cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 albedo_colore : source_color = vec4(1.0);
uniform float ruvidita = 0.85;
uniform float metallo = 0.0;
// Finestre accese (solo vetri del PRIMA): frazione di celle accese e colore.
uniform bool finestre = false;
uniform float quota_accese = 0.06;
uniform vec3 luce_finestre : source_color = vec3(1.0, 0.66, 0.34);
uniform float energia_finestre = 0.5;
// Rovina (DOPO): taglio frastagliato sopra INSTANCE_CUSTOM.x (quota locale) e muschio.
uniform bool rovina = false;
uniform vec3 verde : source_color = vec3(0.16, 0.22, 0.12);
uniform float muschio = 0.35;
// Nebbia propria: colore, densità, attenuazione con la quota e diffusione verso il sole.
uniform vec3 nebbia : source_color = vec3(0.75, 0.8, 0.85);
uniform float densita = 0.003;
uniform float quota_limpida = 140.0;
uniform float alleggerimento = 0.45;
uniform vec3 sole_dir = vec3(0.0, 0.25, 1.0);
uniform vec3 sole_colore : source_color = vec3(1.0, 0.8, 0.6);
uniform float diffusione = 0.12;

varying vec3 locale;
varying vec3 mondo;
varying vec4 dati;

float caso(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	locale = VERTEX;
	dati = INSTANCE_CUSTOM;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (rovina) {
		float bordo = sin(locale.x * 0.9 + dati.y * 17.0) * 2.2 + sin(locale.z * 1.3 + dati.y * 5.0) * 1.6
				+ sin((locale.x + locale.z) * 3.1) * 0.7;
		if (locale.y > dati.x + bordo) {
			discard;
		}
	}
	vec4 c = texture(albedo_tex, UV) * albedo_colore;
	vec3 base = c.rgb;
	if (rovina) {
		// Verde che cola dalle cornici: più fitto in basso e sulle superfici rivolte in alto.
		vec3 n_mondo = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float macchie = caso(floor(locale * vec3(0.35, 0.22, 0.35)) + dati.y);
		float m = muschio * (0.55 + 0.45 * macchie) * (1.0 - smoothstep(10.0, 70.0, locale.y))
				+ smoothstep(0.6, 0.9, n_mondo.y) * 0.5;
		base = mix(base * 0.72, verde, clamp(m, 0.0, 0.85));
	}
	float d = length(VERTEX);
	float quota = clamp(mondo.y / quota_limpida, 0.0, 1.0);
	float f = 1.0 - exp(-d * densita * mix(1.0, alleggerimento, quota));
	vec3 v = normalize(mondo - CAMERA_POSITION_WORLD);
	vec3 col_nebbia = nebbia + sole_colore * diffusione * pow(max(dot(v, normalize(sole_dir)), 0.0), 8.0);
	ALBEDO = base * (1.0 - f);
	ROUGHNESS = ruvidita;
	METALLIC = metallo;
	SPECULAR = 0.5 * (1.0 - f);
	EMISSION = col_nebbia * f;
	if (finestre) {
		// Finestre strette raggruppate in appartamenti: ogni gruppo di 2-4 finestre di un piano
		// è acceso o spento insieme, con luce calda o (poche) azzurrina di uno schermo.
		vec3 seme = vec3(dati.y * 31.0, 0.0, dati.y * 7.0);
		float piano = floor(locale.y / 3.4);
		// Lungo la facciata: x + z vale per le facciate girate in tutte e due le direzioni.
		float lungo = (locale.x + locale.z) / 1.45;
		float largo_gruppo = 2.0 + floor(caso(vec3(piano, 1.0, 0.0) + seme) * 3.0);
		float gruppo = floor(lungo / largo_gruppo);
		float h = caso(vec3(gruppo, piano, 0.5) + seme);
		float dentro = fract(lungo);
		float in_piano = fract(locale.y / 3.4);
		float vetro = step(0.14, dentro) * step(dentro, 0.86) * step(0.22, in_piano) * step(in_piano, 0.8);
		if (h > 1.0 - quota_accese) {
			float tono = caso(vec3(gruppo, piano, 0.5) * 1.7 + 3.0);
			vec3 luce = tono > 0.85 ? vec3(0.55, 0.7, 1.0) : luce_finestre * mix(0.75, 1.15, tono);
			float tenda = mix(0.35, 1.0, caso(vec3(floor(lungo), piano, 2.0) + seme * 2.0));
			EMISSION += luce * tenda * vetro * energia_finestre * (1.0 - f * 0.85);
		}
	}
}
