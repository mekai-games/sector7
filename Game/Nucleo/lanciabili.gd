extends Node3D
## Bottiglie e mattoni: si raccolgono (E) e si lanciano (G: tenendolo premuto si vede la traiettoria,
## lasciandolo parte il lancio). Dove cadono fanno rumore e le creature vanno a vedere lì
## (livello.rumore → mostro.senti_rumore): è il modo di spostarle da un corridoio o da un nascondiglio.
##   bottiglia  si rompe al primo urto forte: rumore che si sente a 18 m, schegge e cocci a terra; finita
##   mattone    cade con un tonfo (13 m), rimbalza, resta dove si ferma e si può riprendere
##   molotov    la bottiglia in mano diventa una molotov al banco di fortuna (banco.gd): straccio acceso, dove
##              si spacca la pozza di alcol brucia per sette secondi (fuoco.gd)
## Presi addosso stordiscono la creatura per un attimo (mostro.stordisci), come il calcio della pistola.
## Se ne porta uno alla volta: prenderne un altro li scambia (quello in mano resta al posto del nuovo).
##
##   lanciabili.metti("mattone", p, radice_del_piano, giro, [punti di riserva])   durante la costruzione
##   await lanciabili.posa_tutti()                                                 a geometria pronta
## Stato in livello.stato["lanciabili"] (copiato dai checkpoint): {"mano", "mano_id", "via": [id],
## "posti": {id: Transform3D}}. Alla ripartenza bottiglie e mattoni tornano dov'erano allora.

const BASE := preload("res://Game/Nucleo/livello_base.gd")
const BOTTIGLIE := "res://ThirdParty/PolyHaven/wine_bottles_01/wine_bottles_01.gltf"
const L_NEMICI := 512
const L_PORTE := 1024
const TIPI := {
	"bottiglia": {"nome": "bottle", "rumore": 18.0, "velocita": 13.5, "massa": .8, "forza": .75, "danno": 6.0,
			"rimbalzo": .1},
	"mattone": {"nome": "brick", "rumore": 13.0, "velocita": 11.5, "massa": 2.3, "forza": 1.0, "danno": 12.0,
			"rimbalzo": .22},
	"molotov": {"nome": "molotov", "rumore": 20.0, "velocita": 13.0, "massa": .9, "forza": .75, "danno": 8.0,
			"rimbalzo": .05},
}
const FUOCO := preload("res://Game/Nucleo/fuoco.gd")
const FISICA := preload("res://Game/Nucleo/fisica_oggetti.gd")
const CORPO := preload("res://Game/Nucleo/corpo_oggetto.gd")
const EVIDENZA := preload("res://Game/Nucleo/resa/evidenza.gd")
## Sotto questa velocità (m/s) all'urto la bottiglia non si rompe e il mattone non fa rumore.
const URTO_FORTE := 3.0
## Il lancio parte dalla mano sinistra (la destra tiene la pistola), poco sotto e davanti all'occhio.
const MANO := Vector3(-.2, -.16, -.4)
const PASSO_ARCO := .03

var livello: Node
## id -> {tipo, nodo, area, inizio: Transform3D, ep, riserva: Array[Vector3], posato}
var oggetti := {}
var mano := ""
var mano_id := -1
var via: Array = []
var posti := {}
## Epoca degli oggetti rimessi nel mondo (lanciati, scambiati): id → epoca. Va nei checkpoint con `posti`.
var epoche := {}
var mirando := false
var _prossimo := 0
var _voli: Array = []
var _cocci: Array[Node3D] = []
var _arco: MultiMeshInstance3D
var _segno: MeshInstance3D
var _mesh_bottiglie: Array = []
var _mesh_mattone: ArrayMesh
var _mat_mattone: StandardMaterial3D
var _mat_vetro: StandardMaterial3D
var _spiegati := {}
var _gravita := 9.8


func _ready() -> void:
	add_to_group("pulizia_checkpoint")
	_gravita = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	_arco = MultiMeshInstance3D.new()
	_arco.name = "Traiettoria"
	_arco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var punto := SphereMesh.new()
	punto.radius = .022
	punto.height = .044
	punto.radial_segments = 6
	punto.rings = 3
	mm.mesh = punto
	mm.instance_count = 90
	mm.visible_instance_count = 0
	_arco.multimesh = mm
	var segno_mat := StandardMaterial3D.new()
	segno_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	segno_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	segno_mat.albedo_color = Color(.93, .9, .8, .62)
	segno_mat.no_depth_test = false
	punto.material = segno_mat
	add_child(_arco)
	_segno = MeshInstance3D.new()
	var anello := TorusMesh.new()
	anello.inner_radius = .1
	anello.outer_radius = .13
	anello.rings = 16
	anello.ring_segments = 4
	anello.material = segno_mat
	_segno.mesh = anello
	_segno.scale = Vector3(1, .15, 1)
	_segno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_segno.hide()
	add_child(_segno)


