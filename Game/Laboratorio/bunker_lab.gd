extends "res://Game/Settore7/bunker_epoche.gd"
## Il bunker del Lab A-07 per la Fase 5. Riusa il bunker del prototipo (Game/Settore7/bunker_epoche.gd:
## camera stagna, sala controllo, sala impianti, laboratorio di preparazione) e lo allunga:
##   - a nord il piazzale di servizio dove si arriva dall'Annex (cielo aperto);
##   - a sud, oltre la parete del laboratorio, la camera del Pendolo (19 × 27 m, 7 m d'altezza) con la
##     cella C-1 sul lato est.
## Al posto del laboratorio col Pendolo piccolo del prototipo c'è il corridoio di decontaminazione.
## Quote: pavimento a y 5 come il bunker, si scende verso −Z.

const PENDULUM_LAB := preload("res://Game/Laboratorio/pendolo_lab.gd")
const ALLESTIMENTO := preload("res://Game/Laboratorio/allestimento_lab.gd")
## Superfici fotografiche "vissute" come nel resto del gioco (al posto del procedurale del prototipo).
const MATERIALI_LAB := preload("res://Game/Laboratorio/materiali_lab.gd")
## Il corridoio di decontaminazione tra la porta A-07 e la camera (dove c'era il laboratorio del prototipo).
const CORRIDOIO_X := 1.6
const CAMERA_Z := Vector2(-139.1, -166.0)
const CAMERA_X := 9.5
const CAMERA_TETTO := 12.0
## La porta tra laboratorio e camera.
const VARCO := Vector2(1.3, 7.05)
## La cella C-1: alcova sul lato est della camera, sbarre sulla x 6,4.
const CELLA_X := Vector2(6.4, 9.5)
const CELLA_Z := Vector2(-145.0, -151.5)
const PENDOLO_POS := Vector3(0, FLOOR, -154.0)
## Il mobiletto con la foto, davanti alle sbarre.
const MOBILETTO := Vector3(5.0, FLOOR, -144.2)
const PIAZZALE_Z := Vector2(-91.0, -108.0)

var porta_camera_prima: Node3D
var porta_camera_dopo: Node3D


## Le finiture del prototipo restano per le chiavi che non sostituiamo; muri, zoccoli, pavimenti e soffitti
## (e quelli della camera del Pendolo) sono le superfici vissute di materiali_lab.gd.
func _finishes() -> void:
	super()
	var nuove: Dictionary = MATERIALI_LAB.finiture()
	for era in [BEFORE, AFTER]:
		for chiave in nuove[era]:
			finishes[era][chiave] = nuove[era][chiave]


func build(level) -> void:
	for pezzo: Callable in pezzi(level):
		pezzo.call()


## La costruzione in pezzi, nello stesso ordine di `build`: il livello li alterna ai frame quando il bunker si
## costruisce di nascosto durante il viaggio in treno dall'Annex (laboratorio.gd, `_costruisci_a_tappe`).
func pezzi(level) -> Array[Callable]:
	game = level
	return [
		func() -> void:
			_finishes()
			_shell()
			_airlock(),
		func() -> void:
			_control_room()
			_plant_room()
			# La griglia di ventilazione caduta nella sala impianti (Settore7) era a mezz'aria: a terra.
			for n in find_children("*", "Node3D", false, false):
				if (n as Node3D).scene_file_path.ends_with("bent_air_louvre.glb") and absf((n as Node3D).position.x - 3.21) < .1:
					(n as Node3D).position.y = FLOOR + .14,
		func() -> void:
			_laboratory()
			_piazzale(),
		func() -> void:
			_camera(),
		func() -> void:
			var dressing := ALLESTIMENTO.new()
			add_child(dressing)
			dressing.build(self)
			_install_audio(),
	]


## Il guscio del prototipo, con il varco nella parete sud del laboratorio.
func _shell() -> void:
	_surface(Vector3(0, 4.82, -123.5), Vector3(12.3, .36, 31.0), "floor")
	_ceiling()
	var lato := (6.15 - VARCO.x) * .5
	for s in [-1, 1]:
		_wall(Vector3(s * (VARCO.x + lato), 0, -139.1), lato * 2.0, .26)
	_surface(Vector3(0, (VARCO.y + 8.37) * .5, -139.1), Vector3(VARCO.x * 2.0, 8.37 - VARCO.y, .26), "wall")
	for side in [-1, 1]:
		_wall(Vector3(side * 6.08, 0, -123.5), .25, 31.0)
		_wall(Vector3(side * 3.78, 0, -108.04), 4.66, .26)
		_wall(Vector3(side * 3.72, 0, GATE_Z), 4.73, .29)
		_wall(Vector3(side * 3.76, 0, -113.56), 4.6, .24)
		_wall(Vector3(side * 1.55, 0, -115.24), .20, 3.34)
		_wall(Vector3(side * 1.55, 0, -122.09), .20, 5.82)
		_surface(Vector3(side * 1.55, 7.80, -118.04), Vector3(.20, .83, 2.26), "wall")
		_surface(Vector3(side * 4.91, 7.94, -128.6), Vector3(.38, .48, 6.7), "ceiling", false)
	_surface(Vector3(0, 7.88, -108.04), Vector3(2.9, .73, .26), "wall")
	_surface(Vector3(0, 7.94, -113.56), Vector3(2.92, .60, .24), "wall")
	_surface(Vector3(0, 7.82, GATE_Z), Vector3(2.72, .83, .30), "wall")

	for z in [-110.65, -115.8, -121.8, -127.8, -136.0]:
		_fixture(Vector3(0, 8.13, z), BEFORE, Color("#e5f2ec"), 1.8, 5.1, z < GATE_Z)
	for p in [Vector3(-3.72, 8.13, -118.45), Vector3(3.75, 8.13, -118.7),
			Vector3(-3.6, 8.13, -131.5), Vector3(3.6, 8.13, -132.4)]:
		var tint := Color("#f2e5ca") if p.x < 0.0 and p.z > GATE_Z else Color("#e1f1eb")
		_fixture(p, BEFORE, tint, 1.7, 5.4, p.z < GATE_Z)
	for p in [Vector3(0, 8.13, -110.65), Vector3(0, 8.13, -115.8), Vector3(0, 8.13, -121.8),
			Vector3(0, 8.13, -127.8), Vector3(0, 8.13, -136.0), Vector3(-3.72, 8.13, -118.45),
			Vector3(3.75, 8.13, -118.7), Vector3(-3.6, 8.13, -131.5), Vector3(3.6, 8.13, -132.4)]:
		_fixture(p, AFTER, Color("#657065"), 0.0, 1.0)
	_light(Vector3(0, 7.42, -110.8), Color("#b0c1a4"), .82, 5.0, AFTER)
	_light(Vector3(0, 6.4, -121.1), Color("#859d8b"), .68, 5.8, AFTER)
	_light(Vector3(3.73, 7.01, -120.1), Color("#839484"), .69, 4.5, AFTER)
	_light(Vector3(-4.0, 7.08, -119.1), Color("#798f79"), .68, 4.1, AFTER)
	_light(Vector3(-3.8, 7.4, -130.6), Color("#97b8a2"), .78, 6.0, AFTER)
	_light(Vector3(3.5, 7.45, -135.9), Color("#a1ac7d"), .85, 5.7, AFTER)


