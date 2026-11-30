extends "res://Game/Nucleo/livello_base.gd"
## North Transfer, la Fase 2: il deposito dove porta la fine della torre. Stessa base dei livelli
## della Fase 1 (Game/Nucleo/livello_base.gd): HUD, sottotitoli, vita e kit medici, documenti,
## pausa, menu GRAPHICS, corpo in prima persona, filtro PSX della camera (camera_viva.gd), creature
## della Fase 1 (creatura_deposito.gd). Le due epoche sono il cuore del capitolo.
## I marker Ingresso e Uscita sono il contratto spaziale: dall'esterno si chiama
## configura_ingresso() prima di add_child e si ascolta `completato`.

signal completato(stato: Dictionary)

const AMBIENTE_DEPOSITO := preload("res://Game/Deposito/ambiente_deposito.gd")
const NEMICO := preload("res://Game/Deposito/creatura_deposito.gd")
const AGGUATO := preload("res://Game/Fase1/mostri/agguato.gd")
const INFEZIONE := preload("res://Game/Nucleo/infezione/infezione.gd")
const CAMION := preload("res://Game/Nucleo/camion.gd")
## Il camion del convoglio in retromarcia nell'ingresso del personale: il retro del cassone (z -3,42 del
## modello) nel vano della serranda (z 10,4), la paratia prima del muro di facciata, la cabina fuori.
const CAMION_POSTO := Vector3(0, 0, 13.87)
const ARCHIVIO := preload("res://Game/Deposito/archivio.gd")
const ATMOSFERA_DEPOSITO := preload("res://Game/Deposito/atmosfera_deposito.gd")
const CELLA := preload("res://Game/Deposito/cella.gd")
const ARCHIVIO_D2 := preload("res://Game/Deposito/archivio_d2.gd")
const ARREDO := preload("res://Game/Deposito/arredo.gd")
const LAVORATORI := preload("res://Game/Deposito/lavoratori.gd")
const LUCI := preload("res://Game/Deposito/luci_deposito.gd")
const VISSUTO := preload("res://Game/Deposito/vissuto_deposito.gd")
const NAVIGAZIONE := preload("res://Game/Nucleo/navigazione.gd")
const DETTAGLI_MAGAZZINO := preload("res://Game/Deposito/dettagli_magazzino.gd")
const INTERNI := preload("res://Game/Nucleo/resa/interni.gd")
const CAMERA_VIVA := preload("res://Game/Fase1/effetti/camera_viva.gd")
const PROSSIMO_OBIETTIVO := "Sector 7 Service Annex — Temporal Operations"
## Punti di ripresa in ordine di avanzamento.
const RIPRESE := {
	&"ingresso": Vector3(0, .04, 8.6),
	&"stoccaggio": Vector3(34.9, .04, -8.3),
	&"officina": Vector3(-12.0, .04, -16.9),
	&"archivio": Vector3(-15.2, .04, -27.0),
	&"spedizioni": Vector3(0, .04, -27.6),
	&"cella": Vector3(19.4, 2.15, -48.9),
}
const COMANDI := "[WASD] move   [Shift] run   [Q] lens   [Tab] shift   [E] interact   [R] reload   [F] light   [H] medkit   [J] objectives   [Esc] pause"
const CIELO := preload("res://Game/Atmosfera/cielo.gd")
const CODICE := [2, 1, 3]
const BANCO_RICEVIMENTO := Vector3(31.88, 1.25, 8.22)
## La riserva con la combinazione, nel caveau del Bonded Store C (fronte verso +Z).
const RISERVA := Vector3(30.6, 0, -49.42)
const BASE_LAMELLA := .315
const PASSO_LAMELLA := .081
const AUDIO_DIARIO := "res://Game/Deposito/nastro_04.wav"
## Limiti della navigazione delle creature (tutto il capannone, ballatoi e scantinato compresi).
const LIMITI_NAVIGAZIONE := AABB(Vector3(-19.5, -3.5, -51.5), Vector3(57.0, 7.5, 66.0))

@export var chiudi_ingresso := true

var fusibile := false
var nastro := false
var serranda_aperta := false
var deposito_terminato := false
var sequenza: Array[int] = []
var armadietto_aperto := false
var checkpoint_interno := false
var ripresa: StringName = &"ingresso"
## 0 nulla, 1 macerie viste, 2 lente usata, 3 primo shift fatto.
var tutorial := 0
var primo_incontro := false
var cella: CELLA
var ala: ARCHIVIO_D2
var ingresso := {}
## Falso solo nei controlli che devono ispezionare ogni pezzo singolarmente.
var accorpa := true
var lampada_quadro: MeshInstance3D
var serranda: StaticBody3D
## Arrivo dalla torre sul camion NT-966 (Game/Nucleo/camion.gd): il cassone dove si riparte.
var camion: Node3D
var uscita: StaticBody3D
var corsa_riserva := 0.0
var varco_riserva: CollisionShape3D
var lamelle_riserva: Array[Node3D] = []
var facce_riserva: Array[Node3D] = []
var tween_riserva: Array[Tween] = [null, null, null]
var lampada_riserva: StandardMaterial3D
var luce_vano_riserva: OmniLight3D
var stato_riserva: Tween
var riproduzione: AudioStreamPlayer3D
## Gli effetti sonori (Game/Audio/suoni.gd): è `suoni` della base, con il nome usato dai pezzi del deposito.
var mixer: Node
var a: AMBIENTE_DEPOSITO
var luci: LUCI
var atmosfera_locale: Node3D
var nemici: Array[CharacterBody3D] = []
## Il mattone lanciato resta nell'epoca in cui è caduto (Game/Nucleo/lanciabili.gd).
var lanciabili_per_epoca := true
var punto_fusibile: Area3D
var punto_quadro: Area3D
var punto_nastro: Area3D
var punto_uscita: Area3D
var punto_manifesto: Area3D
var punto_ordine_riserva: Area3D
var punto_fucile: Area3D
var punto_scorciatoia: Area3D
var porta_servizio: StaticBody3D
var archivio := ARCHIVIO.new()
var indicatore_uscita: MeshInstance3D
var acqua: Array[StandardMaterial3D] = []
var _obiettivo := ""
## Oggetti del mondo che il salvataggio deve poter rimettere com'erano (Continue dal titolo).
var modello_fusibile: Node3D
var modello_fucile: Node3D
var scatola_fucile: Node3D
## Scorte (`_risorsa`) in ordine di creazione: chi è stata presa e come mostrarla presa senza rifarne l'effetto.
var risorse_prese: Array[int] = []
var _rimetti_presa: Array[Callable] = []
## Ciò che si è raccolto dopo l'ultimo checkpoint. Morendo la base riporta munizioni, kit e materiali al
## checkpoint ma il mondo resta com'è (le scorte restano prese): queste si ridanno, così non si perdono.
var _guadagni := {}
var _ridando := false
## Il ripristino in corso viene dal disco (Continue): il mondo è appena costruito e va rimesso com'era.
var _dal_disco := false
## Vita del giocatore in punti interi (compatibilità con i pezzi e i collaudi di Pietro).
var salute: int:
	get:
		return int(roundf(vita.punti)) if vita else 100
	set(v):
		if vita:
			vita.punti = clampf(float(v), 0.0, vita.MASSIMO)
			vita.hud.imposta_vita(vita.punti / vita.MASSIMO, vita.kit)
## Secondi in cui non si prendono colpi (vita.gd).
var invulnerabile: float:
	get:
		return vita._protetto if vita else 0.0
	set(v):
		if vita:
			vita._protetto = v


func _init() -> void:
	epoca_iniziale = DOPO
	cambio_sbloccato = true


## Stato in arrivo dal prologo (la torre): epoca, salute, colpi, riserva, kit. Prima di add_child.
func configura_ingresso(stato_ingresso: Dictionary) -> void:
	ingresso = stato_ingresso.duplicate()
	accorpa = bool(ingresso.get("accorpa", true))
	epoca_iniziale = clampi(int(ingresso.get("epoca", DOPO)), PRIMA, DOPO)


func _interfaccia() -> void:
	super()
	pausa.sottotitolo_personalizzato = "NORTH TRANSFER"
	var sotto := pausa.get_node_or_null("%Sottotitolo") as Label
	if sotto:
		sotto.text = "NORTH TRANSFER"
	documento.carta_registro = load("res://Game/Deposito/segnaletica/dispatch_paper.png")
	documento.carta_trascrizione = load("res://Game/Deposito/segnaletica/recorder_paper.png")
	hud.ora_localizzata = PackedStringArray(["05:58 / TRANSFER DAY", "YEARS LATER"])


func _costruisci() -> void:
	for passo: Array in _passi_costruzione():
		(passo[1] as Callable).call()


## La costruzione a pezzi (costruzione in sottofondo, livello_base.graduale): ognuno al suo frame; prima
## di quelli pesanti (oltre un quarto di secondo) il buio nel cassone del camion.
func _costruisci_a_tappe() -> void:
	for passo: Array in _passi_costruzione():
		if passo[0]:
			await prima_di_un_pezzo_pesante()
		(passo[1] as Callable).call()
		await dopo_un_pezzo()


## [pesante, pezzo] nell'ordine di costruzione (tempi misurati il 24/11: ~9 s in tutto).
func _passi_costruzione() -> Array:
	return [
		[true, func() -> void:
			_materiali_deposito()
			_ambiente()
			atmosfera_locale = ATMOSFERA_DEPOSITO.new()
			add_child(atmosfera_locale)
			a = AMBIENTE_DEPOSITO.new(self)],
		[true, func() -> void: a.allestisci()],
		[true, func() -> void:
			if ingresso.has("camion"):
				# Dalla torre sul convoglio: al posto della serranda dell'ingresso del personale, il retro del camion.
				camion = CAMION.new()
				camion.name = "CamionNT966"
				add_child(camion)
				camion.position = CAMION_POSTO
				camion.costruisci(self, [PRIMA, DOPO])
			elif chiudi_ingresso:
				a.blocco(0, 1.97, 10.4, 3.45, 3.94, .24, null)
				a.bifase("shutter", Vector3(0, 1.97, 10.4), 180, Vector3.ZERO, Vector3(.78, 1.28, 1))
				a.targa("STAFF ENTRANCE", Vector3(0, 2.86, 10.24), 180, Vector2(2.6, .37))
			_allestisci_puzzle()],
		[true, func() -> void:
			_allestisci_risorse()
			_allestisci_indagine()
			_allestisci_arrivo()
			_allestisci_lockdown()
			_richiamo(Vector3(15.6, 1.1, -24.0), DOPO, Color("#ffb066"), .6)
			_richiamo(Vector3(-8.22, 1.55, -23.1), PRIMA, Color("#ffcf8a"), .45)
			_richiamo(Vector3(31.88, 1.6, 8.1), PRIMA, Color("#fff0c8"), .5)
			_richiamo(Vector3(25.2, 1.5, -27.6), DOPO, Color("#e8c48c"), .4)
			ARREDO.new(self).allestisci()],
		[true, func() -> void:
			cella = CELLA.new(self)
			cella.allestisci()],
		[true, func() -> void:
			ala = ARCHIVIO_D2.new(self)
			ala.allestisci()
			luci = LUCI.new(self)
			luci.allestisci()
			VISSUTO.new(self).costruisci()],
		[false, func() -> void:
			# Secondo accorpamento per gli arredi statici aggiunti dopo l'architettura.
			if accorpa:
				a._compatta_modelli()
			# Il personale del Prima, dopo l'accorpamento: i corpi animati restano nodi a sé.
			var personale := LAVORATORI.new()
			personale.name = "Lavoratori"
			add_child(personale)
			cache.clear()],
	]


