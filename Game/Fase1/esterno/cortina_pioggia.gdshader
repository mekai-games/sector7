// Cortina di pioggia lontana: strisce sottili che scendono su un cilindro attorno alla torre.
// `ripetizioni.x` = colonne attorno al cilindro, `ripetizioni.y` = celle in altezza. In ogni cella
// di ogni colonna cade al più una goccia corta, con fase e velocità proprie.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float forza = 0.4;
uniform vec2 ripetizioni = vec2(600.0, 12.0);
uniform vec3 colore : source_color = vec3(0.74, 0.8, 0.82);
uniform float velocita = 1.4;
uniform float lunghezza_goccia = 0.07;
uniform float spessore = 0.035;

float caso(vec2 x) {
	return fract(sin(dot(x, vec2(91.3458, 47.2131))) * 47453.5453);
}

void fragment() {
	float u = UV.x * ripetizioni.x;
	float colonna = floor(u);
	float dentro = fract(u);
	float v = velocita * (0.75 + caso(vec2(colonna, 1.0)) * 0.6);
	// UV.y cresce verso il basso del cilindro: per scendere la fase deve diminuire col tempo.
	float y = UV.y * ripetizioni.y - TIME * v + caso(vec2(colonna, 2.0)) * 17.0;
	float cella = floor(y);
	float t = fract(y);
	// Non tutte le celle hanno una goccia: la cortina resta rada e non fa righe regolari.
	float presente = step(0.45, caso(vec2(colonna, cella)));
	// La testa della goccia (in basso) è la più chiara, la coda sfuma verso l'alto.
	float goccia = smoothstep(0.0, lunghezza_goccia, t) * step(t, lunghezza_goccia);
	float linea = 1.0 - smoothstep(0.0, spessore, abs(dentro - 0.5));
	float bordi = smoothstep(0.0, 0.15, UV.y) * smoothstep(1.0, 0.8, UV.y);
	ALBEDO = colore;
	ALPHA = clamp(presente * goccia * linea * bordi * forza, 0.0, 1.0);
}