# --- Oggetti nel mondo --------------------------------------------------------------------------

## Mette una bottiglia o un mattone a `p` (centro della base), sotto `genitore` (la radice del piano: si
## nasconde con lui). `riserva`: altri punti vicini da provare se `p` risulta dentro un muro o un mobile.
## Torna l'id. La posa vera (sul pavimento o sul piano del tavolo) la fa `posa_tutti`.
func metti(tipo: String, p: Vector3, genitore: Node = null, giro := 0.0, riserva: Array = [],
		ep := BASE.COMUNE, caduta := .9) -> int:
	var id := _prossimo
	_prossimo += 1
	var nodo := Node3D.new()
	nodo.name = "%s_%d" % [tipo, id]
	nodo.add_child(_modello(tipo, id))
	(genitore if genitore else self).add_child(nodo)
	nodo.global_position = p + Vector3(0, _mezza_altezza(tipo), 0)
	nodo.rotation.y = giro
	if tipo == "bottiglia" and id % 5 == 3:
		# Qualcuna è rovesciata su un fianco.
		nodo.rotation = Vector3(0, giro, PI * .5)
	livello._strato(nodo, ep)
	EVIDENZA.applica(nodo, .7)
	var area: Area3D = livello.usabile(p + Vector3(0, .2, 0), Vector3(.45, .45, .45), ep,
			_testo.bind(id), _prendi.bind(id))
	oggetti[id] = {"id": id, "tipo": tipo, "nodo": nodo, "area": area, "inizio": nodo.global_transform, "ep": ep, "ep_inizio": ep,
			"riserva": riserva, "posato": false, "caduta": caduta}
	return id


## Come `metti`, su uno di otto punti in cerchio a `raggio` dal centro (il primo libero vince).
func semina(tipo: String, centro: Vector3, raggio: float, genitore: Node = null, ep := BASE.COMUNE) -> int:
	var punti: Array = []
	var giro0 := absf(centro.x * 1.7 + centro.z * .9)
	for i in 8:
		var a := giro0 + TAU * i / 8.0
		punti.append(centro + Vector3(cos(a), 0, sin(a)) * raggio * (1.0 if i % 2 == 0 else .75))
	var primo: Vector3 = punti.pop_front()
	return metti(tipo, primo, genitore, giro0, punti, ep)


## Posa tutto ciò che è stato messo: un raggio verso il basso trova il pavimento o il piano del mobile.
## Chi è dentro un muro o un mobile prova i punti di riserva.
func posa_tutti() -> void:
	await get_tree().physics_frame
	var spazio := get_world_3d().direct_space_state
	var senza_posto := 0
	var togli: Array = []
	for id in oggetti:
		var o: Dictionary = oggetti[id]
		if o.posato or not is_instance_valid(o.nodo):
			continue
		o.posato = true
		var nodo: Node3D = o.nodo
		var mezza := _mezza_altezza(o.tipo) if absf(nodo.rotation.z) < .1 else .04
		var base := nodo.global_position - Vector3(0, _mezza_altezza(o.tipo), 0)
		var trovato := false
		var punti: Array = [base]
		punti.append_array(o.riserva)
		# Sul tavolo: se sotto non c'è un piano vicino (mobile senza collisione) l'oggetto si toglie.
		for p: Vector3 in punti:
			var suolo: Variant = _suolo(spazio, p, o.ep)
			if suolo == null or p.y - suolo > o.caduta:
				continue
			nodo.global_position = Vector3(p.x, suolo + mezza, p.z)
			# Il fondo vero del modello sul piano: le bottiglie non sono tutte alte uguali (prima le più basse
			# restavano sospese di qualche centimetro).
			nodo.global_position.y += suolo - _fondo(nodo)
			trovato = true
			break
		o.inizio = nodo.global_transform
		(o.area as Area3D).global_position = nodo.global_position + Vector3(0, .1, 0)
		# Posato su un piano vero: da qui ha la gravità e si sposta camminandoci contro. Sul piano di un mobile
		# senza collisione resta fermo (cadrebbe attraverso il mobile).
		if trovato:
			_fisico(o)
		if not trovato:
			senza_posto += 1
			# Senza un piano vero sotto (dentro un crollo, un mobile senza collisione, la scatola di un lavello
			# che arriva al rubinetto): via. Prima sul "tavolo" restava dov'era, a volte sospeso a mezz'aria.
			togli.append(id)
	for id in togli:
		var o: Dictionary = oggetti[id]
		livello.usabili.erase(o.area)
		(o.area as Node).queue_free()
		(o.nodo as Node).queue_free()
		oggetti.erase(id)
	if "--conta_lanciabili" in OS.get_cmdline_user_args():
		print("LANCIABILI %d (senza posto libero: %d)" % [oggetti.size(), senza_posto])
	_applica_stato()