## Dove il prototipo aveva il laboratorio col Pendolo piccolo: il corridoio di decontaminazione A-07, dalla
## porta A-07 alla paratia della camera. Docce a soffitto, armadietti delle tute, panca, la linea gialla,
## la scritta con la freccia. Nel Dopo l'acqua, le radici, le tute a terra.
func _laboratory() -> void:
	var z0 := GATE_Z - .15
	var z1 := -139.1 + .13
	var lungo := z0 - z1
	var mezzo := (z0 + z1) * .5
	for s in [-1, 1]:
		_wall(Vector3(s * CORRIDOIO_X, 0, mezzo), .2, lungo)
	var acciaio := _paint(Color("#8b9592"), .35, .8)
	var ruggine := _paint(Color("#5d4837"), .85, .5)
	for i in 3:
		var z := -128.0 - i * 3.6
		for era in [BEFORE, AFTER]:
			var m := acciaio if era == BEFORE else ruggine
			for s in [-1, 1]:
				_pipe(Vector3(s * 1.45, 5.3, z), Vector3(s * 1.45, 8.2, z), .03, Color("#7d8885") if era == BEFORE else Color("#5d4837"), era)
				for h in [6.2, 7.0, 7.8]:
					_box(Vector3(s * 1.4, h, z), Vector3(.07, .05, .05), m, era, self)
			_box(Vector3(0, 8.2, z), Vector3(2.9, .06, .06), m, era, self)
			_prop("floor_drain_grille", Vector3(0, 4.94, z), 0, era)
	for era in [BEFORE, AFTER]:
		_prop("vented_locker", Vector3(-1.24, FLOOR, -126.6), 90, era, Vector3(.40, 1.84, .51))
		_prop("vented_locker", Vector3(-1.24, FLOOR, -127.2), 90, era, Vector3(.40, 1.84, .51))
		_prop("shift_wall_clock", Vector3(1.48, 7.4, -130.5), -90, era)
		_prop("emergency_wall_beacon", Vector3(-1.4, 7.6, -137.6), 90, era)
	_bench(Vector3(1.25, FLOOR, -126.9), Vector2(1.2, .36), BEFORE, 90)
	_prop("ward_privacy_screen", Vector3(1.2, FLOOR, -134.2), -90, BEFORE)
	_prop("strapped_bedroll", Vector3(1.0, FLOOR, -127.0), 70, AFTER)
	_prop("broken_concrete_cluster", Vector3(-.9, FLOOR, -135.6), 30, AFTER)
	var gialla := _paint(Color("#c9a63a"), .7, 0)
	var vecchia := fabric.architecture(Color("#74603c"), MATERIALS.Finitura.DEGRADATA)
	for era in [BEFORE, AFTER]:
		for i in 7:
			_box(Vector3(-1.2 + i * .4, 5.004, -138.2), Vector3(.2, .006, .25), gialla if era == BEFORE else vecchia, era, self)
		var scritta := Label3D.new()
		scritta.text = "A-07  ·  PENDULUM CHAMBER  →"
		scritta.font_size = 64
		scritta.pixel_size = .003
		scritta.outline_size = 0
		scritta.modulate = Color("#2d3836") if era == BEFORE else Color(.2, .22, .2, .75)
		scritta.position = Vector3(-CORRIDOIO_X + .11, 6.9, -132.0)
		scritta.rotation_degrees.y = 90.0
		scritta.shaded = true
		add_child(scritta)
		_stratum(scritta, era)
	_puddle(Vector3(0, 5.03, -133.0), Vector2(2.8, 7.0))
	_plant("Vegetation_HangingVines_Mature", Vector3(.6, 8.0, -131.0), 30, Vector3(.6, .7, .6))
	_plant("Vegetation_MossCushion_Mature", Vector3(-1.2, FLOOR, -130.4), 0, Vector3.ONE * .5)
	_light(Vector3(0, 7.6, -129.0), Color("#7f927f"), .6, 5.0, AFTER)


## Corrente dell'A-07 (Prima): luci del laboratorio, porta A-07 (con il pass, vedi laboratorio.gd),
## banco di calibrazione. Il livello decide se la porta si apre.
func _toggle_power() -> void:
	powered = not powered
	applica_corrente()
	game.messaggio("A-07 circuit live." if powered else "A-07 circuit isolated.")
	if game.has_method("corrente_cambiata"):
		game.corrente_cambiata(powered)


func applica_corrente() -> void:
	machinery.visible = powered
	for light in lab_lights:
		light.visible = powered
	for lens in meters:
		lens.material_override = lens.get_meta("operating_glow") if powered else lens.get_meta("inactive_glow")
	for p in pendulums:
		p.set_power(powered)


# --- Piazzale di servizio (nord) -----------------------------------------------------------------

