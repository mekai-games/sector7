extends RefCounted
## L'infezione nella torre (Game/Nucleo/infezione/infezione.gd): più si scende, più la specie si è presa
## l'edificio.
##   31   poche vene sul muro accanto al crollo ovest: il primo segno
##   30   la camera del 30B, dove la Nidiata mangia: carne sotto di loro, tre uova verso la finestra, un
##        organo sul muro
##   29   il crollo ovest da cui il branco è salito: biomassa, vene sui muri, un organo, fili dal soffitto
##   22   il caveau A-07: il nido della creatura che lo sorvegliava (tolta), cinque uova, organi sul muro
##        di fondo, fili dal soffitto. Nel corridoio la carne esce da sotto il muro del 22E murato.
##   21   il cunicolo verso est, da dove arriva l'orda: organi e carne su muri e soffitto
## Le uova si rompono sparando (uovo.gd).
## Oltre ai punti fatti a mano, ogni piano ha la sua diffusione (`diffondi`): chiazze, resina, funghi,
## pustole, fili e spore sparsi a caso, sempre più fitti scendendo (DENSITA).

const INFEZIONE := preload("res://Game/Nucleo/infezione/infezione.gd")
const M := preload("res://Game/Fase1/torre/misure.gd")
## Pezzi sparsi per m² di pianta, piano per piano: al 31 un segno, al 21 la tana. Nel corridoio, dove si
## passa, molto più fitti che nelle stanze.
const DENSITA := {31: .015, 30: .03, 29: .04, 22: .06, 21: .1}
const DENSITA_CORRIDOIO := {31: .16, 30: .26, 29: .36, 22: .5, 21: .62}

