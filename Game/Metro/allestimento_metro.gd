extends RefCounted
## Allestimento di Halden Cross e del Service Annex: cosa c'è in ogni settore, Prima e Dopo.
## Le posizioni sono indicative: `arredo_metro.gd` appoggia ogni pezzo su pavimento, muro o piano
## con i raggi e scarta quello che entrerebbe in muri o arredi. Tutto sta lungo i muri e negli
## angoli, fuori dal percorso.

const ARREDO := preload("res://Game/Metro/arredo_metro.gd")
const P := 0
const D := 1
const C := -1
const OVEST := Vector3(-1, 0, 0)
const EST := Vector3(1, 0, 0)
const NORD := Vector3(0, 0, -1)
const SUD := Vector3(0, 0, 1)

var a: ARREDO
var L: Node3D


func _init(livello: Node3D) -> void:
	L = livello
	a = ARREDO.new(livello)


## Lo stesso manifesto nelle due epoche: pulito nel Prima, consumato nel Dopo.
func manifesto(p: Vector3, verso: Vector3, nome: String, stacco := .012, cornice := true) -> void:
	for ep in [P, D]:
		a.manifesto(p, verso, ep, nome, 1.52, cornice, stacco)


func lanterna(p: Vector3) -> void:
	a.terra("c:emergency_lantern", p, 0, D, false)
	var luce := OmniLight3D.new()
	luce.position = p + Vector3(0, .35, 0)
	luce.light_color = Color("#ffc27a")
	luce.light_energy = .6
	luce.omni_range = 4.0
	luce.layers = L._bit(D)
	luce.light_cull_mask = L.L_COMUNE | L._bit(D)
	L.add_child(luce)


func rifiuti(punti: Array) -> void:
	# Un mucchietto per punto (sacco, scatola o cassetta), allineato al muro più vicino: angoli
	# retti con pochi gradi di scarto. Prima ruotavano di 67° l'uno dopo l'altro e sembravano
	# lanciati a caso.
	var tipi := ["p:trashbag", "p:cardboard_box_01", "p:trashbag", "p:plastic_crate_01"]
	for i in punti.size():
		a.terra(tipi[i % tipi.size()], punti[i], float((i % 2) * 90 + (i * 7) % 11 - 5), D)

func halden() -> void:
	for pezzo: Callable in pezzi_halden():
		pezzo.call()


## Settore per settore (il Metro sotto la Città arreda a fette: metro.gd). `senza_strada`: niente S0.
func pezzi_halden(senza_strada := false) -> Array[Callable]:
	var pezzi: Array[Callable] = [_atrio, _spogliatoio, _corridoio, _sala_pompe, _banchina_1, _banchina_2, _galleria,
			_cabina, a.resoconto]
	if not senza_strada:
		pezzi.push_front(_strada)
	return pezzi


func annex() -> void:
	_modelli_annex()
	_annex_banchina()
	_annex_atrio()
	_annex_posto_blocco()
	a.resoconto()


# --- Halden Cross ------------------------------------------------------------------------------

func _strada() -> void:
	for x in [-8.0, -4.0, 4.0, 8.0]:
		a.terra("c:security_bollard", Vector3(x, 0, 7.6), 0, C)
	# Prima: il cordone Temporal Ops in cima alla scala. Una garitta a ovest con la radio e le
	# valigette, una transenna davanti alla scala, il faro sul lato opposto puntato in basso.
	a.terra("c:checkpoint_hut", Vector3(-7.2, 0, 2.4), 90, P)
	a.terra("c:field_case", Vector3(-5.55, 0, 1.0), 85, P)
	a.sopra("c:field_radio", Vector3(-5.55, .5, 1.0), 90, P)
	a.terra("c:field_case", Vector3(-5.6, 0, 1.6), 100, P)
	a.terra("c:portable_antenna", Vector3(-5.6, 0, 3.6), 0, P)
	a.terra("c:road_barrier", Vector3(1.3, 0, 2.7), 0, P)
	a.terra("c:yard_floodlight", Vector3(5.6, 0, 2.2), -150, P)
	a.terra("o:Street_DumpsterOpen_Overgrown", Vector3(11.2, 0, -4.9), 0, D)
	for p: Vector3 in [Vector3(-6, 0, 4), Vector3(5, 0, -3), Vector3(-11, 0, -3), Vector3(9, 0, 6)]:
		a.terra("o:Vegetation_DriftLeaves_Mature", p, p.x * 40.0, D, false)
	for p: Vector3 in [Vector3(-13.2, 0, -5.4), Vector3(13.3, 0, -5.5)]:
		a.terra("o:Vegetation_MossCushion_Mature", p, p.x * 20.0, D, false)
	a.terra("p:old_tyre", Vector3(-3.6, 0, 5.0), 70, D)
	rifiuti([Vector3(6.5, 0, -5.5), Vector3(-10.5, 0, -5.4), Vector3(7.1, 0, -5.0), Vector3(-9.6, 0, -5.6)])
	# Pianerottolo della scala d'ingresso.
	a.terra("p:trashbag", Vector3(2.2, -2.5, -4.6), 30, D)
	a.terra("o:Vegetation_DriftLeaves_Mature", Vector3(-1.2, -2.5, -5.4), 10, D, false)