## Il piazzale dove scende la strada di servizio dall'Annex: cemento, muri di contenimento a cielo
## aperto, il cancello carraio chiuso alle spalle e la facciata del bunker con la paratia S7.
func _piazzale() -> void:
	var lungo := PIAZZALE_Z.x - PIAZZALE_Z.y
	var centro := (PIAZZALE_Z.x + PIAZZALE_Z.y) * .5
	var cemento := {
		BEFORE: fabric.architecture(Color("#8d918a"), MATERIALS.Finitura.INTATTA),
		AFTER: fabric.architecture(Color("#5f645b"), MATERIALS.Finitura.DEGRADATA, 5.2),
	}
	var muro := {
		BEFORE: fabric.architecture(Color("#a2a59c"), MATERIALS.Finitura.INTATTA),
		AFTER: fabric.architecture(Color("#6c7064"), MATERIALS.Finitura.DEGRADATA, 5.6),
	}
	_static_box(Vector3(0, 4.82, centro), Vector3(13.0, .36, lungo), COMMON)
	for era in [BEFORE, AFTER]:
		_box(Vector3(0, 4.82, centro), Vector3(13.0, .36, lungo), cemento[era], era, self)
		for s in [-1, 1]:
			_box(Vector3(s * 6.5, 7.5, centro), Vector3(.5, 5.0, lungo), muro[era], era, self)
			# Coronamento dei muri.
			_box(Vector3(s * 6.5, 10.05, centro), Vector3(.7, .12, lungo), _paint(Color("#7a7d74"), .9, .05), era, self)
		# Facciata sopra la paratia.
		_box(Vector3(0, 9.2, -108.04), Vector3(13.0, 1.7, .5), muro[era], era, self)
		_box(Vector3(0, 8.62, -107.4), Vector3(7.2, .14, 1.6), _paint(Color("#4b524d"), .7, .3), era, self)
		# Fascia gialla e nera davanti alla paratia.
		for i in 14:
			_box(Vector3(-3.25 + i * .5, 5.004, -106.9), Vector3(.25, .006, .3),
				_paint(Color("#c9a63a") if era == BEFORE else Color("#7a6a3a"), .7, 0), era, self)
	for s in [-1, 1]:
		_static_box(Vector3(s * 6.5, 7.5, centro), Vector3(.5, 5.0, lungo), COMMON)
	_static_box(Vector3(0, 9.2, -108.04), Vector3(13.0, 1.7, .5), COMMON)
	# A nord il piazzale continua nella strada di servizio dall'Annex (esterno_lab.gd).
	for era in [BEFORE, AFTER]:
		_prop("security_bollard", Vector3(-1.8, FLOOR, -104.5), 0, era)
		_prop("security_bollard", Vector3(1.8, FLOOR, -104.5), 0, era)
		_prop("yard_floodlight", Vector3(-5.6, FLOOR, -97.0), 90, era)
		game.garitta(Vector3(-4.6, FLOOR, -101.5), 90, era)
	# Prima: il presidio dell'alba del test. Dopo: il camion abbandonato, foglie, acqua.
	_light(Vector3(-5.0, 8.6, -97.2), Color("#ffe2b0"), 2.2, 11.0, BEFORE)
	_prop("road_barrier", Vector3(.9, FLOOR, -102.6), 0, BEFORE)
	_prop("field_case", Vector3(-3.0, FLOOR, -99.0), 30, BEFORE)
	_prop("portable_antenna", Vector3(-3.4, FLOOR, -98.2), 0, BEFORE)
	var barriera := _prop("road_barrier", Vector3(-1.6, FLOOR, -101.6), 74, AFTER)
	barriera.rotation_degrees.z = 88
	barriera.global_position.y += FLOOR + .004 - (barriera.global_transform * game.aabb_locale(barriera)).position.y
	_prop("salvage_pallet", Vector3(4.2, FLOOR, -104.2), 21, AFTER)
	_prop("broken_concrete_cluster", Vector3(5.0, FLOOR, -98.6), 40, AFTER)
	_prop("broken_concrete_cluster", Vector3(-5.2, FLOOR, -106.2), -10, AFTER)
	_puddle(Vector3(1.2, 5.02, -100.5), Vector2(4.0, 5.0))
	_puddle(Vector3(-2.6, 5.02, -105.4), Vector2(3.0, 2.2))
	for p in [Vector3(-5.9, FLOOR, -103.0), Vector3(5.8, FLOOR, -95.0), Vector3(-5.8, FLOOR, -93.0)]:
		_plant("Vegetation_MossCushion_Mature", p, p.z * 13.0, Vector3.ONE * .9)
	_plant("Vegetation_IvyPanel4m_Mature", Vector3(-6.2, FLOOR, -99.0), 90, Vector3(1.1, 1.0, 1.0))
	_plant("Vegetation_IvyPanel4m_Mature", Vector3(6.2, FLOOR, -103.5), -90, Vector3(1.0, 1.1, 1.0))
	var camion := _modello("res://Game/Metro/modelli/to_truck_after.glb", Vector3(2.6, FLOOR, -97.2), 168.0, AFTER)
	camion.rotation_degrees.z = -2.0
	_modello("res://Game/Metro/modelli/to_truck_before.glb", Vector3(2.4, FLOOR, -96.6), 180.0, BEFORE)


func _modello(percorso: String, p: Vector3, yaw: float, era: int) -> Node3D:
	var n: Node3D = (load(percorso) as PackedScene).instantiate()
	n.position = p
	n.rotation_degrees.y = yaw
	add_child(n)
	_stratum(n, era)
	return n


# --- La camera del Pendolo (sud) -----------------------------------------------------------------

func _camera() -> void:
	var lungo := CAMERA_Z.x - CAMERA_Z.y
	var centro := (CAMERA_Z.x + CAMERA_Z.y) * .5
	var largo := CAMERA_X * 2.0
	var alto := CAMERA_TETTO - FLOOR
	_surface(Vector3(0, 4.82, centro), Vector3(largo, .36, lungo), "floor")
	_surface(Vector3(0, CAMERA_TETTO + .13, centro), Vector3(largo, .26, lungo), "ceiling_camera")
	# Pareti: zoccolo e muro alti, ovest, est e sud; a nord i fianchi oltre il laboratorio e la fascia
	# sopra il suo soffitto.
	for s in [-1, 1]:
		_parete(Vector3(s * CAMERA_X, FLOOR, centro), Vector3(.3, alto, lungo))
		var fianco := CAMERA_X - 6.2
		_parete(Vector3(s * (6.2 + fianco * .5), FLOOR, CAMERA_Z.x), Vector3(fianco, alto, .3))
	_parete(Vector3(0, FLOOR, CAMERA_Z.y), Vector3(largo, alto, .3))
	_fascia_nord()
	_cella()
	_porta_camera()
	_struttura_camera()
	_luci_camera()
	_arredi_camera()
	_galleria()


## La fascia del muro nord sopra il soffitto del laboratorio (da 8,49 m al tetto), aperta dalla vetrata
## della sala di controllo (x ±5, da 8,85 a 10,55 m) e dalla porta del ballatoio (x da -6,05 a -5,15).
const VETRATA := Vector4(-5.0, 5.0, 8.85, 10.55)
const PORTA_GALLERIA := Vector2(-6.05, -5.15)
const GALLERIA_Z := Vector2(-139.25, -135.0)
const GALLERIA_Y := Vector2(8.5, 11.4)
func _fascia_nord() -> void:
	var z := CAMERA_Z.x
	var y0 := 8.49
	# Sopra la vetrata e la porta, fino al tetto.
	_surface(Vector3(0, (VETRATA.w + CAMERA_TETTO) * .5, z), Vector3(12.4, CAMERA_TETTO - VETRATA.w, .3), "wall_camera")
	# Sotto la vetrata (dalla porta in là).
	_surface(Vector3((PORTA_GALLERIA.y + 6.2) * .5, (y0 + VETRATA.z) * .5, z), Vector3(6.2 - PORTA_GALLERIA.y, VETRATA.z - y0, .3), "wall_camera")
	# Gli stipiti: tra il bordo e la porta, tra la porta e la vetrata, e a est della vetrata.
	_surface(Vector3((-6.2 + PORTA_GALLERIA.x) * .5, (y0 + VETRATA.w) * .5, z), Vector3(PORTA_GALLERIA.x + 6.2, VETRATA.w - y0, .3), "wall_camera")
	_surface(Vector3((PORTA_GALLERIA.y + VETRATA.x) * .5, (VETRATA.z + VETRATA.w) * .5, z), Vector3(VETRATA.x - PORTA_GALLERIA.y, VETRATA.w - VETRATA.z, .3), "wall_camera")
	_surface(Vector3((VETRATA.y + 6.2) * .5, (VETRATA.z + VETRATA.w) * .5, z), Vector3(6.2 - VETRATA.y, VETRATA.w - VETRATA.z, .3), "wall_camera")


