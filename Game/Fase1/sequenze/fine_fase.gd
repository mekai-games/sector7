extends "res://Game/Fase1/sequenze/sequenza.gd"
## Le shard: il giocatore apre la valigetta del corriere e il dispositivo comincia a ricaricarsi; parte la
## fuga finale (evasione.gd). Tornati nel Prima nel palazzo di fronte, niente nero: si esce.
##   1. il montacarichi della stanza d'arrivo si apre; dentro, le porte si chiudono e si scende al garage del
##      piano strada (la cabina esiste due volte, identica: a metà discesa si passa da una all'altra)
##   2. nel garage il camion NT-966 del convoglio carica le ultime casse per North Transfer: si sale nel
##      cassone, la serranda si chiude, si parte
##   3. durante il viaggio il deposito si carica in sottofondo e prende il posto della torre: si riparte
##      nello stesso cassone (Game/Nucleo/camion.gd), il motore non si ferma (è sulla radice dell'albero)
## Vita, kit e munizioni passano al deposito.

const UI := preload("res://Game/UI/interfaccia.gd")
const ZONA := preload("res://Game/Nucleo/zona.gd")
const CAMION := preload("res://Game/Nucleo/camion.gd")
const FINE_DEMO := preload("res://Game/UI/fine_demo_web.gd")
const COMUNE := -1
## Viaggio minimo prima di arrivare (anche se il deposito è già pronto).
const VIAGGIO := 16.0

signal conclusa

var finita := false
## Cresce a ogni ripartenza da prima delle shard: le battute rimaste a metà non fanno partire la fuga.
var _giro := 0
## Viaggio finito (il deposito sta per prendere il posto della torre). Le prove mettono `prosegui` a false
## per restare nella torre.
var chiusa := false
var prosegui := true
var uscita_aperta := false
var _in_cabina := false
var _nel_garage := false
var _sul_camion := false
## Il deposito che si costruisce in sottofondo durante il viaggio, finché non prende il posto della torre.
var _deposito: Node = null
## Vero dal momento del cambio: la torre se ne va perché arriva il deposito (motore e deposito restano).
var _passaggio := false


## La torre se ne va senza passare al deposito (menu, ripartenza da capo): via il motore del camion e il
## deposito mezzo costruito sulla radice, che aspetterebbe per sempre.
func _exit_tree() -> void:
	if _passaggio:
		return
	var albero := get_tree()
	if albero:
		CAMION.spegni_motore(albero)
	if is_instance_valid(_deposito):
		_deposito.queue_free()
	_deposito = null


func avvia() -> void:
	if finita:
		return
	finita = true
	_giro += 1
	var giro := _giro
	var g: CharacterBody3D = liv.giocatore
	liv.sottotitoli.obiettivo("")
	liv.sottotitoli.interrompi()
	liv.stato["shard"] = true
	g.arma.dispositivo_scarico()
	liv.hud.aggiungi_oggetto("shard", "Shard case S-6")
	await liv.sottotitoli.sequenza(TESTI.SHARD_PRESA)
	# Morti durante le battute: si riparte da prima delle shard, la fuga non parte.
	if giro != _giro or not finita:
		return
	liv.evasione.avvia()


## Ripartenza da un checkpoint di prima delle shard (si è morti mentre l'E-07 si ricaricava): le shard sono
## di nuovo nella teca e si devono poter riprendere. Prima restava `finita` e la fase non andava più avanti.
func annulla() -> void:
	finita = false
	_giro += 1


# --- 1. Il montacarichi ------------------------------------------------------------------------------

## Da evasione.gd, finito il salvataggio: le porte del montacarichi si aprono, la luce della cabina.
func apri_uscita() -> void:
	if uscita_aperta:
		return
	uscita_aperta = true
	var pv: Node3D = liv.palazzo
	var porta := pv.to_global(Vector3((pv.ASC.x + pv.ASC.y) * .5, pv.y + 1.2, pv.STANZA.end.y))
	liv.suoni.suona("ascensore_porte", porta, 0.0)
	_porte(pv.porte_alto, true)
	var cabina := pv.to_global(Vector3(pv.CABINA.get_center().x, pv.y + 1.1, pv.CABINA.get_center().y + .2))
	var zona: Area3D = ZONA.crea(cabina, Vector3(1.4, 2.0, 1.3))
	liv.add_child(zona)
	zona.entrato.connect(_scendi)
	liv.sottotitoli.obiettivo(TESTI.OBIETTIVO_MONTACARICHI)
	liv.attivo = true


func _porte(ante: Array, aperte: bool) -> void:
	for anta: Node3D in ante:
		var x: float = anta.get_meta("aperta" if aperte else "chiusa")
		create_tween().tween_property(anta, "position:x", x, .9).set_trans(Tween.TRANS_SINE)


