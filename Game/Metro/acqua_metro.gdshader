shader_type spatial;
// Acqua ferma della metro: scura e torbida, increspature lente in coordinate del mondo (non
// dipende dalle UV del modello), un velo di riflesso radente. Non lascia mai vedere il vuoto:
// è quasi opaca e, vista dall'alto, sembra profonda.
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 fondo : source_color = vec3(0.035, 0.05, 0.042);
uniform vec3 superficie : source_color = vec3(0.10, 0.14, 0.115);
uniform float opacita : hint_range(0.0, 1.0) = 0.9;

varying vec3 mondo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mondo.xz;
	float a = sin(p.x * 1.7 + p.y * 0.6 + TIME * 0.35);
	float b = sin(p.y * 2.3 - p.x * 0.9 - TIME * 0.27);
	float c = sin((p.x + p.y) * 4.1 + TIME * 0.6) * 0.35;
	float onde = (a * b + c) * 0.5;
	float radente = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(fondo, superficie, 0.5 + 0.5 * onde) ;
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.7;
	ALPHA = mix(opacita, 1.0, radente);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(onde * 0.06, 0.0, (a - b) * 0.04, 0.0)).xyz);
}
