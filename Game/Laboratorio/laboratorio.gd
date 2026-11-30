extends "res://Game/Nucleo/livello_base.gd"
## Lab A-07, la Fase 5: l'ultima. Il bunker del Sector 7 dove Lucius avviò il Pendolo il 17 marzo
## alle 06:00. Stessa base dei livelli della Fase 1–3 (Game/Nucleo/livello_base.gd).
##
## Percorso (vedi LEGGIMI.md):
##   piazzale (Dopo) → paratia S7 da forzare → camera stagna e corridoio, due creature nel Dopo →
##   porta A-07: si apre solo nel Prima, con la corrente (sala impianti) e il pass dell'Annex →
##   laboratorio di preparazione → la camera del Pendolo, sigillata nel Prima, sfondata dalle radici
##   nel Dopo → la cella C-1 con Marta e Isabelle, il mobiletto con la foto (scena: niente più armi) →
##   il Pendolo da svegliare: spina rossa e blocco armonico nel Prima, radici e sincronia nel Dopo,
##   guardando con la lente il Pendolo del Prima che ancora gira → risveglio, scossa, scelta, gesto, nero.
## I marker Ingresso e Uscita sono il contratto spaziale: dall'esterno si chiama configura_ingresso()
## prima di add_child e si ascolta `completato` (stato con "finale": 0 la shard, 1 la mano).

signal completato(stato: Dictionary)

const BUNKER := preload("res://Game/Laboratorio/bunker_lab.gd")
const PENDOLO := preload("res://Game/Laboratorio/pendolo_lab.gd")
const FAMIGLIA := preload("res://Game/Laboratorio/famiglia_cella.gd")
const REGIA := preload("res://Game/Laboratorio/regia_finale.gd")
## Le scene finali per scelta: 0 la shard (Marta e Isabelle), 1 la mano (Lucius solo).
const FINALI := ["res://Game/Intro/Finale_Shard.tscn", "res://Game/Intro/Finale_Mano.tscn"]
const GESTO_FOTO := preload("res://Game/Laboratorio/gesto_foto.gd")
const ARREDO := preload("res://Game/Laboratorio/arredo_lab.gd")
const MECCANISMI := preload("res://Game/Laboratorio/meccanismi_lab.gd")
const ESTERNO := preload("res://Game/Laboratorio/esterno_lab.gd")
const KIT := preload("res://Game/Citta/kit_citta.gd")
const TESTI := preload("res://Game/Laboratorio/testi_lab.gd")
const FOTO := preload("res://Catalogo/Foto/polaroid_famiglia.glb")
const NEMICO := preload("res://Game/Deposito/creatura_deposito.gd")
const CIELO := preload("res://Game/Atmosfera/cielo.gd")
const INTERNI := preload("res://Game/Nucleo/resa/interni.gd")
const CAMERA_VIVA := preload("res://Game/Fase1/effetti/camera_viva.gd")
## Il Dopo vissuto e infestato come le altre fasi: luci, nebbie, infezione, corpi, sangue, segni (vissuto_lab.gd).
const VISSUTO := preload("res://Game/Laboratorio/vissuto_lab.gd")
## L'Annex e il laboratorio sono un solo mondo: un punto dell'Annex + DA_ANNEX è lo stesso punto qui. Il cancello del
## cortile dell'Annex (z −74) è il cancello della strada (z −18), la scala A3 (x −16,45) sta sull'asse x 0, il
## cortile (quota 8) è alla quota della strada (5). Si arriva dall'Annex senza stacchi (Game/Metro/annex.gd).
const DA_ANNEX := Vector3(16.45, -3.0, 56.0)
const GUSCIO_A3 := "res://Game/Metro/modelli/settori/ax_a3_stair_checkpoint_%s.glb"
## Costruendo di nascosto durante il viaggio in treno: quanti millisecondi di pezzi in ogni buio.
const BUIO_MS := 600
const COMANDI := "[WASD] move   [Shift] run   [Ctrl] crouch   [Q] lens   [Tab] shift   [E] interact   [G] throw   [V] strike   [R] reload   [F] light   [H] medkit   [J] notes   [Esc] pause"

const RIPRESE := {
	&"strada": Vector3(0, 5.05, -22.5),
	&"piazzale": Vector3(0, 5.05, -96.0),
	&"corridoio": Vector3(0, 5.05, -111.5),
	&"laboratorio": Vector3(0, 5.05, -127.0),
	&"camera": Vector3(0, 5.05, -141.5),
	&"foto": Vector3(3.6, 5.05, -144.2),
}
const LIMITI_NAVIGAZIONE := AABB(Vector3(-10, 3.0, -168), Vector3(20, 9.0, 152))
## Punti dei sensori della porta A-07 (nel Prima si apre da sola, con corrente e pass).
const LETTORE_A07 := Vector3(1.75, 6.25, -124.75)
const BANCO_RUN_SHEET := Vector3(1.2, 5.885, -126.9)
const NOTA_05 := Vector3(.8, 5.03, -133.4)
const TECNICO := Vector3(-3.3, 5.0, -146.0)

var ingresso := {}
var bunker: Node3D
var pendolo: Node3D
var famiglia: Node3D
var regia: Node3D
var foto: Node3D
## La scena della foto, giocata con le mani di gioco (gesto_foto.gd).
var gesto_foto: Node3D
## Cosa Lucius ha lasciato sul mobiletto (&"pistola", &"fucile", &"").
var arma_posata := &""
var nemici: Array[CharacterBody3D] = []
var vissuto: RefCounted
var _kit: RefCounted
var _arredo: Node3D
## Il laboratorio è costruito e il suo vissuto pure (l'Annex aspetta questo per lo scambio).
var pronto := false
## Ronde ferme (vedi `_sorveglia_ronde`): [ultima posizione, secondi fermo] per creatura.
var _guardia := {}
var _orologio_guardia := 0.0
## Per la pioggia e i gocciolatoi del bunker (allestimento.gd): vero sotto il tetto.
var nel_bunker := false
var lanciabili_per_epoca := true
var ripresa: StringName = &"strada"

var pass_a07 := false
var foto_vista := false
## La chiave d'operatore A-07 (nel cassetto del mobiletto, si prende alla fine della scena della foto).
var chiave := false
var meccanismi: Node3D
var disarmato := false
var fine := false
var _in_scena := false
var _obiettivo := ""
var _detto := {}


func _init() -> void:
	epoca_iniziale = DOPO
	cambio_sbloccato = true


## Stato in arrivo dall'Annex: epoca, salute, kit, colpi, riserva, fucile, "pass_a07". Prima di add_child.
func configura_ingresso(stato_ingresso: Dictionary) -> void:
	ingresso = stato_ingresso.duplicate()
	epoca_iniziale = clampi(int(ingresso.get("epoca", DOPO)), PRIMA, DOPO)
	pass_a07 = bool(ingresso.get("pass_a07", false))
	# Arriva dall'Annex senza nero: le bottiglie del riscaldamento si vedrebbero nel cortile.
	riscalda_lanciabili = not ingresso.get("dall_annex_continuo", false)


