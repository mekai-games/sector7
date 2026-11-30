extends "res://Game/Fase1/sequenze/sequenza.gd"
## La discesa al 22: dal quadro generale del 29 all'uscita sul tetto della cabina bloccata.
##   spento      la linea di riserva è staccata: il pulsante dell'ascensore è morto
##   corrente    generatore della sala quadri avviato: le luci tornano (entrando senza corrente calano)
##   al_29       l'ascensore è salito al 29, porte aperte
##   in_discesa  si scende; a metà la scossa, poi si riparte piano
##   bloccato    la cabina si pianta sotto il 22: luce rossa, resta la botola
##   sul_tetto   si è usciti dalla botola: le porte del 22 sono lì, chiuse
##   al_22       porte forzate col piede di porco: si entra nel laboratorio
## La chiave della sala quadri (29D) fa partire i graffi nel controsoffitto (`graffi()`): poco dopo
## una creatura sfonda il controsoffitto nel corridoio e insegue. Si combatte o ci si nasconde negli
## armadietti del posto di guardia.

signal arrivato_22

const COMUNE := -1
const ASC := preload("res://Game/Fase1/torre/ascensore.gd")
const MOSTRO := preload("res://Game/Fase1/mostri/mostro.gd")

var stato := "spento"
var asc: Node3D
var _graffi_fatti := false
var _occupato := false
## Cresce a ogni ripristino: le chiamate e le discese rimaste a metà si fermano alla prossima attesa.
var _giro := 0
## La creatura del controsoffitto (camera_viva e armadietti la cercano qui).
var mostri := {}
var _condotto_uscito := false
## Entrati nella sala quadri senza corrente: le luci della zona sono calate (`_calo()`).
var _calo_fatto := false
## Il rombo del generatore acceso e il suo tremito.
var _moto: AudioStreamPlayer3D
var _tremito: Tween
const MOTO := preload("res://Game/Audio/Ambienti/generatore_moto.wav")
## Quanto resta delle luci della zona quando la corrente cala.
const CALO_FINESTRA := .3
const CALO_NEON := .08


func prepara() -> void:
	var t: Node3D = liv.torre
	asc = t.ascensore
	asc.metti(_sotto_il_29())
	_crea_condotto()
	_luci_quadri(false)
	liv.usabile(t.punto("leva_punto"), Vector3(1.1, .9, 1.0), COMUNE,
			func() -> String: return TESTI.LEVA if stato == "spento" else "", _leva)
	liv.usabile(t.punto("chiama_ascensore"), Vector3(.4, .5, .4), COMUNE,
			func() -> String: return TESTI.CHIAMA if stato in ["spento", "corrente"] and not _occupato else "", _chiama)
	# Pulsantiera e botola viaggiano con la cabina.
	var pulsantiera: Area3D = liv.usabile(Vector3.ZERO, Vector3(.4, .5, .35), COMUNE,
			func() -> String: return TESTI.PULSANTIERA if stato == "al_29" and not _occupato else "", _scendi)
	pulsantiera.reparent(asc.cabina, false)
	pulsantiera.position = ASC.PULSANTIERA
	var botola: Area3D = liv.usabile(Vector3.ZERO, Vector3(1.0, .5, 1.0), COMUNE,
			func() -> String: return TESTI.BOTOLA if stato == "bloccato" else "", _botola)
	botola.reparent(asc.cabina, false)
	botola.position = Vector3(14.45, ASC.ALTO_CABINA - .2, 3.0)
	liv.usabile(Vector3(12.8, M.y(22) + 1.1, ASC.Z0 - .1), Vector3(1.2, 1.6, .5), COMUNE,
			func() -> String: return TESTI.PORTE_22 if stato == "sul_tetto" else "", _porte_22)


func _sotto_il_29() -> float:
	return M.y(29) - 8.0


# --- Chiave e graffi -----------------------------------------------------------------------------

