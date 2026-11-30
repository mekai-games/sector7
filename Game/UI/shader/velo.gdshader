// Velo dietro i pannelli: sfoca e scurisce quello che c'è sotto (il gioco in pausa, il documento).
shader_type canvas_item;

uniform sampler2D schermo : hint_screen_texture, filter_linear;
uniform float forza : hint_range(0.0, 1.0) = 1.0;
uniform float raggio = 6.0;        // in pixel
uniform float scuro = 0.62;
uniform vec3 tinta : source_color = vec3(0.04, 0.06, 0.055);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * raggio * forza;
	vec3 c = vec3(0.0);
	float peso = 0.0;
	// disco di campioni: due anelli e il centro
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 0.5236;
		vec2 d = vec2(cos(a), sin(a));
		c += texture(schermo, SCREEN_UV + d * px).rgb;
		c += texture(schermo, SCREEN_UV + d * px * 0.5 + vec2(-d.y, d.x) * px * 0.25).rgb;
		peso += 2.0;
	}
	c += texture(schermo, SCREEN_UV).rgb * 2.0;
	peso += 2.0;
	c /= peso;
	vec3 velato = mix(c, tinta, scuro);
	vec2 v = SCREEN_UV - 0.5;
	velato *= 1.0 - 0.35 * smoothstep(0.3, 0.85, length(v));
	COLOR = vec4(mix(texture(schermo, SCREEN_UV).rgb, velato, forza), 1.0);
}
