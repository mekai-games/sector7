extends "res://Game/Fase1/sequenze/sequenza.gd"
## Il laboratorio S-Corp del 22, dall'arrivo con l'ascensore alle shard.
##   vetro      cammina nel laboratorio di contenimento, dietro la vetrata (non vede attraverso il
##              vetro). Quando il giocatore passa davanti alla porta 22C la sfonda.
##   corridoio  si trascina in fondo al corridoio ovest, verso il caveau
##   uffici     dorme tra le scrivanie del 22G: la lavagna con il codice è lì
## Il caveau A-07 è vuoto (il guardiano è stato tolto il 24/11): resta il suo nido, con le uova.
## Il caveau si apre dal tastierino con la data del test Pendulum (piano_22.CODICE).

const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")
const ZONA := preload("res://Game/Nucleo/zona.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")
const TASTIERINO := preload("res://Game/Fase1/oggetti/tastierino.gd")
const PIANO_22 := preload("res://Game/Fase1/torre/piano_22.gd")
const COMUNE := -1

## nome: [variante, punto, verso dove guarda (gradi), posa, vita, danno, vista]
const CREATURE := {
	"vetro": ["base", "mostro_vetro", 90.0, &"Idle_Quadruped", 90.0, 26.0, 9.0],
	"corridoio": ["ferita", "mostro_corridoio_22", 90.0, &"Idle", 80.0, 24.0, 10.0],
	"uffici": ["ferita", "mostro_uffici", 180.0, &"Idle", 80.0, 26.0, 6.0],
}

var mostri := {}
var attivo := false
var caveau_aperto := false
var _vetro_scattato := false
var _tastierino: CanvasLayer
var zona_vetro: Area3D


func prepara() -> void:
	var t: Node3D = liv.torre
	var radice: Node3D = t.radici[22]
	var y := M.y(22)
	t.piani[22].punti["mostro_corridoio_22"] = Vector3(-13.0, y, .2)
	for nome in CREATURE:
		var d: Array = CREATURE[nome]
		var m: CharacterBody3D = MOSTRO.new()
		m.variante = d[0]
		m.posa = d[3]
		m.vita_massima = d[4]
		m.danno = d[5]
		m.vista = d[6]
		m.name = "Creatura22_" + nome
		m.attenta = true
		# Quella del corridoio corre anche sul soffitto; quella degli uffici ci dorme appesa.
		m.rampicante = nome in ["corridoio", "uffici"]
		m.appeso = nome == "uffici"
		radice.add_child(m)
		m.collega(liv, liv.giocatore)
		mostri[nome] = m
	_rimetti(mostri.keys())
	zona_vetro = ZONA.crea(t.punto("innesco_vetro"), Vector3(2.2, 2.6, 2.4))
	radice.add_child(zona_vetro)
	zona_vetro.entrato.connect(_sfonda)
	liv.usabile(t.punto("tastierino"), Vector3(.35, .4, .3), COMUNE,
			func() -> String: return TESTI.TASTIERINO if not caveau_aperto and _tastierino == null else "", _usa_tastierino)
	liv.giocatore.sparato.connect(_sparo)


func _rimetti(nomi: Array) -> void:
	for nome in nomi:
		var d: Array = CREATURE[nome]
		var m: CharacterBody3D = mostri[nome]
		if m.stato == m.MORTA:
			var nuovo: CharacterBody3D = MOSTRO.new()
			for prop in ["variante", "posa", "vita_massima", "danno", "vista", "attenta", "rampicante", "appeso"]:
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
	if attivo:
		_giri()


## Il giocatore è sceso al 22: le creature del laboratorio cominciano a muoversi.
func attiva() -> void:
	if attivo:
		return
	attivo = true
	for nome in mostri:
		mostri[nome].process_mode = Node.PROCESS_MODE_INHERIT
	_giri()


func _giri() -> void:
	var y := M.y(22)
	if mostri.vetro.e_viva() and not _vetro_scattato:
		mostri.vetro.vaga(liv.torre.punto("vetro_giro"), .3)
	if mostri.corridoio.e_viva():
		mostri.corridoio.vaga([Vector3(-13.0, y, .2), Vector3(-6.5, y, -.2), Vector3(-10.0, y, .3)], .28)