func _interfaccia() -> void:
	super()
	pausa.sottotitolo_personalizzato = "LAB A-07"
	var sotto := pausa.get_node_or_null("%Sottotitolo") as Label
	if sotto:
		sotto.text = "LAB A-07"
	if "ora_localizzata" in hud:
		hud.ora_localizzata = PackedStringArray(["05:58 / THE DAY OF THE TEST", "YEARS LATER"])


# --- Costruzione --------------------------------------------------------------------------------

func _costruisci() -> void:
	for pezzo: Callable in _pezzi_costruzione():
		pezzo.call()


## Costruito di nascosto durante il viaggio in treno verso l'Annex (`graduale`, Game/Metro/viaggio.gd): i pezzi si
## raggruppano in bui di BUIO_MS, e prima di ognuno il treno spegne le luci (`tappa`), così il fermo dell'immagine
## cade nel buio della galleria. Tra un buio e l'altro la luce torna per un po'.
func _costruisci_a_tappe() -> void:
	var pezzi := _pezzi_costruzione()
	var i := 0
	while i < pezzi.size():
		await prima_di_un_pezzo_pesante()
		var inizio := Time.get_ticks_msec()
		pezzi[i].call()
		i += 1
		while i < pezzi.size() and Time.get_ticks_msec() - inizio < BUIO_MS:
			pezzi[i].call()
			i += 1
		await dopo_un_pezzo()
		if graduale and not costruzione_immediata and i < pezzi.size():
			await get_tree().create_timer(.8, false).timeout
	# In attesa nel mondo dell'Annex: la strada oltre il cancello si deve poter calpestare e i raggi del vissuto la
	# devono trovare, anche con il livello ancora spento.
	tieni_la_fisica()


## Lo stesso ordine di prima, in pezzi: esterno, bunker, arredo stanza per stanza, Pendolo e meccanismi, il resto.
func _pezzi_costruzione() -> Array[Callable]:
	_kit = KIT.new(self)
	bunker = BUNKER.new()
	bunker.name = "Bunker"
	_arredo = ARREDO.new()
	var pezzi: Array[Callable] = [func() -> void:
		_foglie()
		_ambiente()]
	pezzi.append_array(ESTERNO.pezzi(self, _kit))
	pezzi.append(func() -> void:
		_kit.chiudi_lotti()
		add_child(bunker))
	pezzi.append_array(bunker.pezzi(self))
	pezzi.append(add_child.bind(_arredo))
	pezzi.append_array(_arredo.pezzi(self))
	pezzi.append(func() -> void:
		pendolo = PENDOLO.new()
		add_child(pendolo)
		pendolo.costruisci(self, BUNKER.PENDOLO_POS)
		famiglia = FAMIGLIA.new()
		add_child(famiglia)
		famiglia.costruisci(self)
		regia = REGIA.new()
		add_child(regia)
		regia.prepara(self))
	pezzi.append(func() -> void:
		meccanismi = MECCANISMI.new()
		add_child(meccanismi)
		meccanismi.costruisci(self, pendolo)
		meccanismi.stato_cambiato.connect(func() -> void:
			_salva_stato_pendolo()
			_aggiorna_ui())
		_foto()
		_documenti()
		_usabili()
		_risorse()
		_ronzio())
	# Arrivando dall'Annex la scala A3 e il cortile sono quelli veri, che passano qui con lo scambio.
	if not ingresso.get("dall_annex_continuo", false):
		pezzi.append(_copia_annex)
	return pezzi


## I corpi fisici restano nel mondo anche col livello spento (di base spegnere un nodo li toglie dalla fisica).
func tieni_la_fisica() -> void:
	for c in find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE


## Da Continue o partendo dal bunker l'Annex non c'è: la scala A3 col posto di blocco e il cortile sono i suoi
## gusci, allo stesso posto (DA_ANNEX), con il camion, il faro e i paletti del cortile, e in fondo alla scala un crollo.
func _copia_annex() -> void:
	var posa := Transform3D(Basis(), DA_ANNEX)
	for ep in [PRIMA, DOPO]:
		var nome := "after" if ep == DOPO else "before"
		var guscio: Node3D = (load(GUSCIO_A3 % nome) as PackedScene).instantiate()
		guscio.name = "CopiaA3_" + nome
		guscio.transform = posa
		guscio.set_meta("senza_collisione_automatica", true)
		add_child(guscio)
		_strato(guscio, ep)
		if ep == DOPO:
			apri_cancello_annex(guscio)
		var camion: Node3D = (load("res://Game/Metro/modelli/to_truck_%s.glb" % nome) as PackedScene).instantiate()
		add_child(camion)
		camion.transform = posa * Transform3D(Basis(Vector3.UP, PI), Vector3(-12.6, 8.0, -70.8))
		_strato(camion, ep)
	settore7("yard_floodlight", Vector3(-20.6, 8.0, -72.6) + DA_ANNEX, 30.0, COMUNE)
	for x in [-19.0, -13.8]:
		settore7("security_bollard", Vector3(x, 8.0, -66.6) + DA_ANNEX, 0.0, COMUNE)
	# Le strisce di luce della scala nel Prima e la luce del giorno in cima.
	for p: Vector3 in [Vector3(-16.4, 3.6, -39.9), Vector3(-16.4, 5.3, -43.0), Vector3(-16.4, 6.7, -47.0),
			Vector3(-16.4, 8.2, -51.4), Vector3(-16.4, 9.9, -54.3), Vector3(-16.2, 11.1, -62.7)]:
		var luce := OmniLight3D.new()
		luce.position = p + DA_ANNEX
		luce.light_color = Color("#eef3ea")
		luce.light_energy = 1.1
		luce.omni_range = 5.0
		add_child(luce)
		_strato(luce, PRIMA)
	chiudi_fondo_scala()


## In fondo alla scala A3 c'era l'atrio dell'Annex, che qui non c'è: un crollo chiude il passaggio.
func chiudi_fondo_scala() -> void:
	var fondo := Vector3(-16.4, 0.0, -38.25) + DA_ANNEX
	var muro := StaticBody3D.new()
	muro.name = "CrolloFondoScala"
	var forma := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	scatola.size = Vector3(5.2, 3.6, .7)
	forma.shape = scatola
	muro.add_child(forma)
	var mesh := MeshInstance3D.new()
	var cubo := BoxMesh.new()
	cubo.size = scatola.size
	mesh.mesh = cubo
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#2c2b27")
	m.roughness = 1.0
	mesh.material_override = m
	muro.add_child(mesh)
	add_child(muro)
	muro.position = fondo + Vector3(0, 1.8, 0)
	_strato(muro, COMUNE)
	settore7("broken_concrete_cluster", fondo + Vector3(0, 0, -.9), 20.0, COMUNE)
	settore7("broken_concrete_cluster", fondo + Vector3(1.3, 0, -1.2), -50.0, COMUNE)


