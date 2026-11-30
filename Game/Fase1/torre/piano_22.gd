extends "res://Game/Fase1/torre/piano.gd"
## Piano 22: S-Corp, Applied Temporal Research. Il luogo finale della Fase 1.
## Ci si arriva con l'ascensore di servizio, piantato sotto il piano: si esce dalla botola e si
## forzano le porte di piano (torre/ascensore.gd, sequenze/discesa.gd).
##   Corridoio   bianco clinico, fascia blu S-Corp, insegne; la vetrata del laboratorio a sud.
##   22D         accoglienza: bancone, sala d'attesa, il memo del lockdown, munizioni e kit.
##   22B+C       laboratorio di contenimento: vasche rotte, banconi, lettino. Dietro la vetrata
##               una creatura cammina avanti e indietro; quando si passa davanti alla porta la sfonda.
##   22F         sala del personale: armadietti, il biglietto della ricercatrice, munizioni.
##   22G         uffici: la lavagna con la data del test Pendulum (il codice del caveau). Una creatura dorme.
##   22H         sala server: armadi con i LED, luce fredda, un kit medico.
##   22A         caveau del laboratorio A-07, porta blindata a tastierino. Dentro le shard nella teca e
##               il nido vuoto della creatura che lo sorvegliava.
##   22E         murato: S-Corp ci ha chiuso i soggetti falliti. Il muro sul corridoio regge.
## Nella fuga finale (sequenze/evasione.gd) esplodono la vetrata del laboratorio (`vetrata`) e il pannello
## del controsoffitto (`buco_soffitto`); la griglia nel pavimento del corridoio (`grata`) si apre col piede di
## porco e ci si cala nel cunicolo del 21 (piano_21.gd), subito sotto il solaio.

const LED := preload("res://Game/Fase1/effetti/led_server.gdshader")
## Codice del caveau: la data del test Pendulum (mese, giorno), scritta sulla lavagna degli uffici.
const CODICE := "0317"
## Vetrata del laboratorio sul corridoio (x) e quota del davanzale/architrave.
const VETRATA := Vector2(-11.6, -8.2)
const VETRATA_Y := Vector2(.95, 2.1)
## Vano della porta blindata del caveau (x).
const CAVEAU := Vector2(-16.25, -14.75)
## Vano murato del 22E nel muro nord del corridoio (x), di fronte al caveau.
const MURO_22E := Vector2(-17.3, -15.7)
## Griglia del condotto nel pavimento del corridoio e pannello mancante del controsoffitto (x, z).
const GRATA := Rect2(Vector2(1.55, -.45), Vector2(.9, .9))
const BUCO_SOFFITTO := Rect2(Vector2(-2.6, -.55), Vector2(1.2, 1.1))

var parete: Material
var pannelli: Material
var pav_lab: Material
var pav_tecnico: Material
var blu: Material
var bianco: Material
var vetro: Material
var acciaio: Material
var schermo: Material


func costruisci() -> void:
	_materiali()
	_corridoio()
	pareti_divisorie([[-4.0, M.SUD]])
	_involucro_interno()
	_murato()
	_caveau()
	_laboratorio()
	_accoglienza()
	_personale()
	_uffici()
	_server()
	_dettagli_corridoio()


## Le stanze del laboratorio hanno i loro arredi: niente termosifoni, quadri e tappeti di casa.
func dettagli_generici() -> bool:
	return false


func stanze() -> Array:
	return [AABB(Vector3(-12, 0, M.Z0), Vector3(16, 0, 8.8)), AABB(Vector3(-4, 0, M.CORRIDOIO), Vector3(8, 0, 8.8))]


func fori_pavimento() -> Array:
	return [Rect2(Vector2(12.1, 1.28), Vector2(3.4, 3.1)), GRATA]


func fori_soffitto() -> Array:
	return [Rect2(Vector2(12.1, 1.28), Vector2(3.4, 3.1)), BUCO_SOFFITTO]


func _materiali() -> void:
	parete = mat._pbr(c, "plastered_wall_04", Color("#c4c4bd"), 2.2)
	pannelli = mat._pbr(c, "peeling_painted_wall", Color("#b3b8b4"), 1.8)
	pav_lab = mat._pbr(c, "old_linoleum_flooring_01", Color("#98a09c"), 1.8)
	pav_tecnico = mat._pbr(c, "worn_concrete_floor", Color("#8a8882"), 2.0)
	blu = c.tinta(Color("#24546a"), .55)
	bianco = c.tinta(Color("#d3d5cf"), .45)
	var v := StandardMaterial3D.new()
	v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	v.albedo_color = Color(.62, .82, .8, .16)
	v.roughness = .05
	v.metallic_specular = 1.0
	v.rim_enabled = true
	v.rim = .25
	vetro = v
	acciaio = mat.metallo
	schermo = c.luminoso(Color("#3fb6c9"), .55)


# --- Corridoio ----------------------------------------------------------------------------------

