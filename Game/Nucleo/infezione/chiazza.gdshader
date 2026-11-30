shader_type spatial;
// Chiazza dell'infezione posata su pavimento, parete o soffitto (PlaneMesh suddivisa: Y locale = fuori
// dalla superficie): biomassa, vene, resina del nido, crescita fungina. La superficie si alza davvero
// (altezza nel blu dell'ORM, texture da genera_infezione.py) e respira piano dove la carne è viva. Alfa
// dalla texture, a taglio: bordo netto, niente trasparenze da ordinare.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform vec3 tinta : source_color = vec3(1.0);
// Spessore massimo (metri) dove l'altezza è piena.
uniform float spessore = 0.06;
uniform float respiro = 0.25;
uniform float bagnato = 0.5;
uniform float specolare = 0.55;
// Luce che passa nei punti sottili (funghi, membrane): 0 = niente.
uniform float traslucido = 0.0;
uniform vec3 sotto_pelle : source_color = vec3(0.3, 0.16, 0.06);
instance uniform float fase = 0.0;
// Moltiplica lo spessore (pezzi grandi più alti, piccoli più bassi).
instance uniform float gonfio = 1.0;
// Pezzi uniti in una mesh sola per zona (infezione.gd, `_fondi`): fase e gonfio stanno nel colore dei vertici.
uniform bool da_colore = false;

void vertex() {
	float f = da_colore ? COLOR.r * 6.2831853 : fase;
	float g = da_colore ? COLOR.g * 2.0 : gonfio;
	float a = textureLod(colore, UV, 2.0).a;
	float h = textureLod(orm, UV, 1.0).b;
	float pieno = smoothstep(0.35, 0.95, a);
	float onda = sin(TIME * 0.7 + f + VERTEX.x * 2.3) * 0.5 + sin(TIME * 1.3 + VERTEX.z * 3.1 - f) * 0.5;
	// Fuori dalla superficie: la Y della PlaneMesh, cioè la sua normale (vale anche unita alle altre).
	VERTEX += normalize(NORMAL) * spessore * g * pieno * h * (1.0 + respiro * onda);
}

void fragment() {
	vec4 c = texture(colore, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 o = texture(orm, UV).rgb;
	ALBEDO = c.rgb * tinta;
	NORMAL_MAP = texture(normale, UV).rgb;
	NORMAL_MAP_DEPTH = 1.6;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = clamp(mix(o.g, o.g * 0.4, bagnato), 0.05, 1.0);
	METALLIC = 0.0;
	SPECULAR = specolare;
	// Sempre scritti (anche a zero): lasciati vuoti in un ramo davano valori sporchi e un alone accecante.
	BACKLIGHT = sotto_pelle * 0.25 * traslucido;
}
