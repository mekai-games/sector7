extends RefCounted
## Arredo del deposito: le zone di passaggio diventano un magazzino vissuto.
##
## Nel Prima tutto è in uso e in ordine (05:58, turno di notte che finisce). Nel Dopo gli
## stessi oggetti sono ancora lì, riconoscibili, ma crollati, spostati, marci e invasi dal
## verde. I percorsi di gioco restano liberi: lo verificano percorso_deposito.gd e
## controllo_passaggi.gd.

const AMBIENTE := preload("res://Game/Deposito/ambiente_deposito.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1

var L: Node3D
var a: AMBIENTE
var caso := RandomNumberGenerator.new()


func _init(livello: Node3D) -> void:
	L = livello
	a = livello.a
	caso.seed = 6065


func allestisci() -> void:
	_corsie_di_carico()
	_ricarica_carrelli()
	_ristoro()
	_smistamento()
	_baia()
	_stoccaggio()
	_spedizioni()


# --- Mattoni ---------------------------------------------------------------------------------

## Scatola o cassa appoggiata in `p` con la dimensione maggiore pari a `lato`. Restituisce
## l'altezza raggiunta.
func _collo(nome: String, p: Vector3, lato: float, yaw: float, ep: int, inclinazione := Vector3.ZERO) -> float:
	var n: Node3D = L.ph(nome, p, yaw, ep)
	var limiti: AABB = L._aabb_locale(n)
	var fattore := lato / maxf(limiti.size.x, maxf(limiti.size.y, limiti.size.z))
	n.scale = Vector3.ONE * fattore
	var c := limiti.get_center()
	n.position = p - (Vector3(c.x, limiti.position.y, c.z) * fattore).rotated(Vector3.UP, deg_to_rad(yaw))
	if inclinazione != Vector3.ZERO:
		n.rotation_degrees += inclinazione
	n.set_meta("architettura", true)
	return limiti.size.y * fattore


func _bancale(p: Vector3, yaw: float, ep: int) -> float:
	var n: Node3D = L.materiali_settore7.instantiate("salvage_pallet",
			a.FINITURE_CATALOGO.Finitura.INTATTA if ep == PRIMA else a.FINITURE_CATALOGO.Finitura.DEGRADATA)
	L.add_child(n)
	L._strato(n, ep)
	n.rotation_degrees.y = yaw
	var limiti: AABB = L._aabb_locale(n)
	var fattore := Vector3(1.2 / limiti.size.x, .15 / limiti.size.y, 1.0 / limiti.size.z)
	n.scale = fattore
	var c := limiti.get_center()
	n.position = p - (Vector3(c.x, limiti.position.y, c.z) * fattore).rotated(Vector3.UP, deg_to_rad(yaw))
	n.set_meta("architettura", true)
	return .15


## Bancale con colli impilati a blocchi. Nel Dopo resta il primo strato, il resto è a terra.
## `libero` è la direzione verso cui i colli del Dopo possono cadere (lontano dai muri).
func pila(p: Vector3, yaw: float, strati: int, ep_dopo := true, merce := "cardboard_box_01", libero := Vector3.ZERO) -> void:
	var giro := deg_to_rad(yaw)
	var alto := _bancale(p, yaw, PRIMA)
	var y := alto
	for s in strati:
		var h := 0.0
		for i in 4:
			var q := Vector3(-.3 + (i % 2) * .6, 0, -.25 + (i / 2) * .5).rotated(Vector3.UP, giro)
			h = maxf(h, _collo(merce, p + q + Vector3.UP * y, .52, yaw + caso.randf_range(-4, 4), PRIMA))
		y += h
	L.blocco(p + Vector3.UP * y * .5, Vector3(1.2, y, 1.0), null, PRIMA).rotation_degrees.y = yaw
	a._appoggio(p, Vector2(1.25, 1.05), yaw, PRIMA)
	if not ep_dopo:
		return
	_bancale(p + Vector3(.05, 0, -.04), yaw + 4, DOPO)
	var y_dopo := .15
	var h_dopo := 0.0
	for i in 3:
		var q := Vector3(-.3 + (i % 2) * .6, 0, -.25 + (i / 2) * .5).rotated(Vector3.UP, giro)
		h_dopo = maxf(h_dopo, _collo(merce, p + q + Vector3.UP * y_dopo, .5, yaw + caso.randf_range(-12, 12), DOPO,
				Vector3(caso.randf_range(-4, 4), 0, caso.randf_range(-4, 4))))
	for i in mini(strati * 2, 5):
		var ang := caso.randf_range(0, TAU)
		if libero != Vector3.ZERO:
			ang = atan2(libero.z, libero.x) + caso.randf_range(-1.2, 1.2)
		var q := Vector3(cos(ang), 0, sin(ang)) * caso.randf_range(.95, 1.5)
		_collo(merce, p + q, caso.randf_range(.4, .52), caso.randf_range(0, 360), DOPO,
				Vector3(caso.randf_range(-5, 5), 0, caso.randf_range(-5, 5)))
	L.blocco(p + Vector3.UP * (y_dopo + h_dopo) * .5, Vector3(1.2, y_dopo + h_dopo, 1.0), null, DOPO).rotation_degrees.y = yaw
	a._appoggio(p, Vector2(1.5, 1.3), yaw, DOPO)
	if caso.randf() < .5:
		a.prop("Vegetation_MossCushion_Mature", p + Vector3(.2, y_dopo + h_dopo, .1), caso.randf_range(0, 360), .45, DOPO)


func _catalogo(nome: String, p: Vector3, yaw: float, ep: int, misura: float, solido := false) -> Node3D:
	var n: Node3D = L.materiali_settore7.instantiate(nome,
			a.FINITURE_CATALOGO.Finitura.INTATTA if ep == PRIMA else a.FINITURE_CATALOGO.Finitura.DEGRADATA)
	L.add_child(n)
	L._strato(n, ep)
	n.rotation_degrees.y = yaw
	var limiti: AABB = L._aabb_locale(n)
	var fattore := misura / maxf(limiti.size.x, maxf(limiti.size.y, limiti.size.z))
	n.scale = Vector3.ONE * fattore
	var c := limiti.get_center()
	n.position = p - (Vector3(c.x, limiti.position.y, c.z) * fattore).rotated(Vector3.UP, deg_to_rad(yaw))
	if solido:
		var corpo: StaticBody3D = L.blocco(p + Vector3.UP * limiti.size.y * fattore * .5, limiti.size * fattore, null, ep)
		corpo.rotation_degrees.y = yaw
	return n


func _nelle_due(nome: String, p: Vector3, yaw: float, misura: float, scarto := Vector3.ZERO, giro_dopo := 0.0) -> void:
	_catalogo(nome, p, yaw, PRIMA, misura, true)
	_catalogo(nome, p + scarto, yaw + giro_dopo, DOPO, misura, true)


# --- Sala d'ingresso -------------------------------------------------------------------------

## Corsie di carico in mezzo alla sala: bancali in attesa di spedizione, righe a terra.
func _corsie_di_carico() -> void:
	for fila: float in [-4.3, -1.7]:
		for x: float in [6.4, 8.6, 10.8, 14.0, 16.2]:
			pila(Vector3(x, 0, fila), 90 if fila < -3 else 88, 2 + int(x) % 2)
	for x: float in [5.35, 12.4, 17.3]:
		a.blocco(x, .01, -3.0, .08, .01, 4.4, a.arancio, COMUNE, false)
	for z: float in [-5.4, -.6]:
		a.blocco(11.3, .01, z, 12.0, .01, .08, a.arancio, COMUNE, false)
	a.targa("OUTBOUND  /  LANES 1 – 5", Vector3(11.3, 3.1, -6.44), 0, Vector2(1.9, .3))
	a._carrello("platform_handcart", Vector3(12.4, 0, .4), 74, PRIMA)
	_catalogo("road_barrier", Vector3(18.6, 0, -.9), 90, PRIMA, 1.6, true)
	_catalogo("road_barrier", Vector3(18.9, 0, -.4), 62, DOPO, 1.6, true)
	a.prop("Vegetation_NeedleGrass_Mature", Vector3(9.7, .01, -.4), 20, .8, DOPO)
	a.prop("Vegetation_SwordFern_Mature", Vector3(15.1, .01, -3.0), 100, .7, DOPO)


## Angolo di ricarica dei carrelli elevatori contro la parete di Smistamento.
func _ricarica_carrelli() -> void:
	a.bifase("forklift", Vector3(21.6, 0, -4.6), 180, Vector3(1.12, 2.04, 2.8))
	a.bifase("service_box", Vector3(20.2, 1.32, -6.335), 0, Vector3.ZERO)
	a.asta(Vector3(20.2, 1.75, -6.4), Vector3(20.2, 3.2, -6.4), .07, a.acciaio)
	a.targa("FORKLIFT CHARGING", Vector3(21.6, 2.75, -6.44), 0, Vector2(1.2, .2))
	for x in [20.6, 22.6]:
		a.blocco(x, .01, -4.6, .08, .01, 3.0, a.arancio, COMUNE, false)
	_catalogo("field_cable_drum", Vector3(23.4, 0, -5.8), 15, PRIMA, .7, true)
	_catalogo("field_cable_drum", Vector3(23.1, 0, -5.4), 90, DOPO, .7, true)


## Stanza ristoro del personale nella striscia tra la sala e la parete sud, aperta su
## Ricevimento. Nel Prima il turno di notte ci ha appena fatto colazione.
func _ristoro() -> void:
	a.blocco(13.3, 1.7, 11.66, .2, 3.4, 2.9, a.intonaco)
	a.blocco(15.8, 3.45, 11.66, 5.2, .1, 2.9, a.acciaio)
	# Architrave sull'ingresso, verso Ricevimento.
	a.blocco(18.35, 3.25, 11.66, .2, .4, 2.9, a.acciaio)
	a.targa("STAFF ROOM", Vector3(18.482, 3.25, 11.66), 90, Vector2(1.0, .22))
	# Tre armadietti: nel Dopo il terzo è stato forzato e svuotato a metà.
	for i in 3:
		_catalogo("vented_locker", Vector3(14.0 + i * .62, 0, 12.82), 180, PRIMA, 1.9, true)
		if i < 2:
			_catalogo("vented_locker", Vector3(14.0 + i * .62, 0, 12.82), 180, DOPO, 1.9, true)
	a.modello("security_locker", Vector3(15.24, 0, 12.78), 180, DOPO)
	a.trasparente(L.blocco(Vector3(15.24, .95, 12.78), Vector3(.6, 1.9, .6), null, DOPO))
	_catalogo("field_canteen", Vector3(15.18, .06, 12.86), 30, DOPO, .22)
	_catalogo("strapped_bedroll", Vector3(15.3, .08, 12.7), 90, DOPO, .5)
	_catalogo("enamel_mess_mug", Vector3(15.6, 0, 12.3), 70, DOPO, .1)
	var tavola := _catalogo("shelter_mess_table", Vector3(16.3, 0, 11.4), 90, PRIMA, 1.8, true)
	_catalogo("shelter_mess_table", Vector3(16.4, 0, 11.45), 99, DOPO, 1.8, true)
	# Uno sgabello da lavoro accanto agli armadietti; nel Dopo è rovesciato.
	_catalogo("operator_stool", Vector3(17.6, 0, 12.5), 20, PRIMA, .55)
	_catalogo("operator_stool", Vector3(17.95, .2, 12.45), -40, DOPO, .55).rotation_degrees.z = 85
	var tavolo: float = (L._aabb_locale(tavola).end.y) * tavola.scale.y
	_catalogo("enamel_mess_mug", Vector3(16.1, tavolo, 11.2), 20, PRIMA, .1)
	_catalogo("enamel_mess_mug", Vector3(16.5, tavolo, 11.7), -60, PRIMA, .1)
	_catalogo("night_shift_log", Vector3(16.4, tavolo, 11.45), 80, PRIMA, .3)
	_catalogo("shift_wall_clock", Vector3(13.42, 2.3, 11.6), 90, PRIMA, .34)
	_catalogo("shift_wall_clock", Vector3(13.42, 2.3, 11.6), 90, DOPO, .34)
	a.fixture(Vector3(16.0, 3.35, 11.6), a.luce_calda, .7, 5.0, PRIMA)
	a.prop("Vegetation_HangingVines_Mature", Vector3(15.0, 3.35, 11.0), 0, .7, DOPO)
	a.prop("Vegetation_MossCushion_Mature", Vector3(17.6, .01, 12.6), 10, .6, DOPO)
	L.usabile(Vector3(16.4, tavolo + .2, 11.45), Vector3(.5, .3, .4), PRIMA,
			func(): return "Read night shift log",
			func(): L.documento.mostra_documento("Staff room / night shift log", L.ARCHIVIO.TURNO_NOTTE))


## Smistamento: banchi dei colli e bancali lungo la parete ovest.
func _smistamento() -> void:
	for z: float in [6.6, 4.2]:
		pila(Vector3(-16.7, 0, z), 0, 2, true, "cardboard_box_01", Vector3.RIGHT)
	pila(Vector3(-16.7, 0, -3.6), 0, 1, true, "plastic_crate_01", Vector3.RIGHT)
	for ep in [PRIMA, DOPO]:
		a._scansione("steel_frame_shelves_01", Vector3(-17.75, 0, 1.4), 90, Vector3(2.2, 2.04, .6), ep)
	a.trasparente(L.blocco(Vector3(-17.75, 1.02, 1.4), Vector3(.62, 2.04, 2.2), null))
	for i in 3:
		_collo("cardboard_box_01", Vector3(-17.75, [.11, .592, 1.075][i], .9 + i * .4), .42, 90, PRIMA)
	_collo("plastic_crate_01", Vector3(-16.9, 0, 1.0), .45, 140, DOPO, Vector3(0, 0, 70))
	a.targa("SORTING  /  INBOUND PARCELS", Vector3(-18.125, 2.6, 6.6), 90, Vector2(1.7, .24))


# --- Baia, stoccaggio, spedizioni ------------------------------------------------------------

func _baia() -> void:
	pila(Vector3(1.6, 0, -8.4), 0, 2)
	pila(Vector3(15.9, 0, -8.6), 0, 3, true, "cardboard_box_01", Vector3.LEFT)
	pila(Vector3(15.9, 0, -10.8), 0, 1, true, "plastic_crate_01", Vector3.LEFT)
	a.bifase("forklift", Vector3(13.6, 0, -9.0), 15, Vector3(1.12, 2.04, 2.8))
	a.targa("BAYS 02 – 04  /  LOAD IN ORDER", Vector3(8.65, 3.0, -6.44 - .7), 180, Vector2(1.9, .26))


func _stoccaggio() -> void:
	for z: float in [-17.9, -20.3]:
		pila(Vector3(34.8, 0, z), 90, 2, true, "cardboard_box_01", Vector3.LEFT)
	pila(Vector3(34.8, 0, -26.6), 90, 1, true, "wooden_military_crate", Vector3.LEFT)
	a._carrello("platform_handcart", Vector3(26.2, 0, -12.4), 3, PRIMA)
	a._carrello("platform_handcart", Vector3(27.1, 0, -13.6), 48, DOPO)


func _spedizioni() -> void:
	pila(Vector3(13.8, 0, -37.4), 0, 2)
	pila(Vector3(15.9, 0, -36.6), 10, 1, true, "plastic_crate_01")
	pila(Vector3(-10.7, 0, -48.9), 0, 2, true, "cardboard_box_01", Vector3(1, 0, 1))
	a.targa("OUTBOUND  /  CONVOY STAGING", Vector3(11.0, 3.2, -50.05 + .17), 0, Vector2(1.8, .26))
	_baia_d()


## Baia D: la serranda verso il piazzale e il secondo camion del convoglio, NT-066, fermo in
## retromarcia contro la banchina. Alle 05:58 aspetta di essere caricato; nel Dopo non è mai partito.
func _baia_d() -> void:
	const CENTRO := Vector3(5.0, 0, -45.1)
	for ep in [PRIMA, DOPO]:
		a._a_muro("incident_roller_shutter", Vector3(CENTRO.x, 1.74, -49.98), 0, ep, 3.2)
	a.targa("BAY D  /  CONVOY NT-066", Vector3(CENTRO.x, 3.78, -49.93), 0, Vector2(1.6, .24))
	# Cabina verso la sala (+Z), porte posteriori e sponda contro la serranda.
	for ep in [PRIMA, DOPO]:
		a.modello("convoy_truck", CENTRO, 0, ep)
	L.blocco(CENTRO + Vector3(0, 1.8, 0), Vector3(2.55, 3.6, 8.3), null)
	# I pallet pronti per la sponda (i ceppi sono già nel modello).
	pila(Vector3(2.55, 0, -47.6), 90, 2, true, "cardboard_box_01", Vector3(0, 0, 1))
	pila(Vector3(15.0, 0, -49.3), 0, 1, true, "plastic_crate_01")
	_catalogo("road_barrier", Vector3(2.4, 0, -43.0), 90, PRIMA, 1.4)
