extends "res://Game/Metro/vissuto_metro.gd"
## Il Lab A-07 nel Dopo, vissuto e infestato come le altre fasi (strumenti di vissuto_metro.gd: decalcomanie della
## torre, infezione di Game/Nucleo/infezione/infezione.gd, corpi di Game/Fase1/effetti/cadaveri.gd):
##   - luci: lampade rosse d'emergenza che pulsano, un neon che sfarfalla, la lanterna del bivacco del tentativo 05;
##     il fascio verde dello squarcio sopra il Pendolo nella nebbia, con le spore; nebbia bassa e polvere;
##   - sala impianti: la creatura che si nutre su un soldato di Temporal Operations, la carne sul muro est;
##   - sala controllo: il nido con le uova nell'angolo sud-ovest (lì dormono una creatura e due Nidiata);
##   - corridoio e decontaminazione: la scia di chi è stato trascinato, le mani sui muri, i fili dal soffitto;
##   - camera del Pendolo: la cella C-1 diventata un nido (Marta e Isabelle), carne e pustole sui muri, le radici
##     infette sotto lo squarcio, il tecnico seduto contro il muro, i corpi accanto al bivacco, le scritte;
##   - bottiglie e mattoni per la parte senza armi.
## Le postazioni del Pendolo, le cose da usare e i passaggi restano liberi (`pulito`, `_vicino_a_un_uso`).
## Da chiamare a costruzione finita, dopo un paio di passi di fisica (tutto si appoggia con dei raggi).

const BUNKER := preload("res://Game/Laboratorio/bunker_lab.gd")
const F := 5.0
## Le lampade che pulsano o sfarfallano: [luce, energia piena, ritmo, fase, tipo] (tipo 0 pulsa, 1 sfarfalla).
var vive: Array = []


func costruisci() -> void:
	for pezzo: Callable in pezzi():
		pezzo.call()


## Pezzo per pezzo, nello stesso ordine (il livello li alterna ai frame quando si costruisce nel viaggio in treno).
func pezzi() -> Array[Callable]:
	return [
		func() -> void:
			rng.seed = 7307
			for area: Node in L.find_children("*", "Area3D", false, false):
				_aree.append((area as Node3D).global_position)
			_luci()
			_nebbie(),
		_infestazione,
		_corpi_e_sangue,
		func() -> void:
			_segni()
			_scritte()
			_lanciabili(),
	]


# --- Luci e aria ------------------------------------------------------------------------------------

func _lampada_rossa(p: Vector3, energia := .85, raggio := 4.6) -> void:
	var rossa := OmniLight3D.new()
	rossa.position = p
	rossa.light_color = Color("#ff3a24")
	rossa.light_energy = energia
	rossa.omni_range = raggio
	rossa.omni_attenuation = 1.6
	rossa.light_volumetric_fog_energy = 1.6
	L.add_child(rossa)
	var spia := MeshInstance3D.new()
	var scatola := BoxMesh.new()
	scatola.size = Vector3(.24, .11, .07)
	spia.mesh = scatola
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#5a0d08")
	m.emission_enabled = true
	m.emission = Color("#ff2a18")
	m.emission_energy_multiplier = 2.6
	spia.material_override = m
	spia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spia.position = p + Vector3(0, .14, 0)
	L.add_child(spia)
	L._strato(rossa, DOPO)
	L._strato(spia, DOPO)
	vive.append([rossa, energia, .55, rng.randf() * TAU, 0])


