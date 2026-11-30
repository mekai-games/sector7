extends "res://Game/Fase1/torre/piano.gd"
## Piano 21: il cunicolo di servizio sotto il 22 della S-Corp. Ci si cala dalla grata del corridoio del 22
## (aperta col piede di porco, sequenze/evasione.gd). Un corridoio di cemento lungo e buio da un capo
## all'altro della torre, cavi e tubi sul soffitto, nessuna luce. A est gira ad angolo verso sud in un
## braccio cieco, nella nebbia bassa: da lì arriva l'orda, e non si vede dove comincia. A ovest il muro di
## facciata è spaccato da una crepa grande: l'unica luce, il giorno.
## Dalla crepa si salta nel palazzo di fronte. Niente esce dalla sagoma della torre: la crepa è un buco
## nel muro, con il davanzale, piatto nella facciata.

## Crepa nella facciata ovest: da z a z, dal davanzale all'alto (sopra il pavimento). Quasi tutta la
## larghezza del cunicolo e quasi fino al soffitto.
const CREPA := Vector2(-1.02, 1.08)
const DAVANZALE := .4
const CREPA_ALTO := 2.95
## Fondo est del cunicolo (x) e braccio che gira a sud (x da, x a; z dove finisce).
const FONDO_EST := 18.8
const BRACCIO := Vector2(16.4, 18.8)
const BRACCIO_FINE := -8.6
## Il buco della grata nel pavimento del 22, sopra il cunicolo: ci si cade dentro.
const GRATA_22 := preload("res://Game/Fase1/torre/piano_22.gd").GRATA


func costruisci() -> void:
	c.gruppo = "21_cunicolo"
	var z := M.CORRIDOIO
	var muro: Material = mat.cemento
	c.muro_x(-z, M.X0, BRACCIO.x, y, M.LIBERA, muro, muro, COMUNE, [], .2)
	c.muro_x(z, M.X0, FONDO_EST, y, M.LIBERA, muro, muro, COMUNE, [], .2)
	c.muro_z(FONDO_EST, -z, z, y, M.LIBERA, muro, muro, COMUNE, [], .2)
	# Il braccio a sud: due muri e il fondo cieco. Non ci si arriva (l'orda è lì) e non si vede la fine.
	c.muro_z(BRACCIO.x, -z, BRACCIO_FINE, y, M.LIBERA, muro, muro, COMUNE, [], .2)
	c.muro_z(BRACCIO.y, -z, BRACCIO_FINE, y, M.LIBERA, muro, muro, COMUNE, [], .2)
	c.muro_x(BRACCIO_FINE, BRACCIO.x, BRACCIO.y, y, M.LIBERA, muro, muro, COMUNE, [], .2)
	# Pavimento di cemento grezzo, una canalina lungo il muro sud.
	c.tra(Vector3(M.X0 + .3, y - .02, -z + .1), Vector3(FONDO_EST, y + .012, z - .1), mat.cemento_rotto, COMUNE, false)
	c.tra(Vector3(BRACCIO.x + .1, y - .02, BRACCIO_FINE), Vector3(BRACCIO.y - .1, y + .012, -z + .1), mat.cemento_rotto, COMUNE, false)
	c.tra(Vector3(M.X0 + .3, y + .012, -z + .1), Vector3(BRACCIO.x, y + .05, -z + .32), mat.metallo_scuro, COMUNE, false)
	# Nebbia bassa e scura nella metà est e nel braccio: il fondo sparisce, si vede solo col fascio della torcia.
	for nebbia in [[Vector3(12.0, y + .9, 0), Vector3(13.6, 1.8, 2.4), .3], [Vector3(17.6, y + 1.2, -4.8), Vector3(2.4, 2.6, 7.6), .6],
			[Vector3(17.6, y + 1.4, 0), Vector3(2.4, 2.8, 2.4), .55]]:
		var v := FogVolume.new()
		v.size = nebbia[1]
		var m := FogMaterial.new()
		m.density = nebbia[2]
		m.albedo = Color("#6f7671")
		m.edge_fade = .7
		v.material = m
		radice.add_child(v)
		v.global_position = nebbia[0]
	_soffitto_tecnico()
	_facciata_crepa()
	for x in [8.5, 1.0, -6.5, -13.0]:
		macchia(Vector3(x + rng.randf_range(-1.0, 1.0), y + .014, rng.randf_range(-.6, .6)), Vector3.UP, rng.randf_range(.5, 1.0), rng.randf() * 180)
	macerie(Vector3(-9.0, y, -.7), .4, 5, false, .12)
	macerie(Vector3(5.5, y, .7), .4, 5, false, .12)
	punti["arrivo_tunnel"] = Vector3(2.0, y, 0.0)
	punti["fondo_tunnel"] = Vector3((BRACCIO.x + BRACCIO.y) * .5, y, 0.0)
	punti["crepa"] = Vector3(M.X0 + .3, y, (CREPA.x + CREPA.y) * .5)


