shader_type spatial;
// Gli oggetti da raccogliere si leggono anche al buio (Game/Nucleo/resa/evidenza.gd): solo il contorno, un
// riflesso caldo sui bordi che respira piano, più forte da vicino (Fabio, 25/11: «solo al contorno»).
// È un secondo passaggio (material_overlay) che si somma al materiale dell'oggetto.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 colore : source_color = vec3(1.0, 0.8, 0.48);
uniform float forza = 1.0;

void fragment() {
	float distanza = length(VERTEX);
	float vicino = 1.0 - smoothstep(2.0, 13.0, distanza);
	// Solo il bordo: dove la superficie si gira di taglio rispetto allo sguardo.
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float seme = fract(NODE_POSITION_WORLD.x * 0.37 + NODE_POSITION_WORLD.z * 0.19);
	float respiro = 0.65 + 0.35 * sin(TIME * 2.1 + seme * 6.28);
	ALBEDO = colore * forza * bordo * (0.5 + 0.8 * vicino) * respiro;
}
