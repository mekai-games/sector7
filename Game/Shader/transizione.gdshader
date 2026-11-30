// Effetto a schermo del cambio di epoca.
shader_type canvas_item;

uniform sampler2D schermo : hint_screen_texture, filter_linear;
uniform float forza : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tinta : source_color = vec3(0.8, 1.0, 0.9);

void fragment() {
	vec2 c = SCREEN_UV - 0.5;
	float d = length(c);
	vec2 off = c * forza * 0.07;
	vec3 col = vec3(
		texture(schermo, SCREEN_UV + off).r,
		texture(schermo, SCREEN_UV).g,
		texture(schermo, SCREEN_UV - off).b);
	float bande = sin(SCREEN_UV.y * 140.0 + TIME * 60.0) * 0.5 + 0.5;
	col = mix(col, tinta, forza * 0.8 * (0.65 + 0.35 * bande));
	col += forza * smoothstep(0.15, 0.75, d) * 0.35;
	COLOR = vec4(col, 1.0);
}
