extends RefCounted
## Gli oggetti da raccogliere (kit, munizioni, materiali, chiavi, la pistola) hanno la gravità: un corpo
## rigido con la scatola del modello, che cade e si posa da sé (niente più kit che galleggiano a mezz'aria),
## e che il giocatore sposta camminandoci contro (giocatore.gd). L'area da usare va con il corpo.
## Strati propri, uno per epoca: li tocca solo il giocatore (non le creature, non i colpi), e solo quelli
## della sua epoca.

const CORPO := preload("res://Game/Nucleo/corpo_oggetto.gd")
const EVIDENZA := preload("res://Game/Nucleo/resa/evidenza.gd")
const L_OGGETTI := [1 << 16, 1 << 17]
const L_OGGETTI_COMUNE := 1 << 15
const SOTTO := .02


static func strato(ep: int) -> int:
	return L_OGGETTI_COMUNE if ep < 0 else int(L_OGGETTI[ep])


## Il giocatore nell'epoca `e` tocca questi oggetti.
static func maschera_giocatore(e: int) -> int:
	return L_OGGETTI_COMUNE | int(L_OGGETTI[e])


## Mette `modello` (già al suo posto) in un corpo rigido; `area` (l'area da usare) lo segue.
static func rendi_fisico(liv: Node, modello: Node3D, area: Area3D, ep := -1, massa := 1.0) -> RigidBody3D:
	var genitore := modello.get_parent()
	if genitore == null:
		return null
	var locale: AABB = liv.aabb_locale(modello)
	var corpo: RigidBody3D = CORPO.new()
	corpo.name = "Fisico"
	corpo.mass = massa
	corpo.continuous_cd = true
	corpo.can_sleep = true
	corpo.linear_damp = .4
	corpo.angular_damp = 2.0
	corpo.collision_layer = strato(ep)
	var pavimenti: int = 1
	if ep < 0:
		pavimenti |= int(liv.L_EPOCA[0]) | int(liv.L_EPOCA[1])
	else:
		pavimenti |= int(liv.L_EPOCA[ep])
	corpo.collision_mask = pavimenti | strato(ep)
	var attrito := PhysicsMaterial.new()
	attrito.friction = .9
	attrito.bounce = .05
	corpo.physics_material_override = attrito
	genitore.add_child(corpo)
	corpo.global_transform = Transform3D(Basis(), modello.global_position + Vector3(0, .015, 0))
	modello.reparent(corpo)
	var dentro := modello.transform * locale
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# La scatola scende 2 cm sotto il modello: molti pavimenti visibili stanno un paio di centimetri sopra
	# la collisione, e una pistola piatta ci spariva sotto.
	box.size = Vector3(maxf(dentro.size.x, .04), maxf(dentro.size.y, .03) + SOTTO, maxf(dentro.size.z, .04))
	forma.shape = box
	forma.position = dentro.get_center() - Vector3(0, SOTTO * .5, 0)
	corpo.add_child(forma)
	if area:
		area.reparent(corpo)
	corpo.partenza = corpo.global_transform
	# Si vede anche al buio: riflesso sui bordi e un lampo ogni pochi secondi (Game/Nucleo/resa/evidenza.gd).
	EVIDENZA.applica(modello)
	return corpo


## Preso: il corpo non c'è più (fermo e senza collisioni). `accendi` lo rimette (checkpoint).
## (Il corpo si riconosce dal suo script, non dal nome: tanti corpi nello stesso livello vengono rinominati.)
static func spegni(modello: Node3D) -> void:
	var corpo := modello.get_parent() as RigidBody3D
	if corpo and corpo.get_script() == CORPO:
		corpo.set_deferred("freeze", true)
		corpo.set_deferred("collision_layer", 0)


static func accendi(modello: Node3D, ep := -1) -> void:
	var corpo := modello.get_parent() as RigidBody3D
	if corpo and corpo.get_script() == CORPO:
		corpo.set_deferred("collision_layer", strato(ep))
		corpo.set_deferred("freeze", false)
