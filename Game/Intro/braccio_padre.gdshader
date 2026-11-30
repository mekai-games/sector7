shader_type spatial;
// Mostra del corpo di Lucius solo il braccio destro: ogni vertice somma il peso delle ossa
// del braccio (maschera per indice di bind della pelle) e il resto viene scartato.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float ruvidita = 0.8;
uniform float maschera[128];
varying float visibile;

void vertex() {
	visibile = BONE_WEIGHTS.x * maschera[int(BONE_INDICES.x)] + BONE_WEIGHTS.y * maschera[int(BONE_INDICES.y)]
			+ BONE_WEIGHTS.z * maschera[int(BONE_INDICES.z)] + BONE_WEIGHTS.w * maschera[int(BONE_INDICES.w)];
}

void fragment() {
	if (visibile < 0.5) {
		discard;
	}
	vec4 colore = texture(albedo_tex, UV);
	if (colore.a < 0.42) {
		discard;
	}
	ALBEDO = colore.rgb;
	ROUGHNESS = ruvidita;
	SPECULAR = 0.3;
}
