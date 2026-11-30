extends Node3D
## Le macchine della camera del Pendolo, tutte azioni di gioco (vedi PROGETTO.md):
##   - il generatore portatile del tentativo 05 (Dopo): gasolio dalla tanica, aria chiusa, strappo
##     (si tiene premuto [E] e si lascia nel verde), aria aperta entro tre secondi o si spegne;
##     poi il cavo nella presa d'emergenza del Pendolo;
##   - il carroponte (Dopo, con la corrente): dalla pulsantiera si porta il gancio sulla trave crollata
##     di traverso sugli anelli, la si aggancia, la si solleva e la si posa lontano;
##   - le radici sull'anello interno (Dopo): tre fasci, ognuno si strappa tenendo premuto [E];
##   - la spina di manutenzione nel perno dell'anello esterno (Dopo): arrugginita, si lavora fuori tenendo
##     premuto [E].
## Lo stato (`salva` / `ripristina`) passa dai checkpoint del livello.

signal stato_cambiato

const PRIMA := 0
const DOPO := 1
const LAB := "res://Game/Audio/Laboratorio/%s.wav"
## Il generatore, nella baia ovest della camera; la presa d'emergenza sul muro ovest.
## Il generatore del tentativo 05: trascinato fin sotto la presa d'emergenza, sul suo bancale, contro il
## muro ovest; il cavo corre a terra lungo il muro fino alla presa.
const GENERATORE := Vector3(-8.45, 5.0, -147.4)
const PRESA := Vector3(-9.3, 6.05, -148.9)
## Il carroponte: rotaie lungo Z sui due muri lunghi, a 11 m; il ponte va da una all'altra.
const ROTAIA_Y := 10.9
const ROTAIA_Z := Vector2(-141.5, -164.0)
const PONTE_X := Vector2(-8.4, 8.4)
## I comandi della gru sono nella sala di controllo dietro la vetrata nord (bunker_lab._galleria), sulla
## postazione davanti al vetro: ci si sale a piedi, dalla scala del muro ovest e dal ballatoio.
const PULSANTIERA := Vector3(0, 9.5, -138.2)
## Gancio: altezza minima (punta del gancio) e massima.
const GANCIO_Y := Vector2(5.4, 10.2)
## Finestra verde dello strappo (0..1) e durata della carica piena.
const VERDE := Vector2(.7, .86)
const CARICA := 1.5
## I tre fasci di radici, attorno al Pendolo dal lato della consolle (angoli da +Z).
const ANGOLI_FASCI := [-.95, 0.0, .95]
## La leva dell'aria, nel mondo rispetto al generatore (girato di 90°).
const LEVA_ARIA := Vector3(.3, .5, .42)

var L: Node3D
var pendolo: Node3D

# --- Stato ----------------------------------------------------------------------------------
var tanica := false
## La tanica di gasolio: sala impianti, muro est, sotto la lampada d'emergenza.
const TANICA := Vector3(5.45, 5.0, -117.4)
var gasolio := false
var aria_chiusa := false
var acceso := false
var collegato := false
var trave_tolta := false
var radici_fatte: Array[bool] = [false, false, false]
var spina := false

# --- Generatore ---------------------------------------------------------------------------------
var generatore: Node3D
var _leva_aria: Node3D
var _carica := 0.0
var _caricando := false
var _avviato_da := -1.0
var _ingolfato_fino := 0.0
var _falliti := 0
var _motore: AudioStreamPlayer3D
var _fumo: GPUParticles3D
var _cavo_terra: Node3D
var _cavo_presa: Node3D
var _luci_emergenza: Array[Light3D] = []
var _barra: CanvasLayer
var _riempi: ColorRect
var _cricchetto: AudioStreamPlayer

# --- Carroponte ---------------------------------------------------------------------------------
var ponte: Node3D
var carrello: Node3D
var gancio: Node3D
var _fune: MeshInstance3D
var trave: Node3D
var _trave_origine := Transform3D()
var _alla_pulsantiera := false
var _pulsantiera_da := 0
var _gancio_su := true
var _agganciata := false
var _gancio_quota := GANCIO_Y.y
var _rumore_carro: AudioStreamPlayer3D

# --- Radici ---------------------------------------------------------------------------------------
var _fasci: Array[Node3D] = [null, null, null]
var _tirando := -1
var _tiro := 0.0
var _area_spina: Area3D
var _tiro_spina := 0.0
var _aree_radici: Array[Area3D] = []
var _prossimo_sforzo := 0.0


func costruisci(livello: Node3D, il_pendolo: Node3D) -> void:
	L = livello
	pendolo = il_pendolo
	name = "Meccanismi"
	_costruisci_tanica()
	_costruisci_generatore()
	_costruisci_carroponte()
	_costruisci_trave()
	_costruisci_radici()
	_costruisci_barra()
	_usabili()


# ================================================================================================
# Costruzione
# ================================================================================================

func _costruisci_tanica() -> void:
	# Nella sala impianti, contro il muro est, a due passi dalla creatura che si nutre.
	var t: Node3D = L.ph("metal_jerrycan", TANICA, -95.0, DOPO, false, 1.6)
	t.name = "Tanica"
	t.set_meta("prendibile", true)
	# Una lampada d'emergenza ancora accesa sopra le pompe: nel buio del Dopo la tanica rossa si vede
	# dalla porta.
	var lampada := OmniLight3D.new()
	lampada.position = TANICA + Vector3(-.4, 1.6, 0)
	lampada.light_color = Color("#ffb070")
	lampada.light_energy = 1.4
	lampada.omni_range = 3.2
	lampada.omni_attenuation = 1.6
	add_child(lampada)
	L._strato(lampada, DOPO)
	lampada.light_cull_mask = 1 | L.L_EPOCA[DOPO]
	var tw := create_tween().set_loops()
	tw.tween_property(lampada, "light_energy", .7, .08).set_delay(2.6)
	tw.tween_property(lampada, "light_energy", 1.4, .05)
	tw.tween_property(lampada, "light_energy", .9, .06).set_delay(.1)
	tw.tween_property(lampada, "light_energy", 1.4, .2)


