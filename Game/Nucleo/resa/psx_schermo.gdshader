// Resa PSX a tutto schermo, sopra la scena e le braccia, sotto l'HUD:
// risoluzione bassa a pixel netti, colore a 15 bit con dithering Bayer 4x4, grana e vignetta.
shader_type canvas_item;

uniform sampler2D schermo : hint_screen_texture, filter_nearest;
// Altezza della risoluzione finta in pixel (la larghezza segue il formato dello schermo).
uniform float righe = 270.0;
// Livelli per canale: 31 = 15 bit come la PlayStation.
uniform float livelli = 31.0;
uniform float dithering : hint_range(0.0, 2.0) = 1.0;
uniform float grana : hint_range(0.0, 0.2) = 0.035;
uniform float vignetta : hint_range(0.0, 1.0) = 0.35;
uniform float contrasto = 1.06;

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[y * 4 + x]) + 0.5) / 16.0 - 0.5;
}

void fragment() {
	vec2 misura = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 bassa = vec2(floor(righe * misura.x / misura.y), righe);
	vec2 cella = floor(SCREEN_UV * bassa);
	vec2 uv = (cella + 0.5) / bassa;
	vec3 c = texture(schermo, uv).rgb;
	c = (c - 0.5) * contrasto + 0.5;
	float rumore = fract(sin(dot(cella + floor(TIME * 24.0) * 7.13, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	c += rumore * grana;
	c = floor(clamp(c, 0.0, 1.0) * livelli + 0.5 + bayer4(cella) * dithering) / livelli;
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - vignetta * smoothstep(0.25, 0.85, length(d * vec2(1.1, 1.0)));
	COLOR = vec4(c, 1.0);
}
