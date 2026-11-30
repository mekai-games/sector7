extends RefCounted
## Base dei piani della torre. Ogni piano giocabile (piano_31.gd, piano_30.gd, piano_29.gd) estende
## questa classe e riempie `costruisci()` usando gli aiuti qui sotto: coordinate degli appartamenti,
## corridoio con le porte, pareti, arredi con collisione a scatola, macerie, luci, facciate.
##
## Coordinate di un appartamento: `u` lungo X dallo spigolo ovest (0..8), `w` in profondità dal
## muro del corridoio verso la facciata (0..8,8). Valgono uguali a sud e a nord (pianta specchiata).
## I punti notevoli (oggetti, mostri, inneschi) vanno in `punti`, le porte in `porte`: le sequenze
## della Fase 1 li leggono da lì.

const SCRITTE := preload("res://Game/Nucleo/scritte.gd")
const M := preload("res://Game/Fase1/torre/misure.gd")
const PORTA := preload("res://Game/Nucleo/porta.gd")
const MACERIE := preload("res://Game/Fase1/torre/macerie.gd")
const BASE := preload("res://Game/Nucleo/livello_base.gd")
const PULITI := preload("res://Game/Atmosfera/materiali_prima.gd")
const ARMADIETTO := preload("res://Game/Fase1/oggetti/armadietto.gd")
const COMUNE := -1
const PROFONDO := 8.8
const LARGO_PORTA := .92

var liv: Node3D
var c
var mat
var numero: int
var y: float
var radice: Node3D
var punti := {}
var porte := {}
## Aperture dei due muri del corridoio ([x0, x1, basso, alto]) per lato (M.SUD, M.NORD):
## dettagli.gd ci evita applique, boiserie e bocchette.
var aperture_corridoio := {}
var luci: Array[Light3D] = []
var _facciate: Array = []
var rng := RandomNumberGenerator.new()


func _init(livello: Node3D, cantiere, materiali, n: int) -> void:
	liv = livello
	c = cantiere
	mat = materiali
	numero = n
	y = M.y(n)
	radice = cantiere.radice
	rng.seed = 7100 + n


## Da riempire nelle sottoclassi.
func costruisci() -> void:
	pass


## Buchi nel pavimento di questo piano (Rect2 in x, z), per il solaio.
func fori_pavimento() -> Array:
	return []


## Buchi nel soffitto di questo piano, cioè nel pavimento del piano sopra.
func fori_soffitto() -> Array:
	return []


## Stanze arredate di questo piano (AABB in x, z; la quota non conta): l'atmosfera le sporca.
func stanze() -> Array:
	return []


## Falso se le stanze hanno arredi propri: dettagli.gd non ci mette termosifoni, quadri, tende, tappeti.
func dettagli_generici() -> bool:
	return true


## Tratti di facciata già coperti da moduli del kit: l'involucro esterno li salta.
## Chiavi "S3", "N0", "O2", "E4": fronte e indice del tratto da 4 m (da X0 o da Z0).
func facciate_fatte() -> Array:
	return _facciate


func segna_facciata(fronte: String, indice: int) -> void:
	_facciate.append("%s%d" % [fronte, indice])


# --- Coordinate -----------------------------------------------------------------------

func lato(lettera: String) -> int:
	return M.APPARTAMENTI[lettera][1]


func x0(lettera: String) -> float:
	return M.APPARTAMENTI[lettera][0]


## Punto nel mondo di (u, w) nell'appartamento, a quota `h` dal pavimento.
func pt(lettera: String, u: float, w: float, h := 0.0) -> Vector3:
	return Vector3(x0(lettera) + u, y + h, lato(lettera) * (M.CORRIDOIO + w))


## Orientamento nel mondo (gradi) di un oggetto che nell'appartamento guarda verso `a`:
## 0 = verso la facciata (+w), 90 = verso +u, 180 = verso il corridoio.
func yaw(lettera: String, a: float) -> float:
	return 180.0 - a if lato(lettera) == M.SUD else a


# --- Pareti e pavimenti ---------------------------------------------------------------------

## Muro invisibile tra due angoli (u, w, h) dell'appartamento: ferma solo il giocatore e le creature.
func barriera(lettera: String, a: Vector3, b: Vector3) -> void:
	c.barriera(pt(lettera, a.x, a.y, a.z), pt(lettera, b.x, b.y, b.z))


## Scatola tra due angoli (u, w, h) dell'appartamento.
func blocco(lettera: String, a: Vector3, b: Vector3, materiale: Material, solido := true) -> void:
	c.tra(pt(lettera, a.x, a.y, a.z), pt(lettera, b.x, b.y, b.z), materiale, COMUNE, solido)


## Pavimento finito (4 cm, solo visivo: la collisione è del solaio).
func pavimento(lettera: String, u0: float, w0: float, u1: float, w1: float, materiale: Material) -> void:
	blocco(lettera, Vector3(u0, w0, -.02), Vector3(u1, w1, .015), materiale, false)


## Parete parallela al corridoio alla profondità `w`, da u0 a u1. Aperture: [u0, u1, basso, alto].
func parete_u(lettera: String, w: float, u0: float, u1: float, aperture: Array, verso_corridoio: Material,
		verso_facciata: Material, alto := M.LIBERA, spessore := .12) -> void:
	var z := lato(lettera) * (M.CORRIDOIO + w)
	var base := x0(lettera)
	var ap := []
	for a in aperture:
		ap.append([base + a[0], base + a[1], a[2], a[3]])
	# muro_x: il primo materiale guarda +Z. A sud il corridoio sta a +Z, a nord a -Z.
	var m_piu: Material = verso_corridoio if lato(lettera) == M.SUD else verso_facciata
	var m_meno: Material = verso_facciata if lato(lettera) == M.SUD else verso_corridoio
	c.muro_x(z, base + u0, base + u1, y, alto, m_piu, m_meno, COMUNE, ap, spessore)


## Parete perpendicolare al corridoio a `u`, da w0 a w1. Aperture: [w0, w1, basso, alto].
func parete_w(lettera: String, u: float, w0: float, w1: float, aperture: Array, verso_ovest: Material,
		verso_est: Material, alto := M.LIBERA, spessore := .12) -> void:
	var s := lato(lettera)
	var ap := []
	for a in aperture:
		ap.append([s * (M.CORRIDOIO + a[0]), s * (M.CORRIDOIO + a[1]), a[2], a[3]])
	c.muro_z(x0(lettera) + u, s * (M.CORRIDOIO + w0), s * (M.CORRIDOIO + w1), y, alto, verso_est,
			verso_ovest, COMUNE, ap, spessore)