## Nel Dopo il cancello a sbarre del cortile dell'Annex è sfondato: via la grata (le ante sono a terra, esterno_lab) e
## via dalla collisione "Clip" del guscio i triangoli del vano (−18,7..−14,2 lungo x, a z −74 nelle coordinate
## dell'Annex). La collisione si rifà nuova: la forma importata è condivisa con l'altro guscio.
static func apri_cancello_annex(guscio: Node3D) -> void:
	var grata := guscio.find_child("YardGate", true, false) as Node3D
	if grata:
		grata.hide()
	var clip := guscio.find_child("Clip", true, false)
	if clip == null:
		return
	for nodo in clip.find_children("*", "CollisionShape3D", true, false):
		var cs := nodo as CollisionShape3D
		var forma := cs.shape as ConcavePolygonShape3D
		if forma == null:
			continue
		# Dalla forma al guscio (coordinate dell'Annex), anche fuori dall'albero.
		var t := Transform3D()
		var q: Node = cs
		while q != guscio and q is Node3D:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		var facce := forma.get_faces()
		var tenute := PackedVector3Array()
		for i in range(0, facce.size(), 3):
			var centro := t * ((facce[i] + facce[i + 1] + facce[i + 2]) / 3.0)
			if centro.x > -18.7 and centro.x < -14.2 and centro.z < -73.3 and centro.z > -74.6 and centro.y < 11.2:
				continue
			tenute.append(facce[i])
			tenute.append(facce[i + 1])
			tenute.append(facce[i + 2])
		var nuova := ConcavePolygonShape3D.new()
		nuova.backface_collision = forma.backface_collision
		nuova.set_faces(tenute)
		cs.shape = nuova


## Costruito di nascosto per l'Annex (Game/Metro/metro.gd, annex.gd): la costruzione, poi il vissuto, poi pronto.
var _preparato := false
func prepara_per_annex() -> void:
	if not _costruito_fatto:
		await costruito
	# Collisioni degli oggetti e navigazione delle creature non dipendono dal giocatore: si fanno qui, in un buio
	# del viaggio, così allo scambio resta poco da fare. Le collisioni guardano solo ciò che si vede: per un attimo
	# il laboratorio è visibile (è lontano, sotto il mondo, o oltre il cancello a schermo buio).
	await prima_di_un_pezzo_pesante()
	var era_visibile := visible
	visible = true
	_collisioni_mancanti()
	_cuoci_navigazione()
	# I passi sulle lastre di legno (suoni.gd) leggono i vertici dalla scheda video: qui, nel buio del treno, non
	# allo scambio (con la finestra era un quarto di secondo di fermo in cima alla scala).
	var lastre: Node = SUONI.new()
	lastre.prepara_lastre(self)
	lastre.free()
	visible = era_visibile
	_preparato = true
	await dopo_un_pezzo()
	await get_tree().physics_frame
	await get_tree().physics_frame
	await costruisci_vissuto()
	pronto = true


## In attesa nel mondo dell'Annex, oltre il cancello del cortile: si vede ma resta spento. Il suo sole no: c'è quello
## dell'Annex, che illumina solo ciò che sta sullo strato «all'aperto» (stazione_metro.L_APERTO): lo si aggiunge.
const L_APERTO_ANNEX := 8
var _aperto_fatto := false
func anteprima(si: bool) -> void:
	visible = si
	if sole:
		sole.visible = false
	if si and not _aperto_fatto:
		_aperto_fatto = true
		for v in find_children("*", "VisualInstance3D", true, false):
			(v as VisualInstance3D).layers |= L_APERTO_ANNEX


## Lo scambio con l'Annex, in cima alla scala A3 (annex.gd, `_al_laboratorio`), senza nero: il mondo si sposta di
## DA_ANNEX (il laboratorio torna nell'origine, con la scala e il cortile che l'Annex gli ha passato), il
## laboratorio si accende e il giocatore riprende dov'era, con lo stesso sguardo e lo stesso passo.
func prendi_il_posto(stato: Dictionary, dove: Vector3, yaw: float, pitch: float, velocita: Vector3, torcia: bool) -> void:
	var t0 := Time.get_ticks_msec()
	position = Vector3.ZERO
	remove_from_group("laboratorio_in_attesa")
	name = "Laboratorio"
	for c: Dictionary in tappa.get_connections():
		tappa.disconnect(c.callable)
	configura_ingresso(stato)
	epoca = epoca_iniziale
	visible = true
	attiva()
	if sole:
		sole.visible = true
	giocatore.global_position = dove + DA_ANNEX
	_arma_gia_in_mano(velocita)
	giocatore.rotation.y = yaw
	giocatore.occhio.rotation.x = pitch
	giocatore.velocity = velocita
	if giocatore.torcia and giocatore.torcia_disponibile:
		giocatore.torcia.visible = torcia
	# In fondo alla scala c'era l'atrio dell'Annex, che se n'è andato con lui.
	chiudi_fondo_scala()
	salva_checkpoint("inizio")
	print("SCAMBIO annex -> laboratorio: %d ms" % (Time.get_ticks_msec() - t0))


## Il vissuto (luci, nebbie, infezione, corpi) a pezzi: durante il viaggio in treno con i bui, dopo subito.
func costruisci_vissuto() -> void:
	if vissuto:
		return
	vissuto = VISSUTO.new(self)
	for pezzo: Callable in vissuto.pezzi():
		await prima_di_un_pezzo_pesante()
		pezzo.call()
		await dopo_un_pezzo()


## Interni di cemento: luce ambiente bassa, nebbia, contrasto (come il deposito). Prima: le 05:58 del
## giorno del test, neon accesi. Dopo: anni dopo, buio, la luce verde dai crolli.
func _ambiente() -> void:
	for e in [PRIMA, DOPO]:
		var env := CIELO.ambiente(e)
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		env.ambient_light_sky_contribution = .2
		if e == PRIMA:
			env.ambient_light_energy = .32
			env.ambient_light_color = Color("#c4c8c0")
			env.fog_density = .004
			env.fog_light_color = Color("#8a8f88")
			env.tonemap_exposure = 1.1
			env.adjustment_saturation = .9
			env.adjustment_contrast = 1.06
		else:
			env.ambient_light_energy = .14
			env.ambient_light_color = Color("#93a59b")
			env.fog_density = .011
			env.fog_light_color = Color("#56665e")
			env.tonemap_exposure = 1.25
			env.adjustment_saturation = .78
			env.adjustment_contrast = 1.1
		ambienti.append(env)
	sole = DirectionalLight3D.new()
	sole.name = "Sole"
	sole.shadow_enabled = true
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sole.directional_shadow_max_distance = 40.0
	sole.shadow_bias = .04
	sole.shadow_normal_bias = 1.2
	add_child(sole)
	CIELO.imposta_sole(sole, epoca_iniziale)


## La polaroid di Marta e Isabelle sul mobiletto, nel Dopo (la lasciò lì il tentativo 05), con sotto la
## chiave d'operatore. Lucius ci arriva da ovest (verso +X); la cella è avanti a sinistra.
const PIANO_MOBILETTO := Vector3(5.0, 5.823, -144.2)
const CELLA_VISTA := Vector3(6.4, 6.2, -147.6)
func _foto() -> void:
	gesto_foto = GESTO_FOTO.new()
	add_child(gesto_foto)
	gesto_foto.prepara(self, regia, PIANO_MOBILETTO, Vector3.RIGHT)
	gesto_foto.cella = CELLA_VISTA
	foto = gesto_foto.foto


