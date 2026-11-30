extends SkeletonModifier3D
## Piega le dita sopra la clip in corso (gradi locali per osso), per esempio pollice e indice
## che stringono un filo. Va aggiunto dopo l'eventuale cinematica inversa del braccio: così
## `punto_presa` (nel mondo, fra le punte di pollice e indice) tiene conto della posa finale.

@export var giri := {}
@export var pollice := ""
@export var indice := ""
var punto_presa := Vector3.ZERO


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for nome: String in giri:
		var osso := sk.find_bone(nome)
		if osso >= 0:
			var g: Vector3 = giri[nome] * (PI / 180.0)
			sk.set_bone_pose_rotation(osso, sk.get_bone_pose_rotation(osso) * Quaternion.from_euler(g))
	var p := sk.find_bone(pollice)
	var i := sk.find_bone(indice)
	if p >= 0 and i >= 0:
		var punta_p := sk.get_bone_global_pose(p)
		var punta_i := sk.get_bone_global_pose(i)
		# L'ultima falange prosegue di circa la sua lunghezza oltre l'articolazione.
		var tp := punta_p.origin + punta_p.basis.y.normalized() * 1.4
		var ti := punta_i.origin + punta_i.basis.y.normalized() * 1.4
		punto_presa = sk.global_transform * ((tp + ti) * 0.5)