func _corridoio() -> void:
	c.gruppo = "22_corridoio"
	var sud := [[CAVEAU.x, CAVEAU.y, 0.0, 2.32], [VETRATA.x, VETRATA.y, VETRATA_Y.x, VETRATA_Y.y], [5.0, 7.6, 0.0, 2.3],
			[x0("C") + .6, x0("C") + .6 + LARGO_PORTA, 0.0, 2.14]]
	var nord := [[MURO_22E.x, MURO_22E.y, 0.0, 2.3],
			[x0("F") + .6, x0("F") + .6 + LARGO_PORTA, 0.0, 2.14], [x0("G") + .6, x0("G") + .6 + LARGO_PORTA, 0.0, 2.14],
			[x0("H") + 2.0, x0("H") + 2.0 + LARGO_PORTA, 0.0, 2.14], [12.25, 13.35, 0.0, 2.14]]
	aperture_corridoio = {M.SUD: sud, M.NORD: nord}
	c.muro_x(-M.CORRIDOIO, M.X0, M.FINE_CORRIDOIO, y, M.LIBERA, parete, pannelli, COMUNE, sud, .16)
	c.muro_x(M.CORRIDOIO, M.X0, M.FINE_CORRIDOIO, y, M.LIBERA, pannelli, parete, COMUNE, nord, .16)
	c.muro_z(M.FINE_CORRIDOIO, -M.CORRIDOIO, M.CORRIDOIO, y, M.LIBERA, parete, parete, COMUNE, [], .2)
	c.muro_z(M.X0 + .1, -M.CORRIDOIO, M.CORRIDOIO, y, M.LIBERA, parete, parete, COMUNE, [], .2)
	# Linoleum del corridoio, interrotto dalla griglia del condotto.
	var g0 := GRATA.position
	var g1 := GRATA.end
	c.tra(Vector3(M.X0, y - .02, -M.CORRIDOIO + .08), Vector3(g0.x, y + .012, M.CORRIDOIO - .08), pav_lab, COMUNE, false)
	c.tra(Vector3(g1.x, y - .02, -M.CORRIDOIO + .08), Vector3(M.FINE_CORRIDOIO, y + .012, M.CORRIDOIO - .08), pav_lab, COMUNE, false)
	c.tra(Vector3(g0.x, y - .02, -M.CORRIDOIO + .08), Vector3(g1.x, y + .012, g0.y), pav_lab, COMUNE, false)
	c.tra(Vector3(g0.x, y - .02, g1.y), Vector3(g1.x, y + .012, M.CORRIDOIO - .08), pav_lab, COMUNE, false)
	_grata()
	_buco_soffitto()
	# Zoccolo scuro e fascia blu S-Corp all'altezza delle mani, interrotti da porte e vetrata.
	for lato_muro in [[-M.CORRIDOIO + .085, sud], [M.CORRIDOIO - .085, nord]]:
		var z: float = lato_muro[0]
		var s := signf(z)
		for tratto in _tratti_pieni(M.X0, M.FINE_CORRIDOIO, lato_muro[1]):
			c.tra(Vector3(tratto.x, y, z - s * .012), Vector3(tratto.y, y + .12, z), mat.metallo_scuro, COMUNE, false)
			c.tra(Vector3(tratto.x, y + 1.0, z - s * .008), Vector3(tratto.y, y + 1.12, z), blu, COMUNE, false)
	# La vetrata: lastra con collisione (la creatura dietro non vede attraverso), telaio e davanzale.
	_vetrata()
	c.tra(Vector3(VETRATA.x - .05, y + VETRATA_Y.x - .06, -M.CORRIDOIO - .1), Vector3(VETRATA.y + .05, y + VETRATA_Y.x, -M.CORRIDOIO + .1),
			acciaio, COMUNE, false)
	for xm in [VETRATA.x, (VETRATA.x + VETRATA.y) * .5, VETRATA.y]:
		c.tra(Vector3(xm - .03, y + VETRATA_Y.x, -M.CORRIDOIO - .05), Vector3(xm + .03, y + VETRATA_Y.y, -M.CORRIDOIO + .05),
				acciaio, COMUNE, false)
	# Porte del corridoio (metallo verniciato, come in un laboratorio).
	_porta_lab("C", .6, PORTA.CHIUSA, "lab door")
	_porta_lab("F", .6, PORTA.CHIUSA, "door")
	_porta_lab("G", .6, PORTA.CHIUSA, "door")
	_porta_lab("H", 2.0, PORTA.CHIUSA, "server room door")
	# Arrivo dell'ascensore: il numero del piano e l'insegna sul muro di fondo.
	var piano: Label3D = c.scritta("22", Vector3(13.95, y + 2.45, M.CORRIDOIO - .02), 180.0, COMUNE, 180, Color("#9ba7aa"), .004, true)
	piano.outline_size = 0
	var marchio: Label3D = c.scritta("S-CORP", Vector3(M.FINE_CORRIDOIO - .11, y + 1.9, 0), -90.0, COMUNE, 210, Color("#2f6f8a"), .0045, true)
	marchio.outline_size = 0
	var sotto: Label3D = c.scritta("APPLIED TEMPORAL RESEARCH  ·  LEVEL 22", Vector3(M.FINE_CORRIDOIO - .11, y + 1.5, 0), -90.0,
			COMUNE, 52, Color("#8a9599"), .0035, true)
	sotto.outline_size = 0
	for insegna in [["<<  LAB A-07  /  CONTAINMENT", Vector3(2.0, y + 2.25, M.CORRIDOIO - .02), 180.0],
			["RECEPTION  >>", Vector3(-1.0, y + 2.25, -M.CORRIDOIO + .02), 0.0],
			["A-07  ·  AUTHORISED STAFF ONLY", Vector3((CAVEAU.x + CAVEAU.y) * .5, y + 2.55, -M.CORRIDOIO + .02), 0.0]]:
		var l: Label3D = c.scritta(insegna[0], insegna[1], insegna[2], COMUNE, 44, Color("#c7d0d2"), .0035, true)
		l.outline_size = 0
	_porta_caveau()
	punti["arrivo_22"] = Vector3(12.8, y, -.2)
	punti["ascensore_22"] = Vector3(12.8, y + 1.3, M.CORRIDOIO)


## Porta di metallo bianco con la targhetta del locale.
func _porta_lab(lettera: String, u: float, stato: int, nome: String) -> Node3D:
	var s := lato(lettera)
	var p: Node3D = PORTA.new()
	p.larghezza = LARGO_PORTA
	p.altezza = 2.12
	p.stato_iniziale = stato
	p.materiale = bianco
	p.nome_porta = nome
	p.giro = 100.0 if s == M.SUD else -100.0
	p.position = Vector3(x0(lettera) + u, y, s * M.CORRIDOIO)
	radice.add_child(p)
	p.collega(liv)
	_telaio(p.position, LARGO_PORTA)
	var targa: Label3D = c.scritta("22" + lettera, Vector3(x0(lettera) + u + LARGO_PORTA + .25, y + 1.65, s * (M.CORRIDOIO - .09)),
			0.0 if s == M.SUD else 180.0, COMUNE, 48, Color("#2f6f8a"), .0035, true)
	targa.outline_size = 0
	porte[lettera] = p
	return p