func _documenti() -> void:
	# Prima: il foglio del test sul banco del laboratorio.
	nota(BANCO_RUN_SHEET, PRIMA, "inspection_clipboard", "Run sheet · full test 03/17", TESTI.RUN_SHEET, -90.0)
	# Dopo: il biglietto del tentativo 05, a terra accanto al banco di calibrazione.
	nota(NOTA_05, DOPO, "night_shift_log", "Scribbled note · attempt 05", TESTI.NOTA_TENTATIVO, 30.0)
	# Dopo: il tecnico, contro il muro ovest della camera, con il suo registro.
	nota(TECNICO + Vector3(.5, 0, .3), DOPO, "night_shift_log", "Chamber log · 03/17 06:00", TESTI.REGISTRO_TECNICO, 70.0)
	# Il tecnico stesso è un corpo vero seduto contro il muro (vissuto_lab.gd), non più la barella di ripiego.
	# Prima: la cartella della cella C-1, appesa accanto alle sbarre.
	usabile(Vector3(6.25, 6.5, -144.75), Vector3(.5, .6, .5), PRIMA, func(): return "[E] C-1 holding sheet",
			func(): mostra_nota("C-1 holding sheet", TESTI.CARTELLA_C1))
	# Le tacche dei tentativi, graffiate sul muro della camera (Dopo): cinque, l'ultima a metà.
	var tacche := Label3D.new()
	tacche.text = "I I I I /"
	tacche.font_size = 64
	tacche.pixel_size = .004
	tacche.modulate = Color("#c9c2b0")
	tacche.outline_size = 0
	tacche.position = Vector3(-9.33, 6.6, -161.0)
	tacche.rotation_degrees.y = 90
	add_child(tacche)
	_strato(tacche, DOPO)


## Il corpo del tecnico T.O. seduto contro il muro (Dopo).
func _tecnico() -> void:
	var cadaveri := load("res://Game/Fase1/effetti/cadaveri.gd")
	if cadaveri == null or not cadaveri.has_method("seduto"):
		settore7("rescue_stretcher", TECNICO, 90.0, DOPO)
		return
	var c: Node3D = cadaveri.seduto(self, TECNICO, 90.0)
	if c:
		_strato(c, DOPO)


func _usabili() -> void:
	# La porta A-07, nel Prima: il lettore del pass.
	usabile(LETTORE_A07, Vector3(.5, .6, .5), PRIMA, func():
		return "[E] A-07 pass reader", _lettore)
	# La scorta del pass, nel cassetto della sala controllo (Prima): solo se non lo si porta dall'Annex.
	usabile(Vector3(-5.2, 5.9, -121.55), Vector3(.7, .5, .7), PRIMA, func():
		return "" if pass_a07 else "[E] Take the spare A-07 pass", func():
			pass_a07 = true
			suoni.suona("raccogli")
			hud.aggiungi_oggetto("pass_a07", "A-07 pass")
			messaggio("Spare pass, A-07. Laminated, never used.")
			_porta_a07())
	# Il mobiletto: la foto (Dopo).
	usabile(BUNKER.MOBILETTO + Vector3(0, 1.0, 0), Vector3(.7, .5, .8), DOPO, func():
		return "" if foto_vista or _in_scena else "[E] The photo", _scena_foto)
	# Il Pendolo: la consolle del Dopo (spina, radici, generatore e carroponte sono in meccanismi_lab.gd).
	# Nella camera si è solo nel Dopo: il campo del Pendolo spegne il dispositivo.
	var p: Vector3 = BUNKER.PENDOLO_POS
	usabile(p + Vector3(0, 1.3, 2.3), Vector3(.9, .6, .6), DOPO, func():
		if pendolo.sveglio:
			return ""
		if pendolo.pronto_per_battere():
			return "[E] Match the BEFORE run"
		if chiave and pendolo.alimentato and not pendolo.avviato:
			return "[E] Turn the operator key"
		if pendolo.avviato and pendolo.spina_tolta and pendolo.radici_strappate and meccanismi.trave_tolta and not pendolo.sbloccato:
			return "[E] Release the harmonic lock"
		return "[E] The console", _consolle)


func _risorse() -> void:
	_scorta(Vector3(-4.2, 5.88, -122.75), DOPO, 12, 0)
	_scorta(Vector3(3.2, FLOOR_Y, -115.4), DOPO, 0, 1)
	_scorta(Vector3(-3.9, FLOOR_Y, -116.6), DOPO, 8, 0)
	_scorta(Vector3(-1.0, FLOOR_Y, -129.0), DOPO, 0, 1)
	lanciabili.semina("bottiglia", Vector3(-1.0, FLOOR_Y, -112.0), 1.2, null, DOPO)
	lanciabili.semina("mattone", Vector3(1.2, FLOOR_Y, -121.0), 1.2, null, DOPO)
	lanciabili.semina("bottiglia", Vector3(3.0, FLOOR_Y, -102.0), 1.2, null, DOPO)


const FLOOR_Y := 5.0


## Una scatola di munizioni o una cassetta medica da raccogliere.
func _scorta(p: Vector3, ep: int, munizioni: int, kit: int) -> void:
	var oggetto := settore7("aid_tin" if kit > 0 else "field_case", p, p.x * 37.0, ep, .8)
	var presa := [false]
	var area := [null]
	area[0] = usabile(p + Vector3.UP * .2, Vector3(.6, .5, .6), ep, func():
		return "" if presa[0] else ("[E] Take the medkit" if kit > 0 else "[E] Take the ammo"), func():
			presa[0] = true
			(area[0] as Area3D).collision_layer = 0
			oggetto.hide()
			suoni.suona("raccogli")
			if munizioni > 0:
				giocatore.arma.aggiungi_riserva(munizioni)
			if kit > 0:
				vita.aggiungi_kit(kit))


## Il ronzio del Pendolo del Prima, quando gira.
var _ronzio_prima: AudioStreamPlayer3D
func _ronzio() -> void:
	_ronzio_prima = AudioStreamPlayer3D.new()
	var s: AudioStreamWAV = load("res://Game/Audio/Laboratorio/pendolo_ronzio.wav")
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = s.data.size() / 2
	_ronzio_prima.stream = s
	_ronzio_prima.position = BUNKER.PENDOLO_POS + Vector3.UP * 2.0
	_ronzio_prima.max_distance = 22.0
	_ronzio_prima.volume_db = -8.0
	add_child(_ronzio_prima)


func _prepara_giocatore(g: CharacterBody3D) -> void:
	g.position = ($Ingresso as Marker3D).position
	g.rotation.y = 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--partenza=") and RIPRESE.has(StringName(a.trim_prefix("--partenza="))):
			g.position = RIPRESE[StringName(a.trim_prefix("--partenza="))]
	g.pistola_iniziale = true
	g.torcia_disponibile = true


