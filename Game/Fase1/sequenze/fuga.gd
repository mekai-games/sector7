extends "res://Game/Fase1/sequenze/sequenza.gd"
## Il piano 30 sventrato: da attraversare senza farsi scoprire (torre/piano_30.gd).
## Il corridoio è crollato: dalla scala principale si entra nel soggiorno del 30D. Lì una breve scena
## guidata mostra due creature che si aggirano tra la cucina del 30C e la camera del 30B: non si sono
## accorte del giocatore. Poi la parte furtiva: cucina, camera (una terza dorme accanto al letto),
## corridoio ovest (una quarta striscia avanti e indietro), ufficio del 30F (una quinta), stanzetta,
## breccia nel corridoio di servizio e porta tagliafuoco. Nella camera tre Nidiata (i piccoli, a quattro
## zampe, un metro) mangiano accanto alla terza, girate verso di lei: danno le spalle a chi passa, ma
## sentono i passi di corsa; svegliate, cacciano in branco e balzano addosso.
## Le creature sono `sospettose` (mostro.gd): vedono solo davanti e il sospetto sale piano, meno se si
## sta accovacciati e fermi; a metà vanno a vedere, pieno cacciano. Bottiglie e mattoni (lanciabili.gd)
## le spostano dove cadono. Scoperti, si scappa: oltre la porta tagliafuoco, chiusa con tutte fuori.
## Arrivati di là senza nessuna alle calcagna, la porta si accosta da sola, piano.
## Se si muore si riparte dall'arrivo al 30 e la scena si ripete (più corta).

const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")
const ZONA := preload("res://Game/Nucleo/zona.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")
## Creature: variante, dove sta (punto del piano), passo del giro (0 = dorme), clip del giro, vista.
const BRANCO := [["base", "giro_capo", .66, &"Walk", 11.0], ["ferita", "giro_secondo", .62, &"Walk", 11.0],
		["base", "giro_corridoio", .3, &"Crawl", 10.0], ["mutata", "giro_ufficio", .64, &"Walk", 11.0],
		["ferita", "dormiente", 0.0, &"Walk", 5.0],
		["nidiata", "nido_1", 0.0, &"Crawl", 5.0], ["nidiata", "nido_2", 0.0, &"Crawl", 5.0],
		["nidiata", "nido_3", 0.0, &"Crawl", 5.0]]
## Dopo quanti secondi dal passaggio le creature smettono di costare (sono dall'altra parte della porta).
const ABBANDONO := 26.0

signal iniziata
signal superata

var mostri: Array[CharacterBody3D] = []
var porta: Node3D
var zona: Area3D
var neon: OmniLight3D
var stato := "attesa"   # attesa, scena, furtivo, superata
## Vero da quando una creatura lo ha scoperto (si torna falso quando nessuna caccia più).
var scoperto := false
var _vista_prima := false
var _alla_porta := 0.0
var _senza_caccia := 0.0


func prepara() -> void:
	var torre: Node3D = liv.torre
	porta = torre.porta(30, "tagliafuoco")
	porta.chiusa.connect(_porta_chiusa)
	neon = torre.punto("neon_fuga")
	var radice: Node3D = torre.radici[30]
	for i in BRANCO.size():
		var m: CharacterBody3D = MOSTRO.new()
		m.variante = BRANCO[i][0]
		m.velocita = 4.4
		m.danno = 30.0
		if m.variante == "nidiata":
			m.rendi_nidiata()
		m.vista = BRANCO[i][4]
		m.attenta = true
		m.sospettosa = true
		m.giro_navigato = true
		m.clip_giro = BRANCO[i][3]
		if BRANCO[i][2] <= 0.0:
			m.posa = &"Idle_Quadruped"
		m.name = "Furtiva%d" % i
		radice.add_child(m)
		m.collega(liv, liv.giocatore)
		# Chiusa la tagliafuoco, chi insegue si ferma a martellarla (regge).
		m.porta = porta
		mostri.append(m)
	_rimetti_branco()
	zona = ZONA.crea(torre.punto("innesco_furtivo"), Vector3(2.6, 2.6, 2.2))
	radice.add_child(zona)
	# Nelle foto fisse la scena non parte (girerebbe la camera).
	if not "--cattura" in OS.get_cmdline_user_args():
		zona.entrato.connect(_scena)


