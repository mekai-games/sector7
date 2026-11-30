extends RefCounted
## Vano della scala principale (x 13,5..20, z -6,5..1,2), dal 30 al 31.
##
##   31  pianerottolo d'arrivo; la scala verso il tetto continua (rampa, pianerottolo, rampa fino al torrino
##       sul tetto, che si vede dal buco nel soffitto) ma è crollata: lastre e macerie sui gradini, non si passa.
##   ↕   due rampe da 2 m con il pianerottolo intermedio a est, parapetto pieno tra le rampe e
##       corrimano a muro, luce fredda dall'alto e una lampada d'emergenza sul pianerottolo.
##   30  pianerottolo; la rampa verso il 29 è crollata: lastre e detriti la riempiono fino al soffitto.
## Tutte le superfici in cemento; i numeri di piano dipinti a stencil sul muro di fronte alla porta.

const M := preload("res://Game/Fase1/torre/misure.gd")
const COMUNE := -1
## Rampe: piede e testa in X, assi delle due rampe in Z, larghezza.
const XS := 15.5
const XM := 19.0
const XF := 19.9
const ZA := -2.4
const ZB := -4.7
const LARGO := 2.0

var torre
var mat


func _init(nuova_torre, materiali) -> void:
	torre = nuova_torre
	mat = materiali


func costruisci() -> void:
	for n in [30, 31]:
		_pareti(n)
	_rampe()
	_tetto_sepolto()
	_crollo_verso_il_29()


func _pareti(n: int) -> void:
	var c = torre._cantieri[n]
	var p = torre.piani[n]
	c.gruppo = "%d_scala" % n
	var y := M.y(n)
	var muro: Material = mat.cemento
	# Muro verso il corridoio (con la porta): intonaco dal lato del corridoio, cemento dentro.
	c.muro_z(M.SCALA_X0, -M.CORRIDOIO, M.CORRIDOIO, y, M.LIBERA, muro, mat.intonaco, COMUNE, [[-.5, .5, 0.0, 2.14]], .2)
	c.muro_z(M.SCALA_X0, M.SCALA_Z0, -M.CORRIDOIO, y, M.LIBERA, muro, muro, COMUNE, [], .2)
	c.muro_x(M.SCALA_Z0, M.SCALA_X0, M.X1, y, M.LIBERA, muro, muro, COMUNE, [], .2)
	c.muro_x(M.SCALA_Z1, M.SCALA_X0, M.X1, y, M.LIBERA, muro, muro, COMUNE, [], .2)
	c.muro_z(M.X1, M.SCALA_Z0, M.SCALA_Z1, y, M.LIBERA, muro, muro, COMUNE, [], .3)
	# Pianerottolo e zoccolo scuro lungo i muri.
	c.tra(Vector3(M.SCALA_X0 + .1, y - .02, M.SCALA_Z0 + .1), Vector3(XS, y + .012, M.SCALA_Z1 - .1), mat.gradino, COMUNE, false)
	for z in [M.SCALA_Z0 + .1, M.SCALA_Z1 - .1]:
		var s := signf(z)
		c.tra(Vector3(M.SCALA_X0 + .1, y, z - s * .015), Vector3(M.X1 - .3, y + .12, z), mat.metallo_scuro, COMUNE, false)
	p.uscita(Vector3(M.SCALA_X0 - .1, y + 2.42, 0), -90.0)
	# Numero di piano dipinto a stencil sul muro sud del pianerottolo, ben visibile dalla porta.
	var numero: Label3D = c.scritta(str(n), Vector3(14.5, y + 1.55, M.SCALA_Z0 + .101), 0.0, COMUNE, 220,
			Color("#c7bfa8"), .004, true)
	numero.outline_size = 0
	numero.set_meta("stile_scritta", "stencil")
	var freccia: Label3D = c.scritta("▼ 29   ▲ ROOF" if n == 31 else "▲ 31   ▼ 29", Vector3(14.5, y + .85, M.SCALA_Z0 + .101),
			0.0, COMUNE, 64, Color("#a39a83"), .0035, true)
	freccia.outline_size = 0
	freccia.set_meta("stile_scritta", "stencil")
	# Luce fredda e fioca dall'alto del pianerottolo.
	var l: OmniLight3D = c.luce(Vector3(14.4, y + 2.9, -2.6), Color("#c6d2d6"), 1.1, 7.5, COMUNE, false)
	l.light_volumetric_fog_energy = .8
	p.luci.append(l)
	c.scatola(Vector3(14.4, y + M.LIBERA - .05, -2.6), Vector3(.5, .06, .5), mat.neon_acceso, COMUNE, false)


