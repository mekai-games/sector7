extends SkeletonModifier3D
## Espressione per i visi Rocketbox (ossa facciali Bip0x, spostate per traslazione in centimetri dello
## scheletro). `spostamenti` sposta ossa a mano (per gli studi); `tristezza` (0–1) compone la tristezza
## trovata con Game/Prove/studio_viso.gd. Va aggiunto dopo volto.gd, che muove palpebre e mandibola.

@export var prefisso := "Bip01"
## {nome osso: Vector3 spostamento}
var spostamenti := {}
var tristezza := 0.0
## La tristezza (dallo studio: X è l'asse verticale delle ossa del viso, +X in su): sopracciglia interne
## su, esterne giù, angoli della bocca giù, guance appena giù. Osso (senza prefisso) -> spostamento a 1.
const TRISTE := {
	"RInnerEyebrow": Vector3(1.0, 0, 0), "LInnerEyebrow": Vector3(1.0, 0, 0), "MMiddleEyebrow": Vector3(0.4, 0, 0),
	"ROuterEyebrow": Vector3(-0.6, 0, 0), "LOuterEyebrow": Vector3(-0.6, 0, 0),
	"RMouthCorner": Vector3(-1.1, 0, 0), "LMouthCorner": Vector3(-1.1, 0, 0),
	"RCheek": Vector3(-0.35, 0, 0), "LCheek": Vector3(-0.35, 0, 0),
}


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var tutti := spostamenti.duplicate()
	if tristezza > 0.0:
		for nome: String in TRISTE:
			var k := prefisso + " " + nome
			tutti[k] = (tutti.get(k, Vector3.ZERO) as Vector3) + (TRISTE[nome] as Vector3) * tristezza
	for nome: String in tutti:
		var i := sk.find_bone(nome)
		if i >= 0:
			sk.set_bone_pose_position(i, sk.get_bone_pose_position(i) + (tutti[nome] as Vector3))
