extends Node3D
## Clip di apertura «05:31» (vedi COPIONE.md). La mattina del test nell'appartamento 31C, nel
## Prima, vista con gli occhi di Lucius. Il giocatore non comanda nulla: camera, Marta, Isabelle,
## la mano destra di Lucius, sottotitoli e suono seguono la regia scritta in `_recita()`.
## Alla fine emette `finita`; se `scena_successiva` è impostata, la carica. Esc salta la clip.

signal finita

const CORPO_LUCIUS := preload("res://Catalogo/Civili/Male_Adult_07.glb")
const SHADER_BRACCIO := preload("res://Game/Intro/braccio_padre.gdshader")
const IK := preload("res://Game/Intro/ik_braccio.gd")
const VOLTO := preload("res://Game/Intro/volto.gd")
const PRESA := preload("res://Game/Intro/presa.gd")
## Pollice e indice di Isabelle chiusi sul filo.
const PIZZICO := {"Bip02 R Finger0": Vector3(15, 0, 25), "Bip02 R Finger01": Vector3(0, 0, 25),
		"Bip02 R Finger02": Vector3(0, 0, 20), "Bip02 R Finger1": Vector3(0, 0, 35),
		"Bip02 R Finger11": Vector3(0, 0, 40), "Bip02 R Finger12": Vector3(0, 0, 25),
		"Bip02 R Finger2": Vector3(0, 0, 55), "Bip02 R Finger21": Vector3(0, 0, 60),
		"Bip02 R Finger3": Vector3(0, 0, 60), "Bip02 R Finger31": Vector3(0, 0, 65),
		"Bip02 R Finger4": Vector3(0, 0, 60), "Bip02 R Finger41": Vector3(0, 0, 65)}
const AMBIENTE := preload("res://Game/Audio/Ambienti/ambiente_prima.ogg")
const MUSICA := preload("res://Game/Audio/Musica/titolo.ogg")
const PASSI := [preload("res://Game/Audio/Passi/legno_1.wav"), preload("res://Game/Audio/Passi/legno_2.wav"),
		preload("res://Game/Audio/Passi/legno_3.wav"), preload("res://Game/Audio/Passi/legno_4.wav"),
		preload("res://Game/Audio/Passi/legno_5.wav"), preload("res://Game/Audio/Passi/legno_6.wav")]
const VELOCITA := preload("res://Catalogo/Civili/walk_speed.tres")

const ALTEZZA_OCCHI := 1.68
const NOMI := {"MARTA": Color("#e9c39a"), "ISABELLE": Color("#f2d77e")}
const COLORE_LUCIUS := Color("#bcd0d8")
## Seduta del divano: piano dei cuscini.
const DIVANO_SEDUTA := 0.49
const POSTO_ISABELLE := Vector3(3.22, 0, -3.40)
const SPECCHIO := Vector3(-2.08, 0, -7.32)
## Maniglia della porta d'ingresso, lato stanza (l'anta sta a z -1,315).
const MANIGLIA := Vector3(2.55, 1.03, -1.43)
const LUNGHEZZA_FILO := 0.21

## Scena da caricare a fine clip (vuota: la clip resta sul nero ed emette solo `finita`).
@export_file("*.tscn") var scena_successiva := ""
## Se vero, la scena successiva si carica passando dalla schermata di caricamento (Game/UI/Caricamento.tscn):
## così all'inizio della partita, dove dopo la clip si costruisce la torre della Fase 1.
@export var passa_dal_caricamento := false

@onready var set_31c: Node3D = $Set
@onready var marta: Node3D = $Compagna
@onready var isabelle: Node3D = $Figlia

var camera: Camera3D
var lucius: Node3D
var scheletro_lucius: Skeleton3D
var mano_lucius: SkeletonModifier3D
var meta_mano_lucius: Node3D
var mani_isabelle: Array[SkeletonModifier3D] = []
var mete_isabelle: Array[Node3D] = []
var volto_marta: SkeletonModifier3D
var _presa: SkeletonModifier3D
var dita_lucius: SkeletonModifier3D
var volto_isabelle: SkeletonModifier3D
var sguardo_isabelle: LookAtModifier3D
var sguardo_marta: LookAtModifier3D
var bersaglio_sguardo: Node3D

# Camera: posizione e punto guardato, inseguiti con morbidezza; passo e respiro sopra.
var occhio := Vector3(0.95, ALTEZZA_OCCHI, -4.5)
var mira := Vector3(2.9, 1.0, -3.3)
var _occhio_attuale := Vector3.ZERO
var _mira_attuale := Vector3.ZERO
var in_cammino := 0.0
var _fase_passo := 0.0
var _ultimo_passo := 0
var inclinazione := 0.0
var tempo := 0.0

# Ciondolo: filo da una cima all'anello. Oscilla come un pendolo, oppure va teso fino al palmo.
enum Ciondolo {MANO_ISABELLE, NASCOSTO}
var stato_ciondolo := Ciondolo.MANO_ISABELLE
var filo: MeshInstance3D
## Il tratto di filo che dalla mano di Lucius torna al collo.
var filo_collo: MeshInstance3D
var anello: Node3D
var angolo_ciondolo := 0.4
var velocita_ciondolo := 0.0
var spinta_ciondolo := 0.0
var smorzamento := 0.25
## Dove Isabelle tiene la mano con il ciondolo: 0 libera (la mano la guida la regia),
## 1 seduta, davanti al mento; 2 in piedi, davanti alla pancia. Il bersaglio si sposta morbido.
var _mano_isabelle := 0

var sottotitolo: RichTextLabel
var didascalia: Label
var nero: ColorRect
var palpebre: Array[ColorRect] = []
var bande: Array[ColorRect] = []
var ambiente: AudioStreamPlayer
var musica: AudioStreamPlayer
var passi: AudioStreamPlayer
var battito: AudioStreamPlayer
var dialoghi: AudioStreamPlayer
var _battito_attivo := false
var _fase_battito := 0.0
var _chiusa := false


func _ready() -> void:
	set_31c.set_process_unhandled_key_input(false)
	_crea_camera()
	_crea_lucius()
	_crea_interfaccia()
	_crea_audio()
	_crea_ciondolo()
	_occhio_attuale = occhio
	_mira_attuale = mira
	await _prepara_famiglia()
	# Nel nero iniziale si compilano gli shader: la regia parte quando il rendering è stabile.
	var stabili := 0
	var inizio := Time.get_ticks_msec()
	while stabili < 20 and Time.get_ticks_msec() - inizio < 12000:
		await get_tree().process_frame
		# Saltata (Esc) durante il nero iniziale: la scena se ne va, la regia non deve partire.
		if _chiusa or not is_inside_tree():
			return
		stabili = stabili + 1 if get_process_delta_time() < 0.05 else 0
	_recita()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_chiudi()


