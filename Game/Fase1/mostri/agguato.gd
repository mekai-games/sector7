extends Node
## Agguato: una creatura nascosta che salta fuori quando il giocatore passa (jumpscare).
## Vale in ogni livello che ha `giocatore`, `suoni` e `attivo` (torre, deposito, città).
##
## Tipi:
##   tana    rannicchiata al buio, cieca e quasi sorda: entrati nella zona si gira, urla e attacca da vicino
##   cade    nascosta nel controsoffitto: entrati nella zona cade davanti (gravità vera), urla e attacca
##   appare  spenta finché la scena non chiama `scatta()` (la luce che torna dopo il blackout): è lì
##   fugge   solo spavento (dove il giocatore è disarmato): è lì, si gira, urla, scappa lungo `via` e
##           sparisce (fuori da una finestra, dietro un angolo)
## Al checkpoint chi è morta resta morta; le altre tornano nascoste al loro posto e l'agguato si riarma.
## `fugge` scatta una volta sola.
##
##   var a := AGGUATO.crea(liv, mostro, "cade", centro_zona, misure_zona)
##   a.dove = Vector3(...)  # dove sta (o dove atterra)
##   radice.add_child(a)    # dopo add_child del mostro e collega()

const ZONA := preload("res://Game/Nucleo/zona.gd")
## Da quanto sopra il pavimento si lascia cadere (piedi): sotto un soffitto di 3,25 m il corpo ci sta.
const CADUTA := 1.75
## Volume del colpo di spavento (dB).
const COLPO_DB := 2.0

var liv: Node
var m: CharacterBody3D
var tipo := "tana"
## Dove sta la creatura (o dove atterra, per `cade`), a pavimento.
var dove := Vector3.ZERO
## Verso dove guarda prima di scattare (gradi, come rotation.y). NAN = verso il centro della zona.
var verso := NAN
## Per `fugge`: i punti della fuga (a pavimento o in aria); all'ultimo sparisce.
var via: Array = []
## Per `fugge`: nascosta finché non scatta, poi esce correndo lungo `entrata` e si ferma a urlare.
var nascosta := false
var entrata: Array = []
## Per `appare`: dietro le spalle del giocatore (se lì c'è posto), invece che in `dove`.
var dietro := false
## Scatta solo se vale (nel deposito e in città: solo nel Dopo, dove la creatura esiste).
var condizione := Callable()
## Per `fugge`: passo della fuga (m/s).
var passo_fuga := 6.5
var zona: Area3D
var scattato := false
var _centro := Vector3.ZERO
var _misure := Vector3.ONE
var _in_caduta := false
var _vista := 10.0
var _udito := 26.0
## Vista e udito tornano normali appena si sveglia (anche se la si sveglia a colpi prima della zona).
var _sensi_tornati := true
var _tw: Tween
var _riprova := 0.0


static func crea(livello: Node, creatura: CharacterBody3D, quale: String, centro: Vector3, misure: Vector3) -> Node:
	var a: Node = load("res://Game/Fase1/mostri/agguato.gd").new()
	a.liv = livello
	a.m = creatura
	a.tipo = quale
	a._centro = centro
	a._misure = misure
	a.dove = creatura.global_position if creatura.is_inside_tree() else centro
	a.name = "Agguato_" + String(creatura.name)
	creatura.set_meta("agguato", a)
	return a


func _ready() -> void:
	_vista = m.vista
	_udito = m.udito
	if tipo != "appare":
		# Non una volta sola: se non può scattare (documento aperto, l'altra epoca) riprova restando dentro.
		zona = ZONA.crea(_centro, _misure, false)
		add_child(zona)
		zona.entrato.connect(scatta)
	_nascondi.call_deferred()


## Al suo posto, in attesa: nascosta (cade, appare) o rannicchiata, cieca e quasi sorda (tana, fugge).
func _nascondi() -> void:
	scattato = false
	_in_caduta = false
	if not m.e_viva():
		return
	m.velocity = Vector3.ZERO
	m.a_terra_subito()
	m.global_position = dove
	if is_nan(verso):
		var d := _centro - dove
		m.rotation.y = atan2(d.x, d.z)
	else:
		m.rotation.y = deg_to_rad(verso)
	m.vita = m.vita_massima
	m.stato = m.DORME
	m.vista = 0.0
	m.udito = 4.0
	_sensi_tornati = false
	m.suona_clip(&"Idle_Quadruped", 0.0)
	if tipo in ["cade", "appare"] or nascosta:
		m.hide()
		m.process_mode = Node.PROCESS_MODE_DISABLED
		# Sotto il pavimento: nascosta non si urta e i colpi non la trovano.
		m.global_position = dove + Vector3(0, -40.0, 0)
	else:
		m.show()
		m.process_mode = Node.PROCESS_MODE_INHERIT
	if zona:
		zona.riarma()


