extends RefCounted
## Architettura del deposito. Le coordinate sono locali, con l'ingresso a sud (+Z).

const SCRITTE := preload("res://Game/Nucleo/scritte.gd")
const TERRAZZA := "res://Game/Modelli/Puzzle_S7/Puzzle/SM_OC_Puzzle_Sector7Terrace_"
const SUPERFICI := "res://Game/Atmosfera/texture_prima/"
const PRIMA := 0
const DOPO := 1
const COMUNE := -1

const MODELLI := "res://Game/Deposito/modelli/%s_%s.glb"
## Modelli con atlante PBR proprio (Produzione/Deposito/Asset_Bonded_Store): non ricevono
## le finiture triplanari pensate per gli export geometrici di modelli.py.
const CON_ATLANTE := ["lockdown_gate", "vault_door", "conveyor_hatch", "rubble", "rubble_chunk",
		"stacked_freight", "pallet_jack", "security_locker", "records_terminal", "forklift", "convoy_truck"]
const FINITURE_CATALOGO := preload("res://Game/Settore7/materiali.gd")
## Superfici fotografiche (Poly Haven, CC0): quelle del deposito e quelle della torre (Fase 1).
const FOTO := "res://Game/Deposito/texture/pbr/%s/%s_"
const FOTO_TORRE := "res://Game/Fase1/texture/pbr/%s/%s_"
## Lo shader "vissuto" della torre: sporco, colature, aloni d'umido sopra la texture fotografica.
const VISSUTA := preload("res://Game/Fase1/effetti/superficie_vissuta.gdshader")

var L: Node3D
var scene := {}
var preparate := {}
var grafiche := {}
var ombra_contatto: ShaderMaterial
var cls: Material
var suolo: Array[Material] = []
var intonaco: Material
var acciaio: StandardMaterial3D
var ruggine: StandardMaterial3D
var arancio: StandardMaterial3D
var verde: StandardMaterial3D
var gomma: StandardMaterial3D
var vetro: StandardMaterial3D
var legno: StandardMaterial3D
var luce_fredda: StandardMaterial3D
var luce_calda: StandardMaterial3D
## Materiale del Prima -> materiale del Dopo, per i blocchi comuni alle due epoche: lo stesso muro è
## pulito alle 05:58 del giorno del trasferimento e sporco, colato e scrostato anni dopo.
var gemelli := {}
var _cache_foto := {}
## Campate del tetto crollate nel Dopo: [falda (-1 ovest, 1 est), indice campata, z del centro].
const CROLLI := [[-1, 2, 1.52], [1, 0, -14.48], [1, 3, -46.48]]
## Tratto di pavimento dell'Archivio D2 crollato nel Dopo (x, z minimi, larghezza, profondità).
const FOSSA := Rect2(-18.1, -37.5, 5.725, 7.0)


func _init(livello: Node3D) -> void:
	L = livello
	# Blocchi di cemento verniciati (pareti del capannone e tamponamenti).
	cls = _vissuta("concrete_block_wall_painted", Color("#ece8de"), 2.6, PRIMA)
	gemelli[cls] = _vissuta("concrete_block_wall", Color("#a39d90"), 2.6, DOPO)
	suolo.assign([_vissuta("hangar_concrete_floor", Color("#bdb9ae"), 4.5, PRIMA),
			_vissuta("concrete_floor_damaged_01", Color("#9a968b"), 4.0, DOPO)])
	# Pareti intonacate e verniciate degli uffici e del personale; anni dopo la vernice si stacca.
	intonaco = _vissuta("painted_plaster_wall", Color("#d7d1bf"), 2.2, PRIMA)
	gemelli[intonaco] = _vissuta("peeling_painted_wall", Color("#a8a291"), 1.8, DOPO, FOTO_TORRE)
	legno = tessitura(SUPERFICI + "OldTimber", Color("#bb9873"), 1.35, .91, ".png") as StandardMaterial3D
	# Acciaio strutturale verniciato grigio-azzurro: travi, montanti, ringhiere.
	acciaio = _metallo("metal_plate_02", Color("#6d7b80"), 1.4, .45, PRIMA, FOTO_TORRE)
	gemelli[acciaio] = _metallo("rusty_painted_metal", Color("#7a7f7a"), 1.2, .35, DOPO, FOTO_TORRE)
	ruggine = _metallo("rusty_metal_02", Color("#7a5a45"), 1.0, .3, DOPO)
	arancio = L._mat(Color("#d9a440"), .62, .05)
	gemelli[arancio] = L._mat(Color("#7d6541"), .9, .05)
	verde = _metallo("green_metal_rust", Color("#e2ebe4"), 1.2, .3, PRIMA)
	gemelli[verde] = _metallo("green_metal_rust", Color("#8e978f"), 1.0, .25, DOPO)
	gomma = L._mat(Color("#232726"), .94)
	vetro = L._mat(Color(.40,.5,.52,.22), .2, .08)
	vetro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vetro.cull_mode = BaseMaterial3D.CULL_DISABLED
	luce_fredda = lampadina(Color("#e6efe9"))
	luce_calda = lampadina(Color("#ffc98a"))


## Superficie costruita (muri, pavimenti): texture fotografica nel mondo con lo shader vissuto.
## Nel Prima poco sporco, nel Dopo sporco, colature e umido pieni.
func _vissuta(id: String, tinta: Color, metri: float, ep: int, cartella := FOTO) -> ShaderMaterial:
	var chiave := "v|%s|%s|%.2f|%d" % [id, tinta.to_html(), metri, ep]
	if _cache_foto.has(chiave):
		return _cache_foto[chiave]
	var base := cartella % [id, id]
	var m := ShaderMaterial.new()
	m.shader = VISSUTA
	m.set_shader_parameter("albedo_tex", load(base + "diff.jpg"))
	m.set_shader_parameter("normal_tex", load(base + "nor_gl.jpg"))
	m.set_shader_parameter("rough_tex", load(base + "rough.jpg"))
	m.set_shader_parameter("tinta", tinta)
	m.set_shader_parameter("metri", metri)
	m.set_shader_parameter("altezza_piano", 9.0)
	m.set_shader_parameter("sporco", .45 if ep == PRIMA else 1.55)
	m.set_shader_parameter("colature", .3 if ep == PRIMA else 1.45)
	_cache_foto[chiave] = m
	return m