# --- Costruzione -------------------------------------------------------------------------

func _crea_camera() -> void:
	camera = Camera3D.new()
	camera.name = "OcchiDiLucius"
	camera.fov = 66.0
	camera.near = 0.03
	camera.far = 650.0
	add_child(camera)
	camera.make_current()
	bersaglio_sguardo = Node3D.new()
	camera.add_child(bersaglio_sguardo)
	bersaglio_sguardo.position = Vector3(0, -0.03, 0)


## Il corpo di Lucius segue la camera. Lo shader ne mostra solo il braccio destro, che la
## cinematica inversa porta dove serve (il ciondolo, la guancia di Isabelle, la maniglia).
func _crea_lucius() -> void:
	lucius = CORPO_LUCIUS.instantiate()
	lucius.name = "CorpoDiLucius"
	add_child(lucius)
	var ap := lucius.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	ap.play(&"idle")
	scheletro_lucius = lucius.find_child("Skeleton3D", true, false) as Skeleton3D
	var braccio := {}
	for i in scheletro_lucius.get_bone_count():
		var osso := i
		while osso >= 0:
			if scheletro_lucius.get_bone_name(osso).ends_with("R UpperArm"):
				braccio[i] = true
				break
			osso = scheletro_lucius.get_bone_parent(osso)
	for mi: MeshInstance3D in lucius.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var maschera := PackedFloat32Array()
		maschera.resize(128)
		if mi.skin:
			for b in mi.skin.get_bind_count():
				var osso := mi.skin.get_bind_bone(b)
				if osso < 0:
					osso = scheletro_lucius.find_bone(mi.skin.get_bind_name(b))
				maschera[b] = 1.0 if braccio.has(osso) else 0.0
		for s in mi.mesh.get_surface_count():
			var origine := mi.get_active_material(s) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = SHADER_BRACCIO
			if origine:
				mat.set_shader_parameter("albedo_tex", origine.albedo_texture)
				mat.set_shader_parameter("ruvidita", origine.roughness)
			mat.set_shader_parameter("maschera", maschera)
			mi.set_surface_override_material(s, mat)
	meta_mano_lucius = Node3D.new()
	add_child(meta_mano_lucius)
	# Gomito in basso e verso l'esterno destro (nel riferimento del corpo -X è la destra).
	mano_lucius = _ik(scheletro_lucius, "Bip01", "R", meta_mano_lucius, Vector3(-0.9, -0.8, -0.25))
	# Dita distese per la carezza: a riposo la mano dei Rocketbox è semichiusa.
	dita_lucius = PRESA.new()
	var aperte := {}
	for d in ["1", "2", "3", "4"]:
		for j in ["", "1", "2"]:
			aperte["Bip01 R Finger%s%s" % [d, j]] = Vector3(0, 0, -18)
	dita_lucius.giri = aperte
	dita_lucius.influence = 0.0
	scheletro_lucius.add_child(dita_lucius)


func _ik(sk: Skeleton3D, prefisso: String, lato: String, meta: Node3D, polo: Vector3) -> SkeletonModifier3D:
	var m: SkeletonModifier3D = IK.new()
	m.dito = "%s %s Finger1" % [prefisso, lato]
	m.omero = "%s %s UpperArm" % [prefisso, lato]
	m.avambraccio = "%s %s Forearm" % [prefisso, lato]
	m.mano = "%s %s Hand" % [prefisso, lato]
	m.bersaglio = meta
	m.polo = polo
	m.influence = 0.0
	sk.add_child(m)
	return m


func _crea_interfaccia() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 8
	add_child(strato)
	for alto in [true, false]:
		var banda := ColorRect.new()
		banda.color = Color.BLACK
		banda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banda.anchor_right = 1.0
		if not alto:
			banda.anchor_top = 1.0
			banda.anchor_bottom = 1.0
		strato.add_child(banda)
		bande.append(banda)
	var altezza := get_viewport().get_visible_rect().size.y * 0.105
	bande[0].offset_bottom = altezza
	bande[1].offset_top = -altezza
	# Palpebre di Lucius: si chiudono dall'alto e dal basso.
	for alto in [true, false]:
		var p := ColorRect.new()
		p.color = Color("#050404")
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.anchor_right = 1.0
		p.anchor_top = 0.0 if alto else 1.0
		p.anchor_bottom = 0.0 if alto else 1.0
		strato.add_child(p)
		palpebre.append(p)
	nero = ColorRect.new()
	nero.color = Color.BLACK
	nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(nero)
	sottotitolo = RichTextLabel.new()
	sottotitolo.bbcode_enabled = true
	sottotitolo.fit_content = true
	sottotitolo.scroll_active = false
	sottotitolo.anchor_left = 0.12
	sottotitolo.anchor_right = 0.88
	sottotitolo.anchor_top = 0.80
	sottotitolo.anchor_bottom = 0.885
	sottotitolo.add_theme_font_size_override("normal_font_size", 25)
	sottotitolo.add_theme_color_override("default_color", Color("#f1ece2"))
	sottotitolo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	sottotitolo.add_theme_constant_override("shadow_offset_x", 2)
	sottotitolo.add_theme_constant_override("shadow_offset_y", 2)
	sottotitolo.add_theme_constant_override("shadow_outline_size", 7)
	sottotitolo.modulate.a = 0.0
	sottotitolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(sottotitolo)
	didascalia = Label.new()
	didascalia.anchor_left = 0.06
	didascalia.anchor_top = 0.83
	didascalia.anchor_right = 0.6
	didascalia.anchor_bottom = 0.9
	didascalia.add_theme_font_size_override("font_size", 22)
	didascalia.add_theme_color_override("font_color", Color("#d9d2c0"))
	didascalia.modulate.a = 0.0
	strato.add_child(didascalia)


func _crea_audio() -> void:
	ambiente = AudioStreamPlayer.new()
	ambiente.stream = AMBIENTE
	ambiente.volume_db = -60.0
	add_child(ambiente)
	musica = AudioStreamPlayer.new()
	musica.stream = MUSICA
	musica.volume_db = -60.0
	add_child(musica)
	passi = AudioStreamPlayer.new()
	passi.volume_db = -16.0
	add_child(passi)
	battito = AudioStreamPlayer.new()
	var generatore := AudioStreamGenerator.new()
	generatore.mix_rate = 22050.0
	generatore.buffer_length = 0.25
	battito.stream = generatore
	battito.volume_db = -5.0
	add_child(battito)
	dialoghi = AudioStreamPlayer.new()
	add_child(dialoghi)