func _costruisci_generatore() -> void:
	generatore = Node3D.new()
	generatore.name = "Generatore"
	generatore.position = GENERATORE
	generatore.rotation_degrees.y = 90.0
	add_child(generatore)
	var modello: Node3D = L.ph("portable_generator", Vector3.ZERO, 0.0, DOPO, false, 1.15)
	modello.reparent(generatore, false)
	modello.position = Vector3.ZERO
	modello.rotation = Vector3.ZERO
	# Il generatore sta su un bancale, come l'ha trascinato qui il tentativo 05.
	var bancale: Node3D = L.settore7("salvage_pallet", Vector3.ZERO, 0.0, DOPO, .8)
	bancale.reparent(generatore, false)
	bancale.position = Vector3(0, -.02, 0)
	modello.position.y = .13
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.85, .75, .62)
	forma.shape = box
	forma.position.y = .4
	corpo.add_child(forma)
	generatore.add_child(corpo)
	L._strato(corpo, DOPO)
	# La targhetta d'avviamento (cartelli_lab) e il cartello della presa: posati dopo, sulle superfici vere.
	call_deferred("_targhe")
	# La leva dell'aria (rossa) sul fianco: su chiusa, giù aperta.
	_leva_aria = Node3D.new()
	_leva_aria.position = Vector3(-.42, .5, .3)
	generatore.add_child(_leva_aria)
	var leva := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(.025, .1, .02)
	leva.mesh = bm
	leva.position.y = .05
	var rosso := StandardMaterial3D.new()
	rosso.albedo_color = Color("#b8261c")
	leva.material_override = rosso
	_leva_aria.add_child(leva)
	_leva_aria.rotation_degrees.x = 40.0
	L._strato(_leva_aria, DOPO)
	# Il cavo: a terra arrotolato accanto al generatore; collegato, va fino alla presa sul muro.
	_cavo_terra = Node3D.new()
	generatore.add_child(_cavo_terra)
	var gomma := StandardMaterial3D.new()
	gomma.albedo_color = Color("#151515")
	gomma.roughness = .7
	for i in 4:
		var spira := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = .16 + i * .02
		tm.outer_radius = .18 + i * .02
		spira.mesh = tm
		spira.material_override = gomma
		spira.position = Vector3(-.75, .01 + i * .02, .1)
		_cavo_terra.add_child(spira)
	L._strato(_cavo_terra, DOPO)
	_cavo_presa = Node3D.new()
	add_child(_cavo_presa)
	# Dalla presa del generatore (fianco verso il muro) giù sul bancale, a terra lungo il muro, su fino
	# alla presa: tratti fitti, così la curva non scende sotto il pavimento.
	var uscita := generatore.global_transform * Vector3(-.3, .42, -.2)
	var a_terra := Vector3(-9.05, 5.025, uscita.z - .15)
	var piede := Vector3(-9.12, 5.025, PRESA.z + .15)
	var punti: Array[Vector3] = [uscita, uscita + Vector3(-.08, -.2, 0), Vector3(uscita.x - .2, 5.15, uscita.z - .08)]
	punti.append_array(_a_terra(Vector3(uscita.x - .3, 5.025, uscita.z - .12), a_terra))
	punti.append_array(_a_terra(a_terra, piede))
	punti.append_array([Vector3(-9.15, 5.3, PRESA.z + .08), PRESA + Vector3(.1, -.25, 0), PRESA + Vector3(.12, 0, 0)])
	var tubo: MeshInstance3D = pendolo._tubo(punti, .018, .018, gomma, 6)
	_cavo_presa.add_child(tubo)
	_cavo_presa.visible = false
	L._strato(_cavo_presa, DOPO)
	# La presa d'emergenza del Pendolo, con la scritta.
	var scatola: Node3D = L.settore7("conduit_junction", PRESA + Vector3(.05, -.2, 0), 90.0, DOPO)
	scatola.name = "PresaEmergenza"
	# Dalla presa al Pendolo: la canalina a terra (c'è già nella camera), un cavo nuovo sopra.
	var verso_pendolo: Array[Vector3] = [PRESA + Vector3(.1, -.4, 0), Vector3(-9.1, 5.2, PRESA.z - .1)]
	verso_pendolo.append_array(_a_terra(Vector3(-9.1, 5.028, PRESA.z - .3), Vector3(-9.0, 5.028, -153.8)))
	verso_pendolo.append_array(_a_terra(Vector3(-8.7, 5.05, -154.0), Vector3(-2.3, 5.05, -154.0)))
	verso_pendolo.append_array([Vector3(-1.9, 5.08, -154.0), pendolo.global_position + Vector3(-1.6, .2, 0)])
	var nuovo: MeshInstance3D = pendolo._tubo(verso_pendolo, .02, .02, gomma, 6)
	add_child(nuovo)
	L._strato(nuovo, DOPO)
	# Il fumo di scarico e il suono del motore.
	_motore = AudioStreamPlayer3D.new()
	var s: AudioStreamWAV = (load(LAB % "gruppo_motore") as AudioStreamWAV).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = s.data.size() / 2
	_motore.stream = s
	_motore.unit_size = 4.0
	_motore.max_distance = 35.0
	generatore.add_child(_motore)
	_fumo = _particelle_fumo()
	_fumo.position = Vector3(.3, .55, -.15)
	generatore.add_child(_fumo)
	# Le luci d'emergenza che il generatore accende (Dopo).
	for p in [Vector3(-8.6, 9.2, -150.0), Vector3(8.6, 9.2, -150.0), Vector3(0, 9.6, -162.0)]:
		var luce := SpotLight3D.new()
		luce.light_color = Color("#ffb46a")
		luce.light_energy = 0.0
		luce.spot_range = 16.0
		luce.spot_angle = 38.0
		luce.shadow_enabled = true
		luce.layers = L.L_EPOCA[DOPO]
		luce.light_cull_mask = 1 | L.L_EPOCA[DOPO]
		add_child(luce)
		luce.look_at_from_position(p, BUNKER_PENDOLO() + Vector3.UP * 2.0, Vector3.UP)
		_luci_emergenza.append(luce)
		# Il faro a muro che la accende (non un faro da cantiere sospeso in aria).
		var a_muro := Vector3(signf(p.x) * 9.33, p.y + .25, p.z) if absf(p.x) > 1.0 else Vector3(p.x, p.y + .25, -165.83)
		var verso := Vector3(-signf(p.x), 0, 0) if absf(p.x) > 1.0 else Vector3(0, 0, 1)
		var faro: Node3D = L.ph("industrial_wall_lamp", a_muro, rad_to_deg(atan2(verso.x, verso.z)), DOPO)
		faro.name = "FaroEmergenza"


## Punti fitti (ogni 0,25 m) da `a` a `b`, alla stessa quota: un cavo appoggiato a terra.
func _a_terra(a: Vector3, b: Vector3) -> Array[Vector3]:
	var r: Array[Vector3] = []
	var n := maxi(1, int(a.distance_to(b) / .25))
	for i in n + 1:
		r.append(a.lerp(b, float(i) / n))
	return r


