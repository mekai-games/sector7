// Frontale di un armadio server: griglia di LED verdi, ambra e rossi che lampeggiano ognuno al suo
// ritmo. Coordinate del mondo (le scatole unite non hanno UV): va sulle facce che guardano ±Z o ±X.
shader_type spatial;
render_mode diffuse_burley;

uniform vec3 colore_fondo : source_color = vec3(0.03, 0.035, 0.04);
uniform float passo = 0.045;
uniform float energia = 3.0;
uniform float accesi = 0.55;

varying vec3 mondo;
varying vec3 n_mondo;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_mondo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 sup = abs(n_mondo.z) > abs(n_mondo.x) ? mondo.xy : mondo.zy;
	vec2 cella = floor(sup / passo);
	vec2 dentro = fract(sup / passo) - 0.5;
	float caso = h21(cella);
	// Ogni LED: acceso se il suo rumore nel tempo supera la soglia; alcuni fissi, altri frenetici.
	float ritmo = mix(0.3, 9.0, h21(cella + 7.0));
	float stato = step(1.0 - accesi, h21(cella + floor(TIME * ritmo + caso * 10.0)));
	float punto = 1.0 - smoothstep(0.12, 0.2, length(dentro * vec2(1.0, 1.6)));
	vec3 tinta = caso < 0.7 ? vec3(0.2, 1.0, 0.35) : (caso < 0.92 ? vec3(1.0, 0.65, 0.1) : vec3(1.0, 0.12, 0.08));
	// Solo alcune righe hanno LED (le altre sono feritoie scure).
	float riga = step(0.5, h21(vec2(cella.y, 3.0)));
	ALBEDO = colore_fondo;
	ROUGHNESS = 0.5;
	METALLIC = 0.5;
	EMISSION = tinta * punto * stato * riga * energia;
}
