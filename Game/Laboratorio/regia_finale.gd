extends Node3D
## Le scene guidate del Lab A-07, con gli occhi di Lucius.
##   (la scena della foto è giocata nel livello: gesto_foto.gd)
##                      («I never stopped loving you»), guarda la cella (loro si gettano sulle sbarre), la
##                      riguarda e la posa. Da qui in poi niente più armi.
##   scena_risveglio()  il Pendolo si sveglia tra gli archi elettrici, la scossa fa crollare il soffitto e
##                      spezza le sbarre, Lucius cade accanto alla base, Marta e Isabelle gli saltano
##                      addosso e il tempo si ferma a mezz'aria. La scelta (scelta_finale.gd), il gesto (la
##                      shard lanciata nel nucleo, o la mano sul Pendolo), il bianco e il nero.
## Camera e braccio come nella clip di apertura (Game/Intro/clip_apertura.gd): il corpo di Lucius
## (Male_Adult_07) segue la camera e lo shader ne mostra solo il braccio destro, che la cinematica
## inversa (Game/Intro/ik_braccio.gd) porta dove serve. La camera ha il moto di una testa vera (rumore
## morbido, respiro, colpi che decadono) e la messa a fuoco. La regia va in tempo reale: il tempo che
## rallenta (Engine.time_scale) frena il mondo, non Lucius.

const CORPO := preload("res://Catalogo/Civili/Male_Adult_07.glb")
const SHADER_BRACCIO := preload("res://Game/Intro/braccio_padre.gdshader")
const IK := preload("res://Game/Intro/ik_braccio.gd")
const PRESA := preload("res://Game/Intro/presa.gd")
const SHADER_SHARD := preload("res://Game/Fase1/oggetti/shard.gdshader")
const SCELTA := preload("res://Game/Laboratorio/scelta_finale.gd")
const EFFETTI := preload("res://Game/Laboratorio/effetti_lab.gd")
const TESTI := preload("res://Game/Laboratorio/testi_lab.gd")
const LAB := "res://Game/Audio/Laboratorio/%s.wav"
const AUDIO := "res://Game/Audio/%s"
## Pollice e indice chiusi su un bordo sottile (la foto); le altre dita appena raccolte.
const PIZZICO := {"Bip01 R Finger0": Vector3(15, 0, 20), "Bip01 R Finger01": Vector3(0, 0, 20),
		"Bip01 R Finger02": Vector3(0, 0, 15), "Bip01 R Finger1": Vector3(0, 0, 30),
		"Bip01 R Finger11": Vector3(0, 0, 35), "Bip01 R Finger12": Vector3(0, 0, 20),
		"Bip01 R Finger2": Vector3(0, 0, 25), "Bip01 R Finger21": Vector3(0, 0, 25),
		"Bip01 R Finger3": Vector3(0, 0, 30), "Bip01 R Finger31": Vector3(0, 0, 30),
		"Bip01 R Finger4": Vector3(0, 0, 30), "Bip01 R Finger41": Vector3(0, 0, 30)}
## Pugno chiuso (la pistola, la spina, le radici, la shard).
const PUGNO := {"Bip01 R Finger1": Vector3(0, 0, 60), "Bip01 R Finger11": Vector3(0, 0, 70),
		"Bip01 R Finger12": Vector3(0, 0, 50), "Bip01 R Finger2": Vector3(0, 0, 65),
		"Bip01 R Finger21": Vector3(0, 0, 75), "Bip01 R Finger3": Vector3(0, 0, 65),
		"Bip01 R Finger31": Vector3(0, 0, 75), "Bip01 R Finger4": Vector3(0, 0, 65),
		"Bip01 R Finger41": Vector3(0, 0, 75), "Bip01 R Finger0": Vector3(20, 0, 30)}
## Mano aperta (il tocco, il lancio).
const APERTA := {"Bip01 R Finger1": Vector3(0, 0, -15), "Bip01 R Finger11": Vector3(0, 0, -10),
		"Bip01 R Finger2": Vector3(0, 0, -15), "Bip01 R Finger21": Vector3(0, 0, -10),
		"Bip01 R Finger3": Vector3(0, 0, -12), "Bip01 R Finger4": Vector3(0, 0, -10)}

