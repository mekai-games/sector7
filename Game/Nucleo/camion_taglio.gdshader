shader_type spatial;
// I modelli del camion (convoy_truck_*) hanno le ante posteriori dentro il retro del cassone: coprivano la
// serranda e la vista da dentro (Game/Nucleo/camion.gd). Stesse texture del modello; via solo quello che sta
// nel volume interno del cassone vicino al retro (il guscio esterno resta).
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normale : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D emissione : source_color, hint_default_black, filter_linear_mipmap;
uniform float emissione_energia = 1.0;
uniform float taglio_z = -2.95;
uniform float taglio_x = 1.16;
uniform vec2 taglio_y = vec2(1.2, 3.42);
// Dalla mesh alle coordinate del camion (la mesh del modello ha una sua trasformazione dentro il file).
uniform mat4 al_camion = mat4(1.0);

varying vec3 locale;

void vertex() {
	locale = (al_camion * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (locale.z < taglio_z && abs(locale.x) < taglio_x && locale.y > taglio_y.x && locale.y < taglio_y.y) {
		discard;
	}
	vec3 o = texture(orm, UV).rgb;
	ALBEDO = texture(colore, UV).rgb;
	NORMAL_MAP = texture(normale, UV).rgb;
	AO = o.r;
	ROUGHNESS = o.g;
	METALLIC = o.b;
	EMISSION = texture(emissione, UV).rgb * emissione_energia;
}
