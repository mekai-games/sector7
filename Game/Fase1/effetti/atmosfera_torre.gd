extends Node3D
## Atmosfera dentro la torre, aggiunta sopra la geometria già costruita (torre.gd non cambia):
##   vetri      i vetri dei moduli diventano vetri bagnati con gocce e rivoli (vetro_pioggia.gdshader)
##   decalcomanie  umido, muffa, crepe, colature e sporco proiettati su muri, soffitti e pavimenti
##   polvere    granelli che si vedono solo dove arriva la luce (finestre, torcia)
##   nebbie     FogVolume locali: foschia della pioggia, nebbia bassa del 30, polvere delle macerie
##   acqua      pozzanghere con i cerchi delle gocce e schizzi sotto i buchi del tetto
##   sangue     pozze, strisciate e schizzi: scie che raccontano dove sono passate le creature
##   luci vive  lampade d'emergenza che pulsano, neon che sfarfallano
## Tutto appartiene al piano su cui sta (si spegne con lui) e nulla ha collisioni.

const M := preload("res://Game/Fase1/torre/misure.gd")
const VETRO := preload("res://Game/Fase1/effetti/vetro_pioggia.gdshader")
const POZZA := preload("res://Game/Fase1/effetti/pozzanghera.gdshader")
const TEX := "res://Game/Fase1/texture/%s.png"
## Texture del sangue con normale (_n) e rugosità (_orm).
const SANGUE := ["sangue", "sangue_schizzo", "sangue_scia", "impronta"]
## Distanza oltre la quale le decalcomanie spariscono (non costano più nulla).
const SFUMA_DECAL := 22.0

var torre: Node3D
var rng := RandomNumberGenerator.new()
var _texture := {}
var _vive: Array = []   # [luce, energia base, modo, fase]
var _mat_polvere: StandardMaterial3D
## Black-out delle luci d'emergenza: secondi al prossimo e durata di quello in corso.
var _prossimo_buio := 9.0
var _buio := 0.0


func costruisci(nuova_torre: Node3D) -> void:
	torre = nuova_torre
	name = "AtmosferaTorre"
	rng.seed = 4401
	_vetri()
	for n in torre.radici:
		_decalcomanie(n)
		_storie(n)
		_luci_vive(n)
	_polveri()
	_nebbie()
	_acqua()
	_sangue()


func _process(dt: float) -> void:
	var t := Time.get_ticks_msec() * .001
	# Allarme: tutte le luci rosse respirano insieme, dal quasi buio al pieno, con un battito
	# lento; ogni tanto un black-out di mezzo secondo e la ripartenza a scatti.
	_prossimo_buio -= dt
	if _prossimo_buio <= 0.0:
		_prossimo_buio = rng.randf_range(8.0, 16.0)
		_buio = rng.randf_range(.35, .8)
	_buio = maxf(_buio - dt, 0.0)
	var onda := pow(.5 + .5 * sin(t * TAU * .42), 2.2)
	var allarme := .06 + 1.2 * onda
	if _buio > 0.0:
		allarme = .03 if _buio > .18 or fmod(t * 31.0, 1.0) < .5 else .9
	var rosso: Material = torre.mat.emergenza_rossa
	if rosso is StandardMaterial3D:
		(rosso as StandardMaterial3D).emission_energy_multiplier = .4 + 4.0 * allarme
	for v in _vive:
		var luce: Light3D = v[0]
		if not luce.is_visible_in_tree():
			continue
		match v[2]:
			"pulsa":
				luce.light_energy = v[1] * allarme * float(luce.get_meta("attenua", 1.0))
			"sfarfalla":
				# Lunghi tratti accesi, poi scatti irregolari: un neon che sta morendo. "attenua": la corrente
				# che cala (la sala quadri del 29, sequenze/discesa.gd).
				var ciclo := fmod(t + v[3], 7.0)
				var spento := ciclo > 5.6 and fmod(ciclo * 23.0, 1.0) > .45
				luce.light_energy = v[1] * (.15 if spento else (.9 + .1 * sin(t * 60.0))) * float(luce.get_meta("attenua", 1.0))


# --- Vetri -----------------------------------------------------------------------------

func _vetri() -> void:
	var vetri := []
	for chiave in ["vetro0", "vetro1", "vetro-1"]:
		if torre.materiali_cantiere.has(chiave):
			vetri.append(torre.materiali_cantiere[chiave])
	if vetri.is_empty():
		return
	var bagnato := ShaderMaterial.new()
	bagnato.shader = VETRO
	for n in torre.radici:
		for nodo in torre.radici[n].find_children("*", "MeshInstance3D", true, false):
			var mi := nodo as MeshInstance3D
			if mi.mesh == null:
				continue
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i) in vetri:
					mi.set_surface_override_material(i, bagnato)


# --- Decalcomanie ----------------------------------------------------------------------

func _tex(nome: String) -> Texture2D:
	if not _texture.has(nome):
		_texture[nome] = load(TEX % nome)
	return _texture[nome]


## Decalcomania sul piano `n`: `centro` sulla superficie, `normale` uscente, `lato` x `alto` metri.
func decal(n: int, tipo: String, centro: Vector3, normale: Vector3, lato: float, alto := -1.0, giro := 0.0,
		forza := 1.0) -> Decal:
	var d := Decal.new()
	d.texture_albedo = _tex(tipo)
	if tipo in SANGUE:
		# Sangue: il rilievo dello spessore e il lucido del bagnato (genera_sangue.py): la torcia ci fa
		# i riflessi dove è spesso, il secco ai bordi resta opaco.
		d.texture_normal = _tex(tipo + "_n")
		d.texture_orm = _tex(tipo + "_orm")
	if tipo == "crepa":
		# Crepe sottili e grigie, non tratti neri: si leggono di più come rilievo che come disegno.
		d.texture_normal = _tex("crepa_n")
		forza *= .5
		d.modulate = Color(.55, .52, .48)
	# Spessore basso: la decalcomania dipinge solo la superficie, non le gambe di chi ci passa sopra.
	d.size = Vector3(lato, .16, alto if alto > 0.0 else lato)
	d.albedo_mix = forza
	d.modulate = Color(d.modulate, forza)
	d.normal_fade = .35
	d.upper_fade = .2
	d.lower_fade = .2
	d.distance_fade_enabled = true
	d.distance_fade_begin = SFUMA_DECAL
	d.distance_fade_length = 6.0
	d.cull_mask = 1
	torre.radici[n].add_child(d)
	# La decalcomania proietta lungo il suo -Y: lo si allinea alla normale della superficie.
	var y := normale.normalized()
	var su := Vector3.UP if absf(y.y) < .9 else Vector3.FORWARD
	var x := su.cross(y).normalized()
	var z := x.cross(y).normalized()
	d.global_transform = Transform3D(Basis(x, y, z).rotated(y, deg_to_rad(giro)), centro)
	return d


func _decalcomanie(n: int) -> void:
	var y := M.y(n)
	var alto := M.LIBERA
	# Corridoio: muri nord e sud, soffitto, pavimento.
	for i in 26:
		var x := rng.randf_range(M.X0 + 1.0, M.FINE_CORRIDOIO - .6)
		var lato := 1.0 if rng.randf() < .5 else -1.0
		var z := lato * (M.CORRIDOIO - .08)
		var normale := Vector3(0, 0, -lato)
		var caso := rng.randf()
		if caso < .3:
			decal(n, "umido", Vector3(x, y + rng.randf_range(1.6, 2.7), z), normale, rng.randf_range(.9, 2.0), -1, rng.randf() * 360, .85)
		elif caso < .5:
			decal(n, "muffa", Vector3(x, y + rng.randf_range(.1, .7), z), normale, rng.randf_range(.6, 1.3), -1, rng.randf() * 360)
		elif caso < .7:
			decal(n, "crepa", Vector3(x, y + rng.randf_range(.8, 2.4), z), normale, rng.randf_range(.7, 1.5), -1, rng.randf() * 360, .9)
		else:
			decal(n, "colatura", Vector3(x, y + alto - .9, z), normale, rng.randf_range(.5, 1.2), 1.8, 0.0, .8)
	for i in 10:
		var x := rng.randf_range(M.X0 + 1.0, M.FINE_CORRIDOIO - 1.0)
		decal(n, "umido", Vector3(x, y + alto - .02, rng.randf_range(-.4, .4)), Vector3.DOWN, rng.randf_range(1.2, 2.4), -1, rng.randf() * 360, .9)
		decal(n, "sporco", Vector3(rng.randf_range(M.X0 + 1.0, M.FINE_CORRIDOIO - 1.0), y + .02, rng.randf_range(-.6, .6)),
				Vector3.UP, rng.randf_range(.8, 1.8), -1, rng.randf() * 360, .8)
	# Stanze costruite: soffitti macchiati, pavimenti sporchi, muffa negli angoli.
	for stanza: AABB in torre.piani[n].stanze():
		var area := stanza.size.x * stanza.size.z
		for i in int(area / 6.0):
			var p := stanza.position + Vector3(rng.randf() * stanza.size.x, 0, rng.randf() * stanza.size.z)
			decal(n, "umido" if rng.randf() < .7 else "muffa", Vector3(p.x, y + alto - .02, p.z), Vector3.DOWN,
					rng.randf_range(1.0, 2.6), -1, rng.randf() * 360, .9)
			decal(n, "sporco", Vector3(p.x + rng.randf_range(-1, 1), y + .02, p.z + rng.randf_range(-1, 1)), Vector3.UP,
					rng.randf_range(.8, 1.6), -1, rng.randf() * 360, .7)
		for angolo in [Vector2(stanza.position.x + .1, stanza.position.z + .1), Vector2(stanza.end.x - .1, stanza.end.z - .1)]:
			var normale := Vector3(1 if angolo.x < stanza.get_center().x else -1, 0, 0)
			decal(n, "muffa", Vector3(angolo.x, y + rng.randf_range(.2, 2.4), angolo.y + rng.randf_range(-.6, .6) * signf(stanza.get_center().z - angolo.y)),
					normale, rng.randf_range(.8, 1.6), -1, rng.randf() * 360)


## Tracce di chi è passato prima: mani insanguinate, fuliggine, scritte sui muri del corridoio.
## Mai sopra una porta: si sceglie un tratto di muro libero.
const SCRITTE := {
	31: [["scritta_aiuto", -9.5, -1.0]],
	30: [["scritta_sentono", -2.5, 1.0], ["scritta_conta", 10.5, -1.0]],
	29: [["scritta_scendere", -1.5, -1.0]],
}


func _storie(n: int) -> void:
	var y := M.y(n)
	for s in SCRITTE.get(n, []):
		var lato: float = s[2]
		var x := _muro_libero(n, lato, s[1], 1.3)
		decal(n, s[0], Vector3(x, y + 1.55, lato * (M.CORRIDOIO - .08)), Vector3(0, 0, -lato), 1.6, .8, 0.0, .95)
	# Mani insanguinate accanto ad alcune porte, a varie altezze, qualcuna strisciata giù.
	for i in 5:
		var lato := 1.0 if rng.randf() < .5 else -1.0
		var x := _muro_libero(n, lato, rng.randf_range(M.X0 + 2.0, M.FINE_CORRIDOIO - 2.0), .4)
		decal(n, "impronta", Vector3(x, y + rng.randf_range(.9, 1.5), lato * (M.CORRIDOIO - .08)), Vector3(0, 0, -lato),
				rng.randf_range(.28, .36), rng.randf_range(.4, .55), rng.randf_range(-25.0, 25.0), .9)
	# Fuliggine: fumo salito lungo il muro da cavi bruciati e dal quadro elettrico.
	decal(n, "fuliggine", Vector3(12.6, y + 2.2, -M.CORRIDOIO + .08), Vector3(0, 0, 1), 1.4, 2.0, 0.0, .9)
	for i in 2:
		var lato := 1.0 if rng.randf() < .5 else -1.0
		var x := _muro_libero(n, lato, rng.randf_range(M.X0 + 3.0, M.FINE_CORRIDOIO - 3.0), .8)
		decal(n, "fuliggine", Vector3(x, y + 1.9, lato * (M.CORRIDOIO - .08)), Vector3(0, 0, -lato), rng.randf_range(1.2, 1.8),
				rng.randf_range(1.8, 2.6), 0.0, .75)


## X più vicina a `x` su un muro del corridoio (lato ±1) a distanza `margine` + mezza porta da ogni porta.
func _muro_libero(n: int, lato: float, x: float, margine: float) -> float:
	var porte: Array[float] = []
	for p in torre.piani[n].porte.values():
		var porta := p as Node3D
		if porta and signf(porta.global_position.z) == signf(lato) and absf(porta.global_position.z) < M.CORRIDOIO + .3:
			porte.append(porta.global_position.x + .46)
	for k in 40:
		for prova in [x + k * .25, x - k * .25]:
			var libero := true
			for px in porte:
				if absf(prova - px) < .46 + margine:
					libero = false
					break
			if libero and prova > M.X0 + 1.0 and prova < M.FINE_CORRIDOIO - .8:
				return prova
	return x


# --- Polvere ---------------------------------------------------------------------------

## Granelli illuminati: il materiale è ombreggiato, quindi brillano solo nella luce.
func polvere(n: int, centro: Vector3, misure: Vector3, quanti := 70) -> void:
	if _mat_polvere == null:
		_mat_polvere = StandardMaterial3D.new()
		_mat_polvere.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mat_polvere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_polvere.albedo_color = Color(.55, .53, .5, .3)
		_mat_polvere.roughness = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2(.008, .008)
	quad.material = _mat_polvere
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = misure * .5
	proc.gravity = Vector3(0, -.015, 0)
	proc.initial_velocity_min = .0
	proc.initial_velocity_max = .04
	proc.spread = 180.0
	proc.turbulence_enabled = true
	proc.turbulence_noise_strength = .6
	proc.turbulence_noise_scale = 3.0
	proc.turbulence_influence_min = .02
	proc.turbulence_influence_max = .06
	proc.scale_min = .6
	proc.scale_max = 1.4
	var p := GPUParticles3D.new()
	p.process_material = proc
	p.draw_pass_1 = quad
	p.amount = quanti
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.visibility_aabb = AABB(-misure * .6, misure * 1.2)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torre.radici[n].add_child(p)
	p.global_position = centro


func _polveri() -> void:
	for n in torre.radici:
		var y := M.y(n)
		# Lungo tutto il corridoio, più fitta vicino ai crolli.
		polvere(n, Vector3(-3.0, y + 1.6, 0), Vector3(32, 2.6, 2.2), 160)
		polvere(n, Vector3(-17.0, y + 1.5, 0), Vector3(5, 2.6, 2.2), 90)
		for stanza: AABB in torre.piani[n].stanze():
			polvere(n, stanza.get_center() + Vector3(0, y + 1.6, 0) - Vector3(0, stanza.get_center().y, 0),
					Vector3(stanza.size.x, 2.4, stanza.size.z), int(stanza.size.x * stanza.size.z * 2.5))


# --- Nebbie locali ------------------------------------------------------------------------

func nebbia(n: int, centro: Vector3, misure: Vector3, densita: float, colore := Color("#9aa7a2"),
		caduta := 0.0) -> FogVolume:
	var v := FogVolume.new()
	v.size = misure
	v.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	var m := FogMaterial.new()
	m.density = densita
	m.albedo = colore
	m.height_falloff = caduta
	m.edge_fade = .6
	v.material = m
	torre.radici[n].add_child(v)
	v.global_position = centro
	return v


func _nebbie() -> void:
	# 31: la pioggia che entra dal tetto crollato fa una foschia chiara.
	nebbia(31, Vector3(-17.5, 1.6, 0), Vector3(6, 3.3, 2.6), .14, Color("#b4c0bc"))
	# 30: nebbia bassa e densa verso il crollo da cui sale il branco.
	nebbia(30, Vector3(-11.0, M.y(30) + .35, 0), Vector3(16, .9, 2.4), .45, Color("#8d9893"), 1.5)
	nebbia(30, Vector3(-16.5, M.y(30) - .5, 0), Vector3(6, 3.0, 2.6), .35, Color("#7f8a85"))
	# 29: polvere delle macerie in fondo al corridoio e nella stanza della scala di servizio.
	nebbia(29, Vector3(-14.5, M.y(29) + 1.4, 0), Vector3(6, 3, 2.4), .2, Color("#8b8578"))
	nebbia(29, Vector3(0, M.y(29) + 1.2, 7.0), Vector3(7.6, 2.6, 5.6), .06, Color("#8b8578"))
	# Vano scala principale: un filo di fumo che sale.
	nebbia(30, Vector3(17.4, M.y(30) + 2.0, -3.6), Vector3(6, 4.6, 4.6), .07, Color("#8f9894"))


# --- Acqua ----------------------------------------------------------------------------------

func pozza(n: int, centro: Vector3, lato: Vector2, giro := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = lato
	var m := ShaderMaterial.new()
	m.shader = POZZA
	m.set_shader_parameter("seme", rng.randf() * 100.0)
	piano.material = m
	mi.mesh = piano
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torre.radici[n].add_child(mi)
	mi.global_position = centro + Vector3(0, .018, 0)
	mi.rotation.y = deg_to_rad(giro)


## Schizzi delle gocce che arrivano a terra (piccolo emettitore a pavimento).
func schizzi(n: int, centro: Vector3, misure: Vector2) -> void:
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(.78, .84, .86, .6)
	m.albedo_texture = _goccia()
	m.roughness = .1
	var quad := QuadMesh.new()
	quad.size = Vector2(.022, .03)
	quad.material = m
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(misure.x * .5, .01, misure.y * .5)
	proc.direction = Vector3.UP
	proc.spread = 55.0
	proc.initial_velocity_min = .6
	proc.initial_velocity_max = 1.4
	proc.gravity = Vector3(0, -9.8, 0)
	var p := GPUParticles3D.new()
	p.process_material = proc
	p.draw_pass_1 = quad
	p.amount = int(clampf(misure.x * misure.y * 40.0, 60.0, 240.0))
	p.lifetime = .32
	p.visibility_aabb = AABB(Vector3(-misure.x, -.2, -misure.y), Vector3(misure.x * 2, .8, misure.y * 2))
	torre.radici[n].add_child(p)
	p.global_position = centro + Vector3(0, .03, 0)


## Goccia tonda e morbida per gli schizzi (niente quadratini bianchi).
func _goccia() -> Texture2D:
	if _texture.has("_goccia"):
		return _texture["_goccia"]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for yy in 16:
		for xx in 16:
			var r := Vector2(xx - 7.5, yy - 7.5).length() / 8.0
			img.set_pixel(xx, yy, Color(1, 1, 1, clampf(1.0 - r * r, 0.0, 1.0)))
	_texture["_goccia"] = ImageTexture.create_from_image(img)
	return _texture["_goccia"]


func _acqua() -> void:
	var sotto: Vector3 = torre.punto("pioggia_dentro")
	pozza(31, Vector3(sotto.x, 0, .1), Vector2(3.2, 2.2), 8)
	schizzi(31, Vector3(sotto.x, 0, 0), Vector2(3.4, 1.8))
	pozza(31, Vector3(-14.2, 0, -.5), Vector2(1.4, 1.0), 40)
	# Facciate crollate: la pioggia entra di sbieco, schizza a terra e lascia pozze lungo il bordo.
	var esterno: Node3D = torre.get_parent().get_node_or_null("Esterno")
	for f in [[31, -4.0, 4.0, M.NORD], [31, -12.0, -8.0, M.SUD], [29, -8.0, -4.0, M.SUD], [31, 0.0, 4.0, M.SUD]]:
		var y := M.y(f[0])
		var s: int = f[3]
		var centro := Vector3((f[1] + f[2]) * .5, 0, s * (M.Z1 - .9))
		var largo: float = f[2] - f[1]
		if esterno:
			esterno.pioggia_obliqua(Vector3(centro.x, y + 3.2, s * (M.Z1 + 1.0)), Vector3(largo, .4, 1.6),
					Vector3(0, 0, -s), int(largo * 45.0))
		schizzi(f[0], Vector3(centro.x, y, s * (M.Z1 - 1.4)), Vector2(largo - .4, 1.4))
		pozza(f[0], Vector3(centro.x + rng.randf_range(-1, 1), y, s * (M.Z1 - 1.2)), Vector2(largo * .55, 1.3), rng.randf_range(-15, 15))
	# 30 e 29: l'acqua scende dai crolli in fondo a ovest.
	pozza(30, Vector3(-13.6, M.y(30), .3), Vector2(2.0, 1.6), 20)
	pozza(29, Vector3(-12.2, M.y(29), .4), Vector2(2.6, 1.8), -30)
	pozza(29, Vector3(-3.0, M.y(29), -.2), Vector2(1.2, .9), 70)


# --- Sangue -----------------------------------------------------------------------------------

## Scia di strisciate da `da` ad `a` a terra (orientate lungo il percorso).
func scia(n: int, da: Vector3, a: Vector3, passo := 1.3) -> void:
	var verso := a - da
	var giro := rad_to_deg(atan2(verso.x, verso.z))
	var quante := maxi(1, int(verso.length() / passo))
	for i in quante:
		var p := da.lerp(a, (i + rng.randf_range(.2, .8)) / quante) + Vector3(rng.randf_range(-.15, .15), 0, rng.randf_range(-.15, .15))
		decal(n, "sangue_scia", p + Vector3(0, .02, 0), Vector3.UP, rng.randf_range(.5, .8), passo * 1.25,
				giro + rng.randf_range(-10, 10), rng.randf_range(.65, .95))


func _sangue() -> void:
	var y30 := M.y(30)
	var y29 := M.y(29)
	# 30: dal crollo a ovest le creature hanno trascinato qualcosa fino alle porte del 30B e 30F.
	scia(30, Vector3(-14.5, y30, -.1), Vector3(-6.0, y30, .3))
	decal(30, "sangue", Vector3(-10.9, y30 + .02, -.7), Vector3.UP, 1.6, -1, 30)
	decal(30, "sangue_schizzo", Vector3(-9.6, y30 + 1.5, -M.CORRIDOIO + .085), Vector3(0, 0, 1), 1.4, -1, 0)
	decal(30, "sangue_schizzo", Vector3(-12.6, y30 + 1.2, M.CORRIDOIO - .085), Vector3(0, 0, -1), 1.2, -1, 0)
	decal(30, "sangue", Vector3(.3, y30 + .02, 2.4), Vector3.UP, .9, -1, 75, .85)
	# 29: la guardia è stata trascinata dalla pistola alla porta di servizio e poi verso ovest.
	var pistola: Vector3 = torre.punto("pistola")
	decal(29, "sangue", pistola + Vector3(-.1, .01, .1), Vector3.UP, 1.9, -1, 15)
	scia(29, pistola + Vector3(-.6, 0, -.3), Vector3(0, y29, 4.3), 1.1)
	scia(29, Vector3(0, y29, 1.0), Vector3(-11.6, y29, 0), 1.4)
	decal(29, "sangue", Vector3(-12.6, y29 + .02, 0), Vector3.UP, 2.2, -1, 60)
	decal(29, "sangue_schizzo", Vector3(-2.0, y29 + 1.4, 4.0 - .13), Vector3(0, 0, -1), 1.3, -1, 0)
	decal(29, "sangue_schizzo", Vector3(1.2, y29 + 1.1, M.SERVIZIO_Z + .13), Vector3(0, 0, 1), 1.1, -1, 0)
	var shard: Vector3 = torre.punto("valigetta")
	decal(29, "sangue", Vector3(shard.x + 1.2, y29 + .02, shard.z - 1.0), Vector3.UP, 1.4, -1, 110, .9)
	decal(29, "sangue_schizzo", Vector3(-8.2, y29 + 1.3, -M.CORRIDOIO - .085), Vector3(0, 0, -1), 1.5, -1, 0)
	# 31: poche gocce, qualcuno è passato ferito.
	scia(31, Vector3(-1.5, 0, .3), Vector3(-9.0, 0, -.2), 2.6)
	decal(31, "sangue_schizzo", Vector3(-3.2, 1.3, M.CORRIDOIO - .085), Vector3(0, 0, -1), .9, -1, 0, .8)
	# Gocce sparse lungo i tre corridoi.
	for n in torre.radici:
		for i in 6:
			decal(n, "sangue", Vector3(rng.randf_range(M.X0 + 2.0, M.FINE_CORRIDOIO - 2.0), M.y(n) + .02,
					rng.randf_range(-.7, .7)), Vector3.UP, rng.randf_range(.25, .6), -1, rng.randf() * 360, .85)


# --- Luci vive -----------------------------------------------------------------------------

func _luci_vive(n: int) -> void:
	for luce: Light3D in torre.piani[n].luci:
		# Lampade d'emergenza e neon: solo luce diretta (niente rosso che filtra nelle stanze).
		if luce.get_meta("tipo", "") != "":
			luce.light_bake_mode = Light3D.BAKE_DISABLED
		var tipo: String = luce.get_meta("tipo", "")
		if tipo == "emergenza":
			_vive.append([luce, luce.light_energy, "pulsa", rng.randf() * TAU])
		elif tipo == "neon":
			_vive.append([luce, luce.light_energy, "sfarfalla", rng.randf() * 7.0])