## Quota della superficie sotto `p` se lì c'è posto per l'oggetto (niente muri né mobili attorno).
func _suolo(spazio: PhysicsDirectSpaceState3D, p: Vector3, ep: int) -> Variant:
	var maschera := _maschera(ep)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, .45, 0), p + Vector3(0, -.9, 0), maschera)
	var colpo := spazio.intersect_ray(q)
	if colpo.is_empty() or colpo.normal.y < .7:
		return null
	var sfera := SphereShape3D.new()
	sfera.radius = .09
	var forma := PhysicsShapeQueryParameters3D.new()
	forma.shape = sfera
	forma.collision_mask = maschera | L_PORTE
	forma.transform = Transform3D(Basis(), colpo.position + Vector3(0, .14, 0))
	if not spazio.intersect_shape(forma, 1).is_empty():
		return null
	return colpo.position.y


func _maschera(ep: int) -> int:
	if ep == BASE.COMUNE:
		return BASE.L_COMUNE | BASE.L_EPOCA[livello.epoca]
	return BASE.L_COMUNE | BASE.L_EPOCA[ep]


func _testo(id: int) -> String:
	if id in via or mano == "molotov":
		return ""
	var nome: String = TIPI[oggetti[id].tipo].nome
	return ("[E] Take the %s" % nome) if mano == "" else ("[E] Swap for the %s" % nome)


func _prendi(id: int) -> void:
	if id in via:
		return
	var o: Dictionary = oggetti[id]
	var nodo: Node3D = o.nodo
	# Mani piene: quello che si ha resta qui, al posto del nuovo.
	if mano != "" and oggetti.has(mano_id):
		var vecchio: Dictionary = oggetti[mano_id]
		var dove := nodo.global_transform
		if vecchio.tipo != o.tipo:
			dove.origin.y += _mezza_altezza(vecchio.tipo) - _mezza_altezza(o.tipo)
		_rimetti(mano_id, dove, o.ep)
	via.append(id)
	posti.erase(id)
	_presente(o, false)
	mano = o.tipo
	mano_id = id
	if livello.suoni:
		livello.suoni.suona("raccogli")
	if not _spiegati.has(mano):
		_spiegati[mano] = true
		livello.messaggio("A %s.  Hold [G] to aim, release to throw. The noise draws them." % TIPI[mano].nome)
	_aggiorna()


## Il banco di fortuna trasforma quello che si ha in mano (la bottiglia vuota in una molotov).
func trasforma_in_mano(tipo: String) -> void:
	if mano == "":
		return
	mano = tipo
	_aggiorna()


## Rimette l'oggetto `id` nel mondo a `dove` (scambio o mattone che si è fermato).
func _rimetti(id: int, dove: Transform3D, ep: int) -> void:
	var o: Dictionary = oggetti[id]
	via.erase(id)
	posti[id] = dove
	epoche[id] = ep
	if o.ep != ep:
		o.ep = ep
		livello._strato(o.nodo, ep)
		livello.usabili[o.area].epoca = ep
		(o.area as Area3D).collision_layer = BASE.L_USABILE if ep == BASE.COMUNE else (64 << ep)
	_sposta(o, dove)
	_presente(o, true)
	(o.area as Area3D).global_position = dove.origin + Vector3(0, .1, 0)


## Un corpo rigido attorno all'oggetto posato (Game/Nucleo/corpo_oggetto.gd), sugli strati degli oggetti da
## raccogliere della sua epoca (Game/Nucleo/fisica_oggetti.gd): lo tocca solo il giocatore.
func _fisico(o: Dictionary) -> void:
	var nodo: Node3D = o.nodo
	var genitore := nodo.get_parent()
	if genitore == null or o.has("corpo"):
		return
	var locale: AABB = livello.aabb_locale(nodo)
	var corpo: RigidBody3D = CORPO.new()
	corpo.name = "Fisico"
	corpo.mass = 1.3 if o.tipo == "mattone" else .45
	corpo.continuous_cd = true
	corpo.can_sleep = true
	corpo.linear_damp = .5
	corpo.angular_damp = 2.5
	var attrito := PhysicsMaterial.new()
	attrito.friction = .9
	attrito.bounce = .05
	corpo.physics_material_override = attrito
	genitore.add_child(corpo)
	corpo.global_transform = nodo.global_transform
	nodo.reparent(corpo)
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(locale.size.x, .05), maxf(locale.size.y, .05), maxf(locale.size.z, .05))
	forma.shape = box
	forma.position = locale.get_center()
	corpo.add_child(forma)
	(o.area as Node).reparent(corpo)
	o.corpo = corpo
	_strati_corpo(o)
	corpo.partenza = corpo.global_transform
	# Posato con qualche centimetro d'aria sotto: si assesta. Il suo posto (checkpoint) è dove si ferma.
	corpo.create_tween().tween_callback(func() -> void:
		if not o.id in via and not posti.has(o.id) and is_instance_valid(corpo):
			o.inizio = corpo.global_transform
			corpo.partenza = corpo.global_transform).set_delay(1.5)


