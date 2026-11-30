extends SkeletonModifier3D
## Cinematica diretta per gli scheletri Rocketbox: angoli anatomici (gradi) aggiunti sopra la clip in
## corso, osso per osso. Gli assi si ricavano da Game/Prove/studio_braccio.gd e studio_posa.gd
## (braccio destro di Male_Adult_07, il corpo guarda +Z):
##   Omero:       -Z flessione in avanti, +Y abduzione, -X rotazione interna.
##   Avambraccio: -Z flessione del gomito (+Z è iperestensione: mai), X pronazione/supinazione.
##   Mano:        +Z flessione del polso, -Z estensione.
## Le rotazioni si applicano nell'ordine Z, Y, X, come negli studi.

## {nome osso: Vector3(X, Y, Z) in gradi}
var angoli := {}


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for nome: String in angoli:
		var i := sk.find_bone(nome)
		if i < 0:
			continue
		var g: Vector3 = angoli[nome] * (PI / 180.0)
		var q := sk.get_bone_pose_rotation(i) * Quaternion(Vector3.BACK, g.z) \
				* Quaternion(Vector3.UP, g.y) * Quaternion(Vector3.RIGHT, g.x)
		sk.set_bone_pose_rotation(i, q)
