extends Node3D
## Corpo del protagonista visto in prima persona: guardando in basso si vedono gambe e piedi che
## camminano; correndo le braccia pompano e il braccio sinistro entra in basso a sinistra.
##
## Modello Rocketbox (Catalogo/Civili/Male_Adult_07, licenza MIT: giacca scura e jeans, come le
## maniche delle braccia in prima persona) con le clip idle e walk, più corsa e scatto veri
## (Catalogo/Civili/Male_Adult_07_corsa.glb, da Produzione/Civili/corsa.py). corsa_modificatore.gd,
## sotto lo scheletro, allarga il passo della camminata, chiude i pugni e alza un poco le braccia
## nello scatto perché i pugni entrino in vista.
## La testa e i capelli non si disegnano. Il braccio destro sparisce quando c'è la pistola (la
## disegna la vista sovrapposta di arma.gd); il sinistro quando la vista mostra il dispositivo al
## polso o la ricarica. Niente ombre: un corpo sempre in movimento costringerebbe ogni luce con
## ombre vicina a ridisegnarle a ogni fotogramma.
## Va aggiunto come figlio del giocatore (CharacterBody3D, avanti = -Z).

const MODELLO := preload("res://Catalogo/Civili/Male_Adult_07.glb")
const CORSA := preload("res://Game/Nucleo/corsa_modificatore.gd")
const ACCOVACCIATO := preload("res://Game/Nucleo/accovacciato_modificatore.gd")
## Velocità della clip walk (Catalogo/Civili/walk_speed.tres).
const PASSO_CLIP := 1.402
const CLIP_CORSA := preload("res://Catalogo/Civili/Male_Adult_07_corsa.glb")
## Metri al secondo delle clip di corsa (Produzione/Civili/corsa.py → velocita_corsa.json).
const PASSO_CORSA := 2.947
const PASSO_SCATTO := 5.839
## Il corpo sta un po' dietro l'occhio: guardando avanti spalle e collo non entrano nella vista.
const DIETRO := .13
const SCALA := .96
const VELOCITA_CORSA := 6.2
## Strato visivo del corpo: tutte le luci lo illuminano tranne la torcia, che a mezzo metro
## sbiancava le mani (livello_base.gd aggiunge lo strato alle luci, giocatore.gd alla camera).
const L_CORPO := 1 << 12

var giocatore: CharacterBody3D
var modello: Node3D
var scheletro: Skeleton3D
var anim: AnimationPlayer
var corsa: Node
var accovacciato: Node
## Prove (catture): velocità finta al posto di quella del giocatore; < 0 = vera.
var velocita_finta := -1.0
var _velocita := 0.0
var _collo_scritto := Vector3.ZERO
var _occhio_scritto := Vector3.INF


func _ready() -> void:
	giocatore = get_parent() as CharacterBody3D
	# Dopo camera_viva e dopo chi muove l'occhio: il collo si somma alla loro posizione.
	process_priority = 100
	modello = MODELLO.instantiate()
	add_child(modello)
	rotation.y = PI
	position = Vector3(0, 0, DIETRO)
	scale = Vector3.ONE * SCALA
	scheletro = modello.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	anim = modello.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_aggiungi_corsa()
	for clip in [&"idle", &"walk", &"run", &"sprint"]:
		if anim.has_animation(clip):
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	anim.play(&"idle")
	var invisibile := ShaderMaterial.new()
	invisibile.shader = Shader.new()
	invisibile.shader.code = "shader_type spatial;\nrender_mode unshaded;\nvoid fragment() { discard; }\n"
	for nodo in modello.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.layers = L_CORPO
		# Sempre disegnato: la camera sta dentro la sua scatola e il culling lo perderebbe.
		mi.extra_cull_margin = 2.0
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			var nome := mat.resource_name.to_lower() if mat else ""
			if nome.contains("head") or nome.contains("opacity"):
				mi.set_surface_override_material(i, invisibile)
			elif nome.contains("body") and mat is StandardMaterial3D:
				_guanti(mi, i, mat as StandardMaterial3D)
	corsa = CORSA.new()
	scheletro.add_child(corsa)
	corsa.prepara(scheletro)
	# Dopo la corsa: sulla posa già fatta il corpo si accovaccia (gambe piegate, busto avanti).
	accovacciato = ACCOVACCIATO.new()
	scheletro.add_child(accovacciato)
	accovacciato.prepara(scheletro)
	anim.advance(0.0)
	corsa.memorizza_in_piedi()
	accovacciato.memorizza()
	# Al posto della torcia, un chiarore debole che tocca solo il corpo: al buio si vede appena il
	# braccio che pompa, come le braccia della pistola (che hanno luci proprie).
	var occhio: Camera3D = giocatore.get("occhio") if giocatore else null
	if occhio:
		var chiarore := OmniLight3D.new()
		chiarore.name = "ChiaroreCorpo"
		chiarore.light_cull_mask = L_CORPO
		chiarore.light_color = Color("#c9cfd2")
		chiarore.light_energy = .14
		chiarore.omni_range = 1.6
		chiarore.light_specular = .1
		chiarore.position = Vector3(.1, .15, -.1)
		occhio.add_child(chiarore)


