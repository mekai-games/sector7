extends "res://Game/Nucleo/livello_base.gd"
## Base dei capitoli di Pietro dopo la città: Halden Cross (la metro, Game/Metro/metro.gd) e il Service
## Annex (Game/Metro/annex.gd). Sta sulla base comune di tutto il gioco (Game/Nucleo/livello_base.gd):
## HUD, sottotitoli, vita e kit (H), documenti, pausa, menu GRAPHICS, checkpoint su disco, corpo in prima
## persona, filtro PSX della camera, banco (B), creature della Fase 1. Qui ci sono i nomi che i pezzi di
## Pietro si aspettano (salute, mixer, riprese, _risorsa, _crea_nemico, blocco, rampa...), come nel
## deposito (Game/Deposito/deposito.gd).
##
## Le sottoclassi: `_costruisci()` (scenario, puzzle, creature: il giocatore non c'è ancora),
## `_dopo_costruzione()` (con super(), poi ciò che vuole il giocatore), `_prossimo_obiettivo()`,
## `_taccuino()`, `_finito()`. I marker Ingresso e Uscita sono il contratto spaziale: dall'esterno si
## chiama configura_ingresso() prima di add_child.

const AMBIENTE := preload("res://Game/Deposito/ambiente_deposito.gd")
const NEMICO := preload("res://Game/Deposito/creatura_deposito.gd")
const CIELO := preload("res://Game/Atmosfera/cielo.gd")
const CAMERA_VIVA := preload("res://Game/Fase1/effetti/camera_viva.gd")
const INTERNI := preload("res://Game/Nucleo/resa/interni.gd")
## Le scritte del mondo sono immagini generate (Game/Nucleo/scritte.gd), non testo col font.
const SCRITTE := preload("res://Game/Nucleo/scritte.gd")
const MAX_SALUTE := 100
const COMANDI := "[WASD] move   [Shift] run   [Q] lens   [Tab] shift   [E] interact   [R] reload   [1][2] weapon   [F] light   [H] medkit   [B] craft   [J] objectives   [Esc] pause"

@export var chiudi_ingresso := true

## Punti di ripresa: nome → posizione (coordinate del livello), nell'ordine del percorso.
var riprese: Dictionary = {}
var ripresa: StringName = &"ingresso"
var ingresso := {}
## Falso solo nei controlli che devono ispezionare ogni pezzo singolarmente.
var accorpa := true
## Gli effetti sonori (Game/Audio/suoni.gd): è `suoni` della base, col nome usato dai pezzi di Pietro.
var mixer: Node
var a: AMBIENTE
var atmosfera_locale: Node3D
var nemici: Array[CharacterBody3D] = []
var acqua: Array[StandardMaterial3D] = []
var titolo_capitolo := "NORTH TRANSFER"
var ore_capitolo := PackedStringArray(["05:58 / TRANSFER DAY", "YEARS LATER"])
var carta_registro: Texture2D = preload("res://Game/Deposito/segnaletica/dispatch_paper.png")
var carta_trascrizione: Texture2D = preload("res://Game/Deposito/segnaletica/recorder_paper.png")
var _obiettivo := ""
var _attesa_attacchi := 0.0
## Creature create prima che il giocatore esista (in `_costruisci()`): si collegano dopo.
var _da_collegare: Array[CharacterBody3D] = []
## Le scorte raccoglibili (`_risorsa`): chiave in `stato` → come rimetterle a posto dopo un checkpoint.
var _risorse := {}
## Fosse dei binari: chi ci cade risale saltando contro il bordo della banchina (il salto arriva a 0,9 m,
## la banchina è più alta). Ognuna: {x0, x1, z0, z1, sopra (y sotto cui si è nella fossa), bordo (x del
## bordo), verso (±1, verso la banchina), y (della banchina)}.
var fosse: Array[Dictionary] = []
var _in_fossa := false
var _risalendo := false
## Vita del giocatore in punti interi (i pezzi di Pietro la leggono e la scrivono così).
var salute: int:
	get:
		return int(roundf(vita.punti)) if vita else MAX_SALUTE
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


## Stato in arrivo dal capitolo prima (epoca, salute, kit, colpi, riserva, fucile, materiali). Prima di add_child.
func configura_ingresso(stato_ingresso: Dictionary) -> void:
	ingresso = stato_ingresso.duplicate()
	accorpa = bool(ingresso.get("accorpa", true))
	epoca_iniziale = clampi(int(ingresso.get("epoca", epoca_iniziale)), PRIMA, DOPO)


