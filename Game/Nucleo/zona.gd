extends Area3D
## Zona di innesco: segnala quando il giocatore entra o esce da una scatola.
##   var z := ZONA.crea(centro, misure)  →  z.entrato.connect(...)
## Con `una_volta` il segnale `entrato` parte solo la prima volta (poi `riarma()` lo riattiva).

signal entrato
signal uscito

const L_GIOCATORE := 32

var una_volta := true
var _scattata := false
var dentro := false


static func crea(centro: Vector3, misure: Vector3, solo_una_volta := true) -> Area3D:
	var z: Area3D = load("res://Game/Nucleo/zona.gd").new()
	z.position = centro
	z.una_volta = solo_una_volta
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = misure
	forma.shape = box
	z.add_child(forma)
	return z


func _ready() -> void:
	collision_layer = 0
	collision_mask = L_GIOCATORE
	monitorable = false
	body_entered.connect(_entra)
	body_exited.connect(_esce)


func riarma() -> void:
	_scattata = false
	dentro = false


func _entra(corpo: Node3D) -> void:
	if not corpo is CharacterBody3D:
		return
	dentro = true
	if una_volta and _scattata:
		return
	_scattata = true
	entrato.emit()


func _esce(corpo: Node3D) -> void:
	if corpo is CharacterBody3D:
		dentro = false
		uscito.emit()