func _strati_corpo(o: Dictionary) -> void:
	var corpo: RigidBody3D = o.get("corpo")
	if corpo == null:
		return
	var ep: int = o.ep
	var pavimenti: int = BASE.L_COMUNE
	if ep < 0:
		pavimenti |= int(BASE.L_EPOCA[0]) | int(BASE.L_EPOCA[1])
	else:
		pavimenti |= int(BASE.L_EPOCA[ep])
	corpo.collision_layer = FISICA.strato(ep) if (o.nodo as Node3D).visible else 0
	corpo.collision_mask = pavimenti | FISICA.strato(ep)


## Sposta l'oggetto (il suo corpo, se ce l'ha) e lo ferma lì.
func _sposta(o: Dictionary, dove: Transform3D) -> void:
	var corpo: RigidBody3D = o.get("corpo")
	if corpo == null:
		(o.nodo as Node3D).global_transform = dove
		return
	corpo.global_transform = dove
	corpo.linear_velocity = Vector3.ZERO
	corpo.angular_velocity = Vector3.ZERO
	corpo.partenza = dove


## Nel mondo o no (preso, in mano): senza corpo che urti né cada quando non c'è.
func _presente(o: Dictionary, si: bool) -> void:
	(o.nodo as Node3D).visible = si
	var corpo: RigidBody3D = o.get("corpo")
	if corpo == null:
		return
	if si:
		# Prima gli strati (il pavimento sotto), poi la gravità: se no per un fotogramma cade senza vedere il
		# piano e ci entra dentro.
		_strati_corpo(o)
		corpo.linear_velocity = Vector3.ZERO
		corpo.angular_velocity = Vector3.ZERO
		corpo.set_deferred("freeze", false)
	else:
		corpo.set_deferred("freeze", true)
		corpo.set_deferred("collision_layer", 0)
		corpo.set_deferred("collision_mask", 0)


func _aggiorna() -> void:
	livello.stato["lanciabili"] = {"mano": mano, "mano_id": mano_id, "via": via.duplicate(),
			"posti": posti.duplicate(), "epoche": epoche.duplicate()}
	if livello.hud_vita and livello.hud_vita.has_method("imposta_lanciabile"):
		livello.hud_vita.imposta_lanciabile("" if mano == "" else TIPI[mano].nome.to_upper())


## Stato da livello.stato (checkpoint): chi è in mano, chi non c'è più, chi è stato spostato.
func _applica_stato() -> void:
	var dati: Dictionary = livello.stato.get("lanciabili", {})
	mano = dati.get("mano", "")
	mano_id = dati.get("mano_id", -1)
	via = (dati.get("via", []) as Array).duplicate()
	posti = (dati.get("posti", {}) as Dictionary).duplicate()
	epoche = (dati.get("epoche", {}) as Dictionary).duplicate()
	for id in oggetti:
		var o: Dictionary = oggetti[id]
		if not is_instance_valid(o.nodo):
			continue
		# L'epoca in cui era stato rimesso (lanciato nel Dopo resta nel Dopo).
		var ep: int = int(epoche.get(id, o.get("ep_inizio", o.ep)))
		if ep != o.ep:
			o.ep = ep
			livello._strato(o.nodo, ep)
			if livello.usabili.has(o.area):
				livello.usabili[o.area].epoca = ep
			(o.area as Area3D).collision_layer = BASE.L_USABILE if ep == BASE.COMUNE else (64 << ep)
			_strati_corpo(o)
		_sposta(o, posti.get(id, o.inizio))
		_presente(o, not id in via)
		(o.area as Area3D).global_position = (o.nodo as Node3D).global_position + Vector3(0, .1, 0)
	_aggiorna()


## Ripartenza dal checkpoint: via ciò che è in volo e i cocci, tutto torna come allora.
func pulisci_checkpoint() -> void:
	mirando = false
	_mostra_arco(false)
	for v in _voli:
		if is_instance_valid(v.corpo):
			v.corpo.queue_free()
	_voli.clear()
	for c in _cocci:
		if is_instance_valid(c):
			c.queue_free()
	_cocci.clear()
	_applica_stato()


# --- Lancio -----------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action("g_lancia") or event.is_echo():
		return
	if event.is_pressed():
		if _puo_lanciare() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			mirando = true
	elif mirando:
		mirando = false
		_mostra_arco(false)
		if _puo_lanciare():
			lancia()


