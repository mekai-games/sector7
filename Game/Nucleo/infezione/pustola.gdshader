shader_type spatial;
// Pustola dell'infezione: una vescica lucida piena di liquido torbido che pulsa e manda un barlume ambra
// (si vedono nel buio, poche e deboli). Sfera di raggio 0,5.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 pelle : source_color = vec3(0.16, 0.11, 0.06);
uniform vec3 liquido : source_color = vec3(0.62, 0.42, 0.12);
uniform float barlume = 0.6;
instance uniform float fase = 0.0;
// Pezzi uniti (infezione.gd, `_fondi`): fase, scala e la maschera della cupola nel colore dei vertici.
uniform bool da_colore = false;
varying float v_fase;

void vertex() {
	v_fase = da_colore ? COLOR.r * 6.2831853 : fase;
	float k = da_colore ? COLOR.b * 2.0 : 1.0;
	float cupola = da_colore ? COLOR.a : smoothstep(-0.2, 0.5, VERTEX.y);
	float t = TIME * 0.8 + v_fase;
	VERTEX += normalize(NORMAL) * 0.06 * k * (sin(t) * 0.5 + 0.5) * cupola;
}

void fragment() {
	float bordo = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float battito = 0.55 + 0.45 * sin(TIME * 0.8 + v_fase);
	ALBEDO = mix(pelle, liquido * 0.6, bordo);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	METALLIC = 0.0;
	// Il liquido dentro si vede al centro, dove la pelle è tesa e sottile.
	EMISSION = liquido * barlume * battito * pow(bordo, 2.5);
	SSS_STRENGTH = 0.8;
	SSS_TRANSMITTANCE_COLOR = vec4(liquido, 1.0);
	SSS_TRANSMITTANCE_DEPTH = 0.2;
}
