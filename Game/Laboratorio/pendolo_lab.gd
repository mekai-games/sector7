extends Node3D
## Il Pendolo della camera A-07 (modello Puzzle_S7 SM_OC_Lab_Pendulum, Prima e Dopo) e la sua
## riattivazione, tutta nel Dopo (nella camera il campo del Pendolo spegne il dispositivo da polso):
##   1. si strappano le radici che stringono l'anello interno;
##   2. si lavora fuori la spina di manutenzione, arrugginita nel perno dell'anello esterno;
##   3. alla consolle si rilascia il blocco armonico: la corsa del 03/17 (gli anelli del Prima) riaffiora
##      come un'eco dentro il Pendolo e gira;
##   4. alla consolle si preme [E] quando l'anello dell'eco passa sotto la tacca del telaio. Tre battute
##      giuste e il Pendolo del Dopo si sveglia.
## Gli anelli formano un giroscopio: OuterRing gira sui perni lungo X, InnerRing (figlio) su Y, Core
## (figlio dell'interno) su sé stesso.

signal battuta(riuscita: bool, fatte: int)

const MODELLI := ["res://Game/Modelli/Puzzle_S7/Lab/SM_OC_Lab_Pendulum_Prima.glb",
		"res://Game/Modelli/Puzzle_S7/Lab/SM_OC_Lab_Pendulum_Dopo.glb"]
const PRIMA := 0
const DOPO := 1
## Il giroscopio (base, supporti, anelli) è ingrandito per la camera alta 7 m; consolle e armadi no.
const S := 1.5
const PERNO := 2.025 * S
## Il perno nel riferimento del modello originale (dentro `scala`).
const PERNO_MODELLO := 2.025
## La consolle esce dalla base ingrandita.
const SPOSTA_CONSOLLE := .45
## La spina del freno di manutenzione, nel montante +X a mezza altezza (misure del modello originale):
## blocca l'anello esterno tramite il freno del perno. Nel mondo è a SPINA_MODELLO * S.
const SPINA_MODELLO := Vector3(.9, 1.0, 0)
## Lo schermo della consolle nel modello (centro e normale della superficie 2).
const SCHERMO := Vector3(0, 1.2294, 1.907)
const NORMALE_SCHERMO := Vector3(0, .898, .44)
## Velocità dell'anello esterno del Prima (rad/s): un giro ogni 4,5 s.
const GIRO_PRIMA := 1.4
## Mezza finestra di battuta attorno alla tacca (rad): ~0,4 s.
const FINESTRA := .32
const BATTUTE := 3
const RADICE := Color("#3a2c20")

var L: Node3D
var esterno: Array[Node3D] = [null, null]
var interno: Array[Node3D] = [null, null]
var nucleo: Array[MeshInstance3D] = [null, null]
var radici: Node3D
var spina_prima: Node3D
var spina_dopo: Node3D
var schermo_prima: Label3D
var schermo_dopo: Label3D
var luce_nucleo: OmniLight3D
var spia_battuta: StandardMaterial3D
var spina_tolta := false
var sbloccato := false
var radici_strappate := false
var fatte := 0
var sveglio := false
## Il Pendolo del Dopo ha corrente (il generatore nella presa d'emergenza).
var alimentato := false
## La chiave d'operatore è girata nella consolle del Dopo.
var avviato := false
## Velocità degli anelli del Dopo durante il risveglio (0 fermi).
var giro_dopo := 0.0
var _angolo_prima := 0.0
var _scossa := 0.0
var _mat_nucleo: Array[StandardMaterial3D] = [null, null]
## Le aggiunte disegnate sulla misura del modello originale (tacche, spine, radici): scalate con lui.
var scala: Node3D