func _atrio() -> void:
	var y := -5.0
	# Prima: l'avviso del lockdown, le transenne e il materiale Temporal Ops.
	# Il cavalletto con l'avviso davanti ai tornelli; il controllo Temporal Ops sul lato d'ingresso
	# della linea dei tornelli (z −18): tavolo con radio e registro, sgabello, antenna e valigetta
	# contro il muro est; le casse impilate oltre i tornelli, accanto al distributore; le transenne
	# chiudono la testa delle scale mobili.
	a.terra("p:standing_chalkboard_01", Vector3(-5.0, y, -11.6), 15, P)
	a.terra("c:shelter_mess_table", Vector3(11.3, y, -16.95), 0, P)
	a.sopra("c:field_radio", Vector3(11.8, y + .9, -17.1), 180, P)
	a.sopra("c:night_shift_log", Vector3(10.9, y + .9, -16.9), 170, P)
	a.terra("c:operator_stool", Vector3(11.2, y, -15.6), 0, P)
	a.terra("c:portable_antenna", Vector3(13.95, y, -15.9), 0, P)
	a.terra("c:field_case", Vector3(13.8, y, -16.8), 90, P)
	for i in 3:
		a.terra("c:ration_supply_crate", Vector3(13.85, y, -24.2 - i * .55), 90, P)
	a.sopra("c:ration_supply_crate", Vector3(13.85, y + .35, -24.5), 88, P)
	a.terra("c:road_barrier", Vector3(-2.2, y, -33.0), 0, P)
	a.terra("c:road_barrier", Vector3(2.2, y, -33.0), 0, P)
	# Su entrambe le epoche: impianti a muro.
	a.muro("c:emergency_hose_cabinet", Vector3(-14.3, y + 1.0, -29.0), OVEST, C)
	a.muro("p:fire_alarm", Vector3(-14.3, y + 1.4, -27.8), OVEST, C)
	a.muro("p:security_camera_01", Vector3(-14.3, -1.6, -18.6), OVEST, C)
	a.muro("p:security_camera_01", Vector3(14.3, -1.6, -33.6), EST, C)
	a.muro("c:shift_wall_clock", Vector3(-4.6, -1.9, -34.0), NORD, C)
	manifesto(Vector3(-14.3, y + 1.75, -31.0), OVEST, "difesa")
	manifesto(Vector3(-14.3, y + 1.75, -23.5), OVEST, "orchestra")
	manifesto(Vector3(14.3, y + 1.75, -24.0), EST, "mercato")
	manifesto(Vector3(14.3, y + 1.75, -33.0), EST, "rete")
	manifesto(Vector3(-8.0, y + 1.75, -11.0), SUD, "radio")
	manifesto(Vector3(8.0, y + 1.75, -11.0), SUD, "osservatorio")
	# Dopo: crolli del controsoffitto, rifiuti e il bivacco di chi è passato prima.
	a.terra("o:Interior_CeilingFallen_Damp", Vector3(5.5, y, -30.5), 30, D)
	a.terra("o:Interior_CeilingFallen_Damp", Vector3(-9.0, y, -13.6), -20, D)
	a.terra("o:Interior_ShoppingCart_Damp", Vector3(9.5, y, -14.2), 120, D)
	rifiuti([Vector3(12.9, y, -11.0), Vector3(11.8, y, -11.2), Vector3(-12.5, y, -17.2),
			Vector3(-13.4, y, -17.6), Vector3(6.8, y, -33.6), Vector3(-6.2, y, -10.9)])
	a.terra("o:Survival_WedgeTent_Weathered", Vector3(-12.3, y, -31.7), 90, D)
	a.terra("o:Survival_StoneFireRing_Weathered", Vector3(-9.4, y, -29.0), 0, D, false)
	a.sopra("c:mess_cooking_pot", Vector3(-9.4, y + .5, -29.0), 30, D)
	a.terra("c:strapped_bedroll", Vector3(-11.0, y, -28.4), 80, D)
	a.terra("o:Survival_WaterJerrycan_Weathered", Vector3(-13.9, y, -29.4), 20, D)
	a.terra("c:opened_ration_tin", Vector3(-8.6, y, -28.4), 40, D, false)
	a.terra("c:opened_ration_tin", Vector3(-8.4, y, -29.8), 200, D, false)
	lanterna(Vector3(-10.4, y, -28.0))