func _scendi() -> void:
	if _in_cabina:
		return
	_in_cabina = true
	var g: CharacterBody3D = liv.giocatore
	var pv: Node3D = liv.palazzo
	liv.attivo = false
	g.solo_sguardo = true
	liv.sottotitoli.obiettivo("")
	_porte(pv.porte_alto, false)
	liv.suoni.suona("ascensore_porte", g.global_position + Vector3(0, 1.0, 0), 0.0)
	await attendi(1.3)
	liv.suoni.suona("ascensore_motore", null, -3.0)
	# I piani scorrono sull'indicatore; a metà si passa nella cabina in basso (identica, porte chiuse).
	var piani := 18
	for k in piani + 1:
		var testo := "G" if k == piani else str(piani - k)
		for ind: Label3D in pv.indicatori:
			ind.text = testo
		g.scuoti(.04)
		if k == piani / 2:
			g.global_position.y += pv.y_garage - pv.y
			liv.torre.aggiorna_visibili(g.global_position.y)
			# Dal fondo del vano si sente già il camion acceso.
			var motore: AudioStreamPlayer = CAMION.motore(get_tree())
			motore.volume_db = -26.0
		await attendi(.36)
	g.scuoti(.25)
	liv.suoni.suona("ui_clic", null, -6.0)
	await attendi(.5)
	_porte(pv.porte_basso, true)
	liv.suoni.suona("ascensore_porte", g.global_position + Vector3(0, 1.0, 0), 0.0)
	await attendi(.6)
	_nel_garage = true
	g.solo_sguardo = false
	liv.attivo = true
	var motore: AudioStreamPlayer = CAMION.motore(get_tree())
	create_tween().tween_property(motore, "volume_db", -16.0, 1.5)
	liv.sottotitoli.sequenza(TESTI.GARAGE)
	liv.sottotitoli.obiettivo(TESTI.OBIETTIVO_CAMION)
	var cam: Node3D = pv.camion
	var retro: Vector3 = cam.global_transform * Vector3(0, .9, CAMION.RETRO - .5)
	liv.usabile(retro, Vector3(2.0, 1.6, 1.0), COMUNE,
			func() -> String: return "" if _sul_camion else TESTI.CAMION_SALI, _sali)


# --- 2. Il camion ------------------------------------------------------------------------------------