## Battiscopa lungo una parete (solo visivo).
func battiscopa(a: Vector3, b: Vector3) -> void:
	c.tra(a, b + Vector3(0, .09, 0), mat.legno, COMUNE, false)


## Muri del corridoio da X0 a FINE_CORRIDOIO, con le porte degli appartamenti (u della porta dal
## loro spigolo ovest) e il pavimento. `porte_sud`/`porte_nord`: lettera -> u di inizio della porta.
## `aperture_extra_*`: altre aperture in X assolute ([x0, x1, basso, alto]).
func corridoio(porte_sud: Dictionary, porte_nord: Dictionary, aperture_extra_sud := [],
		aperture_extra_nord := [], pavimento_corridoio: Material = null) -> void:
	c.gruppo = "%d_corridoio" % numero
	var sud := aperture_extra_sud.duplicate()
	for l in porte_sud:
		sud.append([x0(l) + porte_sud[l], x0(l) + porte_sud[l] + LARGO_PORTA, 0.0, 2.14])
	var nord := aperture_extra_nord.duplicate()
	for l in porte_nord:
		nord.append([x0(l) + porte_nord[l], x0(l) + porte_nord[l] + LARGO_PORTA, 0.0, 2.14])
	aperture_corridoio = {M.SUD: sud, M.NORD: nord}
	c.muro_x(-M.CORRIDOIO, M.X0, M.FINE_CORRIDOIO, y, M.LIBERA, mat.intonaco_sporco, mat.carta, COMUNE, sud, .16)
	c.muro_x(M.CORRIDOIO, M.X0, M.FINE_CORRIDOIO, y, M.LIBERA, mat.carta, mat.intonaco_sporco, COMUNE, nord, .16)
	var fondo: Material = pavimento_corridoio if pavimento_corridoio else mat.moquette
	c.tra(Vector3(M.X0, y - .02, -M.CORRIDOIO + .08), Vector3(M.FINE_CORRIDOIO, y + .012, M.CORRIDOIO - .08),
			fondo, COMUNE, false)
	# Battiscopa e fascia bassa scura lungo i due muri, interrotti a ogni porta e apertura.
	for lato in [[-M.CORRIDOIO + .085, sud], [M.CORRIDOIO - .085, nord]]:
		var z: float = lato[0]
		var s := signf(z)
		for tratto in _tratti_pieni(M.X0, M.FINE_CORRIDOIO, lato[1]):
			c.tra(Vector3(tratto.x, y, z - s * .012), Vector3(tratto.y, y + .1, z), mat.legno, COMUNE, false)
			c.tra(Vector3(tratto.x, y + .9, z - s * .006), Vector3(tratto.y, y + .94, z), mat.legno, COMUNE, false)


## Tratti di muro tra le aperture ([x0, x1, ...]), con un margine per il telaio.
func _tratti_pieni(da: float, a: float, aperture: Array) -> Array[Vector2]:
	var buchi := aperture.duplicate()
	buchi.sort_custom(func(p, q): return p[0] < q[0])
	var tratti: Array[Vector2] = []
	var cursore := da
	for b in buchi:
		if b[0] - .08 > cursore + .05:
			tratti.append(Vector2(cursore, b[0] - .08))
		cursore = maxf(cursore, b[1] + .08)
	if a > cursore + .05:
		tratti.append(Vector2(cursore, a))
	return tratti


## Porta di un appartamento sul corridoio. `stato`: PORTA.APERTA, CHIUSA, A_CHIAVE, SBARRATA.
## La porta si apre verso l'interno; il telaio è visivo.
func porta_appartamento(lettera: String, u: float, stato: int, opzioni := {}) -> Node3D:
	var s := lato(lettera)
	var z := s * M.CORRIDOIO
	var p: Node3D = PORTA.new()
	p.larghezza = LARGO_PORTA
	p.altezza = 2.12
	p.stato_iniziale = stato
	p.materiale = mat.porta_appartamento
	p.nome_porta = opzioni.get("nome", "door")
	p.chiave = opzioni.get("chiave", "")
	p.attrezzo = opzioni.get("attrezzo", "")
	p.testo_a_chiave = opzioni.get("testo", "Locked.")
	p.si_chiude = opzioni.get("si_chiude", true)
	p.statica = stato == PORTA.A_CHIAVE and opzioni.get("statica", true)
	# Cardine sul lato ovest del vano; l'anta (+X locale) chiude il vano verso est.
	# Una rotazione positiva porta +X verso -Z: a sud l'anta entra nella stanza, a nord serve il segno opposto.
	p.position = Vector3(x0(lettera) + u, y, z)
	p.giro = 100.0 if s == M.SUD else -100.0
	radice.add_child(p)
	p.collega(liv)
	_telaio(Vector3(x0(lettera) + u, y, z), LARGO_PORTA)
	# Numero sull'anta, dal lato del corridoio: si muove con la porta (niente cifre sospese nel vano).
	var targa := Label3D.new()
	targa.text = "%d%s" % [numero, lettera]
	targa.font_size = 64
	targa.pixel_size = .0032
	targa.modulate = Color("#c9b98f")
	targa.outline_size = 0
	targa.shaded = true
	targa.double_sided = false
	targa.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	# Il corridoio sta a +Z locale per le porte a sud, a -Z per quelle a nord.
	var fuori := -s
	targa.position = Vector3(LARGO_PORTA * .5, 1.62, fuori * (p.spessore * .5 + .004))
	targa.rotation.y = 0.0 if fuori > 0 else PI
	p.anta.add_child(targa)
	SCRITTE.dopo(targa, "stampa")
	# Una placca di ottone dietro il numero.
	var placca := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(.3, .13, .006)
	placca.mesh = b
	placca.material_override = c.tinta(Color("#6f5a33"), .35, .8)
	placca.position = Vector3(LARGO_PORTA * .5, 1.62, fuori * (p.spessore * .5 + .001))
	p.anta.add_child(placca)
	porte[lettera] = p
	return p


