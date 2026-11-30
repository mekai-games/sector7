// Cristallo di shard: vetro azzurro con un nucleo che pulsa lentamente.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 colore : source_color = vec3(0.45, 0.95, 1.0);
uniform float pulsazione = 1.3;

void fragment() {
	float p = 0.6 + 0.4 * sin(TIME * pulsazione + VERTEX.x * 40.0);
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = colore * 0.25;
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	EMISSION = colore * (1.4 * p + bordo * 2.0);
}