## Porta blindata del caveau: lastra d'acciaio che scorre dentro il muro verso est, tastierino accanto.
func _porta_caveau() -> void:
	var lastra := StaticBody3D.new()
	lastra.name = "PortaCaveau"
	# Scorre nel muro: niente infestazione appoggiata (Game/Nucleo/infezione/infezione.gd).
	lastra.set_meta("mobile", true)
	lastra.collision_layer = 1
	var largo := CAVEAU.y - CAVEAU.x + .04
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(largo, 2.32, .12)
	mi.mesh = b
	mi.material_override = acciaio
	mi.position = Vector3(0, 1.16, 0)
	lastra.add_child(mi)
	var forma := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = b.size
	forma.shape = bs
	forma.position = mi.position
	lastra.add_child(forma)
	# Strisce di pericolo e la sigla.
	for i in 6:
		var striscia := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(.12, .5, .005)
		striscia.mesh = bm
		striscia.material_override = c.tinta(Color("#c9a227") if i % 2 == 0 else Color("#151515"), .6)
		striscia.position = Vector3(-largo * .5 + .2 + i * .22, .4, .062)
		striscia.rotation.z = deg_to_rad(35)
		lastra.add_child(striscia)
	var sigla := Label3D.new()
	sigla.text = "A-07"
	sigla.font_size = 120
	sigla.pixel_size = .004
	sigla.modulate = Color("#c9cfd1")
	sigla.outline_size = 0
	sigla.shaded = true
	sigla.position = Vector3(0, 1.6, .065)
	lastra.add_child(sigla)
	SCRITTE.dopo(sigla, "stencil")
	radice.add_child(lastra)
	lastra.global_position = Vector3((CAVEAU.x + CAVEAU.y) * .5, y, -M.CORRIDOIO)
	punti["porta_caveau"] = lastra
	punti["caveau_aperto_x"] = CAVEAU.y + largo * .5 + .02
	# Tastierino sul muro accanto: placca, tasti, schermino (rosso: chiuso).
	var tp := Vector3(CAVEAU.y + .45, y + 1.35, -M.CORRIDOIO + .09)
	c.tra(tp + Vector3(-.09, -.13, -.012), tp + Vector3(.09, .13, .012), mat.metallo_scuro, COMUNE, false)
	for r in 4:
		for k in 3:
			c.tra(tp + Vector3(-.06 + k * .045, -.1 + r * .045, .012), tp + Vector3(-.03 + k * .045, -.075 + r * .045, .02),
					acciaio, COMUNE, false)
	var display := MeshInstance3D.new()
	var bd := BoxMesh.new()
	bd.size = Vector3(.14, .04, .01)
	display.mesh = bd
	var md := StandardMaterial3D.new()
	md.emission_enabled = true
	md.albedo_color = Color("#300805")
	md.emission = Color("#ff2a14")
	md.emission_energy_multiplier = 2.0
	display.material_override = md
	radice.add_child(display)
	display.global_position = tp + Vector3(0, .1, .016)
	punti["tastierino"] = tp
	punti["schermo_tastierino"] = display


# --- Muri esterni -------------------------------------------------------------------------------

## Il piano non ha facciate del kit: l'involucro esterno fa da vetrata, qui ci sono solo i limiti.
func _involucro_interno() -> void:
	c.gruppo = "22_struttura"
	c.tra(Vector3(M.X0, y, M.Z0), Vector3(M.X1, y + M.LIBERA, M.Z0 + .14), null, COMUNE, true)
	c.tra(Vector3(M.X0, y, M.Z1 - .14), Vector3(M.X1, y + M.LIBERA, M.Z1), null, COMUNE, true)
	c.tra(Vector3(M.X0, y, M.Z0), Vector3(M.X0 + .14, y + M.LIBERA, M.Z1), null, COMUNE, true)
	# Il 22E non ha porta (murato); a est oltre il 12 non c'è nulla di visitabile: bastano i divisori.


# --- 22A: caveau del laboratorio A-07 ----------------------------------------------------------