func _telaio(cardine: Vector3, largo: float, muro := .16) -> void:
	var sp := maxf(.2, muro + .04)
	c.tra(cardine + Vector3(-.06, 0, -sp * .5), cardine + Vector3(0, 2.2, sp * .5), mat.telaio, COMUNE, true)
	c.tra(cardine + Vector3(largo, 0, -sp * .5), cardine + Vector3(largo + .06, 2.2, sp * .5), mat.telaio, COMUNE, true)
	c.tra(cardine + Vector3(-.06, 2.14, -sp * .5), cardine + Vector3(largo + .06, 2.2, sp * .5), mat.telaio, COMUNE, false)
	# Coprifilo sulle due facce del muro: cornice larga 7 cm attorno al vano, con la fascia sopra.
	for lato: float in [-1.0, 1.0]:
		# Appoggiato alla faccia del muro (non sospeso davanti al telaio).
		var z0 := lato * (muro * .5 - .004)
		var z1 := lato * (sp * .5 + .022)
		c.tra(cardine + Vector3(-.14, 0, minf(z0, z1)), cardine + Vector3(-.06, 2.28, maxf(z0, z1)), mat.telaio, COMUNE, false)
		c.tra(cardine + Vector3(largo + .06, 0, minf(z0, z1)), cardine + Vector3(largo + .14, 2.28, maxf(z0, z1)), mat.telaio, COMUNE, false)
		c.tra(cardine + Vector3(-.16, 2.2, minf(z0, z1)), cardine + Vector3(largo + .16, 2.3, maxf(z0, z1) + lato * .006), mat.telaio, COMUNE, false)
		# Battuta: listello sottile dentro il vano, contro cui chiude l'anta.
	c.tra(cardine + Vector3(0, 0, -.012), cardine + Vector3(.015, 2.14, .012), mat.telaio, COMUNE, false)
	c.tra(cardine + Vector3(largo - .015, 0, -.012), cardine + Vector3(largo, 2.14, .012), mat.telaio, COMUNE, false)


## Pareti divisorie tra gli appartamenti (a x = -12, -4, 4, 12 su entrambi i lati) e muri esterni.
func pareti_divisorie(salta := []) -> void:
	c.gruppo = "%d_struttura" % numero
	for x in [-12.0, -4.0, 4.0, 12.0]:
		for s in [M.SUD, M.NORD]:
			if [x, s] in salta:
				continue
			c.muro_z(x, s * M.CORRIDOIO, s * (M.CORRIDOIO + PROFONDO), y, M.LIBERA, mat.carta, mat.carta, COMUNE, [], .2)


# --- Arredi e macerie ---------------------------------------------------------------------

## Arredo del kit Overgrown (cartella Game/Mappa/moduli o sottoinsieme del gioco) con una scatola
## di collisione sulla sua sagoma: niente trimesh, la navigazione dei mostri resta leggera.
## Sopra questi mobili ogni tanto resta una bottiglia (da lanciare: Game/Nucleo/lanciabili.gd).
## Il lavello no: la sua scatola arriva al rubinetto e la bottiglia restava sospesa sul muro (Fabio, 26/11).
const CON_BOTTIGLIA := ["Interior_DiningTable_Damp", "Interior_DeskStraight_Damp", "Interior_DeskCorner_Damp",
		"Interior_CoffeeTable_Damp"]


func arredo(nome: String, p: Vector3, yaw_gradi := 0.0, solido := true, scala := 1.0) -> Node3D:
	if VERI.has(nome):
		var vero := _arredo_vero(nome, p, yaw_gradi, solido, scala)
		_bottiglia_sopra(nome, vero)
		return vero
	var item: Node3D = c.modulo(nome, p, yaw_gradi, COMUNE, Vector3.ONE * scala, false)
	ripulisci(item)
	# Al caricamento si posa sulla superficie sotto (assestamento). `solido` falso = senza collisione.
	liv.assestamento.aggiungi(item, null if solido else true)
	_bottiglia_sopra(nome, item)
	return item


## Su due mobili su tre fra tavoli, scrivanie e lavelli: una bottiglia sul piano, in un punto libero.
func _bottiglia_sopra(nome: String, item: Node3D) -> void:
	if not nome in CON_BOTTIGLIA or item == null or not liv.get("lanciabili"):
		return
	var box := item.global_transform * BASE.aabb_locale(item)
	var c := box.get_center()
	if int(absf(c.x * 23.0 + c.z * 11.0)) % 3 == 0:
		return
	var sopra := box.end.y + .02
	var mezzo := Vector3(box.size.x * .3, 0, box.size.z * .3)
	var riserva: Array = []
	for o in [Vector2(.6, .4), Vector2(-.6, .3), Vector2(.3, -.6), Vector2(-.4, -.5), Vector2(0, .7)]:
		riserva.append(Vector3(c.x + o.x * mezzo.x, sopra, c.z + o.y * mezzo.z))
	liv.lanciabili.metti("bottiglia", Vector3(c.x + mezzo.x * .2, sopra, c.z - mezzo.z * .3), radice, c.x, riserva,
			COMUNE, .25)


## Mobili veri al posto di quelli stilizzati del kit (modelli Poly Haven CC0, consumati e vecchi):
## nome del kit -> [modello, rotazione in gradi rispetto al kit, scala]. Il pezzo nuovo prende il
## posto del vecchio con lo schienale sullo stesso piano (contro lo stesso muro), centrato e a terra.
const VERI := {
	"Interior_BedDouble_Damp": ["vintage_day_bed", 90.0, 1.0],
	"Interior_SofaTwo_Damp": ["sofa_02", 0.0, 1.0],
	"Interior_SofaCorner_Damp": ["sofa_02", 0.0, 1.05],
	"Interior_Armchair_Damp": ["mid_century_lounge_chair", 0.0, .92],
	"Interior_Wardrobe_Damp": ["painted_wooden_cabinet_02", 0.0, .84],
	"Interior_Bookcase_Damp": ["wooden_bookshelf_worn", 0.0, .95],
	"Interior_DiningTable_Damp": ["round_wooden_table_02", 0.0, 1.1],
	# Le sedie di legno dipinte erano bianche e nuove: vernice scurita e sporca (quarto valore: tinta).
	"Interior_DiningChair_Damp": ["painted_wooden_chair_01", 0.0, 1.0, Color(.46, .41, .35)],
	"Interior_SwivelChair_Damp": ["SchoolChair_01", 0.0, 1.0],
	"Interior_StoreCabinet_Damp": ["painted_wooden_cabinet", 0.0, 1.0],
	"Interior_Television_Damp": ["television_02", 0.0, 1.0],
	# Uffici e laboratorio: modelli del Catalogo Sector 7 (s7:), finitura degradata.
	"Interior_FileDrawers_Damp": ["s7:drawing_cabinet", 0.0, 1.0],
	"Interior_LCDMonitor_Damp": ["s7:signal_monitor", 0.0, 1.0],
	"Interior_DeskStraight_Damp": ["metal_office_desk", 0.0, 1.0],
	"Interior_DeskCorner_Damp": ["metal_office_desk", 0.0, 1.05],
	# Cucina: costruita qui (proc:), smalto crema sporco, ante e maniglie, piano di lavoro.
	"Interior_Refrigerator_Damp": ["proc:frigo", 0.0, 1.0],
	"Interior_KitchenSink_Damp": ["proc:lavello", 0.0, 1.0],
	"Interior_KitchenRange_Damp": ["proc:fornello", 0.0, 1.0],
}


