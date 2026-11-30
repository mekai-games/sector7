// Lente circolare che mostra l'altra epoca.
shader_type canvas_item;

uniform vec3 bordo : source_color = vec3(0.7, 1.0, 0.9);

void fragment() {
	float d = length(UV - 0.5);
	vec4 t = texture(TEXTURE, UV);
	float alfa = 1.0 - smoothstep(0.475, 0.5, d);
	float anello = smoothstep(0.43, 0.49, d) * alfa;
	float onde = sin(d * 90.0 - TIME * 6.0) * 0.5 + 0.5;
	COLOR = vec4(mix(t.rgb, bordo, anello * (0.45 + 0.3 * onde)), alfa);
}