## Tutti i costruttori, uno per piano (le uova per chi le conta: le prove).
static func semina(liv: Node3D) -> Array:
	var t: Node3D = liv.torre
	var fatti: Array = []
	var su := Vector3.UP
	var giu := Vector3.DOWN
	# Faccia dei muri del corridoio (spessi 16–20 cm): il punto esatto lo trova `appoggia`.
	var cz := M.CORRIDOIO - .09

	# 31: il primo segno, accanto al crollo ovest.
	var y31 := M.y(31)
	var i31 = INFEZIONE.new(liv, t.radici[31], -1, 3101)
	i31.chiazza(Vector3(-15.6, y31 + 1.2, cz), Vector3(0, 0, -1), 1.6, true)
	i31.chiazza(Vector3(-16.2, y31, .6), su, 1.1)
	i31.vena(Vector3(-16.4, y31, .9), su, Vector3(1, 0, -.2), 1.4, .02)
	fatti.append(i31)

	# 30B: sotto la Nidiata, uova verso la finestra, un organo sul muro ovest.
	var p30 = t.piani[30]
	var i30 = INFEZIONE.new(liv, t.radici[30], -1, 3002)
	i30.chiazza(p30.pt("B", 3.5, 5.6), su, 3.0)
	i30.chiazza(p30.pt("B", 4.0, 7.6), su, 2.0)
	for q in [p30.pt("B", 3.2, 8.0), p30.pt("B", 3.9, 8.35), p30.pt("B", 4.6, 7.85)]:
		i30.uovo(q, .5)
	i30.organo(p30.pt("B", .03, 4.3, 1.7), Vector3(1, 0, 0), .38)
	i30.chiazza(p30.pt("B", .03, 5.0, .9), Vector3(1, 0, 0), 2.0)
	fatti.append(i30)

	# 29: il crollo ovest.
	var y29 := M.y(29)
	var i29 = INFEZIONE.new(liv, t.radici[29], -1, 2903)
	i29.chiazza(Vector3(-17.4, y29, 0), su, 2.6)
	i29.chiazza(Vector3(-15.8, y29, -.4), su, 1.6)
	i29.organo(Vector3(-18.2, y29 + 1.6, -cz), Vector3(0, 0, 1), .42)
	i29.chiazza(Vector3(-16.6, y29 + 1.3, cz), Vector3(0, 0, -1), 2.2, true)
	i29.chiazza(Vector3(-17.0, y29 + M.LIBERA, 0), giu, 2.0)
	i29.filamenti(Vector3(-17.2, y29, .1), y29 + M.LIBERA, 4, 1.1)
	fatti.append(i29)

	# Le tane fatte a mano: il crollo del 29 (da cui il branco è salito), il nido del caveau.
	i29.tana(Vector3(-17.0, y29, 0.2), su, 1.7)

	# 22A: il nido del caveau.
	var y22 := M.y(22)
	var p22 = t.piani[22]
	var i22 = INFEZIONE.new(liv, t.radici[22], -1, 2204)
	# Tra la pedana del pendolo (raggio 2,4 attorno alla teca) e la facciata.
	i22.nido(p22.pt("A", 4.4, 7.9), 1.0, 6, [[p22.pt("A", 3.6, 8.6, 1.7), Vector3(0, 0, 1)],
			[p22.pt("A", 5.6, 8.6, 2.3), Vector3(0, 0, 1)]], y22 + M.LIBERA)
	i22.filamenti_tana(p22.pt("A", 4.4, 7.9), su, 1.3, 380)
	i22.tana(Vector3(p22.pt("A", 4.4, 7.9).x, y22 + M.LIBERA, p22.pt("A", 4.4, 7.9).z), giu, 1.4, false)
	# 22E: la carne esce da sotto il muro dei soggetti falliti.
	var varco: Vector3 = t.punto("varco_22e")
	i22.chiazza(Vector3(varco.x, y22, cz - .5), su, 1.8)
	i22.chiazza(Vector3(varco.x + .3, y22 + 1.1, cz), Vector3(0, 0, -1), 2.0, true)
	for k in 3:
		i22.vena(Vector3(varco.x - .6 + k * .6, y22, cz - .05), su, Vector3(k - 1, 0, -1), 1.2, .025)
	fatti.append(i22)

	# 21: il cunicolo verso est.
	var y21 := M.y(21)
	var i21 = INFEZIONE.new(liv, t.radici[21], -1, 2105)
	i21.organo(Vector3(14.6, y21 + 1.7, -cz), Vector3(0, 0, 1), .45)
	i21.organo(Vector3(11.2, y21 + 2.2, cz), Vector3(0, 0, -1), .35)
	i21.chiazza(Vector3(13.0, y21 + M.LIBERA, 0), giu, 2.4)
	i21.chiazza(Vector3(15.4, y21, .2), su, 2.0)
	i21.chiazza(Vector3(9.4, y21 + 1.0, -cz), Vector3(0, 0, 1), 2.0, true)
	i21.filamenti(Vector3(12.6, y21, 0), y21 + M.LIBERA, 5, 1.0)
	i21.tana(Vector3(13.6, y21 + M.LIBERA, 0), giu, 1.3, false)
	i21.tana(Vector3(9.0, y21 + 1.2, -cz), Vector3(0, 0, 1), 1.2, false)
	fatti.append(i21)

	# La diffusione, piano per piano (stesso costruttore dei punti a mano: le uova restano quelle).
	var crepa: Vector3 = t.punto("crepa")
	var evita := [[crepa, 2.6], [t.punto("varco_22e"), 1.0]]
	for inf in fatti:
		var n: int = {i31: 31, i30: 30, i29: 29, i22: 22, i21: 21}[inf]
		var y := M.y(n)
		var corridoio := AABB(Vector3(M.X0 + .2, y, -M.CORRIDOIO), Vector3(M.FINE_CORRIDOIO - M.X0 - .2, M.LIBERA, 2.0 * M.CORRIDOIO))
		# Nel cunicolo del 21 si corre con l'orda alle spalle: lì le tane non rallentano.
		inf.diffondi(corridoio, DENSITA_CORRIDOIO[n], evita, n != 21)
		var vol := AABB(Vector3(M.X0 + .2, y, M.Z0 + .2), Vector3(M.X1 - M.X0 - .4, M.LIBERA, M.Z1 - M.Z0 - .4))
		inf.diffondi(vol, DENSITA[n], evita)
	return fatti
