extends "res://Game/Fase1/sequenze/sequenza.gd"
## Il piano 29 dopo la pistola: tre creature.
##   ovest   si nutre in fondo al corridoio, di schiena: il primo colpo facile
##   29F     aspetta dietro la porta: la sfonda quando il giocatore passa
##   29B     la creatura mutata sorveglia la valigetta delle shard (più resistente)
## Le creature restano spente finché il giocatore non scende al 29. Uno sparo sveglia chi lo sente.
## Ai checkpoint chi è già morto resta morto; le altre tornano al loro posto.

const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")
const ZONA := preload("res://Game/Nucleo/zona.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")

## nome: [variante, punto, verso dove guarda (gradi), posa, vita, danno, vista]
const CREATURE := {
	"ovest": ["base", "mostro_ovest", -90.0, &"Idle_Quadruped", 85.0, 26.0, 9.0],
	"f": ["ferita", "mostro_f", 180.0, &"Idle", 80.0, 26.0, 0.0],
	"b": ["mutata", "mostro_b", 0.0, &"Idle", 150.0, 34.0, 7.0],
}

var mostri := {}
var porta_f: Node3D
var zona_f: Area3D
var attivo := false
var _f_scattata := false


func prepara() -> void:
	var torre: Node3D = liv.torre
	var radice: Node3D = torre.radici[29]
	porta_f = torre.porta(29, "F")
	for nome in CREATURE:
		var d: Array = CREATURE[nome]
		var m: CharacterBody3D = MOSTRO.new()
		m.variante = d[0]
		m.posa = d[3]
		m.vita_massima = d[4]
		m.danno = d[5]
		m.vista = d[6]
		# La 29F e la mutata del 29B corrono anche su pareti e soffitto.
		m.rampicante = nome in ["f", "b"]
		m.name = "Creatura_" + nome
		radice.add_child(m)
		m.collega(liv, liv.giocatore)
		mostri[nome] = m
	_rimetti(["ovest", "f", "b"])
	zona_f = ZONA.crea(torre.punto("innesco_f"), Vector3(2.0, 2.6, 2.6))
	radice.add_child(zona_f)
	zona_f.entrato.connect(_agguato)
	liv.giocatore.sparato.connect(_sparo)


## Rimette al loro posto (vive, addormentate) le creature indicate.
func _rimetti(nomi: Array) -> void:
	for nome in nomi:
		var d: Array = CREATURE[nome]
		var m: CharacterBody3D = mostri[nome]
		if m.stato == m.MORTA:
			# Una creatura morta torna in vita solo con un ripristino: si ricrea da capo.
			var nuovo: CharacterBody3D = MOSTRO.new()
			for prop in ["variante", "posa", "vita_massima", "danno", "vista", "rampicante", "appeso"]:
				nuovo.set(prop, m.get(prop))
			nuovo.name = m.name
			var genitore := m.get_parent()
			m.free()
			genitore.add_child(nuovo)
			nuovo.collega(liv, liv.giocatore)
			mostri[nome] = nuovo
			m = nuovo
		m.global_position = liv.torre.punto(d[1])
		m.rotation.y = deg_to_rad(d[2])
		m.stato = m.DORME
		m.vita = m.vita_massima
		m.velocity = Vector3.ZERO
		m.suona_clip(d[3], 0.0)
		m.show()
		m.process_mode = Node.PROCESS_MODE_INHERIT if attivo else Node.PROCESS_MODE_DISABLED
	if "f" in nomi:
		mostri.f.hide()


## Il giocatore è arrivato al 29: le creature cominciano a pensare.
func attiva() -> void:
	if attivo:
		return
	attivo = true
	for nome in mostri:
		mostri[nome].process_mode = Node.PROCESS_MODE_INHERIT


func _agguato() -> void:
	if _f_scattata or not attivo:
		return
	_f_scattata = true
	var m: CharacterBody3D = mostri.f
	if not m.e_viva():
		return
	m.show()
	# Non la apre: la prende a spallate (tre colpi, il giocatore ha il tempo di allontanarsi) e la sfonda.
	liv.suoni.suona("mostro_urlo", porta_f.global_position + Vector3(.4, 1.2, 0), 3.0)
	await porta_f.assalto(m.global_position, 3, .7)
	if not _f_scattata or not porta_f.e_rotta or not m.e_viva():
		return
	liv.giocatore.scuoti(.4)
	m.risveglia(true)


func _sparo(_punto: Vector3, _collider: Object) -> void:
	if not attivo:
		return
	for nome in mostri:
		mostri[nome].senti(liv.giocatore.global_position)


func vive() -> int:
	var n := 0
	for nome in mostri:
		if mostri[nome].e_viva():
			n += 1
	return n


# --- Checkpoint ---------------------------------------------------------------------------

func salva() -> Variant:
	var morti := []
	for nome in mostri:
		if not mostri[nome].e_viva():
			morti.append(nome)
	return {"morti": morti, "f": _f_scattata, "attivo": attivo}


func ripristina(dati: Variant) -> void:
	var d: Dictionary = dati if dati is Dictionary else {}
	var morti: Array = d.get("morti", [])
	attivo = d.get("attivo", false)
	var da_rimettere := []
	for nome in mostri:
		if not nome in morti:
			da_rimettere.append(nome)
	_rimetti(da_rimettere)
	_f_scattata = d.get("f", false)
	zona_f.riarma()
	if not _f_scattata:
		porta_f.imposta(PORTA.CHIUSA)
		porta_f.giro = -100.0
	elif "f" not in morti:
		# L'agguato c'era già stato: la creatura del 29F aspetta sveglia fuori dalla porta.
		mostri.f.show()
		porta_f.imposta(PORTA.CHIUSA)
		porta_f.rompi(Vector3.ZERO, true)
