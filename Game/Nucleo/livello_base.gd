extends Node3D
## Base dei livelli nuovi (dalla Fase 1 in poi).
##
## Dà a giocatore.gd l'interfaccia che si aspetta dal livello (attivo, L_EPOCA, usa, info_usabile,
## mostra_azione, messaggio, inizia, imposta_epoca, aggiorna_ombre, ambienti), collega HUD, pausa,
## documenti, sottotitoli, vita e checkpoint, e offre i costruttori che Game/Mappa/edifici/cantiere.gd
## chiede al livello (metti, ph, settore7, nota, _strato, collisione_mesh, foglie, _pulito).
##
## Una sottoclasse riempie `_costruisci()` (geometria e logica) e, se ha uno stato proprio,
## `_salva_stato()` / `_ripristina_stato(dati)` per i checkpoint.

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const L_COMUNE := 1
const L_EPOCA := [2, 4]
const L_USABILE := 16
const L_GIOCATORE := 32
## Corpi dei nemici: colpiti dai proiettili, ignorati dal movimento del giocatore.
const L_NEMICI := 512
## Barriere invisibili: fermano solo il giocatore (giocatore.gd), non proiettili, raggi della vista e creature.
const L_BARRIERA := 1 << 13
const ASSET := "res://Overgrown/assets/SM_OC_"

const GIOCATORE := preload("res://Game/giocatore.gd")
const SUONI := preload("res://Game/Audio/suoni.gd")
const UI := preload("res://Game/UI/interfaccia.gd")
const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")
const HUD := preload("res://Game/UI/Hud.tscn")
const PAUSA := preload("res://Game/UI/Pausa.tscn")
const OBIETTIVI := preload("res://Game/UI/obiettivi.gd")
const DOCUMENTO := preload("res://Game/UI/Documento.tscn")
const MATERIALI_SETTORE7 := preload("res://Game/Settore7/materiali.gd")
const MATERIALI_PRIMA := preload("res://Game/Atmosfera/materiali_prima.gd")
const SOTTOTITOLI := preload("res://Game/Nucleo/sottotitoli.gd")
const SALVATAGGIO := preload("res://Game/Nucleo/salvataggio.gd")
const VITA := preload("res://Game/Nucleo/vita.gd")
const HUD_VITA := preload("res://Game/Nucleo/hud_sopravvivenza.gd")
const BANCO := preload("res://Game/Nucleo/banco.gd")
const FISICA_OGGETTI := preload("res://Game/Nucleo/fisica_oggetti.gd")
const ALCOL := "res://Game/Atmosfera/detriti/bleach_bottle/bleach_bottle_1k.gltf"
## Materiali del banco di fortuna (banco.gd): nome inglese per i testi a schermo.
const MATERIALI := {"alcol": "rubbing alcohol", "straccio": "rag", "nastro": "roll of duct tape"}
const EFFETTI := preload("res://Game/Nucleo/effetti_colpo.gd")
const STILE := preload("res://Game/Nucleo/resa/stile_visivo.gd")
const VERSI := preload("res://Game/Nucleo/versi.gd")
const QUALITA := preload("res://Game/Nucleo/resa/qualita.gd")
const ASSESTAMENTO := preload("res://Game/Nucleo/assestamento.gd")
const LANCIABILI := preload("res://Game/Nucleo/lanciabili.gd")

signal checkpoint_salvato(id: String)
signal ripristinato(id: String)
## Costruzione in sottofondo (il passaggio torre → deposito sul camion, Game/Fase1/sequenze/fine_fase.gd):
## il livello entra nell'albero spento e nascosto (niente fisica, niente comandi, niente interfaccia),
## costruisce il mondo a tappe (`_costruisci_a_tappe`) mentre l'altra scena gira, e finisce di prepararsi
## (giocatore, suoni, creature) solo con `attiva()`. `tappa(buio)`: prima di un pezzo pesante (buio vero)
## e dopo (falso), per chi deve nascondere il fermo dell'immagine.
signal tappa(buio: bool)
signal costruito
signal _via
var graduale := false
## Con `graduale`: costruisce tutto subito, senza lasciare frame tra un pezzo e l'altro (quando non c'è un viaggio
## che copre i fermi, per esempio caricando da disco: il livello resta nascosto finché non serve).
var costruzione_immediata := false
## All'avvio i lanciabili passano tre fotogrammi davanti alla camera per scaldare gli shader, coperti dal nero
## d'ingresso. Senza nero (un livello che prende il posto di un altro mentre si cammina) restano fuori: gli
## stessi modelli li ha già scaldati il livello di prima.
var riscalda_lanciabili := true
var _attivato := false
var _costruito_fatto := false

## Epoca iniziale del livello e possibilità di cambiarla (la Fase 1 parte senza shard).
@export var epoca_iniziale := DOPO
@export var cambio_sbloccato := true