func _arredo_vero(nome: String, p: Vector3, yaw_gradi: float, solido: bool, scala: float) -> Node3D:
	var voce: Array = VERI[nome]
	# Il pezzo del kit serve solo a misurare dove stava: impronta, schienale, base.
	var kit: Node3D = c.modulo(nome, p, yaw_gradi, COMUNE, Vector3.ONE * scala, false)
	var perno := Node3D.new()
	radice.add_child(perno)
	perno.global_transform = kit.global_transform
	var kb := _impronta(kit, perno)
	kit.free()
	if nome == "Interior_Television_Damp":
		# Il televisore a tubo sta su un comodino, dove c'era il mobile del televisore.
		var base := _metti_vero(perno, "painted_wooden_nightstand", 0.0, 1.0, kb, solido)
		var sopra := _metti_vero(perno, voce[0], voce[1], voce[2], kb, false)
		sopra.position.y += _impronta(base, perno).end.y - kb.position.y
		_libera(perno, [base, sopra])
		return sopra
	var item := _metti_vero(perno, voce[0], voce[1], float(voce[2]) * scala, kb, solido)
	if voce.size() > 3:
		_tingi(item, voce[3])
	_libera(perno, [item])
	return item


## Modello del Catalogo Sector 7 (finitura degradata) con la base a `p`, girato di `yaw_gradi`.
## Si posa sulla superficie sotto (assestamento); `solido` gli dà una collisione sulla sagoma.
func s7_vero(nome: String, p: Vector3, yaw_gradi := 0.0, solido := false, scala := 1.0) -> Node3D:
	var item: Node3D = liv.materiali_settore7.instantiate(nome, 2)
	radice.add_child(item)
	item.rotation.y = deg_to_rad(yaw_gradi)
	item.scale = Vector3.ONE * scala
	var box := _impronta(item, item)
	item.global_position = p - item.global_basis * Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for m in item.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	liv.assestamento.aggiungi(item, null if solido else true)
	return item


## Scurisce i materiali di un modello (vernice vecchia e sporca).
func _tingi(item: Node3D, tinta: Color) -> void:
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			if m == null:
				continue
			var t := m.duplicate() as BaseMaterial3D
			t.albedo_color = m.albedo_color * tinta
			t.roughness = minf(1.0, m.roughness + .15)
			mi.set_surface_override_material(i, t)


func _metti_vero(perno: Node3D, modello: String, giro: float, scala: float, kb: AABB, solido: bool) -> Node3D:
	var item: Node3D
	if modello.begins_with("s7:"):
		item = liv.materiali_settore7.instantiate(modello.substr(3), 2)
		perno.add_child(item)
	elif modello.begins_with("proc:"):
		item = _cucina(modello.substr(5), kb)
		perno.add_child(item)
		item.set_meta("solido", solido)
		return item
	else:
		item = liv.ph(modello, Vector3.ZERO, 0.0, COMUNE, false, 1.0)
		item.reparent(perno, false)
	item.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(giro)).scaled(Vector3.ONE * scala), Vector3.ZERO)
	var pb := _impronta(item, perno)
	item.position += Vector3(kb.get_center().x - pb.get_center().x, kb.position.y - pb.position.y, kb.position.z - pb.position.z)
	item.set_meta("solido", solido)
	return item


func _libera(perno: Node3D, pezzi: Array) -> void:
	for item: Node3D in pezzi:
		item.reparent(radice)
		liv.assestamento.aggiungi(item, null if item.get_meta("solido", true) else true)
	perno.queue_free()


## Scatola di tutte le mesh di `nodo` nello spazio di `riferimento`.
static func _impronta(nodo: Node3D, riferimento: Node3D) -> AABB:
	var dentro := riferimento.global_transform.affine_inverse()
	var box := AABB()
	var primo := true
	for m in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or "_LOD1" in mi.name or "_LOD2" in mi.name:
			continue
		var b := (dentro * mi.global_transform) * mi.get_aabb()
		box = b if primo else box.merge(b)
		primo = false
	return box


