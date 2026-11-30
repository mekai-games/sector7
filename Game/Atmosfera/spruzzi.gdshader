// Spruzzi della pioggia a terra: anello che si allarga e una goccia al centro.
// INSTANCE_CUSTOM.x = istante di nascita, .y = valore casuale. `ora` arriva dallo script.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float ora = 0.0;
uniform float durata = 0.38;
uniform vec4 colore : source_color = vec4(0.8, 0.85, 0.86, 0.3);

varying float eta;

void vertex() {
	eta = (ora - INSTANCE_CUSTOM.x) / durata;
	if (eta < 0.0 || eta > 1.0) {
		VERTEX = vec3(0.0);
	}
	VERTEX *= 0.75 + INSTANCE_CUSTOM.y * 0.5;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float raggio = mix(0.12, 0.95, sqrt(clamp(eta, 0.0, 1.0)));
	float anello = exp(-pow((r - raggio) / 0.06, 2.0)) * (1.0 - eta);
	float centro = exp(-r * r * 60.0) * (1.0 - smoothstep(0.0, 0.25, eta)) * 1.4;
	ALBEDO = colore.rgb;
	ALPHA = clamp((anello + centro) * colore.a, 0.0, 1.0);
}