## Il soffitto del cunicolo: tre condotte e un fascio di cavi lungo tutto il corridoio, staffe ogni 2 m.
func _soffitto_tecnico() -> void:
	var alto := y + M.LIBERA
	# Sotto il buco della grata del 22 (ci si cade dentro) niente tubi né staffe: i tratti si fermano ai bordi.
	var buco := Vector2(GRATA_22.position.x - .12, GRATA_22.end.x + .12)
	for tratto in [Vector2(M.X0 + .3, buco.x), Vector2(buco.y, FONDO_EST)]:
		for tubo in [[-.85, .16, mat.metallo_scuro], [-.45, .1, mat.metallo], [.7, .2, mat.metallo_scuro]]:
			var zt: float = tubo[0]
			var r: float = tubo[1]
			c.tra(Vector3(tratto.x, alto - .12 - r * 2.0, zt - r), Vector3(tratto.y, alto - .12, zt + r), tubo[2], COMUNE, false)
		c.tra(Vector3(tratto.x, alto - .2, .1), Vector3(tratto.y, alto - .14, .35), mat.nero, COMUNE, false)
	var x := FONDO_EST - 1.0
	while x > M.X0 + .5:
		if x < buco.x - .1 or x > buco.y + .1:
			c.tra(Vector3(x - .03, alto - .55, -1.1), Vector3(x + .03, alto, -1.05), mat.metallo_scuro, COMUNE, false)
			c.tra(Vector3(x - .03, alto - .55, -1.1), Vector3(x + .03, alto - .5, 1.1), mat.metallo_scuro, COMUNE, false)
		x -= 2.0
	# Qua e là un cavo che pende.
	for xc in [9.7, 3.4, -4.2, -11.8]:
		c.pezzo(Transform3D(Basis(Vector3.BACK, rng.randf_range(-.2, .2)), Vector3(xc, alto - .55, .25)), Vector3(.02, .8, .02),
				mat.nero, COMUNE, false)


## La facciata ovest del cunicolo (tratto O2 dell'involucro), spessa e piena, con la crepa: un buco
## frastagliato nel muro, dal davanzale a 2,4 m, a filo della facciata. Fuori niente: solo il vuoto e il
## palazzo di fronte. Dalla crepa entra la luce del giorno, l'unica del cunicolo.
func _facciata_crepa() -> void:
	segna_facciata("O", 2)
	var sp := .32
	var x := M.X0
	var pietra: Material = mat.cemento
	c.muro_z(x + sp * .5, -2.0, 2.0, y - .25, 3.5, pietra, pietra, COMUNE,
			[[CREPA.x, CREPA.y, DAVANZALE + .25, CREPA_ALTO + .25]], sp)
	# Bordi frastagliati, dentro lo spessore del muro (niente sporge fuori né dentro).
	var pezzi: Array = []
	var caso := RandomNumberGenerator.new()
	caso.seed = 2121
	var zc := (CREPA.x + CREPA.y) * .5
	for lato in [[CREPA.x, 1.0], [CREPA.y, -1.0]]:
		for k in 9:
			var h := lerpf(DAVANZALE + .1, CREPA_ALTO - .15, (k + caso.randf()) / 9.0)
			var d := Vector3(sp * .9, caso.randf_range(.22, .5), caso.randf_range(.12, .42))
			pezzi.append([MACERIE.blocco(k + 7), Transform3D(Basis.from_scale(d),
					Vector3(x + sp * .5, y + h, float(lato[0]) + float(lato[1]) * d.z * .35))])
	for k in 7:
		var zk := lerpf(CREPA.x + .15, CREPA.y - .15, (k + .5) / 7.0)
		var d := Vector3(sp * .9, caso.randf_range(.14, .48), caso.randf_range(.2, .45))
		pezzi.append([MACERIE.blocco(k + 30), Transform3D(Basis.from_scale(d), Vector3(x + sp * .5, y + CREPA_ALTO - d.y * .3, zk))])
		var db := Vector3(sp * .9, caso.randf_range(.1, .22), caso.randf_range(.2, .4))
		pezzi.append([MACERIE.blocco(k + 50), Transform3D(Basis.from_scale(db), Vector3(x + sp * .5, y + DAVANZALE + db.y * .2, zk))])
	_unione(pezzi, pietra)
	# Calcinacci sotto la crepa, dentro.
	macerie(Vector3(x + .9, y, zc), .55, 7, false, .14)
	# Il giorno: chiaro e freddo, dalla crepa verso il corridoio (le luci stanno nel piano del muro).
	var giorno: OmniLight3D = c.luce(Vector3(x + .6, y + 1.5, zc), Color("#c9d6dd"), 1.6, 7.0, COMUNE, false)
	giorno.light_volumetric_fog_energy = 1.2
	var fascio: SpotLight3D = c.faretto(Vector3(x + .1, y + 2.1, zc), Vector3(1, -.25, 0), Color("#d6e1e6"), 4.0, 26.0, 22.0,
			COMUNE, false)
	fascio.light_volumetric_fog_energy = 2.5
	luci.append(giorno)
	luci.append(fascio)


func fori_pavimento() -> Array:
	# Il pozzo dell'ascensore continua sotto.
	return [Rect2(Vector2(12.1, 1.28), Vector2(3.4, 3.1))]


func dettagli_generici() -> bool:
	return false


## Segno per dettagli.gd: questo piano non ha il corridoio da appartamenti (niente applique né cornici).
func cunicolo() -> bool:
	return true