## La sala di controllo dietro la vetrata: pavimento sul solaio del laboratorio, pareti, soffitto, la
## postazione dei comandi della gru davanti al vetro, un rack, le sedie, le luci. Fuori, nella camera,
## la scala d'acciaio lungo il muro ovest e il ballatoio lungo il muro nord fino alla porta.
func _galleria() -> void:
	var x0 := -6.05
	var x1 := 6.05
	var zf := GALLERIA_Z.x + .15
	var zb := GALLERIA_Z.y
	var y0 := GALLERIA_Y.x
	var y1 := GALLERIA_Y.y
	var cz := (zf + zb) * .5
	_surface(Vector3(0, y0 - .03, cz), Vector3(x1 - x0, .06, zb - zf), "floor")
	_surface(Vector3(0, y1 + .1, cz), Vector3(x1 - x0, .2, zb - zf), "ceiling")
	_surface(Vector3(0, (y0 + y1) * .5, zb - .1), Vector3(x1 - x0, y1 - y0, .2), "wall")
	for x in [x0 - .1, x1 + .1]:
		_surface(Vector3(x, (y0 + y1) * .5, cz), Vector3(.2, y1 - y0, zb - zf + .2), "wall")
	# Il pavimento copre i buchi del solaio del Dopo: visto da sotto, è una soletta.
	_static_box(Vector3(0, 8.42, cz), Vector3(x1 - x0, .14, zb - zf), COMMON)
	# La porta verso il ballatoio (Game/Laboratorio/modelli/porta_servizio): telaio nel vano, anta aperta
	# verso il ballatoio (nel Dopo spalancata).
	var acciaio := {BEFORE: _paint(Color("#56605e"), .5, .7), AFTER: _paint(Color("#4a3e34"), .85, .45)}
	var giallo := {BEFORE: _paint(Color("#d6b13c"), .6, .2), AFTER: _paint(Color("#7b6c40"), .85, .3)}
	for era in [BEFORE, AFTER]:
		var porta: Node3D = load("res://Game/Laboratorio/modelli/porta_servizio_%s.glb" % ["before", "after"][era]).instantiate()
		add_child(porta)
		porta.position = Vector3((PORTA_GALLERIA.x + PORTA_GALLERIA.y) * .5, y0, CAMERA_Z.x)
		var anta := porta.find_child("Anta", true, false) as Node3D
		if anta:
			anta.rotation_degrees.y = 95.0 if era == BEFORE else 140.0
		_stratum(porta, era)
	# Dentro: il banco comandi della gru davanti al vetro (banco_gru: le leve e il pulsante si muovono
	# mentre si guida, meccanismi_lab), la postazione di monitoraggio di lato, il rack, le sedie.
	for era in [BEFORE, AFTER]:
		var nome := "before" if era == BEFORE else "after"
		var banco: Node3D = load("res://Game/Laboratorio/modelli/banco_gru_%s.glb" % nome).instantiate()
		banco.name = "BancoGru" if era == AFTER else "BancoGruPrima"
		add_child(banco)
		banco.position = Vector3(0, y0, GALLERIA_Z.x + .72)
		_stratum(banco, era)
		var post: Node3D = load("res://Game/Laboratorio/modelli/postazione_monitoraggio_%s.glb" % nome).instantiate()
		add_child(post)
		post.position = Vector3(3.3, y0, GALLERIA_Z.x + .75)
		_stratum(post, era)
		var rack: Node3D = load("res://Game/Laboratorio/modelli/rack_strumenti_%s.glb" % nome).instantiate()
		add_child(rack)
		rack.position = Vector3(-3.6, y0, zb - .66)
		rack.rotation_degrees.y = 180.0
		_stratum(rack, era)
		var bacheca: Node3D = load("res://Game/Laboratorio/modelli/bacheca_%s.glb" % nome).instantiate()
		add_child(bacheca)
		bacheca.position = Vector3(2.6, y0 + 1.5, zb - .2)
		bacheca.rotation_degrees.y = 180.0
		_stratum(bacheca, era)
	_prop("operator_stool", Vector3(2.8, y0, GALLERIA_Z.x + 1.6), 10, BEFORE, Vector3(.45, .9, .45))
	_prop("operator_stool", Vector3(4.0, y0, GALLERIA_Z.x + 1.65), -20, BEFORE, Vector3(.45, .9, .45))
	var caduto := _prop("operator_stool", Vector3(1.2, y0, GALLERIA_Z.x + 2.2), 60, AFTER)
	caduto.rotation_degrees.z = 85.0
	caduto.global_position.y += y0 + .004 - (caduto.global_transform * game.aabb_locale(caduto)).position.y
	_prop("night_shift_log", Vector3(2.4, y0 + .76, GALLERIA_Z.x + 1.0), 12, BEFORE)
	_prop("enamel_mess_mug", Vector3(4.3, y0 + .76, GALLERIA_Z.x + 1.05), 0, BEFORE)
	for x in [-3.0, 3.0]:
		_box(Vector3(x, y1 - .02, cz), Vector3(.6, .05, 1.6), _glow(Color("#e3f2ef"), 1.6), BEFORE, self)
		_light(Vector3(x, y1 - .4, cz), Color("#e8f4f0"), 1.2, 5.0, BEFORE)
	_light(Vector3(0, y1 - .5, cz), Color("#7f9a88"), .35, 5.0, AFTER)
	_scala_galleria(acciaio, giallo)


## La scala lungo il muro ovest (sale verso nord, 40°), il pianerottolo in cima e il ballatoio lungo il muro
## nord, oltre la porta (Game/Laboratorio/modelli/scala_galleria: i nodi Scala e Ballatoio, ognuno con la sua
## origine). La scala arriva di fronte al pianerottolo; il ballatoio (aperto sulla testata ovest) parte da lì.
const SCALA_X := Vector2(-8.4, -7.3)
const SCALA_Z := Vector2(-144.6, -140.45)
const BALLATOIO_X := Vector2(-7.3, -3.6)
func _scala_galleria(acciaio: Dictionary, giallo: Dictionary) -> void:
	var y0 := FLOOR
	var y1 := GALLERIA_Y.x
	var cx := (SCALA_X.x + SCALA_X.y) * .5
	var largo := SCALA_X.y - SCALA_X.x
	var corsa := SCALA_Z.y - SCALA_Z.x
	var muro := CAMERA_Z.x - .15
	for era in [BEFORE, AFTER]:
		var modello: Node3D = load("res://Game/Laboratorio/modelli/scala_galleria_%s.glb" % ["before", "after"][era]).instantiate()
		var scala := modello.find_child("Scala", true, false) as Node3D
		var ballatoio := modello.find_child("Ballatoio", true, false) as Node3D
		for parte: Node3D in [scala, ballatoio]:
			parte.get_parent().remove_child(parte)
			add_child(parte)
			_stratum(parte, era)
		modello.free()
		scala.position = Vector3(cx, y0, SCALA_Z.x)
		ballatoio.position = Vector3((BALLATOIO_X.x + BALLATOIO_X.y) * .5, y0, muro)
		# Il pianerottolo tra la cima della scala e la testata del ballatoio: grigliato, parapetto a ovest.
		_box(Vector3(cx, y1 - .05, (muro + SCALA_Z.y) * .5), Vector3(largo, .1, muro - SCALA_Z.y), acciaio[era], era, self)
		for h in [.5, 1.0]:
			_box(Vector3(SCALA_X.x + .03, y1 + h, (muro + SCALA_Z.y) * .5), Vector3(.045, .045, muro - SCALA_Z.y), giallo[era], era, self)
		_box(Vector3(SCALA_X.x + .03, y1 + .5, SCALA_Z.y + .05), Vector3(.05, 1.0, .05), giallo[era], era, self)
		_box(Vector3(cx, (y0 + y1) * .5, SCALA_Z.y + .08), Vector3(.12, y1 - y0, .12), acciaio[era], era, self)
	# Collisioni: la rampa della scala (il giocatore la sale camminando), pianerottolo e ballatoio, i parapetti.
	var rampa := StaticBody3D.new()
	add_child(rampa)
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var lungo := sqrt(corsa * corsa + (y1 - y0) * (y1 - y0))
	box.size = Vector3(largo, .2, lungo + .3)
	forma.shape = box
	forma.position = Vector3(cx, (y0 + y1) * .5 - .1, (SCALA_Z.x + SCALA_Z.y) * .5)
	forma.rotation.x = -atan2(y1 - y0, corsa)
	rampa.add_child(forma)
	_stratum(rampa, COMMON)
	_static_box(Vector3((SCALA_X.x + BALLATOIO_X.y) * .5, y1 - .05, (muro + SCALA_Z.y) * .5), Vector3(BALLATOIO_X.y - SCALA_X.x, .1, muro - SCALA_Z.y), COMMON)
	_static_box(Vector3((BALLATOIO_X.x + BALLATOIO_X.y) * .5, y1 + .55, SCALA_Z.y + .03), Vector3(BALLATOIO_X.y - BALLATOIO_X.x, 1.1, .08), COMMON)
	_static_box(Vector3(BALLATOIO_X.y - .03, y1 + .55, (muro + SCALA_Z.y) * .5), Vector3(.08, 1.1, muro - SCALA_Z.y), COMMON)
	_static_box(Vector3(SCALA_X.x + .03, y1 + .55, (muro + SCALA_Z.y) * .5), Vector3(.08, 1.1, muro - SCALA_Z.y), COMMON)
	# I corrimano della scala, inclinati come la rampa (dal terzo gradino).
	for x in [SCALA_X.x + .03, SCALA_X.y - .03]:
		var ringhiera := StaticBody3D.new()
		add_child(ringhiera)
		var fr := CollisionShape3D.new()
		var br := BoxShape3D.new()
		br.size = Vector3(.08, 1.0, lungo - .9)
		fr.shape = br
		fr.position = Vector3(x, (y0 + y1) * .5 + .5 + .45 * (y1 - y0) / lungo, (SCALA_Z.x + SCALA_Z.y) * .5 + .45 * corsa / lungo)
		fr.rotation.x = -atan2(y1 - y0, corsa)
		ringhiera.add_child(fr)
		_stratum(ringhiera, COMMON)