func _caveau() -> void:
	c.gruppo = "22A"
	var l := "A"
	pavimento(l, 0, 0, 8, PROFONDO, pav_tecnico)
	var centro := pt(l, 4.0, 4.8)
	punti["teca"] = centro
	var acciaio_lucido: Material = c.tinta(Color("#7d8388"), .32, .85)
	var acciaio_scuro: Material = c.tinta(Color("#2b2f32"), .45, .75)
	var giallo: Material = c.tinta(Color("#c9a227"), .6)
	var nero: Material = c.tinta(Color("#151515"), .7)
	var ciano: Material = c.luminoso(Color("#6fe8ff"), 1.4)
	var spento: Material = c.tinta(Color("#20262a"), .3, .4)
	# Pedana del Pendulum: disco scuro, disco d'acciaio e l'anello giallo e nero di sicurezza a terra.
	_disco(centro + Vector3(0, .025, 0), 2.35, .05, acciaio_scuro, 48)
	_disco(centro + Vector3(0, .055, 0), 1.5, .03, acciaio_lucido, 40)
	for i in 32:
		var a := TAU * i / 32.0
		var p := centro + Vector3(cos(a) * 2.6, .008, sin(a) * 2.6)
		c.pezzo(Transform3D(Basis(Vector3.UP, -a), p), Vector3(.12, .012, .46), giallo if i % 2 == 0 else nero, COMUNE, false)
	# Il giroscopio: tre anelli sottili d'acciaio, fermi a metà giro, con la striscia luminosa dentro.
	for i in 3:
		var r := .95 + i * .175
		var giro: Vector3 = [Vector3(PI * .5, 0, 0), Vector3(PI * .5, 0, deg_to_rad(38)), Vector3(deg_to_rad(62), deg_to_rad(48), 0)][i]
		for parte in [[r, .038, acciaio_lucido], [r - .03, .011, ciano]]:
			var anello := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = parte[0] - parte[1]
			t.outer_radius = parte[0] + parte[1]
			t.rings = 64
			t.ring_segments = 10
			anello.mesh = t
			anello.material_override = parte[2]
			radice.add_child(anello)
			anello.global_position = centro + Vector3(0, 1.5, 0)
			anello.rotation = giro
	# Due bracci che reggono l'anello esterno sui perni, con il motore alla base.
	for s in [-1.0, 1.0]:
		var b := centro + Vector3(s * 1.4, 0, 0)
		c.tra(b + Vector3(-.28, 0, -.28), b + Vector3(.28, .34, .28), acciaio_scuro, COMUNE, true)
		c.tra(b + Vector3(-.07, .34, -.07), b + Vector3(.07, 1.5, .07), acciaio_lucido, COMUNE, true)
		c.tra(b + Vector3(-.1 - s * .04, 1.4, -.1), b + Vector3(.1 - s * .04, 1.6, .1), acciaio_scuro, COMUNE, false)
		c.tra(b + Vector3(-.3, .36, -.3), b + Vector3(.3, .38, .3), giallo, COMUNE, false)
	# Sopra la teca: l'alloggiamento dove sale la campana, con una corona di luci (quasi tutte morte).
	_disco(centro + Vector3(0, M.LIBERA - .2, 0), .5, .4, acciaio_scuro, 32)
	_disco(centro + Vector3(0, M.LIBERA - .41, 0), .36, .02, ciano, 32)
	for i in 10:
		var a := TAU * i / 10.0
		var p := centro + Vector3(cos(a) * 2.1, M.LIBERA - .04, sin(a) * 2.1)
		c.pezzo(Transform3D(Basis(Vector3.UP, -a), p), Vector3(.5, .05, .16), c.luminoso(Color("#dff6ff"), 1.0) if i in [2, 7] else spento, COMUNE, false)
	# Canaline dei cavi dalla pedana alla consolle (est) e all'armadio (ovest), con i cavi che escono.
	_canalina(centro + Vector3(2.45, 0, -.3), pt(l, 7.0, 4.5), giallo, nero)
	_canalina(centro + Vector3(-2.45, 0, .4), pt(l, 1.05, 5.2), giallo, nero)
	# Consolle di comando contro il muro est: banco, piano inclinato, tre monitor, tastiere, armadio LED.
	var banco_a := pt(l, 7.1, 2.4)
	var banco_b := pt(l, 7.85, 6.4, .76)
	c.tra(Vector3(banco_a.x, banco_a.y, banco_b.z), Vector3(banco_b.x, banco_b.y, banco_a.z), acciaio_scuro, COMUNE, true)
	var piano_banco := (Vector3(banco_a.x, banco_b.y, banco_a.z) + Vector3(banco_b.x, banco_b.y, banco_b.z)) * .5
	c.pezzo(Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-10)), piano_banco + Vector3(-.05, .05, 0)),
			Vector3(.95, .05, absf(banco_b.z - banco_a.z) + .1), acciaio_lucido, COMUNE, false)
	for k in 3:
		var p := pt(l, 7.55, 3.0 + k * 1.4, .82)
		arredo("Interior_LCDMonitor_Damp", p, yaw(l, -90), false)
		c.tra(p + Vector3(-.42, -.03, -.25), p + Vector3(-.3, -.01, .25), nero, COMUNE, false)
	var sedia := arredo("Interior_SwivelChair_Damp", pt(l, 6.2, 4.6), yaw(l, 120), false)
	ribalta(sedia, Vector3.FORWARD, 80)
	var led := ShaderMaterial.new()
	led.shader = LED
	var armadio := pt(l, 7.4, 7.0)
	c.tra(armadio + Vector3(-.45, 0, -.35), armadio + Vector3(.45, 2.1, .35), acciaio_scuro, COMUNE, true)
	c.tra(armadio + Vector3(-.47, .15, -.3), armadio + Vector3(-.45, 2.0, .3), led, COMUNE, false)
	# Il grande schermo sopra la consolle, spento e incrinato, e la scritta del progetto.
	c.tra(pt(l, 7.84, 2.6, 1.45), pt(l, 7.88, 6.2, 2.75), nero, COMUNE, false)
	c.scritta("PENDULUM  ·  E-07 CALIBRATION", pt(l, 7.83, 4.4, 2.9), yaw(l, -90), COMUNE, 46, Color("#9fb6c0"))
	# Cartelli S-Corp sul muro del corridoio, dentro, ai lati della porta.
	var dentro_porta := yaw(l, 0)
	c.scritta("A-07", pt(l, 1.9, .12, 2.35), dentro_porta, COMUNE, 220, Color("#c9a227"), .005).set_meta("stile_scritta", "stencil")
	c.cartello("TEMPORAL CONTAINMENT\nAUTHORIZED PERSONNEL ONLY", pt(l, 1.9, .12, 1.55), dentro_porta, COMUNE, 1.0, .34,
			Color("#c9a227"), Color("#151515"), 26)
	c.cartello("DO NOT ENTER THE RING\nWHILE THE PENDULUM IS ACTIVE", pt(l, 6.4, .12, 1.55), dentro_porta, COMUNE, 1.0, .34,
			Color("#e9e4d6"), Color("#8a1a12"), 26)
	# Rivestimento da laboratorio: fascia blu S-Corp e giunti dei pannelli sul muro est e su quello del corridoio.
	c.tra(pt(l, 7.86, .1, .98), pt(l, 7.89, 8.75, 1.1), blu, COMUNE, false)
	for k in 7:
		c.tra(pt(l, 7.87, .6 + k * 1.2, 0), pt(l, 7.89, .62 + k * 1.2, M.LIBERA), nero, COMUNE, false)
	for u in [.6, 1.8, 3.0, 6.6, 7.8]:
		c.tra(pt(l, u, .09, 0), pt(l, u + .02, .11, M.LIBERA), nero, COMUNE, false)
	# Ingresso: la cassetta degli attrezzi della manutenzione, le munizioni della sicurezza.
	ph("metal_tool_chest", pt(l, .6, 2.6), yaw(l, 90), true)
	ph("retro_multimeter", pt(l, 7.4, 2.7, .84), yaw(l, -90))
	punti["munizioni_caveau"] = pt(l, 1.1, 1.6)
	# Dopo: il nido del guardiano nell'angolo sud-est, sangue e calcinacci, un pannello caduto.
	punti["guardiano"] = pt(l, 6.2, 7.6)
	punti["dentro_caveau"] = pt(l, 1.4, 1.0)
	macerie(pt(l, 6.8, 7.6), .9, 7, false, .25)
	pannello_caduto(pt(l, 1.6, 7.2), 30.0, 22.0)
	for i in 9:
		macchia(pt(l, rng.randf_range(1.0, 7.0), rng.randf_range(1.0, 8.0), .014), Vector3.UP, rng.randf_range(.3, .9), rng.randf() * 180)
	macchia(pt(l, 6.4, 7.8, .016), Vector3.UP, 1.4, 40)
	# Luci: il freddo del giroscopio, un pannello del soffitto che sfarfalla, l'allarme rosso.
	var giroscopio: OmniLight3D = c.luce(centro + Vector3(0, 1.4, 0), Color("#6fd8ff"), .9, 6.0, COMUNE, false)
	giroscopio.light_bake_mode = Light3D.BAKE_DISABLED
	luci.append(giroscopio)
	c.tra(pt(l, 1.4, 6.4, M.LIBERA - .03), pt(l, 2.6, 7.0, M.LIBERA - .01), c.luminoso(Color("#e6efff"), .8), COMUNE, false)
	var pannello: OmniLight3D = c.luce(pt(l, 2.0, 6.7, M.LIBERA - .4), Color("#dbe6ff"), 1.0, 6.5, COMUNE, true)
	pannello.set_meta("tipo", "neon")
	luci.append(pannello)
	emergenza(pt(l, 7.9, 7.5, 2.3), Vector3(-1, 0, 0), .6)


## Disco orizzontale (cilindro basso) centrato in `p`.
func _disco(p: Vector3, r: float, alto: float, materiale: Material, lati := 32) -> void:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = r
	cil.bottom_radius = r
	cil.height = alto
	cil.radial_segments = lati
	mi.mesh = cil
	mi.material_override = materiale
	radice.add_child(mi)
	mi.global_position = p


## Canalina passacavi a terra da `a` a `b`: bassa, gialla con i bordi neri, e i cavi che ne escono.
func _canalina(a: Vector3, b: Vector3, giallo: Material, nero: Material) -> void:
	var d := b - a
	d.y = 0.0
	var base := Basis.looking_at(d.normalized(), Vector3.UP)
	var mezzo := (a + b) * .5
	c.pezzo(Transform3D(base, mezzo + Vector3(0, .025, 0)), Vector3(.34, .05, d.length()), nero, COMUNE, false)
	c.pezzo(Transform3D(base, mezzo + Vector3(0, .052, 0)), Vector3(.2, .01, d.length()), giallo, COMUNE, false)
	for k in 3:
		var fine := b + base.x * (k - 1) * .07
		c.pezzo(Transform3D(Basis(base.x, deg_to_rad(-20)), fine + Vector3(0, .25, 0)), Vector3(.045, .5, .045), nero, COMUNE, false)