func _rampe() -> void:
	var c = torre._cantieri[30]
	var p = torre.piani[30]
	c.gruppo = "30_scala"
	var y := M.y(30)
	var meta := y + M.H * .5
	# Le due rampe, il pianerottolo intermedio e le balaustre sul vano stretto tra le rampe (cantiere.gd).
	c.scala_doppia(y, M.H, XS, XM, XF, ZA, ZB, -5.95, -1.3, LARGO, COMUNE, mat.gradino, mat.cemento)
	# Il bordo esterno della prima rampa dà sul pianerottolo del 30: balaustra sopra e, sotto, il muretto a
	# gradoni che chiude il triangolo sotto la rampa (lì sotto non si passa: prima una ringhiera piatta, con i
	# montanti che bucavano i gradini).
	var fuori_a := ZA + LARGO * .5 - .05
	c.balaustra(Vector3(XS, y, fuori_a), Vector3(XM, meta, fuori_a), COMUNE, mat.metallo_scuro)
	var n := roundi(M.H * .5 / .175)
	var pedata := (XM - XS) / n
	var alzata := M.H * .5 / n
	for k in n:
		var x0 := XS + pedata * k
		# Fin sotto la pedata del gradino (le scatole dei gradini sono alte 18 cm).
		var cima := y + alzata * (k + 1) - .18
		if cima - y < .05:
			continue
		c.tra(Vector3(x0, y, fuori_a - .06), Vector3(x0 + pedata, cima, fuori_a + .06), mat.cemento, COMUNE, true)
	# Il bordo esterno della seconda rampa dà sul vano della scala crollata verso il 29: balaustra.
	var fuori_b := ZB - LARGO * .5 + .05
	c.balaustra(Vector3(XM, meta, fuori_b), Vector3(XS, y + M.H, fuori_b), COMUNE, mat.metallo_scuro)
	# Il pianerottolo intermedio: il suo bordo verso il vuoto sopra il crollo, a sud.
	c.ringhiera(Vector3(XM, meta, -5.92), Vector3(XF, meta, -5.92), COMUNE, mat.metallo_scuro, true, 1.0)
	# Lampada d'emergenza sul pianerottolo intermedio.
	p.emergenza(Vector3(M.X1 - .32, meta + 1.9, (ZA + ZB) * .5), Vector3(-1, 0, 0), .8)
	# Al 31, la testa della seconda rampa: la balaustra prosegue piana lungo il vano fino alla rampa del tetto.
	var c31 = torre._cantieri[31]
	c31.gruppo = "31_scala"
	var dentro_b := ZB + LARGO * .5 - .05
	c31.ringhiera(Vector3(XS, 0, dentro_b), Vector3(XS, 0, ZA - LARGO * .5 + .05), COMUNE, mat.metallo_scuro, true, 1.05)


