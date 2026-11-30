extends SkeletonModifier3D
## Cinematica inversa a due ossa (omero, avambraccio) per gli scheletri Rocketbox della clip di
## apertura. La mano raggiunge `bersaglio`; il gomito si piega verso `polo` (direzione nel mondo).
## Con `influence` si dosa quanto il braccio lascia la clip in corso.

@export var omero := ""
@export var avambraccio := ""
@export var mano := ""
@export var bersaglio: Node3D
## Direzione del gomito, nel riferimento del personaggio (+Z avanti, -X destra, +Y su).
@export var polo := Vector3.DOWN
## Dito usato per il palmo (`mano` + dito danno il punto in cui si tiene un oggetto).
@export var dito := ""

## Posizioni finali (nel mondo) di polso e palmo, con l'influenza già applicata. Godot
## ripristina la posa dopo il disegno: chi deve agganciare qualcosa alla mano legge queste.
var polso_finale := Vector3.ZERO
var palmo_finale := Vector3.ZERO
## Rotazione extra della mano rispetto all'avambraccio (gradi, assi locali).
@export var giro_mano := Vector3.ZERO
## Orientamento della mano nel mondo: se attivo, le dita puntano verso `dita_verso` e il palmo
## guarda verso `palmo_verso`. Gli assi si ricavano dalle ossa (polso, indice, medio, mignolo),
## quindi non dipendono da come è orientato l'osso della mano.
@export var orienta_mano := false
@export var dita_verso := Vector3.UP
@export var palmo_verso := Vector3.FORWARD


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or bersaglio == null or not is_instance_valid(bersaglio):
		return
	var a := sk.find_bone(omero)
	var b := sk.find_bone(avambraccio)
	var c := sk.find_bone(mano)
	if a < 0 or b < 0 or c < 0:
		return
	if influence <= 0.001:
		var dd := sk.find_bone(dito) if dito != "" else -1
		polso_finale = sk.global_transform * sk.get_bone_global_pose(c).origin
		palmo_finale = polso_finale if dd < 0 else polso_finale.lerp(sk.global_transform * sk.get_bone_global_pose(dd).origin, 0.6)
		return
	var inverso := sk.global_transform.affine_inverse()
	var d := sk.find_bone(dito) if dito != "" else -1
	var polso_prima := sk.global_transform * sk.get_bone_global_pose(c).origin
	var palmo_prima := polso_prima if d < 0 else polso_prima.lerp(sk.global_transform * sk.get_bone_global_pose(d).origin, 0.6)
	var obiettivo := inverso * bersaglio.global_position
	var ga := sk.get_bone_global_pose(a)
	var gb := sk.get_bone_global_pose(b)
	var gc := sk.get_bone_global_pose(c)
	var l1 := ga.origin.distance_to(gb.origin)
	var l2 := gb.origin.distance_to(gc.origin)
	var verso := obiettivo - ga.origin
	var distanza := clampf(verso.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.999)
	verso = verso.normalized()
	# Il polo è espresso nel riferimento del personaggio, cioè dello scheletro.
	var p := (sk.global_basis.inverse() * (sk.global_basis.orthonormalized() * polo)).normalized()
	p = (p - verso * p.dot(verso))
	if p.length() < 0.001:
		p = verso.cross(Vector3.RIGHT)
	p = p.normalized()
	var angolo := acos(clampf((l1 * l1 + distanza * distanza - l2 * l2) / (2.0 * l1 * distanza), -1.0, 1.0))
	var gomito := ga.origin + (verso * cos(angolo) + p * sin(angolo)) * l1
	# Omero: dall'attuale direzione verso il gomito.
	var giro_a := Quaternion((gb.origin - ga.origin).normalized(), (gomito - ga.origin).normalized())
	var nuova_a := Basis(giro_a) * ga.basis
	var genitore_a := sk.get_bone_parent(a)
	var base_a := sk.get_bone_global_pose(genitore_a).basis if genitore_a >= 0 else Basis()
	sk.set_bone_pose_rotation(a, (base_a.inverse() * nuova_a).get_rotation_quaternion())
	# Avambraccio: dal gomito al bersaglio.
	gb = sk.get_bone_global_pose(b)
	gc = sk.get_bone_global_pose(c)
	var giro_b := Quaternion((gc.origin - gb.origin).normalized(), (obiettivo - gb.origin).normalized())
	var nuova_b := Basis(giro_b) * gb.basis
	var base_b := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis
	sk.set_bone_pose_rotation(b, (base_b.inverse() * nuova_b).get_rotation_quaternion())
	if orienta_mano:
		_orienta(sk, c)
	elif giro_mano != Vector3.ZERO:
		sk.set_bone_pose_rotation(c, sk.get_bone_pose_rotation(c) * Quaternion.from_euler(giro_mano * (PI / 180.0)))
	var polso_dopo := sk.global_transform * sk.get_bone_global_pose(c).origin
	var palmo_dopo := polso_dopo if d < 0 else polso_dopo.lerp(sk.global_transform * sk.get_bone_global_pose(d).origin, 0.6)
	polso_finale = polso_prima.lerp(polso_dopo, influence)
	palmo_finale = palmo_prima.lerp(palmo_dopo, influence)


func _orienta(sk: Skeleton3D, c: int) -> void:
	var radice := mano.trim_suffix("Hand")
	var medio := sk.find_bone(radice + "Finger2")
	var indice := sk.find_bone(radice + "Finger1")
	var mignolo := sk.find_bone(radice + "Finger4")
	if medio < 0 or indice < 0 or mignolo < 0:
		return
	var gc := sk.get_bone_global_pose(c)
	var f_ora := (sk.get_bone_global_pose(medio).origin - gc.origin).normalized()
	var lato := sk.get_bone_global_pose(mignolo).origin - sk.get_bone_global_pose(indice).origin
	var n_ora := f_ora.cross(lato).normalized()
	# Mano destra: il palmo è f × (mignolo − indice); la sinistra ha il verso opposto.
	if mano.contains(" L "):
		n_ora = -n_ora
	var verso_sk := sk.global_basis.inverse()
	var f_voluto := (verso_sk * dita_verso).normalized()
	var n_voluto := (verso_sk * palmo_verso).normalized()
	n_voluto = (n_voluto - f_voluto * n_voluto.dot(f_voluto)).normalized()
	n_ora = (n_ora - f_ora * n_ora.dot(f_ora)).normalized()
	var da := Basis(f_ora, n_ora, f_ora.cross(n_ora))
	var a := Basis(f_voluto, n_voluto, f_voluto.cross(n_voluto))
	var giro := a * da.transposed()
	var nuova := giro * gc.basis
	var base := sk.get_bone_global_pose(sk.get_bone_parent(c)).basis
	sk.set_bone_pose_rotation(c, (base.inverse() * nuova).get_rotation_quaternion())