## Gli oggetti messi in scena (Sector 7, Poly Haven, kit) nascono senza collisione: chi sta a terra e
## ha un ingombro da persona riceve una scatola sulla sua sagoma, nell'epoca in cui c'è. Restano
## attraversabili la vegetazione, ciò che è piatto, piccolo o appeso, e ciò che si raccoglie.
const SENZA_COLLISIONE := ["Vegetation", "Moss", "Vine", "Ivy", "Fern", "Grass", "Leaves", "Puddle", "Decal",
		"Water", "drain", "ballatoio", "canalina", "tubazioni", "bacheca", "FaroEmergenza", "Bedroll", "bedroll", "clock", "beacon", "Lamp", "lamp", "Street_Broken", "Street_Road",
		"cable", "Cable", "paper", "note", "log", "clipboard", "Polaroid", "polaroid", "Chiave"]
func _collisioni_mancanti() -> void:
	# Le macchine (generatore, carroponte...) hanno le loro aree d'uso: una scatola le coprirebbe.
	var saltare: Array[Node] = [giocatore, regia, famiglia, pendolo, gesto_foto, meccanismi]
	for n in nemici:
		saltare.append(n)
	var fatte := 0
	var pila: Array[Node] = [self]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n in saltare or n is CollisionObject3D or n is Viewport:
			continue
		if n != self and n is Node3D and not n.scene_file_path.is_empty():
			if _aggiungi_collisione(n as Node3D):
				fatte += 1
			continue
		for c in n.get_children():
			pila.append(c)
	print("Laboratorio: collisioni aggiunte a ", fatte, " oggetti")


func _aggiungi_collisione(item: Node3D) -> bool:
	if item.has_meta("prendibile") or item.has_meta("senza_collisione_automatica") or not item.is_visible_in_tree():
		return false
	var nome := String(item.name) + " " + item.scene_file_path.get_file()
	for parola: String in SENZA_COLLISIONE:
		if parola in nome:
			return false
	for c in item.find_children("*", "CollisionObject3D", true, false):
		if not c is Area3D:
			return false
	var mesh: MeshInstance3D = null
	for m in item.find_children("*", "MeshInstance3D", true, false):
		mesh = m
		break
	if mesh == null:
		return false
	var box := aabb_locale(item)
	var mondo := item.global_transform * box
	if mondo.size.y < .5 or maxf(mondo.size.x, mondo.size.z) < .45 or mondo.size.length() > 16.0:
		return false
	# Appeso (a parete o a soffitto): il fondo è sopra il ginocchio rispetto al pavimento più vicino.
	if mondo.position.y - _pavimento_sotto(mondo.get_center()) > .6:
		return false
	var corpo := StaticBody3D.new()
	corpo.name = "CollisioneAggiunta"
	var forma := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	scatola.size = box.size
	forma.shape = scatola
	forma.position = box.get_center()
	corpo.add_child(forma)
	corpo.collision_layer = mesh.layers
	corpo.collision_mask = 0
	item.add_child(corpo)
	return true


## La quota del pavimento sotto un punto (il livello è quasi tutto a 5 m; la strada esterna anche).
func _pavimento_sotto(_p: Vector3) -> float:
	# Nel mondo: il laboratorio può essere ancora fuori dall'origine (costruito nel viaggio, posato oltre l'Annex).
	return global_position.y + 5.0


## La garitta del posto di blocco (Game/Laboratorio/modelli/garitta): vuota dentro, ci si entra. Le
## collisioni sono le sole pareti (con il vano della porta) e l'anta, che si apre e si chiude con [E].
## Nel Dopo la porta pende socchiusa da un cardine.
const GARITTA := "res://Game/Laboratorio/modelli/garitta_%s.glb"
func garitta(p: Vector3, yaw: float, ep: int) -> Node3D:
	var n: Node3D = load(GARITTA % ("before" if ep == PRIMA else "after")).instantiate()
	n.name = "Garitta"
	add_child(n)
	n.position = p
	n.rotation_degrees.y = yaw
	n.set_meta("senza_collisione_automatica", true)
	var vetri := n.find_child("Vetri", true, false) as MeshInstance3D
	if vetri:
		var vetro := StandardMaterial3D.new()
		vetro.albedo_color = Color(.6, .72, .7, .2) if ep == PRIMA else Color(.35, .38, .33, .4)
		vetro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		vetro.roughness = .1
		vetro.cull_mode = BaseMaterial3D.CULL_DISABLED
		vetri.material_override = vetro
	var corpo := StaticBody3D.new()
	n.add_child(corpo)
	# Pareti: fondo, fianchi, fronte con il vano della porta (x da 0,286 a 1,09).
	for voce in [[Vector3(0, 1.2, -.895), Vector3(2.44, 2.4, .06)], [Vector3(-1.192, 1.2, .01), Vector3(.06, 2.4, 1.87)],
			[Vector3(1.192, 1.2, .01), Vector3(.06, 2.4, 1.87)], [Vector3(-.47, 1.2, .915), Vector3(1.5, 2.4, .06)],
			[Vector3(1.15, 1.2, .915), Vector3(.14, 2.4, .06)], [Vector3(.69, 2.3, .915), Vector3(.82, .3, .06)]]:
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = voce[1]
		f.shape = b
		f.position = voce[0]
		corpo.add_child(f)
	var porta := n.find_child("Porta", true, false) as Node3D
	if porta:
		var anta := StaticBody3D.new()
		porta.add_child(anta)
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(.8, 2.0, .06)
		f.shape = b
		f.position = Vector3(.4, 1.0, 0)
		anta.add_child(f)
		if ep == DOPO:
			porta.rotation_degrees = Vector3(0, -38, 7)
		var aperta := [ep == DOPO]
		usabile(porta.global_transform * Vector3(.4, 1.0, .15), Vector3(.9, 1.4, .6), ep, func():
			return "[E] Close the door" if aperta[0] else "[E] Open the door", func():
				aperta[0] = not aperta[0]
				suoni.suona("porta_apri" if aperta[0] else "porta_chiudi", porta.global_position)
				var t := create_tween()
				t.tween_property(porta, "rotation_degrees:y", -100.0 if aperta[0] else 0.0, .6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT))
	_strato(n, ep)
	return n


func _dopo_costruzione() -> void:
	var arma: Node = giocatore.arma
	arma.colpi = clampi(int(ingresso.get("colpi", 8)), 0, 8)
	arma.riserva = maxi(0, int(ingresso.get("riserva", 16)))
	arma.munizioni_cambiate.emit(arma.colpi, arma.riserva)
	arma.colpo_esploso.connect(_sparo)
	vita.punti = clampf(float(ingresso.get("salute", vita.MASSIMO)), 1.0, vita.MASSIMO)
	vita.kit = maxi(0, int(ingresso.get("kit", 1)))
	hud_vita.imposta_vita(vita.punti / vita.MASSIMO, vita.kit)
	applica_ingresso_extra(ingresso)
	if pass_a07:
		hud.aggiungi_oggetto("pass_a07", "A-07 pass")
	# La corrente dell'A-07 è isolata per il conto alla rovescia del test (si rimette in sala impianti).
	bunker.powered = false
	bunker.applica_corrente()
	_porta_a07()
	_popola()
	# Arrivando dall'Annex collisioni e navigazione sono già fatte (nel viaggio in treno, prepara_per_annex).
	if not _preparato:
		_collisioni_mancanti()
		_cuoci_navigazione()
	INTERNI.occhio_adattivo(giocatore.occhio)
	INTERNI.contrasto(ambienti)
	INTERNI.qualita_interna(ambienti)
	var camera_viva: Node = CAMERA_VIVA.new()
	camera_viva.livello = self
	camera_viva.name = "CameraViva"
	add_child(camera_viva)
	imposta_epoca(epoca)
	hud.mostra_aiuto("[Click] capture mouse   [J] notes")
	_aggiorna_ui()
	_vivi.call_deferred()
	if ingresso.get("dall_annex", false) and not ingresso.get("dall_annex_continuo", false):
		hud_vita.nero_subito()
		hud_vita.dissolvi_da_nero(1.8)
	if not caricando:
		sottotitoli.sequenza(TESTI.ARRIVO)