## Pezzi di cucina costruiti sull'impronta del pezzo del kit (`kb`, nello spazio del perno: retro a z
## minima, fronte verso +z): frigorifero smaltato, base con lavello, cucina a gas con forno.
func _cucina(tipo: String, kb: AABB) -> Node3D:
	var radice_pezzo := Node3D.new()
	radice_pezzo.name = "Cucina_" + tipo
	var smalto: Material = c.tinta(Color("#8f897b"), .62, .05)
	var cromo: Material = c.tinta(Color("#9a9ea0"), .3, .85)
	var scuro: Material = c.tinta(Color("#1d1e1f"), .7)
	var piano_lavoro: Material = c.tinta(Color("#7d776b"), .55)
	var legno: Material = c.tinta(Color("#6a5a46"), .75)
	var l := maxf(kb.size.x, .6)
	var p := maxf(kb.size.z, .55)
	var x0 := kb.get_center().x - l * .5
	var z0 := kb.position.z
	var y0 := kb.position.y
	var box := func(a: Vector3, b: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = (b - a).abs()
		mi.mesh = bm
		mi.material_override = m
		mi.position = (a + b) * .5
		radice_pezzo.add_child(mi)
	match tipo:
		"frigo":
			var h := clampf(kb.size.y, 1.55, 1.85)
			box.call(Vector3(x0, y0 + .08, z0), Vector3(x0 + l, y0 + h - .06, z0 + p), smalto)
			box.call(Vector3(x0 + .03, y0 + h - .06, z0 + .03), Vector3(x0 + l - .03, y0 + h, z0 + p - .03), smalto)
			box.call(Vector3(x0 + .04, y0, z0 + .04), Vector3(x0 + l - .04, y0 + .08, z0 + p - .06), scuro)
			# Le due porte: fuga scura tra freezer e frigo, guarnizione, maniglie cromate.
			var fuga := y0 + h * .7
			box.call(Vector3(x0 + .01, fuga - .008, z0 + p - .005), Vector3(x0 + l - .01, fuga + .008, z0 + p + .004), scuro)
			for yy in [[fuga + .08, y0 + h - .14], [fuga - .5, fuga - .08]]:
				box.call(Vector3(x0 + l - .09, yy[0], z0 + p + .01), Vector3(x0 + l - .06, yy[1], z0 + p + .05), cromo)
			box.call(Vector3(x0 + l * .35, y0 + h - .2, z0 + p), Vector3(x0 + l * .65, y0 + h - .16, z0 + p + .006), cromo)
			# Bordi delle porte (guarnizione scura), griglia d'aerazione in basso, colature di ruggine.
			box.call(Vector3(x0, y0 + .1, z0 + p - .004), Vector3(x0 + .012, y0 + h - .07, z0 + p + .003), scuro)
			box.call(Vector3(x0 + l - .012, y0 + .1, z0 + p - .004), Vector3(x0 + l, y0 + h - .07, z0 + p + .003), scuro)
			for k in 6:
				var gy := y0 + .1 + k * .018
				box.call(Vector3(x0 + .08, gy, z0 + p - .003), Vector3(x0 + l - .08, gy + .008, z0 + p + .004), scuro)
			var ruggine: Material = c.tinta(Color("#5a3a22"), .9)
			box.call(Vector3(x0 + .1, y0 + .2, z0 + p - .002), Vector3(x0 + .14, y0 + .55, z0 + p + .003), ruggine)
			box.call(Vector3(x0 + l - .2, fuga - .4, z0 + p - .002), Vector3(x0 + l - .17, fuga - .05, z0 + p + .003), ruggine)
		"lavello", "fornello":
			var h := .88
			if tipo == "lavello":
				box.call(Vector3(x0, y0 + .1, z0), Vector3(x0 + l, y0 + h - .04, z0 + p - .04), legno)
				box.call(Vector3(x0 + .02, y0, z0 + .02), Vector3(x0 + l - .02, y0 + .1, z0 + p - .1), scuro)
				# Ante con le fughe e le maniglie.
				var ante := maxi(1, roundi(l / .45))
				for k in ante:
					var a := x0 + l * k / ante
					var b := x0 + l * (k + 1) / ante
					box.call(Vector3(a + .015, y0 + .13, z0 + p - .04), Vector3(b - .015, y0 + h - .08, z0 + p - .025), legno)
					var mx := (a + .05) if k % 2 == 1 else (b - .07)
					box.call(Vector3(mx, y0 + h - .26, z0 + p - .03), Vector3(mx + .02, y0 + h - .14, z0 + p), cromo)
				box.call(Vector3(x0 - .01, y0 + h - .04, z0), Vector3(x0 + l + .01, y0 + h, z0 + p + .01), piano_lavoro)
				# Vasca d'acciaio incassata e rubinetto.
				var cx := x0 + l * .5
				box.call(Vector3(cx - .25, y0 + h - .005, z0 + .12), Vector3(cx + .25, y0 + h + .004, z0 + p - .1), cromo)
				box.call(Vector3(cx - .21, y0 + h - .002, z0 + .16), Vector3(cx + .21, y0 + h + .006, z0 + p - .14), scuro)
				box.call(Vector3(cx - .015, y0 + h, z0 + .05), Vector3(cx + .015, y0 + h + .3, z0 + .08), cromo)
				box.call(Vector3(cx - .015, y0 + h + .27, z0 + .05), Vector3(cx + .015, y0 + h + .3, z0 + .22), cromo)
			else:
				box.call(Vector3(x0, y0 + .08, z0), Vector3(x0 + l, y0 + h, z0 + p - .02), smalto)
				box.call(Vector3(x0 + .02, y0, z0 + .02), Vector3(x0 + l - .02, y0 + .08, z0 + p - .08), scuro)
				# Forno: sportello con il vetro scuro e la maniglia a barra.
				box.call(Vector3(x0 + .06, y0 + .14, z0 + p - .02), Vector3(x0 + l - .06, y0 + .62, z0 + p - .005), smalto)
				box.call(Vector3(x0 + .12, y0 + .24, z0 + p - .006), Vector3(x0 + l - .12, y0 + .5, z0 + p + .002), scuro)
				box.call(Vector3(x0 + .1, y0 + .56, z0 + p + .01), Vector3(x0 + l - .1, y0 + .58, z0 + p + .04), cromo)
				# Manopole sul frontale e quattro fuochi sul piano.
				for k in 4:
					var kx := x0 + l * (k + 1) / 5.0
					box.call(Vector3(kx - .02, y0 + .7, z0 + p - .02), Vector3(kx + .02, y0 + .74, z0 + p + .02), scuro)
				for f in [Vector2(.3, .3), Vector2(.7, .3), Vector2(.3, .7), Vector2(.7, .7)]:
					var fx: float = x0 + l * f.x
					var fz: float = z0 + p * f.y
					box.call(Vector3(fx - .09, y0 + h, fz - .09), Vector3(fx + .09, y0 + h + .015, fz + .09), scuro)
					box.call(Vector3(fx - .04, y0 + h + .015, fz - .04), Vector3(fx + .04, y0 + h + .025, fz + .04), cromo)
				box.call(Vector3(x0, y0 + h - .01, z0 - .02), Vector3(x0 + l, y0 + h + .12, z0 + .02), smalto)
	return radice_pezzo


## I modelli del kit nascono "Overgrown": edera e foglie su mobili e infissi, muschio nei materiali.
## Dentro un grattacielo stona: foglie nascoste e materiali passati ai set puliti del kit (stessa
## famiglia di texture), così mobili, infissi e pareti sembrano dello stesso mondo.
func ripulisci(item: Node3D, tieni_foglie := false) -> void:
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(i)
			if mat == null:
				mat = mi.mesh.surface_get_material(i)
			if mat == null:
				continue
			if mat.resource_name in PULITI.FOGLIE_MUSCHIO:
				# Sulle facciate rotte l'edera resta: la natura entra da lì (stile della fase).
				if not tieni_foglie:
					mi.set_surface_override_material(i, PULITI.nascosto())
				continue
			# Mobili: materiale fotografico della stessa famiglia delle pareti.
			if String(item.name).contains("Interior"):
				var nuovo: Material = self.mat.per_mobile(mat.resource_name, String(item.name))
				if nuovo:
					mi.set_surface_override_material(i, nuovo)
					continue
			var pulito: Material = PULITI.pulito(mat)
			if pulito:
				mi.set_surface_override_material(i, pulito)


## Nei moduli di facciata crollati l'acciaio dei telai restava appeso al solaio sopra la finestra: una fila
## di pezzi a forma di martello contro il cielo (Fabio, 26/11). Restano i monconi sottili dei montanti.
func _senza_acciaio(modulo: Node3D) -> void:
	for nodo in modulo.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k)
			if m and m.resource_name == "Steel_Overgrown":
				mi.set_surface_override_material(k, PULITI.nascosto())