func _prepara_giocatore(g: CharacterBody3D) -> void:
	g.position = ($Ingresso as Marker3D).position
	if camion:
		# Nello stesso punto del cassone in cui si era nella torre, con lo stesso sguardo.
		var dati: Dictionary = ingresso.camion
		g.position = camion.transform * (dati.get("pos", CAMION.POSTO) as Vector3)
		g.rotation.y = camion.rotation.y + float(dati.get("yaw", 0.0))
	g.pistola_iniziale = true
	g.torcia_disponibile = true


func _dopo_costruzione() -> void:
	mixer = suoni
	# Un checkpoint nuovo: ciò che si è raccolto finora è suo (vedi `_guadagni`).
	checkpoint_salvato.connect(func(_id: String) -> void: _guadagni.clear())
	# Fuori piove come sulla torre: nel Dopo la pioggia entra dai crolli del tetto.
	suoni.pioggia(true, .5)
	var arma: Node = giocatore.arma
	arma.colpi = clampi(int(ingresso.get("colpi", 8)), 0, 8)
	arma.riserva = maxi(0, int(ingresso.get("riserva", 16)))
	arma.munizioni_cambiate.emit(arma.colpi, arma.riserva)
	arma.colpo_esploso.connect(_sparo)
	vita.punti = clampf(float(ingresso.get("salute", vita.MASSIMO)), 1.0, vita.MASSIMO)
	vita.kit = maxi(0, int(ingresso.get("kit", 0)))
	hud_vita.imposta_vita(vita.punti / vita.MASSIMO, vita.kit)
	applica_ingresso_extra(ingresso)
	riproduzione = AudioStreamPlayer3D.new()
	riproduzione.position = Vector3(-9.77, 1.0, -23.56)
	riproduzione.max_distance = 9.0
	riproduzione.unit_size = 3.5
	riproduzione.bus = "Effetti"
	if ResourceLoader.exists(AUDIO_DIARIO):
		riproduzione.stream = load(AUDIO_DIARIO)
	add_child(riproduzione)
	_popola()
	_semina_lanciabili()
	lanciabili.posa_tutti()
	NAVIGAZIONE.cuoci(self, LIMITI_NAVIGAZIONE, Callable(), L_COMUNE | L_EPOCA[DOPO])
	# Segni sul pavimento e rifiuti, dove si cammina (Game/Deposito/dettagli_magazzino.gd).
	DETTAGLI_MAGAZZINO.semina(self)
	_semina_infezione()
	INTERNI.occhio_adattivo(giocatore.occhio)
	INTERNI.contrasto(ambienti)
	INTERNI.qualita_interna(ambienti)
	var camera_viva: Node = CAMERA_VIVA.new()
	camera_viva.livello = self
	camera_viva.name = "CameraViva"
	add_child(camera_viva)
	imposta_epoca(epoca)
	hud.mostra_aiuto("[Click] capture mouse   [J] case file")
	_aggiorna_ui()
	if camion:
		_arrivo_camion()
		return
	# Arrivo dalla torre: si entra dal nero in cui è finita la fuga, e il primo pensiero lega le due fasi.
	if ingresso.get("dalla_torre", false):
		hud_vita.nero_subito()
		hud_vita.dissolvi_da_nero(1.8)
	sottotitoli.sequenza([
		["North Transfer. The evacuation buses left from here, the morning of the test.", 4.2],
		["Whoever put me in that room, the paperwork went through this place.", 4.0],
	])


## Dalla torre sul camion: il viaggio finisce qui, nel Prima delle 05:58. Il camion frena, il motore si
## spegne, la serranda si alza sull'ingresso del personale, e l'E-07 ti risputa nel Dopo: il cassone pulito
## diventa il relitto, la sponda è a terra. Nessun nero in tutto il passaggio.
func _arrivo_camion() -> void:
	var dati: Dictionary = ingresso.camion
	var g := giocatore
	# Se si esce (menu) prima che il camion si fermi, il motore non resta acceso nel titolo.
	tree_exiting.connect(func() -> void: CAMION.spegni_motore(get_tree()))
	g.occhio.rotation.x = float(dati.get("pitch", 0.0))
	attivo = false
	g.solo_sguardo = true
	camion.chiudi_serranda(true)
	camion.avvia(float(dati.get("fase", 0.0)))
	# Si arriva al buio (il cambio di scena è avvenuto con la lampadina spenta): torna a scatti.
	camion.buio(true)
	await get_tree().create_timer(.5, false).timeout
	camion.buio(false)
	var motore: AudioStreamPlayer = CAMION.motore(get_tree())
	await get_tree().create_timer(2.4, false).timeout
	suoni.suona("camion_freno", null, 2.0)
	g.scuoti(.25)
	create_tween().tween_property(motore, "volume_db", -40.0, 2.2)
	await get_tree().create_timer(1.35, false).timeout
	g.scuoti(.6)
	camion.ferma()
	await get_tree().create_timer(1.3, false).timeout
	motore.queue_free()
	sottotitoli.di("North Transfer.", 2.0)
	await camion.apri_serranda()
	await get_tree().create_timer(1.6, false).timeout
	# L'E-07 non tiene il Prima: lampo, tendina, anni dopo.
	g._esegui_cambio(DOPO)
	await get_tree().create_timer(1.4, false).timeout
	g.solo_sguardo = false
	attivo = true
	sottotitoli.sequenza([
		["No— the E-07 dragged me back. Same truck. Years later.", 3.6],
		["North Transfer. Whoever put me in that room, the paperwork went through this place.", 4.4],
	])
	# Ripresa nel vestibolo, non nel cassone: da disco il camion non c'è (si riparte con la serranda chiusa).
	salva_checkpoint("ingresso")
	if not _checkpoint.is_empty():
		_checkpoint.posizione = to_global(($Ingresso as Marker3D).position)
		_checkpoint.livello = _salva_stato()
		if _da_salvare_su_disco("ingresso"):
			SALVATAGGIO.scrivi(scene_file_path, _checkpoint)


func imposta_epoca(e: int) -> void:
	super(e)
	_sole(e)
	for n in nemici:
		n.presente(e == DOPO)
	if luci:
		luci.imposta_epoca(e)


## Le creature vivono nel Dopo: il giocatore nel Prima è fuori dalla loro portata (mostro.gd).
func fuori_portata(_creatura: Node) -> bool:
	return epoca != DOPO


## Un rumore nel Prima non arriva alle creature, che vivono nel Dopo.
func rumore(punto: Vector3, raggio: float) -> int:
	if epoca != DOPO:
		return 0
	return super(punto, raggio)


## Bottiglie e mattoni del Dopo (calcinacci dei crolli, bottiglie di chi si è rifugiato qui), vicino alle
## ronde: servono a spostare le creature dalle corsie. Ognuno prova un anello di punti attorno al centro.
func _semina_lanciabili() -> void:
	for voce in [["mattone", Vector3(22.4, 0, -17.5)], ["bottiglia", Vector3(27.8, 0, -27.0)],
			["mattone", Vector3(3.0, 0, -14.2)], ["bottiglia", Vector3(12.8, 0, -20.2)],
			["mattone", Vector3(-3.6, 0, -11.4)], ["bottiglia", Vector3(30.2, 0, -8.6)],
			["mattone", Vector3(2.4, 0, -39.5)], ["bottiglia", Vector3(-1.5, 0, -44.0)],
			["bottiglia", Vector3(17.5, 0, -12.0)], ["mattone", Vector3(9.5, 0, -25.0)]]:
		lanciabili.semina(voce[0], voce[1], 1.6, null, DOPO)
	# Il banco di fortuna (Game/Nucleo/banco.gd): alcol, stracci e nastro vicino a scorte e bottiglie.
	for voce in [["dep_alcol_1", "alcol", Vector3(7.4, 0, -42.6), DOPO], ["dep_straccio_1", "straccio", Vector3(13.6, 0, -39.0), DOPO],
			["dep_nastro_1", "nastro", Vector3(30.6, 0, -29.0), PRIMA], ["dep_straccio_2", "straccio", Vector3(23.2, 0, -45.9), DOPO],
			["dep_alcol_2", "alcol", Vector3(27.2, 0, -26.0), DOPO], ["dep_nastro_2", "nastro", Vector3(11.8, 0, -19.6), DOPO],
			["dep_straccio_3", "straccio", Vector3(-2.4, 0, -12.4), DOPO], ["dep_alcol_3", "alcol", Vector3(-.8, 0, -43.2), DOPO]]:
		semina_materiale(voce[0], voce[1], voce[2], 1.4, voce[3])
	# Cartucce per il fucile (che è nella cassa del tentativo 04, nella cella del nido).
	_risorsa(Vector3(7.4, 0, -44.0), DOPO, 0, 0, false, Callable(), 4)
	_risorsa(Vector3(28.8, 0, -24.6), DOPO, 0, 0, false, Callable(), 4)


func _process(_dt: float) -> void:
	if giocatore == null:
		return
	var p := giocatore.position
	if not checkpoint_interno and p.z < -17.4 and p.x < -5 and p.y < .38:
		checkpoint_interno = true
		_segna_ripresa(&"officina")
	if p.x > 19.0 and p.z < -7.6 and p.z > -37.0:
		_segna_ripresa(&"stoccaggio")
	if serranda_aperta and p.z < -26.0 and p.x < 17.8:
		_segna_ripresa(&"spedizioni")
	cella._process(_dt)
	ala._process(_dt)
	if ala.dentro:
		_segna_ripresa(&"archivio")
	if cella.dentro:
		_segna_ripresa(&"cella")
	_aggiorna_tutorial(p)
	if not primo_incontro and epoca == DOPO and p.x > 28.0 and p.z < -7.4 and p.z > -16.0:
		primo_incontro = true
		sottotitoli.di("Something's feeding between the racks. It only exists here, years later. If it sees me, I shift.", 6.0)
	if p.y < -3.0:
		_riparti()
	_aggiorna_ui()