var epoca := DOPO
var attivo := true
var iniziato := false
var giocatore: CharacterBody3D
var suoni: Node
var hud: CanvasLayer
var pausa: CanvasLayer
var documento: CanvasLayer
## I versi di Lucius (Game/Nucleo/versi.gd).
var versi: Node
var _usando := false
var sottotitoli: CanvasLayer
var hud_vita: CanvasLayer
var vita: Node
var effetti: Node3D
## Fisica degli arredi: i piani registrano qui ciò che deve cadere e posarsi (Game/Nucleo/assestamento.gd).
var assestamento: Node
## Bottiglie e mattoni da raccogliere e lanciare (Game/Nucleo/lanciabili.gd): i piani li mettono con
## `lanciabili.metti(...)`, il livello chiama `lanciabili.posa_tutti()` a geometria pronta.
var lanciabili: Node3D
## Il banco di fortuna ([B]) e i materiali da raccogliere nel mondo (chiave -> nodo).
var banco: CanvasLayer
## Il menu degli obiettivi (J): Game/UI/obiettivi.gd, legge `tappe()` e `nome_capitolo()`.
var obiettivi: CanvasLayer
var _materiali_nel_mondo := {}
var ambienti: Array[Environment] = []
## Letta da giocatore.aggiorna_ambienti(): i livelli senza bunker la lasciano vuota.
var ambienti_bunker: Array[Environment] = []
var sole: DirectionalLight3D
## Materiali delle foglie animate per nome (cantiere.gd li cerca qui).
var foglie := {}
var cache := {}
var forme_mesh: Dictionary[Mesh, Shape3D] = {}
var materiali_settore7 := MATERIALI_SETTORE7.new()
var usabili := {}
## Stato di gioco (oggetti, porte, nemici...). Viene copiato a ogni checkpoint.
var stato := {}
var _checkpoint := {}
## Si riparte da un salvataggio su disco ("Continue"): le sottoclassi saltano l'introduzione.
var caricando := false
var _in_ripristino := false


func _ready() -> void:
	get_viewport().use_occlusion_culling = true
	get_viewport().mesh_lod_threshold = 1.8
	_registra_input()
	IMPOSTAZIONI.carica()
	epoca = epoca_iniziale
	# "Continue" dal titolo: lo si sa da subito, prima di `_dopo_costruzione()` delle sottoclassi (la Fase 1
	# lì sceglie se far partire l'intro del risveglio: prima partiva anche ricaricando, sotto il salvataggio).
	var da: Dictionary = SALVATAGGIO.da_caricare
	var da_disco: bool = not da.is_empty() and da.get("scena", "") == scene_file_path
	if da_disco:
		SALVATAGGIO.da_caricare = {}
		caricando = true
	_interfaccia()
	effetti = EFFETTI.new()
	effetti.name = "Effetti"
	effetti.add_to_group("pulizia_checkpoint")
	add_child(effetti)
	assestamento = ASSESTAMENTO.new()
	assestamento.name = "Assestamento"
	add_child(assestamento)
	lanciabili = LANCIABILI.new()
	lanciabili.name = "Lanciabili"
	lanciabili.livello = self
	add_child(lanciabili)
	if graduale:
		await _costruisci_in_sottofondo()
	else:
		_costruisci()
	giocatore = GIOCATORE.new()
	giocatore.livello = self
	_prepara_giocatore(giocatore)
	add_child(giocatore)
	IMPOSTAZIONI.segui_camera(giocatore.occhio)
	STILE.applica(self, ambienti)
	giocatore.arma.munizioni_cambiate.connect(func(c: int, r: int) -> void:
		var a: Node = giocatore.arma
		hud_vita.imposta_colpi(a.pistola_presente or a.fucile_presente(), c, r)
		hud_vita.imposta_arma(("M07 SHOTGUN" if a.attiva == &"fucile" else "MAKAROV") if a.fucile_presente() else ""))
	suoni = SUONI.new()
	add_child(suoni)
	suoni.collega(self, giocatore)
	suoni.rileva_interno = false
	suoni.collega_interfaccia(pausa)
	documento.aperto.connect(func() -> void: suoni.suona("documento_apri"))
	documento.chiuso.connect(func() -> void: suoni.suona("documento_chiudi"))
	vita = VITA.new()
	vita.name = "Vita"
	add_child(vita)
	vita.collega(self, hud_vita)
	vita.morto.connect(_alla_morte)
	versi = VERSI.new()
	versi.name = "Versi"
	versi.livello = self
	add_child(versi)
	vita.ferito.connect(versi.ferito)
	vita.morto.connect(func() -> void: versi.di("ahhh", 1.0, true))
	documento.aperto.connect(func() -> void: versi.di("mh", .4))
	giocatore.arma.a_vuoto.connect(func() -> void: versi.di("shit", .6))
	if hud.has_signal("oggetto_aggiunto"):
		hud.oggetto_aggiunto.connect(func(_id: String) -> void: versi.di("got_it"))
		hud.messaggio_mostrato.connect(func(testo: String) -> void:
			if _usando:
				versi.dopo_un_uso(testo))
	var torcia_viva: Node = preload("res://Game/Nucleo/resa/torcia_viva.gd").new()
	torcia_viva.name = "TorciaViva"
	torcia_viva.torcia = giocatore.torcia
	add_child(torcia_viva)
	vita.ferito.connect(func(_p: float) -> void: torcia_viva.scossa())
	imposta_epoca(epoca)
	_dopo_costruzione()
	if riscalda_lanciabili:
		lanciabili.riscalda.call_deferred()
	_regole_globali()
	# Impostazioni grafiche (menu GRAPHICS): ora e a ogni cambio, finché il livello esiste.
	QUALITA.applica(self)
	var al_cambio := func(chiave: String, _v: Variant) -> void:
		if chiave in IMPOSTAZIONI.GRAFICA:
			QUALITA.applica(self)
	IMPOSTAZIONI.avvisi().cambiata.connect(al_cambio)
	tree_exiting.connect(func() -> void:
		if IMPOSTAZIONI.avvisi().cambiata.is_connected(al_cambio):
			IMPOSTAZIONI.avvisi().cambiata.disconnect(al_cambio))
	# Il rallentatore (il salto finale della torre) non sopravvive al livello: tornando al titolo dalla pausa
	# a metà salto, titolo e partita dopo andavano al 22% della velocità.
	tree_exiting.connect(func() -> void: Engine.time_scale = 1.0)
	salva_checkpoint("inizio")
	if OS.has_feature("web"):
		_scalda_web.call_deferred()
		# Nel browser solo le luci vicine restano nel disegno: se no la torcia non illumina (luci_web.gd).
		var luci: Node = preload("res://Game/Nucleo/resa/luci_web.gd").new()
		luci.name = "LuciWeb"
		luci.livello = self
		add_child(luci)
	# "Continue" dal titolo: il checkpoint salvato su disco per questa scena.
	if da_disco:
		_carica_da_disco.call_deferred(da.checkpoint)