## Il vissuto si appoggia alle superfici con dei raggi: dopo un paio di passi di fisica, quando gusci, arredi e
## corpi sono già nello spazio fisico.
func _vivi() -> void:
	# Arrivando dall'Annex il vissuto è già fatto (costruito nel viaggio in treno).
	if vissuto:
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree() or vissuto:
		return
	vissuto = VISSUTO.new(self)
	vissuto.costruisci()


## Le foglie col vento (come la città): il kit le usa per le piante.
func _foglie() -> void:
	for variante in ["Leaf", "Leaf_Overgrown", "LeafBroad", "LeafBroad_Overgrown"]:
		var foglia := ShaderMaterial.new()
		foglia.shader = preload("res://Overgrown/runtime/leaf_wind.gdshader")
		for canale in ["BaseColor", "Normal", "Roughness", "AO"]:
			var nome: String = "albedo" if canale == "BaseColor" else canale.to_lower()
			foglia.set_shader_parameter("leaf_" + nome, load("res://Overgrown/runtime/%s_%s.png" % [variante, canale]))
		foglie[variante] = foglia


## Le creature, come nelle altre fasi (Game/Deposito/creatura_deposito.gd sopra l'IA della Fase 1): ronde nella
## loro zona, una che si nutre, un nido con chi lo custodisce. L'ordine conta: è l'indice del salvataggio.
func _popola() -> void:
	# Sulla strada di servizio, prima della frana: gira tra i due muri.
	_crea([Vector3(-2.0, 5.05, -30.0), Vector3(2.5, 5.05, -52.0), Vector3(-1.0, 5.05, -44.0)], 3.0,
			Rect2(-6.0, -58.0, 12.0, 32.0))
	# Corridoio: va e viene tra la camera stagna e la porta A-07.
	_crea([Vector3(0, 5.05, -112.0), Vector3(-.6, 5.05, -123.2), Vector3(.8, 5.05, -117.5)], 2.8,
			Rect2(-6.0, -125.0, 12.0, 17.0))
	# Sala impianti: si nutre, chinata sul soldato, finché non le si arriva addosso.
	var q := _crea([Vector3(4.3, 5.05, -120.6), Vector3(3.6, 5.05, -116.0)], 2.4, Rect2(1.6, -125.0, 4.5, 11.5))
	q.rendi_quieta()
	# Sala controllo: il nido nell'angolo sud-ovest. Una ferita dorme accanto alle uova, due Nidiata ci girano
	# attorno a quattro zampe: si svegliano col rumore o a pochi passi (la stanza è al buio: la torcia le sveglia).
	var guardia := _crea([Vector3(-4.2, 5.05, -122.6)], 2.4, Rect2(-6.0, -125.0, 4.4, 11.5), "ferita")
	guardia.rendi_quieta()
	for punti: Array in [[Vector3(-5.2, 5.05, -121.6), Vector3(-3.0, 5.05, -123.8), Vector3(-4.6, 5.05, -119.8)],
			[Vector3(-2.8, 5.05, -121.0), Vector3(-5.4, 5.05, -120.2)]]:
		var piccola := _crea(punti, 2.4, Rect2(-6.0, -125.0, 4.4, 11.5), "nidiata")
		piccola.rendi_nidiata()


func _crea(punti: Array, ritmo: float, confini := Rect2(), variante := "base") -> CharacterBody3D:
	var c: CharacterBody3D = NEMICO.new()
	c.prepara_deposito(self, variante, punti, confini, ritmo)
	add_child(c)
	c.collega(self, giocatore)
	c.presente(epoca == DOPO)
	nemici.append(c)
	return c


func _cuoci_navigazione() -> void:
	var mappa := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(mappa, .2)
	NavigationServer3D.map_set_cell_height(mappa, .1)
	var nav := NavigationMesh.new()
	nav.cell_size = .2
	nav.cell_height = .1
	nav.agent_radius = .25
	nav.agent_height = 1.5
	nav.agent_max_climb = .4
	nav.agent_max_slope = 42.0
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_collision_mask = L_COMUNE | L_EPOCA[DOPO]
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav.filter_baking_aabb = LIMITI_NAVIGAZIONE
	var regione := NavigationRegion3D.new()
	regione.name = "Navigazione"
	add_child(regione)
	var dati := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, dati, self)
	var riferimento: WeakRef = weakref(regione)
	NavigationServer3D.bake_from_source_geometry_data_async(nav, dati, func() -> void:
		var viva: NavigationRegion3D = riferimento.get_ref()
		if viva:
			viva.set_deferred("navigation_mesh", nav))


# --- Epoche e creature ------------------------------------------------------------------------------

func imposta_epoca(e: int) -> void:
	super(e)
	if sole:
		CIELO.imposta_sole(sole, e)
	for n in nemici:
		if is_instance_valid(n):
			n.presente(e == DOPO)
	if bunker:
		bunker.update_player(e, nel_bunker)
	_aggiorna_ronzio()


## Le creature vivono nel Dopo: nel Prima il giocatore è fuori dalla loro portata.
func fuori_portata(_creatura: Node) -> bool:
	return epoca != DOPO


func rumore(punto: Vector3, raggio: float) -> int:
	if epoca != DOPO:
		return 0
	return super(punto, raggio)


## Durante le scene niente cambio d'epoca; nella camera del Pendolo mai: il suo campo spegne il dispositivo.
func puo_cambiare() -> bool:
	return attivo and not _in_scena and not fine and not nella_camera()


func cambio_negato() -> void:
	if _in_scena or fine:
		return
	if nella_camera():
		messaggio(TESTI.DISPOSITIVO_MORTO[randi() % TESTI.DISPOSITIVO_MORTO.size()])
		return
	super()


## Il giocatore è nella camera del Pendolo (oltre la paratia, z < -139,4) o nella sala di controllo dietro la
## vetrata (sopra il laboratorio): il campo del Pendolo spegne il dispositivo in tutte e due.
func nella_camera() -> bool:
	if giocatore == null:
		return false
	var p := giocatore.position
	var camera := p.z < BUNKER.CAMERA_Z.x - .3 and p.z > BUNKER.CAMERA_Z.y and absf(p.x) < BUNKER.CAMERA_X + .5
	var galleria := p.y > BUNKER.GALLERIA_Y.x - .3 and p.z > BUNKER.GALLERIA_Z.x - .3 and p.z < BUNKER.GALLERIA_Z.y + .2 and absf(p.x) < 6.3
	return camera or galleria