# --- 22B + 22C: laboratorio di contenimento ------------------------------------------------------

func _laboratorio() -> void:
	c.gruppo = "22BC"
	pavimento("B", 0, 0, 8, PROFONDO, pav_lab)
	pavimento("C", 0, 0, 8, PROFONDO, pav_lab)
	# Vasche di contenimento rotte contro la facciata: base, vetro spezzato, liquido a terra.
	for u in [1.6, 4.6, 7.6]:
		var p := pt("B", u, 7.6) if u < 8.0 else pt("C", u - 8.0, 7.6)
		_vasca(p)
	_vasca(pt("C", 2.6, 7.6), true)
	# Banconi lungo la parete del corridoio (sotto la vetrata) e al centro.
	c.tra(pt("B", 4.2, .1), pt("B", 7.8, .8, .9), acciaio, COMUNE, true)
	c.tra(pt("C", 2.0, .1), pt("C", 6.2, .8, .9), acciaio, COMUNE, true)
	c.tra(pt("C", 3.0, 3.6), pt("C", 6.0, 4.4, .9), acciaio, COMUNE, true)
	ph("chemistry_set", pt("C", 3.2, .45, .9), yaw("C", 180))
	ph("industrial_microscope", pt("C", 4.4, 4.0, .9), yaw("C", 30))
	ph("vintage_microscope", pt("B", 6.6, .45, .9), yaw("B", 160))
	arredo("Interior_LCDMonitor_Damp", pt("C", 5.4, .4, .9), yaw("C", 180), false)
	# Sgabello da laboratorio con lo schienale (Poly Haven) al banco della 22C.
	ph("metal_stool_03", pt("C", 4.6, 1.5), yaw("C", 200), false)
	var rovesciata := arredo("Interior_SwivelChair_Damp", pt("B", 3.0, 3.2), yaw("B", 40), false)
	ribalta(rovesciata, Vector3.RIGHT, 90)
	# Isola di laboratorio al centro della 22C: strumenti sul piano, cassettiere sotto.
	s7_vero("mobile_drawers", pt("C", 3.4, 4.0), yaw("C", 180))
	s7_vero("mobile_drawers", pt("C", 5.6, 4.0), yaw("C", 180))
	c.tra(pt("C", 2.95, 3.55, .88), pt("C", 6.05, 4.45, .92), c.tinta(Color("#121314"), .35), COMUNE, false)
	s7_vero("vial_rack", pt("C", 3.6, 3.9, .92), yaw("C", 20))
	s7_vero("pipette_carousel", pt("C", 5.1, 4.2, .92), yaw("C", -30))
	s7_vero("flacone_ambrato", pt("C", 5.6, 3.8, .92), 0.0)
	s7_vero("interval_timer", pt("C", 3.2, 4.25, .92), yaw("C", 160))
	# Cappa contro il muro est della 22C, pensili e armadietto del pronto soccorso.
	s7_vero("clean_bench", pt("C", 7.55, 2.4), yaw("C", -90), true)
	s7_vero("reagent_wall_cabinet", pt("C", 7.71, 5.2, 1.4), yaw("C", -90))
	s7_vero("treatment_cabinet", pt("B", .2, 2.0, 1.3), yaw("B", 90))
	s7_vero("operator_stool", pt("C", 6.6, 2.6), yaw("C", 70))
	var sgabello := s7_vero("operator_stool", pt("C", 2.4, 5.6), yaw("C", 10))
	ribalta(sgabello, Vector3.RIGHT, 85)
	s7_vero("oscilloscopio", pt("C", 6.0, .45, .9), yaw("C", 180))
	s7_vero("bench_supply", pt("B", 5.2, .45, .9), yaw("B", 180))
	# Lettino: lampada da visita, carrello delle medicazioni, paravento mezzo aperto.
	s7_vero("examination_lamp", pt("B", 1.4, 3.6), yaw("B", 60))
	s7_vero("dressing_trolley", pt("B", 3.4, 5.4), yaw("B", -20))
	s7_vero("ward_privacy_screen", pt("B", 3.6, 3.0), yaw("B", 25))
	# Lettino con le cinghie strappate.
	var lp := pt("B", 2.4, 4.6)
	c.tra(lp + Vector3(-.4, .72, -1.0), lp + Vector3(.4, .8, 1.0), bianco, COMUNE, true)
	for g in [Vector2(-.35, -.9), Vector2(.35, -.9), Vector2(-.35, .9), Vector2(.35, .9)]:
		c.tra(lp + Vector3(g.x - .025, 0, g.y - .025), lp + Vector3(g.x + .025, .72, g.y + .025), acciaio, COMUNE, false)
	for k in 3:
		c.tra(lp + Vector3(-.45, .78, -.6 + k * .6), lp + Vector3(.45, .82, -.55 + k * .6), c.tinta(Color("#2a2622"), .8), COMUNE, false)
	macchia(lp + Vector3(0, .81, 0), Vector3.UP, .6, 20)
	armadietto(pt("B", .45, 5.2), 90.0)
	for i in 6:
		macchia(pt("B" if i < 3 else "C", rng.randf_range(1, 7), rng.randf_range(1.5, 7.0), .014), Vector3.UP, rng.randf_range(.4, 1.1), rng.randf() * 180)
	# La creatura dietro la vetrata cammina tra questi punti (liberi dagli arredi).
	punti["vetro_giro"] = [pt("B", 1.2, 2.2), pt("B", 4.0, 2.0), pt("C", 1.4, 2.4), pt("B", 5.6, 5.6)]
	punti["mostro_vetro"] = pt("B", 2.0, 2.2)
	punti["innesco_vetro"] = Vector3(x0("C") + .6 + LARGO_PORTA * .5, y + 1.2, .2)
	# Luce: neon che muoiono e un verde d'emergenza sulle vasche.
	neon(Vector3(-8.0, y + M.LIBERA - .03, -5.0), true)
	neon(Vector3(0.0, y + M.LIBERA - .03, -5.0), false)
	var verde: OmniLight3D = c.luce(pt("B", 6.0, 7.0, 2.6), Color("#5dffb0"), .9, 7.0, COMUNE, false)
	verde.light_bake_mode = Light3D.BAKE_DISABLED
	luci.append(verde)