## Nel browser: i primi fotogrammi compilano gli shader (la pagina si ferma). Intanto, sotto il nero d'ingresso,
## si accende la torcia per tre fotogrammi, così la sua variante si compila adesso e non al primo uso; poi
## sparisce l'avviso HTML del caricamento (avviso_web.gd).
func _scalda_web() -> void:
	var torcia: Light3D = giocatore.torcia if giocatore else null
	var accesa := torcia.visible if torcia else false
	if torcia:
		torcia.visible = true
	for i in 3:
		await RenderingServer.frame_post_draw
	if is_instance_valid(torcia):
		torcia.visible = accesa
	for i in 4:
		await RenderingServer.frame_post_draw
	preload("res://Game/Nucleo/resa/avviso_web.gd").nascondi()


## Riparte dal checkpoint letto da disco, a livello costruito (dopo il _ready delle sottoclassi).
func _carica_da_disco(checkpoint: Dictionary) -> void:
	await get_tree().process_frame
	_checkpoint = checkpoint
	ripristina_checkpoint()


## Regole valide per tutto ciò che c'è e per ciò che arriva dopo (spari, effetti, sequenze):
## - le particelle (pioggia, polvere, gocce, schegge) non proiettano ombre: si muovono sempre, e un
##   oggetto in movimento con ombra costringe ogni luce vicina a ridisegnare la sua mappa d'ombra a
##   ogni fotogramma (misurato: 5.100 chiamate di disegno contro 700 nel corridoio del 31);
## - ogni luce, tranne la torcia, illumina anche il corpo del giocatore (strato L_CORPO).
func _regole_globali() -> void:
	for n in find_children("*", "", true, false):
		_regola(n)
	get_tree().node_added.connect(_regola)


func _regola(n: Node) -> void:
	# Le creature: si sveglia vicino («Ohw»), muore («So close», «They're so annoying»).
	if versi and n is CharacterBody3D and n.has_signal("sveglia") and n.has_signal("morta") and is_ancestor_of(n):
		var c := n as CharacterBody3D
		if not c.is_connected("sveglia", versi.creatura_sveglia):
			c.connect("sveglia", versi.creatura_sveglia.bind(c))
			c.connect("morta", versi.creatura_morta)
	if n is GPUParticles3D or n is CPUParticles3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif n is Light3D and giocatore and n != giocatore.torcia:
		(n as Light3D).light_cull_mask |= GIOCATORE.L_CORPO
	elif n is MeshInstance3D:
		# Le geometrie si valutano un fotogramma dopo: spesso un oggetto si aggiunge e poi si sposta o si scala.
		_da_limitare.append(n)
		if not _limiti_previsti:
			_limiti_previsti = true
			_limita_distanze.call_deferred()


