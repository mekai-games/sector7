extends Node
## Solo nel browser. Il renderer Compatibility disegna poche luci per oggetto: nella torre ce ne sono più di
## cento accese e la torcia restava fuori (non illuminava niente). Qui, ogni 0,3 s, restano nel disegno solo
## le VICINE luci più vicine alla camera; le altre spariscono dal RenderingServer, senza toccare `visible` (che
## resta del gioco: le luci che si accendono e si spengono continuano a farlo). La torcia e le luci
## direzionali non si toccano mai. Meno luci da calcolare: il gioco non diventa più pesante.
##   livello_base.gd lo aggiunge nel browser: luci.livello = self

const VICINE := 12
const OGNI := 0.3

var livello: Node3D
var _luci: Array[Light3D] = []
var _attesa := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in livello.find_children("*", "Light3D", true, false):
		_aggiungi(n)
	get_tree().node_added.connect(_aggiungi)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_aggiungi):
		get_tree().node_added.disconnect(_aggiungi)


func _aggiungi(n: Node) -> void:
	if n is Light3D and not n is DirectionalLight3D and not _luci.has(n):
		_luci.append(n)


func _process(dt: float) -> void:
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = OGNI
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var torcia: Light3D = livello.giocatore.torcia if livello.get("giocatore") else null
	var occhio := cam.global_position
	var vive: Array[Light3D] = []
	for l in _luci:
		if is_instance_valid(l) and l.is_inside_tree() and l != torcia:
			vive.append(l)
	_luci = vive
	vive.sort_custom(func(a: Light3D, b: Light3D) -> bool:
		return a.global_position.distance_squared_to(occhio) < b.global_position.distance_squared_to(occhio))
	for i in vive.size():
		var l := vive[i]
		RenderingServer.instance_set_visible(l.get_instance(), i < VICINE and l.is_visible_in_tree())