func _interfaccia() -> void:
	super()
	pausa.sottotitolo_personalizzato = titolo_capitolo
	var sotto := pausa.get_node_or_null("%Sottotitolo") as Label
	if sotto:
		sotto.text = titolo_capitolo
	documento.carta_registro = carta_registro
	documento.carta_trascrizione = carta_trascrizione
	hud.ora_localizzata = ore_capitolo


func _prepara_giocatore(g: CharacterBody3D) -> void:
	g.position = ($Ingresso as Marker3D).position
	g.pistola_iniziale = true
	g.torcia_disponibile = true


## Armi, vita, kit e materiali con cui si arriva; resa della camera come nel resto del gioco.
func _dopo_costruzione() -> void:
	mixer = suoni
	var arma: Node = giocatore.arma
	arma.colpi = clampi(int(ingresso.get("colpi", 8)), 0, 8)
	arma.riserva = maxi(0, int(ingresso.get("riserva", 16)))
	vita.punti = clampf(float(ingresso.get("salute", vita.MASSIMO)), 1.0, vita.MASSIMO)
	vita.kit = maxi(0, int(ingresso.get("kit", 0)))
	hud_vita.imposta_vita(vita.punti / vita.MASSIMO, vita.kit)
	applica_ingresso_extra(ingresso)
	# Il fucile coi nomi di Pietro (collaudi della metro, deposito di Pietro).
	if ingresso.get("pompa", false) and not ingresso.has("fucile"):
		arma.dai_pompa(clampi(int(ingresso.get("colpi_pompa", arma.TUBO)), 0, arma.TUBO),
				maxi(0, int(ingresso.get("riserva_pompa", 0))))
	arma.emetti_munizioni()
	arma.colpo_esploso.connect(_sparo)
	_collega_creature()
	ripristinato.connect(func(_id: String) -> void: _rinfresca_risorse())
	INTERNI.occhio_adattivo(giocatore.occhio)
	INTERNI.contrasto(ambienti)
	var camera_viva: Node = CAMERA_VIVA.new()
	camera_viva.livello = self
	camera_viva.name = "CameraViva"
	add_child(camera_viva)
	imposta_epoca(epoca)
	hud.mostra_aiuto("[Click] capture mouse   [J] objectives")
	_aggiorna_ui()


## Stato da passare al capitolo successivo.
func stato_uscita() -> Dictionary:
	var arma: Node = giocatore.arma
	var uscita := {"epoca": epoca, "salute": vita.punti, "kit": vita.kit, "colpi": arma.colpi, "riserva": arma.riserva,
			"pompa": arma.pompa_presente, "colpi_pompa": arma.colpi_pompa, "riserva_pompa": arma.riserva_pompa}
	uscita.merge(stato_extra())
	return uscita


## Il capitolo è finito: niente più danni.
func _finito() -> bool:
	return false


func _prossimo_obiettivo() -> String:
	return ""


## [titolo, testo] del taccuino (J).
func _taccuino() -> Array:
	return [titolo_capitolo.capitalize() + " / case file", ""]


func imposta_epoca(e: int) -> void:
	super(e)
	if sole:
		CIELO.imposta_sole(sole, e)
		sole.light_energy *= .82 if e == DOPO else .95
	for n in nemici:
		if is_instance_valid(n):
			n.presente(e == DOPO)


## Le creature vivono nel Dopo: il giocatore nel Prima è fuori dalla loro portata (mostro.gd).
func fuori_portata(_creatura: Node) -> bool:
	return epoca != DOPO


## Un rumore nel Prima non arriva alle creature, che vivono nel Dopo.
func rumore(punto: Vector3, raggio_rumore: float) -> int:
	if epoca != DOPO:
		return 0
	return super(punto, raggio_rumore)


func ostacoli_epoca(e: int) -> int:
	return L_NEMICI if e == DOPO else 0


func inizia() -> void:
	if not iniziato:
		iniziato = true
		hud.mostra_aiuto(COMANDI)


func mostra_azione(azione: String) -> void:
	# I testi che hanno già il tasto (bottiglie, mattoni, materiali: "[E] Take ...") restano come sono.
	if azione.is_empty() or documento.e_aperto:
		hud.mostra_azione("")
	else:
		hud.mostra_azione(azione if azione.begins_with("[") else "[E] " + azione)


