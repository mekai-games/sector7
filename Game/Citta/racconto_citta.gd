extends RefCounted
## Il racconto della città e i suoi punti forti, secondo i principi delle città abbandonate dei grandi
## giochi del genere (studiati, non copiati):
## - ogni spazio ha una storia (l'evacuazione congelata, il saccheggio, chi ha vissuto lì dopo) e un oggetto
##   che la racconta: manifesti, scritte dei sopravvissuti, una foto lasciata su una panchina, corpi;
## - un pezzo forte per zona (l'albero cresciuto dentro un'auto, il taxi piantato nella pensilina);
## - la luce guida: un fascio caldo sulla prossima meta, una luce fredda dove dormono le creature;
## - un punto di riferimento con una sagoma riconoscibile (il serbatoio sui tetti, la torre che pende);
## - suoni puntuali: gocce sotto i rampicanti e le pensiline, calcinacci tra le rovine.

const SCRITTE := preload("res://Game/Nucleo/scritte.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const T := preload("res://Game/Citta/testi_citta.gd")
const CADAVERI := preload("res://Game/Fase1/effetti/cadaveri.gd")

## Punti dove gocciola nel Dopo (rampicanti, pensiline, crolli) e dove ogni tanto cade qualcosa.
const GOCCE := [Vector3(17.5, 2.4, -9.4), Vector3(-30.5, 2.0, -112.4), Vector3(35.0, 3.3, -50.0),
		Vector3(-40, 2.6, -78.2), Vector3(50.0, 1.8, -88.0), Vector3(-34, 2.8, -7.8)]
const CROLLI := [Vector3(-52, 4.0, -20), Vector3(52, 3.0, -18), Vector3(-56, 3.0, -120)]


static func costruisci(l: Node3D) -> void:
	var k = l.k
	_manifesti(k)
	_scritte(k)
	_pezzi_forti(l, k)
	_momento(l, k)
	_corpi(l)
	_bivacco(k)
	_luci_guida(k)
	_riferimenti(k)


# --- Manifesti dell'evacuazione -----------------------------------------------------------------

## Foglio di carta su un muro o una rete: nel Prima nuovo, nel Dopo sbiadito, macchiato, a volte strappato.
static func manifesto(k, p: Vector3, yaw: float, testo: String, ep: int, colore_carta := Color("#efe9d6"),
		inchiostro := Color("#26303e"), dim := Vector2(.55, .75)) -> void:
	if ep == DOPO:
		colore_carta = colore_carta.darkened(.42).lerp(Color("#6f6a55"), .35)
		inchiostro = inchiostro.lightened(.25).lerp(Color("#3a3630"), .4)
		dim *= .94
	k.targa(testo, p, yaw, dim, colore_carta, inchiostro, ep, 30)


static func _manifesti(k) -> void:
	var avvisi := [
		"EVACUATION ORDER\n\nALL RESIDENTS\nREPORT TO THE\nNORTH TRANSFER PENS\n\nONE BAG PER PERSON",
		"CITY OF CALDER\n\nCURFEW 20:00\n\nBY ORDER OF THE\nEMERGENCY OFFICE",
		"BOIL ALL WATER\n\nDO NOT DRINK\nFROM THE TAPS\nUNTIL FURTHER NOTICE",
		"MISSING\n\nNORA HALE, 9\nRED COAT\nLAST SEEN\nCALDER SQUARE 05:20",
		"LINE 2 CLOSED\n\nTEMPORAL OPERATIONS\nSERVICE ONLY",
	]
	# Sui muri lisci: il muretto del cortile (lato strada), il posto di polizia (viale e piazza), la stazione.
	# Tra le lesene (ogni 4 m) e lontano dalle finestre (ovest: z -36, -52, -64, -70) e dalle porte.
	var punti := [[Vector3(-44.0, 1.6, -8.3), 180.0], [Vector3(-26.0, 1.55, -8.3), 180.0], [Vector3(-46.5, 1.5, -8.3), 180.0],
			[Vector3(30.0, 1.5, -40.3), -90.0], [Vector3(30.0, 1.55, -48.0), -90.0], [Vector3(30.0, 1.5, -56.0), -90.0],
			[Vector3(42.0, 1.6, -76.0), 180.0], [Vector3(50.0, 1.5, -76.0), 180.0], [Vector3(54.0, 1.55, -76.0), 180.0]]
	for i in range(punti.size()):
		var testo: String = avvisi[i % avvisi.size()]
		var carta := Color("#f2d9d4") if testo.begins_with("MISSING") else Color("#efe9d6")
		manifesto(k, punti[i][0], punti[i][1], testo, PRIMA, carta)
		# Nel Dopo ne restano due su tre, sbiaditi e un po' storti.
		if i % 3 != 2:
			manifesto(k, punti[i][0] + Vector3(0, -.06 * (i % 2), 0), punti[i][1], testo, DOPO, carta)


# --- Scritte dei sopravvissuti (Dopo) ------------------------------------------------------------------

static var _vernice: Font


## Carattere a mano (Caveat, già nel gioco) ingrossato: fa da vernice spray.
static func _font_vernice() -> Font:
	if _vernice == null:
		var f := FontVariation.new()
		f.base_font = load("res://Game/UI/font/Caveat-wght.ttf")
		f.variation_embolden = .9
		_vernice = f
	return _vernice


## Scritta a vernice spray su un muro: grande, storta, colata.
static func scritta(k, p: Vector3, yaw: float, testo: String, colore := Color("#a8241a"), altezza := .42, giro := 0.0) -> void:
	var nodo := Node3D.new()
	k.l.add_child(nodo)
	nodo.rotation.y = deg_to_rad(yaw)
	nodo.position = p + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, .012)
	var vernice := Label3D.new()
	vernice.text = testo
	vernice.font = _font_vernice()
	vernice.font_size = 96
	vernice.outline_size = 0
	vernice.pixel_size = altezza / 96.0
	vernice.modulate = Color(colore, .88)
	vernice.shaded = true
	vernice.double_sided = false
	vernice.rotation.z = deg_to_rad(giro)
	nodo.add_child(vernice)
	k.l._strato(nodo, DOPO)
	SCRITTE.dopo(vernice, "vernice")