## Modello Poly Haven, con collisione a scatola se `solido`.
func ph(nome: String, p: Vector3, yaw_gradi := 0.0, solido := false, scala := 1.0, solo: Array = []) -> Node3D:
	var item: Node3D = liv.ph(nome, p, yaw_gradi, COMUNE, false, scala, solo)
	item.reparent(radice)
	liv.assestamento.aggiungi(item, null if solido else true)
	return item


## Arredo rovesciato: ruota di `gradi` attorno all'asse locale (X o Z) e lo appoggia a terra con il
## punto più basso esattamente sul pavimento (niente pezzi sotto il solaio o sospesi).
func ribalta(item: Node3D, asse: Vector3, gradi: float) -> void:
	item.rotate_object_local(asse, deg_to_rad(gradi))
	var box: AABB = BASE.aabb_locale(item)
	var minimo := INF
	for i in 8:
		minimo = minf(minimo, (item.basis * box.get_endpoint(i)).y)
	# Un filo sopra il pavimento: l'assestamento lo posa.
	item.position.y = y - minimo + .03


func _collisione_sagoma(item: Node3D) -> void:
	var box: AABB = BASE.aabb_locale(item)
	if box.size.length() < .05:
		return
	var centro: Vector3 = item.transform * box.get_center()
	var dim := box.size * item.scale
	c.scatola(centro, dim, null, COMUNE, true, item.rotation_degrees.y)


## Armadietto in cui nascondersi (oggetti/armadietto.gd), con l'anta verso `yaw_gradi`.
func armadietto(p: Vector3, yaw_gradi: float) -> Node3D:
	return ARMADIETTO.crea(liv, radice, p, yaw_gradi)


## Mucchio di macerie attorno a `centro` (quota del pavimento in centro.y): un cumulo pieno a cono
## alto `alto`, con lastre e blocchi appoggiati sulla sua superficie (niente pezzi sospesi).
## Con `alto` piccolo è un tappeto di calcinacci sparsi a terra. `solido` lo rende calpestabile.
func macerie(centro: Vector3, raggio: float, quante: int, solido := true, alto := .6) -> void:
	var suolo := y if absf(centro.y - y) < 1.0 else centro.y
	var cumulo := alto > .25
	var seme := int(absf(centro.x * 97.0 + centro.z * 31.0)) + quante
	var cemento: Array = []
	var intonaco: Array = []
	if cumulo:
		# Nucleo: una cupola grumosa che affonda nel pavimento; sopra, se è grande, una lastra spezzata.
		cemento.append([MACERIE.cumulo(raggio * 1.05, alto * .85, seme),
				Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(centro.x, suolo, centro.z))])
		if raggio > .8:
			var giro := rng.randf() * TAU
			var lb := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, rng.randf_range(.25, .5))
			var lp := Vector3(centro.x + cos(giro) * raggio * .3, suolo + alto * .5, centro.z + sin(giro) * raggio * .3)
			cemento.append([MACERIE.lastra(Vector3(raggio * .9, .2, raggio * .8), seme + 3), Transform3D(lb, lp)])
	for i in quante:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * raggio
		var d := Vector3(rng.randf_range(.18, .7), rng.randf_range(.08, .3), rng.randf_range(.16, .6))
		if not cumulo:
			d *= .6
		# Quota della superficie del cumulo a distanza r: il pezzo vi affonda per un terzo.
		var superficie := alto * .85 * maxf(1.0 - pow(r / raggio, 1.6), 0.0) if cumulo else 0.0
		var p := Vector3(centro.x + cos(a) * r, suolo + superficie + d.y * .3, centro.z + sin(a) * r)
		var inclina := atan(alto / raggio) if cumulo else .15
		var base := Basis(Vector3.UP, a + PI) * Basis(Vector3.RIGHT, rng.randf_range(-.2, inclina)) \
				* Basis(Vector3.UP, rng.randf() * TAU)
		(cemento if i % 3 else intonaco).append([MACERIE.blocco(seme + i), Transform3D(base * Basis.from_scale(d), p)])
	_unione(cemento, mat.cemento_rotto)
	_unione(intonaco, mat.intonaco_sporco)
	if cumulo and raggio > .8:
		ferri(Vector3(centro.x, suolo + alto * .55, centro.z), Vector3(rng.randf_range(-1, 1), .7, rng.randf_range(-1, 1)), 3, .55)
	if solido:
		c.scatola(Vector3(centro.x, suolo + alto * .25, centro.z), Vector3(raggio * 1.4, alto * .5, raggio * 1.4), null, COMUNE, true)
	# Un mattone a terra al bordo di due mucchi su tre (non dal rng del piano: il resto non cambia).
	if quante >= 6 and seme % 3 != 0 and liv.get("lanciabili"):
		liv.lanciabili.semina("mattone", Vector3(centro.x, suolo, centro.z), raggio + .35, radice)


## Lastra di solaio spezzata (bordi rotti, non una scatola): stessa trasformazione e misura di c.pezzo.
func lastra_rotta(xf: Transform3D, misura: Vector3, materiale: Material) -> void:
	_unione([[MACERIE.lastra(misura, int(absf(xf.origin.x * 53.0 + xf.origin.z * 19.0))), xf]], materiale)


## Blocco di calcestruzzo frastagliato (al posto di una scatola): trasformazione e misura di c.pezzo.
func blocco_rotto(xf: Transform3D, misura: Vector3, materiale: Material) -> void:
	_unione([[MACERIE.blocco(int(absf(xf.origin.x * 41.0 + xf.origin.z * 7.0))), Transform3D(xf.basis * Basis.from_scale(misura), xf.origin)]], materiale)


## I pezzi [mesh, trasformazione nel mondo] fusi in una sola mesh sotto la radice del piano.
func _unione(pezzi: Array, materiale: Material) -> void:
	if pezzi.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = "Macerie"
	mi.mesh = MACERIE.fondi(pezzi)
	mi.material_override = materiale
	radice.add_child(mi)