func costruisci(livello: Node3D, pos: Vector3) -> void:
	L = livello
	position = pos
	name = "Pendolo"
	scala = Node3D.new()
	scala.name = "Scala"
	scala.scale = Vector3.ONE * S
	add_child(scala)
	for e in [PRIMA, DOPO]:
		var m: Node3D = (load(MODELLI[e]) as PackedScene).instantiate()
		m.name = "Modello" + ("Prima" if e == PRIMA else "Dopo")
		add_child(m)
		_giroscopio(m, e)
		L._strato(m, e)
	_collisioni()
	_tacche()
	_spine()
	_radici()
	_schermi()
	luce_nucleo = OmniLight3D.new()
	luce_nucleo.position = Vector3(0, PERNO, 0)
	luce_nucleo.light_color = Color("#9ff0d0")
	luce_nucleo.light_energy = .35
	luce_nucleo.omni_range = 3.0
	luce_nucleo.layers = L.L_EPOCA[DOPO]
	luce_nucleo.light_cull_mask = 1 | L.L_EPOCA[DOPO]
	add_child(luce_nucleo)
	var luce_prima := OmniLight3D.new()
	luce_prima.position = Vector3(0, PERNO, 0)
	luce_prima.light_color = Color("#9be8ff")
	luce_prima.light_energy = 1.2
	luce_prima.omni_range = 5.0
	luce_prima.layers = L.L_EPOCA[PRIMA]
	luce_prima.light_cull_mask = 1 | L.L_EPOCA[PRIMA]
	add_child(luce_prima)
	_aggiorna_schermi()


## Il punto della superficie visibile del montante destro (TrunnionSupports, Dopo) all'altezza `alto` da
## terra, sul suo lato esterno (+X), e la sua normale; per la mano del finale.
func superficie_montante(alto: float) -> Array:
	var m := get_node_or_null("ModelloDopo") as Node3D
	var mi := m.find_child("TrunnionSupports", true, false) as MeshInstance3D if m else null
	if mi == null:
		return [global_position + Vector3(1.47, alto, .1), Vector3.RIGHT]
	var t := mi.global_transform
	var migliore := -INF
	var punto := Vector3.ZERO
	for k in mi.mesh.get_surface_count():
		for v: Vector3 in mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
			var w := t * v
			var r := w - global_position
			if r.x > 0.0 and absf(r.y - alto) < .12 and absf(r.z) < .12 and r.x > migliore:
				migliore = r.x
				punto = w
	if migliore == -INF:
		return [global_position + Vector3(1.47, alto, .1), Vector3.RIGHT]
	return [Vector3(punto.x, global_position.y + alto, global_position.z + .02), Vector3.RIGHT]


## Anello interno e nucleo diventano figli dell'esterno: girano insieme come un giroscopio vero.
func _giroscopio(m: Node3D, e: int) -> void:
	# Il giroscopio cresce, consolle e armadi restano a misura d'uomo (spostati fuori dalla base).
	for nome in ["Base", "TrunnionSupports", "OuterRing", "Cables"]:
		var parte := m.find_child(nome, true, false) as Node3D
		if parte:
			parte.scale = Vector3.ONE * S if nome != "Cables" else Vector3(S, 1.0, S)
			parte.position *= S if nome != "Cables" else 1.0
	var armadi := m.find_child("Racks", true, false) as Node3D
	if armadi:
		armadi.scale = Vector3(S, 1.0, 1.0)
	var consolle := m.find_child("Console", true, false) as MeshInstance3D
	if consolle:
		consolle.position.z += SPOSTA_CONSOLLE
		# Lo schermo del modello (superficie 2) diventa un vetro scuro: il testo lo scrive _schermi().
		var vetro := StandardMaterial3D.new()
		vetro.albedo_color = Color("#06100e")
		vetro.roughness = .2
		vetro.emission_enabled = true
		vetro.emission = Color("#0d2a24") if e == PRIMA else Color("#0f1f12")
		consolle.set_surface_override_material(2, vetro)
	var est := m.find_child("OuterRing", true, false) as MeshInstance3D
	var inn := m.find_child("InnerRing", true, false) as MeshInstance3D
	var cor := m.find_child("Core", true, false) as MeshInstance3D
	for n: MeshInstance3D in [inn, cor]:
		n.get_parent().remove_child(n)
		n.position = Vector3.ZERO
	est.add_child(inn)
	inn.add_child(cor)
	esterno[e] = est
	interno[e] = inn
	nucleo[e] = cor
	# Il nucleo con un materiale suo, per accenderlo.
	var base := cor.get_active_material(0) as StandardMaterial3D
	var mat := (base.duplicate() if base else StandardMaterial3D.new()) as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color("#8ff0c0") if e == DOPO else Color("#8fe6ff")
	mat.emission_energy_multiplier = .25 if e == DOPO else 1.6
	cor.material_override = mat
	_mat_nucleo[e] = mat
	if e == DOPO:
		# Fermo da decenni, storto sui perni.
		est.rotation.x = deg_to_rad(23.0)
		inn.rotation.y = deg_to_rad(-34.0)