func _spogliatoio() -> void:
	var y := -5.0
	# Lo spogliatoio del personale (x 15,3–21, z −34,4…−26), per zone come una sala vera:
	# - muro ovest: la porta, a nord l'attaccapanni (guscio) e l'armadietto del pronto soccorso,
	#   a sud l'angolo ristoro (modello staff_kitchenette) con il cestino;
	# - muro nord: gli armadietti a ovest, la scrivania del capoturno a est, l'orologio;
	# - muro est: altri armadietti e la bacheca dei turni (guscio) sopra la scrivania;
	# - al centro il tavolo della mensa con le sue panche; a sud la panca e il bagno.
	for i in 4:
		a.terra("c:vented_locker", Vector3(15.78 + i * .43, y, -34.12), 0, C)
		a.terra("c:vented_locker", Vector3(20.72, y, -30.05 - i * .43), -90, C)
	a.muro("c:shift_wall_clock", Vector3(16.42, -3.0, -34.0), NORD, C)
	a.muro("c:treatment_cabinet", Vector3(15.6, y + 1.55, -33.55), OVEST, C)
	a.muro("c:wall_intercom", Vector3(15.6, y + 1.45, -28.6), OVEST, C)
	# Scrivania del capoturno nell'angolo nord-est, sotto la bacheca dei turni.
	a.terra("p:metal_office_desk", Vector3(19.65, y, -33.92), 0, C)
	a.terra("c:operator_stool", Vector3(19.5, y, -33.05), 160, P)
	a.sopra("c:night_shift_log", Vector3(19.35, y + 1.0, -33.95), 10, P)
	a.sopra("c:task_lamp", Vector3(20.25, y + 1.0, -34.05), 200, P)
	a.sopra("p:vintage_radio_transceiver", Vector3(18.95, y + 1.0, -34.05), 5, P)
	a.sopra("c:interval_timer", Vector3(19.9, y + 1.0, -33.8), -20, P)
	# Il tavolo della mensa: tazze, thermos, vassoio; il registro dei turni (documento).
	a.terra("c:shelter_mess_table", Vector3(18.0, y, -31.2), 90, C)
	a.sopra("c:enamel_mess_mug", Vector3(17.7, y + 1.0, -30.75), 0, P)
	a.sopra("c:enamel_mess_mug", Vector3(18.3, y + 1.0, -31.85), 140, P)
	a.sopra("c:shelter_flask", Vector3(18.05, y + 1.0, -30.5), 0, P)
	a.sopra("c:enamel_tray", Vector3(17.95, y + 1.0, -32.0), 85, P)
	a.terra("c:field_canteen", Vector3(16.6, y, -26.35), 30, P)
	# Dopo: il controsoffitto è venuto giù nell'angolo nord-ovest (i calcinacci sono nel guscio),
	# qualcuno si è accampato sotto il tavolo, i rifiuti stanno accanto al cestino.
	a.terra("o:Interior_CeilingFallen_Damp", Vector3(16.6, y, -32.7), 70, D)
	a.terra("c:broken_concrete_cluster", Vector3(17.1, y, -33.3), 20, D, false)
	a.terra("c:strapped_bedroll", Vector3(18.0, y, -31.2), 90, D, false)
	a.terra("c:emergency_lantern", Vector3(18.75, y, -30.4), 0, D, false)
	a.terra("c:opened_ration_tin", Vector3(17.6, y, -30.3), 40, D, false)
	a.terra("p:trashbag", Vector3(16.0, y, -27.95), 40, D)
	a.terra("p:cardboard_box_01", Vector3(16.05, y, -28.9), 10, D)