## Piccola luce che attira lo sguardo su un oggetto da usare, solo nell'epoca giusta.
func _richiamo(p: Vector3, ep: int, colore: Color, energia := .55, raggio_luce := 2.4) -> OmniLight3D:
	var luce := OmniLight3D.new()
	luce.position = p
	luce.light_color = colore
	luce.light_energy = energia
	luce.omni_range = raggio_luce
	luce.omni_attenuation = 1.6
	luce.layers = _bit(ep)
	luce.light_cull_mask = 7 if ep == COMUNE else L_COMUNE | _bit(ep)
	add_child(luce)
	return luce


## Avanza il punto di ripresa (solo in avanti) e salva lì il checkpoint.
func _segna_ripresa(nome: StringName) -> void:
	var ordine := RIPRESE.keys()
	if ordine.find(nome) <= ordine.find(ripresa):
		return
	salva_checkpoint(String(nome))
	# Da morti non si salva: allora la ripresa non avanza.
	if id_checkpoint() != String(nome):
		return
	ripresa = nome
	_checkpoint.posizione = to_global(RIPRESE[nome])
	if _da_salvare_su_disco(String(nome)):
		SALVATAGGIO.scrivi(scene_file_path, _checkpoint)


func _aggiorna_tutorial(p: Vector3) -> void:
	# Nell'arrivo sul camion si è nel Prima per un attimo: il tutorial comincia dopo, nel Dopo.
	if not attivo:
		return
	var nel_vestibolo := absf(p.x) < 3.7 and p.z > 4.5 and p.z < 10.2
	match tutorial:
		0:
			if epoca == PRIMA:
				tutorial = 3
			elif nel_vestibolo and p.z < 7.4:
				tutorial = 1
				hud.messaggio("The inner door has caved in. Hold [Q] to look through the lens into BEFORE.", 6.0)
		1:
			if epoca == PRIMA:
				tutorial = 3
			elif giocatore.lente_rect.visible:
				tutorial = 2
				hud.messaggio("In BEFORE the door is open. Press [Tab] to shift.", 6.0)
		2:
			if epoca == PRIMA:
				tutorial = 3
				hud.messaggio("BEFORE · 05:58, the morning of the transfer. North Transfer is still running.", 5.0)


func _aggiorna_ui() -> void:
	var testo := _prossimo_obiettivo()
	if testo != _obiettivo:
		_obiettivo = testo
		sottotitoli.obiettivo(testo)


# --- Cielo, materiali e costruttori -----------------------------------------------------------

