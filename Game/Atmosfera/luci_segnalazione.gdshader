// Luci rosse di segnalazione in cima alle torri: billboard additivo che lampeggia piano.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 colore : source_color = vec3(1.0, 0.12, 0.06);
uniform float energia = 5.0;
uniform float periodo = 1.6;

varying float fase;

void vertex() {
	fase = INSTANCE_CUSTOM.x;
	// Billboard: la quad guarda sempre la camera e cresce poco con la distanza (resta visibile).
	vec3 centro = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float scala = 1.0 + length(centro) * 0.004;
	VERTEX = VERTEX * scala;
	POSITION = PROJECTION_MATRIX * vec4(centro + VERTEX, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float alone = exp(-r * r * 9.0) + exp(-r * 3.0) * 0.25;
	float t = fract(TIME / periodo + fase);
	float acceso = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.32, 0.5, t));
	ALBEDO = colore * energia * alone * (0.08 + 0.92 * acceso);
	ALPHA = 1.0;
}