func _prepara_famiglia() -> void:
	for p: Node3D in [marta, isabelle]:
		var ap := p.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for clip in [&"sit_relaxed", &"sit_look", &"crouch", &"drink_idle", &"work", &"talk_relaxed",
				&"listen_relaxed", &"talk_excited", &"listen_sad", &"walk_slow", &"run_slow", &"laugh",
				&"wave_small", &"touch_hair"]:
			if ap.has_animation(clip):
				ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	# Marta al bancone della cucina, di spalle; Isabelle sul divano, contro il bracciolo nord.
	# Un passo indietro dal bancone: con la clip «work» le mani entravano nel mobile.
	marta.position = Vector3(-2.70, 0, -3.05)
	marta.rotation.y = -PI * 0.5
	marta.interpreta(&"work", 0.0)
	isabelle.position = POSTO_ISABELLE
	isabelle.rotation.y = -PI * 0.5
	isabelle.interpreta(&"sit_relaxed", 0.0)
	sguardo_isabelle = _sguardo(isabelle)
	sguardo_marta = _sguardo(marta)
	var sk_i := isabelle.find_child("Skeleton3D", true, false) as Skeleton3D
	var sk_m := marta.find_child("Skeleton3D", true, false) as Skeleton3D
	volto_isabelle = VOLTO.new()
	volto_isabelle.prefisso = "Bip02"
	# Con 0,9 restava una fessura fra le palpebre: 1,05 chiude con una linea pulita.
	volto_isabelle.chiusura_palpebra = 1.05
	volto_isabelle.apertura_bocca = 6.0
	sk_i.add_child(volto_isabelle)
	volto_marta = VOLTO.new()
	sk_m.add_child(volto_marta)
	for lato in ["R", "L"]:
		var meta := Node3D.new()
		add_child(meta)
		mete_isabelle.append(meta)
		mani_isabelle.append(_ik(sk_i, "Bip02", lato, meta, Vector3(-0.7 if lato == "R" else 0.7, -1, -0.3)))
	_presa = PRESA.new()
	_presa.giri = PIZZICO
	_presa.pollice = "Bip02 R Finger02"
	_presa.indice = "Bip02 R Finger12"
	sk_i.add_child(_presa)
	await get_tree().process_frame
	await get_tree().process_frame
	_siedi_isabelle()


## Alza Isabelle finché il bacino poggia sul cuscino: i piedi restano sospesi, come a quell'età.
func _siedi_isabelle() -> void:
	var bacino := _osso(isabelle, "Bip02 Pelvis")
	var sotto := bacino.y - isabelle.global_position.y - 0.085
	isabelle.position.y = maxf(0.0, DIVANO_SEDUTA - sotto)


## Modificatore che volta la testa verso gli occhi di Lucius. Gli assi si ricavano dalla posa
## di riposo, così vale per lo scheletro adulto (Bip01) e per quello della bambina (Bip02).
func _sguardo(persona: Node3D) -> LookAtModifier3D:
	var sk := persona.find_child("Skeleton3D", true, false) as Skeleton3D
	var osso := -1
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with(" Head"):
			osso = i
	var riposo: Basis = (sk.global_transform * sk.get_bone_global_rest(osso)).basis.orthonormalized()
	var avanti := persona.global_basis.z.normalized()
	var assi := [riposo.x, -riposo.x, riposo.y, -riposo.y, riposo.z, -riposo.z]
	var migliore := 0
	for i in assi.size():
		if (assi[i] as Vector3).dot(avanti) > (assi[migliore] as Vector3).dot(avanti):
			migliore = i
	var su := 0
	for i in 3:
		if absf(riposo[i].dot(Vector3.UP)) > absf(riposo[su].dot(Vector3.UP)):
			su = i
	var m := LookAtModifier3D.new()
	sk.add_child(m)
	m.bone_name = sk.get_bone_name(osso)
	m.forward_axis = migliore
	m.primary_rotation_axis = su
	m.use_secondary_rotation = true
	m.use_angle_limitation = true
	m.set("primary_limit_angle", deg_to_rad(70))
	m.set("secondary_limit_angle", deg_to_rad(35))
	m.duration = 0.6
	m.transition_type = Tween.TRANS_SINE
	m.ease_type = Tween.EASE_IN_OUT
	m.target_node = m.get_path_to(bersaglio_sguardo)
	m.influence = 0.0
	return m


## Il ciondolo di Isabelle: un anello d'ottone e una perla su un filo rosso.
func _crea_ciondolo() -> void:
	filo = MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.0019
	cilindro.bottom_radius = 0.0019
	cilindro.height = 1.0
	cilindro.radial_segments = 6
	filo.mesh = cilindro
	var rosso := StandardMaterial3D.new()
	rosso.albedo_color = Color("#a3231f")
	rosso.roughness = 0.8
	filo.material_override = rosso
	filo.top_level = true
	add_child(filo)
	filo_collo = filo.duplicate() as MeshInstance3D
	add_child(filo_collo)
	filo_collo.hide()
	anello = Node3D.new()
	anello.top_level = true
	add_child(anello)
	var toro := TorusMesh.new()
	toro.inner_radius = 0.016
	toro.outer_radius = 0.026
	toro.rings = 20
	toro.ring_segments = 10
	var corpo := MeshInstance3D.new()
	corpo.mesh = toro
	corpo.rotation_degrees.x = 90
	corpo.position = Vector3(0, -0.026, 0)
	var ottone := StandardMaterial3D.new()
	ottone.albedo_color = Color("#d6b25e")
	ottone.metallic = 0.85
	ottone.roughness = 0.28
	corpo.material_override = ottone
	anello.add_child(corpo)
	var perla := MeshInstance3D.new()
	var sfera := SphereMesh.new()
	sfera.radius = 0.0095
	sfera.height = 0.019
	perla.mesh = sfera
	perla.position = Vector3(0, 0.004, 0)
	var madreperla := StandardMaterial3D.new()
	madreperla.albedo_color = Color("#efe7da")
	madreperla.roughness = 0.2
	perla.material_override = madreperla
	anello.add_child(perla)


# --- Ogni frame --------------------------------------------------------------------------