func messaggio(testo: String) -> void:
	if testo.begins_with("Nell'altra"):
		testo = "A solid object blocks the shift here."
	hud.messaggio(testo)


## Il fascicolo del capitolo (`_taccuino()`) si rilegge dal menu degli obiettivi (J).
func fascicolo() -> Array:
	return _taccuino()


func nome_capitolo() -> String:
	return titolo_capitolo.capitalize()


func _physics_process(dt: float) -> void:
	_attesa_attacchi = maxf(_attesa_attacchi - dt, 0.0)


## L'obiettivo corrente nella riga in basso (sottotitoli.gd), come negli altri capitoli.
func _aggiorna_ui() -> void:
	var testo := _prossimo_obiettivo()
	if testo != _obiettivo:
		_obiettivo = testo
		sottotitoli.obiettivo(testo)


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


## Avanza il punto di ripresa (solo in avanti) e salva lì il checkpoint: posizione del punto, non di dove si è
## passati, anche su disco. Da morti non si salva, e allora la ripresa non avanza.
func _segna_ripresa(nome: StringName) -> void:
	var ordine := riprese.keys()
	if ordine.find(nome) <= ordine.find(ripresa):
		return
	salva_checkpoint(String(nome))
	if id_checkpoint() != String(nome):
		return
	ripresa = nome
	_checkpoint.posizione = to_global(riprese[nome])
	if _da_salvare_su_disco(String(nome)):
		SALVATAGGIO.scrivi(scene_file_path, _checkpoint)


# --- Cielo e materiali ------------------------------------------------------------------------

## Le due epoche col cielo di Game/Atmosfera/cielo.gd e il sole. Le sottoclassi le ritoccano.
func _ambienti() -> void:
	for e in [PRIMA, DOPO]:
		var env := CIELO.ambiente(e)
		env.ambient_light_sky_contribution = .25
		ambienti.append(env)
	sole = DirectionalLight3D.new()
	sole.name = "Sole"
	sole.shadow_enabled = true
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sole.directional_shadow_max_distance = 46.0
	sole.directional_shadow_blend_splits = false
	sole.shadow_bias = .04
	sole.shadow_normal_bias = 1.6
	add_child(sole)
	CIELO.imposta_sole(sole, epoca_iniziale)


## Foglie col vento del kit Overgrown e acqua (limpida nel Prima, torbida nel Dopo).
func _materiali() -> void:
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
	if not cache.has(nome):
		cache[nome] = load(ASSET + nome + ".gltf")
	return _istanza_kit(cache[nome], self, nome, p, yaw, scala, ep, solido)


## Una scena del kit sotto `radice`: senza i LOD, con le foglie e la pulizia del Prima, strato dell'epoca.
func _istanza_kit(scena: PackedScene, radice: Node3D, _nome: String, p: Vector3, yaw: float,
		scala: Vector3, ep: int, solido: bool) -> Node3D:
	var item: Node3D = scena.instantiate()
	radice.add_child(item)
	item.position = p
	item.rotation.y = deg_to_rad(yaw)
	item.scale = scala
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := nodo as MeshInstance3D
		if "_LOD1" in mesh.name or "_LOD2" in mesh.name:
			mesh.queue_free()
			continue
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
		if solido:
			collisione_mesh(mesh)
	_strato(item, ep)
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


## Rampa percorribile da `da` a `verso` (la superficie passa per i due punti).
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


# --- Scorte -------------------------------------------------------------------------------------