## Al 31 la rampa verso il tetto si ferma dopo pochi gradini: la rampa di sopra è venuta giù e riempie il
## vano fino al soffitto. Un cumulo che parte dal pavimento e sale sui gradini, una lastra spezzata stesa
## bassa sopra i gradini, blocchi impilati che arrivano al buco nel soffitto, i ferri dai bordi rotti. Niente
## lastra intera appoggiata dal gradino al soffitto: da sotto e di lato si leggeva come un muro storto in aria.
func _tetto_sepolto() -> void:
	var c = torre._cantieri[31]
	var p = torre.piani[31]
	c.gruppo = "31_scala"
	# La scala verso il tetto c'è tutta, come quelle di sotto: rampa, pianerottolo, rampa fino al solaio del
	# tetto, che sopra il vano è aperto (piano_31.fori_soffitto) sul torrino (`_torrino`). Fabio, 26/11: dal
	# pianerottolo si vede che la scala continua, ed è il crollo sui gradini a chiuderla.
	c.scala_doppia(0.0, M.H, XS, XM, XF, ZA, ZB, -5.95, -1.3, LARGO, COMUNE, mat.gradino, mat.cemento)
	var gradino := func(x: float) -> float: return clampf((x - XS) / (XM - XS), 0.0, 1.0) * M.H * .5
	_torrino()
	_crollo_rampa_alta()
	# La lastra spezzata stesa sui gradini, bassa: il piede sul secondo gradino, la testa sul cumulo.
	var basso := Vector3(16.05, gradino.call(16.05) + .12, ZA + .1)
	var alto := Vector3(17.65, 1.25, ZA - .05)
	var d := alto - basso
	var base := Basis(Vector3.BACK, atan2(d.y, d.x)) * Basis(Vector3.UP, .06)
	p.lastra_rotta(Transform3D(base, (basso + alto) * .5), Vector3(d.length() + .1, .24, 1.9), mat.cemento_rotto)
	p.ferri(basso + Vector3(-.04, .02, -.45), Vector3(-1, .35, 0), 4, .35)
	# Il cumulo sale in tre cupole, una appoggiata sull'altra verso il muro di fondo: una massa sola, alta più di
	# due metri (più di quanto si salga con un salto dai gradini). Niente blocchi impilati nell'aria né pezzi
	# appesi al soffitto.
	# (Le cupole poggiano sulla rampa, alla quota dei suoi gradini: piano.macerie poggia sul pavimento del piano
	# se la quota data è a meno di un metro, e lì sotto la cupola bucava il soffitto della rampa di sotto.)
	p.macerie(Vector3(18.05, gradino.call(18.05) - .1, ZA + .1), .8, 9, false, 1.35)
	p.macerie(Vector3(18.5, gradino.call(18.5) + .3, ZA - .15), .6, 6, false, 1.0)
	# Qualche blocco grosso affondato nel fianco del cumulo, verso le rampe.
	for b in [[17.35, .95, -.75, .55], [17.55, 1.05, .8, .5], [17.9, 1.75, -.7, .48], [18.0, 1.8, .7, .45]]:
		var lato: float = b[3]
		p.blocco_rotto(Transform3D(Basis.from_euler(Vector3(.35, b[0] * 2.7 + b[2], .25)), Vector3(b[0], b[1], ZA + b[2])),
				Vector3(lato, lato * .62, lato * .85), mat.cemento_rotto)
	# I ferri della rampa spezzata che escono dalla cima del cumulo.
	p.ferri(Vector3(18.2, 2.55, ZA - .3), Vector3(-1, .5, 0), 4, .55)
	# Calcinacci rotolati sui primi gradini e sul pianerottolo.
	for b in [[15.85, -.6, .3], [15.7, .55, .26], [16.0, .1, .22]]:
		var x: float = b[0]
		var lato: float = b[2]
		p.blocco_rotto(Transform3D(Basis.from_euler(Vector3(.2, x * 3.1, -.15)), Vector3(x, gradino.call(x) + lato * .3, ZA + b[1])),
				Vector3(lato, lato * .6, lato * .9), mat.cemento_rotto)
	for b in [[15.1, -1.3, .24], [14.8, .5, .18], [15.25, .95, .2]]:
		var lato: float = b[2]
		p.blocco_rotto(Transform3D(Basis.from_euler(Vector3(.1, b[0] * 5.0, .2)), Vector3(b[0], lato * .28, ZA + b[1])),
				Vector3(lato, lato * .55, lato * .85), mat.cemento_rotto)
	# Il passaggio è chiuso: solido dal piede della lastra al soffitto. Fino a x 18,2: oltre, la rampa del
	# 30 sotto non avrebbe più spazio per la testa.
	c.tra(Vector3(16.15, -.25, ZA - LARGO * .5 - .1), Vector3(18.2, M.LIBERA, ZA + LARGO * .5 + .1), null, COMUNE, true)
	p.punti["macerie_tetto"] = Vector3(16.2, 1.0, ZA)


## Il torrino della scala sul tetto: muri, soffitto e il pianerottolo d'arrivo, chiusi. Una luce fredda e
## fioca da una feritoia: dal 31 si vede la rampa alta salire nel buio.
func _torrino() -> void:
	var c = torre._cantieri[31]
	var p = torre.piani[31]
	c.gruppo = "31_torrino"
	var y := M.H
	var alto := 2.7
	var muro: Material = mat.cemento
	c.muro_z(M.SCALA_X0, M.SCALA_Z0, M.SCALA_Z1, y, alto, muro, muro, COMUNE, [], .2)
	c.muro_z(M.X1, M.SCALA_Z0, M.SCALA_Z1, y, alto, muro, muro, COMUNE, [], .3)
	c.muro_x(M.SCALA_Z0, M.SCALA_X0, M.X1, y, alto, muro, muro, COMUNE, [], .2)
	c.muro_x(M.SCALA_Z1, M.SCALA_X0, M.X1, y, alto, muro, muro, COMUNE, [], .2)
	c.tra(Vector3(M.SCALA_X0 - .1, y + alto, M.SCALA_Z0 - .1), Vector3(M.X1 + .15, y + alto + .25, M.SCALA_Z1 + .1),
			mat.soffitto_macchiato, COMUNE, true)
	# La porta del tetto in cima, sul pianerottolo: chiusa e piegata dal crollo.
	c.tra(Vector3(M.SCALA_X0 + .1, y, -.9), Vector3(M.SCALA_X0 + .16, y + 2.1, .05), mat.porta_tagliafuoco, COMUNE, false)
	var l: OmniLight3D = c.luce(Vector3(16.5, y + 2.2, -3.2), Color("#aab7bb"), .55, 6.0, COMUNE, false)
	l.light_volumetric_fog_energy = .6
	p.luci.append(l)
	p.emergenza(Vector3(M.X1 - .32, y + 1.9, -2.2), Vector3(-1, 0, 0), .45)