## L'ossatura della camera: lesene e travi, la corona dei cavi sopra il Pendolo, la vetrata della
## galleria di controllo sulla parete nord, le canaline lungo i muri, la scritta A-07. Nel Dopo lo
## squarcio nel soffitto sopra il Pendolo, da cui scendono la luce e le radici.
func _struttura_camera() -> void:
	var cemento := {BEFORE: finishes[BEFORE].colonna, AFTER: finishes[AFTER].colonna}
	var acciaio := {BEFORE: _paint(Color("#56605e"), .5, .7), AFTER: _paint(Color("#4a3e34"), .85, .45)}
	var alto := CAMERA_TETTO - FLOOR
	# Lesene ogni 4,4 m sulle pareti lunghe e su quella di fondo, travi a soffitto.
	for z in [-143.5, -147.9, -152.3, -156.7, -161.1]:
		for s in [-1, 1]:
			if s == 1 and z > CELLA_Z.y - .2 and z < CELLA_Z.x + .2:
				continue
			_static_box(Vector3(s * (CAMERA_X - .3), FLOOR + alto * .5, z), Vector3(.5, alto, .7), COMMON)
			for era in [BEFORE, AFTER]:
				_box(Vector3(s * (CAMERA_X - .3), FLOOR + alto * .5, z), Vector3(.5, alto, .7), cemento[era], era, self)
		for era in [BEFORE, AFTER]:
			var trave := _box(Vector3(0, CAMERA_TETTO - .3, z), Vector3(CAMERA_X * 2.0, .5, .45), cemento[era], era, self)
			if era == AFTER and absf(z + 156.7) < .1:
				trave.hide()
	for x in [-6.0, -2.0, 2.0, 6.0]:
		for era in [BEFORE, AFTER]:
			_box(Vector3(x, FLOOR + alto * .5, CAMERA_Z.y + .3), Vector3(.7, alto, .5), cemento[era], era, self)
	# Una trave, nel Dopo, è caduta di traverso contro la parete ovest.
	var caduta := _box(Vector3(-6.4, FLOOR + 1.1, -157.6), Vector3(6.4, .5, .45), cemento[AFTER], AFTER, self)
	caduta.rotation_degrees = Vector3(0, 8, -19)
	_static_box(Vector3(-6.7, FLOOR + .6, -157.6), Vector3(5.0, 1.2, .6), AFTER)
	# Corona dei cavi sopra il Pendolo: un anello d'acciaio a soffitto, sei fasci che scendono agli armadi.
	var corona := PENDOLO_POS + Vector3(0, alto - 1.6, 0)
	for era in [BEFORE, AFTER]:
		var anello := MeshInstance3D.new()
		var toro := TorusMesh.new()
		toro.inner_radius = 2.05
		toro.outer_radius = 2.35
		toro.rings = 48
		anello.mesh = toro
		anello.material_override = acciaio[era]
		anello.position = corona
		if era == AFTER:
			anello.rotation_degrees = Vector3(7, 0, -4)
		add_child(anello)
		_stratum(anello, era)
		for i in 6:
			var a := TAU * i / 6.0 + .3
			var su := corona + Vector3(sin(a) * 2.2, 0, cos(a) * 2.2)
			_pipe(su, su + Vector3(0, 1.55, 0), .05, Color("#3a403e") if era == BEFORE else Color("#3b332b"), era)
			if era == BEFORE or i % 2 == 0:
				var giu := PENDOLO_POS + Vector3(sin(a) * 3.0, 0, cos(a) * 3.0)
				if absf(sin(a)) > .5:
					_pipe(su, giu + Vector3(0, 1.8, 0), .045, Color("#22272a") if era == BEFORE else Color("#2e2822"), era)
					_pipe(giu + Vector3(0, 1.8, 0), giu + Vector3(0, .02, 0), .045, Color("#22272a") if era == BEFORE else Color("#2e2822"), era)
	# La vetrata della galleria di controllo, sulla parete nord sopra il laboratorio.
	# Vetro vero: dietro c'è la sala di controllo (_galleria).
	var vetro := {BEFORE: _paint(Color(.62, .78, .74, .16), .05, .2), AFTER: _paint(Color(.25, .3, .26, .42), .3, .1)}
	for v: StandardMaterial3D in vetro.values():
		v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		v.cull_mode = BaseMaterial3D.CULL_DISABLED
	for era in [BEFORE, AFTER]:
		_box(Vector3(0, 9.7, CAMERA_Z.x - .17), Vector3(10.0, 1.6, .04), vetro[era], era, self)
		for x in [-5.0, -2.5, 0.0, 2.5, 5.0]:
			_box(Vector3(x, 9.7, CAMERA_Z.x - .19), Vector3(.12, 1.7, .08), acciaio[era], era, self)
		for y in [8.85, 10.55]:
			_box(Vector3(0, y, CAMERA_Z.x - .19), Vector3(10.2, .12, .1), acciaio[era], era, self)

	# Canaline dei cavi lungo i muri, a 3,4 m.
	for s in [-1, 1]:
		for era in [BEFORE, AFTER]:
			var canalina := _box(Vector3(s * (CAMERA_X - .65), FLOOR + 3.4, -152.5), Vector3(.22, .12, 25.0), acciaio[era], era, self)
			if era == AFTER and s == 1:
				canalina.rotation_degrees.x = 2.5
	# La scritta della camera sulla parete di fondo.
	for era in [BEFORE, AFTER]:
		var scritta := Label3D.new()
		scritta.text = "A-07"
		scritta.font_size = 256
		scritta.pixel_size = .006
		scritta.outline_size = 0
		scritta.modulate = Color("#2f3a37") if era == BEFORE else Color(0.18, 0.2, 0.18, .7)
		scritta.position = Vector3(0, FLOOR + 4.2, CAMERA_Z.y + .58)
		scritta.shaded = true
		add_child(scritta)
		_stratum(scritta, era)
		var sotto := Label3D.new()
		sotto.text = "TEMPORAL OPERATIONS  ·  PENDULUM ASSEMBLY"
		sotto.font_size = 64
		sotto.pixel_size = .004
		sotto.outline_size = 0
		sotto.modulate = scritta.modulate
		sotto.position = Vector3(0, FLOOR + 2.8, CAMERA_Z.y + .58)
		sotto.shaded = true
		add_child(sotto)
		_stratum(sotto, era)
	# Lo squarcio nel soffitto (Dopo): il bordo rotto, il buio sopra, i ferri piegati, le radici che pendono.
	var buio := _paint(Color("#050605"), 1.0, 0.0)
	var foro := Vector3(1.5, CAMERA_TETTO - .02, -152.5)
	var disco := _disc(foro, 1.7, 1.7, .05, buio, AFTER, self)
	disco.scale = Vector3(1.0, 1.0, .75)
	for i in 9:
		var a := TAU * i / 9.0
		var ferro := _disc(foro + Vector3(cos(a) * 1.6, -.25, sin(a) * 1.2), .015, .015, .9, _paint(Color("#4a3426"), .9, .4), AFTER, self)
		ferro.rotation = Vector3(sin(a) * .9, 0, cos(a) * .9)
	var radice := _paint(Color("#3f3022"), .95, 0.0)
	for i in 5:
		var a := TAU * i / 5.0 + .4
		var cima := foro + Vector3(cos(a) * 1.1, .05, sin(a) * .8)
		var punti: Array[Vector3] = [cima, cima + Vector3(cos(a) * .3, -1.4, sin(a) * .2),
				cima + Vector3(-cos(a) * .2, -2.6 - i * .3, .1), cima + Vector3(cos(a) * .1, -3.6 - i * .4, -sin(a) * .3)]
		var tubo: MeshInstance3D = PENDULUM_LAB._tubo(punti, .07, .015, radice)
		add_child(tubo)
		_stratum(tubo, AFTER)
	# Sotto lo squarcio: calcinacci, terra e foglie, lontano dal passaggio verso la consolle.
	_prop("broken_concrete_cluster", Vector3(4.4, FLOOR, -151.6), 70, AFTER)
	_prop("broken_concrete_cluster", Vector3(1.4, FLOOR, -159.8), -20, AFTER)
	_plant("Vegetation_MossCushion_Mature", Vector3(3.0, FLOOR, -156.2), 0, Vector3(1.6, .7, 1.6))