## Presa la chiave del 29D: qualcosa si muove nel controsoffitto, sopra la testa del giocatore.
func graffi() -> void:
	if _graffi_fatti:
		return
	_graffi_fatti = true
	var da: Vector3 = liv.torre.punto("graffi_29d")
	liv.sottotitoli.sequenza(TESTI.GRAFFI)
	for k in 4:
		liv.suoni.suona("graffi", da + Vector3(k * 1.2, 0, k * .4), 2.0)
		if k == 1:
			liv.giocatore.scuoti(.12)
		await attendi(.7)
	await attendi(1.4)
	_cade_dal_soffitto()


func _crea_condotto() -> void:
	var m: CharacterBody3D = MOSTRO.new()
	m.variante = "base"
	m.posa = &"Idle_Quadruped"
	m.vita_massima = 85.0
	m.danno = 24.0
	m.vista = 10.0
	m.attenta = true
	# Viene dal controsoffitto: continua sul soffitto e sulle pareti.
	m.rampicante = true
	m.name = "Creatura_condotto"
	liv.torre.radici[29].add_child(m)
	m.collega(liv, liv.giocatore)
	mostri["condotto"] = m
	_nascondi_condotto()


func _nascondi_condotto() -> void:
	var m: CharacterBody3D = mostri.condotto
	m.hide()
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.global_position = Vector3(9.0, M.y(29) - 20.0, .2)


## Il controsoffitto cede nel corridoio davanti al 29D: la creatura cade, urla e insegue.
func _cade_dal_soffitto() -> void:
	if _condotto_uscito:
		return
	_condotto_uscito = true
	var m: CharacterBody3D = mostri.condotto
	var p := Vector3(8.6, M.y(29), .1)
	m.global_position = p + Vector3(0, 2.3, 0)
	m.rotation.y = deg_to_rad(-90)
	m.show()
	m.process_mode = Node.PROCESS_MODE_INHERIT
	m.stato = m.DORME
	liv.suoni.suona("calcinacci", p + Vector3(0, 2.6, 0), 4.0)
	liv.suoni.suona("porta_urto", p + Vector3(0, 2.6, 0), 2.0)
	liv.giocatore.scuoti(.5)
	liv.sottotitoli.interrompi()
	liv.sottotitoli.sequenza(TESTI.CONDOTTO)
	await attendi(.5)
	if m.e_viva():
		m.risveglia(true)


# --- Sala quadri e generatore --------------------------------------------------------------------

## Dentro la sala quadri (29H), finché non c'è corrente.
func _process(_dt: float) -> void:
	if _calo_fatto or stato != "spento" or not liv.attivo:
		return
	var p: Vector3 = liv.giocatore.global_position
	if absf(p.y - M.y(29)) < 1.5 and p.x > 4.0 and p.x < 12.0 and p.z > M.CORRIDOIO + .25:
		_calo()


## Si entra senza corrente: la linea cede, il neon del corridoio e la luce della stanza calano a scatti.
func _calo() -> void:
	_calo_fatto = true
	var neon: Light3D = liv.torre.punto("neon_corridoio_quadri")
	liv.suoni.suona("scintilla", neon.global_position if neon else liv.giocatore.global_position, 2.0)
	for k in [.5, 1.0, .25, .8, CALO_NEON]:
		_attenua(k)
		await attendi(randf_range(.07, .16))
	_attenua(CALO_NEON)


## Le luci della zona al `k` della loro forza (il neon del corridoio fino in fondo, la finestra meno).
## Il neon "vive" (effetti/atmosfera_torre.gd): lì l'energia si moltiplica per il metadato "attenua".
func _attenua(k: float) -> void:
	var neon: Light3D = liv.torre.punto("neon_corridoio_quadri")
	if neon:
		neon.set_meta("attenua", k)
	var finestra := lerpf(CALO_FINESTRA, 1.0, inverse_lerp(CALO_NEON, 1.0, clampf(k, CALO_NEON, 1.0)))
	for l: Light3D in liv.torre.punto("luci_quadri"):
		if not l.has_meta("energia_base"):
			l.set_meta("energia_base", l.light_energy)
		l.light_energy = float(l.get_meta("energia_base")) * finestra


