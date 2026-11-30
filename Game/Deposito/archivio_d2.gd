extends RefCounted
## Records Store D2, l'ala ovest lungo Spedizioni, e il deposito M4 da cui si entra.
##
## Nel Dopo il pavimento centrale è sprofondato nello scantinato allagato; nel Prima c'è
## ancora, ma una saracinesca tagliafuoco del lockdown chiude il fondo della sala. Per
## arrivare alla bacheca delle chiavi si attraversa nel Prima e si torna al Dopo oltre la
## buca, dove la saracinesca è arrugginita a mezz'altezza. In fondo, nel Dopo, c'è il
## bivacco di un tentativo precedente.

const AMBIENTE := preload("res://Game/Deposito/ambiente_deposito.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const X0 := -18.1
const X1 := -12.375
const XC := -15.2375
const LARGHEZZA := 5.725
const Z_SARACINESCA := -41.0
const BACHECA := Vector3(-12.40, 1.45, -46.2)
## Il bivacco sta accanto alla scaffalatura ancora in piedi, non dentro.
const BIVACCO := Vector3(-15.6, 0, -47.6)
## Dove si riemerge dallo scantinato allagato.
const RIVA := Vector3(-15.2, .05, -29.3)

var L: Node3D
var a: AMBIENTE
var fossa: Rect2
var punto_chiave: Area3D
var punto_nota: Area3D
var chiave_modello: Node3D
var dentro := false


func _init(livello: Node3D) -> void:
	L = livello
	a = livello.a
	fossa = AMBIENTE.FOSSA


func allestisci() -> void:
	_deposito_m4()
	_sala()
	_fossa()
	_saracinesca()
	_fondo()
	_luci()


func _process(_dt: float) -> void:
	var p: Vector3 = L.giocatore.position
	if not dentro and p.x < X1 and p.z < -25.4:
		dentro = true
	if L.epoca == DOPO and p.y < -.6 and fossa.has_point(Vector2(p.x, p.z)):
		L.ferisci_giocatore(15)
		if L.salute > 0:
			L.giocatore.rinasci(L.to_global(RIVA))
			L.messaggio("You haul yourself out of the flooded basement. The floor only holds in BEFORE.")


# --- Deposito M4 -------------------------------------------------------------------------

func _deposito_m4() -> void:
	# Ripostiglio dell'officina, tra la sua parete sud e il muro centrale.
	a.targa("M4  /  STORES", Vector3(-12.9, 2.62, -20.31), 0, Vector2(.9, .2))
	a.targa("RECORDS STORE  D2", Vector3(-14.8, 2.48, -24.69), 0, Vector2(1.3, .22))
	for x in [-15.43, -14.17]:
		a.blocco(x, 1.1, -24.69, .07, 2.2, .06, a.acciaio, COMUNE, false)
	a.blocco(-14.8, 2.23, -24.69, 1.33, .07, .06, a.acciaio, COMUNE, false)
	for ep in [PRIMA, DOPO]:
		a._scansione("steel_frame_shelves_01", Vector3(-17.55, 0, -22.7), 90, Vector3(2.4, 2.04, .6), ep)
	a.trasparente(L.blocco(Vector3(-17.55, 1.02, -22.7), Vector3(.62, 2.04, 2.4), null))
	a.accessorio("plastic_crate_01", Vector3(-17.55, .11, -23.4), .45, 92, PRIMA)
	a.accessorio("metal_tool_chest", Vector3(-17.55, .59, -22.2), .42, 88, PRIMA)
	a.accessorio("metal_jerrycan", Vector3(-17.5, 1.075, -23.1), .38, 80, PRIMA)
	a.accessorio("plastic_crate_01", Vector3(-17.6, .11, -22.0), .41, 101, DOPO)
	a.accessorio("portable_generator", Vector3(-12.1, 0, -23.6), .9, -100, PRIMA, true)
	a.accessorio("portable_generator", Vector3(-12.2, 0, -23.4), .9, -64, DOPO, true)
	L.blocco(Vector3(-12.15, .3, -23.5), Vector3(.8, .6, .6), null)
	for ep in [PRIMA, DOPO]:
		a.accessorio("metal_jerrycan", Vector3(-16.3, 0, -21.05), .46, 12 if ep == PRIMA else -30, ep, true)
	a.accessorio("old_tyre", Vector3(-12.6, 0, -21.4), .62, 30, DOPO, true)
	a.prop("Vegetation_SwordFern_Mature", Vector3(-17.7, .01, -24.3), 20, .7, DOPO)


# --- Sala ----------------------------------------------------------------------------------

func _sala() -> void:
	# Soffitto della sala, sotto le capriate del capannone.
	a.blocco(XC, 4.3, -37.67, LARGHEZZA + .2, .2, 24.78, a.acciaio)
	# Scaffalature d'archivio lungo la parete ovest, prima e dopo la buca.
	for z in [-26.9, -43.0, -46.4]:
		_scaffale_archivio(Vector3(-17.25, 0, z), PRIMA, false)
	_scaffale_archivio(Vector3(-17.25, 0, -26.9), DOPO, false)
	_scaffale_archivio(Vector3(-17.25, 0, -43.0), DOPO, true)
	_scaffale_archivio(Vector3(-17.25, 0, -46.4), DOPO, false)
	# Banco dell'archivista all'ingresso.
	for ep in [PRIMA, DOPO]:
		a._scansione("metal_office_desk", Vector3(-13.2, 0, -28.4), -90, Vector3(1.6, .874, .76), ep)
	L.blocco(Vector3(-13.2, .437, -28.4), Vector3(.76, .874, 1.6), null)
	a.accessorio("binder_notebook", Vector3(-13.2, .874, -28.0), .3, -80, PRIMA)
	a.accessorio("clipboard", Vector3(-13.25, .874, -28.8), .28, -95, PRIMA)
	a.accessorio("cardboard_box_01", Vector3(-13.1, 0, -29.7), .42, 10, DOPO, true)
	a._sedia(Vector3(-14.15, 0, -28.4), 95, PRIMA)
	a.targa("D2  /  CONSIGNMENT RECORDS", Vector3(-12.41, 2.6, -28.4), -90, Vector2(1.5, .24))


func _scaffale_archivio(p: Vector3, ep: int, crollato: bool) -> void:
	var rack: Node3D = a.modello("rack", p, 90, ep)
	if crollato:
		rack.rotation_degrees.z = -64
		rack.position += Vector3(.9, .4, 0)
		a.trasparente(L.blocco(p + Vector3(.55, .45, 0), Vector3(1.5, .9, 3.05), null, ep))
	else:
		a.trasparente(L.blocco(p + Vector3(0, 1.8, 0), Vector3(1.13, 3.6, 3.05), null, ep))
	for ripiano in 3:
		var y: float = [.3345, 1.3545, 2.4945][ripiano]
		for i in 3:
			if ep == DOPO and (crollato or (i + ripiano) % 2 == 0):
				continue
			var q := p + Vector3(.02, y, -.96 + i * .92)
			a.accessorio("cardboard_box_01", q, .48 + .03 * ((i + ripiano) % 3), 90 + (i - 1) * 5.0, ep)
	if crollato:
		for i in 6:
			var q := p + Vector3(1.4 + fmod(i * .37, .9), 0, -1.3 + i * .5)
			a.accessorio("cardboard_box_01", q, .4 + fmod(i * .07, .12), i * 41.0, ep, true)


# --- Buca ----------------------------------------------------------------------------------

func _fossa() -> void:
	var c := fossa.get_center()
	var fondo := -1.9
	var livello := -1.3
	# Pareti dello scantinato e fondo.
	a.blocco(c.x, fondo - .2, c.y, fossa.size.x, .4, fossa.size.y, a.cls, DOPO)
	for z in [fossa.position.y, fossa.end.y]:
		a.blocco(c.x, fondo * .5, z + (.15 if z == fossa.position.y else -.15), fossa.size.x, -fondo, .3, a.cls, DOPO)
	for x in [X0 + .15, X1 - .15]:
		a.blocco(x, fondo * .5, c.y, .3, -fondo, fossa.size.y, a.cls, DOPO)
	# Tubazioni dello scantinato lungo le pareti, appena sopra l'acqua.
	for x in [X0 + .34, X1 - .34]:
		a.asta(Vector3(x, -.55, fossa.position.y + .3), Vector3(x, -.55, fossa.end.y - .3), .09, a.gomma, DOPO)
		a.asta(Vector3(x, -.9, fossa.position.y + .3), Vector3(x, -.9, fossa.end.y - .3), .05, a.acciaio, DOPO)
	# Acqua ferma, la stessa delle strade allagate del Dopo.
	a.blocco(c.x, livello, c.y, fossa.size.x - .6, .02, fossa.size.y - .6, L.acqua[DOPO], DOPO, false)
	# Bordo frastagliato: lembi della soletta, con la stessa texture del pavimento, che
	# sporgono sul vuoto con larghezze e angoli diversi e si piegano verso l'acqua.
	var soletta: Material = a.suolo[DOPO]
	var caso := RandomNumberGenerator.new()
	caso.seed = 4417
	var lati := [
		[Vector3(X0, 0, fossa.position.y), Vector3.RIGHT, Vector3.FORWARD.rotated(Vector3.UP, PI), fossa.size.x],
		[Vector3(X0, 0, fossa.end.y), Vector3.RIGHT, Vector3.FORWARD, fossa.size.x],
		[Vector3(X0, 0, fossa.position.y), Vector3.BACK, Vector3.RIGHT, fossa.size.y],
		[Vector3(X1, 0, fossa.position.y), Vector3.BACK, Vector3.LEFT, fossa.size.y],
	]
	for lato_fossa: Array in lati:
		var inizio: Vector3 = lato_fossa[0]
		var lungo: Vector3 = lato_fossa[1]
		var dentro: Vector3 = lato_fossa[2]
		var t := 0.0
		while t < lato_fossa[3]:
			var largo := caso.randf_range(.35, .85)
			var sporge := caso.randf_range(.1, .45)
			var centro := inizio + lungo * (t + largo * .5) + dentro * (sporge * .5 - .02)
			var lembo := a.blocco(centro.x, -.11, centro.z, absf(lungo.x) * largo + absf(dentro.x) * sporge,
					.22, absf(lungo.z) * largo + absf(dentro.z) * sporge, soletta, DOPO, false)
			lembo.rotation_degrees.y = caso.randf_range(-18, 18)
			# Il lembo si piega verso il vuoto attorno al filo della soletta.
			var asse := lungo.cross(Vector3.UP).normalized()
			lembo.rotate(asse, deg_to_rad(caso.randf_range(3, 14)) * signf(asse.dot(dentro)) * -1.0)
			t += largo * caso.randf_range(.7, .95)
	for k in 10:
		var punto := Vector3(caso.randf_range(X0 + .3, X1 - .3), -.1, fossa.position.y if k % 2 == 0 else fossa.end.y)
		a.modello("rubble_chunk", punto, caso.randf_range(0, 360), DOPO, Vector3.ONE * caso.randf_range(.45, .75))
	for lato in [-1.0, 1.0]:
		var z: float = c.y + lato * (fossa.size.y * .5 - .45)
		for i in 3:
			var x := X0 + 1.0 + i * 1.9
			var lastra := a.blocco(x, -.42, z, 1.5, .2, .95, a.cls, DOPO, false)
			lastra.rotation_degrees = Vector3(lato * (22 + i * 7), i * 11 - 11, (i - 1) * 8)
		for i in 7:
			var x := X0 + .4 + i * .8
			var bordo := Vector3(x, -.08, c.y + lato * fossa.size.y * .5)
			a.asta(bordo, bordo + Vector3(fmod(i * .23, .3) - .15, -.4 - fmod(i * .17, .3), -lato * (.3 + fmod(i * .13, .2))), .014, a.ruggine, DOPO)
	# Quello che è finito di sotto: macerie affioranti, uno scaffale e scatoloni a galla.
	for f: Array in [[Vector3(-16.8, livello - .25, -33.1), 30.0, 1.1], [Vector3(-13.6, livello - .3, -35.8), -60.0, 1.2],
			[Vector3(-14.9, livello - .35, -31.6), 120.0, .9]]:
		a.modello("rubble_chunk", f[0], f[1], DOPO, Vector3.ONE * f[2])
	var caduto: Node3D = a.modello("rack", Vector3(-16.4, livello - .9, -35.0), 90, DOPO)
	caduto.rotation_degrees.z = -58
	for i in 4:
		var scatola: Node3D = L.ph("cardboard_box_01", Vector3(-15.8 + fmod(i * 1.13, 2.6), livello - .06, -32.0 - i * 1.1), i * 47.0, DOPO)
		scatola.scale = Vector3.ONE * (.75 + fmod(i * .1, .2))
		scatola.rotation_degrees.z = 8.0 - i * 5.0
	a.prop("Vegetation_HangingVines_Mature", Vector3(-15.8, 4.15, -33.6), 0, .9, DOPO)
	a.prop("Vegetation_LilyPad_Mature", Vector3(-13.9, livello + .01, -33.4), 40, .8, DOPO)
	var fondale := OmniLight3D.new()
	fondale.position = Vector3(c.x, -.8, c.y)
	fondale.light_color = Color("#5f8f7c")
	fondale.light_energy = .35
	fondale.omni_range = 4.5
	fondale.layers = L._bit(DOPO)
	fondale.light_cull_mask = L.L_COMUNE | L._bit(DOPO)
	L.add_child(fondale)
	a.targa("FLOOR LOAD  2 t / m²", Vector3(-12.41, 1.6, -34.0), -90, Vector2(.8, .16), PRIMA)


# --- Saracinesca tagliafuoco -----------------------------------------------------------------

func _saracinesca() -> void:
	var p := Vector3(XC, 2.1, Z_SARACINESCA)
	L.blocco(p, Vector3(LARGHEZZA, 4.2, .2), null, PRIMA)
	a.modello("shutter", p, 0, PRIMA, Vector3(LARGHEZZA / 4.35, 1.45, 1))
	# Nel Dopo resta impigliata a mezz'altezza: sotto si passa chinandosi appena.
	var appesa := a.modello("shutter", Vector3(XC, 3.2, Z_SARACINESCA), 0, DOPO, Vector3(LARGHEZZA / 4.35, .76, 1))
	appesa.rotation_degrees.z = 2.5
	L.blocco(Vector3(XC, 3.25, Z_SARACINESCA), Vector3(LARGHEZZA, 2.1, .2), null, DOPO)
	for x in [X0 + .05, X1 - .05]:
		a.blocco(x, 2.1, Z_SARACINESCA, .1, 4.2, .26, a.acciaio, COMUNE, false)
	a.blocco(XC, 4.13, Z_SARACINESCA, LARGHEZZA, .34, .42, a.acciaio, COMUNE, false)
	a.targa("FIRE CURTAIN  /  TRANSFER LOCKDOWN", Vector3(XC, 1.7, Z_SARACINESCA + .12), 0, Vector2(1.6, .22), PRIMA)
	L.usabile(Vector3(XC, 1.2, Z_SARACINESCA + .35), Vector3(3.0, 1.2, .3), PRIMA,
			func(): return "Check fire curtain",
			func(): L.messaggio("Dropped for the transfer lockdown. In AFTER it jammed halfway, years ago."))


# --- Fondo: bacheca delle chiavi e bivacco ---------------------------------------------------

func _fondo() -> void:
	for ep in [PRIMA, DOPO]:
		var bacheca: Node3D = L.materiali_settore7.instantiate("lockout_board",
				a.FINITURE_CATALOGO.Finitura.INTATTA if ep == PRIMA else a.FINITURE_CATALOGO.Finitura.DEGRADATA)
		L.add_child(bacheca)
		L._strato(bacheca, ep)
		bacheca.rotation_degrees.y = -90
		var limiti: AABB = L._aabb_locale(bacheca)
		var fattore := .9 / limiti.size.x
		bacheca.scale = Vector3.ONE * fattore
		var c := limiti.get_center()
		# Il retro della bacheca poggia sulla parete (x = -12,375).
		bacheca.position = BACHECA - (Vector3(c.x, c.y, limiti.position.z) * fattore).rotated(Vector3.UP, deg_to_rad(-90))
	L._richiamo(BACHECA + Vector3(-.45, .3, 0), PRIMA, Color("#ffcf8a"), .45, 2.2)
	a.targa("KEY CONTROL  /  SHIFT SUPERVISOR", Vector3(-12.41, 2.25, BACHECA.z), -90, Vector2(1.3, .2))
	# Nel Prima il mazzo del capoturno è ancora appeso al gancio; nel Dopo i ganci sono vuoti.
	chiave_modello = _catalogo("service_keys", BACHECA, 0, PRIMA, .16)
	chiave_modello.scale = Vector3.ONE
	# Il mazzo pende dal gancio, piatto contro la bacheca.
	chiave_modello.basis = (Basis(Vector3.UP, deg_to_rad(-90)) * Basis(Vector3.RIGHT, deg_to_rad(90))).scaled(Vector3.ONE * 1.8)
	# La bacheca sporge 0,22 m dal muro: il mazzo pende davanti al pannello, sotto il gancio.
	chiave_modello.position = BACHECA + Vector3(-.235, -.24, .17)
	a.blocco(BACHECA.x - .21, BACHECA.y - .125, BACHECA.z + .17, .04, .014, .014, a.acciaio, COMUNE, false)
	punto_chiave = L.usabile(BACHECA + Vector3(-.3, 0, 0), Vector3(.35, .7, .9), COMUNE,
			func():
				if L.archivio.chiave:
					return ""
				return "Take supervisor key" if L.epoca == PRIMA else "",
			_prendi_chiave)
	# Il bivacco di chi è già passato di qui.
	a.accessorio("old_military_crate", BIVACCO + Vector3(-.4, 0, 1.25), .7, 20, DOPO, true)
	_catalogo("shelter_cot", BIVACCO, 90, DOPO, 1.9)
	_catalogo("strapped_bedroll", BIVACCO + Vector3(0, .42, .4), 90, DOPO, .8)
	_catalogo("emergency_lantern", BIVACCO + Vector3(1.2, 0, -.6), 0, DOPO, .3)
	_catalogo("opened_ration_tin", BIVACCO + Vector3(1.0, 0, .2), 30, DOPO, .12)
	_catalogo("opened_ration_tin", BIVACCO + Vector3(1.25, 0, .45), -70, DOPO, .12)
	_catalogo("field_canteen", BIVACCO + Vector3(.75, 0, -.2), 110, DOPO, .25)
	var lume := OmniLight3D.new()
	lume.position = BIVACCO + Vector3(1.2, .35, -.6)
	lume.light_color = Color("#ffbf73")
	lume.light_energy = .7
	lume.omni_range = 3.6
	lume.layers = L._bit(DOPO)
	lume.light_cull_mask = L.L_COMUNE | L._bit(DOPO)
	L.add_child(lume)
	# Tacche incise sul muro: i cinque tentativi passati prima di questo.
	var tacche := a.insegna("I I I I  I", Vector3(-18.075, 1.6, -48.6), 90, .009, Color("#d8cdb0"), DOPO)
	tacche.modulate.a = .7
	punto_nota = L.usabile(BIVACCO + Vector3(0, .6, 0), Vector3(.9, .5, 1.9), DOPO,
			func(): return "Read the note on the cot",
			func():
				L.archivio.nota_03 = true
				L.documento.mostra_documento("Note / attempt 03", L.ARCHIVIO.NOTA_03))


func _catalogo(nome: String, p: Vector3, yaw: float, ep: int, misura: float) -> Node3D:
	var n: Node3D = L.materiali_settore7.instantiate(nome,
			a.FINITURE_CATALOGO.Finitura.INTATTA if ep == PRIMA else a.FINITURE_CATALOGO.Finitura.DEGRADATA)
	L.add_child(n)
	L._strato(n, ep)
	n.rotation_degrees.y = yaw
	var limiti: AABB = L._aabb_locale(n)
	var fattore := misura / maxf(limiti.size.x, maxf(limiti.size.y, limiti.size.z))
	n.scale = Vector3.ONE * fattore
	var c := limiti.get_center()
	n.position = p - (Vector3(c.x, limiti.position.y, c.z) * fattore).rotated(Vector3.UP, deg_to_rad(yaw))
	return n


func _prendi_chiave() -> void:
	if L.archivio.chiave or L.epoca != PRIMA:
		return
	L.archivio.chiave = true
	chiave_modello.hide()
	punto_chiave.collision_layer = 0
	L.hud.aggiungi_oggetto("chiave", "Shift supervisor key")
	L.mixer.suona("raccogli")
	L.messaggio("Supervisor key D-SUP. The control cabin's release panel takes it.")


func _luci() -> void:
	for z in [-27.6, -34.0, -39.3, -45.6]:
		a.fixture(Vector3(XC, 4.05, z), a.luce_fredda, .95, 7.0, PRIMA)
	a.fixture(Vector3(-14.8, 2.95, -23.0), a.luce_fredda, .7, 5.5, PRIMA)
	a.fixture(Vector3(-14.8, 2.95, -23.0), a.luce_calda, .45, 5.0, DOPO)
	a.fixture(Vector3(XC, 4.05, -27.6), a.luce_calda, .5, 6.0, DOPO)


func popola() -> void:
	var guardiano: CharacterBody3D = L._crea_nemico("base", [Vector3(-15.0, .05, -44.0), Vector3(-13.5, .05, -48.6),
			Vector3(-16.9, .05, -45.2)], Rect2(X0, -50.0, LARGHEZZA, 8.9), 3.0)
	guardiano.rendi_guardiano()
