// Skyline della Fase 1, vista dalla cima della torre: copia di Game/Atmosfera/skyline.gdshader
// con il suolo a quota `suolo` (la città è 109 m più in basso) e un banco di nebbia sotto `quota_banco`
// che inghiotte le basi delle torri. Torri lontane dello skyline (mesh LOD2 del kit in MultiMesh).
// PRIMA: torri intatte, qualche finestra accesa. DOPO: cime crollate a piani (solai spezzati a quote
// diverse, interno buio e fuliggine sul bordo), vetri rotti, colature di pioggia e verde sulle facciate.
// INSTANCE_CUSTOM: x quota del taglio (locale), y seme, z quota sotto cui il pezzo non c'è (il pezzo alto
// di una torre impilata, esterno.gd), w 1 se il taglio è un crollo, 0 se è netto (la giunta tra due pezzi).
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
// Incendi (DOPO): in una torre crollata su quattro bruciano ancora i piani sotto il crollo.
uniform float fuoco = 0.0;
// Vetri del DOPO: la maggior parte rotti (il buio delle stanze), gli altri sporchi e opachi.
uniform bool vetri_rotti = false;
// Nebbia propria: colore, densità, attenuazione con la quota e diffusione verso il sole.
uniform vec3 nebbia : source_color = vec3(0.75, 0.8, 0.85);
uniform float densita = 0.003;
uniform float quota_limpida = 140.0;
uniform float alleggerimento = 0.45;
uniform vec3 sole_dir = vec3(0.0, 0.25, 1.0);
uniform vec3 sole_colore : source_color = vec3(1.0, 0.8, 0.6);
uniform float diffusione = 0.12;
uniform float suolo = 0.0;
uniform float quota_banco = 40.0;
uniform float spessore_banco = 30.0;
uniform float ondulazione = 14.0;

varying vec3 locale;
varying vec3 mondo;
varying vec4 dati;

float caso(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// Rumore morbido per l'orlo del banco di nebbia, che ondeggia come gli strati di nuvole.
float rumore2(vec2 p) {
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
	locale = VERTEX;
	dati = INSTANCE_CUSTOM;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	const float PIANO = 3.4;
	if (locale.y < dati.z) {
		discard;
	}
	// Crollo: colonne di 5 m lungo le facciate, ognuna spezzata a un solaio diverso (da un piano sotto a
	// due sopra la quota del taglio), con il bordo sbrecciato. Senza crollo il taglio è netto.
	float bordo = 0.0;
	if (dati.w > 0.5) {
		vec2 colonna = floor(vec2(locale.x, locale.z) / 5.0);
		bordo = floor((caso(vec3(colonna, dati.y * 13.0)) - 0.34) * 3.2) * PIANO;
		bordo += (caso(vec3(floor(locale.x * 1.4), floor(locale.z * 1.4), dati.y * 3.0)) - 0.5) * 0.8;
	}
	float cima = dati.x + bordo;
	if (locale.y > cima) {
		discard;
	}
	vec4 c = texture(albedo_tex, UV) * albedo_colore;
	vec3 base = c.rgb;
	if (vetri_rotti) {
		// Celle delle lastre: un piano per riga, una lastra ogni metro e mezzo lungo la facciata.
		float lungo = (locale.x + locale.z) / 1.45;
		float rotto = step(0.38, caso(vec3(floor(lungo), floor(locale.y / PIANO), dati.y * 9.0)));
		base = mix(base * vec3(0.5, 0.55, 0.55), vec3(0.012, 0.013, 0.014), rotto);
	}
	if (rovina) {
		// Colature di pioggia: strisce scure verticali che partono da una cornice e sbiadiscono in basso.
		float striscia = caso(vec3(floor((locale.x + locale.z) * 0.8), dati.y, 4.0));
		float lungo_colatura = fract(locale.y / 13.0 + striscia * 3.7);
		base *= 1.0 - 0.32 * step(0.5, striscia) * smoothstep(0.0, 0.15, lungo_colatura) * (1.0 - lungo_colatura);
		// Sotto il crollo: cemento nudo e fuliggine per un paio di piani.
		if (dati.w > 0.5) {
			float vicino = 1.0 - smoothstep(0.0, 2.0 * PIANO, cima - locale.y);
			base = mix(base, base * 0.3 + vec3(0.018, 0.016, 0.014), vicino * 0.85);
		}
	}

	if (rovina) {
		// Verde che cola dalle cornici: più fitto in basso e sulle superfici rivolte in alto.
		vec3 n_mondo = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float macchie = caso(floor(locale * vec3(0.35, 0.22, 0.35)) + dati.y);
		float m = muschio * (0.55 + 0.45 * macchie) * (1.0 - smoothstep(10.0, 70.0, locale.y))
				+ smoothstep(0.6, 0.9, n_mondo.y) * 0.5;
		base = mix(base * 0.72, verde, clamp(m, 0.0, 0.85));
	}
	// Le facce di dietro (l'interno visto dal crollo o dai vetri rotti): stanze vuote e buie.
	if (!FRONT_FACING) {
		base *= 0.07;
	}
	float d = length(VERTEX);
	float sopra = mondo.y - suolo;
	float quota = clamp(sopra / quota_limpida, 0.0, 1.0);
	float f = 1.0 - exp(-d * densita * mix(1.0, alleggerimento, quota));
	// Banco di nebbia basso: sotto quota_banco le torri spariscono nel bianco sporco.
	// L'orlo non è una riga: sale e scende come le nuvole che scorrono (prima tagliava tutte le torri
	// alla stessa quota).
	float onda = (rumore2(mondo.xz * 0.011 + vec2(TIME * 0.012, TIME * 0.005)) * 0.65
			+ rumore2(mondo.xz * 0.04 + vec2(TIME * 0.03, 0.0)) * 0.35 - 0.5) * 2.0 * ondulazione;
	f = max(f, 1.0 - smoothstep(quota_banco - spessore_banco + onda, quota_banco + onda, sopra));
	vec3 v = normalize(mondo - CAMERA_POSITION_WORLD);
	vec3 col_nebbia = nebbia + sole_colore * diffusione * pow(max(dot(v, normalize(sole_dir)), 0.0), 8.0);
	ALBEDO = base * (1.0 - f);
	ROUGHNESS = ruvidita;
	METALLIC = metallo;
	SPECULAR = 0.5 * (1.0 - f);
	EMISSION = col_nebbia * f;
	if (fuoco > 0.0 && dati.w > 0.5 && fract(dati.y * 7.13) >= 0.72) {
		// Chiazze di fiamme nelle stanze dei due piani sotto il bordo, che tremolano.
		float vicino_fuoco = 1.0 - smoothstep(0.0, 1.8 * PIANO, cima - locale.y);
		float chiazze = step(0.42, caso(vec3(floor(locale.x / 2.2), floor(locale.y / PIANO), floor(locale.z / 2.2)) + dati.y));
		float tremito = 0.6 + 0.4 * sin(TIME * 6.3 + locale.x * 0.9 + dati.y * 40.0) * sin(TIME * 2.7 + locale.z * 1.3);
		float dentro_fuoco = FRONT_FACING ? 0.55 : 1.0;
		EMISSION += vec3(1.0, 0.4, 0.11) * fuoco * vicino_fuoco * chiazze * tremito * dentro_fuoco * (1.0 - f * 0.75);
	}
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