func _process(dt: float) -> void:
	if giocatore == null:
		return
	# A terra dopo la morte o dentro un nascondiglio il corpo non c'entra.
	var mostra: bool = not giocatore.get("_caduto") and not giocatore.get("nascosto")
	if mostra != visible:
		visible = mostra
	if not visible:
		return
	_collo()
	# Accovacciato quanto la camera: dall'altezza dell'occhio (in piedi 1,65, giù 1,12).
	var occhio_h: float = giocatore.get("altezza_occhio") if giocatore.get("altezza_occhio") != null else 1.65
	accovacciato.quanto = clampf((1.65 - occhio_h) / (1.65 - 1.12), 0.0, 1.0)
	# Accovacciati il busto è piegato e il collo verrebbe sotto l'occhio (guardando in basso si vedeva il
	# colletto): il corpo arretra un poco, e sotto la camera restano ginocchia e mani.
	position.z = DIETRO + .14 * accovacciato.quanto
	# Il passo accovacciato: un ciclo ogni 4 affondi di avanzata (i piedi restano fermi a terra mentre
	# il corpo avanza: v / (4 x 0,32 m)).
	var v_giu := Vector2(giocatore.velocity.x, giocatore.velocity.z).length() if velocita_finta < 0.0 else velocita_finta
	accovacciato.moto = move_toward(accovacciato.moto, 1.0 if v_giu > .3 else 0.0, dt * 4.0)
	accovacciato.fase = fmod(accovacciato.fase + dt * v_giu / (4.0 * accovacciato.AFFONDO), 1.0)
	var v := Vector2(giocatore.velocity.x, giocatore.velocity.z).length()
	if velocita_finta >= 0.0:
		v = velocita_finta
	elif not giocatore.is_on_floor():
		v = minf(v, _velocita)
	_velocita = move_toward(_velocita, v, dt * 14.0)
	var cammina := _velocita > .6
	var clip := &"idle"
	if cammina:
		clip = &"walk"
		if _velocita > 5.0 and anim.has_animation(&"sprint"):
			clip = &"sprint"
		elif _velocita > 3.4 and anim.has_animation(&"run"):
			clip = &"run"
	if anim.current_animation != clip:
		anim.play(clip, .2)
	# Passo più ampio con la velocità (i piedi scorrono quasi quanto il pavimento); busto in avanti e
	# braccia che pompano solo nello scatto (Shift).
	var scatto := 0.0
	# Nello scatto vero il busto e le braccia sono già della clip: solo una spinta leggera verso l'alto.
	corsa.busto = 0.0 if clip in [&"run", &"sprint"] else 1.0
	var braccia := {&"sprint": .9, &"run": .5}.get(clip, scatto) as float
	corsa.corsa = move_toward(corsa.corsa, braccia if cammina else 0.0, dt * 4.0)
	match clip:
		&"run":
			corsa.ampiezza = 1.0
			anim.speed_scale = _velocita / PASSO_CORSA
		&"sprint":
			corsa.ampiezza = 1.0
			anim.speed_scale = _velocita / PASSO_SCATTO
		&"walk":
			var passo := clampf((_velocita - 1.4) / (3.4 - 1.4), 0.0, 1.0)
			corsa.ampiezza = lerpf(1.0, 1.5, passo)
			anim.speed_scale = maxf(_velocita / (PASSO_CLIP * corsa.ampiezza), 1.0)
		_:
			corsa.ampiezza = 1.0
			anim.speed_scale = 1.0
	# Le braccia che disegna la vista sovrapposta (arma.gd) non si duplicano.
	var arma: Node = giocatore.get("arma")
	corsa.senza_destro = arma != null and arma.get("pistola_presente") == true and arma.visible
	corsa.senza_sinistro = arma != null and arma.visible and (arma.dispositivo.visible \
			or arma.stato in [&"Ricarica", &"Ispezione"])
	# Il fucile a pompa si tiene a due mani e la sua vista ha già tutte e due le braccia: correndo, il sinistro
	# del corpo che pompa compariva come un terzo braccio. Col fucile in mano nessun braccio del corpo.
	if arma != null and arma.get("attiva") == &"fucile" and arma.has_method("fucile_presente") and arma.fucile_presente():
		corsa.senza_sinistro = true
		corsa.senza_destro = true
	# Guardando in basso le braccia ferme stanno a un palmo dall'occhio e riempivano mezzo schermo
	# (manica e pugno enormi): si vedono le gambe, le braccia no (tranne quando pompano nello scatto).
	var occhio: Camera3D = giocatore.get("occhio")
	# Accovacciati no: le mani stanno avanti all'altezza della vita e si vedono come nella posa vera.
	if occhio and occhio.rotation.x < -.55 and clip != &"sprint" and accovacciato.quanto < .5:
		corsa.senza_sinistro = true
		corsa.senza_destro = true