## Vasca cilindrica: base d'acciaio, cilindro di vetro (rotto: più basso e con schegge a terra).
func _vasca(p: Vector3, rotta := false) -> void:
	c.tra(p + Vector3(-.6, 0, -.6), p + Vector3(.6, .35, .6), acciaio, COMUNE, true)
	c.tra(p + Vector3(-.5, M.LIBERA - .35, -.5), p + Vector3(.5, M.LIBERA, .5), acciaio, COMUNE, false)
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = .48
	cil.bottom_radius = .48
	cil.height = .9 if rotta else M.LIBERA - .7
	cil.radial_segments = 20
	mi.mesh = cil
	mi.material_override = vetro
	radice.add_child(mi)
	mi.global_position = p + Vector3(0, .35 + cil.height * .5, 0)
	if rotta:
		for i in 9:
			c.pezzo(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-.2, .2)),
					p + Vector3(rng.randf_range(-1.3, 1.3), .01, rng.randf_range(-1.6, -.4))), Vector3(rng.randf_range(.08, .25), .01,
					rng.randf_range(.05, .18)), vetro, COMUNE, false)
	# Liquido scuro colato fuori.
	macchia(p + Vector3(0, .016, -.9), Vector3.UP, 1.4, rng.randf() * 180)


# --- 22D: accoglienza ---------------------------------------------------------------------------

func _accoglienza() -> void:
	c.gruppo = "22D"
	var l := "D"
	pavimento(l, 0, 0, 8, PROFONDO, pav_lab)
	# Bancone a L davanti al muro di fondo: pannello frontale a doghe con le fughe, fascia blu S-Corp,
	# mensola alta per chi aspetta, piano di lavoro più basso dietro, ritorno verso la facciata.
	var legno_scuro: Material = c.tinta(Color("#3a2f25"), .5)
	var nero_b: Material = c.tinta(Color("#151515"), .7)
	c.tra(pt(l, 1.4, 5.4), pt(l, 6.4, 6.0, 1.05), null, COMUNE, true)
	c.tra(pt(l, 5.8, 6.0), pt(l, 6.4, 7.6, 1.05), null, COMUNE, true)
	c.tra(pt(l, 1.4, 5.4, .1), pt(l, 6.4, 5.48, 1.02), bianco, COMUNE, false)
	c.tra(pt(l, 1.45, 5.42), pt(l, 6.35, 5.5, .1), nero_b, COMUNE, false)
	for k in 9:
		var u := 1.4 + (k + 1) * .5
		c.tra(pt(l, u - .008, 5.39, .12), pt(l, u + .008, 5.4, 1.0), nero_b, COMUNE, false)
	c.tra(pt(l, 1.4, 5.385, .82), pt(l, 6.4, 5.395, .92), blu, COMUNE, false)
	c.tra(pt(l, 1.32, 5.28, 1.02), pt(l, 6.48, 5.66, 1.08), legno_scuro, COMUNE, false)
	c.tra(pt(l, 1.45, 5.5, .72), pt(l, 6.35, 6.0, .76), legno_scuro, COMUNE, false)
	c.tra(pt(l, 5.8, 6.0, .1), pt(l, 5.88, 7.6, .76), bianco, COMUNE, false)
	c.tra(pt(l, 5.78, 6.0, .72), pt(l, 6.42, 7.62, .76), legno_scuro, COMUNE, false)
	arredo("Interior_LCDMonitor_Damp", pt(l, 3.0, 5.75, .76), yaw(l, 0), false)
	s7_vero("wall_intercom", pt(l, 6.1, 5.75, .76), yaw(l, 0))
	s7_vero("night_shift_log", pt(l, 4.0, 5.8, .76), yaw(l, 10))
	arredo("Interior_SwivelChair_Damp", pt(l, 3.4, 6.9), yaw(l, 160), false)
	# Insegna S-Corp sul muro dietro il bancone.
	var insegna: Label3D = c.scritta("S-CORP", pt(l, 4.0, PROFONDO - .55, 2.15), yaw(l, 180), COMUNE, 220, Color("#2f6f8a"), .0045, true)
	insegna.outline_size = 0
	insegna.autowrap_mode = TextServer.AUTOWRAP_OFF
	# Sala d'attesa: sedie in fila, una rovesciata.
	for i in 3:
		arredo("Interior_SwivelChair_Damp", pt(l, .7, 1.6 + i * .8), yaw(l, 90), false)
	var caduta := arredo("Interior_SwivelChair_Damp", pt(l, 1.6, 4.0), yaw(l, 50), false)
	ribalta(caduta, Vector3.RIGHT, 88)
	c.ph("security_camera_01", pt(l, 7.8, .3, 2.6), yaw(l, 225), COMUNE, false)
	ph("metal_trash_can", pt(l, 6.8, 1.1), 0.0, true)
	punti["memo_lockdown"] = pt(l, 4.6, 5.7, 1.1)
	punti["munizioni_22"] = pt(l, 5.4, 5.7, 1.1)
	punti["kit_22"] = pt(l, 6.1, 6.8, 1.05)
	lampada(pt(l, 2.0, 5.7, 1.1), 1.3, 6.0)
	emergenza(pt(l, .1, 4.0, 2.3), Vector3(1, 0, 0), .5)


# --- 22F: sala del personale --------------------------------------------------------------------

func _personale() -> void:
	c.gruppo = "22F"
	var l := "F"
	pavimento(l, 0, 0, 8, PROFONDO, pav_lab)
	arredo("Interior_DiningTable_Damp", pt(l, 4.4, 4.2), yaw(l, 90))
	for d in [[3.6, 3.6, 0], [5.2, 3.6, 0], [4.4, 5.1, 180]]:
		arredo("Interior_SwivelChair_Damp", pt(l, d[0], d[1]), yaw(l, d[2]), false)
	arredo("Interior_Refrigerator_Damp", pt(l, 7.5, 7.9), yaw(l, -90))
	arredo("Interior_KitchenSink_Damp", pt(l, 7.5, 6.4), yaw(l, -90))
	armadietto(pt(l, .45, 1.95), 90.0)
	armadietto(pt(l, .45, 2.6), 90.0)
	for k in [2, 3]:
		c.tra(pt(l, .15, 1.6 + k * .62), pt(l, .65, 2.18 + k * .62, 1.9), acciaio, COMUNE, true)
	arredo("Interior_SofaTwo_Damp", pt(l, 4.0, 8.0), yaw(l, 180))
	punti["biglietto_vale"] = pt(l, 4.4, 4.2, .76)
	punti["munizioni_22f"] = pt(l, .4, 3.1, 1.9)
	macchia(pt(l, 2.4, 2.0, .014), Vector3.UP, 1.4, 60)
	for i in 4:
		macchia(pt(l, 2.4 - i * .5, 1.3 - i * .3, .014), Vector3.UP, .4, rng.randf() * 180)
	emergenza(pt(l, 7.9, 2.0, 2.3), Vector3(-1, 0, 0), .45)
	luce_finestra(pt(l, 4.0, 8.1, 2.4), .4, 6.0)


# --- 22G: uffici ---------------------------------------------------------------------------------