## Tutte al loro posto, senza memoria del giocatore.
func _rimetti_branco() -> void:
	for i in mostri.size():
		var m := mostri[i]
		if not m.e_viva():
			continue
		var dove: Variant = liv.torre.punto(BRANCO[i][1])
		m.velocity = Vector3.ZERO
		m.sospetto = 0.0
		m.show()
		m.process_mode = Node.PROCESS_MODE_INHERIT
		m.a_terra_subito()
		if dove is Array:
			var giro: Array = dove
			m.global_position = giro[0]
			var verso: Vector3 = giro[1] - giro[0]
			m.rotation.y = atan2(verso.x, verso.z)
			m.stato = m.DORME
			m.vaga(giro, BRANCO[i][2])
		else:
			m.global_position = dove
			m.rotation.y = deg_to_rad(200.0)
			if m.variante == "nidiata":
				# Il muso verso la creatura che mangia (e verso il sangue).
				var cibo: Vector3 = liv.torre.punto("dormiente") - dove
				m.rotation.y = atan2(cibo.x, cibo.z)
			m.stato = m.DORME
			m.suona_clip(&"Idle_Quadruped", 0.0)


func _process(dt: float) -> void:
	if stato == "superata" and _alla_porta > 0.0:
		_alla_porta -= dt
		if _alla_porta <= 0.0:
			for m in mostri:
				m.hide()
				m.process_mode = Node.PROCESS_MODE_DISABLED
		return
	# Da morto non si passa niente (il checkpoint si scriverebbe sul corpo a terra).
	if stato != "furtivo" or not liv.attivo or liv.vita.e_morto:
		return
	var caccia := _caccia()
	if caccia and not scoperto:
		scoperto = true
		_senza_caccia = 0.0
		liv.sottotitoli.interrompi()
		liv.sottotitoli.di(TESTI.FURTIVO_SCOPERTO, 1.8)
		liv.sottotitoli.obiettivo(TESTI.OBIETTIVO_SCAPPA)
	elif scoperto and not caccia:
		_senza_caccia += dt
		if _senza_caccia > 6.0:
			scoperto = false
			liv.sottotitoli.obiettivo(TESTI.OBIETTIVO_FURTIVO)
	# Di là dalla porta, nella stanza della scala, senza nessuna alle calcagna: fatto.
	var g: Vector3 = liv.giocatore.global_position
	if g.z > M.SERVIZIO_Z + .5 and absf(g.x) < 4.0 and absf(g.y - M.y(30)) < 1.0 and not caccia:
		_supera()


## Una creatura sta cacciando il giocatore.
func _caccia() -> bool:
	for m in mostri:
		if m.e_viva() and m.process_mode != Node.PROCESS_MODE_DISABLED \
				and m.stato in [m.ALLERTA, m.INSEGUE, m.ATTACCA, m.ALLA_PORTA, m.SFONDA, m.SCALA, m.STORDITA]:
			return true
	return false


# --- Scena guidata ---------------------------------------------------------------------------

func _scena() -> void:
	if stato != "attesa":
		return
	stato = "scena"
	iniziata.emit()
	var g: CharacterBody3D = liv.giocatore
	liv.attivo = false
	liv.hud_vita.bande(true, .5)
	liv.sottotitoli.interrompi()
	liv.sottotitoli.obiettivo("")
	# Il neon del corridoio ovest sfarfalla: di là qualcosa si muove.
	if neon:
		var tw := create_tween()
		for k in 6:
			tw.tween_property(neon, "light_energy", .15 if k % 2 == 0 else 1.0, .07 + k * .02)
	var capo := mostri[0]
	liv.suoni.suona("mostro_ringhio", capo.global_position + Vector3(0, 1.0, 0), 2.0)
	if not _vista_prima:
		liv.sottotitoli.sequenza(TESTI.FURTIVO)
	await g.guarda_verso(capo.global_position + Vector3(0, 1.2, 0), 1.0)
	# Lo sguardo segue il capo per qualche secondo: si aggira, non si accorge di nulla. A metà la torcia
	# si spegne: con la luce accesa lo vedrebbero da lontano.
	var tempo := 0.0
	var durata := 4.6 if not _vista_prima else 1.6
	var spenta := false
	while tempo < durata:
		await get_tree().process_frame
		tempo += get_process_delta_time()
		if not spenta and tempo > (2.6 if not _vista_prima else .4):
			spenta = true
			if g.torcia.visible:
				g.torcia.visible = false
				liv.suoni.suona("tasto", g.occhio.global_position, -6.0)
		var verso: Vector3 = capo.global_position + Vector3(0, 1.2, 0) - g.occhio.global_position
		var yaw := atan2(-verso.x, -verso.z)
		g.rotation.y = lerp_angle(g.rotation.y, yaw, clampf(get_process_delta_time() * 3.0, 0.0, 1.0))
	liv.hud_vita.bande(false, .4)
	liv.sottotitoli.obiettivo(TESTI.OBIETTIVO_FURTIVO)
	if not _vista_prima:
		liv.messaggio(TESTI.FURTIVO_AIUTO)
	liv.attivo = true
	stato = "furtivo"
	scoperto = false
	_vista_prima = true


