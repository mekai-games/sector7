// Vetro sporco con la pioggia: gocce ferme che tremano e rivoli che scendono, coordinate del mondo
// (nessuna UV richiesta: va bene anche sui vetri dei moduli del kit). Le gocce piegano la luce
// rifratta e la normale, così brillano con i lampi e la torcia.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;

uniform sampler2D dietro : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tinta : source_color = vec4(0.42, 0.5, 0.5, 0.18);
uniform float sporco = 0.35;
uniform float scala = 7.0;

varying vec3 mondo;
varying vec3 normale_mondo;

vec2 caso2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Rete di gocce: per ogni cella una goccia in un punto a caso; restituisce (forma, distanza x, y).
vec3 gocce(vec2 p, float tempo, float lente) {
	vec2 cella = floor(p);
	vec2 f = fract(p);
	vec2 c = caso2(cella);
	float y = fract(c.y - tempo * lente * (0.2 + c.x * 0.6));
	vec2 centro = vec2(0.2 + 0.6 * c.x, y);
	vec2 d = f - centro;
	d.y *= 1.6;
	float r = 0.08 + 0.1 * c.y;
	float forma = smoothstep(r, r * 0.4, length(d));
	// Scia sopra la goccia che scende.
	float scia = smoothstep(0.03, 0.0, abs(d.x)) * smoothstep(0.0, 0.35, d.y) * step(d.y, 0.5) * 0.35 * lente;
	return vec3(max(forma, scia), d);
}

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale_mondo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Piano del vetro: coordinata orizzontale lungo la facciata, verticale = quota.
	vec3 n = abs(normale_mondo);
	float lungo = n.z > n.x ? mondo.x : mondo.z;
	vec2 p = vec2(lungo, mondo.y) * scala;
	vec3 ferme = gocce(p, TIME, 0.0);
	vec3 scese = gocce(p * 0.6 + vec2(3.1, 0.0), TIME, 1.0);
	float g = max(ferme.x * 0.8, scese.x);
	vec2 piega = (ferme.yz * ferme.x + scese.yz * scese.x) * 0.06;
	vec3 sfondo = textureLod(dietro, SCREEN_UV + piega, g * 2.0).rgb;
	float macchie = fract(sin(dot(floor(p * 0.25), vec2(12.9, 78.2))) * 43758.5);
	ALBEDO = mix(sfondo * 0.85, tinta.rgb, tinta.a + sporco * macchie * 0.3);
	ALPHA = 1.0;
	ROUGHNESS = mix(0.35, 0.03, g);
	METALLIC = 0.0;
	SPECULAR = 0.6 + g * 0.4;
	NORMAL_MAP = vec3(0.5 + piega * 6.0, 1.0);
}