var L: Node3D
var cam: Camera3D
var corpo: Node3D
var sk: Skeleton3D
var ik: SkeletonModifier3D
var meta_mano: Node3D
var dita: SkeletonModifier3D
var fx: Node3D
## Cosa tiene la mano: un nodo da seguire e il punto di presa nel suo riferimento. Null: la mano
## segue `meta_mano` mossa dalla regia.
var tenuto: Node3D
var presa_locale := Vector3.ZERO
var occhio := Vector3.ZERO
var mira := Vector3.ZERO
var rollio := 0.0
## Quanto si muove la testa da sola (0 ferma, 1 a mano libera).
var mano_libera := 1.0
## Colpi: sale con un urto e decade da solo (il tremito è il suo quadrato).
var trauma := 0.0
## Tremito di fondo che non decade (la macchina che vibra, la terra che trema).
var vibrazione := 0.0
var rapidita := 3.0
var attiva := false
var _occhio_att := Vector3.ZERO
var _mira_att := Vector3.ZERO
var _rollio_att := 0.0
var _t := 0.0
var _ultimo_ms := 0
var _rumore := FastNoiseLite.new()
var _attributi: CameraAttributesPractical
var _fuoco := -1.0
var _musica: AudioStreamPlayer
var _sfx: Array[Node] = []
var _cicli: Array[AudioStreamPlayer] = []
var _filtro_bus := -1
var _luce_regia: OmniLight3D


func prepara(livello: Node3D) -> void:
	L = livello
	name = "Regia"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rumore.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rumore.frequency = .35
	cam = Camera3D.new()
	cam.name = "OcchiDiLucius"
	cam.near = .03
	add_child(cam)
	# Una luce morbida e calda vicino agli occhi, come quella della torcia abbassata: nelle scene le mani e
	# ciò che tengono si leggono anche al buio.
	_luce_regia = OmniLight3D.new()
	_luce_regia.light_color = Color("#ffe6c8")
	_luce_regia.light_energy = .22
	_luce_regia.omni_range = 1.8
	_luce_regia.omni_attenuation = 2.0
	_luce_regia.position = Vector3(.25, .1, .2)
	_luce_regia.visible = false
	cam.add_child(_luce_regia)
	_crea_corpo()
	fx = EFFETTI.new()
	fx.name = "Effetti"
	add_child(fx)
	_musica = AudioStreamPlayer.new()
	_musica.bus = "Musica" if AudioServer.get_bus_index("Musica") >= 0 else "Master"
	_musica.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_musica)


func _crea_corpo() -> void:
	corpo = CORPO.instantiate()
	corpo.name = "CorpoDiLucius"
	add_child(corpo)
	var ap := corpo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	ap.play(&"idle")
	sk = corpo.find_child("Skeleton3D", true, false) as Skeleton3D
	var braccio := {}
	for i in sk.get_bone_count():
		var osso := i
		while osso >= 0:
			if sk.get_bone_name(osso).ends_with("R UpperArm"):
				braccio[i] = true
				break
			osso = sk.get_bone_parent(osso)
	for mi: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var maschera := PackedFloat32Array()
		maschera.resize(128)
		if mi.skin:
			for b in mi.skin.get_bind_count():
				var osso := mi.skin.get_bind_bone(b)
				if osso < 0:
					osso = sk.find_bone(mi.skin.get_bind_name(b))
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
	meta_mano = Node3D.new()
	add_child(meta_mano)
	ik = IK.new()
	ik.dito = "Bip01 R Finger1"
	ik.omero = "Bip01 R UpperArm"
	ik.avambraccio = "Bip01 R Forearm"
	ik.mano = "Bip01 R Hand"
	ik.bersaglio = meta_mano
	ik.polo = Vector3(-0.9, -0.8, -0.25)
	ik.influence = 0.0
	sk.add_child(ik)
	dita = PRESA.new()
	dita.influence = 0.0
	sk.add_child(dita)
	corpo.visible = false


# --- Camera ----------------------------------------------------------------------------------