## Entrati nella camera nel Prima (non dovrebbe succedere: là è sigillata): il campo riporta al Dopo.
var _riportando := false
func _riporta_al_dopo() -> void:
	if _riportando:
		return
	_riportando = true
	if giocatore.arma:
		giocatore.arma.dispositivo_scarico()
	hud_vita.colpo(.3)
	giocatore._esegui_cambio(DOPO)
	await get_tree().create_timer(.8).timeout
	_riportando = false
	_di_una_volta("riportato", TESTI.RIPORTATO)


func _sparo() -> void:
	if epoca != DOPO:
		return
	var da: Vector3 = giocatore.occhio.global_position
	for c in nemici:
		if is_instance_valid(c) and c.e_viva():
			c.senti(da)


func ferisci_giocatore(punti: int) -> void:
	if not fine and not _in_scena:
		vita.ferisci(float(punti))


# --- La porta A-07: corrente e pass ---------------------------------------------------------------

func corrente_cambiata(_acceso: bool) -> void:
	_porta_a07()
	_salva_stato_pendolo()


func _porta_a07() -> void:
	bunker.lab_door.set_power(bunker.powered and pass_a07)


func _lettore() -> void:
	if not bunker.powered:
		suoni.suona("codice_no", LETTORE_A07)
		messaggio("The reader is dark. A-07 power is isolated: the breaker is in the plant room.")
	elif not pass_a07:
		suoni.suona("codice_no", LETTORE_A07)
		messaggio("PASS REQUIRED. The control room keeps a spare.")
	else:
		suoni.suona("codice_ok", LETTORE_A07)
		messaggio("A-07 · ACCESS GRANTED · 05:58")
		_porta_a07()


# --- La foto ------------------------------------------------------------------------------------------

func _scena_foto() -> void:
	if foto_vista or _in_scena:
		return
	_in_scena = true
	sottotitoli.interrompi()
	await gesto_foto.esegui(famiglia)
	arma_posata = gesto_foto.posata
	_disarma()
	foto_vista = true
	chiave = true
	hud.aggiungi_oggetto("chiave_a07", "Operator key · A-07")
	_in_scena = false
	_segna_ripresa(&"foto")
	sottotitoli.sequenza(TESTI.DOPO_FOTO)
	_aggiorna_ui()


## Da qui alla fine Lucius non riprende più le armi: la pistola resta sul mobiletto.
func _disarma() -> void:
	disarmato = true
	var a: Node = giocatore.arma
	if a.fucile_presente():
		a.fucile.presente = false
		a.fucile.stato = &"Assente"
		a.fucile.supporto.hide()
		a.attiva = &"pistola"
	a.riponi()
	a.visible = true
	hud_vita.imposta_colpi(false)
	hud_vita.imposta_arma("")


# --- Il Pendolo ----------------------------------------------------------------------------------------

## Il blocco armonico, dalla consolle del Dopo: la corsa del 03/17 riaffiora come eco.
func _sblocca() -> void:
	pendolo.sblocca()
	suoni.suona("leva", BUNKER.PENDOLO_POS + Vector3(0, 1.3, 2.3))
	messaggio("HARMONIC LOCK RELEASED. REFERENCE: RUN 03/17. Inside the frame, a second set of rings starts to turn.")
	famiglia.agita(2.0)
	_di_una_volta("prima", TESTI.PENDOLO_PRIMA)
	_aggiorna_ronzio()
	_salva_stato_pendolo()


func _aggiorna_ronzio() -> void:
	if _ronzio_prima == null or pendolo == null:
		return
	var vuole: bool = pendolo.sbloccato
	if vuole and not _ronzio_prima.playing:
		_ronzio_prima.play()
	elif not vuole and _ronzio_prima.playing:
		_ronzio_prima.stop()


func _consolle() -> void:
	if pendolo.sveglio:
		return
	if not pendolo.alimentato:
		messaggio("Dead. No power reaches it. Attempt 05 dragged a generator in here: the west bay.")
		return
	if not chiave:
		messaggio("OPERATOR KEY REQUIRED. Mine. Where did I leave it?")
		return
	if not pendolo.avviato:
		pendolo.avviato = true
		pendolo._aggiorna_schermi()
		suoni.suona("codice_ok", BUNKER.PENDOLO_POS + Vector3(0, 1.3, 2.3))
		messaggio("The key turns. SIGNAL UNSTABLE · REFERENCE: NONE.")
		_salva_stato_pendolo()
		return
	if not meccanismi.trave_tolta:
		messaggio("ROTOR BLOCKED. A fallen girder lies across the rings: the overhead crane.")
		return
	if not pendolo.radici_strappate:
		messaggio("ROTOR BOUND. Roots are choking the inner ring.")
		return
	if not pendolo.spina_tolta:
		messaggio("ROTOR LOCKED. The maintenance pin is rusted into the outer ring's pivot.")
		return
	if not pendolo.sbloccato:
		_sblocca()
		_aggiorna_ui()
		return
	_di_una_volta("sincronia", TESTI.SINCRONIA)
	var ok: bool = pendolo.batti()
	var s := AudioStreamPlayer.new()
	s.stream = load("res://Game/Audio/Laboratorio/%s.wav" % ("battuta_ok" if ok else "battuta_no"))
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)
	if not ok:
		messaggio(TESTI.SINCRONIA_FALLITA[randi() % TESTI.SINCRONIA_FALLITA.size()])
		famiglia.agita(1.5)
		hud_vita.colpo(.25)
	_aggiorna_ui()
	if pendolo.fatte >= pendolo.BATTUTE:
		_risveglio()


func _risveglio() -> void:
	fine = true
	_in_scena = true
	sottotitoli.interrompi()
	sottotitoli.obiettivo("")
	pausa.abilitata = false
	for n in nemici:
		if is_instance_valid(n):
			n.set_physics_process(false)
	var scelta: int = await regia.scena_risveglio(pendolo, bunker, famiglia)
	var stato := {"finale": scelta, "epoca": epoca}
	completato.emit(stato)
	if not completato.get_connections().is_empty():
		return
	# Dal nero del gesto, la scena finale nell'appartamento 31C (Game/Intro/FINALI.md).
	Engine.time_scale = 1.0
	await get_tree().create_timer(1.2).timeout
	if is_inside_tree():
		get_tree().change_scene_to_file(FINALI[scelta] if FINALI[scelta] != "" else UI.SCENA_TITOLO)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# --- Ogni fotogramma -----------------------------------------------------------------------------------