func _collisioni() -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "CorpoPendolo"
	add_child(corpo)
	var base := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 1.05 * S
	cil.height = .42 * S
	base.shape = cil
	base.position.y = .21 * S
	corpo.add_child(base)
	for voce in [[Vector3(-.85 * S, 1.25 * S, 0), Vector3(.26 * S, 2.1 * S, .44 * S)], [Vector3(.85 * S, 1.25 * S, 0), Vector3(.26 * S, 2.1 * S, .44 * S)],
			[Vector3(-1.9 * S, .87, -.75), Vector3(.62 * S, 1.74, .66)], [Vector3(1.9 * S, .87, -.75), Vector3(.62 * S, 1.74, .66)],
			[Vector3(0, .7, 1.84 + SPOSTA_CONSOLLE), Vector3(.86, 1.4, .62)]]:
		var forma := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = voce[1]
		forma.shape = box
		forma.position = voce[0]
		corpo.add_child(forma)
	L._strato(corpo, -1)


## La tacca sul telaio (in cima, sopra l'anello) e la linguetta luminosa sull'anello esterno: quando
## la linguetta passa sotto la tacca, l'anello è "a zero".
func _tacche() -> void:
	for e in [PRIMA, DOPO]:
		var tacca := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(.12, .14, .05)
		tacca.mesh = prisma
		tacca.rotation_degrees.z = 180.0
		tacca.position = Vector3(0, PERNO_MODELLO + .98, 0)
		var colore := Color("#f2c84b") if e == PRIMA else Color("#c0472e")
		tacca.material_override = _luce(colore, 2.0 if e == PRIMA else 1.4)
		scala.add_child(tacca)
		var asta := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(.04, .22, .04)
		asta.mesh = b
		asta.position = Vector3(0, PERNO_MODELLO + 1.15, 0)
		asta.material_override = _luce(Color("#3c4241"), 0.0)
		scala.add_child(asta)
		L._strato(tacca, e)
		L._strato(asta, e)
		var linguetta := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(.1, .09, .2)
		linguetta.mesh = lb
		linguetta.position = Vector3(0, .8, 0)
		linguetta.material_override = _luce(Color("#bff7ff") if e == PRIMA else Color("#8fae95"), 3.0 if e == PRIMA else .4)
		esterno[e].add_child(linguetta)
		L._strato(linguetta, e)


## La spina di manutenzione nel perno dell'anello esterno (lato +X), con la targhetta rossa nel Prima.
func _spine() -> void:
	spina_prima = Node3D.new()
	spina_prima.position = SPINA_MODELLO
	scala.add_child(spina_prima)
	var acciaio := _luce(Color("#b8bec0"), 0.0)
	acciaio.metallic = .9
	acciaio.roughness = .3
	_cilindro(spina_prima, Vector3.ZERO, .028, .3, acciaio).rotation_degrees.z = 90
	_cilindro(spina_prima, Vector3(.16, 0, 0), .05, .03, acciaio).rotation_degrees.z = 90
	var targa := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(.01, .2, .07)
	targa.mesh = tb
	targa.position = Vector3(.19, -.12, 0)
	targa.material_override = _luce(Color("#d0281d"), .6)
	spina_prima.add_child(targa)
	var scritta := Label3D.new()
	scritta.text = "REMOVE\nBEFORE\nRUN"
	scritta.font_size = 18
	scritta.pixel_size = .0018
	scritta.modulate = Color.WHITE
	scritta.outline_size = 0
	scritta.position = Vector3(.197, -.12, 0)
	scritta.rotation_degrees.y = 90
	spina_prima.add_child(scritta)
	L._strato(spina_prima, PRIMA)
	spina_dopo = Node3D.new()
	spina_dopo.position = SPINA_MODELLO
	scala.add_child(spina_dopo)
	var ruggine := _luce(Color("#5a3a26"), 0.0)
	ruggine.roughness = .95
	_cilindro(spina_dopo, Vector3.ZERO, .03, .3, ruggine).rotation_degrees.z = 90
	_cilindro(spina_dopo, Vector3(.16, 0, 0), .055, .035, ruggine).rotation_degrees.z = 90
	L._strato(spina_dopo, DOPO)