## Prende la scena dagli occhi del giocatore. `bande`: le bande nere (non nei gesti brevi).
func inizia(bande := true) -> void:
	var g: CharacterBody3D = L.giocatore
	L.attivo = false
	g.velocity = Vector3.ZERO
	var o: Camera3D = g.occhio
	cam.fov = o.fov
	cam.cull_mask = o.cull_mask & ~(1 << 12)
	cam.environment = o.environment
	_attributi = (o.attributes.duplicate() if o.attributes is CameraAttributesPractical else CameraAttributesPractical.new())
	cam.attributes = _attributi
	cam.global_transform = o.global_transform
	occhio = o.global_position
	mira = occhio - o.global_basis.z * 3.0
	_occhio_att = occhio
	_mira_att = mira
	rollio = 0.0
	_rollio_att = 0.0
	trauma = 0.0
	vibrazione = 0.0
	mano_libera = 1.0
	cam.make_current()
	_luce_regia.visible = true
	g.arma.visible = false
	L.hud.visible = false
	if bande:
		L.hud_vita.bande(true)
	attiva = true
	_ultimo_ms = Time.get_ticks_msec()


## Restituisce il comando: il giocatore guarda dove guardava la camera.
func rilascia() -> void:
	var g: CharacterBody3D = L.giocatore
	var avanti := -cam.global_basis.z
	g.rotation.y = atan2(-avanti.x, -avanti.z)
	g.occhio.rotation.x = asin(clampf(avanti.y, -1.0, 1.0))
	g.occhio.make_current()
	_luce_regia.visible = false
	g.arma.visible = true
	L.hud.visible = true
	L.hud_vita.bande(false)
	fuoco(-1.0)
	attiva = false
	corpo.visible = false
	ik.influence = 0.0
	ik.orienta_mano = false
	dita.influence = 0.0
	L.attivo = true


## Messa a fuoco: ciò che è oltre `distanza` + 0,6 m si sfoca (negativo: niente sfocatura).
func fuoco(distanza: float, durata := .6) -> void:
	if _attributi == null:
		return
	if distanza < 0.0:
		_attributi.dof_blur_far_enabled = false
		_fuoco = -1.0
		return
	_attributi.dof_blur_far_enabled = true
	_attributi.dof_blur_far_transition = 1.4
	_attributi.dof_blur_amount = .12
	var da := _fuoco if _fuoco > 0.0 else 30.0
	_fuoco = distanza
	tw().tween_method(func(d: float) -> void: _attributi.dof_blur_far_distance = d + .6, da, distanza, durata)


func _process(_delta: float) -> void:
	# Tempo reale: il rallentatore non frena la camera né la mano.
	var ora := Time.get_ticks_msec()
	var dt := clampf((ora - _ultimo_ms) / 1000.0, 0.0, .1)
	_ultimo_ms = ora
	if not attiva:
		return
	_t += dt
	trauma = maxf(0.0, trauma - dt * .9)
	var k := 1.0 - exp(-dt * rapidita)
	_occhio_att = _occhio_att.lerp(occhio, k)
	_mira_att = _mira_att.lerp(mira, k)
	_rollio_att = lerpf(_rollio_att, rollio, k)
	# La testa: deriva lenta a mano libera, respiro, tremito dei colpi e della terra.
	var scuoti := trauma * trauma + vibrazione
	var deriva := Vector3(_rumore.get_noise_2d(_t * 6.0, 0), _rumore.get_noise_2d(0, _t * 6.0), _rumore.get_noise_2d(_t * 6.0, 50))
	var veloce := Vector3(_rumore.get_noise_2d(_t * 60.0, 100), _rumore.get_noise_2d(100, _t * 60.0), _rumore.get_noise_2d(_t * 60.0, 200))
	var respiro := Vector3(0, sin(_t * 1.25) * .006 * mano_libera, 0)
	var p := _occhio_att + respiro + deriva * .01 * mano_libera + veloce * .05 * scuoti
	var d := (_mira_att + deriva * .03 * mano_libera + veloce * .12 * scuoti) - p
	if d.length() < .01:
		d = -cam.global_basis.z
	var base := Basis.looking_at(d.normalized(), Vector3.UP)
	base = base * Basis(Vector3.FORWARD, _rollio_att + deriva.z * .006 * mano_libera + veloce.z * .05 * scuoti)
	cam.global_transform = Transform3D(base, p)
	_segui_corpo()
	if tenuto and is_instance_valid(tenuto):
		meta_mano.global_position = tenuto.global_transform * presa_locale
	corpo.visible = ik.influence > .04