## Scorta raccoglibile: munizioni (cassetta), medicazioni (kit, tasto H), cartucce, o un cassetto.
## `p` è il punto d'appoggio. La scatola ha la fisica degli oggetti (si appoggia, si spinge).
func _risorsa(p: Vector3, ep: int, munizioni: int, cura: int, cassetto := false, all_apertura := Callable(),
		cartucce := 0) -> Area3D:
	var oggetto: Node3D
	if cassetto:
		oggetto = a.modello("drawer", p, 0, ep)
	else:
		oggetto = ph("medical_box" if cura > 0 else "ammo_box", p, p.x * 37.0, ep)
		var limiti := _aabb_locale(oggetto)
		# Un poco più grandi del vero: al buio e da lontano si devono riconoscere.
		var fattore := (.5 if cura > 0 else .42) / maxf(limiti.size.x, maxf(limiti.size.y, limiti.size.z))
		oggetto.scale = Vector3.ONE * fattore
		var c := limiti.get_center()
		oggetto.position = p - (Vector3(c.x, limiti.position.y, c.z) * fattore).rotated(Vector3.UP, oggetto.rotation.y)
	# Presa o no sta in `stato` (come i materiali): un checkpoint la rimette com'era, "Continue" non la
	# fa ricomparire.
	var chiave := "risorsa_%d_%d_%d" % [roundi(p.x * 10.0), roundi(p.y * 10.0), roundi(p.z * 10.0)]
	var area_risorsa := [null]
	area_risorsa[0] = usabile(p + Vector3.UP * (.15 if cassetto else .2), Vector3(.57, .50, .54), ep,
			func():
				if stato.get(chiave, false):
					return ""
				return "Open drawer" if cassetto else ("Take shells" if cartucce > 0 else "Take supplies"),
			func():
				if stato.get(chiave, false):
					return
				stato[chiave] = true
				area_risorsa[0].collision_layer = 0
				if cassetto:
					create_tween().tween_property(oggetto, "position:z", p.z + .24, .27)
				else:
					oggetto.hide()
					FISICA_OGGETTI.spegni(oggetto)
				rifornisci(munizioni, 1 if cura > 0 else 0)
				if cartucce > 0:
					giocatore.arma.aggiungi_cartucce(cartucce)
					messaggio("+%d shells" % cartucce)
				mixer.suona("raccogli")
				if all_apertura.is_valid():
					all_apertura.call())
	if not cassetto:
		FISICA_OGGETTI.rendi_fisico(self, oggetto, area_risorsa[0], ep, .9)
	_risorse[chiave] = {"oggetto": oggetto, "area": area_risorsa[0], "strato": area_risorsa[0].collision_layer,
			"cassetto": cassetto, "z": oggetto.position.z, "epoca": ep}
	if stato.get(chiave, false):
		_rinfresca_risorse()
	return area_risorsa[0]


## Le scorte com'erano nell'ultimo checkpoint (o nel salvataggio): prese nascoste, le altre al loro posto.
func _rinfresca_risorse() -> void:
	for chiave: String in _risorse:
		var r: Dictionary = _risorse[chiave]
		var oggetto: Node3D = r.oggetto
		var area: Area3D = r.area
		if not is_instance_valid(oggetto) or not is_instance_valid(area):
			continue
		var presa: bool = stato.get(chiave, false)
		area.collision_layer = 0 if presa else int(r.strato)
		if r.cassetto:
			oggetto.position.z = float(r.z) + (.24 if presa else 0.0)
		elif presa != not oggetto.visible:
			oggetto.visible = not presa
			if presa:
				FISICA_OGGETTI.spegni(oggetto)
			else:
				FISICA_OGGETTI.accendi(oggetto, int(r.epoca))


## Scrive su disco il punto di ripresa attuale con i progressi di adesso (gli enigmi fatti dopo l'ultimo
## punto di ripresa, altrimenti, uscendo e premendo "Continue", andrebbero rifatti).
func _salva_progresso() -> void:
	if not riprese.has(ripresa) or (vita and vita.e_morto):
		return
	salva_checkpoint(String(ripresa))
	if id_checkpoint() != String(ripresa):
		return
	_checkpoint.posizione = to_global(riprese[ripresa])
	if _da_salvare_su_disco(String(ripresa)):
		SALVATAGGIO.scrivi(scene_file_path, _checkpoint)


## Nelle fosse dei binari: un avviso entrando; saltando vicino al bordo ci si tira su sulla banchina.
func _risalite() -> void:
	if fosse.is_empty() or _risalendo or giocatore == null or not attivo or (vita and vita.e_morto):
		return
	var p := giocatore.global_position
	for f: Dictionary in fosse:
		if p.x < f.x0 or p.x > f.x1 or p.z < f.z0 or p.z > f.z1 or p.y > f.sopra:
			continue
		if not _in_fossa:
			_in_fossa = true
			hud.messaggio("Down on the tracks. Jump at the platform edge to climb back up.", 4.5)
		if absf(p.x - float(f.bordo)) < .85 and Input.is_action_just_pressed("g_salto"):
			_risali(Vector3(float(f.bordo) + float(f.verso) * .5, float(f.y) + .03, p.z), float(f.bordo))
		return
	_in_fossa = false


