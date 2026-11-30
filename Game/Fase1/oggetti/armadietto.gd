extends Node3D
## Armadietto di metallo in cui nascondersi. [E] dentro, [E] (o il tasto usa) fuori.
## Dentro: il giocatore è fermo dietro l'anta chiusa e guarda fuori dalle feritoie vere (l'anta resta ferma:
## la testa gira poco, `giocatore.limite_sguardo`), le creature non lo vedono. Se una creatura che insegue lo ha visto entrare (a vista, entro 4 m), lo raggiunge e
## lo tira fuori: danno e scossa.
##
##   ARMADIETTO.crea(livello, genitore, posizione, yaw_gradi)   (la faccia con l'anta guarda verso yaw)

const EVIDENZA := preload("res://Game/Nucleo/resa/evidenza.gd")
const AVVISO := "LOCKER  ·  [E] Hide inside. Creatures can't find you in there — unless they see you get in."
const LARGO := .62
const ALTO := 1.95
const FONDO := .55
## Le feritoie: dove sono sull'anta (altezza dal fondo) e quante lamelle.
const FERITOIE_DA := 1.4
const FERITOIE_A := 1.82
const LAMELLE := 7
const LARGO_FERITOIE := .41
## Da dentro la testa gira di poco attorno all'anta (radianti).
const SGUARDO_LATO := .38
const SGUARDO_SU := .22
const SGUARDO_GIU := .42

var livello: Node
var dentro := false
var _anta: Node3D
var _strato: CanvasLayer
var _occupato := false
var _rng := RandomNumberGenerator.new()
var _ringhio := 0.0
var _pezzi: Array[MeshInstance3D] = []
var _buio: StandardMaterial3D
var _torcia_accesa := false
## Mostrato una volta per partita: "ci si può nascondere" (vedi `_avviso_vicino`).
static var _avvisato := false
## Durante una caccia l'anta ha il contorno caldo dei raccoglibili: dove nascondersi si vede.
var _evidenziato := false
var _controllo := 0.0


static func crea(liv: Node, genitore: Node3D, p: Vector3, yaw_gradi: float) -> Node3D:
	var a: Node3D = load("res://Game/Fase1/oggetti/armadietto.gd").new()
	a.livello = liv
	a.name = "Armadietto"
	genitore.add_child(a)
	a.global_position = p
	a.rotation.y = deg_to_rad(yaw_gradi)
	a._costruisci()
	return a


func _costruisci() -> void:
	_rng.randomize()
	var lamiera := StandardMaterial3D.new()
	lamiera.albedo_color = Color("#5c6560")
	lamiera.metallic = .6
	lamiera.roughness = .55
	var scuro := StandardMaterial3D.new()
	scuro.albedo_color = Color("#0b0c0c")
	scuro.roughness = 1.0
	# Fondo, fianchi, tetto e base (aperto davanti): l'anta è a +Z locale.
	for pezzo in [[Vector3(0, ALTO * .5, -FONDO * .5 + .015), Vector3(LARGO, ALTO, .03)],
			[Vector3(-LARGO * .5 + .015, ALTO * .5, 0), Vector3(.03, ALTO, FONDO)],
			[Vector3(LARGO * .5 - .015, ALTO * .5, 0), Vector3(.03, ALTO, FONDO)],
			[Vector3(0, ALTO - .015, 0), Vector3(LARGO, .03, FONDO)],
			[Vector3(0, .04, 0), Vector3(LARGO, .08, FONDO)]]:
		_scatola(self, pezzo[0], pezzo[1], lamiera)
	# Collisione piena (il giocatore dentro non si muove: niente urti).
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(LARGO, ALTO, FONDO)
	forma.shape = bs
	forma.position = Vector3(0, ALTO * .5, 0)
	corpo.add_child(forma)
	add_child(corpo)
	# Anta incernierata a sinistra con le feritoie vere in alto: lamelle inclinate (il bordo fuori più
	# basso), da dentro si vede fuori tra l'una e l'altra.
	_anta = Node3D.new()
	_anta.position = Vector3(-LARGO * .5, 0, FONDO * .5)
	add_child(_anta)
	var w := LARGO - .01
	var x0 := (w - LARGO_FERITOIE) * .5
	var x1 := x0 + LARGO_FERITOIE
	_scatola(_anta, Vector3(w * .5, (.01 + FERITOIE_DA) * .5, 0), Vector3(w, FERITOIE_DA - .01, .02), lamiera)
	_scatola(_anta, Vector3(w * .5, (FERITOIE_A + ALTO - .01) * .5, 0), Vector3(w, ALTO - .01 - FERITOIE_A, .02), lamiera)
	var alto_f := FERITOIE_A - FERITOIE_DA
	_scatola(_anta, Vector3(x0 * .5, FERITOIE_DA + alto_f * .5, 0), Vector3(x0, alto_f, .02), lamiera)
	_scatola(_anta, Vector3((x1 + w) * .5, FERITOIE_DA + alto_f * .5, 0), Vector3(w - x1, alto_f, .02), lamiera)
	var passo := alto_f / LAMELLE
	for k in LAMELLE:
		var lamella := _scatola(_anta, Vector3(w * .5, FERITOIE_DA + passo * (k + .5), 0), Vector3(LARGO_FERITOIE, .006, .048), lamiera)
		lamella.rotation.x = deg_to_rad(32.0)
	_scatola(_anta, Vector3(LARGO - .08, 1.05, .02), Vector3(.025, .12, .02), scuro)
	_pezzi.assign(find_children("*", "MeshInstance3D", true, false))
	# Da dentro tutto è nell'ombra: l'interno senza luci (le lampade senza ombre lo illuminerebbero).
	_buio = StandardMaterial3D.new()
	_buio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_buio.albedo_color = Color("#070807")
	livello.usabile(global_position + global_basis * Vector3(0, 1.1, FONDO * .5 + .3), Vector3(.7, 1.2, .5), -1,
			func() -> String: return "" if dentro else "[E] Hide in the locker", _entra)