## Davanti alla porta del laboratorio: la creatura dietro il vetro la sfonda.
func _sfonda() -> void:
	if _vetro_scattato or not attivo:
		return
	_vetro_scattato = true
	var m: CharacterBody3D = mostri.vetro
	# Morta, o già tolta di scena (l'impulso della fuga nasconde le creature del laboratorio).
	if not m.e_viva() or not m.visible or m.process_mode == Node.PROCESS_MODE_DISABLED:
		return
	var porta: Node3D = liv.torre.porta(22, "C")
	m.global_position = porta.global_position + Vector3(.5, 0, -1.4)
	# Spallate contro la porta (il giocatore la vede tremare e ha il tempo di allontanarsi), poi salta.
	liv.messaggio(TESTI.VETRO_ROTTO)
	liv.suoni.suona("mostro_urlo", porta.global_position + Vector3(.4, 1.2, 0), 3.0)
	await porta.assalto(m.global_position, 3, .65)
	if not _vetro_scattato or not porta.e_rotta or not m.e_viva():
		return
	liv.giocatore.scuoti(.45)
	m.risveglia(true)


func _sparo(_punto: Vector3, _collider: Object) -> void:
	if not attivo:
		return
	for nome in mostri:
		mostri[nome].senti(liv.giocatore.global_position)


# --- Caveau ---------------------------------------------------------------------------------------

func _usa_tastierino() -> void:
	if caveau_aperto or _tastierino != null:
		return
	_tastierino = TASTIERINO.apri(liv, PIANO_22.CODICE)
	var giusto: bool = await _tastierino.chiuso
	_tastierino = null
	if giusto:
		apri_caveau()


func apri_caveau(subito := false) -> void:
	if caveau_aperto and not subito:
		return
	caveau_aperto = true
	var t: Node3D = liv.torre
	var schermo: MeshInstance3D = t.punto("schermo_tastierino")
	var md := schermo.material_override as StandardMaterial3D
	md.emission = Color("#3dff6a")
	md.albedo_color = Color("#06300f")
	var lastra: Node3D = t.punto("porta_caveau")
	var aperta_x: float = t.punto("caveau_aperto_x")
	var teca: Node3D = t.piani[22].punti.get("teca_nodo")
	if subito:
		lastra.global_position.x = aperta_x
		if teca:
			teca.get_node("Vetro").position.y = 2.5
		return
	liv.sottotitoli.sequenza(TESTI.TASTIERINO_GIUSTO)
	liv.suoni.suona("porta_sbatti", lastra.global_position + Vector3(0, 1.2, .3), 2.0)
	liv.giocatore.scuoti(.2)
	var tw := create_tween()
	tw.tween_interval(.6)
	tw.tween_property(lastra, "global_position:x", aperta_x, 3.2).set_trans(Tween.TRANS_SINE)
	if teca:
		tw.parallel().tween_property(teca.get_node("Vetro"), "position:y", 2.5, 3.0).set_delay(.8)
	liv.salva_checkpoint("caveau")
	liv._aggiorna_obiettivo()


# --- Checkpoint -----------------------------------------------------------------------------------

func salva() -> Variant:
	var morti := []
	for nome in mostri:
		if not mostri[nome].e_viva():
			morti.append(nome)
	return {"morti": morti, "attivo": attivo, "caveau": caveau_aperto, "vetro": _vetro_scattato}


func ripristina(dati: Variant) -> void:
	var d: Dictionary = dati if dati is Dictionary else {}
	var morti: Array = d.get("morti", [])
	attivo = d.get("attivo", false)
	_vetro_scattato = d.get("vetro", false)
	var da_rimettere := []
	for nome in mostri:
		if not nome in morti:
			da_rimettere.append(nome)
	_rimetti(da_rimettere)
	zona_vetro.riarma()
	var porta: Node3D = liv.torre.porta(22, "C")
	if _vetro_scattato:
		porta.imposta(PORTA.CHIUSA)
		porta.rompi(Vector3.ZERO, true)
	else:
		porta.giro = 100.0
		porta.si_chiude = true
		porta.imposta(PORTA.CHIUSA)
	var aperto: bool = d.get("caveau", false)
	if aperto:
		apri_caveau(true)
	else:
		caveau_aperto = false
		var lastra: Node3D = liv.torre.punto("porta_caveau")
		lastra.global_position.x = (PIANO_22.CAVEAU.x + PIANO_22.CAVEAU.y) * .5
	if liv.oggetti.has("shard"):
		liv.oggetti.shard.testo = TESTI.SHARD[0]
