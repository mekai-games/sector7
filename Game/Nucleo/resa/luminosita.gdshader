// Luminosità del menu (Game/Nucleo/resa/qualita.gd): una curva gamma su tutto ciò che sta sotto l'HUD.
// Sopra 1 schiarisce le ombre senza bruciare le luci; a 1 lo strato è spento.
shader_type canvas_item;

uniform sampler2D schermo : hint_screen_texture, filter_nearest;
uniform float gamma = 1.0;

void fragment() {
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	COLOR = vec4(pow(max(c, vec3(0.0)), vec3(1.0 / gamma)), 1.0);
}