## Il crollo sulla rampa alta e sul pianerottolo di mezzo: il soffitto del torrino ha ceduto, una lastra è
## scivolata giù sui gradini fino al pianerottolo e le macerie riempiono il resto. Si vede dal 31, non ci si
## arriva (il cumulo della prima rampa e il solido lo chiudono).
func _crollo_rampa_alta() -> void:
	var p = torre.piani[31]
	var meta := M.H * .5
	var gradino_b := func(x: float) -> float: return meta + clampf((XM - x) / (XM - XS), 0.0, 1.0) * M.H * .5
	# La lastra: dal pianerottolo di mezzo fin quasi in cima alla rampa alta, appena girata.
	var basso := Vector3(19.1, meta + .2, ZB + .1)
	var alto := Vector3(16.4, gradino_b.call(16.4) + .55, ZB - .15)
	var d := alto - basso
	var base := Basis(Vector3.BACK, atan2(d.y, d.x) + PI) * Basis(Vector3.UP, -.08)
	p.lastra_rotta(Transform3D(base, (basso + alto) * .5), Vector3(d.length() + .2, .26, 1.85), mat.cemento_rotto)
	p.ferri(alto + Vector3(-.1, .1, .5), Vector3(-1, .2, .3), 5, .4)
	# Macerie sul pianerottolo di mezzo e sui gradini alti.
	p.macerie(Vector3(19.45, meta, (ZA + ZB) * .5), .75, 10, false, .7)
	p.macerie(Vector3(17.6, gradino_b.call(17.6), ZB - .2), .7, 9, false, .55)
	p.macerie(Vector3(15.9, gradino_b.call(15.9) + .05, ZB + .2), .55, 7, false, .4)
	for b in [[18.6, .35, .42], [17.1, -.5, .36], [16.3, .45, .3]]:
		var x: float = b[0]
		var lato: float = b[2]
		p.blocco_rotto(Transform3D(Basis.from_euler(Vector3(.3, x * 2.3, .2)), Vector3(x, gradino_b.call(x) + lato * .35, ZB + b[1])),
				Vector3(lato, lato * .6, lato * .85), mat.cemento_rotto)


## Al 30 la rampa che scendeva al 29 non c'è più: due lastre crollate e detriti la riempiono.
func _crollo_verso_il_29() -> void:
	var c = torre._cantieri[30]
	var p = torre.piani[30]
	c.gruppo = "30_scala"
	var y := M.y(30)
	p.lastra_rotta(Transform3D(Basis(Vector3.BACK, deg_to_rad(24)), Vector3(17.4, y + .85, ZB)), Vector3(3.4, .26, 2.2),
			mat.cemento_rotto)
	p.lastra_rotta(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-18)) * Basis(Vector3.UP, .2), Vector3(18.9, y + .5, ZB + .3)),
			Vector3(1.6, .22, 2.0), mat.cemento_rotto)
	p.macerie(Vector3(16.6, y, ZB), .9, 10, false, .45)
	for d in [[16.1, -.5, .5], [16.4, .5, .4], [15.9, .1, .3], [16.8, -.8, .35], [17.2, .7, .3], [16.5, -.1, .22]]:
		var lato: float = d[2]
		p.blocco_rotto(Transform3D(Basis.from_euler(Vector3(.3, d[0] * 2.3, .2)), Vector3(d[0], y + lato * .3, ZB + d[1])),
				Vector3(lato, lato * .55, lato * .8), mat.cemento_rotto)
	p.ferri(Vector3(18.0, y + 1.6, ZB), Vector3(-1, .4, 0), 7, .7)
	# Solido solo fin sotto la rampa che sale (a x 19 è a +1,75 m): sopra si cammina.
	c.tra(Vector3(XS + .3, y, -5.95), Vector3(M.X1 - .3, y + 1.45, -3.6), null, COMUNE, true)
	p.punti["macerie_scala"] = Vector3(16.2, y + .8, ZB)