func scatta() -> void:
	if scattato or not m.e_viva() or not liv.attivo or (condizione.is_valid() and not condizione.call()):
		return
	scattato = true
	var g: CharacterBody3D = liv.giocatore
	m.vista = _vista
	m.udito = _udito
	match tipo:
		"tana":
			_colpo(m.global_position, .45)
			_gira_verso_giocatore()
			m.risveglia(true)
		"cade":
			# Prima il controsoffitto che cede, un attimo dopo il corpo.
			liv.suoni.suona("calcinacci", dove + Vector3(0, 2.8, 0), 4.0)
			await get_tree().create_timer(.18, false).timeout
			if not m.e_viva():
				return
			m.global_position = dove + Vector3(0, CADUTA, 0)
			_gira_verso_giocatore()
			m.show()
			m.process_mode = Node.PROCESS_MODE_INHERIT
			m.stato = m.DORME
			m.vista = 0.0
			_in_caduta = true
			_colpo(dove + Vector3(0, 1.5, 0), .55)
		"appare":
			m.global_position = _alle_spalle() if dietro else dove
			_gira_verso_giocatore()
			m.show()
			m.process_mode = Node.PROCESS_MODE_INHERIT
			_colpo(m.global_position + Vector3(0, 1.0, 0), .5)
			m.risveglia(true)
		"fugge":
			m.vista = 0.0
			m.guida(true)
			if nascosta:
				# Prima il fracasso di là, poi esce di corsa.
				liv.suoni.suona("porta_urto", dove + Vector3(0, 1.0, 0), 4.0)
				m.global_position = dove
				m.show()
				m.process_mode = Node.PROCESS_MODE_INHERIT
			if not entrata.is_empty():
				_tw = _corsa(entrata)
				await _tw.finished
				if not m.e_viva():
					return
			_colpo(m.global_position, .4)
			_gira_verso_giocatore()
			m.suona_clip(&"Roar_Quadruped", .15, 1.2)
			liv.suoni.suona("mostro_urlo", m.global_position + Vector3(0, 1.0, 0), 4.0)
			await get_tree().create_timer(1.1, false).timeout
			_scappa()
	if g and g.has_method("scuoti"):
		g.scuoti(.35)


func _physics_process(dt: float) -> void:
	if zona and zona.dentro and not scattato:
		_riprova -= dt
		if _riprova <= 0.0:
			_riprova = .4
			scatta()
	if not _sensi_tornati and not _in_caduta and m.e_viva() and m.stato != m.DORME and m.stato != m.GUIDATA:
		_sensi_tornati = true
		m.vista = _vista
		m.udito = _udito
	# Atterrata: l'urlo in faccia e poi addosso.
	if _in_caduta and m.e_viva() and m.is_on_floor():
		_in_caduta = false
		m.vista = _vista
		liv.suoni.suona("carne_caduta", m.global_position, 4.0)
		var g: Node = liv.giocatore
		if g and g.has_method("scuoti"):
			g.scuoti(.4)
		m.risveglia(true)


## Il colpo di spavento (e la creatura che si fa sentire).
func _colpo(p: Vector3, scossa: float) -> void:
	liv.suoni.suona("spavento", null, COLPO_DB)
	liv.suoni.suona("mostro_ringhio", p, 4.0)
	var g: Node = liv.giocatore
	if g and g.has_method("scuoti"):
		g.scuoti(scossa)


func _gira_verso_giocatore() -> void:
	var d: Vector3 = liv.giocatore.global_position - m.global_position
	m.rotation.y = atan2(d.x, d.z)


## Di corsa lungo `via` (senza fisica: la strada è libera, fuori dalla finestra non c'è pavimento), poi via.
func _scappa() -> void:
	if not m.e_viva():
		return
	_tw = _corsa(via)
	_tw.tween_callback(func() -> void:
		m.hide()
		m.process_mode = Node.PROCESS_MODE_DISABLED)


## Di corsa da un punto all'altro (senza fisica).
func _corsa(punti: Array) -> Tween:
	m.suona_clip(&"Gallop", .15)
	var tw := m.create_tween()
	var da := m.global_position
	for p: Vector3 in punti:
		var tratto := da.distance_to(p)
		var d := p - da
		tw.tween_callback(func() -> void: m.rotation.y = atan2(d.x, d.z))
		tw.tween_property(m, "global_position", p, maxf(tratto, .05) / passo_fuga)
		da = p
	return tw


## Un metro e mezzo alle spalle del giocatore, se lì c'è pavimento navigabile e niente in mezzo.
func _alle_spalle() -> Vector3:
	var g: Node3D = liv.giocatore
	var indietro := g.global_basis.z
	indietro.y = 0.0
	if indietro.length() < .1:
		return dove
	var p := g.global_position + indietro.normalized() * 1.6
	var mappa := m.get_world_3d().navigation_map
	var su_nav := NavigationServer3D.map_get_closest_point(mappa, p)
	if absf(su_nav.y - p.y) > .4 or Vector2(su_nav.x - p.x, su_nav.z - p.z).length() > .25:
		return dove
	var q := PhysicsRayQueryParameters3D.create(g.global_position + Vector3(0, 1.0, 0), su_nav + Vector3(0, 1.0, 0), 1)
	if not m.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return dove
	return su_nav


# --- Checkpoint -------------------------------------------------------------------------------

func salva() -> Dictionary:
	return {"scattato": scattato, "morta": not m.e_viva()}


func ripristina(d: Variant) -> void:
	var dati: Dictionary = d if d is Dictionary else {}
	if dati.get("morta", false) or not m.e_viva():
		return
	if tipo == "fugge" and dati.get("scattato", false):
		if _tw and _tw.is_valid():
			_tw.kill()
		scattato = true
		m.hide()
		m.process_mode = Node.PROCESS_MODE_DISABLED
		return
	if _tw and _tw.is_valid():
		_tw.kill()
	_nascondi()
