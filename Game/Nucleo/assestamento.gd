extends Node
## Appoggio degli arredi, senza fisica: al caricamento ogni oggetto registrato viene posato una volta
## sulla superficie che ha sotto (pavimento, tavolo, mensola, altro mobile) con dei raggi verso il
## basso, poi resta fermo per sempre. Nessun corpo rigido, nessun costo durante il gioco.
##   - mobili e oggetti grandi: corpo statico a scatola sulla sagoma (collisione e navigazione);
##   - oggetti piccoli (`piccolo` vero o volume sotto VOLUME_PICCOLO): nessuna collisione.
##
##   assestamento.aggiungi(nodo)        prima di assesta()
##   await assestamento.assesta()       posa tutto
## Segnale `assestato` quando è finito.

signal assestato

const BASE := preload("res://Game/Nucleo/livello_base.gd")
const L_COMUNE := 1
## Sotto questo volume (m³, sagoma) un oggetto non ha collisione.
const VOLUME_PICCOLO := .03
## Di quanto un oggetto può salire o scendere per appoggiarsi (oltre: lasciato dov'è).
const SPOSTAMENTO_MAX := 1.2

var _in_attesa: Array = []
var finito := false


## Registra un nodo da posare. `piccolo` vero = niente collisione; null = decide il volume.
func aggiungi(nodo: Node3D, piccolo: Variant = null) -> void:
	_in_attesa.append([nodo, piccolo])


func assesta(_secondi := 0.0) -> void:
	var voci: Array = []
	for voce in _in_attesa:
		var nodo: Node3D = voce[0]
		if not is_instance_valid(nodo) or not nodo.is_inside_tree():
			continue
		var box := _box_mondo(nodo)
		if box.size.length() < .01:
			continue
		var corpo: StaticBody3D = null
		var volume := box.size.x * box.size.y * box.size.z
		var piccolo: bool = voce[1] if voce[1] != null else volume < VOLUME_PICCOLO
		if not piccolo:
			corpo = _corpo(nodo)
		voci.append([nodo, corpo, box])
	_in_attesa.clear()
	# I corpi nuovi entrano nello spazio fisico al passo successivo.
	await get_tree().physics_frame
	# Dal basso verso l'alto: il tavolo si posa prima della lampada che ci sta sopra.
	voci.sort_custom(func(a, b): return a[2].position.y < b[2].position.y)
	var spazio := get_viewport().world_3d.direct_space_state
	for voce in voci:
		_posa(spazio, voce[0], voce[1])
	finito = true
	assestato.emit()


## Box dell'oggetto nel mondo (sagoma delle mesh).
func _box_mondo(nodo: Node3D) -> AABB:
	return nodo.global_transform * BASE.aabb_locale(nodo)


## Abbassa (o alza di poco) l'oggetto finché la base tocca la superficie più alta sotto la sua impronta.
func _posa(spazio: PhysicsDirectSpaceState3D, nodo: Node3D, corpo: StaticBody3D) -> void:
	var box := _box_mondo(nodo)
	var base := box.position.y
	var da := base + minf(box.size.y * .5, .3)
	var c := box.get_center()
	var mezzo := Vector2(box.size.x, box.size.z) * .3
	var escludi: Array[RID] = []
	if corpo:
		escludi.append(corpo.get_rid())
	var appoggio := -INF
	for o in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := Vector3(c.x + o.x * mezzo.x, da, c.z + o.y * mezzo.y)
		var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * (SPOSTAMENTO_MAX + da - base), L_COMUNE, escludi)
		var colpo := spazio.intersect_ray(q)
		if not colpo.is_empty():
			appoggio = maxf(appoggio, colpo.position.y)
	if appoggio == -INF:
		return
	var delta := appoggio - base
	if absf(delta) > .002 and absf(delta) < SPOSTAMENTO_MAX:
		nodo.global_position.y += delta


## Corpo statico a scatola sulla sagoma, figlio dell'oggetto (si muove con lui).
func _corpo(nodo: Node3D) -> StaticBody3D:
	var box := BASE.aabb_locale(nodo)
	var corpo := StaticBody3D.new()
	corpo.name = "Fermo"
	corpo.collision_layer = L_COMUNE
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = box.size.max(Vector3.ONE * .02)
	forma.shape = b
	forma.position = box.get_center()
	corpo.add_child(forma)
	nodo.add_child(corpo)
	return corpo
