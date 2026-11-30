// Billboard assiale per le particelle: la quad si allunga lungo l'asse Y della particella
// (con particle_flag_align_y è la direzione della velocità) e ruota attorno a esso verso la camera.
// Lo shader che la include deve avere render_mode skip_vertex_transform.
uniform float larghezza = 0.012;
uniform float lunghezza = 0.55;

varying vec3 mondo;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 asse = MODEL_MATRIX[1].xyz;
	float scala = length(asse);
	asse = asse / max(scala, 0.0001);
	vec3 verso_cam = CAMERA_POSITION_WORLD - centro;
	vec3 destra = cross(asse, verso_cam);
	destra = destra / max(length(destra), 0.0001);
	mondo = centro + destra * VERTEX.x * larghezza * scala * 2.0 + asse * VERTEX.y * lunghezza * scala;
	// Con skip_vertex_transform la posizione va data già in spazio vista (serve anche alla nebbia).
	VERTEX = (VIEW_MATRIX * vec4(mondo, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