## Corsa e scatto registrati (stessi nodi e ossa del modello): si aggiungono alla sua libreria.
func _aggiungi_corsa() -> void:
	var sorgente: Node = CLIP_CORSA.instantiate()
	var ap := sorgente.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var lib := anim.get_animation_library(&"")
	for nome: StringName in [&"run", &"sprint"]:
		if ap.has_animation(nome) and not lib.has_animation(nome):
			var a := ap.get_animation(nome).duplicate() as Animation
			a.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(nome, a)
	sorgente.free()


## Mani con i guanti, come quelle della vista della pistola (prima erano nude): i triangoli che
## pesano sulle ossa delle mani diventano una maschera in UV, e lì il materiale stende il grigio
## scuro dei guanti (dettaglio del materiale, nessuno shader in più).
func _guanti(mi: MeshInstance3D, superficie: int, mat: StandardMaterial3D) -> void:
	var arr := mi.mesh.surface_get_arrays(superficie)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var ossa: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var pesi: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var indici: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	if uv.is_empty() or ossa.is_empty() or indici.is_empty() or mi.skin == null:
		return
	var per_vertice := ossa.size() / uv.size()
	var mano := {}
	for b in mi.skin.get_bind_count():
		var nome := String(mi.skin.get_bind_name(b))
		if nome == "":
			nome = scheletro.get_bone_name(mi.skin.get_bind_bone(b))
		mano[b] = nome.contains("Hand") or nome.contains("Finger")
	var peso_mano := PackedFloat32Array()
	peso_mano.resize(uv.size())
	for v in uv.size():
		var w := 0.0
		for k in per_vertice:
			if mano.get(ossa[v * per_vertice + k], false):
				w += pesi[v * per_vertice + k]
		peso_mano[v] = w
	var lato := 512
	var img := Image.create(lato, lato, false, Image.FORMAT_L8)
	for t in range(0, indici.size(), 3):
		var a := indici[t]
		var b := indici[t + 1]
		var c := indici[t + 2]
		if peso_mano[a] + peso_mano[b] + peso_mano[c] < 1.5:
			continue
		_triangolo(img, uv[a] * lato, uv[b] * lato, uv[c] * lato)
	var nuovo := mat.duplicate() as StandardMaterial3D
	nuovo.detail_enabled = true
	nuovo.detail_mask = ImageTexture.create_from_image(img)
	var guanto := Image.create(32, 32, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	for y in 32:
		for x in 32:
			var n := rng.randf_range(-.025, .025)
			guanto.set_pixel(x, y, Color(.184 + n, .192 + n, .208 + n))
	nuovo.detail_albedo = ImageTexture.create_from_image(guanto)
	nuovo.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	nuovo.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	mi.set_surface_override_material(superficie, nuovo)


## Riempie un triangolo (coordinate in pixel) nella maschera, con un pixel di margine sui bordi.
static func _triangolo(img: Image, a: Vector2, b: Vector2, c: Vector2) -> void:
	var lato := img.get_width()
	var minimo := Vector2i(floori(minf(a.x, minf(b.x, c.x))) - 1, floori(minf(a.y, minf(b.y, c.y))) - 1)
	var massimo := Vector2i(ceili(maxf(a.x, maxf(b.x, c.x))) + 1, ceili(maxf(a.y, maxf(b.y, c.y))) + 1)
	var area := (b - a).cross(c - a)
	if absf(area) < 1e-6:
		return
	for y in range(maxi(minimo.y, 0), mini(massimo.y, lato - 1) + 1):
		for x in range(maxi(minimo.x, 0), mini(massimo.x, lato - 1) + 1):
			var p := Vector2(x + .5, y + .5)
			var w0 := (b - p).cross(c - p) / area
			var w1 := (c - p).cross(a - p) / area
			var w2 := 1.0 - w0 - w1
			if w0 >= -.08 and w1 >= -.08 and w2 >= -.08:
				img.set_pixel(x, y, Color.WHITE)


## Guardando in basso il collo si piega: l'occhio va avanti e giù, sopra il petto, e si vedono la
## pancia, le gambe e la punta dei piedi invece del pavimento sotto i talloni. Si somma alla
## posizione che altri danno all'occhio (camera_viva: passo e respiro), senza accumularsi.
func _collo() -> void:
	var occhio: Camera3D = giocatore.get("occhio")
	if occhio == null:
		return
	var leva := Vector3(0, .2, -.07)
	var offset := Basis(Vector3.RIGHT, minf(occhio.rotation.x, 0.0)) * leva - leva
	var base := occhio.position - _collo_scritto if occhio.position.is_equal_approx(_occhio_scritto) else occhio.position
	_collo_scritto = offset
	_occhio_scritto = base + offset
	occhio.position = _occhio_scritto