func _segui_corpo() -> void:
	var avanti := -cam.global_basis.z
	avanti.y = 0.0
	if avanti.length() < .01:
		return
	avanti = avanti.normalized()
	corpo.global_rotation = Vector3(0, atan2(avanti.x, avanti.z), 0)
	var occhi := _osso("Bip01 Head") + avanti * .10 + Vector3.UP * .07
	corpo.global_position += cam.global_position - occhi


func _osso(nome: String) -> Vector3:
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(nome))).origin


## Un punto davanti agli occhi, nel riferimento dello sguardo (avanti, destra, su).
func _davanti(avanti: float, destra: float, su: float) -> Vector3:
	var b := cam.global_basis
	return cam.global_position - b.z * avanti + b.x * destra + b.y * su


# --- Utilità di regia -------------------------------------------------------------------------

func aspetta(s: float) -> Signal:
	return get_tree().create_timer(s, true, false, true).timeout


func tw() -> Tween:
	return create_tween().set_ignore_time_scale(true)


func mano(influenza: float, durata: float) -> Tween:
	var t := tw()
	t.tween_property(ik, "influence", influenza, durata).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return t


func presa(giri: Dictionary, influenza: float, durata: float) -> void:
	dita.giri = giri
	tw().tween_property(dita, "influence", influenza, durata)


## Orienta la mano destra: dita verso `dita_verso`, palmo verso `palmo_verso` (nel mondo).
func orienta(dita_verso: Vector3, palmo_verso: Vector3) -> void:
	ik.orienta_mano = true
	ik.dita_verso = dita_verso
	ik.palmo_verso = palmo_verso


## Battuta di Lucius (sottotitolo senza nome).
func di(riga: Array) -> void:
	L.sottotitoli.di(riga[0], riga[1])


## Un suono: `nome` del laboratorio ("risveglio") o percorso sotto Game/Audio ("Mostri/mostro_urlo_1.wav").
## Con `dove` è nello spazio. Il rallentatore ne abbassa l'altezza (_scala_tempo).
func suono(nome: String, db := 0.0, altezza := 1.0, dove: Variant = null) -> Node:
	var stream: AudioStream = load(LAB % nome if not "/" in nome else AUDIO % nome)
	var p: Node
	if dove is Vector3:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 4.0
		p3.max_distance = 40.0
		p3.position = dove
		p = p3
	else:
		p = AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = altezza * (lerpf(.6, 1.0, Engine.time_scale) if Engine.time_scale < 1.0 else 1.0)
	p.bus = "Effetti" if AudioServer.get_bus_index("Effetti") >= 0 else "Master"
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	_sfx.append(p)
	return p


func _voce(nome: String, db := 0.0) -> void:
	suono("Voci/" + nome, db)


## Un suono del laboratorio che si ripete finché non lo si sfuma.
func ciclo(nome: String, db: float) -> AudioStreamPlayer:
	var s: AudioStreamWAV = (load(LAB % nome) as AudioStreamWAV).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = s.data.size() / (4 if s.stereo else 2)
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -60.0
	p.bus = "Ambiente" if AudioServer.get_bus_index("Ambiente") >= 0 else "Master"
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	p.play()
	tw().tween_property(p, "volume_db", db, 1.5)
	_cicli.append(p)
	return p


func sfuma(p: Node, durata := 1.5) -> void:
	if p == null or not is_instance_valid(p):
		return
	var t := tw()
	t.tween_property(p, "volume_db", -60.0, durata)
	t.tween_callback(p.queue_free)


func sfuma_cicli(durata: float) -> void:
	for p in _cicli:
		sfuma(p, durata)
	_cicli.clear()


func musica(percorso: String, db: float, dissolvenza: float) -> void:
	_musica.stream = load(AUDIO % percorso)
	_musica.volume_db = -50.0
	_musica.play()
	tw().tween_property(_musica, "volume_db", db, dissolvenza).set_trans(Tween.TRANS_SINE)


func musica_via(dissolvenza: float) -> void:
	var t := tw()
	t.tween_property(_musica, "volume_db", -60.0, dissolvenza)
	t.tween_callback(_musica.stop)