## Le targhe del modello cartelli_lab (Dopo): la targhetta COLD START avvitata sul fianco del generatore,
## accanto alla leva dell'aria (il punto si cerca con un raggio sulla sua collisione, così sta sul metallo e
## non in aria); il cartello giallo EMERGENCY FEED al muro sopra la presa.
const CARTELLI := preload("res://Game/Laboratorio/modelli/cartelli_lab_after.glb")
func _targhe() -> void:
	var set_targhe: Node3D = CARTELLI.instantiate()
	var targhetta := set_targhe.find_child("TarghettaAvviamento", true, false) as Node3D
	var cartello := set_targhe.find_child("CartelloPresa", true, false) as Node3D
	for parte: Node3D in [targhetta, cartello]:
		parte.get_parent().remove_child(parte)
		add_child(parte)
		L._strato(parte, DOPO)
	set_targhe.free()
	# Il fianco del generatore dalla parte della leva: un raggio da fuori verso il centro, alla sua altezza,
	# contro la sua mesh vera (collisioni provvisorie sui triangoli, tolte subito dopo).
	var provvisori: Array[Node] = []
	for mi: MeshInstance3D in generatore.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() == _leva_aria or "pallet" in String(mi.name).to_lower():
			continue
		var corpo := StaticBody3D.new()
		corpo.collision_layer = 1 << 19
		var forma := CollisionShape3D.new()
		forma.shape = mi.mesh.create_trimesh_shape()
		corpo.add_child(forma)
		mi.add_child(corpo)
		provvisori.append(corpo)
	await get_tree().physics_frame
	var t := generatore.global_transform
	var fuori := t * Vector3(-1.2, .5, -.12)
	var dentro := t * Vector3(0, .5, -.12)
	var q := PhysicsRayQueryParameters3D.create(fuori, dentro, 1 << 19)
	var colpo := get_world_3d().direct_space_state.intersect_ray(q)
	for c in provvisori:
		c.queue_free()
	var punto: Vector3 = colpo.position if colpo else t * Vector3(-.4, .5, -.12)
	# Dritta sulla faccia del fianco (la normale del colpo può essere quella di uno spigolo del telaio).
	var normale: Vector3 = (t.basis * Vector3.LEFT).normalized()
	targhetta.global_transform = Transform3D(Basis.looking_at(-normale, Vector3.UP), punto + normale * .002)
	# Il cartello: muro ovest (faccia a x -9,35), sopra la presa, il fronte verso la camera.
	cartello.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-9.345, PRESA.y + .5, PRESA.z))


func BUNKER_PENDOLO() -> Vector3:
	return pendolo.global_position