## Muro alto: zoccolo di 0,96 m e intonaco sopra, come i muri del bunker.
func _parete(base: Vector3, size: Vector3) -> void:
	_surface(base + Vector3.UP * .48, Vector3(size.x, .96, size.z), "skirt_camera")
	_surface(base + Vector3.UP * (.96 + (size.y - .96) * .5), Vector3(size.x, size.y - .96, size.z), "wall_camera")


## La cella C-1: alcova con le sbarre sulla x 6,4. Nel Prima è pronta e aperta (brande, coperte,
## la cartella sul muro); nel Dopo è chiusa, segnata dentro, e ci sono Marta e Isabelle.
## Le sbarre del Dopo sono un nodo a parte: la scossa del risveglio le spezza (rompi_sbarre).
var sbarre_dopo: Node3D
var corpo_sbarre_dopo: StaticBody3D
func _cella() -> void:
	var dentro := Vector2(CELLA_X.x + .15, CELLA_X.y - .15)
	var alto := 8.5
	for z in [CELLA_Z.x, CELLA_Z.y]:
		_surface(Vector3((CELLA_X.x + CELLA_X.y) * .5, (FLOOR + alto) * .5, z),
			Vector3(CELLA_X.y - CELLA_X.x, alto - FLOOR, .3), "wall")
	_surface(Vector3((CELLA_X.x + CELLA_X.y) * .5, alto + .13, (CELLA_Z.x + CELLA_Z.y) * .5),
		Vector3(CELLA_X.y - CELLA_X.x, .26, CELLA_Z.x - CELLA_Z.y), "ceiling")
	# Architrave sopra le sbarre, fino al soffitto della cella.
	_surface(Vector3(CELLA_X.x, (FLOOR + 3.4 + alto + .26) * .5, (CELLA_Z.x + CELLA_Z.y) * .5),
		Vector3(.3, alto + .26 - FLOOR - 3.4, CELLA_Z.x - CELLA_Z.y), "wall")
	var acciaio := {BEFORE: _paint(Color("#59625f"), .45, .8), AFTER: _paint(Color("#4a3d33"), .8, .5)}
	var lungo := CELLA_Z.x - CELLA_Z.y
	var centro_z := (CELLA_Z.x + CELLA_Z.y) * .5
	# Prima: sbarre con la porta aperta (il tratto nord, 1 m, girato verso la camera).
	var prima := Node3D.new()
	prima.name = "SbarrePrima"
	add_child(prima)
	_grata(prima, Vector2(CELLA_Z.x - 1.1, CELLA_Z.y), acciaio[BEFORE], BEFORE)
	var anta := Node3D.new()
	anta.position = Vector3(CELLA_X.x, 0, CELLA_Z.x - .02)
	anta.rotation_degrees.y = 70.0
	prima.add_child(anta)
	var anta_grata := Node3D.new()
	anta_grata.position = Vector3(-CELLA_X.x, 0, -CELLA_Z.x + .02)
	anta.add_child(anta_grata)
	_grata(anta_grata, Vector2(CELLA_Z.x, CELLA_Z.x - 1.08), acciaio[BEFORE], BEFORE)
	var solido := StaticBody3D.new()
	solido.name = "SbarrePrimaSolide"
	add_child(solido)
	_collision(solido, Vector3(CELLA_X.x, FLOOR + 1.6, (CELLA_Z.x - 1.1 + CELLA_Z.y) * .5), Vector3(.12, 3.2, lungo - 1.1))
	_stratum(solido, BEFORE)
	# Dopo: sbarre chiuse e storte, con la collisione su tutta la luce.
	sbarre_dopo = Node3D.new()
	sbarre_dopo.name = "SbarreDopo"
	add_child(sbarre_dopo)
	_grata(sbarre_dopo, CELLA_Z, acciaio[AFTER], AFTER, true)
	corpo_sbarre_dopo = StaticBody3D.new()
	corpo_sbarre_dopo.name = "SbarreDopoSolide"
	add_child(corpo_sbarre_dopo)
	_collision(corpo_sbarre_dopo, Vector3(CELLA_X.x, FLOOR + 1.6, centro_z), Vector3(.12, 3.2, lungo))
	_stratum(corpo_sbarre_dopo, AFTER)
	# Sopra le sbarre la trave con il cartello.
	for era in [BEFORE, AFTER]:
		_box(Vector3(CELLA_X.x, FLOOR + 3.3, centro_z), Vector3(.24, .2, lungo), acciaio[era], era, self)
		_box(Vector3(CELLA_X.x, FLOOR + .04, centro_z), Vector3(.2, .08, lungo), acciaio[era], era, self)
	# Dentro: Prima due brande con le coperte e la luce accesa; Dopo il fondo segnato.
	_prop("shelter_cot", Vector3(8.35, FLOOR, -146.2), 90, BEFORE, Vector3(1.86, .43, .69))
	_prop("shelter_cot", Vector3(8.35, FLOOR, -150.2), 90, BEFORE, Vector3(1.86, .43, .69))
	_prop("strapped_bedroll", Vector3(8.4, 5.43, -146.2), 80, BEFORE)
	_prop("enamel_mess_mug", Vector3(7.2, FLOOR, -148.3), 0, BEFORE)
	_light(Vector3(7.9, 8.1, -148.2), Color("#fff0d8"), 1.3, 5.0, BEFORE)
	_prop("floor_drain_grille", Vector3(8.0, 4.94, -148.2), 0, AFTER)
	_prop("shelter_cot", Vector3(8.15, 5.32, -149.7), 75, AFTER).rotation_degrees.z = 70
	_prop("strapped_bedroll", Vector3(8.2, FLOOR, -146.4), 140, AFTER)
	_puddle(Vector3(7.9, 5.03, -148.4), Vector2(2.6, 5.2))
	_plant("Vegetation_HangingVines_Mature", Vector3(8.6, 7.9, -147.0), 0, Vector3(.7, .8, .7))
	_plant("Vegetation_MossCushion_Mature", Vector3(9.0, FLOOR, -149.6), 0, Vector3.ONE * .8)
	_light(Vector3(7.8, 7.6, -148.4), Color("#8fa58e"), 1.9, 6.0, AFTER)
	_light(Vector3(6.9, 6.2, -147.0), Color("#b06a4a"), .35, 3.0, AFTER)
	# Prima: la cella pronta per le 06:00. Due tazze, una coperta piccola, i pastelli.
	_prop("enamel_mess_mug", Vector3(7.3, FLOOR, -148.6), 40, BEFORE)
	_prop("strapped_bedroll", Vector3(8.5, 5.43, -150.2), 95, BEFORE).scale = Vector3.ONE * .7
	var colori := [Color("#d23b2f"), Color("#2f6fd2"), Color("#e8c23a"), Color("#3aa65a")]
	for i in 4:
		var pastello := _disc(Vector3(7.6 + i * .05, 5.012, -149.1 + i * .03), .006, .006, .09, _paint(colori[i], .6, 0), BEFORE, self)
		pastello.rotation_degrees = Vector3(90, i * 25, 0)
	_box(Vector3(7.75, 5.003, -149.3), Vector3(.21, .004, .3), _paint(Color("#eeeae0"), .9, 0), BEFORE, self).rotation_degrees.y = 12