## Il generatore acceso (o spento): neon della stanza, luci della zona, rombo e tremito.
func _luci_quadri(accese: bool) -> void:
	_neon_stanza(accese)
	_attenua(1.0 if accese or not _calo_fatto else CALO_NEON)
	_motore(accese)


func _neon_stanza(acceso: bool) -> void:
	var t: Node3D = liv.torre
	var neon: Light3D = t.punto("neon_quadri")
	if neon:
		neon.visible = acceso
	var plafoniera: Node3D = t.punto("plafoniera_quadri")
	if plafoniera == null:
		return
	for nodo in plafoniera.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		if not mi.has_meta("materiali"):
			var accesi := []
			var spenti := []
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i) as StandardMaterial3D
				var buio: StandardMaterial3D = null
				if m and m.emission_enabled:
					buio = m.duplicate() as StandardMaterial3D
					buio.emission_enabled = false
					buio.albedo_color = buio.albedo_color.darkened(.35)
				accesi.append(m)
				spenti.append(buio)
			mi.set_meta("materiali", [accesi, spenti])
		var coppia: Array = mi.get_meta("materiali")
		for i in (coppia[0] as Array).size():
			if coppia[1][i] != null:
				mi.set_surface_override_material(i, coppia[0][i] if acceso else coppia[1][i])


## Acceso: il rombo in loop e il tremito (sul primo figlio del modello: la radice la posa l'assestamento).
func _motore(acceso: bool) -> void:
	var gen: Node3D = liv.torre.punto("generatore")
	if gen == null or gen.get_child_count() == 0:
		return
	var corpo := gen.get_child(0) as Node3D
	if _tremito:
		_tremito.kill()
		_tremito = null
	if corpo and corpo.has_meta("posa"):
		corpo.position = corpo.get_meta("posa")
	# L'interruttore sul pannello del generatore: su da acceso.
	var leva := gen.find_child("portable_generator_toggle", true, false) as Node3D
	if leva:
		if not leva.has_meta("giu"):
			leva.set_meta("giu", leva.rotation.x)
		leva.rotation.x = float(leva.get_meta("giu")) - (.6 if acceso else 0.0)
	if not acceso:
		if _moto:
			_moto.stop()
		return
	if _moto == null:
		_moto = AudioStreamPlayer3D.new()
		var flusso := MOTO.duplicate() as AudioStreamWAV
		flusso.loop_mode = AudioStreamWAV.LOOP_FORWARD
		flusso.loop_begin = 0
		flusso.loop_end = int(flusso.get_length() * flusso.mix_rate)
		_moto.stream = flusso
		_moto.bus = "Effetti"
		_moto.unit_size = 3.0
		_moto.max_distance = 16.0
		_moto.volume_db = -4.0
		gen.add_child(_moto)
		_moto.position = Vector3(0, .4, 0)
	if not _moto.playing:
		_moto.play()
	if corpo == null:
		return
	# Trema sui piedini: pochi millimetri, veloce.
	if not corpo.has_meta("posa"):
		corpo.set_meta("posa", corpo.position)
	var base: Vector3 = corpo.get_meta("posa")
	_tremito = corpo.create_tween().set_loops()
	_tremito.tween_property(corpo, "position", base + Vector3(.002, .0016, -.0012), .035)
	_tremito.tween_property(corpo, "position", base + Vector3(-.0016, 0, .0016), .04)
	_tremito.tween_property(corpo, "position", base, .03)


