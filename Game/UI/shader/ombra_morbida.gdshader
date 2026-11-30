// Ombra morbida di un foglio appoggiato: un rettangolo sfumato, più scuro verso il basso.
shader_type canvas_item;

uniform float margine = 40.0;      // pixel di sfumatura attorno al foglio
uniform float opacita = 0.55;
uniform vec2 dimensione = vec2(500.0, 700.0);  // dimensione del nodo in pixel

void fragment() {
	vec2 p = UV * dimensione;
	vec2 dentro = clamp(p, vec2(margine), dimensione - vec2(margine));
	float d = length(p - dentro) / margine;
	float a = (1.0 - smoothstep(0.0, 1.0, d)) * opacita;
	a *= mix(0.75, 1.0, UV.y);
	COLOR = vec4(0.0, 0.0, 0.0, a);
}