func _uffici() -> void:
	c.gruppo = "22G"
	var l := "G"
	pavimento(l, 0, 0, 8, PROFONDO, pav_lab)
	for d in [[2.2, 2.6, 0], [5.6, 2.6, 0], [2.2, 5.4, 180], [5.6, 5.4, 180]]:
		arredo("Interior_DeskStraight_Damp", pt(l, d[0], d[1]), yaw(l, d[2]))
		arredo("Interior_LCDMonitor_Damp", pt(l, d[0], d[1], .76), yaw(l, d[2] + 180), false)
	arredo("Interior_SwivelChair_Damp", pt(l, 2.0, 1.7), yaw(l, 10), false)
	var sedia := arredo("Interior_SwivelChair_Damp", pt(l, 5.0, 4.2), yaw(l, 120), false)
	ribalta(sedia, Vector3.RIGHT, 85)
	arredo("Interior_FileDrawers_Damp", pt(l, 7.6, 1.2), yaw(l, -90))
	arredo("Interior_FileDrawers_Damp", pt(l, 7.6, 2.0), yaw(l, -90))
	# Lavagna con la data del test (il codice del caveau): il gesso sta sul pannello del cavalletto, inclinato
	# come lui, tutto dentro la cornice (immagine generata: Game/Nucleo/scritte.gd).
	var lavagna := ph("standing_chalkboard_01", pt(l, 6.8, 7.6), yaw(l, 200), true)
	punti["lavagna"] = pt(l, 6.8, 7.6, 1.3)
	# Sui due pannelli del cavalletto (si legge da qualunque parte si arrivi): il pannello va da z 0,33 a
	# 0,3 m d'altezza a z 0,076 a 1,4 m (13°), misurato sui vertici del modello.
	for lato in [1.0, -1.0]:
		var scritta: Label3D = c.scritta("PENDULUM - FULL TEST\n03 / 17  - DONE\nA-07 = test date\n(don't write it here, Paul)",
				pt(l, 6.75, 7.45, 1.45), yaw(l, 200), COMUNE, 40, Color("#e8e6dc"), .0028, true)
		scritta.font = load("res://Game/UI/font/Caveat-wght.ttf")
		scritta.outline_size = 0
		scritta.set_meta("stile_scritta", "gesso")
		scritta.set_meta("misura_scritta", Vector2(.7, .5))
		# (Sotto lo stesso nodo del cavalletto ma non sua figlia: il cavalletto viene accorpato e il suo nodo
		# nascosto. Coordinate locali: il piano non è ancora nella scena mentre si costruisce.)
		if scritta.get_parent() != lavagna.get_parent():
			scritta.reparent(lavagna.get_parent(), false)
		scritta.transform = lavagna.transform * Transform3D(
				Basis(Vector3.UP, 0.0 if lato > 0 else PI) * Basis(Vector3.RIGHT, -atan(.228)),
				Vector3(0, 1.0, lato * (.076 + (1.4 - 1.0) * .228 + .012)))
	punti["mostro_uffici"] = pt(l, 3.8, 7.4)
	lampada(pt(l, 5.9, 2.4, .76), 1.1, 5.5)
	luce_finestra(pt(l, 4.0, 8.1, 2.4), .45, 6.5)


# --- 22H: sala server ----------------------------------------------------------------------------

func _server() -> void:
	c.gruppo = "22H"
	var l := "H"
	pavimento(l, 0, 0, 8, PROFONDO, pav_tecnico)
	var led := ShaderMaterial.new()
	led.shader = LED
	for w in [3.4, 6.2]:
		for k in 4:
			var a := pt(l, .8 + k * 1.6, w)
			c.tra(a + Vector3(0, 0, -.4), a + Vector3(1.4, 2.1, .4), mat.metallo_scuro, COMUNE, true)
			# Frontali con i LED dalle due parti.
			c.tra(a + Vector3(.05, .15, -.42), a + Vector3(1.35, 2.0, -.4), led, COMUNE, false)
			c.tra(a + Vector3(.05, .15, .4), a + Vector3(1.35, 2.0, .42), led, COMUNE, false)
	for i in 3:
		c.ph("modular_electric_cables", pt(l, 1.2 + i * 2.6, 4.8, M.LIBERA - .05), rng.randf() * 360.0, COMUNE, false)
	c.tra(pt(l, 7.2, .6), pt(l, 7.9, 1.4, .7), acciaio, COMUNE, true)
	punti["kit_server"] = pt(l, 7.55, 1.0, .7)
	var fredda: OmniLight3D = c.luce(pt(l, 4.0, 4.8, 2.8), Color("#7fb6ff"), 1.2, 8.0, COMUNE, true)
	fredda.set_meta("tipo", "neon")
	fredda.light_bake_mode = Light3D.BAKE_DISABLED
	luci.append(fredda)


func _dettagli_corridoio() -> void:
	c.gruppo = "22_corridoio"
	for x in [-14.0, -6.0, 2.0, 9.0]:
		neon(Vector3(x, y + M.LIBERA - .03, 0), x in [-6.0, 9.0])
	emergenza(Vector3(-13.2, y + 2.3, M.CORRIDOIO - .1), Vector3(0, 0, -1), .7)
	emergenza(Vector3(3.0, y + 2.3, -M.CORRIDOIO + .1), Vector3(0, 0, 1), .5)
	c.ph("security_camera_01", Vector3(11.6, y + 2.8, -M.CORRIDOIO + .15), 200.0, COMUNE, false)
	pannello_caduto(Vector3(-2.0, y, .3), 30, 10)
	macerie(Vector3(4.6, y, -.6), .5, 6, false, .12)


# --- Pezzi della fuga finale (sequenze/evasione.gd) -------------------------------------------------

## La vetrata del laboratorio sul corridoio, a parte dal resto: nella fuga una creatura la sfonda.
func _vetrata() -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Vetrata"
	var dim := Vector3(VETRATA.y - VETRATA.x, VETRATA_Y.y - VETRATA_Y.x, .03)
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dim
	mi.mesh = b
	mi.material_override = vetro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corpo.add_child(mi)
	var forma := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = dim
	forma.shape = s
	corpo.add_child(forma)
	radice.add_child(corpo)
	corpo.global_position = Vector3((VETRATA.x + VETRATA.y) * .5, y + (VETRATA_Y.x + VETRATA_Y.y) * .5, -M.CORRIDOIO)
	punti["vetrata"] = corpo


## Griglia nel pavimento del corridoio: telaio e lamelle (corpo a parte: nella fuga la si apre col piede di
## porco e ci si cala nel cunicolo del 21, che sta subito sotto il solaio).
func _grata() -> void:
	var g := StaticBody3D.new()
	g.name = "Grata"
	var forma := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(GRATA.size.x, .04, GRATA.size.y)
	forma.shape = s
	g.add_child(forma)
	var lamiera: Material = mat.metallo_scuro
	for k in 2:
		_scatola_figlia(g, Vector3(0, 0, (k - .5) * (GRATA.size.y - .05)), Vector3(GRATA.size.x, .035, .05), lamiera)
		_scatola_figlia(g, Vector3((k - .5) * (GRATA.size.x - .05), 0, 0), Vector3(.05, .035, GRATA.size.y), lamiera)
	for i in 7:
		_scatola_figlia(g, Vector3(-GRATA.size.x * .5 + .1 + i * .117, -.004, 0), Vector3(.03, .03, GRATA.size.y - .08), lamiera)
	radice.add_child(g)
	g.global_position = Vector3(GRATA.get_center().x, y - .006, GRATA.get_center().y)
	punti["grata"] = g