## [E] sul generatore: due strappi alla corda, tossisce, parte. Le luci tornano a scatti.
func _leva() -> void:
	if stato != "spento":
		return
	stato = "corrente"
	var gen: Node3D = liv.torre.punto("generatore")
	var dove: Vector3 = gen.global_position + Vector3(0, .4, 0)
	liv.suoni.suona("generatore_avvio", dove, 2.0)
	liv.sottotitoli.sequenza(TESTI.CORRENTE)
	liv.giocatore.scuoti(.15)
	await attendi(1.6)
	liv.giocatore.scuoti(.2)
	await attendi(.5)
	_motore(true)
	await attendi(.25)
	# Le luci tornano a scatti mentre il motore prende giri.
	for k in [.6, .15, 1.0, .4, 1.0]:
		_neon_stanza(k > .5)
		_attenua(k)
		await attendi(.1)
	_luci_quadri(true)
	_spia(true)
	liv.sottotitoli.sequenza(TESTI.CORRENTE_TORNATA)
	liv.salva_checkpoint("corrente")
	liv._aggiorna_obiettivo()


func _spia(accesa: bool) -> void:
	var spia: MeshInstance3D = liv.torre.punto("spia_ascensore")
	(spia.material_override as StandardMaterial3D).emission_energy_multiplier = 2.5 if accesa else 0.0


# --- Ascensore -----------------------------------------------------------------------------------

func _chiama() -> void:
	if stato == "spento":
		liv.messaggio(TESTI.CHIAMA_SPENTO)
		return
	if stato != "corrente" or _occupato:
		return
	_occupato = true
	var giro := _giro
	liv.suoni.suona("ui_clic", liv.torre.punto("chiama_ascensore"))
	liv.sottotitoli.sequenza(TESTI.ASCENSORE_ARRIVA)
	asc.luci("accese")
	await asc.vai(M.y(29), 4.0)
	if giro != _giro:
		return
	liv.suoni.suona("ascensore_arrivo", Vector3(12.8, M.y(29) + 2.4, ASC.Z0))
	await attendi(.35)
	if giro != _giro:
		return
	asc.porte_al_piano(29, true)
	stato = "al_29"
	_occupato = false
	liv._aggiorna_obiettivo()


func _scendi() -> void:
	if stato != "al_29" or _occupato:
		return
	if not asc.dentro(liv.giocatore.global_position):
		return
	_occupato = true
	var giro := _giro
	stato = "in_discesa"
	liv._aggiorna_obiettivo()
	liv.suoni.suona("ui_clic", null)
	asc.porte_al_piano(29, false)
	# Tutta la discesa dura la metà di prima (Fabio, 26/11).
	await attendi(.8)
	if giro != _giro:
		return
	# Uscito mentre le porte si chiudevano: la cabina non parte senza di lui, le porte si riaprono.
	if not asc.dentro(liv.giocatore.global_position):
		asc.porte_al_piano(29, true)
		stato = "al_29"
		_occupato = false
		liv._aggiorna_obiettivo()
		return
	liv.sottotitoli.sequenza(TESTI.DISCESA)
	# Primo tratto: quattro piani, veloce.
	await asc.vai(M.y(29) - 4.0 * M.H, 4.8)
	if giro != _giro:
		return
	# La scossa: la cabina si ferma di colpo, buio, poi luce rossa.
	liv.suoni.suona("ascensore_scossa", null, 2.0)
	liv.giocatore.scuoti(.9)
	asc.luci("spente")
	liv.sottotitoli.sequenza(TESTI.SCOSSA)
	await attendi(.9)
	if giro != _giro:
		return
	asc.luci("emergenza")
	await attendi(.8)
	if giro != _giro:
		return
	asc.luci("sfarfalla")
	# Si riparte piano, con i cavi che cigolano, fin sotto il 22.
	await asc.vai(asc.fermo_22, 1.8)
	if giro != _giro:
		return
	liv.suoni.suona("ascensore_scossa", null, 4.0)
	liv.giocatore.scuoti(1.1)
	asc.luci("emergenza")
	stato = "bloccato"
	_occupato = false
	liv.sottotitoli.sequenza(TESTI.BLOCCO)
	liv._aggiorna_obiettivo()