## Ferri d'armatura che spuntano da un bordo rotto.
func ferri(da: Vector3, verso: Vector3, quanti: int, lungo := .7) -> void:
	for i in quanti:
		var p := da + verso.normalized().cross(Vector3.UP) * (i - quanti * .5) * .22
		var dir := (verso.normalized() + Vector3(rng.randf_range(-.3, .3), rng.randf_range(-.5, .2), rng.randf_range(-.3, .3))).normalized()
		var xf := Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < .95 else Vector3.FORWARD),
				p + dir * lungo * .5)
		c.pezzo(xf, Vector3(.016, .016, lungo * rng.randf_range(.6, 1.2)), mat.metallo_scuro, COMUNE, false)


## Pannello del controsoffitto caduto: il lato basso tocca il pavimento, l'altro è appoggiato in alto
## (`inclinazione` in gradi; 0 = steso a terra). La quota di `p` viene ignorata.
func pannello_caduto(p: Vector3, giro: float, inclinazione: float) -> void:
	# Un pannello inclinato deve poggiare su qualcosa: al massimo 16°, con un detrito sotto il lato alzato.
	var incl := deg_to_rad(clampf(inclinazione, 0.0, 16.0))
	var suolo := y if absf(p.y - y) < 1.5 else p.y
	var base := Basis(Vector3.UP, deg_to_rad(giro)) * Basis(Vector3.RIGHT, incl)
	var centro := Vector3(p.x, suolo + sin(incl) * .6 + .012, p.z)
	c.pezzo(Transform3D(base, centro), Vector3(.6, .024, 1.2), mat.soffitto, COMUNE, false)
	if incl < deg_to_rad(2.0):
		return
	# Estremità alzata (-Z locale): il detrito la sostiene, alto fin sotto il pannello.
	var alto := centro + base * Vector3(0, -.012, -.5)
	var h := alto.y - suolo
	c.pezzo(Transform3D(Basis(Vector3.UP, deg_to_rad(giro) + .4), Vector3(alto.x, suolo + h * .5, alto.z)),
			Vector3(.28, h, .22), mat.cemento_rotto, COMUNE, false)