func _scatola_figlia(genitore: Node3D, p: Vector3, d: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = d
	mi.mesh = b
	mi.material_override = m
	mi.position = p
	genitore.add_child(mi)
	return mi


## Il pannello del controsoffitto che manca (è quello caduto a terra): sopra, l'intercapedine buia con
## travetti e cavi. Nella fuga una creatura si lascia cadere da qui.
func _buco_soffitto() -> void:
	var a := Vector3(BUCO_SOFFITTO.position.x, y + M.LIBERA, BUCO_SOFFITTO.position.y)
	var b := Vector3(BUCO_SOFFITTO.end.x, y + M.LIBERA + 1.0, BUCO_SOFFITTO.end.y)
	c.tra(Vector3(a.x - .1, b.y, a.z - .1), Vector3(b.x + .1, b.y + .08, b.z + .1), mat.nero, COMUNE, false)
	c.tra(Vector3(a.x - .1, a.y, a.z - .1), Vector3(a.x, b.y, b.z + .1), mat.nero, COMUNE, false)
	c.tra(Vector3(b.x, a.y, a.z - .1), Vector3(b.x + .1, b.y, b.z + .1), mat.nero, COMUNE, false)
	c.tra(Vector3(a.x, a.y, a.z - .1), Vector3(b.x, b.y, a.z), mat.nero, COMUNE, false)
	c.tra(Vector3(a.x, a.y, b.z), Vector3(b.x, b.y, b.z + .1), mat.nero, COMUNE, false)
	for i in 3:
		var p := Vector3(a.x + .25 + i * .35, a.y + .3, a.z + .3 + (i % 2) * .4)
		c.pezzo(Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-.15, .15)), p), Vector3(.02, .9, .02), mat.metallo_scuro, COMUNE, false)
	punti["buco_soffitto"] = Vector3(BUCO_SOFFITTO.get_center().x, y + M.LIBERA, BUCO_SOFFITTO.get_center().y)


## 22E: la stanza murata dove S-Corp ha chiuso i soggetti falliti del Pendulum. Lettini con le cinghie,
## una gabbia, graffi. Il muro sul corridoio regge: la stanza resta chiusa.
func _murato() -> void:
	c.gruppo = "22E"
	var l := "E"
	pavimento(l, 0, 0, 8, PROFONDO, pav_tecnico)
	# Tamponamento del vano sul corridoio: blocchi grezzi, crepati dall'impulso delle shard.
	var muro := StaticBody3D.new()
	muro.name = "Muro22E"
	var largo := MURO_22E.y - MURO_22E.x + .02
	var forma := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(largo, 2.3, .2)
	forma.shape = s
	muro.add_child(forma)
	var blocchi: Material = mat._pbr(c, "concrete_wall_006", Color("#8d8a82"), 1.0, 0.0, false)
	_scatola_figlia(muro, Vector3.ZERO, Vector3(largo, 2.3, .2), blocchi)
	var avviso := Label3D.new()
	avviso.text = "22E\nSEALED BY ORDER OF\nS-CORP SECURITY"
	avviso.font_size = 38
	avviso.pixel_size = .0042
	avviso.modulate = Color("#7a1d14")
	avviso.outline_size = 0
	avviso.shaded = true
	avviso.position = Vector3(0, .45, -.106)
	avviso.rotation_degrees.y = 180.0
	muro.add_child(avviso)
	SCRITTE.dopo(avviso, "vernice")
	radice.add_child(muro)
	muro.global_position = Vector3((MURO_22E.x + MURO_22E.y) * .5, y + 1.15, M.CORRIDOIO)
	punti["muro_22e"] = muro
	punti["varco_22e"] = Vector3((MURO_22E.x + MURO_22E.y) * .5, y, M.CORRIDOIO)
	# Dentro: tre lettini con le cinghie strappate contro il divisorio est, una gabbia nell'angolo.
	for k in 3:
		var lp := pt(l, 7.2, 2.2 + k * 2.0)
		c.tra(lp + Vector3(-.4, .62, -.95), lp + Vector3(.4, .7, .95), acciaio, COMUNE, true)
		for g in [Vector2(-.35, -.85), Vector2(.35, -.85), Vector2(-.35, .85), Vector2(.35, .85)]:
			c.tra(lp + Vector3(g.x - .025, 0, g.y - .025), lp + Vector3(g.x + .025, .62, g.y + .025), acciaio, COMUNE, false)
		for j in 3:
			c.tra(lp + Vector3(-.45, .68, -.6 + j * .6), lp + Vector3(.45, .72, -.55 + j * .6), c.tinta(Color("#2a2622"), .8), COMUNE, false)
		macchia(lp + Vector3(0, .71, 0), Vector3.UP, .7, rng.randf() * 180)
	var g0 := pt(l, 4.6, 6.6)
	for i in 14:
		var gx := g0.x + (i % 7) * .38 if i < 7 else g0.x
		var gz := g0.z if i < 7 else g0.z + (i - 7) * .3
		c.tra(Vector3(gx - .015, y, gz - .015), Vector3(gx + .015, y + 2.2, gz + .015), mat.metallo_scuro, COMUNE, false)
	c.tra(Vector3(g0.x, y + 2.2, g0.z - .02), Vector3(g0.x + 2.3, y + 2.25, g0.z + .02), mat.metallo_scuro, COMUNE, false)
	c.tra(Vector3(g0.x - .02, y + 2.2, g0.z), Vector3(g0.x + .02, y + 2.25, g0.z + 2.0), mat.metallo_scuro, COMUNE, false)
	var scritta: Label3D = c.scritta("SUBJECT 4", pt(l, 4.0, PROFONDO - .15, 1.7), yaw(l, 180), COMUNE, 90, Color("#5b1510"), .0045, true)
	scritta.set_meta("stile_scritta", "vernice")
	scritta.outline_size = 0
	for i in 8:
		macchia(pt(l, rng.randf_range(1.0, 7.0), rng.randf_range(1.0, 8.0), .014), Vector3.UP, rng.randf_range(.3, .9), rng.randf() * 180)
	macerie(pt(l, .9, 3.0), 1.0, 12, false, .14)
	# Il rosso d'emergenza sopra il vano murato.
	emergenza(pt(l, 4.0, .1, 2.4), Vector3(0, 0, 1), .5)