## Le distanze di disegno, in base alla grandezza (diagonale del riquadro nel mondo). Misurato nella Città: 4.000
## geometrie visibili, 3.200 con ombra, 1.450 senza limite di distanza, 12 milioni di triangoli (scansioni
## PolyHaven da 10-18.000 triangoli per una scatola o un sasso, creature animate da 67.000 a 90 m). Un oggetto
## piccolo e lontano costa una chiamata di disegno (più la sua ombra in ogni cascata) per pochi pixel.
## Non si toccano i limiti già messi a mano, né quello che appartiene al giocatore o al gruppo "sempre_visibile".
const LIMITI_DISTANZA := [[0.5, 30.0], [1.5, 55.0], [4.0, 95.0], [10.0, 170.0]]
## Sotto questa grandezza l'ombra non si vede, ma costa un disegno in più per cascata.
const SENZA_OMBRA_SOTTO := 0.8
## Creature e personaggi animati (mesh con scheletro): il LOD automatico non li riduce mai.
const LIMITE_ANIMATI := 80.0
var _da_limitare: Array[MeshInstance3D] = []
var _limiti_previsti := false


func _limita_distanze() -> void:
	_limiti_previsti = false
	var lista := _da_limitare
	_da_limitare = []
	for m in lista:
		if not is_instance_valid(m) or not m.is_inside_tree() or m.mesh == null:
			continue
		if m.visibility_range_end > 0.0 or m.visibility_range_begin > 0.0 or m.is_in_group("sempre_visibile"):
			continue
		if m.get_viewport() != get_viewport() or (giocatore and giocatore.is_ancestor_of(m)):
			continue
		var fine := 0.0
		if m.skin != null:
			fine = LIMITE_ANIMATI
		else:
			var diagonale := (m.global_transform * m.get_aabb()).size.length()
			if diagonale < SENZA_OMBRA_SOTTO:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for soglia: Array in LIMITI_DISTANZA:
				if diagonale < soglia[0]:
					fine = soglia[1]
					break
		if fine > 0.0:
			m.visibility_range_end = fine
			m.visibility_range_end_margin = fine * 0.1


## Da riempire: geometria, oggetti, sequenze. Il giocatore non esiste ancora.
func _costruisci() -> void:
	pass


## Da riempire: impostazioni del giocatore prima di entrare nella scena (posizione, pistola...).
func _prepara_giocatore(_g: CharacterBody3D) -> void:
	pass


## Da riempire: tutto ciò che vuole il giocatore già pronto (sequenze, nemici, test).
func _dopo_costruzione() -> void:
	pass


## I comandi e i loro tasti (anche quelli cambiati nel menu): Game/UI/impostazioni.gd, COMANDI.
func _registra_input() -> void:
	IMPOSTAZIONI.registra_tasti()


func _interfaccia() -> void:
	hud = HUD.instantiate()
	hud.livello = self
	add_child(hud)
	pausa = PAUSA.instantiate()
	add_child(pausa)
	documento = DOCUMENTO.instantiate()
	documento.blocca = self
	add_child(documento)
	sottotitoli = SOTTOTITOLI.new()
	add_child(sottotitoli)
	hud_vita = HUD_VITA.new()
	add_child(hud_vita)
	banco = BANCO.new()
	banco.livello = self
	add_child(banco)
	obiettivi = OBIETTIVI.new()
	obiettivi.livello = self
	add_child(obiettivi)
	ripristinato.connect(func(_id: String) -> void: _rinfresca_materiali())


# --- Menu degli obiettivi (UI/obiettivi.gd) ------------------------------------------

## Da riempire: le tappe del capitolo in ordine, [[testo, fatta], ...]. Il menu mostra le fatte e la
## prima non fatta; le altre restano nascoste.
func tappe() -> Array:
	return []


func nome_capitolo() -> String:
	return ""


## Da riempire se il capitolo ha un fascicolo da rileggere: [titolo, testo].
func fascicolo() -> Array:
	return []


# --- Interfaccia richiesta da giocatore.gd ------------------------------------------

func inizia() -> void:
	iniziato = true


## Un rumore a `punto` che si sente fino a `raggio` metri (oggetto lanciato, colluttazione): le creature
## che lo sentono vanno a vedere (mostro.senti_rumore). Torna quante ci vanno.
func rumore(punto: Vector3, raggio: float) -> int:
	var n := 0
	for m in get_tree().get_nodes_in_group("creature"):
		if not is_instance_valid(m) or not m.is_inside_tree() or not m.visible \
				or m.process_mode == Node.PROCESS_MODE_DISABLED or not m.has_method("senti_rumore"):
			continue
		if m.senti_rumore(punto, raggio):
			n += 1
	return n


func messaggio(testo: String) -> void:
	hud.messaggio(testo)


func mostra_azione(testo: String) -> void:
	hud.mostra_azione("" if documento.e_aperto else testo)