func _process(delta: float) -> void:
	tempo += delta
	_occhio_attuale = _occhio_attuale.lerp(occhio, 1.0 - exp(-delta * 3.0))
	var k_mira := 1.0 - exp(-delta * 2.4)
	var da := _mira_attuale - _occhio_attuale
	var verso := mira - _occhio_attuale
	if da.length() > 0.05 and verso.length() > 0.05:
		_mira_attuale = _occhio_attuale + da.normalized().slerp(verso.normalized(), k_mira) \
				* lerpf(da.length(), verso.length(), k_mira)
	else:
		_mira_attuale = _mira_attuale.lerp(mira, k_mira)
	var oscillazione := Vector3.ZERO
	if in_cammino > 0.01:
		_fase_passo += delta * 1.8 * PI
		oscillazione.y = (absf(sin(_fase_passo)) * 0.032 - 0.016) * in_cammino
		oscillazione.x = sin(_fase_passo) * 0.010 * in_cammino
		var passo := int(_fase_passo / PI)
		if passo != _ultimo_passo:
			_ultimo_passo = passo
			passi.stream = PASSI[randi() % PASSI.size()]
			passi.pitch_scale = randf_range(0.92, 1.05)
			passi.play()
	# Respiro e un minimo di deriva della testa: la camera non è mai ferma del tutto.
	oscillazione.y += sin(tempo * 1.55) * 0.004
	oscillazione.x += sin(tempo * 0.37) * 0.003
	var posa := Transform3D(Basis(), _occhio_attuale)
	if not _occhio_attuale.is_equal_approx(_mira_attuale):
		posa = posa.looking_at(_mira_attuale, Vector3.UP)
	posa.origin += posa.basis * oscillazione
	posa.basis = posa.basis * Basis(Vector3.FORWARD, inclinazione + sin(tempo * 0.53) * 0.004)
	camera.global_transform = posa
	_segui_corpo()
	_aggiorna_ciondolo(delta)
	if _mano_isabelle > 0:
		var avanti := isabelle.global_basis.z.normalized()
		var destra := -isabelle.global_basis.x.normalized()
		var voluta: Vector3
		if _mano_isabelle == 1:
			# Mano all'altezza del mento, un po' in fuori: l'anello oscilla lontano dalle gambe.
			voluta = _testa_isabelle() + avanti * 0.24 + Vector3.DOWN * (0.10 + sin(tempo * 0.9) * 0.012) \
					+ destra * (0.15 + sin(tempo * 0.6) * 0.012)
		else:
			voluta = _osso(isabelle, "Bip02 Spine2") + avanti * 0.30 + destra * 0.08 + Vector3.DOWN * 0.02
		var m := mete_isabelle[0]
		m.global_position = m.global_position.lerp(voluta, 1.0 - exp(-delta * 4.0))
	# Il braccio di Lucius si vede solo mentre agisce: a riposo pende fuori dal corpo invisibile.
	lucius.visible = mano_lucius.influence > 0.04
	if _battito_attivo:
		_riempi_battito()


## Il corpo di Lucius sta sotto gli occhi: la testa nella camera, girato come lo sguardo.
func _segui_corpo() -> void:
	var avanti := -camera.global_basis.z
	avanti.y = 0.0
	if avanti.length() < 0.01:
		return
	avanti = avanti.normalized()
	lucius.global_rotation = Vector3(0, atan2(avanti.x, avanti.z), 0)
	var occhi := _osso(lucius, "Bip01 Head") + avanti * 0.10 + Vector3.UP * 0.07
	lucius.global_position += camera.global_position - occhi


func _osso(persona: Node3D, nome: String) -> Vector3:
	var sk := persona.find_child("Skeleton3D", true, false) as Skeleton3D
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(nome))).origin


func _testa_isabelle() -> Vector3:
	return _osso(isabelle, "Bip02 Head") + Vector3(0, 0.07, 0)


func _avanti_piano() -> Vector3:
	var avanti := -camera.global_basis.z
	avanti.y = 0.0
	return avanti.normalized()


func _collo_lucius() -> Vector3:
	return camera.global_position + _avanti_piano() * 0.06 + Vector3.DOWN * 0.24


func _aggiorna_ciondolo(delta: float) -> void:
	if stato_ciondolo == Ciondolo.NASCOSTO:
		filo.hide()
		filo_collo.hide()
		anello.hide()
		return
	var cima: Vector3 = _presa.punto_presa
	var g := 9.81 / LUNGHEZZA_FILO
	var acc := -g * sin(angolo_ciondolo) - smorzamento * velocita_ciondolo
	velocita_ciondolo += (acc + spinta_ciondolo * cos(tempo * sqrt(g))) * delta
	angolo_ciondolo += velocita_ciondolo * delta
	var lato := camera.global_basis.x
	lato.y = 0.0
	lato = lato.normalized()
	var fondo := cima + (Vector3.DOWN * cos(angolo_ciondolo) + lato * sin(angolo_ciondolo)) * LUNGHEZZA_FILO
	_tendi(filo, cima, fondo)
	filo_collo.hide()
	anello.show()
	anello.global_transform = Transform3D(Basis.looking_at(_avanti_piano()), fondo)


func _tendi(f: MeshInstance3D, da: Vector3, a: Vector3) -> void:
	f.show()
	var tratto := a - da
	var base := Basis()
	if tratto.length() > 0.001:
		var y := -tratto.normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		base = Basis(x, y, x.cross(y))
	f.global_transform = Transform3D(base.scaled_local(Vector3(1, maxf(tratto.length(), 0.001), 1)), (da + a) * 0.5)


func _riempi_battito() -> void:
	var gen := battito.get_stream_playback() as AudioStreamGeneratorPlayback
	if gen == null:
		return
	for i in gen.get_frames_available():
		_fase_battito += 1.0 / 22050.0
		var t := fmod(_fase_battito, 0.92)
		var a := 0.0
		for colpo: float in [0.0, 0.24]:
			var d := t - colpo
			if d >= 0.0 and d < 0.16:
				a += sin(TAU * (52.0 - d * 120.0) * d) * exp(-d * 26.0) * (1.0 if colpo == 0.0 else 0.65)
		gen.push_frame(Vector2(a, a) * 0.9)


# --- Strumenti di regia ------------------------------------------------------------------

func _attendi(secondi: float) -> void:
	if _chiusa:
		return
	await get_tree().create_timer(secondi).timeout


func _riproduci_battuta(audio: AudioStream) -> void:
	if not _chiusa:
		dialoghi.stream = audio
		dialoghi.play()