## Il mondo ovattato (dopo la caduta, nel tempo fermo): un passa-basso sul bus principale.
func ovattato(frequenza: float, durata: float) -> void:
	var master := AudioServer.get_bus_index("Master")
	if _filtro_bus < 0:
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(master, f)
		_filtro_bus = AudioServer.get_bus_effect_count(master) - 1
	var effetto := AudioServer.get_bus_effect(master, _filtro_bus) as AudioEffectLowPassFilter
	tw().tween_property(effetto, "cutoff_hz", frequenza, durata).set_trans(Tween.TRANS_SINE)


func _exit_tree() -> void:
	if _filtro_bus >= 0:
		var master := AudioServer.get_bus_index("Master")
		if _filtro_bus < AudioServer.get_bus_effect_count(master):
			AudioServer.remove_bus_effect(master, _filtro_bus)
		_filtro_bus = -1
	Engine.time_scale = 1.0


# --- Il risveglio, la scossa, la scelta -----------------------------------------------------------

## `pendolo` (pendolo_lab.gd), `bunker` (bunker_lab.gd), `famiglia` (famiglia_cella.gd).
## Torna la scelta: 0 la shard, 1 la mano.
func scena_risveglio(pendolo: Node3D, bunker: Node3D, famiglia: Node) -> int:
	inizia()
	rapidita = 1.8
	var centro: Vector3 = pendolo.global_position + Vector3.UP * pendolo.PERNO
	var perno: float = pendolo.PERNO
	mira = centro + Vector3.DOWN * .2
	pendolo.risveglia(6.5)
	suono("risveglio", 0.0)
	L.suoni.attenua_ambiente(-20.0, 2.0)
	fx.archi(centro, 1.3)
	tw().tween_property(fx, "intensita_archi", 1.0, 5.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ciclo("archi", -8.0)
	tw().tween_property(self, "vibrazione", .06, 5.0)
	di(TESTI.RISVEGLIO[0])
	_sfarfallio(L, 6.5)
	# Scintille dai supporti, sempre più fitte; Lucius indietreggia di un passo.
	await aspetta(1.4)
	fx.scintille(pendolo.global_position + Vector3(-1.27, perno, 0), Vector3(-1, .5, 0), 40)
	suono("Ambienti/scintilla_1.wav", 0.0, 1.0, pendolo.global_position + Vector3(-1.27, perno, 0))
	occhio += Vector3(0, 0, .35)
	await aspetta(1.2)
	fx.scintille(pendolo.global_position + Vector3(1.27, perno - .4, 0), Vector3(1, .3, .3), 50)
	suono("Ambienti/scintilla_2.wav", 0.0, 1.0, pendolo.global_position + Vector3(1.27, perno, 0))
	await aspetta(.9)
	fx.scintille(pendolo.global_position + Vector3(0, perno + 1.5, 0), Vector3.UP, 70)
	suono("Ambienti/scintilla_3.wav", 2.0, .9)
	await aspetta(.9)
	# Il nucleo esplode di luce: la scossa.
	fx.onda(centro, 14.0, 1.6, Color(.85, 1.0, .95))
	suono("scossa", 3.0)
	suono("Ambienti/tuono_2.wav", -2.0, .7)
	trauma = 1.0
	vibrazione = .25
	fx.polvere(Vector3(0, 11.6, -152.5), Vector2(8.0, 10.0), 4.0)
	_calcinacci(L, centro, 16)
	await aspetta(.55)
	suono("crollo", 2.0, 1.0, Vector3(-4.0, 9.0, -146.0))
	# Lo sguardo corre alla cella: le sbarre saltano.
	rapidita = 6.0
	mira = Vector3(6.4, 6.4, -148.2)
	await aspetta(.35)
	suono("sbarre", 2.0, 1.0, Vector3(6.4, 6.0, -148.2))
	_spezza_sbarre(bunker)
	famiglia.agita(6.0)
	trauma = .8
	await aspetta(.45)
	# Lucius cade: all'indietro, accanto alla base del Pendolo, la testa che sbatte a terra.
	# Cade a un passo dalla base del Pendolo (la mano ci arriva da terra, nel finale della mano).
	var a_terra: Vector3 = pendolo.global_position + Vector3(.98, .3, 2.11)
	rapidita = 7.0
	var meta_caduta := (occhio + a_terra) * .5 + Vector3.UP * .45
	var caduta := tw()
	caduta.tween_property(self, "occhio", meta_caduta, .28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	caduta.parallel().tween_property(self, "rollio", deg_to_rad(-12.0), .28)
	caduta.tween_property(self, "occhio", a_terra, .22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	caduta.parallel().tween_property(self, "rollio", deg_to_rad(-26.0), .22)
	mira = a_terra + Vector3(.5, 3.5, -1.0)
	await caduta.finished
	_voce("Versi_2/05_oof.wav", 0.0)
	suono("Oggetti/calcio_muro_1.wav", 2.0, .6)
	trauma = 1.0
	fuoco(.25, .05)
	ovattato(600.0, .1)
	suono("acufene", -4.0)
	vibrazione = .1
	# Il rimbalzo della testa e la vista che torna.
	occhio = a_terra + Vector3(0, .12, .05)
	await aspetta(.2)
	occhio = a_terra
	rapidita = 2.2
	await aspetta(.6)
	fuoco(-1.0)
	ovattato(4000.0, 2.5)
	mira = famiglia.marta.global_position + Vector3.UP * 1.2
	await aspetta(.7)
	di(TESTI.A_TERRA[0])
	await aspetta(.5)
	# Escono. Il balzo, e a metà del balzo il tempo si ferma.
	famiglia.libera(a_terra, cam)
	rapidita = 5.0
	mira = famiglia.marta.global_position + Vector3.UP * .8
	# Appena staccate da terra, a mezz'aria e ancora a due metri buoni: il tempo si ferma lì.
	# Il tempo si ferma quando Marta è a poco più di due metri: tutte e due sospese a mezz'aria, intere nel
	# quadro, lo sguardo sul loro volo.
	var fino := Time.get_ticks_msec() + 1100
	while Time.get_ticks_msec() < fino and famiglia.marta.global_position.distance_to(cam.global_position) > 3.9:
		mira = famiglia.marta.global_position.lerp(famiglia.isabelle.global_position, .35) + Vector3.UP * .5
		await get_tree().process_frame
	var segui := tw()
	segui.tween_method(func(_k: float) -> void:
		mira = famiglia.marta.global_position.lerp(famiglia.isabelle.global_position, .35) + Vector3.UP * .5, 0.0, 1.0, 2.2)
	suono("tempo_lento", 0.0)
	sfuma_cicli(2.0)
	tw().tween_method(_scala_tempo, 1.0, .002, .3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw().tween_property(fx, "intensita_archi", .25, 1.5)
	tw().tween_property(self, "vibrazione", 0.0, 1.0)
	_tempo_fermo_visivo(L)
	ovattato(900.0, 1.4)
	ciclo("battito_lento", -6.0)
	ciclo("sospeso", -10.0)
	rapidita = 1.0
	mano_libera = .6
	await aspetta(2.4)
	L.sottotitoli.interrompi()
	var ui := SCELTA.new()
	add_child(ui)
	ui.mostra()
	var scelto: int = await ui.scelta
	ui.queue_free()
	sfuma_cicli(3.0)
	if scelto == 0:
		await _gesto_shard(centro)
	else:
		await _gesto_mano(pendolo, a_terra)
	return scelto


func _scala_tempo(f: float) -> void:
	Engine.time_scale = f
	for p in _sfx:
		if is_instance_valid(p) and p.get("pitch_scale") != null:
			p.set("pitch_scale", lerpf(.6, 1.0, f))


## Il tempo fermo si vede: i colori si spengono e la luce si fa più dura.
func _tempo_fermo_visivo(livello: Node3D) -> void:
	for env: Environment in livello.ambienti:
		env.adjustment_enabled = true
		tw().tween_property(env, "adjustment_saturation", .25, 1.6)
		tw().tween_property(env, "adjustment_contrast", 1.22, 1.6)


## 1. La shard nella mano destra, lanciata nel nucleo.
func _gesto_shard(centro: Vector3) -> void:
	rapidita = 2.2
	mira = centro
	var shard := _shard()
	shard.global_position = _davanti(.22, .2, -.38)
	tenuto = shard
	presa_locale = Vector3(0, -.05, 0)
	presa(PUGNO, 1.0, .3)
	orienta(cam.global_basis.y, cam.global_basis.z)
	mano(1.0, .5)
	suono("shard", -4.0)
	var t := tw()
	t.tween_property(shard, "global_position", _davanti(.33, .12, -.1), 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fuoco(.35, 1.0)
	await t.finished
	await aspetta(1.0)
	fuoco(-1.0)
	# Carica all'indietro, poi il lancio.
	t = tw()
	t.tween_property(shard, "global_position", _davanti(.12, .32, 0.0), .45).set_trans(Tween.TRANS_SINE)
	await t.finished
	_voce("Versi_1/06_hh.wav", -4.0)
	t = tw()
	t.tween_property(shard, "global_position", _davanti(.45, .1, -.04), .14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	tenuto = null
	presa(APERTA, 1.0, .12)
	suono("lancio", 0.0)
	fx.scia(shard)
	var da := shard.global_position
	var volo := tw()
	volo.tween_method(func(k: float) -> void:
		var p := da.lerp(centro, k)
		p.y += sin(k * PI) * .45
		shard.global_position = p
		shard.rotate_y(.25), 0.0, 1.0, .9).set_trans(Tween.TRANS_SINE)
	rapidita = 3.0
	mira = centro
	await aspetta(.4)
	mano(0.0, .8)
	await volo.finished
	for c in shard.get_children():
		if c is MeshInstance3D or c is OmniLight3D:
			c.visible = false
	await _fine_luminosa(centro, "Musica/finale_ripara.ogg")


## 2. Nel tempo fermo, ancora a terra, Lucius gira la testa verso il Pendolo e allunga la mano (la sinistra
## di gioco, come nella scena della foto) fino al fianco della base: la luce le corre incontro.
func _gesto_mano(pendolo: Node3D, a_terra: Vector3) -> void:
	var pp: Vector3 = pendolo.global_position
	# Il punto: il fianco della base dalla parte di Lucius, poco sotto il bordo (sulla collisione).
	var verso := Vector3(a_terra.x - pp.x, 0, a_terra.z - pp.z).normalized()
	var punto := pp + verso * 1.575 + Vector3.UP * .42
	var n := verso
	var raggio := PhysicsRayQueryParameters3D.create(a_terra + Vector3.UP * .12, pp + Vector3.UP * .42)
	var colpo := L.get_world_3d().direct_space_state.intersect_ray(raggio)
	if colpo and (colpo.position as Vector3).distance_to(punto) < .5:
		punto = colpo.position
		n = (colpo.normal as Vector3).normalized()
	# Si gira verso la base, sollevandosi appena su un gomito.
	mano_libera = .35
	rapidita = 1.4
	mira = punto + Vector3.UP * .15
	var gira := tw()
	gira.tween_property(self, "occhio", a_terra + Vector3.UP * .2 - verso * .05, 1.4).set_trans(Tween.TRANS_SINE)
	gira.parallel().tween_property(self, "rollio", deg_to_rad(-8.0), 1.4).set_trans(Tween.TRANS_SINE)
	_voce("Versi_1/05_mh.wav", -10.0)
	await gira.finished
	fuoco(.6, 1.0)
	await aspetta(.5)
	var luce := OmniLight3D.new()
	luce.light_color = Color("#dff7ee")
	luce.light_energy = 0.0
	luce.omni_range = 1.4
	add_child(luce)
	luce.global_position = punto + n * .08
	tw().tween_property(luce, "light_energy", 3.2, 2.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_voce("Versi_1/05_mh.wav", -8.0)
	await L.gesto_foto.tocca(punto, n, 2.8)
	suono("contatto", 0.0)
	await _fine_luminosa(punto, "Musica/finale_lascia_crescere.ogg")


## Il bianco del Pendolo, poi il nero; il tempo rallenta fino a fermarsi, la musica del finale entra.
func _fine_luminosa(da: Vector3, brano: String) -> void:
	suono("contatto", 2.0)
	fx.onda(da, 20.0, 3.5, Color(.92, 1.0, .97))
	musica(brano, -8.0, 6.0)
	var strato := CanvasLayer.new()
	strato.layer = 40
	strato.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(strato)
	var lampo := ColorRect.new()
	lampo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lampo.color = Color(.95, 1.0, .98, 0.0)
	lampo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(lampo)
	var nero := ColorRect.new()
	nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	nero.color = Color(0, 0, 0, 0)
	nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(nero)
	var t := tw()
	t.tween_property(lampo, "color:a", .9, .3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(lampo, "color:a", .0, 3.0).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_method(_scala_tempo, Engine.time_scale, .002, 5.0)
	t.parallel().tween_property(self, "rapidita", .05, 5.0)
	t.parallel().tween_property(self, "mano_libera", 0.0, 5.0)
	t.parallel().tween_property(nero, "color:a", 1.0, 6.0).set_delay(1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	ovattato(300.0, 6.0)
	if L.suoni:
		L.suoni.attenua_ambiente(-60.0, 5.0)
	await t.finished
	await aspetta(2.0)


func _shard() -> Node3D:
	var shard := Node3D.new()
	shard.name = "Shard"
	add_child(shard)
	var cristallo := ShaderMaterial.new()
	cristallo.shader = SHADER_SHARD
	for i in 3:
		var s := MeshInstance3D.new()
		var prisma := CylinderMesh.new()
		prisma.top_radius = 0.0
		prisma.bottom_radius = .022 - i * .004
		prisma.height = .12 - i * .02
		prisma.radial_segments = 6
		s.mesh = prisma
		s.material_override = cristallo
		s.rotation = Vector3(.3 * (i - 1), i * 1.2, .2 * (i - 1))
		shard.add_child(s)
	var luce := OmniLight3D.new()
	luce.light_color = Color("#7ff5ff")
	luce.light_energy = 1.8
	luce.omni_range = 2.5
	shard.add_child(luce)
	return shard


## Le luci del Dopo nella camera sfarfallano durante il risveglio.
func _sfarfallio(livello: Node3D, durata: float) -> void:
	var luci: Array[Light3D] = []
	for n in livello.find_children("*", "OmniLight3D", true, false):
		var l := n as OmniLight3D
		if l.layers == livello.L_EPOCA[1] and l.global_position.z < -139.0 and l.get_parent() != fx:
			luci.append(l)
	var fine := Time.get_ticks_msec() + int(durata * 1000.0)
	while Time.get_ticks_msec() < fine and is_inside_tree():
		for l in luci:
			if randf() < .25:
				l.visible = not l.visible
		await aspetta(randf_range(.04, .16))
	for l in luci:
		l.visible = true


## Pezzi di soffitto che cadono attorno al Pendolo (corpi rigidi del Dopo).
func _calcinacci(livello: Node3D, centro: Vector3, n: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#6a6e64")
	mat.roughness = .95
	for i in n:
		var corpo_rigido := RigidBody3D.new()
		var forma := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var lato := randf_range(.1, .45)
		box.size = Vector3(lato, lato * randf_range(.4, .8), lato * randf_range(.8, 1.5))
		forma.shape = box
		corpo_rigido.add_child(forma)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = box.size
		m.mesh = bm
		m.material_override = mat
		corpo_rigido.add_child(m)
		livello.add_child(corpo_rigido)
		corpo_rigido.global_position = centro + Vector3(randf_range(-4.5, 4.5), 5.5 + randf() * 2.0, randf_range(-4, 3))
		corpo_rigido.rotation = Vector3(randf(), randf(), randf()) * TAU
		corpo_rigido.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
		livello._strato(corpo_rigido, 1)
		corpo_rigido.collision_mask = 1 | livello.L_EPOCA[1]


## Le sbarre del Dopo saltano dal centro ai lati: si piegano, volano dentro la camera e cadono.
func _spezza_sbarre(bunker: Node3D) -> void:
	var sbarre: Node3D = bunker.sbarre_dopo
	bunker.corpo_sbarre_dopo.collision_layer = 0
	var figli := sbarre.get_children()
	figli.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return absf(a.position.z + 148.2) < absf(b.position.z + 148.2))
	var i := 0
	for n: Node3D in figli:
		var giro := Vector3(randf_range(-1.4, 1.4), randf_range(-.5, .5), randf_range(-1.5, -.3) if n.name != "Traverso" else .35)
		var via := Vector3(-randf_range(.5, 2.2), 0, randf_range(-.4, .4))
		var t := tw()
		t.tween_interval(i * .01)
		t.tween_property(n, "rotation", giro, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(n, "position", n.position + via + Vector3.UP * .2, .25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var a_terra := n.position + via * 1.3
		a_terra.y = 5.06
		t.tween_property(n, "position", a_terra, .3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(n, "rotation:z", PI * .5 * (1 if randf() < .5 else -1), .3)
		i += 1
	fx.scintille(Vector3(6.4, 6.6, -148.2), Vector3(-1, .4, 0), 45)