func mostra_nota(titolo: String, testo: String, tipo := "") -> void:
	if tipo == "":
		var t := titolo.to_lower()
		tipo = "trascrizione" if ("recording" in t or "radio" in t or "tape" in t) \
				else ("nota" if ("note" in t or "scribbled" in t or "diary" in t) else "registro")
	documento.mostra_documento(titolo, testo, tipo)


func imposta_epoca(e: int) -> void:
	epoca = e
	giocatore.imposta_epoca(e)
	giocatore.aggiorna_ambienti(ambienti)
	aggiorna_ombre(giocatore.lente_rect.visible)
	hud.imposta_epoca(e)


func aggiorna_ombre(lente_aperta: bool) -> void:
	if sole == null:
		return
	sole.shadow_caster_mask = L_COMUNE | L_EPOCA[epoca]
	if lente_aperta:
		sole.shadow_caster_mask |= L_EPOCA[1 - epoca]


## Il giocatore chiede se può cambiare epoca (Tab). Le sottoclassi spiegano perché no.
func puo_cambiare() -> bool:
	return cambio_sbloccato


func cambio_negato() -> void:
	messaggio("The E-07 has no charge.")


# --- Oggetti da usare ---------------------------------------------------------------------

func usabile(p: Vector3, dim: Vector3, ep: int, testo: Callable, azione: Callable) -> Area3D:
	var area := Area3D.new()
	area.position = p
	area.collision_layer = L_USABILE if ep == COMUNE else (64 << ep)
	area.collision_mask = 0
	area.monitoring = false
	var forma := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dim
	forma.shape = shape
	area.add_child(forma)
	add_child(area)
	usabili[area] = {"epoca": ep, "testo": testo, "azione": azione}
	return area


func info_usabile(area: Area3D) -> String:
	if area == null or not is_instance_valid(area) or not usabili.has(area):
		return ""
	var dati: Dictionary = usabili[area]
	if dati.epoca != COMUNE and dati.epoca != epoca:
		return ""
	return dati.testo.call()


func usa(area: Area3D) -> void:
	if info_usabile(area) != "":
		# Quello che si legge dopo aver usato qualcosa sceglie il verso (chiuso, rotto): hud.messaggio_mostrato.
		_usando = true
		usabili[area].azione.call()
		_usando = false


func nota(p: Vector3, ep: int, oggetto: String, titolo: String, testo: String, yaw := 0.0) -> void:
	settore7(oggetto, p, yaw, ep)
	usabile(p + Vector3(0, .4, 0), Vector3(1.0, 1.0, 1.0), ep, func(): return "[E] " + titolo,
			func(): mostra_nota(titolo, testo))


# --- Costruttori (anche per cantiere.gd) --------------------------------------------------

func _bit(ep: int) -> int:
	return L_COMUNE if ep == COMUNE else L_EPOCA[ep]


func _strato(nodo: Node, ep: int) -> void:
	var bit := _bit(ep)
	var tutti: Array[Node] = nodo.find_children("*", "", true, false)
	tutti.append(nodo)
	for n in tutti:
		if n is VisualInstance3D:
			n.layers = bit
		if n is Light3D and n.shadow_enabled:
			n.shadow_caster_mask = bit | L_COMUNE
		if n is CollisionObject3D and not n is Area3D:
			n.collision_layer = bit
			n.collision_mask = 0


func _pulito(mat: Material) -> Material:
	return MATERIALI_PRIMA.pulito(mat)


## Modello del kit Overgrown City (sottoinsieme del gioco).
func metti(nome: String, p: Vector3, yaw := 0.0, scala := Vector3.ONE, ep := COMUNE,
		solido := false) -> Node3D:
	if not cache.has(nome):
		cache[nome] = load(ASSET + nome + ".gltf")
	var item: Node3D = cache[nome].instantiate()
	add_child(item)
	item.position = p
	item.rotation.y = deg_to_rad(yaw)
	item.scale = scala
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := nodo as MeshInstance3D
		if "_LOD1" in mesh.name or "_LOD2" in mesh.name:
			mesh.queue_free()
			continue
		if solido:
			collisione_mesh(mesh)
	_strato(item, ep)
	return item


## Modello Poly Haven (CC0). Con `solido` riceve una scatola di collisione sulla sua sagoma.
## Molti file Poly Haven affiancano più varianti (pistola a e b, bidone pulito e arrugginito...):
## `solo` tiene soltanto le mesh con quei nomi e rimette il pezzo rimasto sull'origine.
func ph(nome: String, p: Vector3, yaw := 0.0, ep := COMUNE, solido := false, scala := 1.0, solo: Array = []) -> Node3D:
	var chiave := "ph_" + nome
	if not cache.has(chiave):
		cache[chiave] = load("res://ThirdParty/PolyHaven/%s/%s.gltf" % [nome, nome])
	var item: Node3D = cache[chiave].instantiate()
	if not solo.is_empty():
		for m in item.find_children("*", "MeshInstance3D", true, false):
			if not String(m.name) in solo:
				m.get_parent().remove_child(m)
				m.free()
		var box := aabb_locale(item)
		for figlio in item.get_children():
			if figlio is Node3D:
				figlio.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	add_child(item)
	item.position = p
	item.rotation.y = deg_to_rad(yaw)
	item.scale = Vector3.ONE * scala
	if solido:
		var box := aabb_locale(item)
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box.size
		forma.shape = shape
		forma.position = box.get_center()
		corpo.add_child(forma)
		item.add_child(corpo)
	_strato(item, ep)
	return item