func _porta_chiusa() -> void:
	if stato != "furtivo" or liv.vita.e_morto:
		return
	# Sbattuta restando dalla parte delle creature non conta: si chiuderebbe a chiave con il giocatore
	# fuori, e il checkpoint "dopo_porta" lo farebbe ripartire lì, chiuso fuori per sempre.
	if not giocatore_di_la():
		return
	# Se una creatura è già passata la porta non conta: devono restare tutte fuori.
	for m in mostri:
		if di_qua(m):
			return
	_supera()


## La creatura è dalla parte del giocatore: nella stanza della scala di servizio o sulle sue rampe
## (non basta essere oltre il piano della porta: l'ufficio del 30F sta più a nord, dietro il muro).
func di_qua(m: Node3D) -> bool:
	var p := m.global_position
	return m.e_viva() and m.visible and absf(p.x) < 4.0 and p.z > M.SERVIZIO_Z + .3 and p.y > M.y(29) - .5 \
			and p.y < M.y(30) + 1.5


## Il giocatore è nella stanza della scala di servizio (o sulle rampe), di là dalla tagliafuoco.
func giocatore_di_la() -> bool:
	var p: Vector3 = liv.giocatore.global_position
	return absf(p.x) < 4.0 and p.z > M.SERVIZIO_Z + .3 and p.y > M.y(29) - .5 and p.y < M.y(30) + 1.5


func _supera() -> void:
	if stato == "superata":
		return
	stato = "superata"
	_alla_porta = ABBANDONO
	if porta.stato == PORTA.APERTA:
		porta.chiudi()
	liv.sottotitoli.interrompi()
	liv.sottotitoli.sequenza(TESTI.FURTIVO_FATTO if not scoperto else TESTI.PORTA_CHIUSA)
	liv.sottotitoli.obiettivo(TESTI.OBIETTIVO_SERVIZIO)
	superata.emit()
	await attendi(1.2)
	# Nel frattempo si è morti e ripartiti (ripristina rimette "attesa"), o si è tornati indietro:
	# niente chiave né checkpoint, se no si resta chiusi fuori.
	if stato != "superata" or liv.vita.e_morto or not giocatore_di_la():
		return
	if porta.stato == PORTA.APERTA:
		porta.chiudi()
	porta.stato = PORTA.A_CHIAVE
	porta.testo_a_chiave = TESTI.PORTA_NON_APRIRE
	await attendi(.8)
	if stato == "superata" and not liv.vita.e_morto and giocatore_di_la():
		liv.salva_checkpoint("dopo_porta")


# --- Checkpoint ------------------------------------------------------------------------------

func salva() -> Variant:
	return {"superata": stato == "superata", "vista": _vista_prima}


func ripristina(dati: Variant) -> void:
	var d: Dictionary = dati if dati is Dictionary else {}
	_vista_prima = d.get("vista", _vista_prima) or _vista_prima
	scoperto = false
	if d.get("superata", false):
		stato = "superata"
		porta.imposta(PORTA.A_CHIAVE)
		porta.testo_a_chiave = TESTI.PORTA_NON_APRIRE
		for m in mostri:
			m.hide()
			m.process_mode = Node.PROCESS_MODE_DISABLED
		# Salvataggi vecchi scritti con il giocatore dalla parte sbagliata (porta sbattuta dalle
		# creature, o morto mentre si chiudeva): si riparte di là dalla porta, non chiusi fuori.
		# Solo per il checkpoint della porta: da quelli dopo (22, cunicolo, atterraggio nel palazzo di
		# fronte) il giocatore è lontano dalla porta di proposito e non va riportato al 30.
		if liv.id_checkpoint() == "dopo_porta" and not giocatore_di_la():
			var g: CharacterBody3D = liv.giocatore
			g.rinasci(liv.torre.punto("oltre_porta"))
			var verso: Vector3 = liv.torre.punto("scala_servizio_30") - g.global_position
			g.rotation.y = atan2(-verso.x, -verso.z)
		return
	stato = "attesa"
	porta.imposta(PORTA.APERTA)
	if neon:
		neon.light_energy = 1.0
	_rimetti_branco()
	zona.riarma()
