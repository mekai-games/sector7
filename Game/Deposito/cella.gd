extends RefCounted
## Bonded Store C, il magazzino doganale sorvegliato a nord-est di Spedizioni. Qui il
## guardiano archiviava le lettere di vettura dei convogli in partenza.
##
## Nel Prima la porta del caveau ha una serratura a tempo che apre alle 06:00 e il Prima
## resta sempre alle 05:58. Nel Dopo la porta è saldata dalla ruggine ma il portello del
## nastro trasportatore, in alto sulla parete, ha perso la serranda. Il pallet C-17 si
## sposta solo nel Prima: anni dopo i suoi resti sono ancora dove lo si è lasciato, e
## sotto il portello diventano la scala per entrare.

const AMBIENTE := preload("res://Game/Deposito/ambiente_deposito.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
## Pallet in attesa (posizione originale) e sotto il portello, lato Spedizioni.
const PALLET_ATTESA := Vector3(12.9, 0, -47.6)
const PALLET_PORTELLO := Vector3(16.85, 0, -47.6)
const PORTA := Vector3(18.1, 0, -41.0)
## Il battente poggia sulla faccia della parete verso Spedizioni (x = 17,9).
const ANTA := Vector3(17.73, 0, -41.0)
const PORTELLO := Vector3(18.1, 2.1, -47.6)
const LEVA_INTERNA := Vector3(18.42, 1.18, -43.15)
const BALLATOIO := Vector3(19.65, 2.1, -47.95)
const REGISTRO := Vector3(33.9, 0, -48.25)
## Le pareti interne nord ed est stanno davanti alla lamiera del perimetro.
const FILO_EST := 36.0
const FILO_NORD := -49.80
const ARMADIETTO := Vector3(35.67, 0, -44.6)
## Assi x delle tre file di scaffalature (ruotate lungo z).
const FILE := [24.0, 28.0, 32.0]

var L: Node3D
var a: AMBIENTE
var pallet_spostato := false
var porta_aperta := false
var dentro := false
var armadietto_usato := false
var pallet_prima: Node3D
var pallet_dopo: Node3D
var porta: StaticBody3D
var punto_pallet: Area3D
var punto_porta: Area3D
var punto_leva: Area3D
var punto_registro: Area3D
var punto_armadietto: Area3D


func _init(livello: Node3D) -> void:
	L = livello
	a = livello.a


func allestisci() -> void:
	_involucro()
	_porta()
	_portello()
	_ballatoio()
	_pallet()
	_interno_prima()
	_interno_dopo()
	_luci()


func _process(_dt: float) -> void:
	var p: Vector3 = L.giocatore.position
	if not dentro and p.x > 18.4 and p.z < -37.9:
		dentro = true


# --- Involucro ------------------------------------------------------------------------

func _involucro() -> void:
	# Parete ovest divisa attorno alla porta del caveau e al portello del nastro.
	a.blocco(18.10, 2.14, -36.60, .40, 4.28, 6.40, a.cls)
	a.blocco(18.10, 3.44, -41.00, .40, 1.68, 2.40, a.cls)
	a.blocco(18.10, 2.14, -44.40, .40, 4.28, 4.40, a.cls)
	a.blocco(18.10, 1.05, -47.60, .40, 2.10, 2.00, a.cls)
	a.blocco(18.10, 4.14, -47.60, .40, .28, 2.00, a.cls)
	a.blocco(18.10, 2.14, -49.35, .40, 4.28, 1.50, a.cls)
	# Soffitto isolato del caveau. Nel Dopo una campata è crollata.
	a.blocco(27.3, 4.40, -43.9, 18.4, .20, 12.6, a.acciaio, PRIMA)
	for pezzo: Rect2 in [Rect2(18.1, -50.2, 7.5, 12.6), Rect2(31.1, -50.2, 5.5, 12.6),
			Rect2(25.6, -50.2, 5.5, 3.7), Rect2(25.6, -42.5, 5.5, 4.9)]:
		var c := pezzo.get_center()
		a.blocco(c.x, 4.40, c.y, pezzo.size.x, .20, pezzo.size.y, a.acciaio, DOPO)
	# Rivestimento a pannelli: bianco igienico nel Prima, macchiato e umido nel Dopo.
	# Blocchi intonacati come il resto del capannone: grigio-verde chiaro nel Prima, umido nel Dopo.
	var pannelli: Array[Material] = [
		a.tessitura(a.TERRAZZA + "Prima_JdConcrete", Color("#a9b2a6"), 1.6, .86),
		a.tessitura(a.TERRAZZA + "Dopo_JdConcreteAged", Color("#6b7262"), 1.6, .95)]
	for ep in [PRIMA, DOPO]:
		var m: Material = pannelli[ep]
		a.blocco(FILO_EST + .03, 2.1, -43.9, .06, 4.2, 12.2, m, ep, false)
		a.blocco(27.0, 2.1, FILO_NORD - .03, 17.4, 4.2, .06, m, ep, false)
		a.blocco(27.3, 2.1, -37.82, 17.9, 4.2, .06, m, ep, false)
		for tratto: Vector3 in [Vector3(-38.6, 2.1, 1.6), Vector3(-44.4, 2.1, 4.4), Vector3(-49.55, 2.1, 1.1)]:
			a.blocco(18.33, tratto.y, tratto.x, .06, 4.2, tratto.z, m, ep, false)
		# Fascia paracolpi e zoccolo.
		a.blocco(27.0, .9, FILO_NORD + .025, 17.4, .12, .05, a.verde if ep == PRIMA else a.ruggine, ep, false)
		a.blocco(FILO_EST - .025, .9, -43.9, .05, .12, 12.2, a.verde if ep == PRIMA else a.ruggine, ep, false)
	# Pavimento in resina nel Prima, limo e radici nel Dopo.
	var resina := a._vissuta("hangar_concrete_floor", Color("#9aa39c"), 3.2, PRIMA)
	a.blocco(27.3, .004, -43.9, 17.9, .008, 12.2, resina, PRIMA, false)
	a.blocco(27.3, .004, -43.9, 17.9, .008, 12.2, a.tessitura(a.TERRAZZA + "Dopo_JdConcreteAged", Color("#3d4438"), 3.0, .97), DOPO, false)
	a.targa("BONDED STORE C  /  SECURE GOODS", Vector3(17.83, 3.30, -41.0), -90, Vector2(2.6, .34))
	a.targa("C-DOCK  /  CONVEYOR FEED", Vector3(17.83, 4.10, -45.55), -90, Vector2(1.5, .2))
	# Piazzola di carico dipinta sotto il portello: l'indizio per il pallet.
	for z in [-48.55, -46.65]:
		a.blocco(16.85, .009, z, 2.0, .010, .08, a.arancio, COMUNE, false)
	for x in [15.85, 17.85]:
		a.blocco(x, .009, -47.6, .08, .010, 1.98, a.arancio, COMUNE, false)
	a.insegna("C-DOCK", Vector3(16.85, .02, -47.6), -90, .006, Color("#d9a35c"), COMUNE).rotation_degrees.x = -90


func _porta() -> void:
	porta = L.blocco(PORTA + Vector3(0, 1.3, 0), Vector3(.30, 2.6, 2.40), null, COMUNE)
	porta.set_meta("mobile", true)
	# Porta scorrevole a vista sul lato di Spedizioni, con il quadro della serratura a destra.
	a.modello("vault_door", ANTA, -90, PRIMA).reparent(porta)
	a.modello("vault_door", ANTA, -90, DOPO)
	# Nel Dopo la porta resta bloccata anche se nel Prima è stata aperta dall'interno.
	L.blocco(PORTA + Vector3(-.02, 1.3, 0), Vector3(.26, 2.6, 2.40), null, DOPO)
	punto_porta = L.usabile(PORTA + Vector3(-.6, 1.3, 0), Vector3(.4, 1.6, 2.2), COMUNE,
			func(): return "" if porta_aperta and L.epoca == PRIMA else "Try the vault door",
			_prova_porta)


func _prova_porta() -> void:
	if L.epoca == DOPO:
		L.messaggio("Rust has welded the vault door into its frame. Something scrapes behind it.")
		return
	if porta_aperta:
		return
	L.mixer.suona("ui_indietro", porta.global_position, -8)
	L.archivio.cella_vista = true
	L.messaggio("TIME LOCK — opens at 06:00. The display reads 05:58. In BEFORE it always will.")


func _portello() -> void:
	# Serranda chiusa nel Prima; nel Dopo resta solo il telaio, 2,1 m sopra il pavimento.
	# Il modello è centrato sul piano della parete, con i rulli del nastro verso Spedizioni.
	L.blocco(PORTELLO + Vector3(0, .95, 0), Vector3(.30, 1.9, 2.0), null, PRIMA)
	for ep in [PRIMA, DOPO]:
		a.modello("conveyor_hatch", PORTELLO, -90, ep)


func _ballatoio() -> void:
	a._piattaforma(BALLATOIO, 2.7, 3.9, COMUNE)
	a._scala(Vector3(24.6, 0, -48.9), Vector3(21.0, 2.1, -48.9), 1.6, 90, COMUNE)
	a._ringhiera_tratto(Vector3(18.35, 2.1, -46.0), Vector3(21.0, 2.1, -46.0), COMUNE)
	a._ringhiera_tratto(Vector3(21.0, 2.1, -46.0), Vector3(21.0, 2.1, -48.05), COMUNE)
	a.asta(Vector3(21.0, 2.93, -48.1), Vector3(24.6, .83, -48.1), .065, a.acciaio)


# --- Pallet C-17 ------------------------------------------------------------------------

func _pallet() -> void:
	pallet_prima = _pila(PALLET_ATTESA, PRIMA)
	pallet_prima.set_meta("mobile", true)
	pallet_dopo = _pila(PALLET_ATTESA, DOPO)
	# Il transpallet è già infilato sotto il pallet, timone verso il corridoio.
	a.modello("pallet_jack", PALLET_ATTESA + Vector3(-.55, 0, 0), 90, PRIMA).reparent(pallet_prima)
	a.modello("pallet_jack", PALLET_ATTESA + Vector3(-1.9, 0, .9), 150, DOPO)
	L._richiamo(PALLET_ATTESA + Vector3(-1.1, 1.6, .6), PRIMA, Color("#fff0c8"), .45, 2.6)
	punto_pallet = L.usabile(PALLET_ATTESA + Vector3(-1.3, .8, 0), Vector3(.7, 1.2, 1.4), COMUNE,
			func():
				if pallet_spostato:
					return ""
				return "Wheel pallet C-17 to C-DOCK" if L.epoca == PRIMA else "Inspect rotten pallet",
			_usa_pallet)


## Pila a gradini: il primo ripiano a 0,72 m, il secondo a 1,44 m verso la parete (+X).
func _pila(p: Vector3, ep: int) -> Node3D:
	var radice := StaticBody3D.new()
	radice.position = p
	L.add_child(radice)
	for gradino: Array in [[Vector3(-.5, .36, 0), Vector3(1.0, .72, 1.2)], [Vector3(.5, .72, 0), Vector3(.98, 1.44, 1.4)]]:
		var forma := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = gradino[1]
		forma.shape = box
		forma.position = gradino[0]
		radice.add_child(forma)
	a.modello("stacked_freight", p, 0, ep).reparent(radice)
	a._appoggio(p, Vector2(2.0, 1.4), 0, ep)
	L._strato(radice, ep)
	return radice


func _usa_pallet() -> void:
	if pallet_spostato:
		return
	if L.epoca == DOPO:
		L.messaggio("The crates have rotted onto the floor. Whoever moves this pallet has to do it before the years go by.")
		return
	pallet_spostato = true
	punto_pallet.collision_layer = 0
	L.mixer.suona("ui_clic", pallet_prima.global_position, -4)
	var moto := L.create_tween().set_trans(Tween.TRANS_SINE)
	moto.tween_property(pallet_prima, "position", PALLET_PORTELLO, 2.2)
	# La storia cambia di colpo: nel Dopo la pila è sempre stata sotto il portello.
	pallet_dopo.position = PALLET_PORTELLO
	L.messaggio("Pallet C-17 parked at C-DOCK. Whatever happens next, it will still be here years from now.")


# --- Interno ---------------------------------------------------------------------------

## Tre file di scaffalature porta-pallet. Nel Prima sono piene e in ordine; nel Dopo due
## file sono crollate sotto la campata sfondata.
func _interno_prima() -> void:
	for x in FILE:
		for z in [-40.35, -43.45]:
			_scaffalatura(Vector3(x, 0, z), PRIMA)
	# Gabbie per merce di valore lungo la parete est, con sigilli doganali.
	for z in [-39.75, -42.25]:
		var gabbia := Vector3(35.15, 0, z)
		a.modello("cage", gabbia, -90, PRIMA, Vector3(.96, 1, .95))
		a.trasparente(L.blocco(gabbia + Vector3(0, .76, 0), Vector3(1.15, 1.52, 2.04), null, PRIMA))
		a.accessorio("wooden_military_crate", gabbia + Vector3(0, 0, .4), .7, 90, PRIMA)
		a.accessorio("metal_tool_chest", gabbia + Vector3(.05, .05, -.45), .5, 85, PRIMA)
	a.targa("BONDED  /  CUSTOMS SEAL REQUIRED", Vector3(FILO_EST - .032, 2.2, -41.0), -90, Vector2(1.9, .24))
	# Postazione del guardiano: terminale delle lettere di vettura e armadietto.
	for ep in [PRIMA, DOPO]:
		a._scansione("metal_office_desk", REGISTRO + Vector3(0, 0, .2), 0, Vector3(1.9, .874, .8), ep)
	L.blocco(REGISTRO + Vector3(0, .437, .2), Vector3(1.9, .874, .8), null)
	for ep in [PRIMA, DOPO]:
		a.modello("records_terminal", REGISTRO + Vector3(-.3, .874, .12), 0, ep)
	a.accessorio("clipboard", REGISTRO + Vector3(.45, .874, .15), .3, 12, PRIMA)
	a._sedia(REGISTRO + Vector3(.2, 0, 1.15), 170, PRIMA)
	a.targa("STORE KEEPER  /  WAYBILLS", Vector3(REGISTRO.x, 2.25, FILO_NORD + .032), 0, Vector2(1.4, .24))
	punto_registro = L.usabile(REGISTRO + Vector3(-.3, 1.2, .55), Vector3(.9, .6, .5), COMUNE,
			func():
				if L.epoca == DOPO:
					return "Check the dead terminal"
				return "Read convoy waybill" if not L.archivio.registro_cella else "Reread convoy waybill",
			_leggi_registro)
	for ep in [PRIMA, DOPO]:
		a.modello("security_locker", ARMADIETTO + Vector3(-.02, 0, 0), -90, ep)
	L.blocco(ARMADIETTO + Vector3(0, .95, 0), Vector3(.6, 1.9, .9), null)
	a.targa("GUARD  /  ISSUE LOCKER", Vector3(FILO_EST - .032, 2.15, ARMADIETTO.z), -90, Vector2(.9, .16))
	L._richiamo(ARMADIETTO + Vector3(-.6, 1.6, 0), COMUNE, Color("#ffd9a0"), .35, 1.8)
	punto_armadietto = L.usabile(ARMADIETTO + Vector3(-.5, 1.1, 0), Vector3(.4, .8, .8), COMUNE,
			func():
				if armadietto_usato:
					return ""
				return "Open guard locker" if L.epoca == PRIMA else "Force rusted locker",
			_usa_armadietto)
	# Sblocco d'emergenza interno: la serratura a tempo comanda solo dall'esterno.
	# Cassetta a filo del rivestimento interno (x = 18,36), maniglia e targa sopra.
	for ep in [PRIMA, DOPO]:
		a._a_muro("breaker_panel", Vector3(18.37, LEVA_INTERNA.y, LEVA_INTERNA.z), 90, ep, .5)
	a.blocco(18.53, LEVA_INTERNA.y + .06, LEVA_INTERNA.z, .10, .05, .05, a.arancio, COMUNE, false)
	a.targa("EMERGENCY RELEASE\nINSIDE ONLY", Vector3(18.395, LEVA_INTERNA.y + .48, LEVA_INTERNA.z), 90, Vector2(.62, .2))
	punto_leva = L.usabile(LEVA_INTERNA + Vector3(.25, 0, 0), Vector3(.3, .6, .5), COMUNE,
			func(): return "" if porta_aperta else "Pull emergency release",
			_leva)


## `caduta` > 0: la scaffalatura ruota sul bordo ovest e si appoggia alla fila vicina.
## `caduta` < 0: è crollata del tutto e giace sul dorso, lunga verso ovest.
func _scaffalatura(p: Vector3, ep: int, caduta := 0.0) -> void:
	var rack := a.modello("rack", p, 90, ep)
	if caduta != 0.0:
		const MEZZA_PROFONDITA := .565
		var angolo := deg_to_rad(absf(caduta))
		# Il perno è lo spigolo ovest della base; l'origine del modello sta al centro della base.
		var perno := Vector3(p.x - MEZZA_PROFONDITA, 0, p.z)
		var inclina := Basis(Vector3.BACK, angolo)
		rack.basis = inclina * rack.basis
		rack.position = perno + inclina * Vector3(MEZZA_PROFONDITA, 0, 0)
		# Volume di collisione orientato come la scaffalatura (3,6 di altezza, 1,13 di profondità).
		var volume: StaticBody3D = a.trasparente(L.blocco(Vector3.ZERO, Vector3(1.13, 3.6, 3.05), null, ep))
		volume.basis = inclina
		volume.position = perno + inclina * Vector3(MEZZA_PROFONDITA, 1.8, 0)
		# Merce scivolata a terra davanti alla scaffalatura caduta.
		for i in 3:
			var q := (Vector3(perno.x - 1.0 - .5 * i, 0, p.z - 1.0 + i * .95) if caduta > 0
					else Vector3(p.x - 1.3 - .8 * i, 0, p.z + 1.9))
			a.accessorio(["cardboard_box_01", "plastic_crate_01", "wooden_military_crate"][i], q, .46, 25.0 * i + p.x, ep, true)
		return
	a.trasparente(L.blocco(p + Vector3(0, 1.8, 0), Vector3(1.13, 3.6, 3.05), null, ep))
	var merci := ["cardboard_box_01", "plastic_crate_01", "cardboard_box_01", "wooden_military_crate", "metal_jerrycan"]
	var seme := roundi(absf(p.z) * 7 + p.x * 3)
	for ripiano in 3:
		var y: float = [.3345, 1.3545, 2.4945][ripiano]
		for i in 3:
			var cella_merce := posmod(seme + ripiano * 5 + i * 3, 9)
			if ep == DOPO and cella_merce < 5:
				continue
			var q := p + Vector3(.015, y, -.96 + i * .92)
			a.accessorio(merci[posmod(seme + i + ripiano, merci.size())], q, .5 + .03 * cella_merce, 90 + (cella_merce - 4) * 4.0, ep)


func _leggi_registro() -> void:
	if L.epoca == DOPO:
		L.messaggio("The terminal is dead and full of silt. In BEFORE the store keeper is still on shift.")
		return
	var nuovo: bool = not L.archivio.registro_cella
	L.archivio.registro_cella = true
	if nuovo:
		L.hud.aggiungi_oggetto("registro", "Convoy waybill NT-065")
	L.documento.mostra_documento("Bonded Store C / convoy waybill", L.ARCHIVIO.LETTERA_VETTURA)


func _usa_armadietto() -> void:
	if armadietto_usato:
		return
	armadietto_usato = true
	punto_armadietto.collision_layer = 0
	L.mixer.suona("raccogli")
	# La chiave dell'interblocco dell'uscita antincendio è appesa dentro, in tutte e due le epoche.
	L.archivio.chiave_uscita = true
	L.hud.aggiungi_oggetto("chiave_uscita", "Fire-exit override key")
	L.atmosfera_locale.accendi_luce_uscita()
	if L.epoca == PRIMA:
		L.rifornisci(9, 1)
		L.messaggio("Issue locker: the guard's fire-exit override key, two boxes of 9 mm and a field dressing.")
	else:
		L.rifornisci(4)
		L.messaggio("The locker gives way. The brass fire-exit override key still hangs inside; four rounds are dry.")


func _leva() -> void:
	if porta_aperta:
		return
	if L.epoca == DOPO:
		L.messaggio("The release handle snaps off in your hand. The door does not move in AFTER.")
		return
	porta_aperta = true
	punto_leva.collision_layer = 0
	L.mixer.suona("ui_clic", porta.global_position, -2)
	# Il battente scorre sul binario davanti al muro pieno, verso sud.
	var moto := L.create_tween().set_trans(Tween.TRANS_SINE)
	moto.tween_property(porta, "position:z", PORTA.z + 2.5, 1.6)
	L.messaggio("Emergency release. The vault door rolls aside — in BEFORE.")


func _interno_dopo() -> void:
	_scaffalatura(Vector3(FILE[0], 0, -40.35), DOPO)
	_scaffalatura(Vector3(FILE[0], 0, -43.45), DOPO)
	_scaffalatura(Vector3(FILE[1], 0, -41.6), DOPO, 52.7)
	_scaffalatura(Vector3(FILE[2], 0, -40.35), DOPO)
	_scaffalatura(Vector3(FILE[2] + .35, 0, -43.65), DOPO, -90.0)
	for z in [-39.75, -42.25]:
		# Le gabbie restano dritte; una ha perso la porta nel Dopo.
		a.modello("cage", Vector3(35.15, 0, z), -90.0 if z < -41.0 else -88.5, DOPO, Vector3(.96, 1, .95))
		a.trasparente(L.blocco(Vector3(35.15, .76, z), Vector3(1.15, 1.52, 2.04), null, DOPO))
	for p: Vector3 in [Vector3(26.4, 0, -48.9), Vector3(29.4, 0, -38.45), Vector3(19.6, 0, -45.6)]:
		a.accessorio("cardboard_box_01", p, .45, p.x * 30, DOPO, true)
		a.accessorio("plastic_crate_01", p + Vector3(.6, 0, .3), .42, p.z * 20, DOPO, true)
	for p: Vector3 in [Vector3(20.1, .01, -39.4), Vector3(35.4, .01, -46.7), Vector3(29.2, .01, -38.7)]:
		a.prop("Vegetation_SwordFern_Mature", p, p.x * 20, .8, DOPO)
	a.prop("Vegetation_HangingVines_Mature", Vector3(26.0, 4.2, -43.0), 0, 1.1, DOPO)
	a.prop("Vegetation_HangingVines_Mature", Vector3(30.7, 4.2, -45.9), 70, .9, DOPO)
	L.metti("Interior_CeilingFallen_Damp", Vector3(27.0, 0, -48.2), 20, Vector3.ONE, DOPO)
	# Le scorte che si trovano nel nido.
	L._risorsa(Vector3(22.4, 0, -46.6), DOPO, 6, 0)


func _luci() -> void:
	for x in [22.0, 27.3, 32.6]:
		for z in [-40.6, -46.6]:
			a.fixture(Vector3(x, 4.2, z), a.luce_fredda, .78, 8.0, PRIMA)
	# Nel Dopo resta acceso solo il pannello d'emergenza sopra la porta.
	a.fixture(Vector3(18.8, 3.3, -41.0), a.luce_calda, .7, 6.0, DOPO)


func popola() -> void:
	var area := Rect2(18.4, -50.0, 17.8, 12.1)
	# Le ronde seguono i corridoi rimasti liberi: il corridoio sud (z -46,4) e la corsia est.
	L._crea_nemico("base", [Vector3(22.0, .05, -46.4), Vector3(33.6, .05, -46.4), Vector3(33.6, .05, -40.6)], area, 3.0)
	L._crea_nemico("base", [Vector3(21.5, .05, -39.6), Vector3(21.5, .05, -45.8), Vector3(27.6, .05, -47.2)], area, 3.15)
	var madre: CharacterBody3D = L._crea_nemico("mutata", [Vector3(29.6, .05, -47.0), Vector3(33.6, .05, -43.6)], area, 2.4)
	madre.rendi_madre()
	# La Nidiata: quattro piccoli sul corridoio sud del nido, attorno alla madre.
	for punti in [[Vector3(25.4, .05, -46.4), Vector3(28.2, .05, -46.4)], [Vector3(31.0, .05, -46.4),
			Vector3(32.8, .05, -45.6)], [Vector3(33.6, .05, -42.2), Vector3(33.6, .05, -44.4)],
			[Vector3(27.0, .05, -46.4), Vector3(23.6, .05, -46.4)]]:
		L._crea_nemico("nidiata", punti, area, 2.4).rendi_nidiata()