## Una fila di sbarre verticali sulla x della cella, da z.x a z.y, con tre traversi.
## `storte`: qualche sbarra piegata (Dopo). Le sbarre sono figlie dirette di `nodo`: la scossa le
## spezza una per una.
func _grata(nodo: Node3D, z: Vector2, mat: Material, era: int, storte := false) -> void:
	var passo := .17
	var n := int(floor((z.x - z.y) / passo))
	var caso := RandomNumberGenerator.new()
	caso.seed = 4071
	for i in n + 1:
		var zz := z.x - i * passo
		var sbarra := _disc(Vector3(CELLA_X.x, FLOOR + 1.6, zz), .022, .022, 3.2, mat, era, nodo)
		if storte and caso.randf() < .18:
			sbarra.rotation_degrees.z = caso.randf_range(-3.0, 3.0)
			sbarra.rotation_degrees.x = caso.randf_range(-2.0, 2.0)
	for h in [.25, 1.5, 2.9]:
		var traverso := _box(Vector3(CELLA_X.x, FLOOR + h, (z.x + z.y) * .5), Vector3(.06, .07, z.x - z.y), mat, era, nodo)
		traverso.name = "Traverso"


## La paratia tra laboratorio e camera. Prima: chiusa per il test (spia rossa, collisione). Dopo: le
## radici l'hanno strappata dal telaio: un'anta piegata a terra dentro la camera, l'altra appoggiata.
func _porta_camera() -> void:
	var acciaio := _paint(Color("#4f5a58"), .55, .6)
	var ruggine := _paint(Color("#4e3c2e"), .85, .45)
	var z := CAMERA_Z.x
	porta_camera_prima = Node3D.new()
	porta_camera_prima.name = "PortaCameraPrima"
	add_child(porta_camera_prima)
	for s in [-1, 1]:
		_box(Vector3(s * VARCO.x * .5, (FLOOR + VARCO.y) * .5, z), Vector3(VARCO.x - .02, VARCO.y - FLOOR, .22),
			acciaio, BEFORE, porta_camera_prima)
	_box(Vector3(0, (FLOOR + VARCO.y) * .5, z + .12), Vector3(.05, VARCO.y - FLOOR - .1, .04),
		_paint(Color("#22282a"), .6, .4), BEFORE, porta_camera_prima)
	var spia := _box(Vector3(1.7, 6.6, z + .16), Vector3(.18, .18, .05), _glow(Color("#ff3a2a"), 3.0), BEFORE, porta_camera_prima)
	spia.name = "Spia"
	_light(Vector3(1.7, 6.6, z + .5), Color("#ff4a36"), .6, 2.4, BEFORE)
	_static_box(Vector3(0, (FLOOR + VARCO.y) * .5, z), Vector3(VARCO.x * 2.0, VARCO.y - FLOOR, .22), BEFORE)
	porta_camera_dopo = Node3D.new()
	porta_camera_dopo.name = "PortaCameraDopo"
	add_child(porta_camera_dopo)
	var storta := _box(Vector3(-1.75, (FLOOR + VARCO.y) * .5 - .1, z - .35), Vector3(VARCO.x - .02, VARCO.y - FLOOR, .22), ruggine, AFTER, porta_camera_dopo)
	storta.rotation_degrees = Vector3(0, -38, 6)
	_static_box(Vector3(-1.75, (FLOOR + VARCO.y) * .5, z - .5), Vector3(.9, VARCO.y - FLOOR, .5), AFTER)
	_plant("Vegetation_HangingVines_Mature", Vector3(0, VARCO.y - .1, z), 0, Vector3(1.1, .9, .8))
	_plant("Vegetation_MossCushion_Mature", Vector3(-.9, FLOOR, z - .4), 0, Vector3.ONE * .6)