func _risali(arrivo: Vector3, bordo: float) -> void:
	_risalendo = true
	if versi:
		versi.di("hh")
	var g := giocatore
	g.set_physics_process(false)
	g.velocity = Vector3.ZERO
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(g, "global_position", Vector3(lerpf(g.global_position.x, bordo, .6), arrivo.y + .12, g.global_position.z), .38)
	t.tween_property(g, "global_position", arrivo, .22)
	await t.finished
	if is_instance_valid(g):
		g.set_physics_process(true)
	_in_fossa = false
	_risalendo = false


## Munizioni nella riserva e kit medici (tasto H) da una scorta raccolta.
func rifornisci(munizioni: int, kit := 0) -> void:
	var arma: Node = giocatore.arma
	if munizioni > 0:
		arma.riserva += munizioni
		arma.emetti_munizioni()
	if kit > 0:
		vita.aggiungi_kit(kit)


# --- Creature e danni ---------------------------------------------------------------------------

## Una creatura della Fase 1 (creatura_deposito.gd) che vive nel Dopo. `scena` è la scena del modello
## (Catalogo/Creatura/creatura_<variante>.glb) o direttamente il nome della variante.
func _crea_nemico(scena: Variant, punti: Array, confini: Rect2, velocita: float) -> CharacterBody3D:
	var variante := "base"
	if scena is String:
		variante = scena
	elif scena is PackedScene:
		var nome := (scena as PackedScene).resource_path.get_file().get_basename()
		variante = nome.trim_prefix("creatura").trim_prefix("_")
		if variante == "":
			variante = "base"
	var avversario: CharacterBody3D = NEMICO.new()
	avversario.prepara_deposito(self, variante, punti, confini, velocita)
	add_child(avversario)
	if giocatore:
		avversario.collega(self, giocatore)
	else:
		_da_collegare.append(avversario)
	avversario.presente(epoca == DOPO)
	nemici.append(avversario)
	return avversario



## Le creature create in `_costruisci()`, prima che il giocatore esistesse.
func _collega_creature() -> void:
	for n in _da_collegare:
		if is_instance_valid(n):
			n.collega(self, giocatore)
	_da_collegare.clear()


func prenota_attacco() -> bool:
	if _attesa_attacchi > 0.0:
		return false
	_attesa_attacchi = .45
	return true


## Lo sparo si sente: le creature vicine (nel Dopo) si svegliano e vengono a vedere.
func _sparo() -> void:
	if epoca != DOPO:
		return
	var da: Vector3 = giocatore.occhio.global_position
	for corpo in nemici:
		if is_instance_valid(corpo) and corpo.e_viva() and corpo.global_position.distance_squared_to(da) < 400.0:
			corpo.senti(da)


func ferisci_giocatore(punti: int) -> void:
	if _finito():
		return
	vita.ferisci(float(punti))


## Caduta fuori dal mondo o ripresa forzata: si torna all'ultimo punto di ripresa.
func _riparti() -> void:
	if _checkpoint.is_empty():
		salva_checkpoint("ingresso")
		_checkpoint.posizione = to_global(($Ingresso as Marker3D).position)
	ripristina_checkpoint()
	hud.messaggio("You come to again.", 4.0)


# --- Checkpoint --------------------------------------------------------------------------------

func _salva_stato() -> Variant:
	return {"epoca": epoca}


## Si riparte dall'ultimo punto di ripresa: il mondo resta com'è (enigmi, porte, creature uccise),
## le creature vive tornano al loro giro senza ricordarsi del giocatore.
func _ripristina_stato(dati: Variant) -> void:
	# La ripresa è quella del checkpoint (dopo "Continue" ripartirebbe da `ingresso`).
	var id := StringName(id_checkpoint())
	if riprese.has(id):
		ripresa = id
	if dati is Dictionary and dati.has("epoca"):
		imposta_epoca(int(dati.epoca))
	for n in nemici:
		if is_instance_valid(n):
			n.rimetti()
	var arma: Node = giocatore.arma
	arma.colpi = maxi(arma.colpi, 4)
	arma.riserva = maxi(arma.riserva, 8)
	if arma.fucile_presente():
		arma.riserva_pompa = maxi(arma.riserva_pompa, 4)
	arma.emetti_munizioni()
