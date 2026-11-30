// Filtro a tutto schermo sopra il 3D (sotto l'HUD): l'occhio di chi ha paura.
//   - viraggio: ombre verso il verde-blu freddo, luci verso l'ambra calda (contrasto caldo/freddo)
//   - vignetta morbida che si stringe e pulsa con il battito (`paura` 0..1)
//   - aberrazione cromatica solo ai bordi, grana fine che cambia a ogni fotogramma
//   - PSX leggero (`psx` 0..1): risoluzione finta a pixel netti, colore ridotto con retinatura Bayer
shader_type canvas_item;

uniform sampler2D schermo : hint_screen_texture, filter_nearest;
uniform float psx = 1.0;
// Altezza della risoluzione finta (la larghezza segue il formato): più alta = effetto più leggero.
uniform float righe = 432.0;
// Livelli per canale (31 = 15 bit della PlayStation; più alto = più morbido).
uniform float livelli = 40.0;
uniform float retinatura = 0.5;
uniform float grana = 0.045;
uniform float vignetta = 0.42;
uniform float aberrazione = 0.0022;
uniform float paura = 0.0;
uniform float battito = 0.0;
uniform vec3 ombre_tinta : source_color = vec3(0.86, 0.98, 1.04);
uniform vec3 luci_tinta : source_color = vec3(1.06, 1.0, 0.9);

float h(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[y * 4 + x]) + 0.5) / 16.0 - 0.5;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// PSX: si campiona al centro di celle grandi (pixel della risoluzione finta).
	vec2 misura = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 bassa = vec2(floor(righe * misura.x / misura.y), righe);
	vec2 cella = floor(SCREEN_UV * bassa);
	uv = mix(uv, (cella + 0.5) / bassa, step(0.5, psx));
	vec2 dal_centro = uv - 0.5;
	float r = length(dal_centro * vec2(1.0, 0.8));
	// Aberrazione: i canali si separano verso i bordi (e un po' di più con la paura).
	vec2 sposta = dal_centro * r * (aberrazione + paura * 0.003) * 4.0;
	vec2 uv_r = uv + sposta;
	vec2 uv_b = uv - sposta;
	if (psx > 0.5) {
		// Anche i canali spostati cadono su pixel interi della risoluzione finta: niente frange arcobaleno.
		uv_r = (floor(uv_r * bassa) + 0.5) / bassa;
		uv_b = (floor(uv_b * bassa) + 0.5) / bassa;
	}
	vec3 c;
	c.r = texture(schermo, uv_r).r;
	c.g = texture(schermo, uv).g;
	c.b = texture(schermo, uv_b).b;
	// Viraggio caldo/freddo in base alla luminosità.
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 tinta = mix(ombre_tinta, luci_tinta, smoothstep(0.05, 0.6, lum));
	c *= tinta;
	// Desaturazione leggera.
	c = mix(vec3(lum), c, 0.88);
	// Vignetta: più stretta con la paura, pulsa con il battito.
	float v = vignetta + paura * 0.25 + battito * 0.12 * paura;
	c *= 1.0 - smoothstep(0.38, 0.95, r) * v;
	// Grana: rumore che cambia a ogni fotogramma, più visibile nelle zone scure.
	float n = h(cella + fract(TIME * 7.13) * 100.0) - 0.5;
	c += n * grana * (1.0 - lum * 0.6);
	// PSX: colore ridotto a pochi livelli per canale, con la retinatura che rompe le bande.
	vec3 ridotto = floor(clamp(c, 0.0, 1.0) * livelli + 0.5 + bayer4(cella) * retinatura) / livelli;
	c = mix(c, ridotto, psx);
	COLOR = vec4(c, 1.0);
}
