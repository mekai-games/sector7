// Gocce di pioggia del DOPO: strisce sottili allungate lungo la caduta.
// Dentro i ripari (scatole in coordinate mondo: bunker, portico, edifici esplorabili) non si disegnano.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

#include "res://Game/Atmosfera/striscia.gdshaderinc"

uniform vec4 colore : source_color = vec4(0.78, 0.84, 0.86, 0.3);
uniform int ripari = 0;
uniform vec3 ripari_min[8];
uniform vec3 ripari_max[8];

void fragment() {
	for (int i = 0; i < 8; i++) {
		if (i >= ripari) {
			break;
		}
		if (all(greaterThan(mondo, ripari_min[i])) && all(lessThan(mondo, ripari_max[i]))) {
			discard;
		}
	}
	float x = abs(UV.x - 0.5) * 2.0;
	float traccia = (1.0 - x * x) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.6, UV.y);
	// Le gocce troppo vicine alla camera sfumano: niente righe enormi davanti agli occhi.
	float d = distance(mondo, CAMERA_POSITION_WORLD);
	ALBEDO = colore.rgb;
	ALPHA = colore.a * traccia * smoothstep(0.4, 1.6, d) * COLOR.a;
}
