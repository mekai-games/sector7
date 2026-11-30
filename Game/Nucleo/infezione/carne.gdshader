shader_type spatial;
// Carne viva dell'infezione (organi, sacche, basi delle uova, tentacoli): pulsa piano e in modo
// irregolare, bagnata, con la luce che passa attraverso dove è sottile. Texture: texture/carne*.png.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec2 scala_uv = vec2(1.0);
uniform vec3 tinta : source_color = vec3(1.0);
// Ampiezza del respiro (metri) e battiti al secondo.
uniform float pulsazione = 0.02;
uniform float ritmo = 0.5;
// Lucido in più (0 = come la texture, 1 = bagnatissimo).
uniform float bagnato = 0.5;
instance uniform float fase = 0.0;
// Pezzi uniti in una mesh sola per zona (infezione.gd, `_fondi`): fase e scala nel colore dei vertici.
uniform bool da_colore = false;

void vertex() {
	float f = da_colore ? COLOR.r * 6.2831853 : fase;
	float k = da_colore ? COLOR.b * 2.0 : 1.0;
	float t = TIME * ritmo * 6.2831 + f;
	// Due onde sfasate: un battito che non è mai uguale a sé stesso.
	float onda = sin(t) * 0.65 + sin(t * 2.37 + 1.3) * 0.35;
	// Rigonfiamenti che scorrono sulla superficie (qualcosa che si muove sotto la pelle).
	float scorre = sin(VERTEX.x * 9.0 + TIME * 1.1 + f) * sin(VERTEX.y * 7.0 - TIME * 0.8)
			* sin(VERTEX.z * 8.0 + TIME * 0.9 - f);
	VERTEX += normalize(NORMAL) * pulsazione * k * (0.35 + onda * 0.55 + scorre * 0.5);
}

void fragment() {
	vec2 uv = UV * scala_uv;
	vec3 o = texture(orm, uv).rgb;
	ALBEDO = texture(colore, uv).rgb * tinta;
	NORMAL_MAP = texture(normale, uv).rgb;
	NORMAL_MAP_DEPTH = 1.4;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = clamp(mix(o.g, o.g * 0.35, bagnato), 0.06, 1.0);
	METALLIC = 0.0;
	SPECULAR = 0.55;
	SSS_STRENGTH = 0.5;
	SSS_TRANSMITTANCE_COLOR = vec4(0.45, 0.06, 0.03, 1.0);
	SSS_TRANSMITTANCE_DEPTH = 0.12;
	SSS_TRANSMITTANCE_BOOST = 0.1;
	BACKLIGHT = vec3(0.1, 0.018, 0.012);
}