func _corridoio() -> void:
	var o := -14.0
	var e := -15.6
	a.muro("c:emergency_hose_cabinet", Vector3(-12.0, o + 1.0, -56.6), SUD, C)
	a.muro("p:security_camera_01", Vector3(-25.0, -11.75, -56.6), SUD, C)
	a.muro("p:security_camera_01", Vector3(28.6, -12.3, -61.4), NORD, C)
	a.muro("c:incident_route_board", Vector3(-18.5, o + 1.6, -61.4), NORD, C)
	a.muro("p:fire_alarm", Vector3(-4.0, o + 1.4, -56.6), SUD, C)
	manifesto(Vector3(-23.0, o + 1.85, -61.4), NORD, "sicurezza")
	manifesto(Vector3(-7.0, o + 1.85, -61.4), NORD, "mercato")
	manifesto(Vector3(1.0, o + 1.85, -61.4), NORD, "radio")
	manifesto(Vector3(24.0, e + 1.85, -61.4), NORD, "orchestra")
	manifesto(Vector3(-16.0, o + 1.85, -56.6), SUD, "osservatorio")
	manifesto(Vector3(9.5, e + 1.85, -56.6), SUD, "difesa")
	manifesto(Vector3(17.0, e + 1.85, -56.6), SUD, "rete")
	rifiuti([Vector3(-24.5, o, -57.0), Vector3(-25.2, o, -57.5), Vector3(-4.6, o, -56.7),
			Vector3(20.5, e, -56.8), Vector3(22.6, e, -56.8)])
	a.terra("c:salvage_pallet", Vector3(-24.6, o, -61.0), 90, D)


func _sala_pompe() -> void:
	var y := -14.0
	a.terra("p:metal_tool_chest", Vector3(-27.2, y, -53.5), 180, C)
	a.sopra("c:spares_box", Vector3(-27.2, y + 1.0, -53.5), 10, C)
	a.terra("c:breaker_panel", Vector3(-28.7, y, -53.4), 180, C)
	a.muro("c:lockout_board", Vector3(-30.0, y + 1.5, -64.6), NORD, C)
	a.terra("c:field_cable_drum", Vector3(-34.5, y, -64.2), 0, C)
	a.terra("p:cement_bag", Vector3(-28.2, y, -64.3), 20, C)
	a.sopra("p:cement_bag", Vector3(-28.2, y + .5, -64.3), 35, C)
	a.terra("p:trashbag", Vector3(-27.4, y, -62.2), 70, D)


func _banchina_1() -> void:
	var y := -14.0
	# Prima: banchina pubblica chiusa. Il carrello di servizio parcheggiato in fondo, contro il
	# muro; impianti a muro.
	a.terra("c:platform_handcart", Vector3(-17.15, y, -121.5), 0, P)
	a.muro("c:emergency_hose_cabinet", Vector3(-17.4, y + 1.0, -88.0), OVEST, C)
	a.muro("p:security_camera_01", Vector3(-17.4, -10.7, -67.6), OVEST, C)
	a.muro("p:security_camera_01", Vector3(-17.6, -10.9, -100.0), OVEST, C)
	a.muro("p:fire_alarm", Vector3(-17.6, y + 1.4, -79.5), OVEST, C)
	a.muro("p:wall_clock", Vector3(-16.0, -11.2, -66.6), SUD, C)
	# Le cornici dei manifesti sono sulla parete del binario, di fronte alla banchina.
	var nomi := ["sicurezza", "osservatorio", "orchestra", "radio", "difesa"]
	for j in 5:
		manifesto(Vector3(-7.0, -12.58, -71.59 - 11.6 * j), EST, nomi[j], .04, false)
	# Dopo: il nido. Un solo bivacco, accanto alla seconda panchina: branda e sacco a pelo
	# paralleli al muro, la lanterna, i rifiuti nell'angolo del cestino.
	a.terra("c:shelter_cot", Vector3(-17.25, y, -86.4), 0, D)
	a.terra("c:strapped_bedroll", Vector3(-16.35, y, -86.6), 0, D, false)
	lanterna(Vector3(-17.4, y, -88.9))
	rifiuti([Vector3(-17.35, y, -82.8), Vector3(-17.3, y, -82.1)])

