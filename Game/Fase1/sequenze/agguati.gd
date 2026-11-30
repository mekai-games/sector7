extends "res://Game/Fase1/sequenze/sequenza.gd"
## Gli agguati della torre (mostri/agguato.gd): spaventi dove si è disarmati, creature vere dove c'è la pistola.
##   31C    (tolto il 26/11: al 31 non si sentono creature, Fabio) i colpi alla porta sbarrata di casa
##   31B    vicino alla scrivania del vicino: un fracasso in camera, una creatura esce di corsa, si ferma a
##          urlare e si butta fuori dalla finestra rotta (solo spavento: si è disarmati)
##   22H    rannicchiata in fondo alla corsia dei server: scatta quando si prende il kit
## Al checkpoint chi è morta resta morta; le altre tornano al loro posto (e l'agguato si riarma).

const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")
const AGGUATO := preload("res://Game/Fase1/mostri/agguato.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")
## Vero per riavere i colpi alla porta di casa al 31C.
const BUSSANO := false

## nome -> agguato
var agguati := {}
var _bussato := false


func prepara() -> void:
	var t: Node3D = liv.torre
	var p31 = t.piani[31]
	var p22 = t.piani[22]

	# 31B: dalla camera, fuori dalla finestra del soggiorno.
	var vicino := _creatura("ferita", 31, p31.pt("B", 7.2, 4.6), 80.0, 24.0)
	var a := AGGUATO.crea(liv, vicino, "fugge", p31.pt("B", 6.6, 1.5, 1.2), Vector3(2.4, 2.5, 2.0))
	a.dove = p31.pt("B", 7.2, 4.6)
	a.nascosta = true
	a.entrata = [p31.pt("B", 4.6, 3.85), p31.pt("B", 3.4, 4.8)]
	a.via = [p31.pt("B", 3.6, 8.3), p31.pt("B", 3.6, 9.9) + Vector3(0, -1.4, 0)]
	_aggiungi("vicino", a, 31)

	# 29H: nessuna creatura alle spalle quando torna la luce (Fabio, 26/11): la sala quadri è buia e
	# il generatore riporta la luce (discesa.gd).

	# 22H: in fondo alla corsia centrale dei server, di spalle; il kit è a tre metri.
	var server := _creatura("ferita", 22, p22.pt("H", 7.6, 4.8), 95.0, 26.0)
	var c := AGGUATO.crea(liv, server, "tana", p22.pt("H", 7.3, 1.5, 1.2), Vector3(1.6, 2.5, 1.8))
	c.dove = p22.pt("H", 7.6, 4.8)
	c.verso = 0.0
	_aggiungi("server", c, 22)


func _creatura(variante: String, piano: int, dove: Vector3, vita: float, danno: float) -> CharacterBody3D:
	var m: CharacterBody3D = MOSTRO.new()
	m.variante = variante
	m.posa = &"Idle_Quadruped"
	m.vita_massima = vita
	m.danno = danno
	m.vista = 9.0
	m.name = "Agguato_%d_%s" % [piano, variante]
	liv.torre.radici[piano].add_child(m)
	m.global_position = dove
	m.collega(liv, liv.giocatore)
	return m


func _aggiungi(nome: String, a: Node, piano: int) -> void:
	a.name = "Agguato_" + nome
	liv.torre.radici[piano].add_child(a)
	agguati[nome] = a


## Per le scene.
func scatta(nome: String) -> void:
	if agguati.has(nome):
		agguati[nome].scatta()


## Le creature degli agguati (per chi le conta: camera_viva, le prove).
func mostri() -> Array:
	return agguati.values().map(func(a: Node) -> CharacterBody3D: return a.m)


func _process(_dt: float) -> void:
	# 31C: i colpi alla porta sono tolti (al 31 le creature non si sentono, Fabio 26/11).
	if BUSSANO and not _bussato and liv.attivo and liv.stato.get("piede_di_porco", false):
		var porta: Node3D = liv.torre.punto("porta_casa")
		if porta and porta.stato == PORTA.SBARRATA:
			_bussato = true
			_bussano(porta)


func _bussano(porta: Node3D) -> void:
	await attendi(2.6)
	if porta.stato != PORTA.SBARRATA:
		return
	var fuori: Vector3 = porta.centro_vano() + Vector3(0, 1.2, 0)
	liv.suoni.suona("graffi", fuori, 2.0)
	await attendi(.9)
	for k in 5:
		if porta.stato != PORTA.SBARRATA:
			return
		porta.urto(1.6 if k % 2 == 0 else 1.1)
		if k == 0:
			liv.suoni.suona("spavento", null, -2.0)
			liv.giocatore.scuoti(.3)
		if k == 2:
			liv.suoni.suona("mostro_ringhio", fuori, 4.0)
		await attendi(.42 if k < 3 else .7)
	await attendi(.6)
	liv.suoni.suona("mostro_urlo", fuori + Vector3(-4.0, 0, 0), -2.0)
	liv.sottotitoli.di(TESTI.BUSSANO)


# --- Checkpoint -----------------------------------------------------------------------------

func salva() -> Variant:
	var d := {"bussato": _bussato}
	for nome in agguati:
		d[nome] = agguati[nome].salva()
	return d


func ripristina(dati: Variant) -> void:
	var d: Dictionary = dati if dati is Dictionary else {}
	_bussato = d.get("bussato", _bussato)
	for nome in agguati:
		agguati[nome].ripristina(d.get(nome))