## Metallo fotografico triplanare nel mondo (le scatole non hanno UV).
func _metallo(id: String, tinta: Color, metri: float, metallico: float, ep: int, cartella := FOTO,
		mondo := true) -> StandardMaterial3D:
	var chiave := "m|%s|%s|%.2f|%.2f|%d|%s" % [id, tinta.to_html(), metri, metallico, ep, mondo]
	if _cache_foto.has(chiave):
		return _cache_foto[chiave]
	var base := cartella % [id, id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(base + "diff.jpg")
	m.albedo_color = tinta
	m.normal_enabled = true
	m.normal_texture = load(base + "nor_gl.jpg")
	m.roughness_texture = load(base + "rough.jpg")
	m.roughness = 1.0
	m.metallic = metallico
	m.uv1_triplanar = true
	m.uv1_world_triplanar = mondo
	m.uv1_scale = Vector3.ONE / metri
	m.uv1_triplanar_sharpness = 6.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache_foto[chiave] = m
	return m


func allestisci() -> void:
	_struttura()
	_ingresso()
	_ballatoio()
	_cortile()
	_officina()
	_cabina()
	_capannone()
	_tracce()
	_impianti()
	if L.accorpa:
		_compatta_dettagli()
		_compatta_modelli()


func _struttura() -> void:
	# Soletta: nel Dopo il tratto centrale dell'Archivio D2 è sprofondato nello scantinato.
	var soletta := Rect2(-19.25, -51.0, 56.5, 65.0)
	for pezzo in _intorno(soletta, FOSSA):
		blocco(pezzo.get_center().x, -.22, pezzo.get_center().y, pezzo.size.x, .44, pezzo.size.y, null)
		var piano: StaticBody3D = L.blocco(Vector3(pezzo.get_center().x, -.22, pezzo.get_center().y),
				Vector3(pezzo.size.x, .44, pezzo.size.y), suolo[DOPO], DOPO, false)
		(piano.get_child(0) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blocco(FOSSA.get_center().x, -.22, FOSSA.get_center().y, FOSSA.size.x, .44, FOSSA.size.y, null, PRIMA)
	var intera: StaticBody3D = L.blocco(Vector3(9, -.22, -18.5), Vector3(56.5, .44, 65.0), suolo[PRIMA], PRIMA, false)
	(intera.get_child(0) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-18.35]:
		blocco(x, 2.0, -13, .4, 4, 46, cls)
		blocco(x, 4.02, -13, .57, .2, 46, acciaio, COMUNE, false)
		for z in range(-32, 10, 6):
			blocco(x - signf(x) * .28, 2, z, .58, 4, .68, cls)
	for lato in [-1.0, 1.0]:
		blocco(lato * 10.0, 2, 10.0, 16.6, 4, .44, intonaco)
		if lato > 0:
			blocco(10.2, 2.4, -25.0, 16.0, 4.8, .56, cls)
		else:
			# Varco verso l'Archivio D2, dal deposito M4 dietro l'officina.
			blocco(-16.8, 2.4, -25.0, 2.8, 4.8, .56, cls)
			blocco(-8.2, 2.4, -25.0, 12.0, 4.8, .56, cls)
			blocco(-14.8, 3.5, -25.0, 1.2, 2.6, .56, cls)
		blocco(lato * 10.2, 4.81, -25.0, 16.0, .26, .76, acciaio, COMUNE, false)
	blocco(0, 3.85, -25.0, 4.7, 1.2, 1.1, acciaio)

	# Separiamo la corsia pedonale da quella merci e dal ballatoio ovest.
	blocco(-14.85, 2, -6.8, 6.9, 4, .65, cls)
	blocco(6.35, 2, -6.8, 24.0, 4, .65, cls)
	blocco(21.35, 2, -6.8, 6.05, 4, .65, cls)
	_varco_pedonale()
	blocco(26.0, 3.60, -6.8, 4.62, .82, .64, acciaio)
	bifase("shutter", Vector3(26,1.49,-6.77), 0, Vector3.ZERO, Vector3(.93,1,1))
	blocco(26,1.49,-6.77,4.05,2.98,.19,null)
	blocco(26,3.05,-6.71,4.10,.29,.26,acciaio)
	for x in [23.96,28.04]:
		blocco(x,1.51,-6.62,.16,3.02,.22,acciaio)
	grafica("freight", Vector3(26,3.59,-6.474), 0, Vector2(2.20,.55))
	blocco(-8.55, 1.19, -6.8, 5.7, 2.38, .65, cls)
	for x in [-11.65, -5.45]:
		blocco(x, 2.72, -6.8, .55, 5.44, 1.03, cls)
	blocco(-8.55, 5.11, -6.8, 6.7, .62, 1.03, intonaco)
	grafica("sorting", Vector3(-8.55,5.09,-6.278), 0, Vector2(2.22,.555))
	grafica("exit_service", Vector3(0,3.84,-24.442), 0, Vector2(3.00,.75))
	_rivestimento(-14.86,-6.453,6.82)
	_rivestimento(6.36,-6.453,23.94)
	_rivestimento(21.36,-6.453,5.38)
	_rivestimento(29.82,-6.453,4.18)
	_rivestimento(35.22,-6.453,2.22)
	_rivestimento(-16.725,-24.696,2.65)
	_rivestimento(-8.3,-24.696,11.6)
	# La livrea si ferma sui montanti e non compenetra le tendine delle baie.
	for tratto: Vector2 in [Vector2(-4.72,-2.42),Vector2(5.91,6.78),
			Vector2(10.56,11.43),Vector2(15.21,18.0)]:
		_fascia(tratto.x,-24.702,tratto.y-tratto.x)
	_occluder(Vector3(-14.85,2,-6.8), Vector3(6.75,3.91,.45))
	_occluder(Vector3(6.35,2,-6.8), Vector3(23.8,3.91,.45))
	_occluder(Vector3(21.35,2,-6.8), Vector3(5.86,3.91,.45))
	_occluder(Vector3(29.82,2,-6.8), Vector3(4.12,3.91,.45))
	_occluder(Vector3(35.28,2,-6.8), Vector3(2.32,3.91,.45))
	_occluder(Vector3(10.2,2.38,-25), Vector3(15.83,4.61,.41))
	_occluder(Vector3(-16.8,2.38,-25), Vector3(2.7,4.61,.41))
	_occluder(Vector3(-8.2,2.38,-25), Vector3(11.9,4.61,.41))


func _varco_pedonale() -> void:
	blocco(29.82,2,-6.8,4.26,4,.65,cls)
	blocco(35.28,2,-6.8,2.46,4,.65,cls)
	blocco(33,3.20,-6.8,2.10,1.60,.65,cls)
	for x in [31.98,34.02]:
		blocco(x,1.20,-6.8,.13,2.40,.74,acciaio)
		for z in [-7.204,-6.396]:
			blocco(x,1.17,z,.18,2.34,.082,acciaio,COMUNE,false)
		blocco(x,.075,-6.8,.19,.15,.81,ruggine,COMUNE,false)
	blocco(33,2.41,-6.8,2.20,.14,.78,acciaio)
	blocco(33,.013,-6.8,1.87,.020,.78,acciaio,COMUNE,false)
	# L'anta e il fermo sono a filo parete anche dal lato della svolta.
	bifase("firedoor",Vector3(30.97,.01,-7.215),180,Vector3(2.01,2.28,.15),Vector3(1.45,.95,1))
	for y in [.257,1.226,2.044]:
		asta(Vector3(31.98,y,-7.235),Vector3(31.98,y,-7.085),.058,acciaio)
	blocco(29.94,.048,-7.351,.11,.095,.20,gomma,COMUNE,false)
	targa("STAFF PASSAGE / PALLET STORAGE",Vector3(33,2.65,-6.443),0,Vector2(1.98,.26))
	targa("STAFF PASSAGE / RECEIVING R",Vector3(33,2.65,-7.155),180,Vector2(1.98,.26))
	for z in [-5.94,-7.66]:
		for i in 7:
			blocco(32.19+i*.267,.009,z,.13,.012,.098,arancio,COMUNE,false)
	asta(Vector3(33,3.075,-6.48),Vector3(33,3.075,-6.04),.075,acciaio)
	fixture(Vector3(33,2.94,-6.06),luce_fredda,.77,4.20)


func _ingresso() -> void:
	blocco(0,3.28,7.23,6.7,.25,4.95,acciaio)
	blocco(0,3.27,4.77,6.82,.33,.12,verde,COMUNE,false)
	for x in [-3.13,3.13]:
		bifase("portal",Vector3(x,0,5.02),0,Vector3(.61,3.16,.57),Vector3(.78,.515,.75))
		blocco(x,3.13,7.23,.16,.12,4.9,acciaio,COMUNE,false)
	bifase("raceway",Vector3(0,3.10,4.90),0,Vector3.ZERO)
	for z in [6.25,8.65]:
		asta(Vector3(-3.08,3.10,z),Vector3(3.08,3.10,z),.085,acciaio)
	# Sull'architrave della porta interna, lato capannone.
	grafica("receiving", Vector3(0,2.95,4.443), 180, Vector2(.85,.2125))
	blocco(0,2.93,5.12,2.46,.42,.105,acciaio,COMUNE,false)
	for x in [-.98,.98]:
		asta(Vector3(x,3.10,5.12),Vector3(x,3.26,5.12),.048,acciaio)
	grafica("staff_directions",Vector3(0,2.93,5.177),0,Vector2(2.39,.3734))
	fixture(Vector3(0, 3.03, 7.25), luce_fredda, .73, 8)
	bifase("forklift", Vector3(-13.4, 0, -.65), 102, Vector3(1.12, 2.04, 2.8))
	for i in 8:
		blocco(5.2, .008, 6.6 - i * 1.48, .13, .012, .7, arancio, COMUNE, false)
	for p: Vector3 in [Vector3(-17.17,.01,6.2),Vector3(-16.73,.01,5.55),
			Vector3(-17.20,.01,-9.7),Vector3(-17.31,.01,-22.8)]:
		prop("Vegetation_MossCushion_Mature",p,p.z*51.0,.78+fposmod(p.z,.32),DOPO)
	bifase("cargo",Vector3(8.70,0,6.47),-12,Vector3(1.38,.89,1.14),Vector3(.96,.83,1.01))
	bifase("cage",Vector3(11.38,0,5.52),13,Vector3(1.58,1.28,.98),Vector3(.78,.85,.84))
	accessorio("plastic_crate_01",Vector3(9.81,0,7.10),.56,29,DOPO)
	for i in 3:
		var p := Vector3(-4.5 - i * 1.35,.022,5.6-i*3.4)
		grafica("arrow",p,119-i*9,Vector2(1.03,.64375),COMUNE,true)


func _ballatoio() -> void:
	_scala(Vector3(-8.55,0,-2.6), Vector3(-8.55,2.52,-6.15), 3.5, 0, PRIMA)
	for x in [-10.24, -6.86]:
		for i in 3:
			paletto(Vector3(x, i * .84, -2.65 - i * 1.15), PRIMA)
		asta(Vector3(x, .85, -2.65), Vector3(x, 3.37, -6.26), .043, acciaio, PRIMA)
	# Nel Dopo il relitto resta a terra, staccato dal piano del ballatoio.
	var relitto := modello("deck", Vector3(-8.9,.29,-4.51), 16, DOPO, Vector3(.66,.77,.97))
	relitto.rotation_degrees.z = 7
	_piattaforma(Vector3(-8.55,2.52,-9.16), 3.5, 6.05, COMUNE)
	ringhiera(-10.25, 2.52, -6.15, -12.0, COMUNE)
	ringhiera(-6.86, 2.52, -6.15, -8.95, COMUNE)
	ringhiera(-6.86, 2.52, -11.64, -12.0, COMUNE)
	for x in [-10.02, -7.1]:
		for z in [-7.32, -11.82]:
			bifase("portal", Vector3(x,0,z), 0, Vector3(.27,2.23,.29), Vector3(.49,.38,.54))
	# La scala scende a est della parete dell'officina, senza passare sotto il suo solaio.
	_scala(Vector3(-7.95,0,-17.0),Vector3(-7.95,2.52,-12.17),2.2,180,COMUNE)
	for x in [-8.98, -6.92]:
		ringhiera_rampa(x, -12.2, -17.0, 2.52)
	_ringhiera_tratto(Vector3(-10.25,2.52,-12.17),Vector3(-9.05,2.52,-12.17),COMUNE)
	# Passaggio alto nel Prima sopra la corsia est: finisce nella vedetta del capoturno.
	_piattaforma(Vector3(-5.375,2.52,-10.40),2.85,2.48,PRIMA)
	_piattaforma(Vector3(-2.9,2.52,-14.005),2.1,9.69,PRIMA)
	for z in [-9.18,-11.62]:
		_ringhiera_tratto(Vector3(-6.86,2.52,z),Vector3(-3.92,2.52,z),PRIMA)
	ringhiera(-3.92,2.52,-11.62,-18.73,PRIMA)
	ringhiera(-1.89, 2.52, -9.37, -18.7, PRIMA)
	_ringhiera_tratto(Vector3(-3.92,2.52,-9.18),Vector3(-1.89,2.52,-9.18),PRIMA)
	for x in [-3.74,-2.06]:
		for z in [-11.76,-17.07]:
			modello("portal",Vector3(x,0,z),0,PRIMA,Vector3(.39,.376,.39)).set_meta("architettura",true)
			blocco(x,1.14,z,.303,2.28,.295,null,PRIMA)
	_vedetta()
	# Un trasportatore rovesciato forma una discesa breve nella baia del Dopo.
	L.rampa(Vector3(-6.84,2.52,-10), Vector3(-3.13,0,-10), 2, DOPO)
	modello("conveyor", Vector3(-3.13,0,-10), 90, DOPO)


## In fondo al passaggio alto il capoturno controllava le baie: un banco chiuso da
## parapetti, con monitor, microfono e registro. Non porta da nessuna parte, guarda.
func _vedetta() -> void:
	var fondo := -18.85
	_ringhiera_tratto(Vector3(-3.92,2.52,fondo + .07),Vector3(-1.89,2.52,fondo + .07),PRIMA)
	var banco := Vector3(-2.9, 2.52, fondo + .62)
	_scansione("metal_office_desk", banco, 180, Vector3(1.5, .82, .62), PRIMA)
	L.blocco(banco + Vector3(0, .41, 0), Vector3(1.5, .82, .62), null, PRIMA)
	var piano := banco + Vector3(0, .82, 0)
	_appoggiato("signal_monitor", piano + Vector3(.3, 0, -.05), 180, PRIMA, .42)
	_appoggiato("dispatch_microphone", piano + Vector3(-.25, 0, -.1), 160, PRIMA, .26)
	_appoggiato("inspection_clipboard", piano + Vector3(-.5, 0, .1), 196, PRIMA, .3)
	_appoggiato("task_lamp", piano + Vector3(.62, 0, .12), 210, PRIMA, .4)
	_appoggiato("operator_stool", banco + Vector3(.1, 0, .85), 20, PRIMA, .62)
	# Targa sulla fascia di testata del solaio, leggibile dalle baie.
	targa("BAY SUPERVISOR  /  LOOKOUT", Vector3(-2.9, 2.38, fondo - .016), 180, Vector2(1.3, .18), PRIMA)
	var lume := OmniLight3D.new()
	lume.position = piano + Vector3(.6, .45, .1)
	lume.light_color = Color("#ffd8a0")
	lume.light_energy = .6
	lume.omni_range = 2.6
	lume.layers = L._bit(PRIMA)
	lume.light_cull_mask = L.L_COMUNE | L._bit(PRIMA)
	L.add_child(lume)


func _cortile() -> void:
	# Le corsie dei mezzi terminano davanti alle banchine. Il passaggio pedonale resta a est.
	for x in [4.0,8.65,13.30]:
		for bordo in [-1.36,1.36]:
			for z in [-22.95,-20.62,-18.29]:
				blocco(x+bordo,.008,z,.088,.009,1.52,arancio,COMUNE,false)
	# Merci pronte al molo o in attesa di controllo, con ripari anche dopo l'abbandono.
	for carico in [
		[Vector3(3,0,-13.9),-6.0,"cardboard_box_01",.57],
		[Vector3(9.6,0,-10.8),14.0,"",0.0],
		[Vector3(4.36,0,-22.02),-4.0,"plastic_crate_01",.56],
		[Vector3(13.73,0,-21.98),6.0,"metal_jerrycan",.43],
	]:
		var p: Vector3 = carico[0]
		var yaw: float = carico[1]
		bifase("cargo",p,yaw,Vector3(1.65,1.22,1.28),Vector3(1.15,1.16,1.10))
		if carico[2] != "":
			var appoggio := p + Vector3(-.20,1.22,.06).rotated(Vector3.UP,deg_to_rad(yaw))
			accessorio(carico[2],appoggio,carico[3],yaw+8.0,PRIMA,true)
			if p.x > 12.0:
				accessorio(carico[2],appoggio,carico[3],yaw-23.0,DOPO,true)
	bifase("cage",Vector3(12.5,0,-16.1),-9,Vector3(1.97,1.52,1.09),Vector3(.96,1,.95))
	# Bay 02 trasferisce pallet, Bay 03 controlla e consolida colli sfusi.
	_carrello("platform_handcart",Vector3(4.08,0,-20.44),-7,PRIMA)
	_carrello("platform_handcart",Vector3(3.15,0,-20.69),66,DOPO)
	_carrello("service_cart",Vector3(8.28,0,-22.76),0,PRIMA)
	_carrello("service_cart",Vector3(6.85,0,-22.54),-54,DOPO)
	accessorio("binder_notebook",Vector3(8.25,.855,-22.76),.24,-7,PRIMA)
	accessorio("cardboard_box_01",Vector3(9.60,0,-23.34),.52,9,PRIMA,true)
	accessorio("plastic_crate_01",Vector3(8.73,0,-23.67),.46,-27,DOPO,true)
	accessorio("cardboard_box_01",Vector3(8.95,0,-22.86),.38,-42,DOPO,true)
	for i in 3:
		var x := 4.0 + i * 4.65
		bifase("dock", Vector3(x,0,-24.705), 0, Vector3.ZERO)
		for lato in [-1,1]:
			blocco(x+lato*1.55,1.66,-24.32,.20,3.30,.22,null)
		grafica("bay_0%d" % (i + 2), Vector3(x,3.98,-24.709), 0, Vector2(1.72,.43))
		asta(Vector3(x,4.36,-24.72),Vector3(x,4.36,-24.12),.09,acciaio)
		fixture(Vector3(x,4.29,-24.12),luce_calda if i == 1 else luce_fredda,.6,7)
	for i in 7:
		if i == 2:
			continue
		prop("Vegetation_SwordFern_Mature", Vector3(16.85 - (i % 3) * .31, .015, -8.9 - i * 2.37),
				i * 37, .62 + .15 * (i % 3), DOPO)
	for p: Vector3 in [Vector3(7.26,0,-14.31),Vector3(7.91,0,-14.61),
			Vector3(9.83,0,-13.84),Vector3(16.8,0,-13.30)]:
		accessorio("cement_bag",p,.39+fposmod(p.x,.29),p.x*73.0,DOPO,true)


func _carrello(nome: String, p: Vector3, yaw: float, ep: int) -> void:
	var n := modello("warehouse_cart",p,yaw,ep) if nome == "platform_handcart" else _attrezzatura(nome,p,yaw,ep)
	var limiti: AABB = L._aabb_locale(n)
	var centro := limiti.get_center()
	var base := Vector3(centro.x,limiti.position.y,centro.z)
	n.position = p - base.rotated(Vector3.UP,deg_to_rad(yaw))
	var collisione: StaticBody3D = trasparente(L.blocco(p+Vector3.UP*limiti.size.y*.5,limiti.size,null,ep))
	collisione.rotation_degrees.y = yaw
	_appoggio(p,Vector2(limiti.size.x,limiti.size.z),yaw,ep)


func _attrezzatura(nome: String, p: Vector3, yaw: float, ep: int) -> Node3D:
	var finitura := FINITURE_CATALOGO.Finitura.INTATTA if ep == PRIMA else FINITURE_CATALOGO.Finitura.DEGRADATA
	var n: Node3D = L.materiali_settore7.instantiate(nome,finitura)
	L.add_child(n)
	n.position = p
	n.rotation_degrees.y = yaw
	L._strato(n,ep)
	return n


func _officina() -> void:
	blocco(-17.1, 1.7, -16.45, .30, 3.4, 8.25, intonaco)
	# Parete sud con la porta del deposito M4.
	blocco(-15.3, 1.7, -20.48, 3.6, 3.4, .29, intonaco)
	blocco(-10.8, 1.7, -20.48, 3.0, 3.4, .29, intonaco)
	blocco(-12.9, 2.825, -20.48, 1.2, 1.15, .29, intonaco)
	blocco(-9.25, 1.7, -14.35, .28, 3.4, 4.28, intonaco)
	blocco(-9.25, 1.7, -19.83, .28, 3.4, 1.29, intonaco)
	blocco(-9.25, 2.91, -17.86, .28, .9, 2.71, acciaio)
	blocco(-13.22, 3.47, -16.53, 8.11, .21, 8.18, acciaio)
	for i in 3:
		blocco(-13.25, 3.31, -13.6 - i * 2.6, 7.8, .19, .15, cls, COMUNE, false)
	bifase("bench", Vector3(-15.91, 0, -17.54), 0, Vector3(1.51,1.16,2.28))
	bifase("cabinet", Vector3(-15.44, 0, -19.95), 0, Vector3(1.26, 1.68, .60))
	for ep in [PRIMA, DOPO]:
		accessorio("metal_tool_chest", Vector3(-15.87, 1.16, -17.76), .61, 19 if ep == PRIMA else -16, ep)
		accessorio("metal_jerrycan", Vector3(-16.57, .012, -20.04), .49, -16, ep)
	grafica("maintenance", Vector3(-9.101,2.94,-17.86), 90, Vector2(1.39,.3475))
	fixture(Vector3(-13.65, 3.19, -17.2), luce_calda, .65, 8)
	prop("Vegetation_HangingVines_Mature", Vector3(-9.10, 3.26, -18.7), 90, .72, DOPO)
	for x in [-15.3, -13.95]:
		cassa(Vector3(x, 0, -12.75), Vector3(1.08, .58, .86), COMUNE, true)


func _cabina() -> void:
	# Due passaggi a filo pavimento e una finestra praticabile soltanto come affaccio.
	blocco(-6.9, .53, -22.0, .23, 1.06, 5.13, intonaco)
	blocco(-6.9, 2.69, -22.0, .28, .45, 5.13, cls)
	blocco(-6.9, 1.9, -24.0, .28, 2, .78, cls)
	blocco(-6.9, 1.9, -20.05, .28, 2, .86, cls)
	blocco(-6.9, 1.76, -22.3, .17, 1.4, .12, acciaio)
	blocco(-6.9, 1.77, -22.31, .06, 1.40, 2.9, vetro, PRIMA)
	blocco(-6.9,1.36,-23.06,.09,.54,1.36,null,DOPO)
	_vetro_rotto()
	blocco(-11.15, 1.46, -22.0, .28, 2.92, 5.0, cls)
	blocco(-9.0, 1.45, -24.49, 4.35, 2.91, .29, cls)
	for x in [-10.41, -7.5]:
		blocco(x, 1.46, -19.55, 1.26, 2.92, .29, intonaco)
	blocco(-9.0, 2.78, -19.55, 4.37, .31, .35, verde)
	blocco(-9.03, 2.99, -22.0, 4.63, .22, 5.28, acciaio)
	grafica("control", Vector3(-8.98,2.782,-19.369), 0, Vector2(1.19,.2975))
	_cornice_cabina()
	fixture(Vector3(-9, 2.80, -21.22), luce_fredda, .62, 7)
	bifase("desk", Vector3(-8.98, 0, -23.50), 0, Vector3(2.67,.88,1.04))
	_sedia(Vector3(-10.44,0,-21.93),-23,PRIMA)
	_sedia(Vector3(-10.50,0,-21.68),114,DOPO)
	fixture(Vector3(-8.43,2.18,-24.19),luce_calda,.64,4.7,DOPO)
	asta(Vector3(-8.43,2.23,-24.35),Vector3(-8.43,2.23,-24.15),.069,acciaio,DOPO)
	accessorio("cardboard_box_01", Vector3(-10.0, .88, -23.72), .36, -10, PRIMA)
	accessorio("cardboard_box_01", Vector3(-10.55, .016, -23.72), .42, 22, DOPO)
	blocco(-9.76, .93, -23.58, .26, .12, .34, gomma, DOPO, false)
	targa("AUX  /  24 V", Vector3(-10.982,1.95,-22.7), 90, Vector2(.59,.15), PRIMA)


func _capannone() -> void:
	# Volume porte-cochère 55 × 64 m. Portali, copertura, tamponamenti e piazzale interno.
	for x in [-18.30, 36.5]:
		blocco(x, 3.90, -18.4, .40, 7.8, 63.8, cls)
		for i in 10:
			var z := 9.2 - i * 6.0
			var lato := -90 if x > 0 else 90
			bifase("wall", Vector3(x - signf(x) * .26, 1.49, z), lato, Vector3.ZERO, Vector3(1,1.24,1))
			bifase("dado", Vector3(x - signf(x) * .27, 0, z), lato, Vector3.ZERO)
		for z in [10.,2.,-6.,-14.,-22.,-30.,-38.,-46.]:
			bifase("portal", Vector3(x - signf(x) * .38, 0, z), 90, Vector3(.78, 6.12, .76))
	for z in [13.35, -50.30]:
		for i in 9:
			var x := -15.1 + i * 6.0
			if z > 0 and i in [2, 3]:
				continue
			bifase("wall", Vector3(x, 2.80, z + (-.25 if z > 0 else .25)), 180 if z > 0 else 0, Vector3.ZERO)
		blocco(9, 7.40, z, 55.2, 1.43, .45, acciaio)
	if L.chiudi_ingresso:
		# Il calcestruzzo arriva sotto la fascia d'acciaio: niente fessure nell'involucro.
		blocco(9, 1.70, 13.35, 55.2, 3.40, .48, cls)
	else:
		blocco(-10.0, 1.70, 13.35, 16.4, 3.40, .48, cls)
		blocco(19.2, 1.70, 13.35, 34.7, 3.40, .48, cls)
	blocco(-9.6, 1.70, -50.3, 17.8, 3.40, .48, cls)
	blocco(18.7, 1.70, -50.3, 35.96, 3.40, .48, cls)
	blocco(0, 2.935, -50.3, 1.58, .93, .48, cls)
	blocco(0,-.14,-52.2,3.18,.28,2.4,null)
	for e in [PRIMA,DOPO]:
		blocco(0,-.14,-52.2,3.18,.28,2.4,suolo[e],e,false)
	blocco(0, 1.45, -53.42, 3.2, 2.9, .18, cls)
	for x in [-1.56,1.56]:
		blocco(x, 1.44, -51.86, .2, 2.88, 3.14, cls)
	blocco(0, 2.96, -51.89, 3.2, .22, 3.19, acciaio)
	blocco(9, 5.04, 13.35, 55.2, 3.37, .42, acciaio)
	blocco(9, 5.04, -50.30, 55.2, 3.37, .42, acciaio)
	for lato in [-1, 1]:
		var falda := blocco(9.1 + lato * 13.75, 9.0, -18.48, 27.9, .37, 64.3, acciaio, PRIMA)
		falda.rotation.z = -.118 * lato
		_falda_crollata(lato)
		for i in 5:
			var x: float = 9.1 + lato * (i + .5) * 5.50
			for z in [9.52,1.52,-6.48,-14.48,-22.48,-30.48,-38.48,-46.48]:
				for e in [PRIMA,DOPO]:
					if e == DOPO and _crollata(lato, i, z):
						continue
					var losa := modello("roof_bay",Vector3(x,10.43-absf(x-9.1)*.119,z),0,e,Vector3(.92,1,1))
					losa.rotation.z = -.118*lato
					losa.set_meta("architettura", true)
	for z in [13.35, -50.30]:
		_timpano(z)
	for x in [23.97, 28.24]:
		asta(Vector3(x, 3.82, -1.62), Vector3(x, 9.4, -1.62), .049, acciaio)
	for x in [-2.42, 2.42]:
		asta(Vector3(x, 0, -29.75), Vector3(x, 4.2, -29.75), .16, acciaio)
	asta(Vector3(-2.42, 4.09, -29.81), Vector3(2.42, 4.09, -29.81), .195, acciaio)
	for z in [10.0, 2.0, -6.0, -14.0, -22.0, -30.0, -38.0, -46.0]:
		bifase("portal", Vector3(17.65,0,z), 0, Vector3(.78,6.12,.76))
		for e in [PRIMA,DOPO]:
			modello("roof_truss",Vector3(9.1,6.13,z),0,e).set_meta("architettura",true)
		for x in [-13.9,-9.65,-5.36,-1.07,3.26,7.60,10.56,14.91,19.25,23.59,27.93,32.26]:
			var y := 10.158-absf(x-9.1)*.119
			asta(Vector3(x,y,z-.49),Vector3(x,y,z+.04),.12,acciaio)
		for x in [-11.5, .15, 10.3, 23.5, 33.0]:
			asta(Vector3(x, 6.11, z), Vector3(x, 4.9, z), .049, acciaio)
			fixture(Vector3(x, 4.88, z), luce_fredda, 1.65, 13.5, PRIMA)
			if (int(x) + int(z)) % 3 != 0:
				fixture(Vector3(x, 4.86, z), luce_calda, 1.28, 12.3, DOPO)
	for z in [-9.35,-14.08,-20.02,-24.89]:
		var i := [-9.35,-14.08,-20.02,-24.89].find(z)+1
		targa("E-%02d" % i, Vector3(21.96,3.45,z+.57), 90, Vector2(.42,.115))
	_area_ricevimento()
	# Stoccaggio ad est. Le corsie laterali ricollegano il combattimento alla baia.
	# La parete ovest di Bonded Store C è in cella.gd, con porta e portello.
	blocco(18.10,2.14,-27.75,.40,4.28,5.78,cls)
	blocco(18.10,3.58,-32.05,.48,1.18,2.83,acciaio)
	for z in [-33.48,-30.62]:
		blocco(18.10,1.52,z,.48,3.04,.14,acciaio)
	targa("SERVICE RETURN",Vector3(17.832,3.39,-32.05),-90,Vector2(1.35,.31))
	blocco(27.3, 2.14, -37.5, 18.5, 4.28, .52, cls)
	# Fast-pick lanes on the west, returns and bulky freight against the east wall.
	for z in [-9.35,-14.08,-20.02,-24.89]:
		_scaffale(Vector3(21.4,0,z),90)
	for z in [-10.2,-15.9,-23.5,-30.8]:
		_scaffale(Vector3(29.05,0,z),-90)
	bifase("cage",Vector3(22.1,0,-29.73),-12,Vector3(2.04,1.51,1.15))
	bifase("cage",Vector3(32.8,0,-23.7),14,Vector3(2.04,1.51,1.15))
	bifase("cargo",Vector3(34.85,0,-12.30),9,Vector3(1.39,1.01,1.10),Vector3(.98,.97,.96))
	bifase("cargo",Vector3(34.88,0,-14.38),-5,Vector3(1.56,1.17,1.26),Vector3(1.10,1.11,1.12))
	bifase("cargo",Vector3(32.9,0,-31.34),-19,Vector3(1.43,1.07,1.13))
	bifase("forklift", Vector3(25.15, 0, -33.0), -91, Vector3(1.12, 2.04, 2.8))
	blocco(26.1,3.82,-1.62,4.55,.78,.073,acciaio,COMUNE,false)
	grafica("storage",Vector3(26.1,3.82,-1.576),0,Vector2(2.91,.7275))
	_divisoria_stoccaggio()
	blocco(0,4.08,-29.75,3.7,.71,.073,acciaio,COMUNE,false)
	grafica("dispatch",Vector3(0,4.08,-29.706),0,Vector2(2.67,.6675))
	grafica("fire_exit",Vector3(0,2.62,-50.054),0,Vector2(1.38,.345))
	asta(Vector3(1.82, 1.62, -49.99), Vector3(1.82, 4.88, -49.99), .084, acciaio)
	asta(Vector3(-1.79, 2.88, -49.98), Vector3(1.82, 2.88, -49.98), .064, acciaio)
	# Centralina dell'interblocco dell'uscita: la spia della porta sta sul suo frontale.
	for ep in [PRIMA, DOPO]:
		_a_muro("incident_airlock_panel", Vector3(1.81, 1.51, -50.06), 0, ep, .46)
	asta(Vector3(0,3.23,-50.07), Vector3(0,3.23,-49.38), .11, acciaio)
	fixture(Vector3(0, 3.18, -49.38), luce_calda, 1.20, 6.5, DOPO)
	# Parete tra Spedizioni e l'Archivio D2, chiusa fino al muro centrale.
	blocco(-12.2, 2.1, -37.67, .35, 4.2, 24.78, cls)
	for x in [-2.91,2.91]:
		blocco(x,.42,-37.6,1.66,.84,.19,acciaio)
		bifase("dado",Vector3(x,0,-37.484),0,Vector3.ZERO,Vector3(.276,.59,.82))
		for lato in [-1.,1.]:
			blocco(x+lato*.85,.48,-37.56,.15,.96,.30,acciaio)
	_area_spedizioni()
	for p in [Vector3(20.01,.01,-28.32),Vector3(34.4,.01,-31.7),Vector3(35.6,.012,-18.4),
			Vector3(28.5,.01,-34.9),Vector3(-11.4,.012,-43.8),Vector3(8.9,.012,-45.7)]:
		prop("Vegetation_SwordFern_Mature", p, 38, .79, DOPO)
	prop("Vegetation_HangingVines_Mature",Vector3(36.04,3.03,-31.61),-90,.92,DOPO)
	prop("Vegetation_HangingVines_Mature",Vector3(36.05,3.40,-18.31),-90,.84,DOPO)


## Parete tra la baia di carico e lo Stoccaggio E, lungo la fila di pilastri. I due rami che
## partono dal capannone restano separati: a est la riserva, a ovest baia, officina e cabina.
func _divisoria_stoccaggio() -> void:
	var z0 := -7.125
	var z1 := -24.72
	var zc := (z0 + z1) * .5
	var lunghezza := z0 - z1
	blocco(18.0, 2.14, zc, .3, 4.28, lunghezza, cls)
	blocco(18.0, 4.33, zc, .42, .1, lunghezza, acciaio, COMUNE, false)
	for lato in [-1.0, 1.0]:
		var x: float = 18.0 + lato * .164
		blocco(x, .92, zc, .022, .176, lunghezza, verde, COMUNE, false)
		blocco(x, .75, zc, .02, .055, lunghezza, arancio, COMUNE, false)
	_occluder(Vector3(18.0, 2.1, zc), Vector3(.22, 4.1, lunghezza - .3))
	targa("PALLET STORAGE E  /  NO ACCESS FROM BAYS", Vector3(17.834, 2.4, -16.0), -90, Vector2(1.9, .24))


func _area_spedizioni() -> void:
	# A ovest il banco verifica la spedizione, a est viene preparato il carico.
	# La corsia centrale da 2.8 m resta leggibile fino alla porta di sicurezza.
	for x in [-1.40,1.40]:
		for i in 9:
			var z := -32.0-i*1.90
			var lunghezza := 1.28 if i in [0,3,5,8] else .92
			blocco(x,.010,z,.080, .008,lunghezza,arancio,COMUNE,false)
	bifase("cargo",Vector3(-9.13,0,-34.63),-7,Vector3(1.43,1.07,1.13))
	bifase("cargo",Vector3(-9.97,0,-47.15),11,Vector3(1.43,1.07,1.13))
	bifase("cargo",Vector3(9.00,0,-42.61),1,Vector3(1.43,1.07,1.13))
	bifase("cargo",Vector3(9.18,0,-44.49),-7,Vector3(1.43,1.07,1.13))
	bifase("cage",Vector3(8.72,0,-38.66),1,Vector3(2.16,1.52,1.31))
	_scaffale(Vector3(-8.6,0,-29.1),0)
	_carrello("platform_handcart",Vector3(7.16,0,-42.43),2,PRIMA)
	_carrello("platform_handcart",Vector3(7.0,0,-39.4),-23,DOPO)
	accessorio("plastic_crate_01",Vector3(8.03,0,-43.54),.47,-27,DOPO,true)
	accessorio("cardboard_box_01",Vector3(8.07,0,-44.49),.53,8,PRIMA,true)
	accessorio("cardboard_box_01",Vector3(7.24,0,-44.74),.33,48,DOPO,true)
	for z in [-41.34,-45.65]:
		blocco(9.1,.010,z,3.02,.009,.070,arancio,COMUNE,false)
	for x in [7.60,10.60]:
		blocco(x,.010,-43.49,.070,.009,4.31,arancio,COMUNE,false)
	for ep in [PRIMA,DOPO]:
		_scansione("metal_office_desk",Vector3(-5.65,0,-43.45),0,Vector3(2.11,.874,.89),ep)
		_scansione("steel_frame_shelves_01",Vector3(-8.86,0,-43.85),0,Vector3(1.47,1.29,.54),ep)
		for x in [-7.73,-5.158]:
			var divisorio := _attrezzatura("welded_fence_panel",Vector3(x,0,-45.34),0,ep)
			divisorio.scale.y = .62
	# La schermatura protegge la postazione dai pallet dietro al banco, aperto sul lato corsia.
	trasparente(blocco(-6.444,.62,-45.34,5.142,1.24,.17,null))
	for x in [-8.95,-6.44,-3.93]:
		blocco(x,.046,-45.34,.26,.09,.28,acciaio,COMUNE,false)
	_appoggio(Vector3(-5.65,0,-43.45),Vector2(2.11,.89),0,COMUNE)
	L.blocco(Vector3(-5.65,.435,-43.45),Vector3(2.11,.87,.89),null)
	trasparente(L.blocco(Vector3(-8.86,.645,-43.85),Vector3(1.47,1.29,.54),null))
	_sedia(Vector3(-5.08,0,-42.50),-17,PRIMA)
	_sedia(Vector3(-5.17,0,-41.74),117,DOPO)
	bifase("cage",Vector3(-9.65,0,-39.93),4,Vector3(2.16,1.52,1.31))
	accessorio("plastic_crate_01",Vector3(-9.12,.374,-43.83),.44,4,PRIMA)
	accessorio("binder_notebook",Vector3(-8.56,.68,-43.83),.34,9,PRIMA)
	accessorio("cardboard_box_01",Vector3(-9.03,.070,-43.82),.35,-6,PRIMA)
	accessorio("plastic_crate_01",Vector3(-8.02,0,-43.18),.47,-24,DOPO,true)
	accessorio("binder_notebook",Vector3(-7.15,0,-42.26),.29,36,DOPO)
	accessorio("clipboard",Vector3(-7.42,0,-42.15),.28,-8,DOPO)
	_rifiuti_spedizioni()
	accessorio("wall_clock",Vector3(-9.60,1.85,-50.045),.48,0,PRIMA)
	accessorio("clipboard",Vector3(-5.19,.874,-43.81),.26,-15,PRIMA)
	bifase("raceway",Vector3(-5.72,2.62,-50.058),0,Vector3.ZERO)
	bifase("service_box",Vector3(-7.56,1.51,-49.918),0,Vector3.ZERO)
	asta(Vector3(-7.56,1.93,-49.97),Vector3(-7.56,2.42,-49.97),.069,acciaio)
	grafica("dispatch",Vector3(-5.76,3.29,-49.885),0,Vector2(1.80,.45))
	asta(Vector3(-5.68,6.12,-43.5),Vector3(-5.68,3.2,-43.5),.035,acciaio)
	fixture(Vector3(-5.68,3.18,-43.5),luce_fredda,.86,6.5,PRIMA)
	fixture(Vector3(-5.68,3.18,-43.5),luce_calda,.96,6.5,DOPO)
	var cartellina := blocco(-5.96,.882,-43.35,.347,.014,.26,legno,COMUNE,false)
	cartellina.rotation_degrees.y = -7
	grafica("manifest", Vector3(-5.96,.893,-43.35), -7, Vector2(.28,.201), COMUNE,true)
	blocco(-5.96,.902,-43.45,.19,.026,.044,acciaio,COMUNE,false)
	accessorio("korean_fire_extinguisher_01",Vector3(2.66,.14,-49.91),.54,-4,PRIMA)
	blocco(2.66,.109,-49.96,.26,.064,.20,acciaio,PRIMA,false)
	accessorio("korean_fire_extinguisher_01",Vector3(2.88,0,-49.82),.54,23,DOPO,true)


func _rifiuti_spedizioni() -> void:
	# La scansione contiene due varianti e i relativi coperchi separati.
	var p := Vector3(-7.78,0,-44.31)
	var cestino: Node3D = L.ph("metal_trash_can",p,24,DOPO)
	for parte in cestino.get_children():
		if not String(parte.name).begins_with("metal_trash_can_rust"):
			parte.free()
	var coperchio := cestino.get_node("metal_trash_can_rust_lid") as Node3D
	coperchio.rotation = Vector3.ZERO
	coperchio.position = Vector3(-.5,.901,0)
	var scala := .65
	cestino.scale = Vector3.ONE * scala
	cestino.position = p - (Vector3(-.5,0,0)*scala).rotated(Vector3.UP,deg_to_rad(24))
	_appoggio(p,Vector2(.42,.37),24,DOPO)


func _area_ricevimento() -> void:
	# Ispezione e resi sono raccolti in un solo riquadro, sul lato opposto alla coda del banco.
	bifase("cargo",Vector3(24.22,0,4.25),-6,Vector3(1.38,.98,1.17),Vector3(.96,.92,1.03))
	bifase("cage",Vector3(27.83,0,3.85),-4,Vector3(2.16,1.52,1.31))
	_appoggio(Vector3(24.22,0,4.25),Vector2(1.38,1.17),-6,COMUNE)
	_appoggio(Vector3(27.83,0,3.85),Vector2(2.16,1.31),-4,COMUNE)
	targa("R / RETURNS HOLD",Vector3(27.83,1.17,4.467),-4,Vector2(1.13,.19))
	_carrello("platform_handcart",Vector3(26.22,0,5.59),94,PRIMA)
	_carrello("platform_handcart",Vector3(25.46,0,6.08),131,DOPO)
	accessorio("cardboard_box_01",Vector3(26.10,.282,5.59),.37,92,PRIMA,true)
	accessorio("plastic_crate_01",Vector3(26.72,0,4.87),.48,-5,PRIMA,true)
	accessorio("plastic_crate_01",Vector3(26.78,0,5.90),.46,32,DOPO,true)
	accessorio("cardboard_box_01",Vector3(27.48,0,6.05),.37,-25,DOPO,true)
	for angolo: Vector2 in [Vector2(22.83,2.75),Vector2(22.83,6.69),Vector2(29.26,2.75),Vector2(29.26,6.69)]:
		var verso_x := 1.0 if angolo.x < 26 else -1.0
		var verso_z := 1.0 if angolo.y < 5 else -1.0
		blocco(angolo.x+verso_x*.33,.011,angolo.y,.69,.012,.068,arancio,COMUNE,false)
		blocco(angolo.x,.008,angolo.y+verso_z*.31,.068,.009,.66,arancio,COMUNE,false)
	_scaffale(Vector3(24.3,0,9.9),180)
	_scaffale(Vector3(29.38,0,11.80),180)
	bifase("cabinet",Vector3(33.83,0,11.74),180,Vector3(1.29,1.68,.64))
	_postazione_ricevimento()
	for i in 4:
		blocco(31.12+i*.49,.010,6.56,.27,.009,.065,arancio,COMUNE,false)
	grafica("receiving",Vector3(34.0,2.96,12.93),180,Vector2(1.76,.44))


func _occluder(p: Vector3, dim: Vector3) -> void:
	var volume := BoxOccluder3D.new()
	volume.size = dim
	var istanza := OccluderInstance3D.new()
	istanza.occluder = volume
	istanza.position = p
	L.add_child(istanza)


## Pezzo del catalogo Sector 7 con il retro appoggiato al muro in `p` (fronte verso +Z ruotato).
func _a_muro(nome: String, p: Vector3, yaw: float, ep: int, misura: float) -> Node3D:
	var n: Node3D = L.materiali_settore7.instantiate(nome,
			FINITURE_CATALOGO.Finitura.INTATTA if ep == PRIMA else FINITURE_CATALOGO.Finitura.DEGRADATA)
	L.add_child(n)
	L._strato(n, ep)
	n.rotation_degrees.y = yaw
	var limiti: AABB = L._aabb_locale(n)
	var fattore := misura / maxf(limiti.size.x, maxf(limiti.size.y, limiti.size.z))
	n.scale = Vector3.ONE * fattore
	var c := limiti.get_center()
	n.position = p - (Vector3(c.x, c.y, limiti.position.z) * fattore).rotated(Vector3.UP, deg_to_rad(yaw))
	return n


## Pezzo del catalogo Sector 7 appoggiato con la base in `p`.
func _appoggiato(nome: String, p: Vector3, yaw: float, ep: int, misura: float) -> Node3D:
	var n: Node3D = L.materiali_settore7.instantiate(nome,
			FINITURE_CATALOGO.Finitura.INTATTA if ep == PRIMA else FINITURE_CATALOGO.Finitura.DEGRADATA)
	L.add_child(n)
	L._strato(n, ep)
	n.rotation_degrees.y = yaw
	var limiti: AABB = L._aabb_locale(n)
	var fattore := misura / maxf(limiti.size.x, maxf(limiti.size.y, limiti.size.z))
	n.scale = Vector3.ONE * fattore
	var c := limiti.get_center()
	n.position = p - (Vector3(c.x, limiti.position.y, c.z) * fattore).rotated(Vector3.UP, deg_to_rad(yaw))
	return n


## Rettangoli che coprono `intero` lasciando scoperto `foro`.
func _intorno(intero: Rect2, foro: Rect2) -> Array[Rect2]:
	var pezzi: Array[Rect2] = []
	pezzi.append(Rect2(intero.position.x, intero.position.y, intero.size.x, foro.position.y - intero.position.y))
	pezzi.append(Rect2(intero.position.x, foro.end.y, intero.size.x, intero.end.y - foro.end.y))
	pezzi.append(Rect2(intero.position.x, foro.position.y, foro.position.x - intero.position.x, foro.size.y))
	pezzi.append(Rect2(foro.end.x, foro.position.y, intero.end.x - foro.end.x, foro.size.y))
	return pezzi.filter(func(r: Rect2): return r.size.x > .001 and r.size.y > .001)


func _crollata(lato: int, i: int, z: float) -> bool:
	for c: Array in CROLLI:
		if c[0] == lato and c[1] == i and is_equal_approx(c[2], z):
			return true
	return false


## La falda del Dopo è divisa in lastre che lasciano aperte le campate crollate.
func _falda_crollata(lato: int) -> void:
	var perno := Node3D.new()
	perno.position = Vector3(9.1 + lato * 13.75, 9.0, 0)
	perno.rotation.z = -.118 * lato
	L.add_child(perno)
	var tagli_z := [13.67, -50.63]
	var fori: Array[Rect2] = []
	for c: Array in CROLLI:
		if c[0] != lato:
			continue
		# Coordinata lungo la falda: 0 al colmo, positiva verso la gronda.
		var u0: float = c[1] * 5.5
		fori.append(Rect2(u0, c[2] - 4.0, 5.5, 8.0))
		tagli_z.append(c[2] + 4.0)
		tagli_z.append(c[2] - 4.0)
	tagli_z.sort()
	for k in tagli_z.size() - 1:
		var z0: float = tagli_z[k]
		var z1: float = tagli_z[k + 1]
		if z1 - z0 < .01:
			continue
		var zc := (z0 + z1) * .5
		var tagli_u := [0.0, 27.9]
		for f in fori:
			if zc > f.position.y and zc < f.end.y:
				tagli_u.append(f.position.x)
				tagli_u.append(f.end.x)
		tagli_u.sort()
		for j in tagli_u.size() - 1:
			var u0: float = tagli_u[j]
			var u1: float = tagli_u[j + 1]
			var uc := (u0 + u1) * .5
			var aperto := false
			for f in fori:
				if zc > f.position.y and zc < f.end.y and uc > f.position.x and uc < f.end.x:
					aperto = true
			if aperto or u1 - u0 < .01:
				continue
			var lastra := blocco(0, 0, 0, u1 - u0, .37, z1 - z0, acciaio, DOPO)
			lastra.reparent(perno, false)
			lastra.position = Vector3((uc - 13.95) * lato, 0, zc)
	for c: Array in CROLLI:
		var x: float = 9.1 + c[0] * (c[1] + .5) * 5.5
		var centro := Vector3(x, 0, c[2])
		var luce := SpotLight3D.new()
		luce.position = centro + Vector3.UP * 10.5
		luce.rotation_degrees.x = -90
		luce.light_color = Color("#dfe8d2")
		luce.light_energy = 3.2
		luce.spot_range = 14.0
		luce.spot_angle = 30.0
		luce.spot_attenuation = .7
		luce.shadow_enabled = true
		luce.distance_fade_enabled = true
		luce.distance_fade_begin = 30.0
		luce.distance_fade_shadow = 20.0
		luce.distance_fade_length = 6.0
		luce.layers = L._bit(DOPO)
		luce.light_cull_mask = L.L_COMUNE | L._bit(DOPO)
		L.add_child(luce)
		L.atmosfera_locale.fascio(centro + Vector3.UP * 3.6, Vector2(3.8, 7.0))
		prop("Vegetation_MossCushion_Mature", centro + Vector3(-.9, .01, .9), x * 9.0, 1.6, DOPO)
		prop("Vegetation_NeedleGrass_Mature", centro + Vector3(-.9, .01, .7), x * 5.0, 1.1, DOPO)
		prop("Vegetation_HangingVines_Mature", centro + Vector3(1.8, 6.6, 2.4), 0, 1.3, DOPO)
		prop("Vegetation_HangingVines_Mature", centro + Vector3(-2.0, 6.9, -3.1), 90, 1.1, DOPO)
		if centro.z > -40.0:
			L.metti("Interior_CeilingFallen_Damp", centro + Vector3(-.4, 0, .8), x * 7.0, Vector3.ONE * 1.4, DOPO)


func _timpano(z: float) -> void:
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	for verso in [1, -1]:
		var bordo := Vector3(-18.50 if verso == 1 else 36.65, 7.15, z)
		var altro := Vector3(36.65 if verso == 1 else -18.50, 7.15, z)
		superficie.add_vertex(bordo)
		superficie.add_vertex(altro)
		superficie.add_vertex(Vector3(9.1,10.59,z))
	superficie.generate_normals()
	var istanza := MeshInstance3D.new()
	istanza.mesh = superficie.commit()
	istanza.material_override = acciaio
	istanza.layers = L.L_COMUNE
	L.add_child(istanza)


func targa(testo: String, p: Vector3, yaw: float, dim: Vector2, ep := COMUNE) -> void:
	var n := blocco(p.x, p.y, p.z, dim.x, dim.y, .064, acciaio, ep, false)
	n.rotation_degrees.y = yaw
	var davanti := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw))
	var linee := testo.split("\n")
	var font := ThemeDB.fallback_font
	var lunghezza := 1.0
	for riga in linee:
		lunghezza = maxf(lunghezza, font.get_string_size(riga, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x)
	var scala := minf(dim.x * .84 / lunghezza, dim.y * .72 / (font.get_height(40) * linee.size()))
	insegna(testo, p + davanti * .036, yaw, scala / .60, Color("#eee5c9"), ep)


func modello(nome: String, p: Vector3, yaw: float, ep: int, scala := Vector3.ONE) -> Node3D:
	var percorso := MODELLI % [nome, "after" if ep == DOPO else "before"]
	if not scene.has(percorso):
		scene[percorso] = load(percorso)
	var n: Node3D = scene[percorso].instantiate()
	n.position = p
	n.rotation_degrees.y = yaw
	n.scale = scala
	L.add_child(n)
	L._strato(n, ep)
	if not preparate.has(percorso) and nome not in CON_ATLANTE:
		preparate[percorso] = true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var mesh := mi.mesh as ArrayMesh
			if mesh == null:
				continue
			for i in mesh.get_surface_count():
				var sorgente := mesh.surface_get_material(i) as StandardMaterial3D
				if sorgente:
					var m := _finitura(sorgente, ep, nome)
					if m != sorgente:
						mesh.surface_set_material(i, m)
				# Diffusori delle plafoniere: bianco freddo nel Prima, caldo e fioco nel Dopo
				# (nel modello erano menta e ambra).
				if nome == "luminaire" and sorgente and sorgente.emission_enabled:
					var lampada := sorgente.duplicate() as StandardMaterial3D
					lampada.albedo_color = Color("#f2f5ee") if ep == PRIMA else Color("#e9c79a")
					lampada.emission = Color("#eef6f0") if ep == PRIMA else Color("#ffcf96")
					lampada.emission_energy_multiplier = 2.2 if ep == PRIMA else .9
					mesh.surface_set_material(i, lampada)
	if nome == "cargo":
		_cassa_su_pallet(p,yaw,ep,scala)
	return n


## Modello appoggiato in `p` e adattato all'ingombro `misura` (metri), per i pezzi che
## servono in più misure (il cancello di lockdown). Una componente a zero segue le altre.
func pezzo(nome: String, p: Vector3, yaw: float, ep: int, misura: Vector3) -> Node3D:
	var n := modello(nome, p, yaw, ep)
	n.rotation_degrees.y = 0
	var limiti: AABB = L._aabb_locale(n)
	var fattore := Vector3.ONE
	var uniforme := 0.0
	for i in 3:
		if misura[i] > 0.0 and limiti.size[i] > .0001:
			fattore[i] = misura[i] / limiti.size[i]
			uniforme = maxf(uniforme, fattore[i])
	for i in 3:
		if misura[i] <= 0.0:
			fattore[i] = uniforme if uniforme > 0.0 else 1.0
	n.rotation_degrees.y = yaw
	n.scale = fattore
	var c := limiti.get_center()
	n.position = p - (Vector3(c.x, limiti.position.y, c.z) * fattore).rotated(Vector3.UP, deg_to_rad(yaw))
	return n


## Finiture fotografiche dei modelli geometrici di Produzione/Deposito/modelli.py (senza UV): il colore
## della vernice resta quello del modello, la superficie diventa una foto triplanare. Lamiera ondulata
## per tamponamenti e coperture, lamelle per le serrande, lamiera piena per il resto; anni dopo,
## ruggine e vernice scrostata.
func _finitura(base: StandardMaterial3D, ep: int, pezzo := "") -> StandardMaterial3D:
	var nome := base.resource_name.to_lower()
	var legname := "pallet pine" in nome
	var calcestruzzo := "concrete" in nome
	var laminato := "worktop laminate" in nome
	var lamiera := base.metallic > .28 or "enamel" in nome or "oxide" in nome
	if not legname and not calcestruzzo and not laminato and not (lamiera and not base.emission_enabled):
		return base
	var m := base.duplicate() as StandardMaterial3D
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 6.0
	m.normal_enabled = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var dopo := ep == DOPO
	var id := ""
	var cartella := FOTO
	var metri := 1.2
	if legname:
		m.normal_texture = preload("res://Game/Atmosfera/texture_prima/OldTimber_Normal.png")
		m.normal_scale = .5
		m.uv1_scale = Vector3(.86,1.18,.86)
		m.albedo_texture = preload("res://Game/Atmosfera/texture_prima/OldTimber_BaseColor.jpg")
		m.albedo_color = m.albedo_color.lerp(Color.WHITE, .46 if ep == PRIMA else .28)
		return m
	elif laminato:
		id = "painted_plaster_wall"
		metri = 1.0
		m.roughness = .59 if dopo else .5
	elif calcestruzzo:
		id = "concrete_floor_damaged_01" if dopo else "concrete_wall_008"
		metri = 2.4
	elif pezzo in ["wall", "roof_bay", "roof_truss", "dado"]:
		# Il modello ha già le onde della lamiera: una texture ondulata sopra fa moiré sotto il PSX.
		id = "rusty_painted_metal" if dopo else "metal_plate_02"
		cartella = FOTO_TORRE
		metri = 2.4
	elif pezzo in ["shutter", "reserve_hatch"]:
		id = "rusty_metal_shutter" if dopo else "painted_metal_shutter"
		metri = 1.6
	else:
		id = "rusty_painted_metal" if dopo else "metal_plate_02"
		cartella = FOTO_TORRE
		metri = 1.0
	var sorgente := cartella % [id, id]
	m.albedo_texture = load(sorgente + "diff.jpg")
	m.normal_texture = load(sorgente + "nor_gl.jpg")
	m.roughness_texture = load(sorgente + "rough.jpg")
	m.roughness = 1.0
	m.normal_scale = 1.0
	m.uv1_scale = Vector3.ONE / metri
	# Il colore della foto si somma a quello della vernice: le texture già colorate (ruggine, lamelle)
	# lasciano passare più del loro colore.
	var schiarito := .45 if id == "painted_metal_shutter" else .3
	m.albedo_color = m.albedo_color.lerp(Color.WHITE, schiarito)
	# Lamiere opache: niente riflessi a onde sulle coperture e sui tamponamenti.
	m.metallic = minf(m.metallic, .3)
	m.roughness = 1.0
	m.roughness_texture = null if pezzo in ["wall", "roof_bay", "roof_truss", "dado"] else m.roughness_texture
	if dopo:
		# La ruggine della foto è già carica: la vernice sotto si spegne e si scurisce.
		m.albedo_color = Color.from_hsv(m.albedo_color.h, m.albedo_color.s * .55, m.albedo_color.v * .72)
	return m


## Collisione che ferma il movimento ma non i colpi né la vista: scaffali, gabbie,
## ringhiere, carrelli, recinzioni e cancelli a rete.
func trasparente(corpo: StaticBody3D) -> StaticBody3D:
	corpo.set_meta("trasparente", true)
	return corpo


func bifase(nome: String, p: Vector3, yaw: float, dimensioni: Vector3, scala := Vector3.ONE) -> void:
	for ep in [PRIMA, DOPO]:
		var n := modello(nome, p, yaw, ep, scala)
		if nome in ["wall", "rack", "cargo", "luminaire", "dado", "portal", "deck", "dock", "cage", "raceway", "service_box"]:
			n.set_meta("architettura", true)
	if dimensioni != Vector3.ZERO:
		var volume := blocco(p.x, p.y + dimensioni.y * .5, p.z,
				dimensioni.x, dimensioni.y, dimensioni.z, null)
		volume.rotation_degrees.y = yaw
		if nome in ["rack", "cage", "forklift"]:
			trasparente(volume)


func blocco(x: float, y: float, z: float, w: float, h: float, d: float,
		mat: Material, ep := COMUNE, solido := true) -> StaticBody3D:
	# Le marcature dipinte a filo pavimento sfarfallerebbero con la soletta (z-fighting):
	# si staccano di almeno 1,5 cm dal piano di calpestio.
	if not solido and h < .03 and absf(y) < .03:
		y = maxf(y, .015 + h * .5)
	var nodo: StaticBody3D = L.blocco(Vector3(x, y, z), Vector3(w, h, d), mat, ep, solido)
	if ep == COMUNE and mat and gemelli.has(mat):
		var prima := nodo.get_child(0) as MeshInstance3D
		prima.layers = L._bit(PRIMA)
		var dopo := MeshInstance3D.new()
		dopo.mesh = prima.mesh
		dopo.material_override = gemelli[mat]
		dopo.layers = L._bit(DOPO)
		nodo.add_child(dopo)
		nodo.move_child(dopo, 1)
	if not solido:
		nodo.set_meta("accorpabile", true)
	return nodo


func insegna(testo: String, p: Vector3, rot: float, scala: float, colore: Color, ep := COMUNE) -> Label3D:
	var t := Label3D.new()
	t.text = testo
	t.font_size = 40
	t.pixel_size = scala * .60
	t.modulate = colore
	t.outline_size = 0
	# Le scritte restano leggibili anche al buio, come le targhe smaltate.
	t.shaded = false
	t.double_sided = false
	t.position = p
	t.rotation_degrees.y = rot
	t.layers = L._bit(ep)
	L.add_child(t)
	SCRITTE.dopo(t, "stampa")
	return t


func lampadina(colore: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = L._mat(colore, .39)
	m.emission_enabled = true
	m.emission = colore
	m.emission_energy_multiplier = .72
	return m


## Plafoniera con la sua luce. Nel Dopo, anni dopo, quasi tutte le plafoniere del capannone sono morte:
## ne resta accesa una su quattro (le altre restano appese, spente); quelle piccole degli uffici e
## dei locali tecnici una su due; quelle messe apposta nel Dopo (emergenze, richiami) tutte.
## luci_deposito.gd regola intensità, ombre e sfarfallio.
func fixture(p: Vector3, m: StandardMaterial3D, energia: float, distanza: float, ep := COMUNE) -> void:
	var sala := p.y > 4.6
	var dado := int(absf(p.x * 7.31 + p.z * 3.17 + p.y * 11.0)) % 4
	var viva_dopo := ep == DOPO or (dado == 0 if sala else dado < 2)
	if ep != DOPO:
		modello("luminaire", p, 0, PRIMA).set_meta("architettura", true)
	if ep != PRIMA:
		var dopo := modello("luminaire", p, 0, DOPO)
		dopo.set_meta("architettura", true)
		if not viva_dopo:
			_spegni_lampada(dopo)
	# Le plafoniere della sala illuminano verso il basso (faretti): niente luce né ombre a onde sul tetto.
	var l: Light3D
	if sala:
		var faro := SpotLight3D.new()
		faro.rotation_degrees.x = -90
		faro.spot_range = distanza * 1.15
		faro.spot_angle = 76.0
		faro.spot_angle_attenuation = .7
		faro.spot_attenuation = .9
		l = faro
	else:
		var lampada := OmniLight3D.new()
		lampada.omni_range = distanza
		lampada.omni_attenuation = 1.3
		l = lampada
	l.position = p + Vector3.DOWN * .18
	l.light_color = m.albedo_color
	l.light_energy = energia
	l.layers = L._bit(ep)
	l.light_cull_mask = L.L_COMUNE | L._bit(ep) if ep != COMUNE else 7
	l.set_meta("plafoniera", ep)
	l.set_meta("energia", energia)
	l.set_meta("sala", sala)
	l.set_meta("viva_dopo", viva_dopo)
	if not viva_dopo and ep == DOPO:
		l.visible = false
	L.add_child(l)


## Lampada morta: la stessa mesh con il diffusore spento (una copia per mesh, così l'accorpamento
## dei modelli la tiene separata da quelle accese).
var _spente := {}
func _spegni_lampada(radice: Node3D) -> void:
	for mi: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		if not _spente.has(mi.mesh):
			var copia := mi.mesh.duplicate() as ArrayMesh
			for i in copia.get_surface_count():
				var mat := copia.surface_get_material(i) as StandardMaterial3D
				if mat and mat.emission_enabled:
					var morta := mat.duplicate() as StandardMaterial3D
					morta.emission_enabled = false
					morta.albedo_color = Color("#4b4a44")
					morta.roughness = .7
					copia.surface_set_material(i, morta)
			_spente[mi.mesh] = copia
		mi.mesh = _spente[mi.mesh]


func asta(da: Vector3, a: Vector3, spessore: float, m: Material, ep := COMUNE) -> StaticBody3D:
	var nodo := blocco((da.x + a.x) * .5, (da.y + a.y) * .5, (da.z + a.z) * .5,
			spessore, spessore, da.distance_to(a), m, ep, false)
	var alto := Vector3.FORWARD if absf((a - da).normalized().y) > .98 else Vector3.UP
	nodo.look_at(L.to_global(a), alto)
	return nodo


func paletto(p: Vector3, ep := COMUNE) -> void:
	blocco(p.x, p.y + .40, p.z, .082, .8, .082, acciaio, ep, false)
	# Piastra di base a filo del piano su cui poggia il montante.
	blocco(p.x, p.y + .022, p.z, .14, .044, .14, acciaio, ep, false)


func ringhiera(x: float, y: float, za: float, zb: float, ep: int) -> void:
	_ringhiera_tratto(Vector3(x,y,za),Vector3(x,y,zb),ep)


func _ringhiera_tratto(da: Vector3, a: Vector3, ep: int) -> void:
	var lunghezza := da.distance_to(a)
	var intervalli := ceili(lunghezza / 1.8)
	for j in intervalli + 1:
		paletto(da.lerp(a,j / float(intervalli)),ep)
	asta(da + Vector3.UP * .83,a + Vector3.UP * .83,.067,acciaio,ep)
	asta(da + Vector3.UP * .41,a + Vector3.UP * .41,.033,acciaio,ep)
	var volume: StaticBody3D = trasparente(L.blocco(da.lerp(a,.5) + Vector3.UP * .44,
			Vector3(.085,.87,lunghezza),null,ep))
	volume.look_at(L.to_global(a + Vector3.UP * .44),Vector3.UP)


func ringhiera_rampa(x: float, za: float, zb: float, h: float) -> void:
	for j in 4:
		var t := j / 3.0
		paletto(Vector3(x, lerpf(h, 0, t), lerpf(za, zb, t)))
	asta(Vector3(x, h + .83, za), Vector3(x, .83, zb), .065, acciaio)
	var p := Vector3(x, h + .45, za)
	var q := Vector3(x, .45, zb)
	var solido: StaticBody3D = trasparente(L.blocco(p.lerp(q, .5), Vector3(.08, .75, p.distance_to(q)), null))
	solido.look_at(L.to_global(q), Vector3.UP)


func _fascia(x: float, z: float, larghezza: float) -> void:
	blocco(x + larghezza * .5, .56, z, larghezza, .23, .028, arancio, COMUNE, false)
	blocco(x + larghezza * .5, .41, z, larghezza, .07, .025, acciaio, COMUNE, false)


func cassa(p: Vector3, dim: Vector3, ep: int, solido: bool) -> void:
	var scala := dim / Vector3(1.43, 1.07, 1.13)
	if ep == COMUNE:
		bifase("cargo", p, 0, dim if solido else Vector3.ZERO, scala)
	else:
		modello("cargo", p, 0, ep, scala)
		if solido:
			L.blocco(p + Vector3.UP * dim.y * .5, dim, null, ep)


func prop(nome: String, p: Vector3, yaw: float, s: float, ep: int) -> void:
	L.metti(nome, p, yaw, Vector3.ONE * s, ep)


func pannello(p: Vector3) -> MeshInstance3D:
	for ep in [PRIMA, DOPO]:
		modello("console", p, 0, ep)
	for x in [-.21,.21]:
		blocco(p.x+x,p.y-.311,p.z,.105,.073,.21,acciaio,COMUNE,false)
	blocco(p.x, p.y, p.z, .67, .55, .27, null)
	var spia := blocco(p.x, p.y + .10, p.z + .256, .27, .036, .012,
			lampadina(Color("#bf693a")), PRIMA, false)
	return spia.get_child(0) as MeshInstance3D


func registratore(p: Vector3) -> void:
	modello("recorder", p, 0, DOPO)



## Superficie di una texture del kit (prefisso) come prima; i cementi della terrazza (Prima_JdConcrete,
## Dopo_JdConcreteAged) diventano le superfici fotografiche del deposito, con la tinta smorzata.
func tessitura(prefisso: String, tinta: Color, metri: float, ruvido: float,
		formato_normali := ".jpg") -> Material:
	var grigio := Color.from_hsv(0, 0, tinta.get_luminance() * 1.1)
	if prefisso.ends_with("Prima_JdConcrete"):
		return _vissuta("concrete_wall_008", tinta.lerp(grigio, .75).lightened(.15), metri * .8, PRIMA)
	if prefisso.ends_with("Dopo_JdConcreteAged"):
		return _vissuta("concrete_floor_damaged_01", tinta.lerp(grigio, .75), metri * .8, DOPO)
	var m: StandardMaterial3D = L._mat(tinta, ruvido)
	m.albedo_texture = load(prefisso + "_BaseColor.jpg")
	m.normal_texture = load(prefisso + "_Normal" + formato_normali)
	m.normal_enabled = true
	m.normal_scale = .63
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metri
	return m


func _tracce() -> void:
	var zincato: StandardMaterial3D = L._mat(Color("#6c7772"), .59, .28)
	var carta: StandardMaterial3D = L._mat(Color("#b5a780"), .97)
	var asfalto := _vissuta("concrete_floor_damaged_01", Color("#4a4a44"), 3.0, DOPO)
	# Canalette e giunti sottili spezzano la soletta senza alterare la collisione.
	for x in [-14.4, -1.8, 7.7, 16.9]:
		blocco(x, .011, -13.9, .055, .017, 20.9, gomma, COMUNE, false)
	for z in [-5.9, 3.1, -23.85]:
		var x := -4.8 if z > -6 else 1.25
		blocco(x, .013, z, 3.75, .022, .31, gomma, COMUNE, false)
		for i in 24:
			blocco(x - 1.80 + i * .154, .028, z, .038, .022, .29, zincato, COMUNE, false)
	for i in 4:
		var x := 1.8 + 3.42 * i
		var z := -9.65 - (i * 2.13)
		var pezza := blocco(x, .010, z, 2.1 + .19 * i, .008, .65 + .27 * i, asfalto, DOPO, false)
		pezza.rotation.y = .11 * (i - 2)
	# Fascia bicolore e impianto elettrico leggibile dall'ingresso.
	for x in [-14.85, 4.5, 14.4]:
		var w := 6.5 if x == -14.85 else 8.2
		blocco(x, .92, -6.464, w, .176, .022, verde, COMUNE, false)
		blocco(x, .75, -6.464, w, .055, .020, arancio, COMUNE, false)
	asta(Vector3(-4.4, 3.28, -6.38), Vector3(16.8, 3.28, -6.38), .076, zincato)
	for x in [-3.8, 3.8, 12.7, 16.7]:
		asta(Vector3(x, 1.82, -6.38), Vector3(x, 3.27, -6.38), .073, acciaio)
		for ep in [PRIMA, DOPO]:
			_a_muro("conduit_junction", Vector3(x, 1.73, -6.475), 0, ep, .42)
		fixture(Vector3(x, 3.69, -6.26), luce_calda, .44, 5.2)
	for p in [Vector3(9.2, 0, -3.65), Vector3(13.5, 0, -2.85), Vector3(16.3, 0, -5.25),
			Vector3(1.4, 0, -23.5), Vector3(-15.65, 0, -22.75)]:
		var foglia := -35.0 if p.x > 11 else 30.0
		prop("Vegetation_SwordFern_Mature", p, foglia, .88, DOPO)
	for i in 4:
		accessorio("trashbag", Vector3(16.57 - i * .35, .006, -21.4 - i * .62), .39 + i * .039, 27 * i, DOPO)
	prop("Vegetation_HangingVines_Mature",Vector3(8.91,1.15,-6.31),0,.62,DOPO)
	prop("Vegetation_HangingVines_Mature",Vector3(14.96,1.48,-6.30),0,.56,DOPO)
	# Manutenzione e cabina raccontano due usi diversi dello stesso spazio.
	for ep in [PRIMA,DOPO]:
		_scansione("steel_frame_shelves_01",Vector3(-16.63,0,-15.09),90,Vector3(2.55,2.04,.60),ep)
		_scansione("plastic_crate_01", Vector3(-16.25,0,-13.21),11,Vector3(.47,.30,.41),ep)
	trasparente(L.blocco(Vector3(-16.63,1.02,-15.09),Vector3(.62,2.04,2.55),null))
	accessorio("plastic_crate_01",Vector3(-16.63,.110,-15.79),.47,88,PRIMA)
	accessorio("metal_jerrycan",Vector3(-16.65,.592,-15.58),.39,-9,PRIMA)
	accessorio("metal_tool_chest",Vector3(-16.61,.592,-14.46),.43,86,PRIMA)
	accessorio("binder_notebook",Vector3(-16.62,1.075,-15.04),.34,104,PRIMA)
	accessorio("plastic_crate_01",Vector3(-16.63,.110,-15.82),.41,97,DOPO)
	accessorio("old_gas_mask",Vector3(-16.07,0,-14.75),.23,-49,DOPO,true)
	blocco(-9.20,1.57,-24.245,2.10,.77,.11,acciaio,COMUNE,false)
	blocco(-9.20,1.57,-24.197,2.03,.683,.019,gomma,COMUNE,false)
	for x in [-10.25,-8.15]:
		blocco(x,1.57,-24.17,.036,.775,.055,acciaio,COMUNE,false)
	for y in [1.186,1.953]:
		blocco(-9.20,y,-24.17,2.12,.036,.055,acciaio,COMUNE,false)
	for i in 2:
		var x := -9.34 + i*.45
		var foglio := blocco(x,1.56-.08*i,-24.171,.242,.326,.007,carta,COMUNE,false)
		foglio.rotation.z = .06-.12*i
		blocco(x,1.70-.08*i,-24.163,.025,.023,.012,acciaio,COMUNE,false)
	for i in 4:
		var carta_caduta := blocco(-10.12 + .53 * i, .016, -21.45 - .45 * (i % 2),
				.21, .009, .30, carta, DOPO, false)
		carta_caduta.rotation.y = .47 * i
	# Radio da campo appoggiata su una mensola a muro della cabina.
	blocco(-10.93, .905, -22.34, .16, .03, .38, acciaio, DOPO, false)
	_appoggiato("field_radio", Vector3(-10.92, .92, -22.34), 90, DOPO, .34)


## Scala l'asset in funzione dell'ingombro effettivo, poi appoggia il punto più basso.
func accessorio(nome: String, p: Vector3, lato: float, yaw: float, ep: int, evidenzia_appoggio := false) -> void:
	var item: Node3D = L.ph(nome, p, yaw, ep)
	var limiti: AABB = L._aabb_locale(item)
	var misura := maxf(limiti.size.x, maxf(limiti.size.y, limiti.size.z))
	if misura <= .0001:
		return
	var fattore := lato / misura
	item.scale = Vector3.ONE * fattore
	var centro := limiti.get_center()
	var base := Vector3(centro.x, limiti.position.y, centro.z)
	item.position = p - base.rotated(Vector3.UP, deg_to_rad(yaw)) * fattore
	item.set_meta("architettura", true)
	if evidenzia_appoggio:
		_appoggio(p,Vector2(limiti.size.x,limiti.size.z)*fattore,yaw,ep)


func _appoggio(p: Vector3, dim: Vector2, yaw: float, ep: int) -> MeshInstance3D:
	if ombra_contatto == null:
		ombra_contatto = ShaderMaterial.new()
		ombra_contatto.shader = preload("res://Game/Deposito/appoggio.gdshader")
	var ombra := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = dim * 1.18
	ombra.mesh = piano
	ombra.material_override = ombra_contatto
	ombra.position = p + Vector3.UP * .008
	ombra.rotation_degrees.y = yaw
	ombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ombra.layers = L._bit(ep)
	L.add_child(ombra)
	return ombra


func _compatta_dettagli() -> void:
	var gruppi := {}
	for nodo in L.get_children():
		if not nodo.has_meta("accorpabile") or nodo.get_child_count() < 1 or nodo.get_child_count() > 2:
			continue
		var facce := nodo.get_children()
		if facce.any(func(f: Node) -> bool: return not (f is MeshInstance3D and (f as MeshInstance3D).mesh is BoxMesh)):
			continue
		for f: Node in facce:
			var mi := f as MeshInstance3D
			var scatola := mi.mesh as BoxMesh
			var posa: Transform3D = nodo.transform * mi.transform
			var cella := Vector2i(floori(posa.origin.x / 16), floori(posa.origin.z / 16))
			var chiave := [mi.layers, mi.material_override.get_instance_id(), mi.cast_shadow, cella]
			if not gruppi.has(chiave):
				gruppi[chiave] = {"mat": mi.material_override, "nodi": [], "pose": []}
			var gruppo: Dictionary = gruppi[chiave]
			if not nodo in gruppo.nodi:
				gruppo.nodi.append(nodo)
			gruppo.pose.append(Transform3D(posa.basis * Basis.from_scale(scatola.size), posa.origin))
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE
	# Un blocco a due facce sta in due gruppi: si accorpa solo se si accorpano entrambi.
	var restano := {}
	for chiave: Array in gruppi:
		if gruppi[chiave].nodi.size() < 3:
			for n: Node in gruppi[chiave].nodi:
				restano[n] = true
	var da_liberare := {}
	for chiave: Array in gruppi:
		var gruppo: Dictionary = gruppi[chiave]
		var resta: bool = gruppo.nodi.size() < 3
		for n in gruppo.nodi:
			resta = resta or restano.has(n)
		if resta:
			continue
		var lotto := MultiMesh.new()
		lotto.transform_format = MultiMesh.TRANSFORM_3D
		lotto.mesh = cubo
		lotto.instance_count = gruppo.pose.size()
		for i in gruppo.pose.size():
			lotto.set_instance_transform(i, gruppo.pose[i])
		var istanza := MultiMeshInstance3D.new()
		istanza.multimesh = lotto
		istanza.material_override = gruppo.mat
		istanza.layers = chiave[0]
		istanza.cast_shadow = chiave[2]
		L.add_child(istanza)
		for n in gruppo.nodi:
			da_liberare[n] = true
	for n in da_liberare:
		(n as Node).free()


func _compatta_modelli() -> void:
	var gruppi := {}
	var radici: Array[Node3D] = []
	for n: Node3D in L.get_children().filter(func(child): return child.has_meta("architettura")):
		var parti := n.find_children("*", "MeshInstance3D", true, false)
		for mi: MeshInstance3D in parti:
			var posa: Transform3D = L.global_transform.affine_inverse() * mi.global_transform
			var cella := Vector2i(floori(posa.origin.x / 16), floori(posa.origin.z / 16))
			var chiave := [mi.layers, mi.mesh.get_instance_id(), cella]
			if not gruppi.has(chiave):
				gruppi[chiave] = {"mesh": mi.mesh, "pose": []}
			gruppi[chiave].pose.append(posa)
		radici.append(n)
	for chiave: Array in gruppi:
		var lotto := MultiMesh.new()
		lotto.transform_format = MultiMesh.TRANSFORM_3D
		lotto.mesh = gruppi[chiave].mesh
		var pose: Array = gruppi[chiave].pose
		lotto.instance_count = pose.size()
		for i in pose.size():
			lotto.set_instance_transform(i, pose[i])
		var istanza := MultiMeshInstance3D.new()
		istanza.multimesh = lotto
		istanza.layers = chiave[0]
		istanza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		L.add_child(istanza)
	for n in radici:
		n.free()


func _rivestimento(x: float, z: float, larghezza: float) -> void:
	var pezzi := ceili(larghezza / 6.0)
	var passo := larghezza / pezzi
	for i in pezzi:
		var p := Vector3(x - larghezza * .5 + (i + .5) * passo, 0, z)
		bifase("dado", p, 0, Vector3.ZERO, Vector3(passo / 6.0, 1, 1))


func _scala(inizio: Vector3, cima: Vector3, larghezza: float, yaw: float, ep: int) -> void:
	L.rampa(inizio, cima, larghezza, ep)
	var sviluppo := Vector2(cima.x - inizio.x, cima.z - inizio.z).length()
	var scala := Vector3(larghezza / 3.5, 1, sviluppo / 3.55)
	if ep == COMUNE:
		bifase("stair", inizio, yaw, Vector3.ZERO, scala)
	else:
		modello("stair", inizio, yaw, ep, scala)


func _piattaforma(p: Vector3, larghezza: float, lunghezza: float, ep: int) -> void:
	L.blocco(p - Vector3.UP * .14, Vector3(larghezza,.28,lunghezza), null, ep)
	var numero := ceili(lunghezza / 2.1)
	var passo := lunghezza / numero
	for i in numero:
		var centro := p + Vector3(0,0,-lunghezza * .5 + (i + .5) * passo)
		var scala := Vector3(larghezza / 3.35,1,passo * .5)
		if ep == COMUNE:
			bifase("deck", centro, 0, Vector3.ZERO, scala)
		else:
			modello("deck", centro, 0, ep, scala)


func _scaffale(origine: Vector3, yaw: float) -> void:
	bifase("rack", origine, yaw, Vector3(3.05,3.6,1.13))
	var inventario := ["cardboard_box_01","plastic_crate_01","metal_jerrycan",
			"metal_tool_chest","cement_bag","cardboard_box_01","wooden_military_crate"]
	var seme := roundi(origine.z * 17.0 + origine.x * 11.0)
	for ripiano in 3:
		var y: float = [.3345,1.3545,2.4945][ripiano]
		for i in 3:
			var indice := posmod(seme + ripiano * 3 + i * 2,inventario.size())
			var cella := posmod(seme + ripiano * 7 + i * 3,11)
			var x := -.96 + i * .92 + (float(cella) - 5.0) * .028
			var p := Vector3(x,y,.015).rotated(Vector3.UP,deg_to_rad(yaw)) + origine
			var grandezza := .52 + .028 * cella
			var nome: String = inventario[indice]
			var rotazione := yaw + (cella - 5) * 3.0
			if cella != 0:
				accessorio(nome,p,grandezza,rotazione,PRIMA)
			if cella > 3 and (ripiano != 2 or cella > 5):
				var dopo := p + Vector3(.03,0,.056).rotated(Vector3.UP,deg_to_rad(yaw))
				accessorio(nome,dopo,grandezza,rotazione + 13.0,DOPO)


func _cornice_cabina() -> void:
	for z in [-23.76,-22.35,-20.86]:
		blocco(-6.764,1.785,z,.098,1.46,.083,acciaio,COMUNE,false)
	for y in [1.066,2.48]:
		blocco(-6.76,y,-22.31,.12,.074,2.98,acciaio,COMUNE,false)
	blocco(-6.83,1.024,-22.31,.38,.036,3.03,acciaio,COMUNE,false)


func grafica(nome: String, p: Vector3, yaw: float, misura: Vector2, ep := COMUNE, piano := false) -> void:
	if not grafiche.has(nome):
		var texture := load("res://Game/Deposito/segnaletica/%s.png" % nome) as Texture2D
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = texture
		mat.roughness = .78
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = .38
		# Smalto chiaro: un filo di emissione tiene leggibile il cartello nelle zone buie.
		mat.emission_enabled = true
		mat.emission_texture = texture
		mat.emission = Color.WHITE
		mat.emission_energy_multiplier = .32
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		grafiche[nome] = mat
	var faccia := QuadMesh.new()
	faccia.size = misura
	var n := MeshInstance3D.new()
	n.mesh = faccia
	n.material_override = grafiche[nome]
	n.position = p
	n.rotation_degrees = Vector3(-90 if piano else 0,yaw,0)
	n.layers = L._bit(ep)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	L.add_child(n)


## Il pallet mantiene gli ingombri della scena. Il corpo in legno usa la
## geometria e il materiale fotografico della libreria del progetto.
func _cassa_su_pallet(p: Vector3, yaw: float, ep: int, scala: Vector3) -> void:
	var item: Node3D = L.ph("wooden_military_crate", p, yaw, ep)
	var box: AABB = L._aabb_locale(item)
	var fattore := Vector3(1.29,.900,1.01) * scala / box.size
	var centro := box.get_center()
	var base := Vector3(centro.x,box.position.y,centro.z)
	item.scale = fattore
	item.position = p + Vector3.UP * (.151 * scala.y) - (base * fattore).rotated(Vector3.UP,deg_to_rad(yaw))
	item.set_meta("architettura", true)


func _vetro_rotto() -> void:
	var bordo := [Vector2(-23.76,2.28),Vector2(-23.54,1.57),Vector2(-23.24,1.35),Vector2(-22.98,1.48),
			Vector2(-22.62,1.14),Vector2(-22.31,1.28),Vector2(-21.88,1.065)]
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(bordo.size() - 1):
		var a: Vector2 = bordo[i]
		var b: Vector2 = bordo[i+1]
		mesh.add_vertex(Vector3(-6.875,1.063,a.x))
		mesh.add_vertex(Vector3(-6.875,a.y,a.x))
		mesh.add_vertex(Vector3(-6.875,b.y,b.x))
		mesh.add_vertex(Vector3(-6.875,1.063,a.x))
		mesh.add_vertex(Vector3(-6.875,b.y,b.x))
		mesh.add_vertex(Vector3(-6.875,1.063,b.x))
	mesh.generate_normals()
	var istanza := MeshInstance3D.new()
	istanza.mesh = mesh.commit()
	istanza.material_override = vetro
	istanza.layers = L.L_EPOCA[DOPO]
	istanza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	L.add_child(istanza)


func _scansione(nome: String, punto: Vector3, yaw: float, misura: Vector3, ep: int) -> void:
	var item: Node3D = L.ph(nome,punto,yaw,ep)
	var limiti: AABB = L._aabb_locale(item)
	var fattore := misura / limiti.size
	var c := limiti.get_center()
	var base := Vector3(c.x,limiti.position.y,c.z)
	item.scale = fattore
	item.position = punto - (base*fattore).rotated(Vector3.UP,deg_to_rad(yaw))
	item.set_meta("architettura",true)


func _sedia(punto: Vector3, yaw: float, ep: int) -> void:
	var item: Node3D = L.metti("Interior_SwivelChair_Damp",punto,yaw,Vector3.ONE,ep)
	var limiti: AABB = L._aabb_locale(item)
	var c := limiti.get_center()
	item.position = punto - Vector3(c.x,limiti.position.y,c.z).rotated(Vector3.UP,deg_to_rad(yaw))
	if ep == PRIMA:
		for mi: MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
			for i in mi.mesh.get_surface_count():
				var materiale := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if materiale and materiale.resource_name.begins_with("Leaf"):
					mi.set_surface_override_material(i, preload("res://Game/Atmosfera/materiali_prima.gd").nascosto())
				elif materiale and "Fabric" in materiale.resource_name:
					var tessuto := materiale.duplicate() as StandardMaterial3D
					tessuto.albedo_texture = preload("res://Game/Atmosfera/texture_prima/DampFabric_BaseColor.jpg")
					tessuto.normal_texture = preload("res://Game/Atmosfera/texture_prima/DampFabric_Normal.png")
					tessuto.normal_enabled = true
					tessuto.normal_scale = .30
					tessuto.albedo_color = Color("#a0a9af")
					mi.set_surface_override_material(i,tessuto)
	_appoggio(punto,Vector2(limiti.size.x,limiti.size.z),yaw,ep)
	var urto: StaticBody3D = trasparente(L.blocco(punto+Vector3.UP*.36,Vector3(.54,.72,.50),null,ep))
	urto.rotation_degrees.y = yaw


func _impianti() -> void:
	for z in [-29.50,-35.50,-41.50,-47.40]:
		var lunghezza := .92 if z < -45 else 1.0
		bifase("raceway",Vector3(-12.011,2.68,z),90,Vector3.ZERO,Vector3(lunghezza,1,1))
		bifase("dado",Vector3(-12.011,0,z),90,Vector3.ZERO,Vector3(lunghezza,1,1))
	bifase("service_box",Vector3(-11.885,1.57,-39.0),90,Vector3.ZERO)
	asta(Vector3(-11.979,2.64,-39.0),Vector3(-11.979,1.94,-39.0),.081,acciaio)
	for x in [-2.9,3.1,9.1,15.1]:
		bifase("raceway",Vector3(x,2.88,-6.43),0,Vector3.ZERO)
	bifase("raceway",Vector3(20.88,2.88,-6.43),0,Vector3.ZERO,Vector3(.926,1,1))
	bifase("raceway",Vector3(26.53,3.929,-6.438),0,Vector3.ZERO,Vector3(.952,1,1))
	bifase("raceway",Vector3(32.47,3.36,-6.43),0,Vector3.ZERO,Vector3(1.015,1,1))
	for x in [23.67,29.39]:
		asta(Vector3(x,3.36 if x > 29 else 2.88,-6.31),Vector3(x,3.929,-6.31),.077,acciaio)
	for x in [4.32,14.23,30.01]:
		bifase("service_box",Vector3(x,1.41,-6.32),0,Vector3.ZERO)
		asta(Vector3(x,1.84,-6.41),Vector3(x,3.35 if x > 29 else 2.87,-6.41),.079,acciaio)
	# Canalina e cassetta a lato della porta del deposito M4.
	bifase("raceway",Vector3(-10.8,2.72,-20.313),0,Vector3.ZERO,Vector3(.45,1,1))
	bifase("service_box",Vector3(-10.6,1.73,-20.195),0,Vector3.ZERO)
	asta(Vector3(-10.6,2.16,-20.27),Vector3(-10.6,2.72,-20.27),.073,acciaio)


func _postazione_ricevimento() -> void:
	var tavolo := Vector3(31.88,0,8.58)
	for e in [PRIMA,DOPO]:
		_scansione("metal_office_desk",tavolo,0,Vector3(1.82,.874,.76),e)
	_appoggio(tavolo,Vector2(1.82,.76),0,COMUNE)
	blocco(tavolo.x,.437,tavolo.z,1.82,.874,.76,null)
	blocco(31.88,.882,8.31,.385,.015,.27,legno,PRIMA,false)
	grafica("manifest",Vector3(31.88,.895,8.31),0,Vector2(.358,.257),PRIMA,true)
	blocco(31.88,.902,8.20,.14,.023,.035,acciaio,PRIMA,false)
	accessorio("clipboard",Vector3(31.88,.874,8.31),.33,14,DOPO)
	accessorio("binder_notebook",Vector3(31.30,.874,8.70),.31,17,PRIMA)
	_sedia(Vector3(30.45,0,7.85),-22,PRIMA)
	_sedia(Vector3(30.11,0,8.49),103,DOPO)
	accessorio("metal_tool_chest",Vector3(32.53,.874,8.55),.31,-8,DOPO)
	asta(Vector3(31.65,3.69,8.59),Vector3(31.88,3.69,8.82),.05,acciaio)
	asta(Vector3(31.88,3.69,8.82),Vector3(31.88,2.93,8.82),.045,acciaio)
	targa("R / RECEIVING DESK",Vector3(31.88,2.77,8.82),-135,Vector2(1.43,.35))
	asta(Vector3(31.65,6.14,8.59),Vector3(31.65,3.08,8.59),.043,acciaio)
	fixture(Vector3(31.65,3.06,8.59),luce_fredda,1.31,6.5,PRIMA)
	fixture(Vector3(31.65,3.06,8.59),luce_calda,.78,6.5,DOPO)
