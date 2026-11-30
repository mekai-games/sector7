// Sfondo del titolo: il Prima e il Dopo dello stesso viale. Il confine tra le due epoche è
// morbido e oscilla piano, come un pendolo appeso sopra lo schermo.
shader_type canvas_item;

uniform sampler2D dopo : source_color, filter_linear_mipmap;
uniform float angolo = 0.0;            // inclinazione del confine (radianti)
uniform float morbidezza = 0.24;       // larghezza della sfumatura
uniform vec2 perno = vec2(0.5, -0.7);  // punto di sospensione (UV, sopra lo schermo)
uniform float aspetto = 1.7778;        // larghezza / altezza dell'immagine
uniform float zoom = 1.0;
uniform vec2 spostamento = vec2(0.0);
uniform float ombra_sinistra = 0.6;    // scurisce il lato del menu
uniform float vignetta = 0.35;

float caso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), u.x),
		mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 uv = (UV - 0.5) / zoom + 0.5 + spostamento;
	vec3 prima = texture(TEXTURE, uv).rgb;
	vec3 dopo_col = texture(dopo, uv).rgb;
	vec2 rel = (UV - perno) * vec2(aspetto, 1.0);
	vec2 asse = vec2(sin(angolo), cos(angolo));
	float lato = rel.x * asse.y - rel.y * asse.x;
	// il confine non è una riga netta: si sfrangia appena, come foglie o nebbia
	lato += (rumore(UV * vec2(4.0, 7.0) + TIME * 0.015) - 0.5) * 0.12;
	float m = smoothstep(-morbidezza, morbidezza, lato);
	vec3 col = mix(prima, dopo_col, m);
	// lato del menu più scuro e vignetta leggera
	float sx = smoothstep(0.0, 0.62, SCREEN_UV.x);
	col *= mix(1.0 - ombra_sinistra, 1.0, sx);
	vec2 v = SCREEN_UV - 0.5;
	col *= 1.0 - vignetta * smoothstep(0.25, 0.85, length(v * vec2(1.1, 1.0)));
	COLOR = vec4(col, 1.0);
}