## Macchia scura a terra o su un muro (sangue, umido). `lato`: misura del quadrato.
func macchia(p: Vector3, normale: Vector3, lato_m: float, giro := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(lato_m, lato_m * rng.randf_range(.6, 1.0))
	mi.mesh = q
	mi.material_override = mat.sangue
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(mi)
	var n := normale.normalized()
	mi.global_transform = Transform3D(Basis.looking_at(-n, Vector3.FORWARD if absf(n.y) > .9 else Vector3.UP)
			* Basis(Vector3.BACK, deg_to_rad(giro)), p + n * .006)


# --- Luci ---------------------------------------------------------------------------------

## Luce fredda e morbida vicino a una finestra: finge la luce del cielo che rimbalza dentro.
## In più un faretto largo dalla finestra verso l'interno: nella nebbia volumetrica fa il fascio. Deboli:
## fuori c'è la nebbia e il cielo è coperto (prima fasci e macchie di luce erano da giornata di sole).
func luce_finestra(p: Vector3, energia := .55, raggio := 6.5) -> OmniLight3D:
	# Riempimento debole: il rimbalzo vero lo fa la luce globale.
	var l: OmniLight3D = c.luce(p, Color("#a2b0b6"), energia * .55, raggio + 1.0, COMUNE, false)
	l.omni_attenuation = 1.6
	l.light_volumetric_fog_energy = .25
	luci.append(l)
	var dentro := Vector3.ZERO
	if absf(p.z) > 5.0:
		dentro = Vector3(0, 0, -signf(p.z))
	elif p.x < -14.0:
		dentro = Vector3(1, 0, 0)
	if dentro != Vector3.ZERO:
		var fascio: SpotLight3D = c.faretto(p + dentro * -.6 + Vector3(0, .5, 0), dentro + Vector3(0, -.55, 0),
				Color("#afbcc2"), energia * 1.4, raggio + 4.0, 60.0, COMUNE, true)
		# Con le ombre: montanti, infissi e mobili disegnano strisce di luce sul pavimento e nella nebbia.
		fascio.shadow_blur = 2.5
		fascio.shadow_bias = .05
		fascio.distance_fade_shadow = 11.0
		fascio.spot_attenuation = .8
		fascio.light_volumetric_fog_energy = 1.1
		fascio.light_specular = .2
		luci.append(fascio)
	return l


## Lampada da tavolo rimasta accesa (batteria di emergenza): paralume caldo, ombre proprie.
## Una sola fonte calda in una stanza buia: è lei a disegnare le ombre dei mobili sui muri.
func lampada(p: Vector3, energia := 1.6, raggio := 6.0) -> OmniLight3D:
	c.tra(p + Vector3(-.07, 0, -.07), p + Vector3(.07, .03, .07), mat.metallo_scuro, COMUNE, false)
	c.tra(p + Vector3(-.012, .03, -.012), p + Vector3(.012, .34, .012), mat.metallo_scuro, COMUNE, false)
	var paralume := MeshInstance3D.new()
	var cono := CylinderMesh.new()
	cono.top_radius = .09
	cono.bottom_radius = .16
	cono.height = .2
	paralume.mesh = cono
	paralume.material_override = c.luminoso(Color("#ffc98a"), 1.2)
	paralume.position = p + Vector3(0, .42, 0)
	paralume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(paralume)
	var l: OmniLight3D = c.luce(p + Vector3(0, .38, 0), Color("#ffc68a"), energia, raggio, COMUNE, true)
	l.light_size = .12
	l.shadow_blur = 1.2
	l.light_bake_mode = Light3D.BAKE_DISABLED
	luci.append(l)
	return l


## Lampada d'emergenza rossa a parete (scatola luminosa e luce fioca).
## Con le ombre: i muri la fermano, il rosso resta nel corridoio e non entra nelle stanze.
func emergenza(p: Vector3, normale: Vector3, energia := .9) -> OmniLight3D:
	var n := normale.normalized()
	var d := Vector3(.22, .1, .06) if absf(n.z) > .5 else Vector3(.06, .1, .22)
	# Scatola luminosa fuori dalla luce globale: la sua emissione filtrerebbe oltre i muri.
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = d
	box.mesh = bm
	box.material_override = mat.emergenza_rossa
	box.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.position = p + n * .03
	radice.add_child(box)
	var l: OmniLight3D = c.luce(p + n * .25, Color("#ff3b24"), energia * 2.4, 6.5, COMUNE, true)
	l.shadow_blur = 1.6
	l.shadow_bias = .06
	# Ombre solo da vicino (costano): da lontano il rosso oltre il muro non si nota.
	l.distance_fade_shadow = 9.0
	# Due emisferi invece del cubo: un terzo delle passate d'ombra, basta per una luce a parete.
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	# Solo luce diretta: nella luce globale filtrerebbe oltre i muri sottili e tingerebbe le stanze.
	l.light_bake_mode = Light3D.BAKE_DISABLED
	l.omni_attenuation = 1.4
	l.light_volumetric_fog_energy = 1.6
	l.set_meta("tipo", "emergenza")
	luci.append(l)
	return l


## Cartello EXIT verde luminoso.
func uscita(p: Vector3, yaw_gradi: float) -> void:
	var dir := Vector3(sin(deg_to_rad(yaw_gradi)), 0, cos(deg_to_rad(yaw_gradi)))
	var d := Vector3(.36, .16, .05) if absf(dir.z) > .5 else Vector3(.05, .16, .36)
	c.scatola(p, d, mat.uscita_verde, COMUNE, false)
	var l: Label3D = c.scritta("EXIT", p + dir * .03, yaw_gradi, COMUNE, 48, Color("#06240f"), .0022, false)
	l.no_depth_test = false
	var luce: OmniLight3D = c.luce(p + dir * .3, Color("#3dff86"), .35, 3.0, COMUNE, false)
	luci.append(luce)


## Plafoniera al neon del corridoio, spenta o accesa.
func neon(p: Vector3, acceso := false, lungo_x := true, vivo := true) -> OmniLight3D:
	# Plafoniera vera (Poly Haven) al soffitto; spenta, senza la luce propria del diffusore.
	var plafoniera: Node3D = c.ph("mounted_fluorescent_lights", p + Vector3(0, .028, 0), 0.0 if lungo_x else 90.0, COMUNE, false)
	for nodo in plafoniera.find_children("*", "GeometryInstance3D", true, false):
		(nodo as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not acceso:
		_spegni_emissione(plafoniera)
	if not acceso:
		return null
	# Neon acceso: luce con ombre morbide (gli oggetti del corridoio proiettano ombre sui muri).
	var l: OmniLight3D = c.luce(p - Vector3(0, .3, 0), Color("#d7e4ff"), 2.2, 8.0, COMUNE, true)
	l.shadow_blur = 2.0
	# Due emisferi (sopra e sotto il soffitto) invece del cubo: 2 passate d'ombra invece di 6.
	# Il taglio tra i due cade all'altezza della plafoniera, dove non c'è nulla da ombreggiare.
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.rotation_degrees.x = 90.0
	l.light_bake_mode = Light3D.BAKE_DISABLED
	l.light_volumetric_fog_energy = 1.2
	if vivo:
		l.set_meta("tipo", "neon")
	luci.append(l)
	return l


func _spegni_emissione(item: Node3D) -> void:
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as StandardMaterial3D
			if m and m.emission_enabled:
				var spento := m.duplicate() as StandardMaterial3D
				spento.emission_enabled = false
				spento.albedo_color = spento.albedo_color.darkened(.35)
				mi.set_surface_override_material(i, spento)


## Porta dell'ascensore forzata e vano buio dietro (non ci si può cadere).
func ascensore() -> void:
	c.gruppo = "%d_ascensore" % numero
	var y0 := y
	for lato_anta in [-1.0, 1.0]:
		var centro := Vector3(12.8 + lato_anta * .52, y0 + 1.07, M.CORRIDOIO + .03)
		c.scatola(centro, Vector3(.5, 2.12, .04), mat.metallo, COMUNE, true)
	c.tra(Vector3(12.2, y0 - 1.5, M.CORRIDOIO + .1), Vector3(15.4, y0 + M.LIBERA, M.CORRIDOIO + .12), null, COMUNE, true)
	c.tra(Vector3(12.0, y0 - 3.0, 4.2), Vector3(15.5, y0 + M.LIBERA, 4.4), mat.nero, COMUNE, false)
	c.tra(Vector3(12.0, y0 - 3.0, M.CORRIDOIO + .1), Vector3(12.2, y0 + M.LIBERA, 4.4), mat.nero, COMUNE, false)
	c.tra(Vector3(15.3, y0 - 3.0, M.CORRIDOIO + .1), Vector3(15.5, y0 + M.LIBERA, 4.4), mat.nero, COMUNE, false)
	# Cavi spezzati che pendono nel vuoto (solo al 31: sotto il 30 il vano è quello della cabina).
	for i in (3 if numero == 31 else 0):
		c.pezzo(Transform3D(Basis(), Vector3(13.2 + i * .45, y0 + .2, 2.8 + i * .3)), Vector3(.02, 6.0, .02),
				mat.metallo_scuro, COMUNE, false)
	punti["ascensore_%d" % numero] = Vector3(12.8, y0 + 1.3, M.CORRIDOIO)


# --- Facciate ---------------------------------------------------------------------------

## Due moduli di facciata del kit (4 m l'uno) sul fronte esterno dell'appartamento.
## Nomi: "Tower_GlassMid4m_Damaged", "Tower_ConcreteDeepWindow4m_Collapsed", ... ("" = vuoto).
func facciata(lettera: String, moduli: Array) -> void:
	var s := lato(lettera)
	var primo := int((x0(lettera) - M.X0) / 4.0)
	# A nord i moduli partono dallo spigolo est: il primo copre il tratto più a est.
	var da := Vector2(x0(lettera), M.Z0) if s == M.SUD else Vector2(x0(lettera) + M.LARGO_APPARTAMENTO, M.Z1)
	var dir := Vector2(1, 0) if s == M.SUD else Vector2(-1, 0)
	var yaw_modulo := rad_to_deg(atan2(-dir.y, dir.x))
	for i in moduli.size():
		if moduli[i] == "":
			continue
		segna_facciata("S" if s == M.SUD else "N", primo + (i if s == M.SUD else 1 - i))
		var o := da + dir * 4.0 * i
		var modulo: Node3D = c.modulo(moduli[i], Vector3(o.x, y, o.y), yaw_modulo, COMUNE)
		ripulisci(modulo, moduli[i].contains("Damaged") or moduli[i].contains("Collapsed"))
		if moduli[i].contains("Collapsed"):
			_senza_acciaio(modulo)
