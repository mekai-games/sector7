shader_type spatial;

uniform vec4 smalto : source_color = vec4(0.27, 0.40, 0.34, 1.0);
uniform vec4 stucco : source_color = vec4(0.34, 0.34, 0.29, 1.0);
uniform float lato = 0.15;
uniform float fuga = 0.003;
uniform float ruvidita = 0.44;

varying vec3 posizione_mondo;
varying vec3 normale_mondo;

float variazione(vec2 cella) {
	return fract(sin(dot(cella, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	posizione_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale_mondo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = abs(normale_mondo);
	vec2 piano = posizione_mondo.xy;
	if (n.y > max(n.x, n.z)) {
		piano = posizione_mondo.xz;
	} else if (n.x > n.z) {
		piano = posizione_mondo.zy;
	}
	vec2 griglia = piano / lato;
	vec2 dentro = fract(griglia);
	vec2 bordo = min(dentro, 1.0 - dentro);
	float dist = min(bordo.x, bordo.y);
	float aa = max(0.002, min(0.05, max(fwidth(griglia.x), fwidth(griglia.y)) * 0.5));
	float finitura = smoothstep(fuga / lato - aa, fuga / lato + aa, dist);
	float tono = mix(0.91, 1.08, variazione(floor(griglia)));
	float costa = smoothstep(fuga / lato, fuga / lato + 0.023, dist);
	ALBEDO = mix(stucco.rgb, smalto.rgb * tono * mix(0.88, 1.0, costa), finitura);
	ROUGHNESS = mix(0.92, ruvidita, finitura);
	SPECULAR = mix(0.24, 0.43, finitura);
}