func _scatola(genitore: Node3D, p: Vector3, d: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = d
	mi.mesh = b
	mi.material_override = m
	mi.position = p
	genitore.add_child(mi)
	return mi


func _entra() -> void:
	if dentro or _occupato:
		return
	_occupato = true
	var g: CharacterBody3D = livello.giocatore
	g.visto_nascondersi = _qualcuno_mi_vede(g)
	_suona("porta_maniglia")
	var tw := create_tween()
	tw.tween_property(_anta, "rotation:y", deg_to_rad(-100), .25)
	await livello.hud_vita.nero(.25)
	dentro = true
	_avvisato = true
	g.nascosto = true
	g.velocity = Vector3.ZERO
	g.set_physics_process(false)
	g.accovacciato_fisso = false
	g.altezza_occhio = g.ALTEZZA
	g.occhio.position.y = g.ALTEZZA
	g.global_position = global_position + global_basis * Vector3(0, 0, -.04)
	# Si guarda l'anta (+Z dell'armadietto): la camera guarda verso -Z del giocatore.
	g.rotation.y = rotation.y + PI
	g.occhio.rotation.x = -.06
	g.limite_sguardo = {"yaw": g.rotation.y, "lato": SGUARDO_LATO, "su": SGUARDO_SU, "giu": SGUARDO_GIU}
	_torcia_accesa = g.torcia.visible
	g.torcia.visible = false
	if g.arma:
		g.arma.hide()
	_anta.rotation.y = 0.0
	_evidenzia(false)
	for mi in _pezzi:
		mi.set_meta("materiale", mi.material_override)
		mi.material_override = _buio
	_mostra_feritoie(true)
	_suona("porta_chiudi")
	livello.hud_vita.dissolvi_da_nero(.35)
	_occupato = false


func esci(forzato := false) -> void:
	if not dentro or _occupato:
		return
	_occupato = true
	var g: CharacterBody3D = livello.giocatore
	_mostra_feritoie(false)
	for mi in _pezzi:
		mi.material_override = mi.get_meta("materiale", mi.material_override)
	g.limite_sguardo = {}
	g.torcia.visible = _torcia_accesa and g.torcia_disponibile
	_suona("porta_sbatti" if forzato else "porta_apri")
	var tw := create_tween()
	tw.tween_property(_anta, "rotation:y", deg_to_rad(-110 if forzato else -95), .15 if forzato else .3)
	tw.tween_property(_anta, "rotation:y", 0.0, .5).set_delay(.6)
	g.global_position = global_position + global_basis * Vector3(0, 0, FONDO * .5 + .55)
	g.set_physics_process(true)
	g.nascosto = false
	g.visto_nascondersi = false
	if g.arma:
		g.arma.show()
	dentro = false
	_occupato = false


func _unhandled_input(event: InputEvent) -> void:
	if dentro and not _occupato and event.is_action_pressed("g_usa"):
		get_viewport().set_input_as_handled()
		esci()


func _process(dt: float) -> void:
	if not dentro:
		_fuori(dt)
		return
	var vicina := INF
	var chi: Node3D = null
	for m in _creature():
		var d := global_position.distance_to(m.global_position)
		if d < vicina:
			vicina = d
			chi = m
	var g: CharacterBody3D = livello.giocatore
	# Vista entrare: la creatura arriva e lo tira fuori.
	if g.visto_nascondersi and chi and vicina < 1.6:
		esci(true)
		livello.vita.ferisci(chi.danno * 1.4, chi.global_position + Vector3(0, 1.2, 0))
		g.scuoti(.9)
		return
	# Una creatura che cerca qui davanti: ringhia, annusa. Si trattiene il fiato.
	_ringhio -= dt
	if chi and vicina < 3.0 and _ringhio <= 0.0:
		_ringhio = _rng.randf_range(2.0, 3.5)
		_suona("mostro_ringhio", chi.global_position + Vector3(0, 1.0, 0))


## Da fuori: la prima volta che ci si passa accanto lo si dice; durante una caccia l'anta si accende.
func _fuori(dt: float) -> void:
	_controllo -= dt
	if _controllo > 0.0:
		return
	_controllo = .25
	var g: CharacterBody3D = livello.giocatore
	if g == null or not livello.attivo:
		return
	var d := global_position.distance_to(g.global_position)
	if not _avvisato and d < 3.2 and absf(global_position.y - g.global_position.y) < 1.5:
		_avvisato = true
		livello.hud.messaggio(AVVISO, 6.5)
	var caccia := false
	if d < 16.0 and absf(global_position.y - g.global_position.y) < 2.0:
		for m in _creature():
			if m.stato in [m.ALLERTA, m.INSEGUE, m.ATTACCA] and m.global_position.distance_to(g.global_position) < 22.0:
				caccia = true
				break
	_evidenzia(caccia)


func _evidenzia(si: bool) -> void:
	if si == _evidenziato:
		return
	_evidenziato = si
	if si:
		EVIDENZA.applica(_anta, .6)
	else:
		for mi in _anta.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = null


func _creature() -> Array:
	var tutte: Array = []
	for s in [livello.get("scontro"), livello.get("laboratorio"), livello.get("discesa")]:
		if s == null or s.get("mostri") == null:
			continue
		for m in (s.mostri as Dictionary).values():
			if is_instance_valid(m) and m.visible and m.e_viva() and m.process_mode != Node.PROCESS_MODE_DISABLED:
				tutte.append(m)
	return tutte


func _qualcuno_mi_vede(g: Node3D) -> bool:
	for m in _creature():
		if m.stato in [m.ALLERTA, m.INSEGUE, m.ATTACCA] and m.global_position.distance_to(g.global_position) < 4.0:
			var q := PhysicsRayQueryParameters3D.create(m.global_position + Vector3(0, 1.0, 0), g.global_position + Vector3(0, 1.4, 0), 1)
			q.exclude = [g.get_rid()]
			if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				return true
	return false


## Da dentro: le feritoie sono quelle vere dell'anta (3D). A schermo solo il tasto per uscire e
## un'ombra leggera ai bordi, il fiato trattenuto.
func _mostra_feritoie(si: bool) -> void:
	if si:
		_strato = CanvasLayer.new()
		_strato.layer = 2
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = UV - 0.5;
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.28, 0.75, length(d * vec2(1.25, 1.0))) * 0.75);
}"""
		m.shader = sh
		r.material = m
		_strato.add_child(r)
		var aiuto := Label.new()
		aiuto.text = "[E] Get out"
		aiuto.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		aiuto.position.y -= 70
		aiuto.add_theme_color_override("font_color", Color(.8, .8, .75, .7))
		_strato.add_child(aiuto)
		add_child(_strato)
	elif _strato:
		_strato.queue_free()
		_strato = null


func _suona(nome: String, p: Variant = null) -> void:
	if livello.suoni:
		livello.suoni.suona(nome, global_position + Vector3(0, 1.0, 0) if p == null else p)
