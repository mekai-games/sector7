extends SkeletonModifier3D
## Arti staccati a colpi: l'osso (e tutto ciò che pende da lui) si stringe a nulla dopo l'animazione
## e dopo le ossa fisiche del corpo morto. Va tenuto ultimo tra i figli dello scheletro.

var staccati: Array[int] = []


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for i in staccati:
		sk.set_bone_pose_scale(i, Vector3.ONE * .001)
