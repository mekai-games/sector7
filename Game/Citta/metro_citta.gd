extends RefCounted
## L'ingresso della Line 2 su Calder Square (testa delle scale a z -124, si scende verso -Z fino a -2,3 m).
##
## PRIMA   la saracinesca del lockdown è giù (Temporal Operations ha chiuso la Line 2 alle 05:30).
## DOPO    senza barriera: le scale sono allagate fino al primo gradino, non si scende.
##         con la barriera abbassata nel Prima (presidio.gd): le scale sono asciutte, la barriera è
##         arrugginita e piegata al centro, la saracinesca è rimasta a mezz'aria. Si scende: fine della fase.
## La luce rossa d'emergenza sull'ingresso pulsa nel Dopo: è la meta della fuga.

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const C := preload("res://Game/Citta/pianta_citta.gd")
const LARGO := 4.4
const LUNGO := 6.2
const FONDO := -2.3
const RACCORDO := preload("res://Game/Metro/raccordo_citta.gd")

var l: Node3D
var k
var testa: Vector3
var allagato: Array[Node3D] = []
var asciutto: Array[Node3D] = []
var barriera_vis: Array[Node3D] = []
## Corpi di collisione della barriera con la loro epoca: [StaticBody3D, epoca].
var barriera_solida: Array = []
var blocco_dopo: StaticBody3D
var punto_acqua: Area3D
var faro: OmniLight3D
var tempo := 0.0
## Portale, saracinesca e scala coperta verso l'atrio di Halden Cross.
var raccordo: RACCORDO


func _init(livello: Node3D) -> void:
	l = livello
	k = livello.k
	testa = C.METRO_INGRESSO


func costruisci() -> void:
	var x0 := testa.x - LARGO * .5
	var x1 := testa.x + LARGO * .5
	var z_fondo := testa.z - LUNGO
	# Il modulo del kit (scale, ringhiere, pensilina): asciutto nel Prima e, a barriera abbassata, nel Dopo.
	k.kit("Street_MetroEntrance_Overgrown", testa, 0, PRIMA, false, Vector3.ONE, 160.0)
	asciutto.append(k.kit("Street_MetroEntrance_Overgrown", testa, 0, DOPO, false, Vector3.ONE, 160.0))
	allagato.append(k.kit("Street_MetroEntranceFlooded_Overgrown", testa, 0, DOPO, false, Vector3.ONE, 160.0))
	allagato.append(k.acqua(x0 + .1, testa.z - .3, x1 - .1, z_fondo - .2, -.18, DOPO))
	# Scale (rampa) e pareti della tromba, fino al portale in fondo.
	k.rampa(Vector3(testa.x, 0, testa.z + .05), Vector3(testa.x, FONDO, z_fondo), LARGO - .3, COMUNE)
	var pietra: Material = k.pbr("concrete_wall_006", Color("#8f8b80"), 1.6)
	k.blocco(x0 - .4, testa.z, x0, z_fondo, FONDO - .3, 0.0, pietra, COMUNE, true)
	k.blocco(x1, testa.z, x1 + .4, z_fondo, FONDO - .3, 0.0, pietra, COMUNE, true)
	# Sul retro un parapetto sopra il portale, ai lati sponde solide: nella trincea si entra solo dalla scala (che
	# allagata, nel Dopo senza barriera, è sbarrata). Da dietro si scavalcava e si finiva nell'acqua.
	k.blocco(x0 - .4, z_fondo - .05, x1 + .4, z_fondo - .4, 0.0, 1.0, pietra, COMUNE, true)
	k.blocco(x0 - .4, testa.z, x0, z_fondo, 0.0, 1.1, null, COMUNE, true)
	k.blocco(x1, testa.z, x1 + .4, z_fondo, 0.0, 1.1, null, COMUNE, true)
	# In fondo il portale di Halden Cross, la saracinesca e la scala coperta che scende nell'atrio biglietti:
	# la stessa che costruisce il Metro (Game/Metro/raccordo_citta.gd), costruito sotto la piazza mentre si gioca.
	raccordo = RACCORDO.new(l, testa, false)
	raccordo.costruisci(true)
	# Il cartello sulla parete ovest, prima del portale.
	k.targa("LINE 2  ·  HALDEN CROSS\nSERVICE ENTRANCE — AUTHORISED STAFF", Vector3(x0 + .01, -1.0, z_fondo + 1.6), 90,
			Vector2(2.2, .44), Color("#1d3b5e"), Color("#f2f0e8"), COMUNE, 36)
	# PRIMA: la saracinesca del lockdown e il cartello. Chi è lì nel Prima non scende.
	var serranda: Node3D = k.ph("rollershutter_door", Vector3(testa.x, 0, testa.z - .25), 0, PRIMA, false, 0.0,
			["rollershutter_door"])
	serranda.scale = Vector3(1.42, 1.08, 1.0)
	k.blocco(x0, testa.z - .1, x1, testa.z - .4, 0.0, 2.6, null, PRIMA, true)
	k.targa("LINE 2 CLOSED\nBY ORDER OF TEMPORAL OPERATIONS", Vector3(testa.x, 1.6, testa.z - .09), 0, Vector2(2.2, .44),
			Color("#8c1d16"), Color("#f4efe2"), PRIMA, 36)
	l.usabile(Vector3(testa.x, 1.0, testa.z + .6), Vector3(3.0, 1.2, .8), PRIMA, func(): return "Try the shutter",
			func(): l.messaggio("Lockdown shutter, motor-locked. In AFTER it can't still be holding."))
	# DOPO senza barriera: l'acqua nera arriva al primo gradino.
	blocco_dopo = k.blocco(x0, testa.z - .2, x1, testa.z - .5, 0.0, 2.6, null, DOPO, true)
	punto_acqua = l.usabile(Vector3(testa.x, .6, testa.z + .5), Vector3(3.0, 1.0, .8), DOPO,
			func(): return "" if l.barriera else "Look down the stairs",
			func(): l.messaggio("Black water, right to the top step. Line 2 has been flooded for years."))
	# La barriera: pannelli d'acciaio sulla testa delle scale. Nel Prima integra (chiude), nel Dopo piegata.
	var acciaio_p: Material = k.pbr("painted_metal_shutter", Color("#c7a32a"), 1.0, .7)
	var acciaio_d: Material = k.pbr("rusty_metal_shutter", Color("#7a5f3e"), 1.0, 1.6)
	for lato in [[x0 - .2, x0 + 1.4], [x1 - 1.4, x1 + .2]]:
		barriera_vis.append(k.blocco(lato[0], testa.z + .45, lato[1], testa.z + .2, 0.0, .9, acciaio_d, DOPO, false))
	var piegato = k.blocco(x0 + 1.4, testa.z + .45, x1 - 1.4, testa.z + .2, 0.0, .25, acciaio_d, DOPO, false)
	barriera_vis.append(piegato)
	barriera_vis.append(k.blocco(x0 - .2, testa.z + .45, x1 + .2, testa.z + .2, 0.0, .9, acciaio_p, PRIMA, false))
	for lato in [[x0 - .2, x0 + 1.4], [x1 - 1.4, x1 + .2]]:
		barriera_solida.append([k.blocco(lato[0], testa.z + .45, lato[1], testa.z + .2, 0.0, .9, null, DOPO, true), DOPO])
	barriera_solida.append([k.blocco(x0 - .2, testa.z + .45, x1 + .2, testa.z + .2, 0.0, .9, null, PRIMA, true), PRIMA])
	# Saracinesca del Dopo, arrugginita a mezz'aria (si passa sotto in piedi).
	asciutto.append(k.blocco(x0, testa.z - .15, x1, testa.z - .3, 2.15, 2.7, acciaio_d, DOPO, false))
	k.kit("Vegetation_HangingVines_Mature", Vector3(testa.x, 2.1, testa.z - .2), 0, DOPO)
	# La luce rossa d'emergenza che pulsa (Dopo) e un cartello sul palo.
	faro = k.luce(Vector3(testa.x, 3.0, testa.z + .8), Color("#ff2a18"), 1.6, 14.0, DOPO)
	k.blocco(testa.x - .14, testa.z + .7, testa.x + .14, testa.z + .9, 2.85, 3.0,
			k.colore(Color("#ff3a24"), .3, 0.0, 4.0), DOPO, false)
	k.luce(Vector3(testa.x, -1.2, z_fondo - 3.0), Color("#c9d6e6"), .5, 7.0, COMUNE)
	_applica()