static func _scritte(k) -> void:
	# Il tentativo 05 ha segnato la strada verso il posto di polizia (verso est, poi a destra nel viale).
	scritta(k, Vector3(-41.2, 1.9, -8.3), 180, "05  ←", Color("#d6d0bd"), .62, -3.0)
	scritta(k, Vector3(34.0, 1.8, -32.0), 0, "POLICE  ←", Color("#c8c2b0"), .36, 2.0)
	scritta(k, Vector3(30.0, 2.45, -47.6), -90, "05:\nKEYS INSIDE", Color("#c8c2b0"), .28, -2.0)
	scritta(k, Vector3(46.0, 1.95, -76.0), 180, "DON'T STOP\nAT THE FOUNTAIN", Color("#cf3420"), .3, 1.5)
	scritta(k, Vector3(42.0, 2.55, -76.0), 180, "THEY SLEEP\nIN THE CHOPPER", Color("#cf3420"), .24, -2.0)
	# Chi è venuto prima: avvisi per gli altri.
	scritta(k, Vector3(-26.4, 1.25, -7.7), 0, "NO WATER HERE", Color("#d8d2c2"), .3, 2.0)
	scritta(k, Vector3(38.0, 1.2, -32.0), 0, "DEAD INSIDE", Color("#a8241a"), .34, -4.0)


# --- Pezzi forti ------------------------------------------------------------------------------------------

static func _pezzi_forti(l: Node3D, k) -> void:
	# L'albero cresciuto dentro un'auto: il fico della piazza ovest ha sollevato e stretto una berlina.
	# Voluto: il tronco passa nell'abitacolo (meta "a_muro" per il controllo delle compenetrazioni).
	var auto: Node3D = k.veicolo("Vehicle_Sedan_Overgrown", Vector3(-30.6, 0, -112.6), 35, DOPO)
	auto.rotation_degrees.z = 6.0
	auto.position.y = .1
	auto.set_meta("a_muro", true)
	k.ph("root_cluster_02", Vector3(-31.6, 0, -111.0), 80, DOPO, false, 3.2).set_meta("a_muro", true)
	k.ph("single_root", Vector3(-29.4, 0, -114.0), 200, DOPO, false, 2.6).set_meta("a_muro", true)


## Il momento congelato: sulla panchina accanto al monumento, la foto di una famiglia.
## Nel Dopo la stessa foto è a terra, nel muschio.
static func _momento(l: Node3D, k) -> void:
	var panchina := Vector3(-8.0, 0, -96.0)
	k.pacchetto("Pickup_FramedPhoto_Prima", panchina + Vector3(-.3, .51, -.1), 160, PRIMA)
	k.pacchetto("Pickup_FramedPhoto_Dopo", panchina + Vector3(-.4, .0, .9), 20, DOPO)
	l.usabile(panchina + Vector3(-.4, .5, .5), Vector3(1.2, .8, 1.2), COMUNE,
			func(): return "Look at the photo",
			func():
				if l.epoca == PRIMA:
					l.messaggio("A family on the steps of Calder Square station. On the back: \"Wait for us at the fountain.\"")
				else:
					l.messaggio("The same photo, face down in the moss. Nobody came back for it."))