func _luci_camera() -> void:
	# Prima: plafoniere fredde a soffitto, in due anelli attorno al Pendolo.
	for p in [Vector3(-5.5, CAMERA_TETTO - .1, -145.0), Vector3(5.5, CAMERA_TETTO - .1, -145.0),
			Vector3(-5.5, CAMERA_TETTO - .1, -158.0), Vector3(5.5, CAMERA_TETTO - .1, -158.0),
			Vector3(0, CAMERA_TETTO - .1, -146.0), Vector3(0, CAMERA_TETTO - .1, -162.0)]:
		_box(p, Vector3(.6, .1, 2.2), _glow(Color("#e3f2ef"), 1.9), BEFORE, self)
		_light(p - Vector3.UP * .5, Color("#e8f4f0"), 2.4, 11.0, BEFORE)
		_box(p, Vector3(.6, .1, 2.2), _paint(Color("#4a524d"), .8, .2), AFTER, self)
	# Dopo: la luce verde che scende dal crollo del soffitto sopra il Pendolo, e un neon d'emergenza.
	var foro := SpotLight3D.new()
	foro.position = Vector3(1.5, CAMERA_TETTO + .5, -152.5)
	foro.rotation_degrees.x = -90
	foro.light_color = Color("#a9c9a0")
	foro.light_energy = 3.2
	foro.spot_range = 14.0
	foro.spot_angle = 22.0
	foro.shadow_enabled = true
	foro.layers = 4
	foro.light_cull_mask = 1 | 4
	add_child(foro)
	_light(Vector3(-8.6, 7.6, -142.0), Color("#c45a3c"), .9, 6.0, AFTER)
	_light(Vector3(0, 7.0, -150.5), Color("#6f8c7d"), .7, 9.0, AFTER)


func _arredi_camera() -> void:
	# Anello giallo e nero attorno al Pendolo (raggio 3,2 m): non si entra durante la rotazione.
	for era in [BEFORE, AFTER]:
		var colori := [Color("#d6b13c"), Color("#1d1f1e")] if era == BEFORE else [Color("#7b6c40"), Color("#262724")]
		for i in 32:
			var a := TAU * i / 32.0
			var pezzo := _box(PENDOLO_POS + Vector3(sin(a) * 3.2, .006, cos(a) * 3.2), Vector3(.58, .008, .16),
				_paint(colori[i % 2], .7, 0), era, self)
			pezzo.rotation.y = a
		# Canaline dei cavi dal Pendolo alle pareti.
		for x in [-7.0, 7.0]:
			_box(Vector3(x * .5, 5.015, PENDOLO_POS.z), Vector3(absf(x) - 2.0, .03, .5), _paint(Color("#2b2f2e"), .8, .3), era, self)
		_prop("signal_patch_panel", Vector3(-9.3, 6.4, -150.0), 90, era)
		_prop("breaker_panel", Vector3(-9.1, FLOOR, -158.8), 90, era, Vector3(.75, 1.84, .51))
		_prop("battery_bank", Vector3(-8.55, FLOOR, -160.0), 90, era, Vector3(1.2, 1.4, .8))
		_prop("centrifugal_blower", Vector3(0.0, FLOOR, -164.9), 0, era, Vector3(1.2, 1.3, 1.0))
		_prop("shift_wall_clock", Vector3(0, 9.2, CAMERA_Z.y + .2), 180, era)
		_prop("emergency_wall_beacon", Vector3(-7.8, 10.9, CAMERA_Z.x - .32), 180, era)
	# Prima: postazioni degli operatori, monitor accesi, cartelle.
	# La postazione di monitoraggio (Game/Laboratorio/modelli), rivolta verso il Pendolo.
	for era in [BEFORE, AFTER]:
		var postazione: Node3D = load("res://Game/Laboratorio/modelli/postazione_monitoraggio_%s.glb" % ["before", "after"][era]).instantiate()
		add_child(postazione)
		postazione.position = Vector3(-6.7, FLOOR, -152.5)
		postazione.rotation_degrees.y = 90
		_stratum(postazione, era)
	_prop("inspection_clipboard", Vector3(-6.45, 5.76, -151.6), 100, BEFORE)
	_prop("enamel_mess_mug", Vector3(-6.4, 5.76, -153.4), 0, BEFORE)
	_prop("operator_stool", Vector3(-5.6, FLOOR, -152.4), 90, BEFORE, Vector3(.45, .9, .45))
	_prop("inspection_clipboard", Vector3(6.3, 6.4, -144.6), 180, BEFORE)
	# Dopo: le stesse postazioni crollate, il bivacco del tentativo 05, detriti e radici.
	var sgabello := _prop("operator_stool", Vector3(-5.0, FLOOR, -150.6), 20, AFTER)
	sgabello.rotation_degrees.z = 88
	sgabello.global_position.y += FLOOR + .004 - (sgabello.global_transform * game.aabb_locale(sgabello)).position.y
	_prop("strapped_bedroll", Vector3(-6.2, FLOOR, -162.6), 10, AFTER)
	_prop("emergency_lantern", Vector3(-5.2, FLOOR, -162.0), 30, AFTER)
	_light(Vector3(-5.2, 5.6, -162.0), Color("#ffb46a"), .8, 3.6, AFTER)
	_prop("shelter_flask", Vector3(-5.5, FLOOR, -162.9), 0, AFTER)
	_prop("opened_ration_tin", Vector3(-6.8, FLOOR, -161.9), 0, AFTER)
	_prop("broken_concrete_cluster", Vector3(2.8, FLOOR, -149.6), 30, AFTER)
	_prop("broken_concrete_cluster", Vector3(-2.3, FLOOR, -159.9), -60, AFTER)
	_prop("broken_concrete_cluster", Vector3(4.2, FLOOR, -161.0), 10, AFTER)
	_prop("bent_air_louvre", Vector3(-2.2, 5.1, -147.2), 30, AFTER).rotation_degrees.x = 80
	_puddle(Vector3(-2.0, 5.03, -158.0), Vector2(6.0, 5.0))
	_puddle(Vector3(3.6, 5.03, -146.6), Vector2(3.0, 4.0))
	_plant("Vegetation_HangingVines_Mature", Vector3(1.6, CAMERA_TETTO - .3, -152.0), 0, Vector3(1.6, 2.2, 1.6))
	_plant("Vegetation_HangingVines_Mature", Vector3(-1.2, CAMERA_TETTO - .3, -155.4), 120, Vector3(1.3, 1.9, 1.3))
	_plant("Vegetation_IvyPanel4m_Mature", Vector3(-9.3, FLOOR, -158.5), 90, Vector3(1.2, 1.4, 1.0))
	_plant("Vegetation_IvyPanel4m_Mature", Vector3(9.3, FLOOR, -156.0), -90, Vector3(1.1, 1.3, 1.0))
	_plant("Vegetation_MossCushion_Mature", Vector3(2.0, FLOOR, -158.8), 0, Vector3.ONE * 1.2)
	_plant("Vegetation_MossCushion_Mature", Vector3(-3.8, FLOOR, -149.0), 40, Vector3.ONE * .9)
	# Il mobiletto davanti alla cella, nelle due epoche (nel Prima senza foto).
	for era in [BEFORE, AFTER]:
		_prop("mobile_drawers", MOBILETTO, -90, era, Vector3(.5, .95, .5))