func _luci() -> void:
	# Lampade d'emergenza a batteria: pulsano lente, insieme, come un allarme che nessuno ha spento.
	for p: Vector3 in [Vector3(0, 7.6, -113.25), Vector3(-1.32, 7.4, -124.6), Vector3(5.75, 7.4, -115.2),
			Vector3(-5.75, 7.4, -122.4), Vector3(0, 7.7, -138.75), Vector3(-8.9, 9.8, -139.55),
			Vector3(9.0, 8.6, -156.0)]:
		_lampada_rossa(p)
	# Un neon del corridoio è ancora vivo: freddo, sfarfalla e ogni tanto si spegne.
	var neon := OmniLight3D.new()
	neon.position = Vector3(0, 7.9, -118.6)
	neon.light_color = Color("#cfe3d8")
	neon.light_energy = .75
	neon.omni_range = 5.5
	neon.light_volumetric_fog_energy = .8
	L.add_child(neon)
	L._strato(neon, DOPO)
	vive.append([neon, .75, 1.3, rng.randf() * TAU, 1])
	# La lanterna del bivacco del tentativo 05: luce calda, bassa, l'unico segno di qualcuno.
	var lanterna := OmniLight3D.new()
	lanterna.position = Vector3(-7.0, F + .55, -163.4)
	lanterna.light_color = Color("#ffb46a")
	lanterna.light_energy = .9
	lanterna.omni_range = 4.2
	lanterna.omni_attenuation = 1.4
	lanterna.light_volumetric_fog_energy = 1.2
	L.add_child(lanterna)
	L._strato(lanterna, DOPO)
	vive.append([lanterna, .9, 2.1, rng.randf() * TAU, 2])
	# Il livello tiene questo oggetto (laboratorio.gd, `vissuto`): finché c'è, le luci si animano.
	var albero := L.get_tree()
	albero.process_frame.connect(_anima_luci)
	L.tree_exiting.connect(func() -> void:
		if albero.process_frame.is_connected(_anima_luci):
			albero.process_frame.disconnect(_anima_luci))


## Pulsano (0), sfarfallano (1) o tremano come una fiamma (2). Solo nel Dopo (nel Prima non si vedono).
var _t := 0.0
func _anima_luci() -> void:
	if not is_instance_valid(L) or not L.is_inside_tree():
		return
	if L.epoca != DOPO:
		return
	_t += L.get_process_delta_time()
	for v: Array in vive:
		var luce: Light3D = v[0]
		if not is_instance_valid(luce):
			continue
		var fase: float = _t * v[2] + v[3]
		match int(v[4]):
			0:
				luce.light_energy = v[1] * (.35 + .65 * pow(.5 + .5 * sin(fase), 2.0))
			1:
				var buco := 0.0 if fmod(fase, 9.1) < 8.2 else 1.0
				var tremolio := .25 * sin(_t * 53.0 + v[3]) if sin(fase * 2.3) > .7 else 0.0
				luce.light_energy = maxf(0.0, v[1] * (1.0 - buco * .95 - tremolio))
			2:
				luce.light_energy = v[1] * (.85 + .1 * sin(_t * 9.0 + v[3]) + .05 * sin(_t * 23.0))


func _nebbia(centro: Vector3, misure: Vector3, densita: float, colore: Color, caduta := 0.0) -> void:
	var v := FogVolume.new()
	v.size = misure
	v.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	var m := FogMaterial.new()
	m.density = densita
	m.albedo = colore
	m.height_falloff = caduta
	m.edge_fade = .6
	v.material = m
	L.add_child(v)
	v.global_position = L.to_global(centro)
	L._strato(v, DOPO)


func _polvere(centro: Vector3, misure: Vector3, quanti: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.55, .56, .5, .3)
	mat.roughness = 1.0
	var quad := QuadMesh.new()
	quad.size = Vector2(.008, .008)
	quad.material = mat
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = misure * .5
	proc.gravity = Vector3(0, -.015, 0)
	proc.initial_velocity_max = .04
	proc.spread = 180.0
	proc.turbulence_enabled = true
	proc.turbulence_noise_strength = .6
	proc.turbulence_noise_scale = 3.0
	proc.turbulence_influence_min = .02
	proc.turbulence_influence_max = .06
	var p := GPUParticles3D.new()
	p.process_material = proc
	p.draw_pass_1 = quad
	p.amount = quanti
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.visibility_aabb = AABB(-misure * .6, misure * 1.2)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	L.add_child(p)
	p.global_position = L.to_global(centro)
	L._strato(p, DOPO)


func _nebbie() -> void:
	# Nebbia bassa che ristagna sul pavimento umido: camera stagna, corridoio, decontaminazione, camera.
	_nebbia(Vector3(0, F + .45, -119.0), Vector3(12.0, 1.0, 22.0), .05, Color("#7f8f86"), 1.5)
	_nebbia(Vector3(0, F + .5, -132.0), Vector3(3.4, 1.1, 13.5), .07, Color("#7b8b81"), 1.5)
	_nebbia(Vector3(0, F + .6, -152.5), Vector3(18.6, 1.3, 26.4), .06, Color("#73857b"), 1.2)
	# Il fascio dello squarcio sopra il Pendolo: una colonna di pulviscolo che la luce verde accende.
	_nebbia(Vector3(1.5, F + 3.6, -152.5), Vector3(3.2, 7.2, 3.2), .045, Color("#b9d1b0"))
	_polvere(Vector3(1.5, F + 3.4, -152.5), Vector3(3.0, 6.6, 3.0), 260)
	_polvere(Vector3(0, F + 1.6, -119.0), Vector3(11.0, 2.6, 10.0), 160)
	_polvere(Vector3(0, F + 1.6, -132.0), Vector3(3.0, 2.6, 13.0), 90)


# --- Infestazione -----------------------------------------------------------------------------------

func _infestazione() -> void:
	var inf := INFEZIONE.new(L, L, DOPO, 7307)
	infezione = inf
	var g := func(p: Vector3) -> Vector3: return L.to_global(p)
	# Le postazioni del Pendolo e i passaggi restano puliti.
	var pulito: Array = [
		[g.call(BUNKER.PENDOLO_POS), 4.6], [g.call(BUNKER.MOBILETTO), 1.6], [g.call(Vector3(-6.2, F, -147.0)), 2.2],
		[g.call(Vector3(0, F, -141.0)), 1.8], [g.call(Vector3(0, F, -125.0)), 1.6], [g.call(Vector3(0, F, -113.6)), 1.4],
		[g.call(Vector3(0, F, -108.0)), 1.6], [g.call(Vector3(-7.4, F, -164.0)), 2.0], [g.call(Vector3(3.6, F, -117.4)), 1.2],
		[g.call(Vector3(1.55, F, -119.0)), 1.1], [g.call(Vector3(-1.55, F, -119.0)), 1.1],
	]
	# 1. Sala controllo: il nido nell'angolo sud-ovest, carne sul muro ovest.
	_uova(inf, Vector3(-5.2, F, -124.0), 4, .5)
	inf.tana(g.call(Vector3(-4.6, F, -123.4)), Vector3.UP, 1.2)
	var muro_c := _muro(Vector3(-4.8, F + 1.3, -121.5), Vector3.LEFT)
	if not muro_c.is_empty():
		_carne_sul_muro(inf, L.to_local(muro_c[0]), muro_c[1], 4.0, 2)
	pulito.append([g.call(Vector3(-5.0, F, -123.8)), 1.3])
	inf.diffondi(AABB(g.call(Vector3(-6.0, F - .2, -124.9)), Vector3(4.3, 3.6, 11.2)), .1, pulito)
	# 2. Sala impianti: dove la creatura si nutre, carne sul muro est.
	var muro_i := _muro(Vector3(4.6, F + 1.3, -121.5), Vector3.RIGHT)
	if not muro_i.is_empty():
		_carne_sul_muro(inf, L.to_local(muro_i[0]), muro_i[1], 3.5, 2)
	inf.chiazza(g.call(Vector3(4.6, F, -121.9)), Vector3.UP, 1.6)
	inf.diffondi(AABB(g.call(Vector3(1.7, F - .2, -124.9)), Vector3(4.3, 3.6, 11.2)), .07, pulito, false)
	# 3. Corridoio e camera stagna: segnati appena; la decontaminazione con i fili dal soffitto.
	inf.diffondi(AABB(g.call(Vector3(-1.5, F - .2, -125.0)), Vector3(3.0, 3.6, 17.0)), .06, pulito, false)
	for z in [-128.5, -131.5, -134.5]:
		var sopra: Vector3 = g.call(Vector3(rng.randf_range(-.8, .8), F + 2.2, z))
		var y_volta: float = inf.soffitto(sopra)
		if y_volta != INF:
			inf.filamenti(sopra, y_volta, 4, 1.1)
	inf.diffondi(AABB(g.call(Vector3(-1.6, F - .2, -139.0)), Vector3(3.2, 3.6, 13.8)), .08, pulito, false)
	# 4. La cella C-1: Marta e Isabelle ci vivono da anni. Il pavimento coperto, la resina ai muri, i fili.
	var cella := Vector3((BUNKER.CELLA_X.x + BUNKER.CELLA_X.y) * .5 + .4, F, (BUNKER.CELLA_Z.x + BUNKER.CELLA_Z.y) * .5)
	inf.chiazza(g.call(cella), Vector3.UP, 2.6)
	inf.pustole(g.call(cella + Vector3(.6, 0, 1.2)), Vector3.UP, 8)
	var muro_cella := _muro(cella + Vector3(0, 1.6, 0), Vector3.RIGHT)
	if not muro_cella.is_empty():
		inf.resina(muro_cella[0], muro_cella[1], 2.4, 2.6)
		inf.organo(muro_cella[0] + Vector3(0, .5, .8), muro_cella[1], .42)
		inf.pustole(muro_cella[0] + Vector3(0, -.4, -.9), muro_cella[1], 7)
	var sopra_cella: Vector3 = g.call(cella + Vector3(0, 2.5, 0))
	var y_cella: float = inf.soffitto(sopra_cella)
	if y_cella != INF:
		inf.filamenti(sopra_cella, y_cella, 6, 1.8)
	# 5. La camera: carne e pustole sui muri lunghi (lontano dalle postazioni), le radici infette sotto lo
	# squarcio, i fili che pendono dalla volta a 7 m.
	for m: Array in [[Vector3(-7.6, F + 2.0, -160.5), Vector3.LEFT, 4.0, 2], [Vector3(7.6, F + 2.2, -159.5), Vector3.RIGHT, 5.0, 3]]:
		var w := _muro(m[0], m[1])
		if not w.is_empty():
			_carne_sul_muro(inf, L.to_local(w[0]), w[1], m[2], m[3])
			inf.pustole(w[0] + Vector3(0, -.7, .4), w[1], 6)
	# Il muro di fondo (sud): un organo con la sua colata, lontano dal bivacco.
	var fondo := _muro(Vector3(3.5, F + 2.4, -163.0), Vector3.BACK)
	if not fondo.is_empty() and not _vicino_a_un_uso(fondo[0], 1.0):
		inf.organo(fondo[0], fondo[1], .5)
		inf.resina(fondo[0] + Vector3(.4, -.7, 0), fondo[1], 1.2, 1.8)
		inf.pustole(fondo[0] + Vector3(-.6, -.5, 0), fondo[1], 6)
	for k in 7:
		var sopra: Vector3 = g.call(Vector3(rng.randf_range(-7.5, 7.5), F + 4.5, rng.randf_range(-163.0, -141.5)))
		if sopra.distance_to(g.call(BUNKER.PENDOLO_POS + Vector3(0, 4.5, 0))) < 3.5:
			continue
		var y_volta: float = inf.soffitto(sopra)
		if y_volta != INF:
			inf.filamenti(sopra, y_volta, 5, rng.randf_range(1.6, 2.8))
	# Le piante entrate dallo squarcio e dalla porta sfondata: malate, con la carne che ci sale sopra.
	inf.contagia(L, g.call(BUNKER.PENDOLO_POS + Vector3(1.5, 3.0, 1.5)), 6.5)
	inf.contagia(L, g.call(Vector3(0, F + 1.0, BUNKER.CAMERA_Z.x)), 2.5)
	inf.spore(AABB(g.call(Vector3(0, F + .3, -156.5)), Vector3(3.0, 6.5, 8.0)), 120)
	inf.diffondi(AABB(g.call(Vector3(-9.3, F - .2, -165.8)), Vector3(18.6, 7.3, 26.4)), .085, pulito, false)
	print("INFEZIONE laboratorio: %d pezzi, %d uova" % [inf.pezzi, inf.uova.size()])


# --- Corpi, sangue, segni ---------------------------------------------------------------------------

func _corpi_e_sangue() -> void:
	var cadaveri := CADAVERI.new(null, null)
	cadaveri.rng.seed = 7411
	var decalca := func(tipo: String, centro: Vector3, normale: Vector3, lato: float, alto: float, giro: float, forza: float) -> void:
		decal(tipo, centro, normale, lato, alto, giro, forza)
	var posati := 0
	var saltati := 0
	for c: Array in [
		# Sala impianti: il soldato di Temporal Operations su cui la creatura si nutre.
		["Military_Male_01", Vector3(4.3, F, -121.7), Vector3(-1, 0, .2), "supino",
				{"senza": ["Bip01 R Forearm"], "brandelli": 8}],
		# Sala controllo: il tecnico trascinato verso il nido.
		["Male_Adult_03", Vector3(-3.6, F, -119.6), Vector3(0, 0, -1), "prono", {"trascinato": 2.6, "brandelli": 3}],
		# Decontaminazione: seduto contro gli armadietti delle tute, la gola aperta.
		["Male_Adult_12", Vector3(-1.2, F, -131.0), Vector3(1, 0, 0), "seduto",
				{"ferite": [["Bip01 Neck", .14, 1.0], ["Bip01 Spine2", .16, .7]], "brandelli": 2}],
		# Camera: il tecnico T.O. seduto (al posto della barella), col suo registro accanto: va posato anche se
		# il registro da leggere è lì (`true` in fondo: niente controllo delle cose da usare).
		["Military_Male_04", L.TECNICO, Vector3(1, 0, 0), "seduto", {"brandelli": 3}, true],
		# Accanto al bivacco del tentativo 05: chi faceva la guardia.
		["Military_Male_03", Vector3(-5.6, F, -162.2), Vector3(.3, 0, 1), "prono", {"trascinato": 1.8, "brandelli": 4}],
		["Female_Adult_06", Vector3(-8.2, F, -160.6), Vector3(1, 0, -.2), "fianco", {"brandelli": 2}],
	]:
		var t := _terra(c[1])
		var libero: bool = c.size() > 5 and c[5]
		if t.is_empty() or (not libero and _vicino_a_un_uso(t[0], .9)):
			saltati += 1
			continue
		var corpo: Node3D = cadaveri.corpo_in(L, (t[0] as Vector3).y, c[0], t[0], c[2], c[3], c[4], decalca)
		if corpo:
			L._strato(corpo, DOPO)
			posati += 1
	print("CORPI laboratorio: %d posati, %d saltati" % [posati, saltati])
	# Dalla camera stagna alla sala impianti: la scia di chi è stato trascinato a mangiare.
	_scia(Vector3(-.3, F, -113.0), Vector3(1.2, F, -119.0))
	_scia(Vector3(2.0, F, -119.2), Vector3(4.0, F, -121.4), .9)
	for i in 6:
		_macchia("sangue" if i % 2 == 0 else "sangue_schizzo",
				Vector3(rng.randf_range(3.0, 5.4), F, rng.randf_range(-123.6, -120.0)), rng.randf_range(.9, 1.8))
	_macchia("sangue", Vector3(-5.0, F, -122.6), 1.6)
	_macchia("sangue_schizzo", Vector3(-.6, F, -136.2), 1.2)
	_macchia("sangue_schizzo", Vector3(6.0, F, -146.0), 1.4)
	# Mani sui muri: chi cercava la porta al buio, e chi ha provato a tenere chiusa la cella.
	for m: Array in [[Vector3(0, F + 1.3, -121.0), Vector3.LEFT], [Vector3(0, F + 1.1, -121.6), Vector3.LEFT],
			[Vector3(0, F + 1.25, -127.0), Vector3.RIGHT], [Vector3(0, F + 1.35, -133.0), Vector3.LEFT],
			[Vector3(5.6, F + 1.3, -145.2), Vector3.RIGHT]]:
		var w := _muro(m[0], m[1])
		if not w.is_empty():
			decal("impronta", w[0], w[1], .42, .42, rng.randf_range(-20, 20), .9)


## Umido, colature, muffa, fuliggine e crepe dove lo shader non basta: angoli, sopra le porte, dietro i macchinari.
func _segni() -> void:
	var muri: Array = [
		[Vector3(0, F + 2.6, -110.8), Vector3.LEFT, "colatura", 1.4, 2.4], [Vector3(0, F + 2.6, -110.8), Vector3.RIGHT, "umido", 2.2, 1.8],
		[Vector3(-3.8, F + 2.2, -116.0), Vector3.FORWARD, "muffa", 1.8, 1.4], [Vector3(3.8, F + 2.4, -116.0), Vector3.FORWARD, "colatura", 1.2, 2.2],
		[Vector3(0, F + 2.5, -123.0), Vector3.BACK, "fuliggine", 2.4, 1.2], [Vector3(0, F + 1.0, -129.0), Vector3.RIGHT, "muffa", 1.6, 1.2],
		[Vector3(0, F + 2.0, -136.0), Vector3.LEFT, "umido", 2.0, 2.4], [Vector3(-6.0, F + 3.5, -150.0), Vector3.LEFT, "crepa", 2.6, 2.6],
		[Vector3(6.0, F + 4.0, -160.0), Vector3.RIGHT, "colatura", 1.6, 3.4], [Vector3(-2.0, F + 3.2, -164.0), Vector3.BACK, "umido", 3.4, 2.8],
		[Vector3(-6.0, F + 5.0, -143.0), Vector3.LEFT, "colatura", 1.4, 3.6], [Vector3(2.0, F + 4.5, -164.0), Vector3.BACK, "crepa", 2.4, 2.4],
	]
	for m: Array in muri:
		var w := _muro(m[0], m[1])
		if not w.is_empty() and not _vicino_a_un_uso(w[0], .8):
			decal(m[2], w[0], w[1], m[3], m[4], rng.randf_range(-8, 8), .85)
	# Pavimenti: sporco e acqua dove si è camminato per anni.
	for p: Vector3 in [Vector3(0, F, -111.0), Vector3(0, F, -117.0), Vector3(-3.0, F, -149.0), Vector3(4.0, F, -158.0)]:
		var t := _terra(p)
		if not t.is_empty():
			decal("sporco", t[0] + Vector3(0, .02, 0), t[1], 2.6, 2.6, rng.randf() * 360.0, .8)


func _scritte() -> void:
	var w := _muro(Vector3(0, F + 1.8, -119.5), Vector3.LEFT)
	if not w.is_empty():
		decal("scritta_sentono", w[0], w[1], 2.0, 2.0, 0.0, .95)
	# Il conto dei tentativi, inciso accanto al bivacco del 05.
	var w2 := _muro(Vector3(-7.0, F + 1.6, -163.0), Vector3.LEFT)
	if not w2.is_empty():
		decal("scritta_conta", w2[0], w2[1], 1.6, 1.6, 0.0, .9)
	var w3 := _muro(Vector3(-4.0, F + 1.6, -118.0), Vector3.LEFT)
	if not w3.is_empty():
		decal("scritta_aiuto", w3[0], w3[1], 1.8, 1.8, 0.0, .9)


## Bottiglie e mattoni per spostare le creature, soprattutto dopo la foto (da lì niente più armi).
func _lanciabili() -> void:
	var lanciabili: Node = L.lanciabili
	if lanciabili == null:
		return
	for voce in [["bottiglia", Vector3(-4.0, F, -115.5)], ["mattone", Vector3(1.0, F, -127.5)],
			["bottiglia", Vector3(2.6, F, -114.6)], ["mattone", Vector3(-5.8, F, -151.0)],
			["bottiglia", Vector3(4.6, F, -143.0)]]:
		lanciabili.semina(voce[0], L.to_global(voce[1]), 1.0, null, DOPO)
	lanciabili.posa_tutti()