## Una battuta: il nome davanti per Marta e Isabelle, il colore freddo per Lucius.
## Chi parla muove la bocca per la durata della battuta.
func _battuta(chi: String, testo: String, durata: float, audio: AudioStream = null) -> void:
	if _chiusa:
		return
	if audio:
		_riproduci_battuta(audio)
	if chi == "LUCIUS":
		sottotitolo.text = "[center][color=#%s]%s[/color][/center]" % [COLORE_LUCIUS.to_html(false), testo]
	else:
		sottotitolo.text = "[center][color=#%s]%s[/color]   %s[/center]" % [
				(NOMI[chi] as Color).to_html(false), chi.capitalize(), testo]
	var volto: SkeletonModifier3D = volto_marta if chi == "MARTA" else (volto_isabelle if chi == "ISABELLE" else null)
	if volto:
		volto.parla = true
		get_tree().create_timer(maxf(0.6, durata * 0.85)).timeout.connect(func(): volto.parla = false)
	var t := create_tween()
	t.tween_property(sottotitolo, "modulate:a", 1.0, 0.22)
	t.tween_interval(durata)
	t.tween_property(sottotitolo, "modulate:a", 0.0, 0.32)
	await t.finished


func _dissolvi(verso: float, durata: float) -> void:
	await create_tween().tween_property(nero, "color:a", verso, durata).finished


## Lucius chiude (true) o apre gli occhi.
func _occhi(chiusi: bool, durata: float) -> void:
	var meta := get_viewport().get_visible_rect().size.y * (0.52 if chiusi else 0.0)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(palpebre[0], "offset_bottom", meta, durata)
	t.tween_property(palpebre[1], "offset_top", -meta, durata)
	await t.finished


func _volume(lettore: AudioStreamPlayer, db: float, durata: float) -> void:
	if not lettore.playing:
		lettore.play()
	create_tween().tween_property(lettore, "volume_db", db, durata)


func _cammina_lucius(verso: Vector3, punto: Vector3, durata: float) -> void:
	create_tween().tween_property(self, "in_cammino", 1.0, 0.45)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "occhio", verso, durata)
	_guarda_verso(punto, durata * 0.85)
	await get_tree().create_timer(maxf(0.1, durata - 0.45)).timeout
	create_tween().tween_property(self, "in_cammino", 0.0, 0.5)
	await t.finished


## Gira lo sguardo verso `punto` ruotando la direzione (non spostando il punto in linea retta,
## che nelle svolte ampie passerebbe vicino agli occhi e farebbe scattare la camera).
func _guarda_verso(punto: Vector3, durata: float) -> void:
	var da := mira - occhio
	var giro := func(t: float) -> void:
		# La direzione d'arrivo si ricalcola dalla posizione attuale: Lucius può camminare intanto.
		var a := punto - occhio
		var verso := da.normalized().slerp(a.normalized(), t)
		mira = occhio + verso * lerpf(da.length(), a.length(), t)
	await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT) \
			.tween_method(giro, 0.0, 1.0, durata).finished


## Per le svolte ampie (quasi mezzo giro): interpola l'angolo orizzontale e l'inclinazione,
## non la direzione 3D, che fra due versi quasi opposti cambierebbe asse e torcerebbe la vista.
func _gira_verso(punto: Vector3, durata: float) -> void:
	var da := mira - occhio
	var giro_da := atan2(da.x, da.z)
	var su_da := atan2(da.y, Vector2(da.x, da.z).length())
	var giro := func(t: float) -> void:
		var a := punto - occhio
		var giro_a := atan2(a.x, a.z)
		var su_a := atan2(a.y, Vector2(a.x, a.z).length())
		var g := giro_da + wrapf(giro_a - giro_da, -PI, PI) * t
		# A metà giro lo sguardo si alza verso l'orizzonte, come quando ci si volta.
		var p := minf(lerpf(su_da, su_a, t) + sin(t * PI) * 0.3, 0.05)
		var lunghezza := lerpf(da.length(), a.length(), t)
		mira = occhio + Vector3(sin(g) * cos(p), sin(p), cos(g) * cos(p)) * lunghezza
	await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT) \
			.tween_method(giro, 0.0, 1.0, durata).finished


func _guarda(m: LookAtModifier3D, quanto: float, durata := 0.8) -> void:
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(m, "influence", quanto, durata)


func _velocita(persona: Node3D, clip: StringName) -> float:
	var nome := "Female_Child_01" if persona == isabelle else "Female_Adult_01"
	var v := float(VELOCITA.get_meta("metri_al_secondo")[nome])
	return v * (0.62 if clip == &"walk_slow" else 1.0)


## Cammina lungo `punti`: prima si gira sul posto, poi va, e rallenta nell'ultimo tratto.
func _cammina(persona: Node3D, punti: Array, clip := &"walk", arrivo := &"idle") -> void:
	var velocita := _velocita(persona, clip)
	var ap := persona.find_child("AnimationPlayer", true, false) as AnimationPlayer
	await _volta(persona, punti[0], 0.45)
	persona.interpreta(clip, 0.35)
	for i in punti.size():
		var p: Vector3 = punti[i]
		var tratto := p - persona.position
		tratto.y = 0.0
		if tratto.length() < 0.02:
			continue
		var giro := atan2(tratto.x, tratto.z)
		var t := create_tween().set_parallel()
		t.tween_property(persona, "rotation:y", _angolo_vicino(persona.rotation.y, giro), 0.4) \
				.set_trans(Tween.TRANS_SINE)
		var durata := tratto.length() / velocita
		var ultimo := i == punti.size() - 1
		if ultimo:
			durata *= 1.15
			create_tween().tween_property(ap, "speed_scale", 0.75, durata).set_delay(durata * 0.4)
		t.tween_property(persona, "position", p, durata) \
				.set_trans(Tween.TRANS_SINE if ultimo else Tween.TRANS_LINEAR).set_ease(Tween.EASE_OUT)
		await t.finished
	ap.speed_scale = 1.0
	persona.interpreta(arrivo, 0.45)


func _volta(persona: Node3D, punto: Vector3, durata := 0.6) -> void:
	var d := punto - persona.position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(persona, "rotation:y",
			_angolo_vicino(persona.rotation.y, atan2(d.x, d.z)), durata).finished


func _angolo_vicino(da: float, a: float) -> float:
	return da + wrapf(a - da, -PI, PI)


func _ik_morbido(m: SkeletonModifier3D, quanto: float, durata: float) -> void:
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(m, "influence", quanto, durata)


func _porta_mano(meta: Node3D, punto: Vector3, durata: float) -> void:
	await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT) \
			.tween_property(meta, "global_position", punto, durata).finished


# --- Regia -------------------------------------------------------------------------------

