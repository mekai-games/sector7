shader_type spatial;
// Uovo dell'infezione (uovo.gd). La mesh è una sfera di raggio 0,5: qui prende la forma (più stretto
// in alto), respira, trema quando `agitazione` sale e qualcosa spinge da dentro. La membrana lascia
// passare la luce e si vede l'ombra dell'embrione rannicchiato che si muove. `aperto` = rotto: la parte
// alta sparisce lungo un bordo frastagliato e si vede l'interno, scuro e bagnato.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 interno : source_color = vec3(0.05, 0.012, 0.008);
// Membrana: cuoio grigio-bruno, opaca, bagnata solo in cima (la texture da sola è troppo chiara).
uniform vec3 tinta : source_color = vec3(0.4, 0.35, 0.3);
instance uniform float fase = 0.0;
instance uniform float agitazione = 0.0;
instance uniform float aperto = 0.0;

varying vec3 locale;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 v = VERTEX;
	float h = v.y + 0.5;
	// Forma: largo in basso, stretto in alto, un po' storto.
	float stringi = 1.0 - 0.32 * smoothstep(0.35, 1.0, h) + 0.06 * sin(v.y * 9.0 + fase);
	v.xz *= stringi;
	// Costole verticali appena accennate (il guscio è pelle tesa su nervature).
	float giro = atan(v.z, v.x);
	v += NORMAL * 0.012 * sin(giro * 10.0 + fase) * smoothstep(0.1, 0.6, h);
	// Respiro lento.
	float respiro = sin(TIME * 1.1 + fase) * 0.5 + 0.5;
	v += NORMAL * 0.012 * respiro;
	// Qualcosa spinge da dentro: un bozzo che gira attorno all'uovo.
	vec3 dir = normalize(vec3(sin(TIME * 0.9 + fase * 2.0), 0.35 + 0.3 * sin(TIME * 0.6), cos(TIME * 1.2 + fase)));
	float spinta = pow(max(dot(normalize(VERTEX), dir), 0.0), 7.0);
	v += NORMAL * spinta * (0.025 + 0.06 * agitazione);
	// Il tremito: scatti rapidi, più forti in alto.
	v.x += sin(TIME * 41.0 + fase) * 0.014 * agitazione * h;
	v.z += cos(TIME * 37.0 + fase * 1.7) * 0.014 * agitazione * h;
	locale = VERTEX;
	VERTEX = v;
}

void fragment() {
	float h = locale.y + 0.5;
	// Rotto: via la parte alta, bordo frastagliato.
	if (aperto > 0.5) {
		float a = atan(locale.z, locale.x);
		float bordo = 0.52 + 0.1 * sin(a * 7.0 + fase) + 0.07 * sin(a * 13.0 - fase * 2.0) + 0.05 * hash(vec2(floor(a * 9.0), fase));
		if (h > bordo) {
			discard;
		}
	}
	vec2 uv = UV * vec2(2.0, 1.4);
	vec3 o = texture(orm, uv).rgb;
	vec3 albedo = texture(colore, uv).rgb;
	// L'embrione: un'ombra rannicchiata a metà altezza che si sposta piano (di più quando trema).
	vec3 c = vec3(0.08 * sin(TIME * 0.7 + fase) + 0.05 * agitazione * sin(TIME * 9.0), -0.06, 0.08 * cos(TIME * 0.5 + fase));
	float embrione = smoothstep(0.42, 0.12, length((locale - c) * vec3(1.0, 1.3, 1.0)));
	albedo = mix(albedo, albedo * 0.3, embrione * 0.75);
	// In cima la croce dei petali che si apriranno: solchi scuri e bagnati.
	float ang = atan(locale.z, locale.x);
	float croce = smoothstep(0.82, 0.92, h) * smoothstep(0.22, 0.0, abs(sin(ang * 2.0 + fase * 0.1)));
	float cima = smoothstep(0.7, 0.95, h);
	albedo = mix(albedo, albedo * 0.18, croce);
	float dentro = FRONT_FACING ? 0.0 : 1.0;
	ALBEDO = mix(albedo * tinta, interno, dentro);
	NORMAL_MAP = texture(normale, uv).rgb;
	NORMAL_MAP_DEPTH = 0.55;
	AO = o.r;
	ROUGHNESS = dentro > 0.5 ? 0.12 : mix(clamp(0.45 + o.g * 0.35, 0.45, 0.8), 0.15, max(cima, croce));
	METALLIC = 0.0;
	SPECULAR = 0.32;
	SSS_STRENGTH = 0.9;
	SSS_TRANSMITTANCE_COLOR = vec4(0.55, 0.28, 0.1, 1.0);
	SSS_TRANSMITTANCE_DEPTH = 0.25 * (1.0 - embrione);
	SSS_TRANSMITTANCE_BOOST = 0.1;
	BACKLIGHT = vec3(0.12, 0.055, 0.02) * (1.0 - embrione * 0.8) * (1.0 - dentro);
}