## I corpi del convoglio (Dopo): chi non è salito sugli autobus.
static func _corpi(l: Node3D) -> void:
	var cadaveri := CADAVERI.new(null, null)
	cadaveri.rng.seed = 4141
	var niente := func(_t: String, _c: Vector3, _n: Vector3, _a: float, _b: float, _g: float, _f: float) -> void:
		pass
	for c: Array in [["Male_Adult_12", Vector3(10.4, 0, -13.4), Vector3(1, 0, .3), "fianco"],
			["Female_Adult_04", Vector3(-23.6, 0, -27.2), Vector3(.4, 0, -1), "prono"],
			["Male_Adult_07", Vector3(-48.4, 0, -126.0), Vector3(1, 0, .2), "supino"]]:
		if not ResourceLoader.exists("res://Catalogo/Civili/%s.glb" % c[0]):
			continue
		var corpo: Node3D = cadaveri.corpo_in(l, 0.0, c[0], c[1], c[2], c[3], {}, niente)
		l._strato(corpo, DOPO)


## Il bivacco della piazza, vissuto: scatolette e bottiglia accanto al fuoco, il sacco a pelo, le tacche dei giorni.
static func _bivacco(k) -> void:
	k.oxy("Survival", "Canned_Stew", Vector3(50.2, 0, -90.9), 0, DOPO)
	k.oxy("Survival", "Canned_Fish", Vector3(50.45, 0, -91.35), 60, DOPO)
	k.oxy("Survival", "Glass_Bottle", Vector3(50.1, 0, -91.75), 0, DOPO)
	# Il sacco a pelo, inzuppato e sporco come tutto il resto del campo.
	_tingi(k.glb("res://Game/Mondo/modelli/sacco_a_pelo.glb", Vector3(47.0, 0, -90.9), 0, DOPO), Color("#5b5f4a"))
	# Le braci ancora calde: qualcuno è passato da poco.
	k.luce(Vector3(49.0, .45, -91.0), Color("#ff8a3c"), .7, 4.5, DOPO).set_meta("fuoco", true)
	# Le tacche sulla barricata, dal lato del campo.
	scritta(k, Vector3(57.44, 1.2, -84.0), -90, "IIII IIII III", Color("#d8d2c2"), .13, 0.0)


## Scurisce e sporca i materiali di un modello (copie: l'originale resta com'è per gli altri livelli).
static func _tingi(nodo: Node3D, tinta: Color) -> void:
	for m in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for i in range(mi.get_surface_override_material_count()):
			var base := mi.get_active_material(i) as BaseMaterial3D
			if base:
				var copia := base.duplicate() as BaseMaterial3D
				copia.albedo_color = base.albedo_color * tinta
				copia.roughness = 1.0
				mi.set_surface_override_material(i, copia)


# --- Luce che guida ---------------------------------------------------------------------------------------

## Fascio caldo nella bruma (luce a cono con nebbia volumetrica): cade dove bisogna andare.
static func fascio(k, da: Vector3, verso: Vector3, colore: Color, energia: float, angolo: float, ep: int) -> SpotLight3D:
	var s := SpotLight3D.new()
	s.light_color = colore
	s.light_energy = energia
	s.spot_angle = angolo
	s.spot_range = da.distance_to(verso) * 1.4
	s.spot_attenuation = .6
	s.light_volumetric_fog_energy = 3.0
	s.shadow_enabled = true
	k.l.add_child(s)
	s.look_at_from_position(da, verso, Vector3.UP if absf((verso - da).normalized().y) < .98 else Vector3.FORWARD)
	k.l._strato(s, ep)
	s.light_cull_mask = k.l.L_COMUNE | k.l._bit(ep)
	return s


static func _luci_guida(k) -> void:
	# Dopo: la luce calda che entra tra i palazzi sulla porta del posto di polizia e sulle scale della Line 2.
	fascio(k, Vector3(18.0, 16.0, -52.0), Vector3(30.0, 0, -44.0), Color("#ffcf9a"), 7.0, 14.0, DOPO)
	fascio(k, Vector3(10.0, 18.0, -112.0), Vector3(0, 0, -124.0), Color("#ffd2a0"), 6.0, 12.0, DOPO)
	# Dopo: la luce fredda e tremolante del faro militare rimasto acceso nel relitto (la tana del branco).
	var freddo: OmniLight3D = k.luce(Vector3(45.0, 1.6, -110.0), Color("#b8d2ff"), 1.8, 11.0, DOPO)
	freddo.set_meta("tremola", true)


## Sagome riconoscibili sui tetti: il serbatoio dell'acqua e il cartellone (nelle due epoche).
static func _riferimenti(k) -> void:
	for ep in [PRIMA, DOPO]:
		k.kit("Tower_WaterTank_Overgrown", Vector3(-34, 17.5, -150), 20, ep)
		k.kit("Tower_RoofBillboard_Overgrown", Vector3(40, 21.0, -150), 0, ep)
		k.kit("Tower_Antenna_Overgrown", Vector3(-70, 17.5, -110), 0, ep)