func _banchina_2() -> void:
	var y := -14.0
	# Prima: la banchina presa da Temporal Operations. Due punti, raccolti, non sparsi:
	# - il posto di controllo vicino al cancello (tavolo e sedia del guscio, soldato): radio sul
	#   tavolo, casse impilate e antenna contro il muro, il faro da cantiere rivolto al treno;
	# - il punto medico a metà banchina: barella parallela al muro, borsa, cassa di razioni.
	a.terra("c:field_case", Vector3(14.5, y, -72.4), 0, P)
	a.sopra("c:field_case", Vector3(14.5, y + .4, -72.4), 0, P)
	a.terra("c:portable_antenna", Vector3(14.55, y, -73.6), -90, P)
	a.sopra("c:field_radio", Vector3(14.1, y + 1.2, -70.3), -90, P)
	a.terra("c:yard_floodlight", Vector3(14.5, y, -75.2), -90, P)
	# Il faro è acceso: un fascio freddo dall'alto sulle fiancate del treno speciale.
	var faro := SpotLight3D.new()
	faro.light_color = Color("#e9f0ff")
	faro.light_energy = 2.2
	faro.spot_range = 16.0
	faro.spot_angle = 26.0
	faro.spot_attenuation = .8
	faro.shadow_enabled = true
	faro.layers = L._bit(P)
	faro.light_cull_mask = L.L_COMUNE | L._bit(P)
	L.add_child(faro)
	faro.position = Vector3(14.2, y + 3.4, -75.2)
	faro.look_at(Vector3(7.5, y + .6, -86.0))
	a.terra("c:rescue_stretcher", Vector3(14.35, y, -102.6), 0, P)
	a.sopra("c:medical_pannier", Vector3(14.35, y + .6, -102.9), 0, P)
	a.terra("c:ration_supply_crate", Vector3(14.5, y, -105.0), 0, P)
	a.terra("c:ration_supply_crate", Vector3(14.5, y, -105.9), 0, P)
	for j in 5:
		manifesto(Vector3(4.9, -12.58, -71.59 - 11.6 * j), OVEST, ["rete", "mercato", "sicurezza", "difesa", "radio"][j], .04, false)
	a.muro("p:wall_clock", Vector3(10.0, -11.2, -66.6), SUD, C)
	a.muro("p:security_camera_01", Vector3(14.6, -10.9, -112.0), EST, C)
	a.muro("p:fire_alarm", Vector3(14.6, y + 1.4, -86.0), EST, C)
	# Dopo: rifiuti solo accanto al cestino in fondo.
	rifiuti([Vector3(14.5, y, -117.3), Vector3(14.45, y, -116.6)])

func _galleria() -> void:
	var y := -14.0
	# Lampade a gabbia sul muro ovest ogni 6 m: luce calda nel Prima, spente nel Dopo.
	# Sui metri dispari: sui pari ci sono le centine.
	var z := -75.0
	while z > -127.0:
		if absf(z + 88.0) > 2.5:
			lampada(Vector3(32.3, -12.1, z), OVEST)
		z -= 6.0
	for zz in [-129.5]:
		for xx in [22.0, 28.0]:
			lampada(Vector3(xx, -12.1, -130.7), SUD)
	# Nicchie di rifugio: telefono a magnete (gallery_fittings, posato dalla stazione) ed estintore.
	for zn in [-80.0, -95.0, -110.0]:
		a.terra("p:korean_fire_extinguisher_01", Vector3(35.75, y, zn + .35), -90, C)
	for zb in [-75.0, -105.0, -121.0]:
		a.muro("c:emergency_wall_beacon", Vector3(34.3, -11.5, zb), EST, C)
	# Atrio stagno: panca, manichetta, quadro dei turni di manutenzione.
	a.muro("c:emergency_hose_cabinet", Vector3(34.4, -15.6 + 1.0, -58.2), EST, C)
	a.muro("c:lockout_board", Vector3(34.6, -15.6 + 1.5, -56.4), SUD, C)
	# Magazzino: scaffali, bobina e tavola degli attrezzi sono store_shelving (stazione). Qui il
	# banco con la morsa contro il muro est, il quadro elettrico e le casse.
	a.terra("c:vise_workbench", Vector3(38.55, y, -101.0), -90, C)
	a.sopra("c:field_tool_tote", Vector3(38.5, y + 1.0, -101.6), 80, C)
	a.sopra("c:moving_coil_meter", Vector3(38.5, y + 1.0, -100.4), -90, P)
	a.muro("c:breaker_panel", Vector3(35.6, y + 1.5, -99.6), OVEST, C)
	a.terra("c:battery_bank", Vector3(35.5, y, -99.6), 90, C)
	a.terra("c:ration_supply_crate", Vector3(38.45, y, -98.85), 90, C)
	a.terra("c:spares_box", Vector3(38.5, y, -99.8), 10, P)
	# Il carrello e una bobina parcheggiati nel corridoio della cabina, contro il muro nord: la
	# galleria di servizio resta libera.
	a.terra("c:platform_handcart", Vector3(21.2, y, -128.45), 90, P)
	a.terra("c:field_cable_drum", Vector3(30.9, y, -128.5), 0, C)
	# Luce del magazzino: una lampada a sospensione nel Prima; nel Dopo il faro da cantiere di
	# chi l'ha saccheggiato, ancora acceso a batteria.
	a.soffitto("p:hanging_industrial_lamp", Vector3(37.0, -12.5, -101.0), 0, P, .45)
	luce_stanza(Vector3(37.0, -11.75, -101.0), Color("#ffe2b8"), .9, 6.0, P)
	# Dopo: il faro da cantiere dei saccheggiatori, fuori dalla porta, puntato dentro.
	a.terra("c:salvage_work_light", Vector3(34.55, y, -103.0), -60, D)
	luce_stanza(Vector3(35.6, y + 1.3, -102.3), Color("#f4e4c0"), .55, 5.5, D)
	# Dopo: i calcinacci solo sotto lo squarcio del muro est (z −86…−90), dove sono caduti.
	a.terra("c:broken_concrete_cluster", Vector3(34.3, y, -91.2), 0, D, false)
	rifiuti([Vector3(34.6, -15.6, -60.9)])