## Due ambienti come quelli della torre (Game/Fase1/fase1.gd): luce ambiente bassa, nebbia, luce
## rimbalzata (SDFGI), contrasto. PRIMA: le 05:58 del giorno del trasferimento, il capannone in
## servizio con le plafoniere accese. DOPO: anni dopo, buio, luce solo dai crolli del tetto.
func _ambiente() -> void:
	for e in [PRIMA, DOPO]:
		var env := CIELO.ambiente(e)
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		env.ambient_light_sky_contribution = .25
		if e == PRIMA:
			(env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = .45
			env.ambient_light_energy = .3
			env.ambient_light_color = Color("#bdb8aa")
			env.fog_density = .0035
			env.fog_light_color = Color("#8d8a80")
			env.fog_sky_affect = .4
			env.tonemap_exposure = 1.15
			env.adjustment_saturation = .9
			env.adjustment_contrast = 1.06
			env.glow_intensity = .3
		else:
			(env.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = .6
			env.ambient_light_energy = .12
			env.ambient_light_color = Color("#9fada6")
			env.fog_density = .009
			env.fog_light_color = Color("#66756f")
			env.fog_sky_affect = .65
			env.tonemap_exposure = 1.3
			env.adjustment_saturation = .8
			env.adjustment_contrast = 1.08
			env.glow_intensity = .35
		ambienti.append(env)
	sole = DirectionalLight3D.new()
	sole.name = "Sole"
	sole.shadow_enabled = true
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sole.directional_shadow_max_distance = 46.0
	sole.shadow_bias = .04
	sole.shadow_normal_bias = 1.4
	add_child(sole)
	_sole(epoca_iniziale)


## Prima: alba bassa e calda dalle feritoie. Dopo: cielo coperto, chiarore alto e freddo che entra
## dai crolli e disegna i fasci nella nebbia.
func _sole(e: int) -> void:
	if sole == null:
		return
	if e == PRIMA:
		sole.light_color = Color("#ffd3a1")
		sole.light_energy = .55
		sole.rotation_degrees = Vector3(-24, 118, 0)
		sole.light_volumetric_fog_energy = .8
		sole.shadow_blur = 1.5
	else:
		sole.light_color = Color("#c9d3d6")
		sole.light_energy = .7
		sole.rotation_degrees = Vector3(-68, 150, 0)
		sole.light_volumetric_fog_energy = 1.6
		sole.shadow_blur = 2.5
	sole.light_angular_distance = 4.0


func _materiali_deposito() -> void:
	for variante in ["Leaf", "Leaf_Overgrown", "LeafBroad", "LeafBroad_Overgrown"]:
		var foglia := ShaderMaterial.new()
		foglia.shader = preload("res://Overgrown/runtime/leaf_wind.gdshader")
		for canale in ["BaseColor", "Normal", "Roughness", "AO"]:
			var nome: String = "albedo" if canale == "BaseColor" else canale.to_lower()
			foglia.set_shader_parameter("leaf_" + nome,
					load("res://Overgrown/runtime/%s_%s.png" % [variante, canale]))
		foglie[variante] = foglia
	var limpida := _mat(Color(.25, .42, .5, .8), .08)
	limpida.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var torbida := _mat(Color(.06, .08, .06, .92), .05)
	torbida.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	acqua.append(limpida)
	acqua.append(torbida)


## Modello del kit Overgrown: le foglie prendono lo shader del vento, nel Prima i materiali si ripuliscono.
func metti(nome: String, p: Vector3, yaw := 0.0, scala := Vector3.ONE, ep := COMUNE,
		solido := false) -> Node3D:
	var item := super(nome, p, yaw, scala, ep, solido)
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := nodo as MeshInstance3D
		if mesh.mesh == null:
			continue
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i)
			if mat == null:
				continue
			if foglie.has(mat.resource_name):
				mesh.set_surface_override_material(i, foglie[mat.resource_name])
			elif ep == PRIMA:
				var pulito := _pulito(mat)
				if pulito:
					mesh.set_surface_override_material(i, pulito)
	return item


func _mat(colore: Color, ruvidita: float, metallico := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = ruvidita
	m.metallic = metallico
	return m


func _aabb_locale(nodo: Node3D) -> AABB:
	return aabb_locale(nodo)


func blocco(p: Vector3, dim: Vector3, mat: Material, ep := COMUNE, solido := true) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.position = p
	add_child(corpo)
	if mat:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = dim
		mesh.mesh = box
		mesh.material_override = mat
		corpo.add_child(mesh)
	if solido:
		var forma := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dim
		forma.shape = shape
		corpo.add_child(forma)
	_strato(corpo, ep)
	return corpo


## Rampa percorribile da `da` ad `a` (la superficie passa per i due punti).
func rampa(da: Vector3, verso: Vector3, larghezza: float, ep: int, mat: Material = null) -> StaticBody3D:
	var lunghezza := da.distance_to(verso)
	var corpo := StaticBody3D.new()
	add_child(corpo)
	corpo.look_at_from_position((da + verso) * .5, verso, Vector3.UP)
	var dim := Vector3(larghezza, .3, lunghezza)
	var forma := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dim
	forma.shape = shape
	forma.position.y = -.15
	corpo.add_child(forma)
	if mat:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = dim
		mesh.mesh = box
		mesh.material_override = mat
		mesh.position.y = -.15
		corpo.add_child(mesh)
	_strato(corpo, ep)
	return corpo


# --- Checkpoint --------------------------------------------------------------------------------

func _salva_stato() -> Variant:
	var morti: Array[int] = []
	for i in nemici.size():
		if is_instance_valid(nemici[i]) and not nemici[i].e_viva():
			morti.append(i)
	var fogli := {}
	for chiave in ["manifesto", "ordine_riserva", "nastro", "chiave", "nota_cassetto", "nota_03", "scorciatoia",
			"registro_cella", "cella_vista", "fucile", "chiave_uscita", "uscita_vista"]:
		fogli[chiave] = archivio.get(chiave)
	return {"epoca": epoca, "fusibile": fusibile, "nastro": nastro, "serranda": serranda_aperta,
			"riserva": armadietto_aperto, "interno": checkpoint_interno, "tutorial": tutorial,
			"primo_incontro": primo_incontro, "archivio": fogli,
			"cella": {"pallet": cella.pallet_spostato, "porta": cella.porta_aperta, "armadietto": cella.armadietto_usato},
			"risorse": risorse_prese.duplicate(), "morti": morti}


## Continue dal titolo: il deposito è appena costruito, va rimesso com'era al checkpoint.
func _carica_da_disco(checkpoint: Dictionary) -> void:
	_dal_disco = true
	await super(checkpoint)
	_dal_disco = false


## Su disco non va il checkpoint "inizio" dell'arrivo in camion: il giocatore è nel cassone, e da disco il
## camion non c'è (si sarebbe ripartiti chiusi fuori). Su disco resta il salvataggio di prima fino a "ingresso".
func _da_salvare_su_disco(id: String) -> bool:
	return not (id == "inizio" and camion != null)


## Morendo, munizioni, kit e materiali tornano al checkpoint ma le scorte restano prese: si ridà ciò che si è
## raccolto da allora (anche il fucile), così nessuna scorta va persa.
func _ridai_guadagni() -> void:
	if _guadagni.is_empty():
		return
	_ridando = true
	var arma: Node = giocatore.arma
	if _guadagni.get("fucile", false) and not arma.fucile_presente():
		arma.prendi_fucile(4, 8 + int(arma.fucile.riserva))
	if int(_guadagni.get("cartucce", 0)) > 0:
		arma.aggiungi_cartucce(int(_guadagni.cartucce))
	rifornisci(int(_guadagni.get("munizioni", 0)), int(_guadagni.get("kit", 0)))
	var mat: Dictionary = _guadagni.get("materiali", {})
	for tipo in mat:
		var m := materiali()
		m[tipo] = int(m.get(tipo, 0)) + int(mat[tipo])
	if banco and not mat.is_empty():
		banco.aggiorna()
	_ridando = false


func prendi_materiale(tipo: String, n := 1) -> void:
	super(tipo, n)
	if not _ridando:
		var mat: Dictionary = _guadagni.get_or_add("materiali", {})
		mat[tipo] = int(mat.get(tipo, 0)) + n


## Il mondo come al checkpoint letto dal disco: enigmi, porte, scorte prese, creature uccise. Tutto senza
## suoni né messaggi, e senza ridare quello che si era già preso.
func _rimetti_mondo(d: Dictionary) -> void:
	fusibile = bool(d.get("fusibile", false))
	nastro = bool(d.get("nastro", false))
	checkpoint_interno = bool(d.get("interno", false))
	tutorial = int(d.get("tutorial", tutorial))
	primo_incontro = bool(d.get("primo_incontro", false))
	var fogli: Dictionary = d.get("archivio", {})
	for chiave in fogli:
		archivio.set(chiave, fogli[chiave])
	# Fusibile della baia 04 e chiave del capoturno: presi (in mano o già nel quadro della serranda).
	if fusibile or bool(d.get("serranda", false)):
		modello_fusibile.hide()
		punto_fusibile.collision_layer = 0
	if archivio.chiave:
		ala.chiave_modello.hide()
		ala.punto_chiave.collision_layer = 0
	if bool(d.get("serranda", false)):
		serranda_aperta = true
		lampada_quadro.material_override = a.luce_fredda
		serranda.position.y = 4.78
	else:
		if fusibile:
			hud.aggiungi_oggetto("fusibile", "24 V fuse")
		if archivio.chiave:
			hud.aggiungi_oggetto("chiave", "Shift supervisor key")
	if archivio.scorciatoia:
		punto_scorciatoia.collision_layer = 0
		porta_servizio.position.y = 4.70
	# Bonded Store C.
	var c: Dictionary = d.get("cella", {})
	if c.get("pallet", false):
		cella.pallet_spostato = true
		cella.punto_pallet.collision_layer = 0
		cella.pallet_prima.position = cella.PALLET_PORTELLO
		cella.pallet_dopo.position = cella.PALLET_PORTELLO
	if c.get("porta", false):
		cella.porta_aperta = true
		cella.punto_leva.collision_layer = 0
		cella.porta.position.z = cella.PORTA.z + 2.5
	if c.get("armadietto", false):
		cella.armadietto_usato = true
		cella.punto_armadietto.collision_layer = 0
		atmosfera_locale.accendi_luce_uscita()
	# La riserva 2 / 1 / 3 aperta e il fucile.
	if bool(d.get("riserva", false)):
		armadietto_aperto = true
		_riscontro_riserva(Color("#76d1ac"), false)
		for tasto: Area3D in get_tree().get_nodes_in_group("deposito_combinazione"):
			if tasto.get_parent() == self:
				tasto.collision_layer = 0
		_solleva_riserva(.61)
		for lamella in lamelle_riserva:
			lamella.hide()
		varco_riserva.set_deferred("disabled", true)
		luce_vano_riserva.show()
		luce_vano_riserva.light_energy = .72
		punto_fucile.collision_layer = 0 if archivio.fucile else 64 << DOPO
	if archivio.fucile:
		punto_fucile.collision_layer = 0
		modello_fucile.hide()
		scatola_fucile.hide()
	# Oggetti dell'HUD presi nei documenti e negli armadietti.
	if nastro:
		hud.aggiungi_oggetto("nastro", "Attempt 04 recording")
	if archivio.manifesto:
		hud.aggiungi_oggetto("manifesto", "Transfer manifest")
	if archivio.registro_cella:
		hud.aggiungi_oggetto("registro", "Convoy waybill NT-065")
	if archivio.chiave_uscita:
		hud.aggiungi_oggetto("chiave_uscita", "Fire-exit override key")
	if archivio.fucile:
		hud.aggiungi_oggetto("fucile", "M-07 pump shotgun")
	# Scorte già prese e creature già uccise.
	risorse_prese.clear()
	for i in d.get("risorse", []):
		var k := int(i)
		if k >= 0 and k < _rimetti_presa.size():
			_rimetti_presa[k].call()
			risorse_prese.append(k)
	for i in d.get("morti", []):
		var k := int(i)
		if k >= 0 and k < nemici.size() and is_instance_valid(nemici[k]):
			nemici[k].togli_morta()


## Si riparte dall'ultimo punto di ripresa: il mondo resta com'è (enigmi, porte, creature uccise),
## le creature vive tornano al loro giro senza ricordarsi del giocatore.
func _ripristina_stato(dati: Variant) -> void:
	# La ripresa è quella del checkpoint (dopo "Continue" ripartirebbe da `ingresso`).
	var id := StringName(id_checkpoint())
	if RIPRESE.has(id):
		ripresa = id
	if dati is Dictionary and dati.has("epoca"):
		imposta_epoca(int(dati.epoca))
	if _dal_disco and dati is Dictionary:
		_rimetti_mondo(dati)
		_guadagni.clear()
	elif not _dal_disco:
		_ridai_guadagni()
	for n in nemici:
		n.rimetti()
	var arma: Node = giocatore.arma
	arma.colpi = maxi(arma.colpi, 4)
	arma.riserva = maxi(arma.riserva, 8)
	arma.munizioni_cambiate.emit(arma.colpi, arma.riserva)


func _prossimo_obiettivo() -> String:
	var p := giocatore.position
	if deposito_terminato:
		return "North Transfer complete. Next: " + PROSSIMO_OBIETTIVO + "."
	if archivio.chiave_uscita:
		if epoca == PRIMA:
			return "Use the override key on the fire exit, south end of Dispatch, in AFTER."
		if cella.dentro and p.x > 18.3:
			return "Leave Bonded Store C and unlock the fire exit at the south end of Dispatch."
		return "Unlock the fire exit at the south end of Dispatch with the override key."
	if tutorial < 3 and p.z > 4.5 and absf(p.x) < 3.7:
		return "The vestibule has caved in. Hold [Q] to see BEFORE, then [Tab] to shift."
	if not archivio.manifesto:
		if epoca == DOPO:
			return "Shift to BEFORE [Tab] and read the transfer manifest at Receiving R, east of the entrance."
		return "Read the transfer manifest at the Receiving R desk, east of the entrance."
	var in_stoccaggio := p.x > 18.3 and p.z < -6.8 and p.z > -37.6
	var nella_sala := p.z > -6.8
	var sul_ballatoio := p.y > 2.0 and p.x < -5.0 and p.z < -6.0 and p.z > -12.3
	if not archivio.ordine_riserva:
		if nella_sala:
			if epoca == PRIMA and p.x > 28.0:
				return "The staff passage is sealed in BEFORE. Shift to AFTER to get through to Storage E."
			return "Reach Pallet Storage E through the STAFF PASSAGE, east of the hall beside the freight shutter."
		if epoca == PRIMA:
			return "Storage E is empty at 05:58. Search it in AFTER: attempt 05 camped where the reserve used to be."
		return "Search Pallet Storage E. Attempt 05 left something where the reserve used to be."
	if not serranda_aperta:
		if in_stoccaggio:
			return "Storage E has no way through to the bays. Go back through the staff passage and climb the Sorting catwalk, west."
		if nella_sala and not sul_ballatoio:
			return "Climb the Sorting stairs (west, in BEFORE) to the service catwalk over the loading bays."
		if sul_ballatoio and epoca == PRIMA and p.z > -7.4:
			return "The lockdown gate closes the catwalk in BEFORE. Shift to AFTER right here to pass."
		if ala.dentro and not archivio.chiave:
			if p.z > -30.3 and epoca == DOPO:
				return "The floor has dropped into the flooded basement. Shift to BEFORE to cross the hall."
			if p.z < -37.6 and p.z > -41.0 and epoca == PRIMA:
				return "The fire curtain is down in BEFORE. Shift to AFTER here, past the hole, and duck under it."
			if epoca == DOPO and p.z < -41.0:
				return "The key hooks are empty in AFTER. Shift to BEFORE to take the supervisor key."
			return "The supervisor's key board hangs at the far end of Records Store D2. The key is only there in BEFORE."
		if archivio.chiave and fusibile:
			return "Fit the key and the fuse in the control cabin's release panel, in BEFORE (west side of the bays)."
		if not archivio.chiave and not fusibile:
			return "The main shutter's cabin panel needs the supervisor key (Records Store D2) and a 24 V fuse (Bay 04)."
		if not archivio.chiave:
			return "Get the supervisor key in Records Store D2, through Maintenance M4 at the west end of the bays."
		return "Take the last 24 V fuse from the Bay 04 leveller, in AFTER, at the east end of the bays."
	if not archivio.chiave_uscita:
		if cella.dentro:
			if not archivio.fucile and epoca == DOPO and not armadietto_aperto:
				return "The guard's issue locker holds the fire-exit key. Attempt 04's reserve (2 / 1 / 3) is by the store keeper's desk."
			return "Take the fire-exit override key from the guard's issue locker, east wall of Bonded Store C."
		if cella.pallet_spostato:
			return "In AFTER, climb pallet C-17 to the open conveyor hatch of Bonded Store C."
		if archivio.cella_vista:
			return "The store won't open before 06:00. Find another way into Bonded Store C."
		if p.z < -26.0:
			return "Find Bonded Store C, the secure store on the east side of Dispatch."
		return "Reach Dispatch D beyond the main shutter."
	return "Unlock the fire exit at the south end of Dispatch with the override key."


## Le tappe di North Transfer per il menu degli obiettivi (J); il fascicolo si legge da lì.
func tappe() -> Array:
	return [
		["Read the transfer manifest at the Receiving R desk", archivio.manifesto],
		["Search Pallet Storage E", archivio.ordine_riserva],
		["Get the supervisor key in Records Store D2", archivio.chiave or serranda_aperta],
		["Take a 24 V fuse from the Bay 04 leveller", fusibile or serranda_aperta],
		["Open the main shutter from the control cabin", serranda_aperta],
		["Take the fire-exit override key in Bonded Store C", archivio.chiave_uscita],
		["Unlock the fire exit at the south end of Dispatch", deposito_terminato],
	]


func nome_capitolo() -> String:
	return "North Transfer"


func fascicolo() -> Array:
	return ["North Transfer / case file", archivio.taccuino()]


func inizia() -> void:
	if not iniziato:
		iniziato = true
		hud.mostra_aiuto(COMANDI)


func mostra_azione(azione: String) -> void:
	# I testi che hanno già il tasto (bottiglie, mattoni, materiali: "[E] Take ...") restano come sono.
	hud.mostra_azione("" if azione.is_empty() else (azione if azione.begins_with("[") else "[E] " + azione))


func messaggio(testo: String) -> void:
	if testo.begins_with("Nell'altra"):
		testo = "A solid object blocks the shift here."
	hud.messaggio(testo)


func ostacoli_epoca(e: int) -> int:
	return L_NEMICI if e == DOPO else 0


func _allestisci_puzzle() -> void:
	var durante := Vector3(0, 1.48, -25.06)
	serranda = blocco(durante, Vector3(4.44, 2.96, .19), null)
	# Si muove: niente infestazione appoggiata (Game/Nucleo/infezione/infezione.gd).
	serranda.set_meta("mobile", true)
	for e in [PRIMA, DOPO]:
		var modello: Node3D = a.modello("shutter", durante, 0, e)
		modello.reparent(serranda)
	for x in [-2.24, 2.24]:
		a.blocco(x, 1.53, -25.02, .21, 3.06, .39, a.acciaio)
		a.blocco(x *.91, .57, -24.83, .16, 1.13, .09, a.arancio, COMUNE, false)
	var quadro := Vector3(-8.22, 1.22, -23.62)
	lampada_quadro = a.pannello(quadro)
	punto_quadro = usabile(quadro + Vector3(0, 0, .29), Vector3(.67, .58, .16), PRIMA,
			func(): return "" if serranda_aperta else "Release shutter", _usa_quadro)
	# L'ultimo fusibile 24 V alimenta il livellatore della baia 04. Nel Prima è in uso;
	# nel Dopo il quadro è sfondato e il fusibile è ancora lì, in mezzo alle creature.
	var quadro_baia := Vector3(15.6, 1.22, -24.58)
	a.bifase("service_box", quadro_baia, 0, Vector3.ZERO)
	a.targa("LEVELLER  04", Vector3(quadro_baia.x, 1.92, -24.688), 0, Vector2(.62, .13))
	a.blocco(quadro_baia.x, .69, -24.55, .48, .03, .3, a.acciaio, COMUNE, false)
	var p := Vector3(quadro_baia.x, .76, -24.5)
	var oggetto: Node3D = a.modello("fuse", p, 8, DOPO)
	modello_fusibile = oggetto
	preload("res://Game/Nucleo/resa/evidenza.gd").applica(oggetto)
	punto_fusibile = usabile(quadro_baia + Vector3(0, -.2, .32), Vector3(.6, .8, .3), COMUNE,
			func():
				if fusibile or serranda_aperta:
					return ""
				return "Take 24 V fuse" if epoca == DOPO else "Check leveller panel",
			func():
				if epoca == PRIMA:
					messaggio("Leveller 04 is running on the last 24 V fuse. Nobody will pull it for years.")
					return
				fusibile = true
				hud.aggiungi_oggetto("fusibile","24 V fuse")
				oggetto.hide()
				punto_fusibile.collision_layer = 0
				mixer.suona("raccogli"))
	# In officina resta il registro dei fusibili di scorta.
	usabile(Vector3(-15.44, 1.25, -19.55), Vector3(.9, .5, .3), COMUNE,
			func(): return "Read spare fuse log",
			func(): documento.mostra_documento("Maintenance M4 / fuse log", ARCHIVIO.REGISTRO_FUSIBILI))
	var registratore := Vector3(-9.77, .932, -23.56)
	a.registratore(registratore)
	punto_nastro = usabile(registratore + Vector3(0, .12, .09), Vector3(.61, .31, .43), DOPO,
			func(): return "Replay recorder" if nastro else "Play recorder", _ascolta)
	a.insegna("04", registratore + Vector3(.085, .042, .148), 0, .002, Color("#3b3025"), DOPO)
	a.targa("ATTEMPT 04  /  PLAYBACK", Vector3(-9.81, .935, -23.91), 0, Vector2(.52,.13), DOPO)
	a.grafica("fuse_card", Vector3(-7.74,1.62,-24.335),0,Vector2(.53,.312),PRIMA)
	a.targa("SPARE FUSES", Vector3(-15.45,1.37,-19.60), 0, Vector2(.84,.17))
	a.grafica("memo04",Vector3(-9.96,1.48,-24.174),0,Vector2(.44,.33),DOPO)
	a.grafica("exit_service",Vector3(-9.04,2.18,-24.335),0,Vector2(1.16,.29),PRIMA)
	indicatore_uscita = a.blocco(1.81,1.53,-49.85,.16,.09,.035,
			a.lampadina(Color("#bd5632")),COMUNE,false).get_child(0)
	var battente := Vector3(0, 0, -50.16)
	uscita = blocco(battente + Vector3(-.70, 0, 0), Vector3.ZERO, null, COMUNE, false)
	uscita.set_meta("mobile", true)
	for ep in [PRIMA, DOPO]:
		var anta: Node3D = a.modello("firedoor", battente, 0, ep)
		anta.reparent(uscita)
	var forma_uscita := CollisionShape3D.new()
	var sagoma := BoxShape3D.new()
	sagoma.size = Vector3(1.39, 2.38, .16)
	forma_uscita.shape = sagoma
	forma_uscita.position = Vector3(.70,1.20,0)
	uscita.add_child(forma_uscita)
	for x in [-.74,.74]:
		a.blocco(x,1.22,-50.1,.075,2.44,.22,a.acciaio)
	a.blocco(0,2.43,-50.1,1.55,.073,.22,a.acciaio)
	punto_uscita = usabile($Uscita.position + Vector3(0,1.06,-1.52), Vector3(1.38, .65, .35), COMUNE,
			_azione_uscita, _esci_deposito)
	_puzzle_cassaforte()
	_scorte_stoccaggio()


## Il quadro della cabina vuole la chiave del capoturno e un fusibile 24 V. La serranda
## alzata nel Prima resta alzata anche nel Dopo.
func _usa_quadro() -> void:
	if serranda_aperta:
		return
	var mancano := PackedStringArray()
	if not archivio.chiave:
		mancano.append("the shift supervisor's key")
	if not fusibile:
		mancano.append("a 24 V fuse")
	if not mancano.is_empty():
		mixer.suona("ui_indietro", lampada_quadro.global_position, -9)
		messaggio("The release panel needs %s." % " and ".join(mancano))
		return
	fusibile = false
	hud.rimuovi_oggetto("fusibile")
	hud.rimuovi_oggetto("chiave")
	_apri_serranda()
	messaggio("Key turned, fuse seated. The main shutter rolls up — and it stays up, years from now.")


func _apri_serranda() -> void:
	if serranda_aperta:
		return
	serranda_aperta = true
	lampada_quadro.material_override = a.luce_fredda
	mixer.suona("ui_clic")
	create_tween().tween_property(serranda, "position:y", 4.78, 1.30).set_trans(Tween.TRANS_SINE)


func _ascolta() -> void:
	nastro = true
	archivio.nastro = true
	hud.aggiungi_oggetto("nastro", "Attempt 04 recording")
	if riproduzione.stream and not riproduzione.playing:
		riproduzione.play()
	documento.mostra_documento("Attempt 04", ARCHIVIO.NASTRO, "trascrizione")


func _azione_uscita() -> String:
	if deposito_terminato:
		return ""
	return "Unlock fire exit" if archivio.chiave_uscita else "Check fire-exit interlock"


## L'uscita antincendio: nel Prima è incatenata per il lockdown; nel Dopo la catena è marcita
## ma l'interblocco resta armato finché non si usa la chiave del guardiano (Bonded Store C).
func _esci_deposito() -> void:
	if epoca == PRIMA:
		messaggio("The fire exit is chained shut for the transfer lockdown. In AFTER the chain has rusted through.")
		return
	if not archivio.chiave_uscita:
		archivio.uscita_vista = true
		messaggio("The fire-exit interlock is still armed. It takes the guard's override key, kept in the Bonded Store C issue locker.")
		return
	deposito_terminato = true
	punto_uscita.collision_layer = 0
	indicatore_uscita.material_override = a.luce_fredda
	mixer.suona("ui_clic", uscita.global_position, -2)
	create_tween().tween_property(uscita, "rotation:y", deg_to_rad(96), .62).set_trans(Tween.TRANS_SINE).set_delay(.25)
	var uscita := {"epoca": epoca, "salute": salute, "kit": vita.kit,
			"colpi": giocatore.arma.colpi, "riserva": giocatore.arma.riserva,
			"attempt_recording": archivio.nastro,
			"next_objective": PROSSIMO_OBIETTIVO}
	uscita.merge(stato_extra())
	completato.emit(uscita)
	# Senza un raccordo che ascolta (il gioco di oggi): nero e dritti nella Fase 3.
	if completato.get_connections().is_empty():
		_fine_capitolo()


## Fine della Fase 2: si apre la porta antincendio, nero e si entra subito nella Fase 3 (Calder Square, la
## città dietro il deposito) con vita, kit e munizioni di adesso, senza schermate in mezzo.
func _fine_capitolo() -> void:
	await get_tree().create_timer(.9).timeout
	sottotitoli.obiettivo("")
	sottotitoli.interrompi()
	attivo = false
	pausa.abilitata = false
	if mixer:
		mixer.attenua_ambiente(-14.0, 1.4)
	# Si aspetta il tempo, non il tween: un'altra dissolvenza potrebbe interromperlo.
	hud_vita.nero(1.4)
	await get_tree().create_timer(1.5).timeout
	_alla_fase3()


## La Fase 3 parte con lo stato con cui si esce dal deposito (configura_ingresso, prima di add_child).
func _alla_fase3() -> void:
	var stato_uscita := {"dal_deposito": true, "epoca": DOPO, "salute": vita.punti, "kit": vita.kit,
			"colpi": giocatore.arma.colpi, "riserva": giocatore.arma.riserva}
	stato_uscita.merge(stato_extra())
	var citta: Node = load(UI.SCENA_FASE3).instantiate()
	citta.configura_ingresso(stato_uscita)
	var albero := get_tree()
	albero.root.add_child(citta)
	albero.current_scene = citta
	queue_free()


## La riserva del guardiano, con la combinazione 2 / 1 / 3, è nel caveau del Bonded Store C,
## contro la parete nord accanto alla scrivania del magazziniere. Nel Prima è aperta e vuota;
## nel Dopo è chiusa e dentro c'è il fucile a pompa lasciato dal tentativo 04.
func _puzzle_cassaforte() -> void:
	var base := RISERVA
	var q := func(dx: float, y: float, dz: float) -> Vector3: return base + Vector3(dx, y, dz)
	a.bifase("lockbox", base, 0, Vector3.ZERO)
	# Le collisioni seguono il telaio e lasciano libero il vano della riserva.
	for dx in [-.893, .893]:
		var c: Vector3 = q.call(dx, .60, 0)
		a.blocco(c.x, c.y, c.z, .12, 1.20, .65, null)
	for y in [.22, 1.21]:
		a.blocco(base.x, y, base.z, 1.90, .11, .69, null)
	a.blocco(base.x, .67, base.z - .285, 1.76, 1.08, .08, null)
	var targa_riserva: Vector3 = q.call(0, 1.375, -.005)
	a.blocco(targa_riserva.x, targa_riserva.y, targa_riserva.z, .72, .22, .065, a.acciaio, COMUNE, false)
	for dx in [-.27, .27]:
		var c: Vector3 = q.call(dx, 1.280, -.02)
		a.blocco(c.x, c.y, c.z, .11, .030, .147, a.acciaio, COMUNE, false)
	a.grafica("reserve", targa_riserva + Vector3(0, 0, .036), 0, Vector2(.64, .201))
	# Le lamelle della serranda: nel Prima sono già alzate (riserva aperta e vuota).
	varco_riserva = a.blocco(base.x, .56, base.z + .34, 1.37, .57, .058, null, DOPO).get_child(0)
	for i in 7:
		var lamella: Node3D = a.modello("reserve_hatch", q.call(0, BASE_LAMELLA + PASSO_LAMELLA * i, .34), 0, DOPO)
		lamelle_riserva.append(lamella)
	for dx in [-.69, .69]:
		var c: Vector3 = q.call(dx, .56, .376)
		a.blocco(c.x, c.y, c.z, .027, .568, .029, a.acciaio, COMUNE, false)
	var traversa: Vector3 = q.call(0, .863, .362)
	a.blocco(traversa.x, traversa.y, traversa.z, 1.42, .046, .095, a.acciaio, COMUNE, false)
	_prepara_luce_riserva()
	var spia: Vector3 = q.call(0, 1.118, .341)
	a.blocco(spia.x, spia.y, spia.z, .196, .056, .110, a.gomma, COMUNE, false)
	lampada_riserva = a.lampadina(Color("#b19a6a"))
	a.blocco(spia.x, spia.y, spia.z + .051, .141, .022, .019, lampada_riserva, COMUNE, false)
	for i in 3:
		var p: Vector3 = q.call(-.45 + i * .45, .99, .38)
		a.blocco(p.x, p.y, p.z, .27, .16, .083, a.acciaio, COMUNE, false)
		var faccia := Node3D.new()
		faccia.position = p + Vector3(0, 0, .045)
		add_child(faccia)
		a.blocco(p.x, p.y, p.z + .045, .213, .133, .052, a.gomma, COMUNE, false).reparent(faccia)
		a.insegna(str(i + 1), p + Vector3(0, 0, .074), 0, .0079, Color("#f4cf97"), COMUNE).reparent(faccia)
		facce_riserva.append(faccia)
		var numero := i + 1
		var tasto := usabile(p + Vector3(0, 0, .106), Vector3(.32, .23, .10), DOPO,
				func(): return "" if armadietto_aperto else "Press %d" % numero, _premi.bind(numero))
		tasto.add_to_group("deposito_combinazione")
	# Nel Prima la riserva è aperta: luce accesa nel vano vuoto e nessun tasto da premere.
	var luce_prima := OmniLight3D.new()
	luce_prima.position = q.call(0, .777, .083)
	luce_prima.light_color = Color("#e5bc80")
	luce_prima.light_energy = .72
	luce_prima.omni_range = .93
	luce_prima.omni_attenuation = 1.28
	add_child(luce_prima)
	_strato(luce_prima, PRIMA)
	a.blocco(base.x, .832, base.z + .083, .34, .027, .076, a.gomma, PRIMA, false)
	a.blocco(base.x, .814, base.z + .083, .258, .014, .031, a.lampadina(Color("#e1b87c")), PRIMA, false)
	usabile(q.call(0, .5, .45), Vector3(1.2, .5, .3), PRIMA,
			func(): return "Look inside the reserve",
			func(): messaggio("The reserve stands open and empty. At 05:58 nobody has left anything here yet."))
	_fucile_nella_riserva()


## Il fucile a pompa e le sue cartucce sul ripiano della riserva, solo nel Dopo.
func _fucile_nella_riserva() -> void:
	var ripiano := RISERVA + Vector3(0, .285, .02)
	var modello: Node3D = (load("res://Game/Modelli/Fucile_Pompa/Fucile_Pompa_M07.glb") as PackedScene).instantiate()
	preload("res://Game/Nucleo/resa/evidenza.gd").applica(modello)
	add_child(modello)
	# Disteso sul ripiano, canna verso est, appoggiato sul fianco.
	modello.position = ripiano + Vector3(.08, .035, 0)
	modello.rotation_degrees = Vector3(0, -90, 90)
	_strato(modello, DOPO)
	var scatola := ph("ammo_box", ripiano + Vector3(-.52, 0, .02), 12, DOPO)
	var limiti := _aabb_locale(scatola)
	var fattore := .2 / maxf(limiti.size.x, maxf(limiti.size.y, limiti.size.z))
	scatola.scale = Vector3.ONE * fattore
	scatola.position.y = ripiano.y - limiti.position.y * fattore
	modello_fucile = modello
	scatola_fucile = scatola
	punto_fucile = usabile(ripiano + Vector3(0, .2, .25), Vector3(1.3, .4, .45), DOPO,
			func(): return "" if archivio.fucile or not armadietto_aperto else "Take the M-07 shotgun",
			func():
				if archivio.fucile:
					return
				punto_fucile.collision_layer = 0
				modello.hide()
				scatola.hide()
				archivio.fucile = true
				mixer.suona("raccogli")
				# Le cartucce trovate prima del fucile (Spedizioni, Stoccaggio E) restano: si sommano alla scatola.
				giocatore.arma.prendi_fucile(4, 8 + int(giocatore.arma.fucile.riserva))
				_guadagni["fucile"] = true
				hud.aggiungi_oggetto("fucile", "M-07 pump shotgun")
				messaggio("Attempt 04's M-07 and a box of shells. [1] pistol, [2] shotgun — or [X] to switch."))
	punto_fucile.collision_layer = 0


## Pallet Storage E: dove un tempo c'era la riserva restano scorte sparse e il biglietto
## del tentativo 05 con la combinazione.
func _scorte_stoccaggio() -> void:
	var valigetta := Vector3(25.2, 0, -28.1)
	var cassa: Node3D = a._appoggiato("field_case", valigetta, -18, DOPO, .62)
	var alto: float = _aabb_locale(cassa).size.y * cassa.scale.y
	a.blocco(valigetta.x, alto + .003, valigetta.z, .15, .004, .21, _mat(Color("#cbbd96"), .97), DOPO, false).rotation_degrees.y = 12
	_richiamo(valigetta + Vector3(0, alto + .4, 0), DOPO, Color("#ffd59a"), .35, 1.8)
	punto_ordine_riserva = usabile(valigetta + Vector3(0, alto + .1, 0), Vector3(.7, .4, .6), DOPO,
			func(): return "Read the note on the case",
			func():
				archivio.ordine_riserva = true
				documento.mostra_documento("Attempt 05 / note on a field case", ARCHIVIO.ORDINE_RISERVA))
	_risorsa(Vector3(24.1, 0, -27.6), DOPO, 8, 0)
	_risorsa(Vector3(26.3, 0, -28.7), DOPO, 0, 30)
	_risorsa(Vector3(25.9, 0, -27.2), DOPO, 0, 0, false, Callable(), 4)
	_risorsa(Vector3(23.6, 0, -29.3), PRIMA, 6, 0)
	_risorsa(Vector3(26.8, 0, -27.5), PRIMA, 0, 25)


func _prepara_luce_riserva() -> void:
	var p := RISERVA + Vector3(0, .832, .083)
	a.blocco(p.x,p.y,p.z,.34,.027,.076,a.gomma,DOPO,false)
	a.blocco(p.x,p.y-.018,p.z,.258,.014,.031,a.lampadina(Color("#e1b87c")),DOPO,false)
	luce_vano_riserva = OmniLight3D.new()
	luce_vano_riserva.position = p + Vector3(0,-.055,.012)
	luce_vano_riserva.light_color = Color("#e5bc80")
	luce_vano_riserva.light_energy = 0.0
	luce_vano_riserva.omni_range = .93
	luce_vano_riserva.omni_attenuation = 1.28
	luce_vano_riserva.hide()
	add_child(luce_vano_riserva)
	_strato(luce_vano_riserva,DOPO)


func _premi(numero: int) -> void:
	if armadietto_aperto:
		return
	_anima_tasto_riserva(numero - 1)
	sequenza.append(numero)
	if numero != CODICE[sequenza.size() - 1]:
		sequenza.clear()
		_riscontro_riserva(Color("#d87c5d"), true)
		return
	if sequenza.size() != CODICE.size():
		_riscontro_riserva(Color("#e6bc71"), true)
		return
	armadietto_aperto = true
	_riscontro_riserva(Color("#76d1ac"), false)
	for tasto: Area3D in get_tree().get_nodes_in_group("deposito_combinazione"):
		if tasto.get_parent() == self:
			tasto.collision_layer = 0
	var moto := create_tween().set_trans(Tween.TRANS_SINE)
	moto.tween_method(_solleva_riserva,0.0,.61,.58)
	moto.tween_callback(_libera_riserva)


func _anima_tasto_riserva(indice: int) -> void:
	var faccia := facce_riserva[indice]
	var riposo := RISERVA.z + .425
	if tween_riserva[indice]:
		tween_riserva[indice].kill()
	var moto := create_tween().set_trans(Tween.TRANS_QUAD)
	moto.tween_property(faccia,"position:z",riposo-.019,.055)
	moto.tween_property(faccia,"position:z",riposo,.115).set_delay(.035)
	tween_riserva[indice] = moto
	mixer.suona("ui_clic", faccia.global_position, -5)


func _riscontro_riserva(colore: Color, momentaneo: bool) -> void:
	if stato_riserva:
		stato_riserva.kill()
	lampada_riserva.albedo_color = colore
	lampada_riserva.emission = colore
	if momentaneo:
		stato_riserva = create_tween().set_parallel()
		stato_riserva.tween_property(lampada_riserva,"albedo_color",Color("#b19a6a"),.22).set_delay(.18)
		stato_riserva.tween_property(lampada_riserva,"emission",Color("#b19a6a"),.22).set_delay(.18)


func _solleva_riserva(spostamento: float) -> void:
	corsa_riserva = spostamento
	for i in lamelle_riserva.size():
		var lamella := lamelle_riserva[i]
		lamella.position.y = BASE_LAMELLA + PASSO_LAMELLA * i + spostamento
		lamella.visible = lamella.position.y < .925


func _libera_riserva() -> void:
	for lamella in lamelle_riserva:
		lamella.hide()
	varco_riserva.set_deferred("disabled",true)
	luce_vano_riserva.show()
	create_tween().tween_property(luce_vano_riserva,"light_energy",.72,.26).set_trans(Tween.TRANS_SINE)
	punto_fucile.collision_layer = 64 << DOPO
	messaggio("Reserve unlocked. Attempt 04 left a shotgun inside.")


func _allestisci_risorse() -> void:
	# Scorte lungo il percorso: munizioni prima degli scontri, medicazioni dopo. Poche (24/11): le creature
	# reggono più colpi e i proiettili vanno cercati, non avanzano.
	_risorsa(Vector3(-3.37, 0, 3.81), COMUNE, 5, 0)
	_risorsa(Vector3(34.6, 0, 9.6), PRIMA, 0, 25)
	_risorsa(Vector3(4.2, 0, -12.15), DOPO, 7, 30)
	_risorsa(Vector3(10.1, 0, -15.16), DOPO, 6, 0)
	_risorsa(Vector3(-3.6, 2.52, -17.4), PRIMA, 4, 0)
	# Il cassetto della cabina: un caricatore e il biglietto del tentativo 04.
	_risorsa(Vector3(-8.88, .69, -23.02), DOPO, 6, 0, true, func():
		archivio.nota_cassetto = true
		documento.mostra_documento("Attempt 04 / note in the drawer", ARCHIVIO.NOTA_CASSETTO))
	_risorsa(Vector3(24.1, 0, -20.8), DOPO, 5, 0)
	_risorsa(Vector3(31.5, 0, -29.6), PRIMA, 0, 30)
	_risorsa(Vector3(6.4, 0, -43.0), DOPO, 4, 35)
	_risorsa(Vector3(14.6, 0, -39.4), DOPO, 8, 30)


## Scorta raccoglibile: munizioni (cassetta), medicazioni (valigetta) o un cassetto.
func _risorsa(p: Vector3, ep: int, munizioni: int, cura: int, cassetto := false, all_apertura := Callable(),
		cartucce := 0) -> Area3D:
	var oggetto: Node3D
	if cassetto:
		oggetto = a.modello("drawer",p,0,ep)
	else:
		# `p` è il punto d'appoggio: la base dell'oggetto poggia esattamente lì.
		oggetto = ph("medical_box" if cura > 0 else "ammo_box", p, p.x * 37.0, ep)
		var limiti := _aabb_locale(oggetto)
		# Un poco più grandi del vero: al buio e da lontano si devono riconoscere.
		var fattore := (.5 if cura > 0 else .42) / maxf(limiti.size.x, maxf(limiti.size.y, limiti.size.z))
		oggetto.scale = Vector3.ONE * fattore
		var c := limiti.get_center()
		oggetto.position = p - (Vector3(c.x, limiti.position.y, c.z) * fattore).rotated(Vector3.UP, oggetto.rotation.y)
		var ombra: MeshInstance3D = a._appoggio(p, Vector2(limiti.size.x, limiti.size.z) * fattore, rad_to_deg(oggetto.rotation.y), ep)
		ombra.reparent(oggetto)
	var salvata := [false]
	var area_risorsa := [null]
	var indice := _rimetti_presa.size()
	# Presa da un salvataggio: sparisce (o il cassetto resta aperto) senza dare di nuovo il contenuto.
	_rimetti_presa.append(func() -> void:
		salvata[0] = true
		area_risorsa[0].collision_layer = 0
		if cassetto:
			oggetto.position.z = p.z + .24
		else:
			oggetto.hide()
			FISICA_OGGETTI.spegni(oggetto))
	area_risorsa[0] = usabile(p + Vector3.UP * (.15 if cassetto else .2), Vector3(.57, .50, .54), ep,
			func():
				if salvata[0]:
					return ""
				return "Open drawer" if cassetto else ("Take shells" if cartucce > 0 else "Take supplies"),
			func():
				salvata[0] = true
				area_risorsa[0].collision_layer = 0
				risorse_prese.append(indice)
				if cassetto:
					create_tween().tween_property(oggetto, "position:z", p.z + .24, .27)
				else:
					oggetto.hide()
					FISICA_OGGETTI.spegni(oggetto)
				rifornisci(munizioni, 1 if cura > 0 else 0)
				if cartucce > 0:
					giocatore.arma.aggiungi_cartucce(cartucce)
					_guadagni["cartucce"] = int(_guadagni.get("cartucce", 0)) + cartucce
					messaggio("+%d shells" % cartucce)
				mixer.suona("raccogli")
				if all_apertura.is_valid():
					all_apertura.call())
	if not cassetto:
		FISICA_OGGETTI.rendi_fisico(self, oggetto, area_risorsa[0], ep, .9)
	return area_risorsa[0]


## Il nido nel Bonded Store, nel Dopo (Game/Nucleo/infezione/infezione.gd): uova sul pavimento a sud, tra
## il soffitto crollato e la scrivania del magazziniere, lontano dalla ronda delle Nidiata (z -46,4) e
## dalla scala del ballatoio; carne e fili dal soffitto, le liane appese infette. Dopo
## un paio di frame di fisica: la carne si appoggia alle superfici vere con dei raggi.
var infezione: RefCounted
func _semina_infezione() -> void:
	for i in 2:
		await get_tree().physics_frame
	var inf := INFEZIONE.new(self, self, DOPO, 4801)
	var nido := to_global(Vector3(31.4, 0, -49.1))
	inf.nido(nido, .75, 5, [], inf.soffitto(nido))
	inf.chiazza(to_global(Vector3(26.2, 0, -47.6)), Vector3.UP, 2.2)
	inf.chiazza(to_global(Vector3(29.4, 0, -48.6)), Vector3.UP, 2.6)
	var sopra := to_global(Vector3(28.4, 0, -44.4))
	var y_soffitto := inf.soffitto(sopra)
	if y_soffitto != INF:
		inf.filamenti(sopra, y_soffitto, 6, 1.6)
		inf.organo(Vector3(sopra.x, y_soffitto, sopra.z), Vector3.DOWN, .5)
	inf.contagia(self, to_global(Vector3(28.4, 2.0, -44.4)), 5.5)
	inf.tana(to_global(Vector3(27.4, 0, -47.8)), Vector3.UP, 2.0)
	inf.tana(to_global(Vector3(32.6, 0, -45.2)), Vector3.UP, 1.5)
	# La diffusione (Game/Nucleo/infezione/infezione.gd): tutto il capannone un poco, le spedizioni di più,
	# la cella del nido presa. L'arrivo del camion resta pulito.
	var o := to_global(Vector3.ZERO)
	var pulito := [[o + CAMION_POSTO, 6.0], [nido, 1.6]]
	inf.diffondi(AABB(o + Vector3(-19.0, 0, -51.0), Vector3(56.0, 5.0, 65.0)), .03, pulito)
	inf.diffondi(AABB(o + Vector3(-12.0, 0, -50.0), Vector3(30.0, 4.5, 29.0)), .07, pulito)
	# Le corsie di Stoccaggio E, attorno alla riserva.
	inf.diffondi(AABB(o + Vector3(20.0, 0, -33.6), Vector3(15.0, 4.5, 23.5)), .08, pulito)
	inf.diffondi(AABB(o + Vector3(18.6, 0, -50.0), Vector3(17.6, 4.2, 12.0)), .2, pulito)
	infezione = inf


func _popola() -> void:
	# 1. Il primo incontro: una creatura ferita che si nutre, isolata oltre il passaggio staff.
	var prima := _crea_nemico("ferita", [Vector3(31.8, .05, -11.9), Vector3(33.1, .05, -12.6)],
			Rect2(28.0, -17.0, 8.3, 10.0), 2.4)
	prima.rendi_quieta()
	# 2. La pattuglia delle corsie di Stoccaggio E, attorno alla riserva.
	_crea_nemico("base", [Vector3(26.55, .05, -23.75), Vector3(25.6, .05, -14.1),
			Vector3(24.6, .05, -20.1)], Rect2(20.0, -33.6, 15.0, 23.5), 3.0)
	# 3. La baia di carico e la scala ovest, la via del Dopo verso lo sblocco manuale.
	var scala := Rect2(-5.3, -19.0, 9.3, 9.7)
	var baia := Rect2(.15, -24.15, 16.1, 14.15)
	_crea_nemico("base", [Vector3(-2, .05, -15), Vector3(1.2, .05, -11.1), Vector3(-1.6, .05, -12.0)], scala, 3.0)
	_crea_nemico("ferita", [Vector3(6.4, .05, -12.5), Vector3(5.1, .05, -17.0), Vector3(8.6, .05, -16.8)], baia, 3.12)
	_crea_nemico("base", [Vector3(11.6, .05, -12.7), Vector3(14.8, .05, -12.4), Vector3(14.8, .05, -17.4)], baia, 3.25)
	_crea_nemico("base", [Vector3(7.9, .05, -23.0), Vector3(10.75, .05, -22.1), Vector3(9.8, .05, -18.0)], baia, 3.02)
	# 4. Il guardiano del fondo dell'Archivio D2.
	ala.popola()
	# 5. Il nido nel Bonded Store.
	cella.popola()
	# 6. Agguato (Fase1/mostri/agguato.gd): prese le scorte della riserva, nel Dopo, una creatura si lascia
	# cadere dal ripiano alto della corsia alle spalle del giocatore.
	var dall_alto := _crea_nemico("base", [Vector3(26.4, .05, -24.6)], Rect2(20.0, -33.6, 15.0, 23.5), 3.0)
	var agguato := AGGUATO.crea(self, dall_alto, "cade", Vector3(25.54, 1.2, -28.0), Vector3(2.4, 2.5, 2.4))
	agguato.condizione = func() -> bool: return epoca == DOPO
	add_child(agguato)


## Creatura della Fase 1 che vive nel Dopo (creatura_deposito.gd): ronda tra `punti`.
func _crea_nemico(variante: String, punti: Array, confini: Rect2, velocita: float) -> CharacterBody3D:
	var avversario: CharacterBody3D = NEMICO.new()
	avversario.prepara_deposito(self, variante, punti, confini, velocita)
	add_child(avversario)
	avversario.collega(self, giocatore)
	avversario.presente(epoca == DOPO)
	nemici.append(avversario)
	return avversario


## Lo sparo si sente: le creature vicine (nel Dopo) si svegliano e vengono a vedere.
func _sparo() -> void:
	if epoca != DOPO:
		return
	var da: Vector3 = giocatore.occhio.global_position
	for corpo in nemici:
		if corpo.e_viva():
			corpo.senti(da)


func ferisci_giocatore(punti: int) -> void:
	if deposito_terminato:
		return
	vita.ferisci(float(punti))


## Munizioni nella riserva e kit medici (tasto H) da una scorta raccolta.
func rifornisci(munizioni: int, kit := 0) -> void:
	if not _ridando:
		_guadagni["munizioni"] = int(_guadagni.get("munizioni", 0)) + maxi(munizioni, 0)
		_guadagni["kit"] = int(_guadagni.get("kit", 0)) + maxi(kit, 0)
	var arma: Node = giocatore.arma
	if munizioni > 0:
		arma.riserva += munizioni
		arma.munizioni_cambiate.emit(arma.colpi, arma.riserva)
	if kit > 0:
		vita.aggiungi_kit(kit)


## Caduta fuori dal mondo o ripresa forzata: si torna all'ultimo punto di ripresa.
func _riparti() -> void:
	if _checkpoint.is_empty():
		salva_checkpoint("ingresso")
		_checkpoint.posizione = to_global(($Ingresso as Marker3D).position)
	ripristina_checkpoint()
	hud.messaggio("You come to again.", 4.0)


func _allestisci_indagine() -> void:
	punto_manifesto = usabile(BANCO_RICEVIMENTO,Vector3(.67,.86,.40),COMUNE,
			func(): return "Read transfer manifest" if epoca == PRIMA else "Check the receiving desk",
			_controlla_banco)

	# Lavagna dei convogli, nel Prima, e registro dei turni della baia 04.
	var lavagna := Vector3(-11.25, 0, -31.4)
	a.accessorio("standing_chalkboard_01", lavagna, 1.7, 90, PRIMA, true)
	blocco(lavagna + Vector3(0, .8, 0), Vector3(.6, 1.6, 1.3), null, PRIMA)
	usabile(lavagna + Vector3(.45, 1.2, 0), Vector3(.3, .8, 1.2), PRIMA,
			func(): return "Read convoy board",
			func(): documento.mostra_documento("Dispatch D / convoy board", ARCHIVIO.BACHECA_CONVOGLI))
	usabile(Vector3(8.25, .98, -22.76), Vector3(.5, .35, .5), PRIMA,
			func(): return "Read bay roster",
			func(): documento.mostra_documento("Bay 04 / shift roster", ARCHIVIO.TURNI_BAIA))


	var varco := Vector3(18.1,1.48,-32.05)
	porta_servizio = blocco(varco,Vector3(.24,2.96,2.78),null)
	porta_servizio.set_meta("mobile", true)
	for e in [PRIMA,DOPO]:
		a.modello("shutter",varco,90,e,Vector3(.627,1,1)).reparent(porta_servizio)
	var leva := Vector3(17.67,1.25,-33.71)
	a.blocco(17.82,1.25,-33.71,.19,.47,.34,a.acciaio,COMUNE,false)
	a.bifase("service_box",leva,-90,Vector3.ZERO,Vector3(.55,.55,.60))
	a.targa("SERVICE RETURN",Vector3(17.868,leva.y + .55,leva.z),-90,Vector2(.56,.103))
	punto_scorciatoia = usabile(leva+Vector3(-.24,0,0),Vector3(.22,.53,.63),COMUNE,
			func(): return "" if archivio.scorciatoia else "Release service return", _apri_scorciatoia)


func _controlla_banco() -> void:
	if epoca == DOPO:
		messaggio("The manifest is gone. Shift to BEFORE [Tab] to find the carbon copy.")
		return
	archivio.manifesto = true
	hud.aggiungi_oggetto("manifesto","Transfer manifest")
	documento.mostra_documento("Transfer manifest",ARCHIVIO.REGISTRO)


func _apri_scorciatoia() -> void:
	if not serranda_aperta:
		messaggio("Main shutter interlock is still armed.")
		return
	archivio.scorciatoia = true
	punto_scorciatoia.collision_layer = 0
	create_tween().tween_property(porta_servizio, "position:y", 4.70, .95).set_trans(Tween.TRANS_SINE)
	messaggio("Service return open.")

# --- Arrivo e lockdown ------------------------------------------------------------------

## Vestibolo del personale. Nel Dopo la porta interna è sepolta dal crollo della pensilina:
## la prima cosa da fare nel capitolo è guardare nel Prima e passarci.
func _allestisci_arrivo() -> void:
	for x in [-3.75, 3.75]:
		a.blocco(x, 1.7, 7.175, .2, 3.4, 5.25, a.intonaco)
	for x in [-2.425, 2.425]:
		a.blocco(x, 1.7, 4.55, 2.85, 3.4, .2, a.intonaco)
	a.blocco(0, 2.95, 4.55, 2.0, .9, .2, a.intonaco)
	# Telaio: luce netta 1,96 × 2,48 m, sporge di 5 cm da entrambe le facce del muro.
	for x in [-1.02, 1.02]:
		a.blocco(x, 1.24, 4.55, .08, 2.48, .30, a.acciaio, COMUNE, false)
	a.blocco(0, 2.52, 4.55, 2.12, .08, .30, a.acciaio, COMUNE, false)
	a.targa("SHIFT CHANGE 06:00\nSTAFF ONLY", Vector3(1.75, 1.62, 4.682), 0, Vector2(1.0, .26), PRIMA)
	# Porta a due ante aperte verso il capannone. Le cerniere stanno sul filo del muro lato
	# capannone (z = 4,45), così le ante girano senza entrare nella muratura.
	for lato in [-1.0, 1.0]:
		_anta(Vector3(lato * .98, 0, 4.34), lato)
	_vestibolo_crollato()
	for i in 4:
		a.blocco(-.9 + i * .6, .008, 6.0, .3, .01, .06, a.arancio, COMUNE, false)


## Anta del vestibolo (cerniera sul filo interno del montante), rifinita su entrambe le facce: il battente del modello con il
## maniglione verso il vestibolo e una seconda copia speculare, sottile, sul retro.
func _anta(cerniera_p: Vector3, lato: float) -> void:
	var cerniera := Node3D.new()
	cerniera.position = cerniera_p
	add_child(cerniera)
	for faccia in [1.0, -1.0]:
		var pezzo: Node3D = a.modello("firedoor", Vector3.ZERO, 0, PRIMA)
		pezzo.reparent(cerniera, false)
		# Il modello è largo 1,38 m con le cerniere sul bordo sinistro (x = -0,69). La copia
		# del retro è speculare rispetto al piano dell'anta: cerniere sullo stesso bordo.
		# Ogni anta è metà luce (0,98 m) e alta 2,46 m: chiusa, batte sul telaio lato
		# capannone (z = 4,40) e incontra l'altra al centro del vano.
		pezzo.scale = Vector3(.7101 * -lato, 1.0293, .5 * faccia)
		pezzo.position = Vector3(-lato * .7101 * .69, 0, .029 * faccia)
		for mi: MeshInstance3D in pezzo.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i).duplicate() as BaseMaterial3D
				if m:
					m.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.set_surface_override_material(i, m)
	# Chiudiporta in testa all'anta, verso il capannone.
	var braccio := a.blocco(0, 2.28, -.08, .5, .05, .05, a.acciaio, PRIMA, false)
	braccio.reparent(cerniera, false)
	braccio.position = Vector3(-lato * .3, 2.28, -.09)
	cerniera.rotation_degrees.y = -95.0 * lato


func _vestibolo_crollato() -> void:
	# La pensilina ha ceduto sul vano: un cumulo basso e largo, schiacciato contro la porta,
	# con il fronte verso il vestibolo e il controsoffitto crollato che lo copre dal capannone.
	blocco(Vector3(0, 1.3, 3.9), Vector3(2.4, 2.6, 1.1), null, DOPO)
	var cumulo: Node3D = a.modello("rubble", Vector3(.08, -.16, 3.72), 3, DOPO, Vector3(1.12, .86, 1.0))
	cumulo.rotation_degrees.x = -5
	cumulo.rotation_degrees.z = 3
	metti("Interior_CeilingFallen_Damp", Vector3(.25, 0, 2.55), 174, Vector3(1.2, 1.1, 1.0), DOPO)
	# Un pezzo di lamiera grecata della pensilina si è piegato nel vano e ne chiude la parte alta.
	var lamiera: Node3D = a.modello("wall", Vector3(.05, 1.6, 3.98), 0, DOPO, Vector3(.36, .32, .9))
	lamiera.rotation_degrees = Vector3(-46, 5, 7)
	# Frammenti scivolati nel vano e sul pavimento del vestibolo, piccoli e radi.
	for f: Array in [[Vector3(.55, -.03, 4.95), 40.0, .42], [Vector3(-.6, -.03, 5.05), 155.0, .36],
			[Vector3(-1.5, -.04, 2.6), -70.0, .75], [Vector3(1.6, -.04, 2.3), 20.0, .62],
			[Vector3(-2.0, -.02, 1.6), 110.0, .45], [Vector3(.6, -.02, 1.35), -15.0, .4]]:
		var pezzo: Node3D = a.modello("rubble_chunk", f[0], f[1], DOPO, Vector3.ONE * f[2])
		pezzo.rotation_degrees.x = fmod(f[1], 7.0)
	a.prop("Vegetation_HangingVines_Mature", Vector3(0, 3.15, 4.8), 0, .8, DOPO)
	a.prop("Vegetation_MossCushion_Mature", Vector3(-1.9, .01, 6.2), 30, .7, DOPO)
	a.prop("Vegetation_SwordFern_Mature", Vector3(2.2, .01, 3.1), 60, .6, DOPO)


## Il trasferimento chiude i reparti dalle 05:30 alle 06:30. Nel Prima i cancelli sono
## sbarrati; nel Dopo sono stati divelti. Si passa solo cambiando epoca sul posto.
func _allestisci_lockdown() -> void:
	_cancello(Vector3(33, 0, -6.36), Vector2(1.96, 2.35), Vector3(35.0, 0, -5.95), 24)
	_cancello(Vector3(-8.555, 2.52, -7.35), Vector2(3.38, 2.2), Vector3.INF, 0)


func _cancello(p: Vector3, misura: Vector2, rottame: Vector3, yaw_rottame: float) -> void:
	a.trasparente(blocco(p + Vector3(0, misura.y * .5, 0), Vector3(misura.x, misura.y, .12), null, PRIMA))
	a.pezzo("lockdown_gate", p, 0, PRIMA, Vector3(misura.x, misura.y, 0))
	if rottame != Vector3.INF:
		var resto: Node3D = a.pezzo("lockdown_gate", rottame, yaw_rottame, DOPO, Vector3(misura.x, misura.y, 0))
		resto.rotation_degrees.z = 11
	for verso in [1.0, -1.0]:
		usabile(p + Vector3(0, 1.1, .3 * verso), Vector3(misura.x * .8, .9, .2), PRIMA,
				func(): return "Check lockdown gate",
				func(): messaggio("Sealed for the transfer until 06:30. In AFTER nobody is left to lock it."))