## La spina arrugginita, lavorata fuori nel Dopo: cade a terra. Nel Prima non c'è più neanche lei.
func spina_sfilata() -> void:
	spina_tolta = true
	spina_prima.hide()
	var su := spina_dopo.position
	var t := create_tween()
	t.tween_property(spina_dopo, "position:x", su.x + .3, .3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(spina_dopo, "position", su + Vector3(.5, -su.y + .02, .12), .5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(spina_dopo, "rotation_degrees", Vector3(80, 25, 0), .5)
	_aggiorna_schermi()


func togli_spina() -> void:
	spina_tolta = true
	var t := create_tween()
	t.tween_property(spina_prima, "position:x", 1.6, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(spina_prima.hide)
	spina_dopo.hide()
	_aggiorna_schermi()


## Le radici del Dopo: salgono dalle crepe del pavimento attorno alla base, si avvolgono ai supporti e
## stringono l'anello interno. Tubi su curve (SurfaceTool), corteccia scura.
func _radici() -> void:
	radici = Node3D.new()
	radici.name = "Radici"
	scala.add_child(radici)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = RADICE
	mat.roughness = .95
	var caso := RandomNumberGenerator.new()
	caso.seed = 707
	for i in 7:
		var a := TAU * i / 7.0 + caso.randf_range(-.2, .2)
		var da := Vector3(sin(a) * 1.4, 0, cos(a) * 1.4)
		var punti: Array[Vector3] = [da, da * .8 + Vector3(0, .35, 0)]
		var giri := caso.randf_range(.8, 1.6)
		for k in 6:
			var t := (k + 1) / 6.0
			var ang := a + t * giri * TAU * (1 if i % 2 == 0 else -1)
			var r := lerpf(.95, .55, t)
			punti.append(Vector3(sin(ang) * r * .3, .4 + t * (PERNO_MODELLO - .3 + caso.randf_range(-.2, .5)), cos(ang) * r))
		var tubo := _tubo(punti, lerpf(.07, .04, caso.randf()), .018, mat)
		radici.add_child(tubo)
	# Due grossi rami attraverso gli anelli, dall'alto (dal crollo del soffitto).
	for s in [-1, 1]:
		var punti: Array[Vector3] = [Vector3(s * .4, 6.0, -.6), Vector3(s * .3, 4.0, -.2), Vector3(s * .1, PERNO_MODELLO + .5, .1),
				Vector3(-s * .2, PERNO_MODELLO - .2, .3), Vector3(-s * .6, .8, .9), Vector3(-s * 1.2, 0, 1.2)]
		radici.add_child(_tubo(punti, .09, .03, mat))
	L._strato(radici, DOPO)


## Le radici si staccano una alla volta: si piegano fuori dagli anelli, cadono a terra e restano lì.
func strappa_radici() -> Tween:
	radici_strappate = true
	var t := create_tween().set_parallel()
	var i := 0
	for r: Node3D in radici.get_children():
		var ritardo := i * .07
		var giro := Vector3(randf_range(-.5, .5), randf_range(-.6, .6), randf_range(-.5, .5))
		t.tween_property(r, "rotation", giro, .5).set_delay(ritardo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.tween_property(r, "position", Vector3(randf_range(-.4, .4), -1.1, randf_range(.3, .8)), .55) \
				.set_delay(ritardo + .2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(r, "scale", Vector3(1.0, .25, 1.0), .55).set_delay(ritardo + .2)
		i += 1
	return t


func _schermi() -> void:
	for e in [PRIMA, DOPO]:
		var s := Label3D.new()
		s.font_size = 20
		s.pixel_size = .0026
		s.outline_size = 0
		s.modulate = Color("#9ff7ff") if e == PRIMA else Color("#a7e48f")
		s.position = SCHERMO + Vector3(0, 0, SPOSTA_CONSOLLE) + NORMALE_SCHERMO.normalized() * .004
		# Piatta sul vetro inclinato: la normale dello schermo è il suo +Z.
		s.rotation.x = -(PI * .5 - atan2(NORMALE_SCHERMO.z, NORMALE_SCHERMO.y))
		s.shaded = false
		s.double_sided = false
		s.width = 225
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(s)
		L._strato(s, e)
		if e == PRIMA:
			schermo_prima = s
		else:
			schermo_dopo = s
	spia_battuta = _luce(Color("#2a3a2a"), 0.0)
	var spia := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = .035
	sm.height = .07
	spia.mesh = sm
	spia.material_override = spia_battuta
	spia.position = Vector3(.36, 1.36, 1.72 + SPOSTA_CONSOLLE)
	add_child(spia)
	L._strato(spia, DOPO)


func alimenta(si: bool) -> void:
	alimentato = si
	_aggiorna_schermi()


func _aggiorna_schermi() -> void:
	if schermo_prima:
		schermo_prima.text = "A-07 · 05:58\nHARMONIC LOCK\n" + ("RELEASED · RUN" if sbloccato else "ENGAGED · AWAIT 06:00") \
				+ ("" if spina_tolta else "\n! BRAKE PIN IN")
	if schermo_dopo:
		if sveglio:
			schermo_dopo.text = "RESONANCE\n████████ 100%"
		elif not alimentato:
			schermo_dopo.visible = false
		elif not avviato:
			schermo_dopo.visible = true
			schermo_dopo.text = "EMERGENCY FEED\nOPERATOR KEY ›"
		else:
			schermo_dopo.visible = true
			var barre := "█".repeat(fatte) + "·".repeat(BATTUTE - fatte)
			schermo_dopo.text = ("REFERENCE: RUN 03/17 (ECHO)" if sbloccato else "SIGNAL UNSTABLE\nREFERENCE: NONE") + "\nMATCH RUN  [" + barre + "]"


## Rilascio del blocco armonico: la corsa del Prima riaffiora nel Dopo come un'eco e gira.
func sblocca() -> void:
	sbloccato = true
	_eco()
	_aggiorna_schermi()


## Gli anelli del Prima (esterno, interno, nucleo) visibili anche nel Dopo, come luce fredda e trasparente.
func _eco() -> void:
	if esterno[PRIMA] == null or esterno[PRIMA].has_meta("eco"):
		return
	esterno[PRIMA].set_meta("eco", true)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 colore : source_color = vec4(.45, .9, 1.0, 1.0);
uniform float forza = 0.0;
void fragment() {
	float bordo = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float sfarfallio = .82 + .18 * sin(TIME * 23.0 + VERTEX.y * 40.0);
	ALBEDO = colore.rgb;
	ALPHA = clamp((.24 + bordo * 1.1) * sfarfallio * forza, 0.0, 1.0);
}
"""
	var bit: int = L.L_EPOCA[PRIMA] | L.L_EPOCA[DOPO]
	for mi: MeshInstance3D in esterno[PRIMA].find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat
		mi.layers = bit
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in esterno[PRIMA].find_children("*", "Label3D", true, false):
		(n as Label3D).layers = bit
	create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("forza", v), 0.0, 1.0, 2.5)


## Fase dell'anello esterno del Prima rispetto alla tacca (0 = allineato), in [-PI, PI].
func fase_prima() -> float:
	return wrapf(_angolo_prima, -PI, PI)


func pronto_per_battere() -> bool:
	return alimentato and avviato and sbloccato and spina_tolta and radici_strappate and not sveglio


## Una battuta alla consolle del Dopo. Riuscita se l'anello del Prima è entro la finestra.
func batti() -> bool:
	var ok := absf(fase_prima()) < FINESTRA
	if ok:
		fatte += 1
		# L'anello del Dopo segue, a scatti.
		var t := create_tween()
		t.tween_property(esterno[DOPO], "rotation:x", esterno[DOPO].rotation.x + TAU / 3.0, .7) \
				.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_mat_nucleo[DOPO].emission_energy_multiplier = .25 + fatte * .6
		luce_nucleo.light_energy = .35 + fatte * .5
	else:
		_scossa = .5
	spia_battuta.emission_enabled = true
	spia_battuta.emission = Color("#6dff7a") if ok else Color("#ff4a2e")
	spia_battuta.emission_energy_multiplier = 3.0
	create_tween().tween_property(spia_battuta, "emission_energy_multiplier", 0.0, .6)
	_aggiorna_schermi()
	battuta.emit(ok, fatte)
	return ok


## Il risveglio: gli anelli del Dopo prendono giri, il nucleo si accende fino al bianco.
func risveglia(durata := 6.0) -> void:
	sveglio = true
	_aggiorna_schermi()
	var t := create_tween().set_parallel()
	t.tween_property(self, "giro_dopo", 9.0, durata).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_mat_nucleo[DOPO], "emission_energy_multiplier", 14.0, durata)
	t.tween_property(_mat_nucleo[DOPO], "emission", Color("#f4fff8"), durata)
	t.tween_property(luce_nucleo, "light_energy", 9.0, durata)
	t.tween_property(luce_nucleo, "omni_range", 12.0, durata)
	t.tween_property(luce_nucleo, "light_color", Color("#eafff4"), durata)


func _process(dt: float) -> void:
	if sbloccato:
		_angolo_prima += dt * GIRO_PRIMA
		esterno[PRIMA].rotation.x = _angolo_prima
		interno[PRIMA].rotation.y += dt * 2.1
		nucleo[PRIMA].rotation.y += dt * 3.0
	if giro_dopo > 0.0:
		esterno[DOPO].rotation.x += dt * giro_dopo
		interno[DOPO].rotation.y += dt * giro_dopo * 1.5
		nucleo[DOPO].rotation.y += dt * giro_dopo * 2.0
	if _scossa > 0.0:
		_scossa = maxf(0.0, _scossa - dt)
		esterno[DOPO].rotation.z = sin(Time.get_ticks_msec() * .06) * .05 * _scossa


# --- Costruttori ---------------------------------------------------------------------------------

func _luce(colore: Color, energia: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = .5
	if energia > 0.0:
		m.emission_enabled = true
		m.emission = colore
		m.emission_energy_multiplier = energia
	return m


func _cilindro(genitore: Node3D, p: Vector3, r: float, h: float, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 12
	n.mesh = c
	n.material_override = mat
	n.position = p
	genitore.add_child(n)
	return n


## Un tubo morbido lungo i punti (Catmull-Rom), che si assottiglia da r0 a r1.
static func _tubo(punti: Array[Vector3], r0: float, r1: float, mat: Material, lati := 7) -> MeshInstance3D:
	var curva := Curve3D.new()
	for i in punti.size():
		var p := punti[i]
		var prec := punti[maxi(i - 1, 0)]
		var succ := punti[mini(i + 1, punti.size() - 1)]
		var tang := (succ - prec) * .25
		curva.add_point(p, -tang, tang)
	curva.bake_interval = .08
	var cotti := curva.get_baked_points()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anelli: Array = []
	var n := cotti.size()
	for i in n:
		var p := cotti[i]
		var avanti := (cotti[mini(i + 1, n - 1)] - cotti[maxi(i - 1, 0)]).normalized()
		var lato := avanti.cross(Vector3.UP)
		if lato.length() < .01:
			lato = avanti.cross(Vector3.RIGHT)
		lato = lato.normalized()
		var su := lato.cross(avanti).normalized()
		var r := lerpf(r0, r1, float(i) / maxf(n - 1, 1))
		var anello: Array[Vector3] = []
		for k in lati:
			var a := TAU * k / lati
			anello.append(p + (lato * cos(a) + su * sin(a)) * r)
		anelli.append(anello)
	for i in n - 1:
		for k in lati:
			var a: Vector3 = anelli[i][k]
			var b: Vector3 = anelli[i][(k + 1) % lati]
			var c: Vector3 = anelli[i + 1][k]
			var d: Vector3 = anelli[i + 1][(k + 1) % lati]
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(b)
			st.add_vertex(b)
			st.add_vertex(c)
			st.add_vertex(d)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi
