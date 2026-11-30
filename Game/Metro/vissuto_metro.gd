extends RefCounted
## Halden Cross vissuta, sopra i gusci di Pietro (stazione_metro.gd) e il suo arredo (allestimento_metro.gd),
## con i sistemi del resto del gioco. Macabra e al buio: nel Dopo si va con la torcia.
##   - PRIMA: la banchina 1 a mezza potenza per il lockdown (la direttiva lo chiede, il guscio non aveva luci);
##   - DOPO, l'infestazione (Game/Nucleo/infezione/infezione.gd): il nido grande sulla banchina 1 (uova, tane
##     con i fili che rallentano, carne dalla volta), un nido di uova in fondo alla banchina 2, uno nella
##     nicchia di rifugio 3 della galleria, uno all'angolo del corridoio inferiore; organi, sacche, vene e
##     costole sui muri della galleria dove cacciano le Eco; il resto segnato;
##   - DOPO, i corpi (Game/Fase1/effetti/cadaveri.gd) e il sangue (decal della torre): chi è stato portato
##     al nido, i soldati di Temporal Operations del cordone, chi è scappato verso la porta stagna; scie,
##     mani sui muri, le scritte dei tentativi;
##   - bottiglie e mattoni da lanciare (Game/Nucleo/lanciabili.gd) dove girano le Eco e il Custode, e i
##     materiali del banco (alcol, stracci, nastro: Game/Nucleo/banco.gd);
##   - la pioggia della città sulla strada, all'aperto (Game/Atmosfera/pioggia.gd).
## Coordinate da Produzione/Metro/DIRETTIVE_SCENARIO.md. Da chiamare a arredo posato: tutto si appoggia
## alle superfici vere con dei raggi.

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const INFEZIONE := preload("res://Game/Nucleo/infezione/infezione.gd")
const PIOGGIA := preload("res://Game/Atmosfera/pioggia.gd")
const CADAVERI := preload("res://Game/Fase1/effetti/cadaveri.gd")
const TEX := "res://Game/Fase1/texture/%s.png"
## Banchina 1 (S7): banchina da x −18 a −10 a y −14, volta da x −18 a −5,5, imposta a y −10.
const NIDO := Vector3(-15.4, -14.0, -102.6)

var L: Node3D
var infezione: RefCounted
var rng := RandomNumberGenerator.new()
var _texture := {}
var _aree: Array[Vector3] = []


func _init(livello: Node3D) -> void:
	L = livello
	rng.seed = 4407


func costruisci() -> void:
	for pezzo: Callable in pezzi_halden():
		pezzo.call()


## A pezzi (il Metro sotto la Città li costruisce a fette: metro.gd). `senza_strada`: niente strada, quinte né
## pioggia (sopra c'è la trincea di Calder Square e, allo scambio, la saracinesca chiusa).
func pezzi_halden(senza_strada := false) -> Array[Callable]:
	var lista: Array[Callable] = [func() -> void:
		for area: Node in L.find_children("*", "Area3D", false, false):
			_aree.append((area as Node3D).global_position),
		_luci_banchina_1]
	lista.append_array(_pezzi_infestazione())
	lista.append_array([_corpi_e_sangue, _scritte, _lanciabili_e_materiali])
	if not senza_strada:
		lista.append_array([_strada, _quinte, _pioggia])
	return lista


# --- Prima ----------------------------------------------------------------------------------------

## Plafoniere a muro sulla parete di fondo (x −18), ogni 12 m: mezza potenza, luce fredda dei neon.
func _luci_banchina_1() -> void:
	var neon := StandardMaterial3D.new()
	neon.albedo_color = Color("#dfe7d8")
	neon.emission_enabled = true
	neon.emission = Color("#e6f0dc")
	neon.emission_energy_multiplier = 1.6
	var cassa: StandardMaterial3D = L._mat(Color("#2f3a33"), .6, .4)
	for i in 5:
		var z := -73.0 - i * 12.0
		L.blocco(Vector3(-17.9, -10.55, z), Vector3(.16, .12, 1.3), cassa, PRIMA, false)
		L.blocco(Vector3(-17.81, -10.6, z), Vector3(.03, .05, 1.18), neon, PRIMA, false)
		var luce := OmniLight3D.new()
		luce.position = Vector3(-17.2, -10.7, z)
		luce.light_color = Color("#dfe9da")
		luce.light_energy = .62
		luce.omni_range = 9.0
		luce.omni_attenuation = 1.15
		luce.layers = L._bit(PRIMA)
		luce.light_cull_mask = L.L_COMUNE | L._bit(PRIMA)
		# Due su cinque con le ombre: la banchina vuota ha le sagome delle panche, non luce che passa i muri.
		luce.shadow_enabled = i % 2 == 1
		L.add_child(luce)


# --- Infestazione -----------------------------------------------------------------------------------

## L'infestazione del Dopo in cinque pezzi, uno per zona (il Metro sotto la Città li costruisce a fette).
var _inf: RefCounted
var _pulito: Array = []
var _o: Vector3


func _infestazione() -> void:
	for pezzo in _pezzi_infestazione():
		pezzo.call()


func _pezzi_infestazione() -> Array[Callable]:
	return [_infestazione_nido, _infestazione_galleria, _infestazione_corridoio, _infestazione_banchina_2,
			_infestazione_atrio]


func _infestazione_nido() -> void:
	_o = L.to_global(Vector3.ZERO)
	_inf = INFEZIONE.new(L, L, DOPO, 7301)
	infezione = _inf
	# Sotto la Città, mentre si gioca: a fette (Game/Nucleo/infezione/infezione.gd, `fetta_ms`).
	if L.get("sotto_la_citta") and not L.costruzione_immediata and L.graduale:
		_inf.fetta_ms = 3.0
	# Dove non deve crescere niente: scorte, documenti e punti d'uso (le aree d'uso le evita già diffondi).
	_pulito = []
	for ep in [PRIMA, DOPO]:
		for nome: String in L.st.nomi("R_", ep):
			_pulito.append([L.to_global(L.st.punto(nome, ep)), .9])
	_pulito.append([L.to_global(Vector3(-2.2, -6.9, -41.3)), 3.0])
	# 1. Il nido della banchina 1 (S7 Dopo): uova tra le due ronde, carne che pende dalla volta.
	var nido: Vector3 = L.to_global(NIDO)
	_pulito.append([nido, 1.7])
	_inf.nido(nido, 1.0, 9, [], _inf.soffitto(nido + Vector3(0, .5, 0)))
	for extra: Vector3 in [Vector3(-16.6, -14.0, -97.6), Vector3(-12.6, -14.0, -106.4)]:
		_uova(_inf, extra, 4, .6)
		_pulito.append([L.to_global(extra), 1.0])
	_inf.tana(L.to_global(Vector3(-13.4, -14.0, -95.0)), Vector3.UP, 2.2)
	_inf.tana(L.to_global(Vector3(-14.8, -14.0, -111.2)), Vector3.UP, 1.8)
	_inf.tana(L.to_global(Vector3(-15.0, -14.0, -88.0)), Vector3.UP, 1.4)
	# Sulla parete di fondo e sulla volta sopra il nido.
	_inf.tana(L.to_global(Vector3(-17.9, -12.4, -104.0)), Vector3.RIGHT, 1.5, false)
	_inf.tana(L.to_global(Vector3(-17.9, -12.2, -92.0)), Vector3.RIGHT, 1.2, false)
	for zf in [-90.0, -96.0, -102.0, -108.0, -114.0]:
		var sopra: Vector3 = L.to_global(Vector3(rng.randf_range(-16.0, -12.0), -12.0, zf))
		var y_volta: float = _inf.soffitto(sopra)
		if y_volta != INF:
			_inf.filamenti(sopra, y_volta, 6, 1.9)
			_inf.organo(Vector3(sopra.x, y_volta, sopra.z), Vector3.DOWN, .5)
	_carne_sul_muro(_inf, Vector3(-17.95, -12.8, -100.0), Vector3.RIGHT, 9.0, 4)
	await _inf.diffondi(AABB(_o + Vector3(-18.0, -15.4, -124.0), Vector3(12.4, 7.6, 56.0)), .2, _pulito)


func _infestazione_galleria() -> void:
	# 2. La galleria di servizio (S9): le Eco cacciano al buio. Carne sui muri e sulla volta, niente zone lente.
	_nido_rifugio(_inf, Vector3(34.6, -14.0, -110.0), _pulito)
	_carne_sul_muro(_inf, Vector3(32.05, -12.6, -78.0), Vector3.RIGHT, 6.0, 3)
	_carne_sul_muro(_inf, Vector3(34.95, -12.8, -88.0), Vector3.LEFT, 5.0, 2)
	_carne_sul_muro(_inf, Vector3(32.05, -12.4, -103.0), Vector3.RIGHT, 7.0, 3)
	_carne_sul_muro(_inf, Vector3(34.95, -12.6, -118.0), Vector3.LEFT, 6.0, 3)
	_inf.tana(L.to_global(Vector3(34.6, -12.4, -86.0)), Vector3.LEFT, 1.3, false)
	_inf.tana(L.to_global(Vector3(31.9, -12.2, -116.0)), Vector3.RIGHT, 1.4, false)
	for zf in [-74.0, -84.0, -97.0, -106.0, -121.0]:
		var sopra: Vector3 = L.to_global(Vector3(33.5, -12.5, zf))
		var y_volta: float = _inf.soffitto(sopra)
		if y_volta != INF:
			_inf.filamenti(sopra, y_volta, 4, 1.3)
	await _inf.diffondi(AABB(_o + Vector3(31.4, -14.2, -125.0), Vector3(4.2, 4.6, 61.0)), .16, _pulito, false)


func _infestazione_corridoio() -> void:
	# 3. Corridoio inferiore (S5): un nido all'angolo ovest, la scia verso la porta stagna.
	_uova(_inf, Vector3(-24.6, -14.0, -61.2), 5, .7)
	_inf.organo(L.to_global(Vector3(-25.4, -12.6, -61.9)), Vector3.BACK, .45)
	await _inf.diffondi(AABB(_o + Vector3(-26.0, -16.0, -62.0), Vector3(56.0, 6.0, 6.2)), .07, _pulito, false)
	await _inf.diffondi(AABB(_o + Vector3(-38.0, -14.6, -62.0), Vector3(12.0, 5.0, 6.0)), .08, _pulito, false)


func _infestazione_banchina_2() -> void:
	# 4. Banchina 2 (S8): un grappolo di uova in fondo, verso la galleria nord; il resto appena toccato.
	_uova(_inf, Vector3(13.8, -14.0, -122.4), 5, .8)
	_inf.tana(L.to_global(Vector3(14.9, -12.4, -120.0)), Vector3.LEFT, 1.2, false)
	await _inf.diffondi(AABB(_o + Vector3(8.4, -14.0, -124.0), Vector3(6.6, 5.0, 22.0)), .06, _pulito, false)
	await _inf.diffondi(AABB(_o + Vector3(8.4, -14.0, -102.0), Vector3(6.6, 5.0, 34.0)), .025, _pulito, false)


func _infestazione_atrio() -> void:
	# 5. Atrio (S2) oltre la buca e fondo delle scale mobili: segni sui muri e sul soffitto.
	await _inf.diffondi(AABB(_o + Vector3(-15.0, -5.0, -34.4), Vector3(30.0, 4.4, 7.8)), .035, _pulito, false)
	await _inf.diffondi(AABB(_o + Vector3(-4.0, -14.2, -56.0), Vector3(8.0, 4.5, 5.0)), .06, _pulito, false)
	if _inf.fetta_ms > 0.0:
		await _inf.fondi_a_fette()
	print("INFEZIONE metro: %d pezzi, %d uova" % [_inf.pezzi, _inf.uova.size()])

## Un grappolo di `quante` uova attorno a `p` (coordinate del livello), sul pavimento, lontano dai punti d'uso.
func _uova(inf: RefCounted, p: Vector3, quante: int, raggio: float) -> void:
	var c: Vector3 = L.to_global(p)
	if _vicino_a_un_uso(c, 1.4):
		return
	inf.chiazza(c, Vector3.UP, raggio * 2.6)
	inf.pustole(c + Vector3(raggio * .6, 0, 0), Vector3.UP, 6)
	var posti: Array[Vector3] = []
	var prove := 0
	while posti.size() < quante and prove < 80:
		prove += 1
		var a := rng.randf() * TAU
		var q := c + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * raggio
		var libero := true
		for altro in posti:
			if altro.distance_to(q) < .42:
				libero = false
		if libero:
			posti.append(q)
			inf.uovo(q + Vector3(0, .3, 0), rng.randf_range(.42, .6))


## La nicchia di rifugio 3 (muro est della galleria) presa dal nido: uova sul fondo, carne alle pareti.
func _nido_rifugio(inf: RefCounted, p: Vector3, pulito: Array) -> void:
	var c: Vector3 = L.to_global(p)
	if _vicino_a_un_uso(c, 1.2):
		_uova(inf, p + Vector3(-1.4, 0, 0), 3, .5)
		return
	_uova(inf, p, 4, .45)
	inf.organo(c + Vector3(.3, 1.4, 0), Vector3.LEFT, .4)
	_pulito.append([c, 1.0])


## Carne stesa su un muro per `lungo` metri lungo z: organi con le vene, sacche e costole tra l'uno e l'altro.
func _carne_sul_muro(inf: RefCounted, p: Vector3, n: Vector3, lungo: float, organi: int) -> void:
	var c: Vector3 = L.to_global(p)
	var precedente := Vector3.INF
	for k in organi:
		var q := c + Vector3(0, rng.randf_range(-.5, .6), (float(k) / maxf(organi - 1, 1) - .5) * lungo)
		if _vicino_a_un_uso(q, 1.0):
			continue
		inf.organo(q, n, rng.randf_range(.32, .5))
		inf.resina(q + Vector3(0, -.6, rng.randf_range(-.5, .5)), n, rng.randf_range(.8, 1.3), rng.randf_range(1.2, 1.9))
		for s in rng.randi_range(1, 3):
			inf.sacca(q + Vector3(0, rng.randf_range(-.8, .8), rng.randf_range(-1.0, 1.0)), n, rng.randf_range(.12, .24))
		if precedente != Vector3.INF:
			inf.costole(precedente, q, n, rng.randi_range(2, 4))
		precedente = q


func _vicino_a_un_uso(p: Vector3, r: float) -> bool:
	for a in _aree:
		if a.distance_to(p) < r:
			return true
	return false


# --- Corpi e sangue ---------------------------------------------------------------------------------

func _tex(nome: String) -> Texture2D:
	if not _texture.has(nome):
		_texture[nome] = load(TEX % nome)
	return _texture[nome]


## Decalcomania del Dopo: `centro` sulla superficie (coordinate globali), `normale` uscente, `lato` x `alto`.
func decal(tipo: String, centro: Vector3, normale: Vector3, lato: float, alto := -1.0, giro := 0.0,
		forza := 1.0) -> Decal:
	var d := Decal.new()
	d.texture_albedo = _tex(tipo)
	if tipo in ["sangue", "sangue_schizzo", "sangue_scia", "impronta"]:
		d.texture_normal = _tex(tipo + "_n")
		d.texture_orm = _tex(tipo + "_orm")
	d.size = Vector3(lato, .3, alto if alto > 0.0 else lato)
	d.albedo_mix = forza
	d.modulate = Color(d.modulate, forza)
	d.normal_fade = .35
	d.upper_fade = .2
	d.lower_fade = .2
	d.distance_fade_enabled = true
	d.distance_fade_begin = 20.0
	d.distance_fade_length = 5.0
	d.cull_mask = L.L_COMUNE | L.L_EPOCA[DOPO]
	d.layers = L.L_EPOCA[DOPO]
	L.add_child(d)
	var y := normale.normalized()
	var su := Vector3.UP if absf(y.y) < .9 else Vector3.FORWARD
	var x := su.cross(y).normalized()
	var z := x.cross(y).normalized()
	d.global_transform = Transform3D(Basis(x, y, z).rotated(y, deg_to_rad(giro)), centro)
	return d


## Il pavimento del Dopo sotto `p` (coordinate del livello): [punto globale, normale], o [] se non c'è.
func _terra(p: Vector3) -> Array:
	var g: Vector3 = L.to_global(p)
	var r: Dictionary = L.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			g + Vector3(0, 1.2, 0), g + Vector3(0, -2.5, 0), L.L_COMUNE | L.L_EPOCA[DOPO]))
	return [r.position, r.normal] if r else []


func _macchia(tipo: String, p: Vector3, lato: float, forza := .9) -> void:
	var t := _terra(p)
	if not t.is_empty():
		decal(tipo, t[0] + Vector3(0, .02, 0), t[1], lato, -1.0, rng.randf() * 360.0, forza)


## Scia di sangue a terra da `da` ad `a` (coordinate del livello): chi è stato trascinato.
func _scia(da: Vector3, a: Vector3, passo := 1.2) -> void:
	var n := int(da.distance_to(a) / passo)
	var dir := (a - da).normalized()
	for i in n + 1:
		var p := da.lerp(a, float(i) / maxf(n, 1)) + Vector3(rng.randf_range(-.15, .15), 0, rng.randf_range(-.15, .15))
		var t := _terra(p)
		if t.is_empty():
			continue
		decal("sangue_scia", t[0] + Vector3(0, .02, 0), t[1], .7, 1.3, rad_to_deg(atan2(dir.x, dir.z)) + rng.randf_range(-12, 12), .85)


## Il muro più vicino da `p` (coordinate del livello, nella stanza) andando verso `verso`, entro 3 m:
## [punto globale, normale], o [] se non c'è.
func _muro(p: Vector3, verso: Vector3) -> Array:
	var g: Vector3 = L.to_global(p)
	var r: Dictionary = L.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			g, g + verso.normalized() * 3.0, L.L_COMUNE | L.L_EPOCA[DOPO]))
	return [r.position, r.normal] if r else []


## Mano insanguinata sul muro di normale `n` (coordinate del livello, punto sulla superficie).
func _mano(p: Vector3, n: Vector3) -> void:
	decal("impronta", L.to_global(p), n, .42, .42, rng.randf_range(-20, 20), .9)


func _corpi_e_sangue() -> void:
	var cadaveri := CADAVERI.new(null, null)
	cadaveri.rng.seed = 9113
	var decalca := func(tipo: String, centro: Vector3, normale: Vector3, lato: float, alto: float, giro: float, forza: float) -> void:
		decal(tipo, centro, normale, lato, alto, giro, forza)
	for c: Array in [
		# Il nido della banchina 1: chi ci è stato portato. Uno senza la gamba, l'altra mezza mangiata.
		["Male_Adult_12", Vector3(-14.0, -14.0, -100.4), Vector3(.2, 0, 1), "supino",
				{"senza": ["Bip01 R Calf"], "brandelli": 7}],
		["Female_Adult_09", Vector3(-16.6, -14.0, -105.6), Vector3(1, 0, -.3), "fianco", {"brandelli": 6}],
		# Un soldato T.O. del cordone, trascinato dal passaggio 1 verso il nido.
		["Military_Male_01", Vector3(-12.8, -14.0, -84.0), Vector3(0, 0, 1), "prono", {"trascinato": 3.5, "brandelli": 3}],
		# Al piede delle scale mobili, oltre il cordone: è caduto dal tratto mancante.
		["Military_Male_03", Vector3(1.6, -14.0, -58.2), Vector3(-1, 0, .2), "prono", {}],
		# Corridoio inferiore: scappava verso la porta stagna.
		["Male_Adult_07", Vector3(24.0, -15.6, -59.6), Vector3(1, 0, 0), "prono", {"trascinato": 2.5}],
		# La galleria: seduto contro il muro della nicchia 1, la gola aperta.
		["Military_Male_04", Vector3(34.4, -14.0, -80.0), Vector3(-1, 0, 0), "seduto",
				{"muro": true, "ferite": [["Bip01 Neck", .14, 1.0], ["Bip01 Spine2", .18, .8]]}],
		# Banchina 2, dietro il posto di blocco crollato.
		["Female_Adult_14", Vector3(13.2, -14.0, -82.0), Vector3(0, 0, -1), "supino", {"brandelli": 4}],
		# Nell'atrio, oltre i tornelli: la prima che hanno preso.
		["Male_Adult_03", Vector3(6.4, -5.0, -30.4), Vector3(-.4, 0, -1), "prono", {"trascinato": 2.0}],
	]:
		var t := _terra(c[1])
		if t.is_empty() or _vicino_a_un_uso(t[0], 1.0):
			continue
		var corpo: Node3D = cadaveri.corpo_in(L, (t[0] as Vector3).y, c[0], t[0], c[2], c[3], c[4], decalca)
		L._strato(corpo, DOPO)
	# Il nido: il pavimento coperto, la scia lunga dal passaggio 1.
	for i in 12:
		_macchia("sangue" if i % 3 == 0 else "sangue_schizzo",
				Vector3(rng.randf_range(-17.4, -11.0), -14.0, rng.randf_range(-112.0, -92.0)), rng.randf_range(1.0, 2.4))
	_scia(Vector3(-12.0, -14.0, -68.0), Vector3(-13.2, -14.0, -96.0))
	# La galleria: chi correva, chi è stato preso, mani sui muri.
	_scia(Vector3(33.4, -14.0, -66.0), Vector3(33.6, -14.0, -79.0))
	for z in [-71.0, -93.0, -104.0, -119.0]:
		_macchia("sangue_schizzo", Vector3(33.4 + rng.randf_range(-.8, .8), -14.0, z), rng.randf_range(.8, 1.5))
	_mano(Vector3(32.02, -12.7, -90.5), Vector3.RIGHT)
	_mano(Vector3(32.02, -12.95, -90.1), Vector3.RIGHT)
	_mano(Vector3(34.98, -12.6, -112.0), Vector3.LEFT)
	# La porta stagna: qualcuno ha cercato di chiuderla da dentro.
	_mano(Vector3(29.9, -14.3, -58.6), Vector3.LEFT)
	_mano(Vector3(29.9, -14.6, -59.2), Vector3.LEFT)
	_macchia("sangue", Vector3(28.6, -15.6, -59.0), 1.8)
	# Banchina 2 e fondo delle scale.
	_macchia("sangue", Vector3(12.4, -14.0, -96.0), 1.6, .8)
	_macchia("sangue_schizzo", Vector3(-1.0, -14.0, -57.0), 1.4)


## Le scritte dei tentativi: nel Dopo, sui muri dove servono.
func _scritte() -> void:
	# La galleria: le Eco ti sentono, non ti vedono.
	decal("scritta_sentono", L.to_global(Vector3(32.02, -12.2, -70.0)), Vector3.RIGHT, 2.2, 2.2, 0.0, .95)
	# Banchina 1, sopra le panche prima del nido.
	decal("scritta_aiuto", L.to_global(Vector3(-17.98, -12.3, -80.0)), Vector3.RIGHT, 2.0, 2.0, 0.0, .9)
	# Il corridoio inferiore, accanto alla porta stagna.
	decal("scritta_conta", L.to_global(Vector3(27.0, -13.6, -56.05)), Vector3.BACK, 1.7, 1.7, 0.0, .9)


# --- Lanciabili, materiali, pioggia ------------------------------------------------------------------

## Per le creature che vanno distratte (Eco in galleria, Custode in cabina, il nido) e il banco (B).
func _lanciabili_e_materiali() -> void:
	var lanciabili: Node = L.lanciabili
	if lanciabili:
		for voce in [["bottiglia", Vector3(33.4, -14.0, -75.5)], ["mattone", Vector3(33.6, -14.0, -82.0)],
				["bottiglia", Vector3(32.6, -14.0, -99.0)], ["mattone", Vector3(33.0, -14.0, -112.0)],
				["mattone", Vector3(26.0, -14.0, -129.6)], ["bottiglia", Vector3(-12.2, -14.0, -78.0)],
				["mattone", Vector3(-11.4, -14.0, -90.0)], ["bottiglia", Vector3(-4.0, -14.0, -58.6)],
				["mattone", Vector3(18.0, -15.6, -58.8)], ["bottiglia", Vector3(-30.0, -14.0, -60.0)]]:
			lanciabili.semina(voce[0], L.to_global(voce[1]), 1.4, null, DOPO)
		lanciabili.posa_tutti()
	for voce in [["met_alcol_1", "alcol", Vector3(36.6, -14.0, -99.6), DOPO],
			["met_straccio_1", "straccio", Vector3(33.4, -14.0, -96.4), DOPO],
			["met_nastro_1", "nastro", Vector3(-32.0, -14.0, -58.4), PRIMA],
			["met_alcol_2", "alcol", Vector3(17.2, -5.0, -30.0), PRIMA],
			["met_straccio_2", "straccio", Vector3(-16.8, -14.0, -84.0), DOPO],
			["met_nastro_2", "nastro", Vector3(12.6, -14.0, -96.0), DOPO],
			["met_straccio_3", "straccio", Vector3(-10.0, -5.0, -14.0), DOPO]]:
		L.semina_materiale(voce[0], voce[1], L.to_global(voce[2]), 1.2, voce[3])


# --- La strada -------------------------------------------------------------------------------------

## La piazza davanti alla stazione nel Dopo (S0: spiazzo x −14..14, z −6,2..14, carreggiata a sud da z 8):
## l'asfalto spaccato con l'erba, felci e muschio, foglie contro la facciata e la balaustra, l'edera che scende
## dalla facciata, due alberi cresciuti ai bordi; la volante di Temporal Operations e un'ambulanza lasciate
## sulla carreggiata, un cassonetto, le transenne del cordone rotte; l'infestazione che esce dalla bocca della
## stazione; un soldato del cordone a terra e la sua scia verso le scale. Tutto a terra con un raggio.
func _strada() -> void:
	# I mezzi (solidi), lontani dalla linea tra la partenza (0, 9) e la bocca della scala.
	for m in [["Vehicle_Patrol_Overgrown", Vector3(7.6, 0, 11.2), 96.0], ["Vehicle_Ambulance_Overgrown", Vector3(-11.6, 0, 12.0), 84.0],
			["Street_DumpsterOpen_Overgrown", Vector3(12.4, 0, -4.4), 180.0], ["Street_BarrierBroken_Overgrown", Vector3(4.2, 0, 2.6), 30.0],
			["Street_BarrierBroken_Overgrown", Vector3(-4.0, 0, 3.4), -20.0]]:
		_a_terra(m[0], m[1], m[2], 1.0, true)
	# Gli alberi cresciuti nelle fioriere ai bordi, e il verde nelle crepe.
	for t in [[Vector3(-12.6, 0, 3.2), 0.0], [Vector3(12.8, 0, 5.6), 140.0]]:
		_a_terra("Vegetation_StreetFork_Mature", t[0], t[1], 1.0, false)
	var verde := [["Vegetation_NeedleGrass_Mature", 16], ["Vegetation_SwordFern_Mature", 6], ["Vegetation_MossCushion_Mature", 8],
			["Vegetation_DriftLeaves_Mature", 10]]
	for v in verde:
		for k in int(v[1]):
			var x := rng.randf_range(-13.5, 13.5)
			var z := rng.randf_range(-5.6, 13.6)
			# Non sulla bocca della scala né sulla strada tra la partenza e la scala.
			if absf(x) < 3.6 and z < 9.8:
				continue
			_a_terra(v[0], Vector3(x, 0, z), rng.randf() * 360.0, rng.randf_range(.8, 1.3), false)
	# L'edera che scende dalla facciata (filo z −6,2), ai lati del portale.
	for x in [-11.0, -7.0, 6.5, 10.5]:
		var w := _muro(Vector3(x, 4.5, -4.0), Vector3.FORWARD)
		if not w.is_empty():
			var p: Vector3 = L.to_local(w[0]) + Vector3(0, 0, .05)
			L.metti("Vegetation_IvyPanel4m_Mature", Vector3(p.x, 2.2, p.z), 0.0, Vector3.ONE, DOPO, false)
	# L'infestazione esce dalla stazione: la bocca della scala, la balaustra, la facciata attorno al portale.
	var o: Vector3 = L.to_global(Vector3.ZERO)
	var inf := INFEZIONE.new(L, L, DOPO, 913)
	inf.diffondi(AABB(o + Vector3(-5.0, -.3, -6.2), Vector3(10.0, 4.5, 8.4)), .09, [[L.to_global(Vector3(0, 0, 9)), 2.5]], false)
	# Il soldato del cordone, a terra davanti alle transenne; la scia verso le scale.
	var cadaveri := CADAVERI.new(null, null)
	cadaveri.rng.seed = 4417
	var decalca := func(tipo: String, centro: Vector3, normale: Vector3, lato: float, alto: float, giro: float, forza: float) -> void:
		decal(tipo, centro, normale, lato, alto, giro, forza)
	var t := _terra(Vector3(5.6, 0, 4.6))
	if not t.is_empty():
		var corpo: Node3D = cadaveri.corpo_in(L, (t[0] as Vector3).y, "Military_Male_03", t[0], Vector3(-.6, 0, -1), "prono",
				{"trascinato": 2.0, "brandelli": 3}, decalca)
		L._strato(corpo, DOPO)
	_scia(Vector3(4.6, 0, 3.4), Vector3(1.6, 0, .6))


## La città attorno alla piazza (prima era un piano vuoto fino all'orizzonte): torri del kit Overgrown oltre i
## bordi dello spiazzo, a est e a ovest, a sud oltre la carreggiata e dietro la facciata della stazione. In
## tutte e due le epoche (nel Prima ripulite). Da lontano: solo la versione media (LOD1), senza ombre.
## Le torri hanno l'origine vicino a uno spigolo: la base occupa x −1..17, z −13..1 rispetto all'origine.
const QUINTE := [["ConcreteHabitat", Vector3(24, 0, -2)], ["TerracottaStack", Vector3(26, 0, 16)],
		["LimestoneExchange", Vector3(-42, 0, -2)], ["ConcreteSwitchback", Vector3(-42, 0, 16)],
		["TerracottaFoundry", Vector3(-21, 0, 40)], ["LimestoneCrown", Vector3(1, 0, 38)], ["ConcreteHabitat", Vector3(19, 0, 40)],
		["LimestoneCrown", Vector3(-20, 0, -16)], ["TerracottaStack", Vector3(6, 0, -18)], ["LimestoneExchange", Vector3(26, 0, -24)]]


func _quinte() -> void:
	# Il terreno attorno: oltre lo spiazzo c'era solo il cielo (la sua metà bassa sembrava un pavimento, e
	# tutto quello che stava là fuori pareva sospeso). Asfalto sotto la quota della carreggiata (−0,15).
	var asfalto: Material = L.MATERIALI_PRIMA.triplanare("Asphalt", Color("#3a3c40"), 3.0, .86, false)
	L.blocco(Vector3(0, -.3, 12.0), Vector3(150.0, .2, 140.0), asfalto, COMUNE, false)
	for q in QUINTE:
		var scena: PackedScene = load(L.ASSET + "Prefab_%s_Assembled.gltf" % q[0])
		for ep in [PRIMA, DOPO]:
			var torre: Node3D = scena.instantiate()
			L.add_child(torre)
			torre.position = q[1]
			for m: Node in torre.find_children("*", "MeshInstance3D", true, false):
				var mi := m as MeshInstance3D
				# Il LOD1, come per le torri della città (kit_citta.gd): il LOD2 delle torri è rotto (senza base).
				if not "LOD1" in mi.name:
					mi.queue_free()
					continue
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for i in mi.mesh.get_surface_count():
					var mat := mi.mesh.surface_get_material(i)
					if mat == null:
						continue
					if L.foglie.has(mat.resource_name):
						mi.set_surface_override_material(i, L.foglie[mat.resource_name])
					elif ep == PRIMA:
						var pulito: Material = L._pulito(mat)
						if pulito:
							mi.set_surface_override_material(i, pulito)
			L._strato(torre, ep)


## Un modello del kit Overgrown poggiato a terra (o sul marciapiede) nel Dopo.
func _a_terra(nome: String, p: Vector3, yaw: float, scala: float, solido: bool) -> void:
	var t := _terra(p + Vector3(0, .5, 0))
	if t.is_empty():
		return
	L.metti(nome, L.to_local(t[0]), yaw, Vector3.ONE * scala, DOPO, solido)


## La pioggia della città continua sulla piazza (all'aperto): sottoterra si ferma.
func _pioggia() -> void:
	var p: Node3D = PIOGGIA.new()
	p.name = "Pioggia"
	L.add_child(p)
	p.costruisci(L)
	L.pioggia = p
	# Al coperto: oltre il portale della facciata (z −6,2) tutto, dalla seconda rampa in giù.
	var ripari: Array[AABB] = [AABB(Vector3(-40, -30, -320), Vector3(80, 30.6, 313.8))]
	p.ripari = ripari
	var mat := (p.gocce.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("ripari", 1)
	mat.set_shader_parameter("ripari_min", PackedVector3Array([ripari[0].position]))
	mat.set_shader_parameter("ripari_max", PackedVector3Array([ripari[0].end]))