func _particelle_fumo() -> GPUParticles3D:
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0, 1, 0)
	proc.spread = 18.0
	proc.initial_velocity_min = .4
	proc.initial_velocity_max = .8
	proc.gravity = Vector3(0, .3, 0)
	proc.scale_min = .6
	proc.scale_max = 1.8
	var rampa := Gradient.new()
	rampa.set_color(0, Color(.25, .25, .25, .0))
	rampa.add_point(.15, Color(.3, .3, .3, .35))
	rampa.set_color(1, Color(.45, .45, .45, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	proc.color_ramp = gt
	var q := QuadMesh.new()
	q.size = Vector2(.25, .25)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://Game/Laboratorio/effetti_lab.gd")._puntino()
	q.material = m
	var g := GPUParticles3D.new()
	g.amount = 40
	g.lifetime = 2.5
	g.process_material = proc
	g.draw_pass_1 = q
	g.emitting = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = L.L_EPOCA[DOPO]
	return g


func _costruisci_carroponte() -> void:
	var giallo := {PRIMA: _mat(Color("#c9a63a"), .5, .4), DOPO: _mat(Color("#6e5a2c"), .85, .4)}
	var acciaio := {PRIMA: _mat(Color("#4b5352"), .4, .8), DOPO: _mat(Color("#3e3128"), .85, .5)}
	# Le rotaie sui due muri lunghi, nelle due epoche.
	for e in [PRIMA, DOPO]:
		for s in [-1, 1]:
			var rotaia := _box(self, Vector3(s * (PONTE_X.y + .25), ROTAIA_Y - .15, (ROTAIA_Z.x + ROTAIA_Z.y) * .5),
					Vector3(.3, .3, ROTAIA_Z.x - ROTAIA_Z.y + 1.0), acciaio[e])
			L._strato(rotaia, e)
			for z in range(int(ROTAIA_Z.y), int(ROTAIA_Z.x) + 1, 3):
				var mensola := _box(self, Vector3(s * (PONTE_X.y + .55), ROTAIA_Y - .45, z), Vector3(.5, .3, .25), acciaio[e])
				L._strato(mensola, e)
	# Il ponte nel Prima: parcheggiato in fondo, pulito.
	var parcheggio := Node3D.new()
	parcheggio.position = Vector3(0, ROTAIA_Y, ROTAIA_Z.y + 1.0)
	add_child(parcheggio)
	_ponte(parcheggio, giallo[PRIMA], acciaio[PRIMA])
	L._strato(parcheggio, PRIMA)
	# Il ponte del Dopo: quello che si guida. Fermo sopra l'ingresso.
	ponte = Node3D.new()
	ponte.name = "Carroponte"
	ponte.position = Vector3(0, ROTAIA_Y, -144.0)
	add_child(ponte)
	carrello = _ponte(ponte, giallo[DOPO], acciaio[DOPO])
	carrello.position.x = -3.0
	gancio = Node3D.new()
	gancio.name = "Gancio"
	add_child(gancio)
	var bozzello := _box(gancio, Vector3(0, .25, 0), Vector3(.28, .4, .16), giallo[DOPO])
	bozzello.name = "Bozzello"
	var uncino := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = .06
	tm.outer_radius = .1
	uncino.mesh = tm
	uncino.rotation_degrees.x = 90.0
	uncino.material_override = acciaio[DOPO]
	uncino.position.y = -.02
	gancio.add_child(uncino)
	_fune = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = .012
	cm.bottom_radius = .012
	cm.height = 1.0
	_fune.mesh = cm
	_fune.material_override = _mat(Color("#22201c"), .6, .6)
	add_child(_fune)
	L._strato(ponte, DOPO)
	L._strato(gancio, DOPO)
	L._strato(_fune, DOPO)
	_rumore_carro = AudioStreamPlayer3D.new()
	var s: AudioStreamWAV = (load(LAB % "carroponte") as AudioStreamWAV).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = s.data.size() / 2
	_rumore_carro.stream = s
	_rumore_carro.unit_size = 5.0
	ponte.add_child(_rumore_carro)


## Il ponte (trave gialla da muro a muro, con le testate sulle rotaie) e il carrello. Torna il carrello.
func _ponte(radice: Node3D, giallo: Material, acciaio: Material) -> Node3D:
	var largo := PONTE_X.y - PONTE_X.x + .8
	_box(radice, Vector3(0, 0, -.25), Vector3(largo, .5, .18), giallo)
	_box(radice, Vector3(0, 0, .25), Vector3(largo, .5, .18), giallo)
	for s in [-1, 1]:
		_box(radice, Vector3(s * (PONTE_X.y + .25), .05, 0), Vector3(.5, .4, 1.4), giallo)
		var cartello := Label3D.new()
		cartello.text = "2 t"
		cartello.font_size = 64
		cartello.pixel_size = .004
		cartello.outline_size = 0
		cartello.modulate = Color("#1b1b1b")
		cartello.position = Vector3(s * 3.0, 0, .345)
		radice.add_child(cartello)
	var c := Node3D.new()
	c.name = "Carrello"
	radice.add_child(c)
	_box(c, Vector3(0, .38, 0), Vector3(.9, .26, .9), giallo)
	_box(c, Vector3(0, .1, 0), Vector3(.5, .4, .5), acciaio)
	return c


## La trave d'acciaio crollata dal soffitto: di traverso negli anelli del Pendolo, un capo a terra. Ha
## il golfare di sollevamento a metà.
func _costruisci_trave() -> void:
	trave = Node3D.new()
	trave.name = "Trave"
	add_child(trave)
	var ruggine := _mat(Color("#4d3a2c"), .85, .5)
	# Profilo a doppio T, lungo 6 m.
	_box(trave, Vector3(0, .17, 0), Vector3(6.0, .04, .26), ruggine)
	_box(trave, Vector3(0, -.17, 0), Vector3(6.0, .04, .26), ruggine)
	_box(trave, Vector3.ZERO, Vector3(6.0, .32, .03), ruggine)
	var golfare := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = .05
	tm.outer_radius = .08
	golfare.mesh = tm
	golfare.rotation_degrees.x = 90.0
	golfare.position = Vector3(0, .27, 0)
	golfare.material_override = _mat(Color("#7a6a55"), .6, .7)
	trave.add_child(golfare)
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, .38, .26)
	forma.shape = box
	corpo.add_child(forma)
	trave.add_child(corpo)
	var p: Vector3 = pendolo.global_position
	# Un capo a terra a sud-ovest, l'altro appoggiato sopra l'anello esterno, tra i due supporti.
	var basso := p + Vector3(-3.4, .2, -2.2)
	var alto := p + Vector3(1.6, pendolo.PERNO + 1.25, .5)
	var centro := (basso + alto) * .5
	var asse := (alto - basso).normalized()
	var x := asse
	var z := x.cross(Vector3.UP).normalized()
	var y := z.cross(x).normalized()
	trave.global_transform = Transform3D(Basis(x, y, z), centro)
	_trave_origine = trave.global_transform
	L._strato(trave, DOPO)


func _costruisci_radici() -> void:
	# Le radici di pendolo_lab.gd, in tre fasci per angolo attorno al Pendolo.
	var radici: Node3D = pendolo.radici
	for i in 3:
		var f := Node3D.new()
		f.name = "Fascio%d" % i
		radici.add_child(f)
		_fasci[i] = f
	for r: Node in radici.get_children():
		if r is MeshInstance3D:
			var aabb := (r as MeshInstance3D).get_aabb()
			var c := aabb.get_center()
			var a := atan2(c.x, c.z)
			var i := 0
			for k in 3:
				if absf(angle_difference(a, ANGOLI_FASCI[k])) < absf(angle_difference(a, ANGOLI_FASCI[i])):
					i = k
			r.reparent(_fasci[i], false)


func _costruisci_barra() -> void:
	_barra = CanvasLayer.new()
	_barra.layer = 12
	_barra.visible = false
	add_child(_barra)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, .55)
	fondo.anchor_left = .5
	fondo.anchor_right = .5
	fondo.anchor_top = .62
	fondo.anchor_bottom = .62
	fondo.offset_left = -130
	fondo.offset_right = 130
	fondo.offset_top = -9
	fondo.offset_bottom = 9
	_barra.add_child(fondo)
	var verde := ColorRect.new()
	verde.color = Color(.35, .8, .45, .55)
	verde.position = Vector2(4 + 252 * VERDE.x, 3)
	verde.size = Vector2(252 * (VERDE.y - VERDE.x), 12)
	fondo.add_child(verde)
	_riempi = ColorRect.new()
	_riempi.color = Color(.93, .9, .82, .9)
	_riempi.position = Vector2(4, 5)
	_riempi.size = Vector2(0, 8)
	fondo.add_child(_riempi)
	var istruzione := Label.new()
	istruzione.text = "PULL THE CORD · let go of [E] in the green"
	istruzione.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	istruzione.position = Vector2(-20, -26)
	istruzione.size = Vector2(300, 20)
	istruzione.add_theme_font_size_override("font_size", 14)
	istruzione.add_theme_color_override("font_color", Color(.93, .9, .82))
	fondo.add_child(istruzione)
	_cricchetto = AudioStreamPlayer.new()
	var s: AudioStreamWAV = (load(LAB % "manovella") as AudioStreamWAV).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = s.data.size() / 2
	_cricchetto.stream = s
	_cricchetto.volume_db = -8.0
	add_child(_cricchetto)


# ================================================================================================
# Interazioni
# ================================================================================================

func _usabili() -> void:
	var p: Vector3 = pendolo.global_position
	# La tanica (Dopo, sala impianti).
	L.usabile(TANICA + Vector3(0, .4, 0), Vector3(.9, .9, .9), DOPO, func():
		return "" if tanica or gasolio else "[E] Take the jerrycan (diesel)", func():
			tanica = true
			var t := L.find_child("Tanica", true, false) as Node3D
			if t:
				t.hide()
			L.suoni.suona("raccogli")
			L.hud.aggiungi_oggetto("tanica", "Jerrycan · diesel")
			L.messaggio("Twenty litres of diesel. Attempt 05 left it here, by the pumps.")
			stato_cambiato.emit())
	# Il generatore: tappo, aria, strappo.
	L.usabile(GENERATORE + Vector3(0, .62, -.1), Vector3(.7, .36, .5), DOPO, _testo_generatore, _usa_generatore)
	L.usabile(GENERATORE + LEVA_ARIA, Vector3(.26, .26, .26), DOPO, func():
		if not gasolio or acceso and not aria_chiusa:
			return ""
		if not gasolio:
			return ""
		if acceso and aria_chiusa:
			return "[E] Open the choke (red lever)"
		return "[E] Open the choke (red lever)" if aria_chiusa else "[E] Close the choke (red lever) · cold start", _aria)
	# La presa d'emergenza.
	L.usabile(PRESA, Vector3(.4, .5, .4), DOPO, func():
		if collegato:
			return ""
		return "[E] Plug the generator into the emergency feed" if acceso else "[E] Emergency feed · A-07 (dead)", _presa)
	# Il banco dei comandi, nella sala di controllo.
	L.usabile(PULSANTIERA, Vector3(1.2, .5, .6), DOPO, func():
		if trave_tolta or _alla_pulsantiera:
			return ""
		return "[E] Overhead crane controls" if collegato else "[E] Overhead crane controls (no power)", _pulsantiera)
	# Le radici: tre fasci, si tengono premuti.
	for i in 3:
		var a: float = ANGOLI_FASCI[i]
		var dove := p + Vector3(sin(a) * 1.05, 2.1, cos(a) * 1.05)
		var area: Area3D = L.usabile(dove, Vector3(.9, 1.6, .9), DOPO, func():
			if radici_fatte[i]:
				return ""
			return "[Hold E] Tear the roots", func(): pass)
		_aree_radici.append(area)
	# La spina, arrugginita nel perno (Dopo): si tiene premuto.
	_area_spina = L.usabile(p + pendolo.SPINA_MODELLO * pendolo.S + Vector3(.15, 0, 0), Vector3(.5, .5, .5), DOPO, func():
		return "" if spina else "[Hold E] Work the rusted pin loose", func(): pass)