func imposta_epoca(_e: int) -> void:
	pass


## Ritmo della luce rossa (la chiama il livello a ogni fotogramma attraverso _processa).
func processa(dt: float) -> void:
	if faro == null:
		return
	tempo += dt
	faro.light_energy = 1.0 + .9 * maxf(0.0, sin(tempo * 3.4))


func barriera_abbassata() -> void:
	_applica()


func _applica() -> void:
	var giu: bool = l.barriera
	for n in allagato:
		n.visible = not giu
	for n in asciutto:
		n.visible = giu
	for n in barriera_vis:
		n.visible = giu
	# L'acqua sbarra le scale nel Dopo finché la barriera non è giù; la barriera, quando c'è, sbarra il
	# Prima (integra) e nel Dopo lascia il varco piegato al centro.
	blocco_dopo.collision_layer = 0 if giu else l.L_EPOCA[DOPO]
	for coppia in barriera_solida:
		(coppia[0] as StaticBody3D).collision_layer = l.L_EPOCA[coppia[1]] if giu else 0


## Sotto la saracinesca, nel Dopo a barriera abbassata: si scende nella metro.
func arrivato(p: Vector3) -> bool:
	return l.barriera and l.epoca == DOPO and raccordo.oltre(p)


## Nella trincea o sulla scala coperta (fino all'atrio, y -5): più giù si è caduti, e si riparte.
func sulle_scale(p: Vector3) -> bool:
	return absf(p.x - testa.x) < LARGO * .5 + .7 and p.z < testa.z + .2 and p.z > testa.z - LUNGO - 5.0 and p.y > -5.8


func salva() -> Dictionary:
	return {}


func ripristina(_dati: Dictionary) -> void:
	_applica()