func _recita() -> void:
	# 1 · Buio
	_volume(ambiente, -21.0, 4.0)
	_mano_isabelle = 1
	mete_isabelle[0].global_position = _testa_isabelle() + isabelle.global_basis.z * 0.24
	mani_isabelle[0].giro_mano = Vector3(0, 0, 40)
	_ik_morbido(mani_isabelle[0], 0.9, 0.1)
	angolo_ciondolo = 0.45
	spinta_ciondolo = 2.4
	await _attendi(1.2)
	didascalia.text = ""
	create_tween().tween_property(didascalia, "modulate:a", 1.0, 0.6)
	var titolo := "APARTMENT 31C — 05:31"
	for i in titolo.length():
		didascalia.text = titolo.substr(0, i + 1)
		await _attendi(0.06)
	await _attendi(2.4)
	create_tween().tween_property(didascalia, "modulate:a", 0.0, 1.0)

	# 2 · La soglia: appena oltre la porta della camera. A sinistra il divano, a destra la cucina.
	_dissolvi(0.0, 2.8)
	await _attendi(4.6)
	await _guarda_verso(Vector3(-2.7, 1.3, -3.05), 2.6)
	await _battuta("MARTA", "You're up. Coffee's on the table.", 2.4,
			preload("res://Game/Intro/Battute/01_marta_coffee.wav"))

	# 3 · La cucina
	await _cammina_lucius(Vector3(-0.35, ALTEZZA_OCCHI, -4.0), Vector3(-2.7, 1.4, -3.1), 3.6)
	marta.interpreta(&"drink_idle", 0.5)
	await _volta(marta, Vector3(-0.35, 0, -4.0), 1.0)
	_guarda(sguardo_marta, 1.0)
	await _attendi(0.8)
	marta.interpreta(&"talk_relaxed", 0.4)
	await _battuta("MARTA", "She's been up since five. Says she couldn't sleep.", 2.6,
			preload("res://Game/Intro/Battute/02_marta_since_five.wav"))
	await _attendi(0.4)
	marta.interpreta(&"drink_idle", 0.5)
	await _battuta("MARTA", "I think she knows what today is.", 2.5,
			preload("res://Game/Intro/Battute/03_marta_today.wav"))
	await _attendi(0.8)
	_guarda(sguardo_marta, 0.0, 1.0)
	# Va dritta al bagno, passando dal centro del vano porta.
	_cammina(marta, [Vector3(-2.67, 0, -4.6), Vector3(-2.67, 0, -6.95), SPECCHIO], &"walk_slow", &"touch_hair")
	var segui := create_tween()
	segui.tween_property(self, "mira", Vector3(-2.6, 1.45, -4.7), 2.6).set_trans(Tween.TRANS_SINE)
	segui.tween_property(self, "mira", Vector3(-2.65, 1.4, -6.2), 2.6).set_trans(Tween.TRANS_SINE)
	await _attendi(6.2)

	# 4 · Il ciondolo
	await _guarda_verso(Vector3(3.1, 0.9, -3.4), 2.0)
	_guarda(sguardo_isabelle, 1.0)
	spinta_ciondolo = 3.2
	await _battuta("ISABELLE", "Dad. Dad, look. It doesn't stop.", 2.2,
			preload("res://Game/Intro/Battute/04_isabelle_dad_look.wav"))
	await _cammina_lucius(Vector3(2.30, ALTEZZA_OCCHI, -2.62), Vector3(3.15, 0.92, -3.4), 3.6)
	# Si accovaccia davanti al divano: ora sono alla stessa altezza.
	var giu := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	giu.tween_property(self, "occhio", Vector3(2.36, 1.08, -2.70), 1.7)
	giu.tween_property(self, "mira", _testa_isabelle() + Vector3(0, -0.14, 0), 1.7)
	_volume(musica, -25.0, 6.0)
	await giu.finished
	await _attendi(0.5)
	await _battuta("ISABELLE", "Is your machine like this?", 2.0,
			preload("res://Game/Intro/Battute/05_isabelle_machine.wav"))
	await _attendi(0.5)
	await _battuta("LUCIUS", "A little. Mine is much bigger.", 2.2,
			preload("res://Game/Intro/Battute/06_lucius_much_bigger.wav"))
	await _attendi(0.4)
	await _battuta("ISABELLE", "Does it go back and forth too?", 2.0,
			preload("res://Game/Intro/Battute/07_isabelle_back_forth.wav"))
	await _attendi(0.6)
	await _battuta("LUCIUS", "Back and forth. Like you, between the sofa and the fridge.", 2.8,
			preload("res://Game/Intro/Battute/08_lucius_sofa_fridge.wav"))
	# Ride: la mano scende in grembo per un momento.
	isabelle.interpreta(&"sit_look", 0.4)
	volto_isabelle.parla = true
	_riproduci_battuta(preload("res://Game/Intro/Battute/isabelle_risata_divano.wav"))
	await _attendi(1.6)
	volto_isabelle.parla = false
	isabelle.interpreta(&"sit_relaxed", 0.8)
	spinta_ciondolo = 0.0
	smorzamento = 1.4

	# 5 · Il nodo
	_volume(ambiente, -27.0, 3.0)
	await _attendi(1.4)
	_guarda(sguardo_isabelle, 0.3, 0.8)
	await _battuta("ISABELLE", "Mum says today is important.", 2.4,
			preload("res://Game/Intro/Battute/09_isabelle_today.wav"))
	_guarda(sguardo_isabelle, 1.0, 0.6)
	await _attendi(0.8)
	await _battuta("LUCIUS", "Very important.", 1.8,
			preload("res://Game/Intro/Battute/10_lucius_important.wav"))
	await _attendi(0.9)
	# Scende dal divano, lontana dal bordo, e gli viene vicino con il ciondolo fra le dita.
	# La mano resta davanti alla pancia: l'anello pende libero, lontano dalle gambe.
	_mano_isabelle = 2
	isabelle.interpreta(&"stand_up", 0.3)
	var verso_lucius := Vector3(occhio.x, 0, occhio.z)
	var davanti := Vector3(2.70, 0, -3.04)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(isabelle, "position", davanti, 2.8)
	_guarda_verso(_testa_isabelle() + Vector3(0, 0.3, 0), 2.8)
	# Lui si tira su sulle ginocchia: resta più basso di lei, ma non la guarda dal pavimento.
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self, "occhio:y", 1.2, 2.4)
	await _attendi(2.9)
	isabelle.interpreta(&"idle", 0.5)
	await _volta(isabelle, verso_lucius, 0.5)
	var vicina := verso_lucius.lerp(davanti, 0.68)
	_cammina(isabelle, [vicina], &"walk_slow")
	_guarda_verso(_testa_isabelle() + Vector3(0, 0.05, 0), 1.4)
	await _attendi(1.5)
	_guarda(sguardo_isabelle, 1.0, 0.4)
	await _battuta("ISABELLE", "Lean in. I've got something for you.", 2.2,
			preload("res://Game/Intro/Battute/11_isabelle_lean_in.wav"))
	# Lucius china la testa verso di lei. Le sue braccia gli passano sopra, fuori campo:
	# si capisce dal suo petto che si avvicina e dal peso del filo, non serve vederlo.
	_volume(musica, -32.0, 1.5)
	_mano_isabelle = 0
	var testa_l := camera.global_position
	var avanti_l := _avanti_piano()
	var lato_l := avanti_l.cross(Vector3.UP)
	_guarda_verso(_osso(isabelle, "Bip02 Spine1") + Vector3.DOWN * 0.08, 1.5)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "occhio", occhio + avanti_l * 0.06 + Vector3.DOWN * 0.05, 1.5)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(isabelle, "position", verso_lucius.lerp(davanti, 0.55), 1.2)
	# Gomiti bassi e vicini al corpo: le braccia salgono davanti a lei, non si aprono di lato.
	mani_isabelle[0].polo = Vector3(-0.25, -1, 0.25)
	mani_isabelle[1].polo = Vector3(0.25, -1, 0.25)
	await _attendi(1.2)
	for i in 2:
		var verso := 1.0 if i == 0 else -1.0
		if i == 1:
			mete_isabelle[i].global_position = _osso(isabelle, "Bip02 L Hand")
		_ik_morbido(mani_isabelle[i], 1.0, 0.6)
		_porta_mano(mete_isabelle[i], testa_l - avanti_l * 0.03 - lato_l * verso * 0.12 + Vector3.UP * 0.16, 1.3)
	# Il ciondolo esce di campo con la mano che sale: da qui in poi è al collo di lui.
	await _attendi(0.35)
	stato_ciondolo = Ciondolo.NASCOSTO
	await _attendi(1.45)
	for i in 2:
		var verso := 1.0 if i == 0 else -1.0
		_porta_mano(mete_isabelle[i], testa_l - avanti_l * 0.12 - lato_l * verso * 0.1 + Vector3.DOWN * 0.02, 0.9)
	await _attendi(1.2)
	# Lei abbassa le braccia e fa un passo indietro; lui rialza la testa.
	for i in 2:
		_ik_morbido(mani_isabelle[i], 0.0, 0.9)
	get_tree().create_timer(1.0).timeout.connect(func():
		mani_isabelle[0].polo = Vector3(-0.7, -1, -0.3)
		mani_isabelle[1].polo = Vector3(0.7, -1, -0.3))
	create_tween().tween_property(_presa, "influence", 0.0, 0.6)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(isabelle, "position", vicina.lerp(davanti, 0.4), 1.1)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "occhio", occhio - avanti_l * 0.06 + Vector3.UP * 0.05, 1.3)
	await _attendi(0.3)
	await _guarda_verso(_testa_isabelle() + Vector3.DOWN * 0.1, 1.4)
	await _attendi(0.4)
	await _battuta("ISABELLE", "There. So it knows the way back.", 2.8,
			preload("res://Game/Intro/Battute/12_isabelle_way_back.wav"))
	_volume(musica, -40.0, 2.0)
	await _attendi(1.6)
	await _battuta("ISABELLE", "Promise?", 1.6,
			preload("res://Game/Intro/Battute/13_isabelle_promise.wav"))
	await _attendi(1.0)
	# Lucius annuisce, una volta, lento; poi le sfiora la guancia con la punta delle dita.
	var testa := _testa_isabelle()
	var cenno := create_tween().set_trans(Tween.TRANS_SINE)
	cenno.tween_property(self, "mira", testa + Vector3(0, -0.22, 0), 0.7)
	cenno.tween_property(self, "mira", testa, 0.8)
	await cenno.finished
	var verso_lei := Vector3(testa.x - occhio.x, 0, testa.z - occhio.z).normalized()
	# Le prende il viso nella mano: il palmo si posa sulla guancia sinistra di lei, le dita verso
	# la tempia. Il polso orientato (-90°, -90°) appoggia il palmo invece delle nocche.
	var lato_cam := camera.global_basis.x
	lato_cam.y = 0.0
	lato_cam = lato_cam.normalized()
	# La mano si posa sulla guancia sinistra di lei: palmo verso il viso, dita verso la tempia.
	# La mano è orientata nel mondo (non con rotazioni fisse del polso), quindi resta giusta
	# qualunque sia la distanza o la rotazione della testa di Isabelle.
	var centro_viso := testa + Vector3.DOWN * 0.07
	var guancia := centro_viso + lato_cam * 0.055 - verso_lei * 0.07
	var palmo := (centro_viso + lato_cam * 0.01 - guancia).normalized()
	var dita := (Vector3.UP * 0.6 + verso_lei * 0.35 + lato_cam * 0.22).normalized()
	var polso := guancia - dita * 0.075 - palmo * 0.015
	mano_lucius.orienta_mano = true
	mano_lucius.dita_verso = dita
	mano_lucius.palmo_verso = palmo
	meta_mano_lucius.global_position = polso + Vector3.DOWN * 0.38 + lato_cam * 0.1 - verso_lei * 0.08
	_ik_morbido(mano_lucius, 1.0, 0.7)
	_ik_morbido(dita_lucius, 1.0, 1.2)
	await _porta_mano(meta_mano_lucius, polso - verso_lei * 0.02, 1.6)
	# Lei appoggia il viso alla mano e chiude gli occhi.
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(volto_isabelle, "occhi_chiusi", 1.0, 0.6)
	# Il pollice le sfiora la guancia: un movimento minimo, avanti e indietro.
	await _porta_mano(meta_mano_lucius, polso + Vector3.UP * 0.01, 0.9)
	await _porta_mano(meta_mano_lucius, polso - Vector3.UP * 0.004, 0.9)
	await _attendi(0.4)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(volto_isabelle, "occhi_chiusi", 0.0, 0.5)
	_porta_mano(meta_mano_lucius, polso + Vector3.DOWN * 0.38 + lato_cam * 0.1 - verso_lei * 0.1, 1.1)
	_ik_morbido(mano_lucius, 0.0, 1.0)
	_ik_morbido(dita_lucius, 0.0, 1.0)
	await _attendi(1.1)
	mano_lucius.orienta_mano = false
	# L'abbraccio: lei gli passa le braccia attorno al collo, lui le cinge la schiena.
	# Le teste restano affiancate: la camera guarda oltre la spalla di lei.
	_volume(musica, -18.0, 2.5)
	var destra := verso_lei.cross(Vector3.UP)
	var stretta := Vector3(occhio.x, 0, occhio.z) + verso_lei * 0.33 - destra * 0.11
	_guarda(sguardo_isabelle, 0.0, 0.4)
	for i in 2:
		mete_isabelle[i].global_position = _osso(isabelle, "Bip02 %s Hand" % ["R", "L"][i])
		_ik_morbido(mani_isabelle[i], 0.9, 0.7)
		# Lei guarda verso Lucius: la sua destra è il lato sinistro di lui (-destra).
		_porta_mano(mete_isabelle[i], camera.global_position - verso_lei * 0.22 \
				+ destra * (-0.2 if i == 0 else 0.2) + Vector3.DOWN * 0.1, 0.8)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(isabelle, "position", stretta, 0.7)
	var stretto := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	stretto.tween_property(self, "inclinazione", 0.05, 1.0)
	_guarda_verso(occhio + verso_lei * 2.0 + destra * 0.9 + Vector3(0, -0.35, 0), 1.0)
	_battito_attivo = true
	battito.play()
	_volume(ambiente, -38.0, 1.0)
	create_tween().tween_property(nero, "color:a", 0.4, 1.4)
	# Intanto Marta esce dal bagno e si ferma in soggiorno.
	_cammina(marta, [Vector3(-2.67, 0, -6.95), Vector3(-2.67, 0, -4.9), Vector3(-0.25, 0, -4.95)], &"walk_slow")
	await _attendi(4.2)
	_battito_attivo = false
	create_tween().tween_property(nero, "color:a", 0.0, 1.2)
	create_tween().tween_property(self, "inclinazione", 0.0, 1.2)
	_volume(ambiente, -21.0, 2.0)
	for i in 2:
		_ik_morbido(mani_isabelle[i], 0.0, 0.9)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(isabelle, "position", davanti, 1.2)
	await _attendi(1.3)

	# 6 · Il saluto
	var su := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	su.tween_property(self, "occhio", Vector3(2.30, ALTEZZA_OCCHI, -2.55), 1.6)
	su.tween_property(self, "mira", Vector3(-0.25, 1.5, -4.95), 2.4)
	await _volta(marta, Vector3(2.3, 0, -2.55), 0.8)
	_guarda(sguardo_marta, 1.0, 0.8)
	await _attendi(1.6)
	marta.interpreta(&"talk_relaxed", 0.4)
	await _battuta("MARTA", "You'll be late.", 2.0,
			preload("res://Game/Intro/Battute/14_marta_late.wav"))
	marta.interpreta(&"idle", 0.6)
	await _attendi(0.8)
	_volume(musica, -28.0, 3.0)
	# Prima si volta verso la porta, con calma; poi ci va.
	await _guarda_verso(MANIGLIA + Vector3(0, 0.25, 0), 1.8)
	await _cammina_lucius(Vector3(2.56, ALTEZZA_OCCHI, -1.78), MANIGLIA, 2.6)
	# La mano va alla maniglia. Una voce lo ferma.
	meta_mano_lucius.global_position = camera.global_position + _avanti_piano() * 0.15 + Vector3.DOWN * 0.7
	_ik_morbido(mano_lucius, 1.0, 0.5)
	# Il polso un poco sotto e davanti alla maniglia: le dita la avvolgono.
	await _porta_mano(meta_mano_lucius, MANIGLIA + Vector3(0.02, -0.03, -0.08), 1.1)
	await _attendi(0.3)
	# Isabelle e Marta si voltano verso la porta, dove lui si è fermato.
	var alla_porta := Vector3(camera.global_position.x, 0, camera.global_position.z)
	_volta(isabelle, alla_porta, 0.7)
	_volta(marta, alla_porta, 0.9)
	_guarda(sguardo_isabelle, 1.0, 0.6)
	_guarda(sguardo_marta, 1.0, 0.6)
	isabelle.interpreta(&"wave", 0.4)
	await _battuta("ISABELLE", "Dad! Love you!", 1.8,
			preload("res://Game/Intro/Battute/15_isabelle_love_you.wav"))
	# Lascia la maniglia: la mano scende lungo il fianco, poi lui si volta con calma.
	_porta_mano(meta_mano_lucius, MANIGLIA + Vector3(0.05, -0.4, -0.18), 1.0)
	_ik_morbido(mano_lucius, 0.0, 1.0)
	await _attendi(1.05)
	# Si gira verso di lei: quasi mezzo giro, fatto ruotando l'orizzonte e l'inclinazione
	# separatamente, così la camera non si torce.
	await _gira_verso(_testa_isabelle() + Vector3(0, -0.1, 0), 3.2)
	isabelle.interpreta(&"idle", 0.6)
	await _attendi(0.3)
	await _battuta("LUCIUS", "Love you more. Back and forth, remember?", 2.6,
			preload("res://Game/Intro/Battute/16_lucius_remember.wav"))
	isabelle.interpreta(&"laugh", 0.4)
	volto_isabelle.parla = true
	await _attendi(1.1)
	volto_isabelle.parla = false
	# Il respiro di Marta precede le parole mentre Lucius termina di voltarsi.
	get_tree().create_timer(1.0).timeout.connect(func():
		_riproduci_battuta(preload("res://Game/Intro/Battute/17_marta_come_home.wav")))
	await _guarda_verso(Vector3(-0.25, 1.52, -4.95), 1.4)
	marta.interpreta(&"talk_relaxed", 0.4)
	await _battuta("MARTA", "Go. Come home to us.", 2.2)
	marta.interpreta(&"idle", 0.6)
	# Un ultimo sguardo a tutte e due, poi il nero, prima che la porta si apra.
	await _guarda_verso(Vector3(1.6, 1.15, -4.1), 2.4)
	_volume(musica, -80.0, 5.0)
	_volume(ambiente, -80.0, 5.5)
	await _dissolvi(1.0, 3.2)
	await _attendi(2.2)
	_chiudi()


func _chiudi() -> void:
	if _chiusa:
		return
	_chiusa = true
	dialoghi.stop()
	finita.emit()
	if scena_successiva == "":
		return
	if passa_dal_caricamento:
		load("res://Game/UI/caricamento.gd").destinazione = scena_successiva
		get_tree().change_scene_to_file("res://Game/UI/Caricamento.tscn")
	else:
		get_tree().change_scene_to_file(scena_successiva)