func _sali() -> void:
	if _sul_camion or not _nel_garage:
		return
	_sul_camion = true
	var g: CharacterBody3D = liv.giocatore
	var cam: Node3D = liv.palazzo.camion
	liv.attivo = false
	g.solo_sguardo = true
	liv.sottotitoli.obiettivo("")
	# Su dalla sponda, dentro, e ci si gira verso la serranda.
	var bordo: Vector3 = cam.global_transform * Vector3(0, CAMION.PIANO + .1, CAMION.RETRO + .15)
	var dentro: Vector3 = cam.posto_globale()
	var tw := create_tween()
	tw.tween_property(g, "global_position", bordo, .55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(g, "global_position", dentro, .6).set_trans(Tween.TRANS_SINE)
	g.scuoti(.2)
	var verso: Vector3 = cam.global_basis * Vector3(0, 0, -1)
	await g.guarda_verso(g.global_position + verso * 4.0 + Vector3(0, 1.4, 0), 1.0)
	await tw.finished
	cam.chiudi_serranda()
	await attendi(1.8)
	var motore: AudioStreamPlayer = CAMION.motore(get_tree())
	create_tween().tween_property(motore, "volume_db", -7.0, 2.5)
	g.scuoti(.3)
	cam.avvia()
	liv.sottotitoli.sequenza(TESTI.CAMION_VIAGGIO)
	await _viaggio(cam)


# --- 3. Il viaggio e il deposito -----------------------------------------------------------------------

## Il deposito si carica (in un altro thread) e poi si costruisce a pezzi, spento e nascosto, mentre si
## viaggia (livello_base.graduale): prima di ogni pezzo pesante la lampadina del cassone muore, così il
## fermo dell'immagine cade nel buio, con il motore che continua. Finito, al buio, il cambio.
func _viaggio(cam: Node3D) -> void:
	var deposito: Node = null
	# Nel browser la demo finisce qui: niente deposito, la schermata che invita a scaricare il gioco.
	var demo_web := OS.has_feature("web") and prosegui
	if demo_web:
		prosegui = false
	if prosegui:
		ResourceLoader.load_threaded_request(UI.SCENA_FASE2)
	var t := 0.0
	while true:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		# In pausa il viaggio non va avanti (se no il cambio arrivava con il menu aperto).
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if not prosegui:
			if t >= VIAGGIO:
				break
			continue
		if deposito == null and t > 2.0:
			var st := ResourceLoader.load_threaded_get_status(UI.SCENA_FASE2)
			if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				var scena: PackedScene = ResourceLoader.load_threaded_get(UI.SCENA_FASE2) if st == ResourceLoader.THREAD_LOAD_LOADED else null
				if scena == null:
					scena = load(UI.SCENA_FASE2)
				deposito = scena.instantiate()
				_deposito = deposito
				deposito.graduale = true
				deposito.configura_ingresso(_stato_torre(cam))
				deposito.tappa.connect(cam.buio)
				get_tree().root.add_child(deposito)
		if deposito and t >= VIAGGIO and deposito.get("_costruito_fatto") == true:
			break
		if t > 150.0:
			break
	chiusa = true
	conclusa.emit()
	if demo_web:
		FINE_DEMO.mostra(get_tree())
	elif prosegui:
		_alla_fase2(cam, deposito)


## Lo stato della torre per il deposito: vita, kit, munizioni, e dove si è nel cassone (coordinate del
## camion, sguardo, fase del viaggio), nel Prima.
func _stato_torre(cam: Node3D) -> Dictionary:
	var g: CharacterBody3D = liv.giocatore
	var inv: Transform3D = cam.global_transform.affine_inverse()
	var d := {"dalla_torre": true, "epoca": UI.PRIMA, "salute": liv.vita.punti, "kit": liv.vita.kit,
			"colpi": g.arma.colpi, "riserva": g.arma.riserva,
			"camion": {"pos": inv * g.global_position, "yaw": wrapf(g.global_rotation.y - cam.global_rotation.y, -PI, PI),
					"pitch": g.occhio.rotation.x, "fase": cam.fase()}}
	d.merge(liv.stato_extra())
	return d


## Il cambio, al buio: il deposito (già costruito in sottofondo, o costruito ora se non c'è) prende il posto
## della torre, nello stesso cassone, nello stesso punto e con lo stesso sguardo. L'arrivo lo fa il deposito.
func _alla_fase2(cam: Node3D, deposito: Node = null) -> void:
	cam.buio(true)
	await get_tree().process_frame
	await get_tree().process_frame
	# Con il menu di pausa aperto si aspetta: il deposito partirebbe in pausa, senza menu.
	while is_inside_tree() and get_tree().paused:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	_passaggio = true
	var albero := get_tree()
	var vecchia := albero.current_scene
	if deposito == null:
		var scena: PackedScene = load(UI.SCENA_FASE2)
		deposito = scena.instantiate()
		deposito.configura_ingresso(_stato_torre(cam))
		albero.root.add_child(deposito)
	else:
		deposito.tappa.disconnect(cam.buio)
		deposito.ingresso.camion = _stato_torre(cam).camion
		deposito.attiva()
	albero.current_scene = deposito
	vecchia.queue_free()


## Vecchio passaggio (nero e deposito, senza camion): resta per chi lo chiama (prove, scorciatoie).
func chiudi() -> void:
	if chiusa:
		return
	chiusa = true
	liv.cambio_sbloccato = true
	liv.attivo = false
	liv.pausa.abilitata = false
	if liv.suoni:
		liv.suoni.attenua_ambiente(-14.0, 1.6)
	liv.hud_vita.nero(1.6)
	await get_tree().create_timer(1.7).timeout
	conclusa.emit()
	if prosegui:
		var g: CharacterBody3D = liv.giocatore
		var stato_torre := {"dalla_torre": true, "epoca": UI.DOPO, "salute": liv.vita.punti, "kit": liv.vita.kit,
				"colpi": g.arma.colpi, "riserva": g.arma.riserva}
		stato_torre.merge(liv.stato_extra())
		var deposito: Node = load(UI.SCENA_FASE2).instantiate()
		deposito.configura_ingresso(stato_torre)
		var albero := get_tree()
		var vecchia := albero.current_scene
		albero.root.add_child(deposito)
		albero.current_scene = deposito
		vecchia.queue_free()


## Per le prove e le scorciatoie: dritti nel cassone del camion (salta montacarichi e garage).
func sul_camion() -> void:
	var pv: Node3D = liv.palazzo
	uscita_aperta = true
	_in_cabina = true
	_nel_garage = true
	liv.giocatore.global_position = pv.camion.global_transform * Vector3(0, .1, CAMION.RETRO - 1.2)
	liv.torre.aggiorna_visibili(liv.giocatore.global_position.y)
	await get_tree().physics_frame
	await _sali()


func salva() -> Variant:
	return finita