func _botola() -> void:
	if stato != "bloccato":
		return
	stato = "sul_tetto"
	var g: CharacterBody3D = liv.giocatore
	liv.suoni.suona("porta_maniglia", null)
	await liv.hud_vita.nero(.5)
	g.rinasci(Vector3(14.0, asc.quota() + ASC.ALTO_CABINA + ASC.TETTO + .02, 3.0))
	g.guarda_verso(Vector3(12.8, M.y(22) + 1.2, ASC.Z0), .01)
	await attendi(.2)
	liv.hud_vita.dissolvi_da_nero(.7)
	liv.sottotitoli.sequenza(TESTI.SUL_TETTO)
	liv._aggiorna_obiettivo()


func _porte_22() -> void:
	if stato != "sul_tetto":
		return
	if not liv.stato.get("piede_di_porco", false):
		liv.messaggio(TESTI.PORTE_22_SENZA)
		return
	stato = "al_22"
	liv.suoni.suona("legno_strappo", Vector3(12.8, M.y(22) + 1.2, ASC.Z0), -2.0)
	liv.giocatore.scuoti(.2)
	await asc.scorri(asc.porte[22], .9, 1.4)
	liv.suoni.suona("porta_urto", Vector3(12.8, M.y(22) + 1.2, ASC.Z0))
	liv._aggiorna_obiettivo()
	arrivato_22.emit()


# --- Checkpoint ----------------------------------------------------------------------------------

func salva() -> Variant:
	return {"stato": stato, "graffi": _graffi_fatti, "condotto_uscito": _condotto_uscito,
			"condotto_morto": not mostri.condotto.e_viva()}


func ripristina(dati: Variant) -> void:
	var d: Dictionary = dati if dati is Dictionary else {}
	# Le chiamate e le discese rimaste a metà (morti in cabina) non ripartono alla prossima fermata.
	_giro += 1
	stato = d.get("stato", "spento")
	_graffi_fatti = d.get("graffi", false)
	_occupato = false
	_condotto_uscito = d.get("condotto_uscito", false)
	var m: CharacterBody3D = mostri.condotto
	if not m.e_viva() and not d.get("condotto_morto", false):
		m.free()
		_crea_condotto()
		m = mostri.condotto
	if _condotto_uscito and m.e_viva():
		# Uscita prima del checkpoint: ora gira per il corridoio del 29, attenta.
		var y := M.y(29)
		m.show()
		m.process_mode = Node.PROCESS_MODE_INHERIT
		m.global_position = Vector3(9.0, y, .1)
		m.vita = m.vita_massima
		m.stato = m.DORME
		m.vaga([Vector3(9.0, y, .1), Vector3(1.5, y, -.2), Vector3(-6.0, y, .2)], .3)
	elif not _condotto_uscito:
		_nascondi_condotto()
	# Gli stati intermedi tornano all'ultimo stabile.
	if stato in ["al_29", "in_discesa"]:
		stato = "corrente"
	elif stato in ["bloccato", "sul_tetto"]:
		stato = "bloccato"
	if stato == "spento":
		_calo_fatto = false
	_luci_quadri(stato != "spento")
	_spia(stato != "spento")
	for porta in asc.porte.values():
		porta.position.x = porta.get_meta("chiusa_x")
	asc.porta_cabina.position.x = asc.porta_cabina.get_meta("chiusa_x")
	if stato in ["spento", "corrente"]:
		asc.metti(_sotto_il_29())
		asc.luci("accese")
	else:
		asc.metti(asc.fermo_22)
		asc.luci("emergenza")
		if stato == "al_22":
			asc.porte[22].position.x = asc.porte[22].get_meta("chiusa_x") + (ASC.PORTA_X1 - ASC.PORTA_X0) * .9