func _puo_lanciare() -> bool:
	var g: Node = livello.giocatore
	return mano != "" and livello.attivo and g != null and not g.in_cambio and not g.preparo_cambio \
			and not g.nascosto and not g.get("_caduto")


## Punto di partenza e velocità del lancio, dalla mano sinistra verso il centro dello schermo.
func _partenza() -> Array:
	var g: Node = livello.giocatore
	var occhio: Camera3D = g.occhio
	var dir := -occhio.global_basis.z
	var da := occhio.global_transform * MANO
	# La mano non passa nei muri: se lì davanti c'è una parete si lancia da poco davanti all'occhio.
	var q := PhysicsRayQueryParameters3D.create(occhio.global_position, da, _maschera_volo(), [g.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		da = occhio.global_position + dir * .12
	var v: Vector3 = dir * TIPI[mano].velocita + Vector3.UP * 1.8
	v += Vector3(g.velocity.x, 0, g.velocity.z) * .5
	return [da, v]


func _maschera_volo() -> int:
	return BASE.L_COMUNE | BASE.L_EPOCA[livello.epoca] | L_PORTE | L_NEMICI


func lancia() -> void:
	if mano == "":
		return
	var partenza := _partenza()
	var tipo := mano
	var id := mano_id
	mano = ""
	mano_id = -1
	var corpo := RigidBody3D.new()
	corpo.name = "InVolo"
	corpo.mass = TIPI[tipo].massa
	corpo.collision_layer = 0
	corpo.collision_mask = _maschera_volo()
	corpo.continuous_cd = true
	corpo.contact_monitor = true
	corpo.max_contacts_reported = 4
	corpo.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	corpo.linear_damp = 0.0
	corpo.angular_damp = .6
	var fisica := PhysicsMaterial.new()
	fisica.bounce = TIPI[tipo].rimbalzo
	fisica.friction = .85
	corpo.physics_material_override = fisica
	var forma := CollisionShape3D.new()
	if tipo in ["bottiglia", "molotov"]:
		var cil := CylinderShape3D.new()
		cil.radius = .04
		cil.height = .3
		forma.shape = cil
	else:
		var scatola := BoxShape3D.new()
		scatola.size = Vector3(.215, .065, .102)
		forma.shape = scatola
	corpo.add_child(forma)
	corpo.add_child(_modello(tipo, id))
	add_child(corpo)
	var occhio: Camera3D = livello.giocatore.occhio
	corpo.global_transform = Transform3D(occhio.global_basis, partenza[0])
	corpo.linear_velocity = partenza[1]
	# Gira su se stessa in avanti (la bottiglia di punta, il mattone di piatto), con un po' di caso.
	corpo.angular_velocity = occhio.global_basis.x * randf_range(-11.0, -7.0) + Vector3(randf_range(-2, 2), randf_range(-2, 2), 0)
	var volo := {"corpo": corpo, "id": id, "tipo": tipo, "v": corpo.linear_velocity, "eta": 0.0, "fermo": 0.0,
			"rumore": false, "colpita": false, "suono": 0.0, "y0": partenza[0].y}
	_voli.append(volo)
	corpo.body_entered.connect(_urto.bind(volo))
	if livello.suoni:
		livello.suoni.suona("lancio", partenza[0])
	var arma: Node = livello.giocatore.arma
	if arma and arma.has_method("gesto_lancio"):
		arma.gesto_lancio()
	_aggiorna()


func _physics_process(dt: float) -> void:
	for i in range(_voli.size() - 1, -1, -1):
		var v: Dictionary = _voli[i]
		var corpo: RigidBody3D = v.corpo
		if not is_instance_valid(corpo):
			_voli.remove_at(i)
			continue
		v.eta += dt
		v.suono = maxf(v.suono - dt, 0.0)
		v.v = corpo.linear_velocity
		if corpo.global_position.y < v.y0 - 40.0:
			# Caduto nel vuoto (pozzo, facciata): perso.
			corpo.queue_free()
			_voli.remove_at(i)
			continue
		if v.eta > .25 and corpo.linear_velocity.length() < .18 and corpo.angular_velocity.length() < 1.0:
			v.fermo += dt
		else:
			v.fermo = 0.0
		if v.fermo > .3 or v.eta > 8.0:
			if v.tipo == "molotov":
				_incendia(v)
				continue
			_deposita(v)
			_voli.remove_at(i)
	if mirando:
		if not Input.is_action_pressed("g_lancia") or not _puo_lanciare():
			mirando = false
			_mostra_arco(false)
		else:
			_disegna_arco()


## Urto in volo: velocità di prima dell'urto (il segnale arriva a urto già risolto).
func _urto(corpo_colpito: Node, v: Dictionary) -> void:
	var corpo: RigidBody3D = v.corpo
	if not is_instance_valid(corpo) or not _voli.has(v):
		return
	var velocita: Vector3 = v.v
	var forza := velocita.length()
	var dove := corpo.global_position
	var creatura: Node = corpo_colpito.get("creatura") if corpo_colpito else null
	if creatura and not v.colpita and forza > 4.0 and creatura.has_method("stordisci"):
		v.colpita = true
		creatura.stordisci(velocita, TIPI[v.tipo].forza, TIPI[v.tipo].danno)
		if livello.suoni:
			livello.suoni.suona("calcio_colpo", dove)
	if v.tipo == "molotov":
		if forza > 1.5 or v.colpita:
			_incendia(v)
		return
	if v.tipo == "bottiglia":
		if forza > URTO_FORTE or v.colpita:
			_rompi(v)
		return
	if forza < 1.2 or v.suono > 0.0:
		return
	v.suono = .12
	if livello.suoni:
		livello.suoni.suona("mattone_urto", dove, lerpf(-14.0, 0.0, clampf(forza / 9.0, 0.0, 1.0)))
	if not v.rumore and forza > URTO_FORTE:
		v.rumore = true
		livello.rumore(dove, TIPI.mattone.rumore * clampf(forza / 7.0, .6, 1.0))


func _rompi(v: Dictionary) -> void:
	var corpo: RigidBody3D = v.corpo
	var dove := corpo.global_position
	_voli.erase(v)
	corpo.queue_free()
	if livello.suoni:
		livello.suoni.suona("bottiglia_rotta", dove)
	livello.rumore(dove, TIPI.bottiglia.rumore)
	_schegge(dove)


## La molotov si spacca: vetro, vampata e la pozza che brucia (fuoco.gd). Anche ferma senza rompersi.
func _incendia(v: Dictionary) -> void:
	var corpo: RigidBody3D = v.corpo
	if not is_instance_valid(corpo):
		_voli.erase(v)
		return
	var dove := corpo.global_position
	_voli.erase(v)
	corpo.queue_free()
	if livello.suoni:
		livello.suoni.suona("molotov", dove, 2.0)
	_schegge(dove)
	# Il fuoco sta a terra: sotto il punto dell'urto (contro un muro o una creatura, cade giù).
	var spazio := get_world_3d().direct_space_state
	var giu := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(dove + Vector3(0, .3, 0), dove + Vector3(0, -3.0, 0), _maschera_volo()))
	var terra: Vector3 = giu.position if not giu.is_empty() else dove
	FUOCO.accendi(livello, terra)


## Il mattone (o la bottiglia rotolata senza rompersi) si è fermato: torna un oggetto da raccogliere.
func _deposita(v: Dictionary) -> void:
	var corpo: RigidBody3D = v.corpo
	var dove := corpo.global_transform.orthonormalized()
	corpo.queue_free()
	var ep: int = BASE.COMUNE if not livello.get("lanciabili_per_epoca") else livello.epoca
	_rimetti(v.id, dove, ep)
	# Si è fermato a terra: da qui ha la gravità anche se era stato preso da un mobile.
	if oggetti.has(v.id) and not oggetti[v.id].has("corpo"):
		_fisico(oggetti[v.id])
	_aggiorna()


# --- Traiettoria --------------------------------------------------------------------------------

func _mostra_arco(si: bool) -> void:
	if not si:
		_arco.multimesh.visible_instance_count = 0
		_segno.hide()


## Puntini lungo la parabola fino al primo ostacolo, e un cerchio dove cadrà.
func _disegna_arco() -> void:
	var partenza := _partenza()
	var p: Vector3 = partenza[0]
	var v: Vector3 = partenza[1]
	var spazio := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = _maschera_volo()
	q.exclude = [livello.giocatore.get_rid()]
	var mm := _arco.multimesh
	var n := 0
	var arrivo: Dictionary = {}
	for i in 120:
		var dopo := p + v * PASSO_ARCO
		v.y -= _gravita * PASSO_ARCO
		q.from = p
		q.to = dopo
		var colpo := spazio.intersect_ray(q)
		if not colpo.is_empty():
			arrivo = colpo
			break
		p = dopo
		if i % 2 == 1 and i > 3 and n < mm.instance_count:
			mm.set_instance_transform(n, Transform3D(Basis(), p))
			n += 1
	mm.visible_instance_count = n
	if arrivo.is_empty():
		_segno.hide()
		return
	_segno.show()
	var normale: Vector3 = arrivo.normal
	var asse := Vector3.UP.cross(normale)
	var giro := Basis() if asse.length() < .001 else Basis(asse.normalized(), Vector3.UP.angle_to(normale))
	_segno.global_transform = Transform3D(giro * Basis.from_scale(Vector3(1, .15, 1)), arrivo.position + normale * .02)


# --- Preparazione ---------------------------------------------------------------------------------

## Bottiglia, mattone, schegge e traiettoria disegnati per qualche fotogramma al caricamento, davanti alla
## camera (schermo ancora nero): la scheda video li compila lì e non al primo lancio (scatto).
func riscalda() -> void:
	await get_tree().process_frame
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var davanti := cam.global_position - cam.global_basis.z * 1.6
	var nodi: Array[Node] = []
	for tipo in TIPI:
		var m := _modello(tipo, 0)
		add_child(m)
		m.global_position = davanti
		nodi.append(m)
	var cocci_prima := _cocci.size()
	_schegge(davanti)
	_arco.multimesh.set_instance_transform(0, Transform3D(Basis(), davanti))
	_arco.multimesh.visible_instance_count = 1
	_segno.global_position = davanti
	_segno.show()
	for k in 3:
		await RenderingServer.frame_post_draw
	_mostra_arco(false)
	for n in nodi:
		n.queue_free()
	while _cocci.size() > cocci_prima:
		var c: Node3D = _cocci.pop_back()
		if is_instance_valid(c):
			c.queue_free()


# --- Modelli ------------------------------------------------------------------------------------

## La quota più bassa del modello (nel mondo), dagli otto spigoli della sua scatola.
func _fondo(nodo: Node3D) -> float:
	var box: AABB = livello.aabb_locale(nodo)
	var minimo := INF
	for i in 8:
		minimo = minf(minimo, (nodo.global_transform * box.get_endpoint(i)).y)
	return minimo


func _mezza_altezza(tipo: String) -> float:
	return .165 if tipo in ["bottiglia", "molotov"] else .0325


## Il modello centrato sull'origine: una delle quattro bottiglie Poly Haven (vuote, vetro sporco) o il
## mattone.
func _modello(tipo: String, id: int) -> Node3D:
	if tipo == "mattone":
		var mi := MeshInstance3D.new()
		mi.mesh = _mattone()
		mi.material_override = _mat_mattone
		mi.name = "Modello"
		return mi
	if _mesh_bottiglie.is_empty():
		_prepara_bottiglie()
	var voce: Array = _mesh_bottiglie[id % _mesh_bottiglie.size()]
	var b := MeshInstance3D.new()
	b.name = "Modello"
	b.mesh = voce[0]
	b.transform = voce[1]
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var holder := Node3D.new()
	holder.add_child(b)
	if tipo == "molotov":
		_straccio_acceso(holder)
	return holder


## Lo straccio infilato nel collo della molotov, acceso: un po' di stoffa, una fiamma piccola e la sua luce.
func _straccio_acceso(holder: Node3D) -> void:
	var stoffa := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = .5
	s.height = 1.0
	s.radial_segments = 8
	s.rings = 4
	stoffa.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.42, .38, .32)
	m.roughness = 1.0
	stoffa.material_override = m
	stoffa.scale = Vector3(.045, .09, .045)
	stoffa.position = Vector3(0, .19, 0)
	holder.add_child(stoffa)
	var fiamma := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(.09, .14)
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mf.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var g := Gradient.new()
	g.set_color(0, Color(1, .85, .4, 1))
	g.set_color(1, Color(1, .35, .05, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(.5, .75)
	t.fill_to = Vector2(.5, .05)
	mf.albedo_texture = t
	q.material = mf
	fiamma.mesh = q
	fiamma.position = Vector3(0, .27, 0)
	holder.add_child(fiamma)
	var luce := OmniLight3D.new()
	luce.light_color = Color("#ff9a48")
	luce.light_energy = 1.4
	luce.omni_range = 3.0
	luce.position = Vector3(0, .28, 0)
	holder.add_child(luce)


func _prepara_bottiglie() -> void:
	var scena: Node3D = (load(BOTTIGLIE) as PackedScene).instantiate()
	_mat_vetro = null
	for nodo in scena.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		var nuova := ArrayMesh.new()
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var nome := m.resource_name if m else ""
			# Vuote: via il vino.
			if "wine_red" in nome or "wine_clear" in nome or "wine_light" in nome:
				continue
			nuova.add_surface_from_arrays(mi.mesh.surface_get_primitive_type(i), mi.mesh.surface_get_arrays(i))
			nuova.surface_set_material(nuova.get_surface_count() - 1, _vetro(m) if "glass" in nome else m)
		# La scena non è nell'albero: la trasformazione rispetto alla radice si compone a mano.
		var xf := mi.transform
		var su := mi.get_parent()
		while su != scena and su is Node3D:
			xf = (su as Node3D).transform * xf
			su = su.get_parent()
		var box := xf * nuova.get_aabb()
		xf.origin -= box.get_center()
		_mesh_bottiglie.append([nuova, xf])
	scena.free()


## Vetro della bottiglia: il colore del modello, trasparente e lucido, opacizzato dalla polvere.
func _vetro(originale: Material) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var colore := Color(.5, .6, .5)
	if originale is BaseMaterial3D:
		colore = (originale as BaseMaterial3D).albedo_color
	m.albedo_color = Color(colore.r * .55, colore.g * .55, colore.b * .55, .68)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.roughness = .22
	m.metallic_specular = .8
	if _mat_vetro == null:
		_mat_vetro = m
	return m


## Mattone pieno 21,5 × 6,5 × 10,2 cm, spigoli scheggiati, argilla rossa macchiata.
func _mattone() -> ArrayMesh:
	if _mesh_mattone:
		return _mesh_mattone
	var box := BoxMesh.new()
	box.size = Vector3(.215, .065, .102)
	box.subdivide_width = 4
	box.subdivide_height = 1
	box.subdivide_depth = 2
	var arr := box.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var rumore := FastNoiseLite.new()
	rumore.seed = 913
	rumore.frequency = 9.0
	for i in v.size():
		var p := v[i]
		# Solo gli spigoli si rompono: i vertici sui bordi rientrano di qualche millimetro.
		var bordi := int(absf(p.x) > .1) + int(absf(p.y) > .03) + int(absf(p.z) > .048)
		if bordi >= 2:
			var n := rumore.get_noise_3dv(p * 10.0)
			p -= p.normalized() * maxf(n, 0.0) * .012
		v[i] = p
	arr[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	_mesh_mattone = st.commit()
	_mat_mattone = StandardMaterial3D.new()
	var tinta := NoiseTexture2D.new()
	tinta.width = 128
	tinta.height = 128
	var macchie := FastNoiseLite.new()
	macchie.frequency = .05
	macchie.fractal_octaves = 4
	tinta.noise = macchie
	var rampa := Gradient.new()
	rampa.set_color(0, Color(.33, .14, .09))
	rampa.set_color(1, Color(.62, .32, .2))
	rampa.add_point(.55, Color(.5, .23, .14))
	tinta.color_ramp = rampa
	tinta.seamless = true
	_mat_mattone.albedo_texture = tinta
	var rilievo := NoiseTexture2D.new()
	rilievo.width = 128
	rilievo.height = 128
	rilievo.as_normal_map = true
	rilievo.bump_strength = 6.0
	var grana := FastNoiseLite.new()
	grana.frequency = .12
	rilievo.noise = grana
	rilievo.seamless = true
	_mat_mattone.normal_enabled = true
	_mat_mattone.normal_texture = rilievo
	_mat_mattone.roughness = .95
	_mat_mattone.uv1_triplanar = true
	_mat_mattone.uv1_scale = Vector3(7, 7, 7)
	return _mesh_mattone


## Schegge che volano e qualche coccio che resta a terra (fino al prossimo checkpoint).
func _schegge(dove: Vector3) -> void:
	var vetro: Material = _mat_vetro if _mat_vetro else StandardMaterial3D.new()
	var schegge := CPUParticles3D.new()
	var pezzo := QuadMesh.new()
	pezzo.size = Vector2(.022, .015)
	pezzo.material = vetro
	schegge.mesh = pezzo
	schegge.amount = 26
	schegge.one_shot = true
	schegge.explosiveness = .95
	schegge.lifetime = 1.1
	schegge.direction = Vector3.UP
	schegge.spread = 80.0
	schegge.initial_velocity_min = 1.5
	schegge.initial_velocity_max = 4.0
	schegge.gravity = Vector3(0, -_gravita, 0)
	schegge.angular_velocity_min = -720.0
	schegge.angular_velocity_max = 720.0
	schegge.particle_flag_align_y = false
	schegge.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	schegge.emission_sphere_radius = .05
	add_child(schegge)
	schegge.global_position = dove
	schegge.emitting = true
	schegge.finished.connect(schegge.queue_free)
	var spazio := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(dove + Vector3(0, .3, 0), dove + Vector3(0, -2.5, 0),
			BASE.L_COMUNE | BASE.L_EPOCA[livello.epoca])
	var colpo := spazio.intersect_ray(q)
	if colpo.is_empty():
		return
	var cocci := Node3D.new()
	cocci.name = "Cocci"
	add_child(cocci)
	cocci.global_position = colpo.position + Vector3(0, .004, 0)
	for i in 7:
		var c := MeshInstance3D.new()
		var forma := PrismMesh.new()
		forma.size = Vector3(randf_range(.025, .07), randf_range(.03, .06), .004)
		forma.material = vetro
		c.mesh = forma
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := randf() * TAU
		c.position = Vector3(cos(a), 0, sin(a)) * randf_range(.03, .45)
		c.rotation = Vector3(-PI * .5, randf() * TAU, 0)
		cocci.add_child(c)
	_cocci.append(cocci)