## Modello Sector 7 con i materiali del gioco.
func settore7(nome: String, p: Vector3, yaw := 0.0, ep := COMUNE, scala := 1.0) -> Node3D:
	var item := materiali_settore7.instantiate(nome)
	add_child(item)
	item.position = p
	item.rotation.y = deg_to_rad(yaw)
	item.scale = Vector3.ONE * scala
	_strato(item, ep)
	return item


func collisione_mesh(mesh: MeshInstance3D) -> void:
	if not forme_mesh.has(mesh.mesh):
		forme_mesh[mesh.mesh] = mesh.mesh.create_trimesh_shape()
	var shape: Shape3D = forme_mesh[mesh.mesh]
	if shape == null:
		return
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = shape
	corpo.add_child(forma)
	mesh.add_child(corpo)


## AABB di tutte le mesh del nodo, nello spazio del nodo (anche fuori dalla scena).
static func aabb_locale(nodo: Node3D) -> AABB:
	var totale := AABB()
	var primo := true
	for m in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var t := Transform3D()
		var c: Node = mi
		while c != nodo and c is Node3D:
			t = (c as Node3D).transform * t
			c = c.get_parent()
		var b := t * mi.get_aabb()
		totale = b if primo else totale.merge(b)
		primo = false
	return totale


# --- Checkpoint e morte ---------------------------------------------------------------------

## Fotografa posizione, sguardo, vita, arma e `stato`: alla morte si riparte da qui.
func salva_checkpoint(id: String) -> void:
	if _in_ripristino or giocatore == null:
		return
	# Da morti mai: si ripartirebbe dal punto in cui si è caduti, magari chiusi fuori.
	if vita and vita.e_morto:
		return
	_checkpoint = {
		"id": id,
		"posizione": giocatore.global_position,
		"yaw": giocatore.rotation.y,
		"pitch": giocatore.occhio.rotation.x,
		"vita": vita.salva() if vita else {},
		"arma": giocatore.stato_arma(),
		"torcia": giocatore.torcia_disponibile,
		"stato": stato.duplicate(true),
		"livello": _salva_stato(),
	}
	# Ripartendo da "Continue" il primo checkpoint ("inizio") ha lo stato di partenza del livello, non quello
	# salvato (che arriva subito dopo, _carica_da_disco): su disco resta il salvataggio vero.
	if _da_salvare_su_disco(id) and not (caricando and id == "inizio"):
		SALVATAGGIO.scrivi(scene_file_path, _checkpoint)
	checkpoint_salvato.emit(id)


## Le sottoclassi escludono i checkpoint che non vale la pena scrivere su disco (il risveglio).
func _da_salvare_su_disco(_id: String) -> bool:
	return true


func id_checkpoint() -> String:
	return _checkpoint.get("id", "")


## Il mondo a tappe, un pezzo per frame (vedi `graduale`). Le sottoclassi lunghe da costruire (il deposito)
## lo spezzano; di base è `_costruisci()` tutto insieme.
func _costruisci_a_tappe() -> void:
	_costruisci()


## Prima di un pezzo pesante: avvisa (`tappa(true)`) e lascia passare due frame, così chi guarda vede già
## il buio quando l'immagine si ferma. Fuori dalla costruzione in sottofondo non fa niente.
func prima_di_un_pezzo_pesante() -> void:
	if not graduale or costruzione_immediata or _attivato:
		return
	tappa.emit(true)
	await get_tree().process_frame
	await get_tree().process_frame


func dopo_un_pezzo() -> void:
	if graduale and not costruzione_immediata and not _attivato:
		tappa.emit(false)
		await get_tree().process_frame


func _costruisci_in_sottofondo() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	visible = false
	var interfaccia := {}
	for strato in find_children("*", "CanvasLayer", true, false):
		interfaccia[strato] = (strato as CanvasLayer).visible
		(strato as CanvasLayer).visible = false
	# Pausa e obiettivi girano sempre (PROCESS_MODE_ALWAYS vince sul livello spento): mentre il livello si
	# costruisce dietro quello di prima, Esc e J aprivano i suoi menu nascosti (gioco in pausa, niente a schermo).
	var pausa_attiva: bool = pausa.abilitata if pausa else false
	if pausa:
		pausa.abilitata = false
	if obiettivi:
		obiettivi.set_process_input(false)
		obiettivi.set_process_unhandled_input(false)
	await _costruisci_a_tappe()
	_costruito_fatto = true
	costruito.emit()
	if not _attivato:
		await _via
	process_mode = Node.PROCESS_MODE_INHERIT
	visible = true
	if is_instance_valid(pausa):
		pausa.abilitata = pausa_attiva
	if is_instance_valid(obiettivi):
		obiettivi.set_process_input(true)
		obiettivi.set_process_unhandled_input(true)
	for strato in interfaccia:
		if is_instance_valid(strato):
			(strato as CanvasLayer).visible = interfaccia[strato]


## Lo scambio fra due livelli avviene mentre si cammina con l'arma in pugno (Annex → Lab, Città → Metro): quella
## del livello nuovo, nato spento in sottofondo, non rifà l'estrazione (pistola che risale da sotto, fucile che si rialza col suono della pompa).
func _arma_gia_in_mano(velocita: Vector3) -> void:
	var arma: Node = giocatore.arma
	if arma.stato == &"Estrazione":
		arma.animazioni.play(&"Walk" if Vector2(velocita.x, velocita.z).length() > .6 else &"Idle")
		arma.stato = &"Pronta"
	var fucile: Node = arma.fucile
	if fucile and fucile.stato == &"Estrazione":
		fucile._alza = 1.0
		fucile.stato = &"Pronta"


## Costruzione in sottofondo finita: il livello si accende e finisce di prepararsi (dentro questa chiamata).
func attiva() -> void:
	_attivato = true
	_via.emit()


# --- Banco di fortuna: materiali, fucile, passaggio tra i livelli ---------------------------------

func materiali() -> Dictionary:
	if not stato.has("materiali"):
		stato["materiali"] = {"alcol": 0, "straccio": 0, "nastro": 0}
	return stato["materiali"]


func prendi_materiale(tipo: String, n := 1) -> void:
	var m := materiali()
	m[tipo] = int(m.get(tipo, 0)) + n
	if suoni:
		suoni.suona("raccogli")
	if not stato.get("spiegato_banco", false):
		stato["spiegato_banco"] = true
		messaggio("A %s.  [B] improvise: molotov, medkit." % MATERIALI[tipo])
	else:
		messaggio("+1 %s" % MATERIALI[tipo])
	if banco:
		banco.aggiorna()


## Un materiale da raccogliere (alcol, straccio, nastro) con la base in `p`: ricordato nei checkpoint.
func materiale(chiave: String, tipo: String, p: Vector3, ep := COMUNE, genitore: Node = null) -> Node3D:
	var nodo := modello_materiale(tipo)
	(genitore if genitore else self).add_child(nodo)
	nodo.global_position = p
	nodo.rotation.y = float(hash(chiave) % 628) * .01
	_strato(nodo, ep)
	var preso := "preso_" + chiave
	nodo.set_meta("epoca", ep)
	var area := usabile(p + Vector3(0, .12, 0), Vector3(.45, .35, .45), ep,
			func() -> String: return "" if stato.get(preso, false) else "[E] Take the " + MATERIALI[tipo],
			func() -> void:
				if stato.get(preso, false):
					return
				stato[preso] = true
				nodo.hide()
				FISICA_OGGETTI.spegni(nodo)
				prendi_materiale(tipo))
	_materiali_nel_mondo[chiave] = nodo
	nodo.visible = not stato.get(preso, false)
	FISICA_OGGETTI.rendi_fisico(self, nodo, area, ep, .5)
	if not nodo.visible:
		FISICA_OGGETTI.spegni(nodo)
	return nodo


## Come `materiale`, ma il punto lo trova da sé: il pavimento libero più vicino a `centro` (entro `raggio`),
## a fisica pronta. Per i livelli che spargono i materiali vicino a scorte e bottiglie.
func semina_materiale(chiave: String, tipo: String, centro: Vector3, raggio := 1.4, ep := COMUNE) -> void:
	for i in 3:
		await get_tree().physics_frame
	var spazio := get_world_3d().direct_space_state
	var maschera: int = L_COMUNE | (int(L_EPOCA[ep]) if ep != COMUNE else (int(L_EPOCA[0]) | int(L_EPOCA[1])))
	var caso := RandomNumberGenerator.new()
	caso.seed = hash(chiave)
	for k in 24:
		var a := caso.randf() * TAU
		var d := (0.0 if k == 0 else raggio * sqrt(caso.randf()))
		var p := centro + Vector3(cos(a) * d, 0, sin(a) * d)
		var colpo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p + Vector3(0, -1.5, 0), maschera))
		if colpo.is_empty() or (colpo.normal as Vector3).y < .85:
			continue
		var q: Vector3 = colpo.position
		if absf(q.y - centro.y) > .6:
			continue
		var sfera := SphereShape3D.new()
		sfera.radius = .16
		var qs := PhysicsShapeQueryParameters3D.new()
		qs.shape = sfera
		qs.transform = Transform3D(Basis(), q + Vector3(0, .2, 0))
		qs.collision_mask = maschera
		if not spazio.intersect_shape(qs, 1).is_empty():
			continue
		materiale(chiave, tipo, q, ep)
		return


func _rinfresca_materiali() -> void:
	for chiave in _materiali_nel_mondo:
		var nodo: Node3D = _materiali_nel_mondo[chiave]
		if is_instance_valid(nodo):
			nodo.visible = not stato.get("preso_" + chiave, false)
			if nodo.visible:
				FISICA_OGGETTI.accendi(nodo, nodo.get_meta("epoca", -1))
			else:
				FISICA_OGGETTI.spegni(nodo)
	if banco:
		banco.aggiorna()


## Il modello di un materiale, con la base sull'origine.
func modello_materiale(tipo: String) -> Node3D:
	var radice := Node3D.new()
	radice.name = "Materiale_" + tipo
	match tipo:
		"alcol":
			var b: Node3D = (load(ALCOL) as PackedScene).instantiate()
			radice.add_child(b)
			var a := aabb_locale(b)
			var f := .21 / maxf(a.size.y, .001)
			b.scale = Vector3.ONE * f
			b.position = -Vector3(a.get_center().x, a.position.y, a.get_center().z) * f
		"straccio":
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(.46, .42, .36)
			m.roughness = 1.0
			for k in 3:
				var mi := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = .5
				s.height = 1.0
				s.radial_segments = 9
				s.rings = 5
				mi.mesh = s
				mi.material_override = m
				mi.scale = Vector3(.2 - k * .04, .035, .14 - k * .02)
				mi.position = Vector3(k * .03 - .03, .015 + k * .012, k * .02 - .02)
				mi.rotation.y = k * .9
				radice.add_child(mi)
		"nastro":
			var grigio := StandardMaterial3D.new()
			grigio.albedo_color = Color(.5, .51, .52)
			grigio.metallic = .45
			grigio.roughness = .45
			var giro := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = .028
			t.outer_radius = .052
			t.rings = 16
			t.ring_segments = 8
			giro.mesh = t
			giro.material_override = grigio
			giro.scale = Vector3(1, 1.5, 1)
			giro.position.y = .018
			radice.add_child(giro)
			var anima := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = .029
			c.bottom_radius = .029
			c.height = .05
			c.radial_segments = 12
			var cartone := StandardMaterial3D.new()
			cartone.albedo_color = Color(.4, .31, .2)
			c.material = cartone
			anima.mesh = c
			anima.position.y = .025
			radice.add_child(anima)
	return radice


## Quello che passa da un livello al successivo oltre a vita, kit e munizioni: il fucile e i materiali.
func stato_extra() -> Dictionary:
	return {"fucile": giocatore.arma.stato_fucile(), "materiali": materiali().duplicate()}


func applica_ingresso_extra(dati: Dictionary) -> void:
	if dati.has("fucile"):
		giocatore.arma.ripristina_fucile(dati.fucile)
	if dati.has("materiali"):
		stato["materiali"] = (dati.materiali as Dictionary).duplicate()
	if banco:
		banco.aggiorna()


## Stato in più della sottoclasse (porte, nemici...). Torna un valore qualsiasi copiabile.
func _salva_stato() -> Variant:
	return null


func _ripristina_stato(_dati: Variant) -> void:
	pass


func _alla_morte() -> void:
	if OS.get_cmdline_user_args().has("--test"):
		print("    [morte del giocatore] checkpoint=", id_checkpoint(), " posizione=", giocatore.global_position.snapped(Vector3.ONE * .1))
	attivo = false
	await get_tree().create_timer(2.4).timeout
	ripristina_checkpoint()


func ripristina_checkpoint() -> void:
	if _checkpoint.is_empty():
		get_tree().reload_current_scene()
		return
	_in_ripristino = true
	# Un documento aperto da morti: si chiude prima, sennò alla chiusura il livello tornava fermo.
	if documento and documento.e_aperto:
		documento.chiudi()
	stato = (_checkpoint.stato as Dictionary).duplicate(true)
	giocatore.rinasci(_checkpoint.posizione)
	giocatore.rotation.y = _checkpoint.yaw
	giocatore.occhio.rotation.x = _checkpoint.pitch
	giocatore.ripristina_arma(_checkpoint.arma)
	giocatore.torcia_disponibile = _checkpoint.torcia
	vita.ripristina(_checkpoint.vita)
	# Via sangue, carne a terra e fori dei colpi del tentativo di prima.
	get_tree().call_group("pulizia_checkpoint", "pulisci_checkpoint")
	_ripristina_stato(_checkpoint.livello)
	_in_ripristino = false
	attivo = true
	hud_vita.dissolvi_da_nero()
	ripristinato.emit(_checkpoint.id)
