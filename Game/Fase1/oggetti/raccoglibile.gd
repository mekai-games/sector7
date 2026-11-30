extends Node3D
## Oggetto da raccogliere: un modello, un'area da usare (E) e un'azione.
## Alla raccolta il modello sparisce e suona "raccogli"; `ripristina()` lo rimette (checkpoint).
##
##   var r := RACCOGLIBILE.crea(livello, modello, posizione, "[E] Take the crowbar", func(): ...)

signal raccolto

const FISICA := preload("res://Game/Nucleo/fisica_oggetti.gd")

var livello: Node
var testo := "[E] Take"
var azione: Callable
var modello: Node3D
var area: Area3D
var preso := false


static func crea(liv: Node, nuovo_modello: Node3D, p: Vector3, testo_azione: String, quando: Callable,
		misura := Vector3(.9, .8, .9)) -> Node3D:
	var r: Node3D = load("res://Game/Fase1/oggetti/raccoglibile.gd").new()
	r.livello = liv
	r.testo = testo_azione
	r.azione = quando
	r.position = p
	liv.add_child(r)
	r.modello = nuovo_modello
	if nuovo_modello.get_parent():
		nuovo_modello.reparent(r)
	else:
		r.add_child(nuovo_modello)
	nuovo_modello.position = Vector3.ZERO
	r.area = liv.usabile(p + Vector3(0, misura.y * .5, 0), misura, -1, r._testo, r._prendi)
	return r


func _testo() -> String:
	return "" if preso else testo


func _prendi() -> void:
	if preso:
		return
	preso = true
	modello.hide()
	_corpo_attivo(false)
	if livello.suoni:
		livello.suoni.suona("raccogli")
	if azione.is_valid():
		azione.call()
	raccolto.emit()


func ripristina(preso_ora: bool) -> void:
	preso = preso_ora
	modello.visible = not preso_ora
	_corpo_attivo(not preso_ora)


## Dopo l'appoggio il modello può essere sceso sul ripiano: l'area lo segue.
func segui_modello() -> void:
	if area and is_instance_valid(area):
		area.global_position = modello.global_position + Vector3(0, .3, 0)


func _corpo_attivo(attivo: bool) -> void:
	if attivo:
		FISICA.accendi(modello)
	else:
		FISICA.spegni(modello)
	var corpo := modello.get_node_or_null("Fermo") as CollisionObject3D
	if corpo:
		corpo.collision_layer = 1 if attivo else 0