func luce_stanza(p: Vector3, colore: Color, energia: float, raggio: float, ep: int) -> void:
	var luce := OmniLight3D.new()
	luce.position = p
	luce.light_color = colore
	luce.light_energy = energia
	luce.omni_range = raggio
	luce.shadow_enabled = true
	luce.shadow_bias = .06
	luce.layers = L._bit(ep)
	luce.light_cull_mask = L.L_COMUNE | L._bit(ep)
	L.add_child(luce)


## Lampada da galleria a muro: accesa (luce calda, con ombre) nel Prima, spenta nel Dopo.
func lampada(p: Vector3, verso: Vector3) -> void:
	for ep in [P, D]:
		a.muro("p:industrial_wall_lamp", p, verso, ep)
	var luce := OmniLight3D.new()
	luce.position = p - verso * .35 + Vector3(0, -.15, 0)
	luce.light_color = Color("#ffe6c4")
	luce.light_energy = .7
	luce.omni_range = 6.5
	luce.shadow_enabled = true
	luce.shadow_bias = .06
	luce.layers = L._bit(P)
	luce.light_cull_mask = L.L_COMUNE | L._bit(P)
	L.add_child(luce)


func _cabina() -> void:
	var y := -14.0
	a.muro("c:shift_wall_clock", Vector3(16.5, -11.8, -133.0), NORD, C)
	# Il posto del segnalatore: sgabello, microfono, lampada e registro al banco.
	a.terra("c:operator_stool", Vector3(13.4, y, -128.4), 20, P)
	a.terra("c:operator_stool", Vector3(13.0, y, -128.9), 140, D)
	a.sopra("c:dispatch_microphone", Vector3(14.25, y + 1.0, -127.3), 160, P)
	a.sopra("c:task_lamp", Vector3(11.8, y + 1.0, -127.2), 200, P)
	a.sopra("c:enamel_mess_mug", Vector3(11.55, y + 1.0, -127.5), 0, P)
	# Muro est: allarme a manovella e quadro dei circuiti accanto alla porta.
	a.muro("c:hand_crank_alarm", Vector3(17.9, y + 1.5, -128.1), EST, C)
	a.muro("c:signal_patch_panel", Vector3(17.9, y + 1.4, -131.0), EST, C)
	a.terra("c:field_case", Vector3(17.4, y, -133.0), 90, C)
	# Dopo: il bivacco di Attempt 02 (materasso e fornello nel guscio): pentola sul fornello,
	# borraccia e scatolette in fila accanto al materasso.
	a.terra("c:mess_cooking_pot", Vector3(16.25, y, -131.85), 0, D, false)
	a.terra("c:field_canteen", Vector3(17.45, y, -131.95), 0, D, false)
	a.terra("c:opened_ration_tin", Vector3(15.6, y, -132.75), 0, D, false)
	a.terra("c:opened_ration_tin", Vector3(15.6, y, -132.45), 90, D, false)


