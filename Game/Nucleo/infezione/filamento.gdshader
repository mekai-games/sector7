shader_type spatial;
// Filamenti della tana (infezione.gd, `tana`): fili sottili di carne che escono dalla biomassa e si
// muovono da soli, lenti, ognuno col suo ritmo; ogni tanto uno scatta. MultiMesh: la mesh di un filo va da
// y = 0 (radice) a y = 1 (punta), la lunghezza la dà la scala dell'istanza. INSTANCE_CUSTOM: x fase,
// y ritmo, z quanto pende (fili dal soffitto e dai muri).
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 radice_col : source_color = vec3(0.035, 0.02, 0.014);
uniform vec3 punta_col : source_color = vec3(0.3, 0.22, 0.12);
uniform float ondeggia = 0.07;

varying float h;

void vertex() {
	h = VERTEX.y;
	float fase = INSTANCE_CUSTOM.x * 6.2831;
	float ritmo = 0.6 + INSTANCE_CUSTOM.y * 1.2;
	float t = TIME * ritmo + fase;
	// Serpeggia: due onde che salgono lungo il filo, più ampie verso la punta.
	float k = h * h;
	vec3 sposta = vec3(sin(t + h * 3.0), 0.0, cos(t * 1.27 + h * 2.4)) * ondeggia * k;
	// Lo scatto: ogni tanto un filo si contrae e si torce.
	float scatto = pow(max(sin(TIME * 0.7 + fase * 3.1), 0.0), 24.0);
	sposta += vec3(sin(TIME * 23.0 + fase), 0.0, cos(TIME * 19.0 + fase)) * 0.04 * scatto * k;
	VERTEX += sposta;
	VERTEX.y *= 1.0 - 0.18 * scatto;
}

void fragment() {
	vec3 c = mix(radice_col, punta_col, smoothstep(0.1, 1.0, h));
	ALBEDO = c;
	ROUGHNESS = mix(0.18, 0.45, h);
	SPECULAR = 0.6;
	METALLIC = 0.0;
	SSS_STRENGTH = 0.4;
	SSS_TRANSMITTANCE_COLOR = vec4(0.4, 0.2, 0.06, 1.0);
	SSS_TRANSMITTANCE_DEPTH = 0.02;
	BACKLIGHT = vec3(0.06, 0.03, 0.01) * h;
}