func _testo_generatore() -> String:
	if acceso:
		return ""
	if not gasolio:
		return "[E] Pour the diesel" if tanica else "[E] Generator · tank empty"
	if Time.get_ticks_msec() < _ingolfato_fino:
		return "Flooded. Wait a moment."
	return "[Hold E] Pull the starter · release in the green"


func _usa_generatore() -> void:
	if acceso:
		return
	if not gasolio:
		if not tanica:
			L.messaggio("Bone dry. There's a jerrycan by the pumps in the plant room.")
			return
		_versa()


func _versa() -> void:
	tanica = false
	if L.hud.has_method("togli_oggetto"):
		L.hud.togli_oggetto("tanica")
	L.attivo = false
	# La tanica arriva da chi guarda, si alza sopra il serbatoio, s'inclina col beccuccio sul tappo e versa;
	# poi torna dritta e si posa a terra accanto al bancale. Sempre sopra il generatore, mai dentro.
	var g: CharacterBody3D = L.giocatore
	var top := _cima_generatore()
	var verso_g := Vector3(g.global_position.x - GENERATORE.x, 0, g.global_position.z - GENERATORE.z).normalized()
	# Il beccuccio è sullo spigolo alto +X della tanica: +X verso la destra di chi guarda, così la tanica
	# mostra il fianco largo e s'inclina nel piano dello sguardo, da sinistra sul tappo.
	var destra_g := (-verso_g).cross(Vector3.UP).normalized()
	var yaw := atan2(-destra_g.z, destra_g.x)
	var base := Basis(Vector3.UP, yaw)
	var occhi: Vector3 = g.occhio.global_position
	var mani := occhi - verso_g * .45 - destra_g * .4 + Vector3.DOWN * .55
	var t: Node3D = L.ph("metal_jerrycan", mani, rad_to_deg(yaw), DOPO, false, 1.0)
	# Inclinata di 60° attorno al suo asse sottile (Z): il beccuccio (0,14; 0,455) va sopra il tappo.
	var b_incl := base * Basis(Vector3.BACK, deg_to_rad(-60.0))
	var becco := Vector3(.138, .455, -.04)
	# Il tappo del serbatoio è sul lato sinistro del coperchio (visto da chi versa), non al centro.
	var tappo := top - destra_g * .06
	var inclinata := _sopra_di(t, Transform3D(b_incl, tappo + Vector3.UP * .05 - b_incl * becco), top.y + .03)
	var dritta := _sopra_di(t, Transform3D(base, inclinata.origin + verso_g * .12), top.y + .06)
	var fuori := Transform3D(base, Vector3(GENERATORE.x, dritta.origin.y, GENERATORE.z) - destra_g * .85 + verso_g * .2)
	var a_terra := Transform3D(Basis(Vector3.UP, yaw + .4), Vector3(fuori.origin.x, FLOOR_LIV, fuori.origin.z))
	var tw := create_tween()
	tw.tween_property(t, "global_transform", dritta, .6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "global_transform", inclinata, .5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: _suono3d("gasolio", tappo, -4.0))
	tw.tween_property(t, "global_transform", inclinata.translated(Vector3.DOWN * .015), 1.8)
	tw.tween_property(t, "global_transform", dritta, .4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "global_transform", fuori, .45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(t, "global_transform", a_terra, .45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw.finished
	t.set_meta("prendibile", true)
	gasolio = true
	L.attivo = true
	L.messaggio("The tank's full. Now the choke: the red lever, closed for a cold start.")
	stato_cambiato.emit()


const FLOOR_LIV := 5.0

## Il punto più alto del generatore (dove sta il tappo del serbatoio), dal suo ingombro nel mondo.
func _cima_generatore() -> Vector3:
	var b := AABB()
	var primo := true
	for mi: MeshInstance3D in generatore.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() == _leva_aria or not mi.is_visible_in_tree():
			continue
		var w := mi.global_transform * mi.get_aabb()
		b = w if primo else b.merge(w)
		primo = false
	return Vector3(b.get_center().x, b.end.y, b.get_center().z)


## La posa `m` di `n`, alzata quanto basta perché il fondo dell'oggetto stia sopra la quota `minimo`.
func _sopra_di(n: Node3D, m: Transform3D, minimo: float) -> Transform3D:
	var b: AABB = m * L.aabb_locale(n)
	if b.position.y < minimo:
		m.origin.y += minimo - b.position.y
	return m


func _aria() -> void:
	aria_chiusa = not aria_chiusa
	create_tween().tween_property(_leva_aria, "rotation_degrees:x", -40.0 if aria_chiusa else 40.0, .15)
	L.suoni.suona("leva", GENERATORE + Vector3.UP * .5, -6.0)
	if acceso and not aria_chiusa:
		_avviato_da = -1.0
		_luci(true)
		L.messaggio("It settles into a steady chug.")
		stato_cambiato.emit()


func _presa() -> void:
	if not acceso:
		L.messaggio("Nothing in it. It needs a generator.")
		return
	collegato = true
	_cavo_terra.hide()
	_cavo_presa.show()
	L.suoni.suona("tasto", PRESA, 0.0)
	_suono3d("battuta_ok", PRESA, -6.0)
	L.messaggio("EMERGENCY FEED LIVE. The console wakes. Somewhere above, a crane motor clicks.")
	pendolo.alimenta(true)
	_spia_banco("Power", Color("#5bd35b"), 2.2)
	stato_cambiato.emit()


# --- Lo strappo ------------------------------------------------------------------------------------

func _avvio_riuscito() -> void:
	acceso = true
	_falliti = 0
	_motore.play()
	_fumo.emitting = true
	_suono3d("gruppo_avvio", GENERATORE + Vector3.UP * .5, 0.0)
	if aria_chiusa:
		# Con l'aria chiusa prende, ma va aperta subito o si spegne.
		_avviato_da = Time.get_ticks_msec() / 1000.0
		L.messaggio("It catches, coughing. Open the choke now, or it dies.")
	else:
		_luci(true)
	stato_cambiato.emit()


func _avvio_fallito(motivo: String) -> void:
	_suono3d("gruppo_fallito", GENERATORE + Vector3.UP * .5, -2.0)
	_falliti += 1
	if _falliti >= 2:
		_falliti = 0
		_ingolfato_fino = Time.get_ticks_msec() + 4000
		L.messaggio("Flooded. The smell of diesel. Give it a few seconds.")
	else:
		L.messaggio(motivo)


func _spegni() -> void:
	acceso = false
	_motore.stop()
	_fumo.emitting = false
	_suono3d("gruppo_fallito", GENERATORE + Vector3.UP * .5, -4.0)
	_luci(false)
	L.messaggio("It chokes and dies. The choke was still closed.")
	stato_cambiato.emit()


func _luci(accese: bool) -> void:
	for l in _luci_emergenza:
		create_tween().tween_property(l, "light_energy", 2.6 if accese else 0.0, .8)


# --- La pulsantiera ---------------------------------------------------------------------------------

func _suono_passo(dove: Vector3) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://Game/Audio/Passi/metallo_%d.wav" % (randi() % 6 + 1))
	p.volume_db = -10.0
	p.position = dove
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _pulsantiera() -> void:
	if not collegato:
		L.messaggio("Dead. The crane runs off the Pendulum's feed.")
		return
	_alla_pulsantiera = true
	_pulsantiera_da = Engine.get_process_frames()
	L.attivo = false
	L.giocatore.solo_sguardo = true
	_rumore_carro.play()
	_rumore_carro.stream_paused = true
	_camera_manovra(true)
	L.hud.mostra_aiuto("[W/S] bridge away / toward you   [A/D] trolley left / right   [E] hook down / up   [Q] step away")


func _lascia_pulsantiera() -> void:
	_alla_pulsantiera = false
	L.giocatore.solo_sguardo = false
	L.attivo = true
	_rumore_carro.stop()
	_camera_manovra(false)
	L.hud.mostra_aiuto("[Click] capture mouse   [J] notes")


# --- La spina ---------------------------------------------------------------------------------------

func _sfila_spina() -> void:
	if spina:
		return
	spina = true
	_suono3d("spina", pendolo.spina_dopo.global_position, 0.0)
	pendolo.spina_sfilata()
	L.messaggio("The pin's out. Forty years of rust on my glove. The outer ring is free.")
	stato_cambiato.emit()


# ================================================================================================
# Ogni fotogramma
# ================================================================================================

func _process(dt: float) -> void:
	if L == null or L.giocatore == null:
		return
	_aggiorna_gancio()
	if _alla_pulsantiera:
		_guida(dt)
		return
	if not L.attivo:
		return
	var mirato: Area3D = L.giocatore.bersaglio
	var premuto := Input.is_action_pressed("g_usa")
	# Lo strappo del generatore.
	var al_generatore: bool = mirato != null and L.usabili.has(mirato) and L.usabili[mirato].azione == _usa_generatore
	var vicino: bool = L.giocatore.global_position.distance_to(GENERATORE) < 2.6
	var pronto := gasolio and not acceso and Time.get_ticks_msec() >= _ingolfato_fino
	# Si comincia guardando il generatore; poi basta restargli vicino (la leva dell'aria è a un palmo).
	if pronto and premuto and (_caricando and vicino or al_generatore):
		if not _caricando:
			_caricando = true
			_carica = 0.0
			_cricchetto.play()
		_carica += dt / CARICA
		if _carica > 1.05:
			_caricando = false
			_cricchetto.stop()
			_avvio_fallito("Pulled too long: the cord jerked back.")
	elif _caricando:
		_caricando = false
		_cricchetto.stop()
		if pronto and vicino:
			var ok := _carica >= VERDE.x and _carica <= VERDE.y
			if not ok:
				_avvio_fallito("Not enough. Pull, and let go in the green." if _carica < VERDE.x else "Too much: it kicked back.")
			elif not aria_chiusa:
				_avvio_fallito("It coughs and won't catch. Cold engine: close the choke.")
			else:
				_avvio_riuscito()
	_barra.visible = _caricando
	_riempi.size.x = 252.0 * clampf(_carica, 0.0, 1.0)
	_riempi.color = Color(.4, .9, .5, .95) if _carica >= VERDE.x and _carica <= VERDE.y else Color(.93, .9, .82, .9)
	# Con l'aria chiusa il motore regge tre secondi.
	if acceso and aria_chiusa and _avviato_da > 0.0 and Time.get_ticks_msec() / 1000.0 - _avviato_da > 3.0:
		_avviato_da = -1.0
		_spegni()
	if acceso:
		generatore.position = GENERATORE + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * .002
	# Le radici: si tirano tenendo premuto.
	var fascio := _aree_radici.find(mirato) if mirato else -1
	if fascio >= 0 and not radici_fatte[fascio] and premuto and L.epoca == DOPO:
		if _tirando != fascio:
			_tirando = fascio
			_tiro = 0.0
		_tiro += dt / 1.6
		var f := _fasci[fascio]
		f.position = Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * .012 * _tiro
		if Time.get_ticks_msec() > _prossimo_sforzo:
			_prossimo_sforzo = Time.get_ticks_msec() + 700
			L.suoni.suona("legno_strappo", f.global_position + Vector3.UP * 2.0, -8.0)
			L.hud_vita.colpo(.06)
		if _tiro >= 1.0:
			_strappa(fascio)
	elif _tirando >= 0:
		if not radici_fatte[_tirando]:
			_fasci[_tirando].position = Vector3.ZERO
		_tirando = -1
	# La spina: un quarto di giro alla volta, la ruggine cede.
	var s: Node3D = pendolo.spina_dopo
	if not spina and mirato == _area_spina and _area_spina != null and premuto and L.epoca == DOPO:
		_tiro_spina += dt / 2.4
		s.rotation.x = sin(_tiro_spina * 40.0) * .12 * _tiro_spina
		s.position.x = pendolo.SPINA_MODELLO.x + .05 * _tiro_spina
		if Time.get_ticks_msec() > _prossimo_sforzo:
			_prossimo_sforzo = Time.get_ticks_msec() + 520
			_suono3d("spina", s.global_position, -14.0)
			L.hud_vita.colpo(.05)
		if _tiro_spina >= 1.0:
			_sfila_spina()
	elif not spina and _tiro_spina > 0.0:
		_tiro_spina = 0.0
		s.rotation.x = 0.0
		s.position.x = pendolo.SPINA_MODELLO.x


func _strappa(i: int) -> void:
	radici_fatte[i] = true
	_tirando = -1
	var f := _fasci[i]
	f.position = Vector3.ZERO
	_suono3d("radici", f.global_position + Vector3.UP * 2.0, 0.0)
	L.famiglia.agita(1.5)
	var t := create_tween().set_parallel()
	var k := 0
	for r: Node3D in f.get_children():
		var ritardo := k * .06
		t.tween_property(r, "rotation", Vector3(randf_range(-.5, .5), randf_range(-.6, .6), randf_range(-.5, .5)), .5) \
				.set_delay(ritardo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.tween_property(r, "position", Vector3(randf_range(-.4, .4), -1.1, randf_range(.3, .8)), .55) \
				.set_delay(ritardo + .2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(r, "scale", Vector3(1.0, .25, 1.0), .55).set_delay(ritardo + .2)
		k += 1
	if radici_fatte.all(func(x: bool) -> bool: return x):
		pendolo.radici_strappate = true
		L.messaggio("The last roots let go. The inner ring rocks, free.")
	stato_cambiato.emit()


# --- Il carroponte -----------------------------------------------------------------------------------

## Il banco comandi della gru nella sala di controllo (bunker_lab: "BancoGru", modello banco_gru): le leve
## del ponte (attorno a X) e del carrello (attorno a Z) seguono i tasti, il fungo del gancio si abbassa
## con E, le spie: POWER con la corrente, MOVING mentre ponte, carrello o gancio si muovono.
var _banco: Node3D
func _nodo_banco(nome: String) -> Node3D:
	if _banco == null or not is_instance_valid(_banco):
		_banco = L.bunker.find_child("BancoGru", true, false) as Node3D
	return _banco.find_child(nome, true, false) as Node3D if _banco else null


func _spia_banco(nome: String, c: Color, e: float) -> void:
	var spia := _nodo_banco(nome) as MeshInstance3D
	if spia:
		spia.material_override = _luce(c, e) if e > 0.0 else null


func _leve_banco(v: Vector3, dt: float, muove: bool) -> void:
	var k := 1.0 - exp(-dt * 14.0)
	var ponte_l := _nodo_banco("LevaPonte")
	var carro_l := _nodo_banco("LevaCarrello")
	var avanti := -signf(v.z) if absf(v.z) > .001 else 0.0
	var lato := signf(v.x) if absf(v.x) > .001 else 0.0
	if ponte_l:
		ponte_l.rotation.x = lerpf(ponte_l.rotation.x, -avanti * .45, k)
	if carro_l:
		carro_l.rotation.z = lerpf(carro_l.rotation.z, -lato * .45, k)
	var in_moto := muove or not _rumore_carro.stream_paused
	if in_moto != _spia_moto:
		_spia_moto = in_moto
		_spia_banco("Moving", Color("#e0a02e"), 2.4 if in_moto else 0.0)
var _spia_moto := false


func _premi_gancio() -> void:
	var fungo := _nodo_banco("PulsanteGancio")
	if fungo == null:
		return
	var y := fungo.position.y
	var t := create_tween()
	t.tween_property(fungo, "position:y", y - .02, .07)
	t.tween_property(fungo, "position:y", y, .15)
	L.suoni.suona("tasto", fungo.global_position, -8.0)


## La camera di manovra: mentre si governa la gru la visuale lascia gli occhi di Lucius e va nella camera,
## in alto e dietro il gancio, e segue il carrello (si vedono bene ponte, fune, gancio e trave). Quando ci si
## stacca torna sugli occhi. Gli assi dei comandi restano quelli della sala: avanti = verso il fondo.
var _cam_gru: Camera3D
var _cam_gru_attiva := false
var _ritorno: Tween
func _camera_manovra(attiva: bool) -> void:
	var g: CharacterBody3D = L.giocatore
	var occhio: Camera3D = g.occhio
	if _cam_gru == null:
		_cam_gru = Camera3D.new()
		_cam_gru.name = "CameraGru"
		_cam_gru.near = .05
		add_child(_cam_gru)
	if _ritorno and _ritorno.is_valid():
		_ritorno.kill()
	if attiva:
		_cam_gru.fov = occhio.fov
		_cam_gru.cull_mask = occhio.cull_mask
		_cam_gru.environment = occhio.environment
		_cam_gru.attributes = occhio.attributes
		_cam_gru.global_transform = occhio.global_transform
		_cam_gru.make_current()
		_cam_gru_attiva = true
		g.arma.visible = false
	else:
		_cam_gru_attiva = false
		_ritorno = create_tween()
		_ritorno.tween_method(func(k: float) -> void:
			_cam_gru.global_transform = _cam_gru.global_transform.interpolate_with(occhio.global_transform, k), 0.0, 1.0, .55) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_ritorno.tween_callback(func() -> void:
			occhio.make_current()
			g.arma.visible = true)


## Dove sta la camera di manovra: 7 m dietro il gancio (verso la sala), sotto il ponte, guardando la
## fune tra il carrello e il gancio.
func _posa_camera_gru() -> Transform3D:
	var gancio_p := gancio.global_position
	var carro := carrello.global_position
	# Più in basso del ponte e 7 m dietro: ponte, fune, gancio e trave entrano interi nel quadro.
	var guarda := carro.lerp(gancio_p, .75) + Vector3.DOWN * .4
	var da := Vector3(clampf(carro.x * .6, -6.5, 6.5), 8.9, clampf(carro.z + 7.0, ROTAIA_Z.y + 4.0, -140.9))
	return Transform3D(Basis.looking_at((guarda - da).normalized(), Vector3.UP), da)


func _guida(dt: float) -> void:
	if _cam_gru_attiva and _cam_gru:
		var k := 1.0 - exp(-dt * 3.0)
		_cam_gru.global_transform = _cam_gru.global_transform.interpolate_with(_posa_camera_gru(), k)
	if Input.is_action_just_pressed("g_lente") or L.giocatore.global_position.distance_to(PULSANTIERA) > 3.0:
		_lascia_pulsantiera()
		return
	# Assi fissi, come sui comandi veri: dalla cabina si guarda verso sud. W/S fanno correre il ponte
	# lungo la camera (avanti = verso il fondo), A/D il carrello lungo il ponte; dove si guardi non conta.
	var avanti := Vector3.FORWARD
	var destra := Vector3.RIGHT
	var v := Vector3.ZERO
	if Input.is_action_pressed("g_avanti"):
		v += avanti
	if Input.is_action_pressed("g_indietro"):
		v -= avanti
	if Input.is_action_pressed("g_destra"):
		v += destra
	if Input.is_action_pressed("g_sinistra"):
		v -= destra
	var muove := v.length() > .1
	_leve_banco(v, dt, muove)
	if muove:
		v = v.normalized() * .9 * dt
		ponte.position.z = clampf(ponte.position.z + v.z, ROTAIA_Z.y + 1.0, ROTAIA_Z.x - .5)
		carrello.position.x = clampf(carrello.position.x + v.x, PONTE_X.x + .6, PONTE_X.y - .6)
	_rumore_carro.stream_paused = not muove and is_equal_approx(_gancio_quota, GANCIO_Y.y if _gancio_su else _fondo())
	if Input.is_action_just_pressed("g_usa") and Engine.get_process_frames() > _pulsantiera_da + 2:
		_gancio_su = not _gancio_su
		_premi_gancio()
	var meta := GANCIO_Y.y if _gancio_su else _fondo()
	var prima := _gancio_quota
	_gancio_quota = move_toward(_gancio_quota, meta, .8 * dt)
	if not is_equal_approx(prima, _gancio_quota):
		_rumore_carro.stream_paused = false
	# Aggancio: il gancio in basso sul golfare.
	if not _agganciata and not trave_tolta and not _gancio_su and _golfare().distance_to(gancio.global_position) < .35:
		_agganciata = true
		_suono3d("gancio", gancio.global_position, 0.0)
		L.messaggio("Hooked. Lift it clear of the rings.")
		_gancio_su = true
	# Posa: agganciata, lontana dal Pendolo, il gancio scende finché la trave tocca terra.
	if _agganciata and not _gancio_su and _gancio_quota <= _fondo() + .01:
		var orizz := gancio.global_position - pendolo.global_position
		orizz.y = 0.0
		if orizz.length() > 3.6:
			_posa_trave()
		else:
			_gancio_su = true
			L.messaggio("Not there: it would land on the Pendulum.")


## Quanto può scendere il gancio: fino a terra, o finché la trave appesa tocca terra, o fino al golfare.
func _fondo() -> float:
	if _agganciata:
		return 5.0 + .2 + .3
	var g := _golfare()
	var orizz := Vector2(gancio.global_position.x - g.x, gancio.global_position.z - g.z)
	if not trave_tolta and orizz.length() < .5:
		return g.y + .02
	return GANCIO_Y.x


func _golfare() -> Vector3:
	return trave.global_transform * Vector3(0, .3, 0)


func _aggiorna_gancio() -> void:
	if gancio == null:
		return
	var sopra := carrello.global_position + Vector3(0, .0, 0)
	gancio.global_position = Vector3(sopra.x, _gancio_quota, sopra.z)
	var lunga := sopra.y - _gancio_quota - .4
	_fune.global_position = Vector3(sopra.x, _gancio_quota + .45 + lunga * .5, sopra.z)
	_fune.scale = Vector3(1, maxf(lunga, .05), 1)
	if _agganciata and not trave_tolta:
		# Appesa al baricentro la trave si raddrizza piano e ondeggia appena.
		var b := trave.global_basis
		var x := b.x
		x.y = lerpf(x.y, 0.0, .03)
		x = x.normalized()
		var z := x.cross(Vector3.UP).normalized()
		var y := z.cross(x).normalized()
		var dondola := sin(Time.get_ticks_msec() * .0025) * .02
		trave.global_transform = Transform3D(Basis(x, y, z).rotated(Vector3.UP, dondola * .1), gancio.global_position - Vector3(0, .32, 0))


func _posa_trave() -> void:
	_agganciata = false
	trave_tolta = true
	var a := trave.global_transform
	a.origin.y = 5.0 + .19
	var x := a.basis.x
	x.y = 0.0
	x = x.normalized()
	a.basis = Basis(x, Vector3.UP, x.cross(Vector3.UP).normalized() * -1.0).orthonormalized()
	create_tween().tween_property(trave, "global_transform", a, .25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_suono3d("trave_posata", a.origin, 2.0)
	L.hud_vita.colpo(.12)
	L.messaggio("Down. The rings are clear of the girder.")
	_gancio_su = true
	_lascia_pulsantiera()
	stato_cambiato.emit()


# ================================================================================================
# Stato e utilità
# ================================================================================================

func pronto_per_battere() -> bool:
	return collegato and trave_tolta and radici_fatte.all(func(x: bool) -> bool: return x) and spina


func salva() -> Dictionary:
	return {"tanica": tanica, "gasolio": gasolio, "acceso": acceso and not aria_chiusa, "collegato": collegato,
			"trave": trave_tolta, "radici": radici_fatte.duplicate(), "spina": spina,
			"ponte": ponte.position.z, "carrello": carrello.position.x}


func ripristina(d: Dictionary) -> void:
	if d.is_empty():
		return
	tanica = d.get("tanica", tanica)
	if d.get("gasolio", false) and not gasolio:
		gasolio = true
	if d.get("acceso", false) and not acceso:
		acceso = true
		aria_chiusa = false
		_leva_aria.rotation_degrees.x = 40.0
		_motore.play()
		_fumo.emitting = true
		_luci(true)
	if d.get("collegato", false) and not collegato:
		collegato = true
		_cavo_terra.hide()
		_cavo_presa.show()
		pendolo.alimenta(true)
		_spia_banco("Power", Color("#5bd35b"), 2.2)
	ponte.position.z = d.get("ponte", ponte.position.z)
	carrello.position.x = d.get("carrello", carrello.position.x)
	if d.get("trave", false) and not trave_tolta:
		trave_tolta = true
		var a := trave.global_transform
		a.origin = pendolo.global_position + Vector3(4.6, .19, -4.0)
		a.basis = Basis(Vector3.UP, .4)
		trave.global_transform = a
	var r: Array = d.get("radici", [])
	for i in mini(3, r.size()):
		if r[i] and not radici_fatte[i]:
			radici_fatte[i] = true
			_fasci[i].hide()
	pendolo.radici_strappate = radici_fatte.all(func(x: bool) -> bool: return x)
	if d.get("spina", false) and not spina:
		spina = true
		pendolo.togli_spina()


func _suono3d(nome: String, dove: Vector3, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = load(LAB % nome)
	p.volume_db = db
	p.unit_size = 4.0
	p.position = dove
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


func _mat(c: Color, r: float, m: float) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.roughness = r
	s.metallic = m
	return s


func _luce(c: Color, e: float) -> StandardMaterial3D:
	var s := _mat(c, .4, 0.0)
	if e > 0.0:
		s.emission_enabled = true
		s.emission = c
		s.emission_energy_multiplier = e
	return s


func _box(genitore: Node3D, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = p
	genitore.add_child(m)
	return m