# --- Service Annex -------------------------------------------------------------------------------

func _annex_banchina() -> void:
	var y := 0.0
	# Non è una stazione pubblica: niente pubblicità, solo impianti e avvisi di servizio.
	a.muro("p:security_camera_01", Vector3(-8.0, 2.6, -4.0), OVEST, C)
	a.muro("c:emergency_hose_cabinet", Vector3(-8.0, y + 1.0, -12.0), OVEST, C)
	a.muro("c:shift_wall_clock", Vector3(-8.4, 2.55, -26.0), OVEST, C)
	a.muro("c:incident_route_board", Vector3(-8.4, y + 1.6, -40.5), OVEST, C)
	a.muro("p:fire_alarm", Vector3(-8.4, y + 1.4, -15.5), OVEST, C)
	# Prima: il ricevimento del convoglio. I passeggeri sono scesi dalla carrozza centrale e sono
	# stati incanalati verso le due aperture dell'atrio; la metà nord della banchina è chiusa da
	# una fila di barriere a rete. La cassa dei documenti, il bagaglio, le sedute, il tabellone e la
	# corsia davanti al banco sono modelli propri (`_modelli_annex()`).
	for i in 4:
		a.terra("c:pedestrian_mesh_gate", Vector3(-7.65 + i * 1.62, y, -36.6), 0, P)
	# A sud due transenne chiudono la banchina oltre la prima apertura.
	a.terra("c:road_barrier", Vector3(-7.15, y, -15.4), 0, P)
	a.terra("c:road_barrier", Vector3(-4.6, y, -15.4), 0, P)
	# Dopo: la metà nord allagata, il crollo della volta in fondo, i rifiuti lungo il muro.
	a.terra("o:Interior_CeilingFallen_Damp", Vector3(-5.5, y, -48.5), 15, D)
	a.terra("c:broken_concrete_cluster", Vector3(-7.4, y, -50.6), 0, D, false)
	a.terra("c:broken_concrete_cluster", Vector3(-3.4, y, -47.2), 70, D, false)
	a.terra("c:salvage_pallet", Vector3(-7.6, y, -9.5), 90, D)
	rifiuti([Vector3(-7.8, y, -15.0), Vector3(-7.9, y, -36.0), Vector3(-7.7, y, -28.6)])
	_acqua_annex()


## I modelli fatti per l'Annex (Produzione/Metro/PROMPT_ANNEX.md), in posizione fissa: vanno
## posati prima dell'arredo generico, che poi li evita.
var kit_banco: Array[Node3D] = [null, null]


func _modelli_annex() -> void:
	var st: Variant = L.get("st")
	for ep in [P, D]:
		# La cassa dei documenti del convoglio, sul carrello, accanto al bagaglio.
		st._istanza(_modello("records_crate_nt065", ep), _posa(Vector3(-7.75, 0, -22.9), 90.0), ep)
		# La corsia a colonnine che porta al banco dall'apertura sud dell'atrio.
		st._istanza(_modello("queue_barrier_set", ep), _posa(Vector3(-15.0, 0, -24.0), 90.0), ep)
		# Sedute d'attesa contro il muro di fondo della banchina, ai due capi.
		st._istanza(_modello("waiting_bench_row", ep), _posa(Vector3(-8.15, 0, -6.5), 90.0), ep)
		st._istanza(_modello("waiting_bench_row", ep), _posa(Vector3(-8.15, 0, -44.0), 90.0), ep)
		# Il tabellone degli arrivi appeso nell'atrio, di fronte alle due aperture: chi entra dalla
		# banchina lo ha davanti.
		var tab: Node3D = st._istanza(_modello("arrivals_board", ep), _posa(Vector3(-12.6, _soffitto(Vector3(-12.6, 2.0, -26.0), 4.0), -26.0), 90.0), ep)
		if ep == P:
			var schermo := tab.find_child("Screen", true, false) as Node3D
			if schermo:
				var t: Label3D = st.insegna("ARRIVALS\nNT-065   NORTH TRANSFER   05:47   ARRIVED\nLINE S   T.O. SPECIAL        06:10   P1", Vector3.ZERO, 0, .0022, Color("#ffb347"), P)
				t.reparent(schermo, false)
				t.position = Vector3(0, 0, .012)
				t.rotation = Vector3.ZERO
		# La dotazione del banco sul piano (il banco è girato con il fronte verso +X).
		var piano := _piano(Vector3(-18.5, 1.6, -24.0), ep)
		kit_banco[ep] = st._istanza(_modello("to_reception_kit", ep), _posa(Vector3(-18.5, piano, -24.0), 90.0), ep)
		# Il camion T.O. nel cortile, lungo il muro est, con la sponda verso la porta blindata.
		st._istanza(_modello("to_truck", ep), _posa(Vector3(-12.6, 8.0, -70.8), 180.0), ep)
	# Il bagaglio del convoglio, anni dopo; i detriti della metà allagata.
	st.ancora("A_luggage_nt065_1", "luggage_nt065", D)
	st._istanza(_modello("flood_debris_kit", D), _posa(Vector3(-5.3, 0, -42.5), 0.0), D)