func _process(_dt: float) -> void:
	if giocatore == null or fine:
		return
	if _in_scena:
		if _obiettivo != "":
			_obiettivo = ""
			sottotitoli.obiettivo("")
		return
	var p := giocatore.position
	var dentro := p.z < -108.2
	if dentro != nel_bunker:
		nel_bunker = dentro
		bunker.update_player(epoca, nel_bunker)
	if p.z < -109.0:
		_segna_ripresa(&"corridoio")
	if p.z < -125.6:
		_segna_ripresa(&"laboratorio")
		_di_una_volta("laboratorio", TESTI.LABORATORIO)
	if epoca == PRIMA and nella_camera() and not giocatore.in_cambio:
		_riporta_al_dopo()
	if p.z < -139.6:
		_segna_ripresa(&"camera")
		_di_una_volta("camera", TESTI.CAMERA)
	if p.z < -138.0 and p.z > -139.0 and epoca == PRIMA:
		_di_una_volta("sigillata", TESTI.CAMERA_SIGILLATA)
	if p.z < -141.0 and epoca == DOPO and p.x > 1.5 and p.z > -152.0:
		_di_una_volta("cella", TESTI.CELLA)
	if p.z < -122.5 and p.z > -124.9 and epoca == DOPO and absf(p.x) < 1.6:
		_di_una_volta("a07", TESTI.PORTA_A07)
	# Caduti fuori dal mondo (non sulla scala A3, che scende sotto la strada verso l'Annex).
	if p.y < 2.0 and not (p.z > -18.5 and absf(p.x) < 6.0):
		_riparti()
	_sorveglia_ronde(_dt)
	_aggiorna_ui()


## Come in città: chi fa la ronda e cammina senza spostarsi per 3 s (contro un mobile, uno spigolo) passa
## alla tappa dopo, invece di restare piantato.
func _sorveglia_ronde(dt: float) -> void:
	_orologio_guardia += dt
	if _orologio_guardia < .5:
		return
	for c in nemici:
		if not is_instance_valid(c) or not c.e_viva() or c.quieta or c.stato != c.VAGA or c._giro.size() < 2:
			continue
		var dati: Array = _guardia.get(c, [c.global_position, 0.0])
		if c._pausa > 0.0 or (dati[0] as Vector3).distance_to(c.global_position) > .3:
			_guardia[c] = [c.global_position, 0.0]
			continue
		dati[1] += _orologio_guardia
		if dati[1] > 3.0:
			c._meta_giro = (c._meta_giro + 1) % c._giro.size()
			c._pausa = .4
			_guardia[c] = [c.global_position, 0.0]
		else:
			_guardia[c] = dati
	_orologio_guardia = 0.0


func _di_una_volta(chiave: String, righe: Array) -> void:
	if _detto.has(chiave):
		return
	_detto[chiave] = true
	sottotitoli.sequenza(righe)


func _aggiorna_ui() -> void:
	var testo := _prossimo_obiettivo()
	if testo != _obiettivo:
		_obiettivo = testo
		sottotitoli.obiettivo(testo)


func _prossimo_obiettivo() -> String:
	if fine:
		return ""
	var p := giocatore.position
	if p.z > -108.2:
		return TESTI.OB_FORZA if not bunker.entry_door.forced and epoca == DOPO else TESTI.OB_INGRESSO
	if p.z > -125.0:
		if epoca == DOPO:
			return TESTI.OB_A07_DOPO
		if not bunker.powered:
			return TESTI.OB_CORRENTE
		if not pass_a07:
			return TESTI.OB_SENZA_PASS
		return TESTI.OB_PASS
	if p.z > -139.2:
		return TESTI.OB_CAMERA if epoca == DOPO else TESTI.OB_CAMERA_PRIMA
	if not foto_vista:
		return TESTI.OB_FOTO if epoca == DOPO else "The cell. Shift to AFTER [Tab]."
	var m: Node = meccanismi
	if not pendolo.alimentato:
		if not m.gasolio:
			return TESTI.OB_GASOLIO if not m.tanica else TESTI.OB_VERSA
		if not m.acceso:
			# Un passo alla volta: aria chiusa, strappo, aria aperta.
			if not m.aria_chiusa:
				return TESTI.OB_ARIA
			return TESTI.OB_AVVIA
		if m.aria_chiusa:
			return TESTI.OB_ARIA_APERTA
		return TESTI.OB_PRESA
	if not pendolo.avviato:
		return TESTI.OB_CHIAVE
	if not m.trave_tolta:
		return TESTI.OB_GRU
	if not pendolo.radici_strappate:
		return TESTI.OB_RADICI
	if not pendolo.spina_tolta:
		return TESTI.OB_SPINA
	if not pendolo.sbloccato:
		return TESTI.OB_SBLOCCO
	return TESTI.OB_SINCRONIA % pendolo.fatte


# --- Riprese e checkpoint -------------------------------------------------------------------------------

func _segna_ripresa(nome: StringName) -> void:
	var ordine := RIPRESE.keys()
	if ordine.find(nome) <= ordine.find(ripresa):
		return
	ripresa = nome
	salva_checkpoint(String(nome))
	if not _checkpoint.is_empty():
		_checkpoint.posizione = to_global(RIPRESE[nome])


## Lo stato del Pendolo cambia il mondo per sempre: si riscrive nel checkpoint corrente.
func _salva_stato_pendolo() -> void:
	if not _checkpoint.is_empty():
		_checkpoint.livello = _salva_stato()


func _salva_stato() -> Variant:
	return {"epoca": epoca, "pass": pass_a07, "corrente": bunker.powered, "forzata": bunker.entry_door.forced,
			"sbloccato": pendolo.sbloccato, "avviato": pendolo.avviato, "chiave": chiave, "meccanismi": meccanismi.salva(),
			"foto": foto_vista, "arma_posata": String(arma_posata), "detto": _detto.duplicate(), "morti": _morti()}


## Le creature già uccise (indici in `nemici`): da Continue restano morte.
func _morti() -> Array[int]:
	var morti: Array[int] = []
	for i in nemici.size():
		if is_instance_valid(nemici[i]) and not nemici[i].e_viva():
			morti.append(i)
	return morti


func _ripristina_stato(dati: Variant) -> void:
	if not dati is Dictionary:
		return
	pass_a07 = dati.get("pass", pass_a07)
	if dati.get("corrente", bunker.powered) != bunker.powered:
		bunker.powered = dati.get("corrente", bunker.powered)
		bunker.applica_corrente()
	_porta_a07()
	if dati.get("forzata", false) and not bunker.entry_door.forced:
		bunker.entry_door.force_open()
	meccanismi.ripristina(dati.get("meccanismi", {}))
	if dati.get("sbloccato", false) and not pendolo.sbloccato:
		pendolo.sblocca()
	pendolo.avviato = dati.get("avviato", pendolo.avviato)
	chiave = dati.get("chiave", chiave)
	# Le battute si rifanno da capo.
	pendolo.fatte = 0
	pendolo._aggiorna_schermi()
	_detto = (dati.get("detto", _detto) as Dictionary).duplicate()
	if dati.get("foto", false):
		foto_vista = true
		_disarma()
		chiave = true
		arma_posata = StringName(dati.get("arma_posata", "pistola"))
		gesto_foto.finita(arma_posata)
	if dati.has("epoca"):
		imposta_epoca(int(dati.epoca))
	for i in dati.get("morti", []):
		var k := int(i)
		if k >= 0 and k < nemici.size() and is_instance_valid(nemici[k]) and nemici[k].e_viva():
			nemici[k].togli_morta()
	for n in nemici:
		if is_instance_valid(n) and n.e_viva():
			n.rimetti()


func _riparti() -> void:
	ripristina_checkpoint()
	hud.messaggio("You come to again.", 4.0)
