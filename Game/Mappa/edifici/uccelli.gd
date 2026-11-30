extends Node3D
## Stormo che gira in cerchio sopra un punto: un riferimento visibile da lontano.

var uccelli: Array[Dictionary] = []
var tempo := 0.0


func prepara(quanti: int, raggio: float, colore: Color, strato: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colore
	mat.roughness = .9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in quanti:
		var corpo := Node3D.new()
		add_child(corpo)
		var ali: Array[Node3D] = []
		for lato in [-1.0, 1.0]:
			var perno := Node3D.new()
			corpo.add_child(perno)
			var ala := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(.26, .008, .11)
			ala.mesh = b
			ala.material_override = mat
			ala.position.x = lato * .13
			ala.layers = strato
			perno.add_child(ala)
			ali.append(perno)
		var busto := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(.06, .05, .2)
		busto.mesh = bb
		busto.material_override = mat
		busto.layers = strato
		corpo.add_child(busto)
		uccelli.append({"nodo": corpo, "ali": ali, "r": raggio * randf_range(.55, 1.1),
				"v": randf_range(.22, .4) * (1.0 if i % 3 else -1.0), "fase": randf() * TAU,
				"h": randf_range(-1.6, 1.6), "battito": randf_range(9.0, 13.0)})


func _process(dt: float) -> void:
	tempo += dt
	for u in uccelli:
		var a: float = u.fase + tempo * u.v
		var p := Vector3(cos(a) * u.r, u.h + sin(tempo * .6 + u.fase) * .7, sin(a) * u.r)
		var avanti := Vector3(-sin(a), 0, cos(a)) * signf(u.v)
		var nodo: Node3D = u.nodo
		nodo.position = p
		nodo.basis = Basis.looking_at(avanti, Vector3.UP)
		var battito := sin(tempo * u.battito + u.fase) * .7 if fmod(tempo + u.fase, 4.0) < 2.6 else .12
		var ali: Array[Node3D] = u.ali
		ali[0].rotation.z = -battito
		ali[1].rotation.z = battito