func _modello(nome: String, ep: int) -> String:
	return "res://Game/Metro/modelli/%s_%s.glb" % [nome, "after" if ep == D else "before"]


func _posa(p: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)


## Quota del piano più alto sotto `p` (entro 1,5 m), nell'epoca `ep`.
func _piano(p: Vector3, ep: int) -> float:
	var r := L.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -1.5, 0), L.L_COMUNE | L.L_EPOCA[ep]))
	return r.position.y if r else p.y - 1.0


## Quota del soffitto sopra `p`, o `altrimenti`.
func _soffitto(p: Vector3, altrimenti: float) -> float:
	var r := L.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(p, p + Vector3(0, 4.0, 0), L.L_COMUNE | L.L_EPOCA[0]))
	return r.position.y if r else altrimenti


## Nel Dopo la metà nord della banchina è sotto un velo d'acqua e la fossa del binario è piena.
func _acqua_annex() -> void:
	var st: Variant = L.get("st")
	if st == null or st.get("acqua") == null:
		return
	var piano := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(11.1, 24.0)
	piano.mesh = pm
	piano.material_override = st.acqua
	piano.position = Vector3(-2.95, .045, -42.0)
	piano.layers = L._bit(D)
	piano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	L.add_child(piano)


func _annex_atrio() -> void:
	var y := 0.0
	# Muro ovest: archivio del ricevimento (schedario, cassettiera, armadio dei disegni).
	a.terra("o:Interior_ArchiveCabinet_Damp", Vector3(-21.5, y, -15.2), 90, C)
	a.terra("c:drawing_cabinet", Vector3(-21.6, y, -16.6), 90, C)
	a.terra("c:mobile_drawers", Vector3(-21.6, y, -17.6), 90, C)
	a.muro("c:incident_route_board", Vector3(-21.4, y + 1.6, -30.0), OVEST, C)
	# Il banco Temporal Ops (fronte verso la banchina): sgabello dietro; la dotazione sul piano è
	# `to_reception_kit`.
	a.terra("c:operator_stool", Vector3(-19.7, y, -24.0), 80, P)
	a.terra("c:field_case", Vector3(-19.6, y, -25.6), 0, P)
	a.terra("o:Interior_SwivelChair_Damp", Vector3(-20.2, y, -22.4), 200, D)
	# Il cancello magnetico: citofono e telecamera accanto al vano.
	a.muro("c:wall_intercom", Vector3(-14.7, y + 1.45, -37.0), NORD, C)
	a.muro("p:security_camera_01", Vector3(-19.0, 3.3, -37.0), NORD, C)
	# Dopo: i calcinacci e i graffi attorno al cancello, rifiuti lungo i muri.
	a.terra("c:broken_concrete_cluster", Vector3(-13.6, y, -37.0), 30, D, false)
	rifiuti([Vector3(-21.3, y, -36.8), Vector3(-9.2, y, -14.6), Vector3(-12.6, y, -37.4)])


func _annex_posto_blocco() -> void:
	var y := 8.0
	a.muro("p:security_camera_01", Vector3(-11.4, 10.6, -56.5), EST, C)
	a.terra("c:yard_floodlight", Vector3(-20.6, y, -72.6), 30, C)
	a.terra("c:security_bollard", Vector3(-19.0, y, -66.6), 0, C)
	a.terra("c:security_bollard", Vector3(-13.8, y, -66.6), 0, C)
	a.terra("o:Vegetation_DriftLeaves_Mature", Vector3(-15.0, y, -68.5), 30, D, false)
	a.terra("o:Vegetation_MossCushion_Mature", Vector3(-20.0, y, -72.0), 0, D, false)
