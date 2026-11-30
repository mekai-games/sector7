extends Node3D
## Porta a battente con stato, interazione (E) e collisione che segue l'anta.
##
## Il nodo sta sul cardine, a pavimento; l'anta si estende lungo +X locale per `larghezza` e si
## apre ruotando di `giro` gradi attorno a Y. Stati:
##   APERTA, CHIUSA, A_CHIAVE (serve `chiave` in livello.stato), SBARRATA (assi: serve `attrezzo`)
## I mostri la sentono come muro finché è chiusa (`blocca_mostri()`), e possono colpirla (`urto()`).
## Le creature che inseguono la sfondano a spallate (`colpo_mostro()`): trema, si scheggia, e al colpo
## numero `resistenza` l'anta salta via dai cardini (`rompi()`). Tagliafuoco e porte murate reggono.
## Configurazione prima di add_child; poi `collega(livello)` crea l'area da usare.

signal aperta
signal chiusa
signal sbarrata_tolta
signal rotta

enum { APERTA, CHIUSA, A_CHIAVE, SBARRATA }

## Le ante stanno su un layer proprio: la navigazione dei mostri non le cuoce come muri.
const L_PORTE := 1024
const L_NEMICI := 512

@export var larghezza := .92
@export var altezza := 2.12
@export var spessore := .05
@export var giro := 100.0
@export var stato_iniziale := CHIUSA
## L'anta resta dove è stata messa: niente "Close" se falso.
@export var si_chiude := true
@export var nome_porta := "door"
@export var chiave := ""
@export var attrezzo := ""
@export var testo_a_chiave := "Locked."
## Testo quando la chiave (o l'attrezzo usato come chiave) c'è: vuoto = "[E] Unlock the <porta>".
@export var testo_chiave := ""
@export var testo_sbarrata := "Planks are nailed across the frame."
## Porta tagliafuoco: maniglione, molla più rapida e colpo sordo alla chiusura.
@export var tagliafuoco := false
## Porta che resta chiusa a chiave per sempre: entra nella navigazione dei mostri come un muro.
@export var statica := false
## Spallate di una creatura che una porta normale regge prima di cedere (circa tre secondi).
@export var resistenza := 4

var materiale: Material
var materiale_maniglia: Material
## Controllo prima di aprire una porta chiusa (non a chiave): torna falso per tenerla chiusa (e dice lei
## perché: la catena col lucchetto del 29).
var prima_di_aprire: Callable
var livello: Node
var stato := CHIUSA
var anta: AnimatableBody3D
var area: Area3D
var _assi: Array[Node3D] = []
var _tw: Tween
var _angolo_chiuso := 0.0
## L'anta è saltata via: il vano resta libero per sempre (fino al checkpoint).
var e_rotta := false
var _colpi := 0
var _rottami: Array[Node3D] = []
var _si_chiude_iniziale := true
var _giro_iniziale := 100.0


func _ready() -> void:
	add_to_group("porte")
	stato = stato_iniziale
	_angolo_chiuso = rotation.y
	_si_chiude_iniziale = si_chiude
	_giro_iniziale = giro
	anta = AnimatableBody3D.new()
	anta.sync_to_physics = false
	anta.collision_layer = L_PORTE
	anta.collision_mask = 0
	add_child(anta)
	var mi := MeshInstance3D.new()
	mi.mesh = _anta_a_pannelli() if not tagliafuoco else _scatola(Vector3(larghezza - .02, altezza - .01, spessore))
	mi.material_override = materiale if materiale else _tinta(Color("#4a4842"), .7, .2)
	mi.position = Vector3(larghezza * .5, altezza * .5, 0)
	anta.add_child(mi)
	_cerniere()
	var forma := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(larghezza - .02, altezza, spessore + .04)
	forma.shape = s
	forma.position = mi.position
	anta.add_child(forma)
	_maniglia()
	if stato == SBARRATA:
		_crea_assi()
	if stato == APERTA:
		rotation.y = _angolo_chiuso + deg_to_rad(giro)
	_aggiorna_collisione()


## Un'anta aperta sta contro il muro e non deve fermare nessuno (i mostri ci si incastravano):
## niente collisione da aperta. Chiusa ferma giocatore, mostri e proiettili; le porte statiche
## stanno anche sul layer 1, così la navigazione le cuoce come muri.
func _aggiorna_collisione() -> void:
	if anta == null:
		return
	if stato == APERTA:
		anta.collision_layer = 0
	else:
		anta.collision_layer = L_PORTE | (1 if statica else 0)


func collega(nuovo_livello: Node) -> void:
	livello = nuovo_livello
	# L'area da usare sta sempre nel vano, dove sarebbe l'anta chiusa: anche se la porta nasce
	# aperta (la tagliafuoco), chi si gira verso il passaggio vede subito "Close".
	var genitore: Transform3D = (get_parent() as Node3D).global_transform if get_parent() is Node3D else Transform3D()
	var chiusa := genitore * Transform3D(Basis(Vector3.UP, _angolo_chiuso), position)
	area = livello.usabile(chiusa * Vector3(larghezza * .5, 1.1, 0), Vector3(larghezza, 1.8, .9), -1, _testo, _usa)
	area.global_rotation.y = chiusa.basis.get_euler().y


func e_chiusa() -> bool:
	return stato != APERTA


## Normale del vano a porta chiusa (verso +Z locale del telaio), anche mentre l'anta si muove.
func normale_chiusa() -> Vector3:
	var b: Basis = (get_parent() as Node3D).global_basis if get_parent() is Node3D else Basis()
	return (b * Basis(Vector3.UP, _angolo_chiuso)).z.normalized()


## Vero se la porta ferma i mostri: chiusa, o quasi.
func blocca_mostri() -> bool:
	return stato != APERTA and absf(angle_difference(rotation.y, _angolo_chiuso)) < .35


func _testo() -> String:
	if e_rotta:
		return ""
	match stato:
		APERTA:
			return ("[E] Close the " + nome_porta) if si_chiude else ""
		CHIUSA:
			return "[E] Open the " + nome_porta
		A_CHIAVE:
			if chiave != "" and livello.stato.get(chiave, false):
				return testo_chiave if testo_chiave != "" else "[E] Unlock the " + nome_porta
			return "[E] Try the " + nome_porta
		SBARRATA:
			if attrezzo != "" and livello.stato.get(attrezzo, false):
				return "[E] Pry the planks off"
			return "[E] Check the planks"
	return ""


func _usa() -> void:
	if e_rotta:
		return
	match stato:
		APERTA:
			chiudi()
		CHIUSA:
			if prima_di_aprire.is_valid() and not prima_di_aprire.call():
				_scatto()
				return
			apri()
		A_CHIAVE:
			if chiave != "" and livello.stato.get(chiave, false):
				stato = CHIUSA
				apri()
			else:
				livello.messaggio(testo_a_chiave)
				_scatto()
		SBARRATA:
			if attrezzo != "" and livello.stato.get(attrezzo, false):
				_togli_assi()
			else:
				livello.messaggio(testo_sbarrata)


func apri(subito := false) -> void:
	if stato == APERTA:
		return
	stato = APERTA
	_aggiorna_collisione()
	_ruota(_angolo_chiuso + deg_to_rad(giro), 0.0 if subito else .85)
	if not subito:
		_suona("porta_apri")
	aperta.emit()


func chiudi(subito := false) -> void:
	if stato != APERTA:
		return
	# Una creatura nel vano: l'anta le sbatte contro e torna indietro (prima si chiudeva e la
	# creatura restava incastrata dentro l'anta).
	if not subito and _vano_occupato():
		_suona("porta_urto")
		var aperta_del_tutto := rotation.y
		if _tw:
			_tw.kill()
		_tw = create_tween()
		_tw.tween_property(self, "rotation:y", lerpf(aperta_del_tutto, _angolo_chiuso, .3), .12)
		_tw.tween_property(self, "rotation:y", aperta_del_tutto, .3).set_trans(Tween.TRANS_BOUNCE)
		return
	stato = CHIUSA
	_aggiorna_collisione()
	_ruota(_angolo_chiuso, 0.0 if subito else (.32 if tagliafuoco else .6))
	if not subito:
		_suona("porta_sbatti" if tagliafuoco else "porta_chiudi")
	chiusa.emit()


## Vero se una creatura viva sta nel vano, dove andrebbe l'anta chiusa.
func _vano_occupato() -> bool:
	if not is_inside_tree():
		return false
	var genitore: Transform3D = (get_parent() as Node3D).global_transform if get_parent() is Node3D else Transform3D()
	var chiusa := genitore * Transform3D(Basis(Vector3.UP, _angolo_chiuso), position)
	var forma := BoxShape3D.new()
	forma.size = Vector3(larghezza, 1.4, .62)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = Transform3D(chiusa.basis, chiusa * Vector3(larghezza * .5, .9, 0))
	q.collision_mask = L_NEMICI
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Si può sbattere dietro le spalle: aperta, che si chiude, intera, visibile.
func puo_sbattere() -> bool:
	return stato == APERTA and si_chiude and not e_rotta and is_visible_in_tree()


## Centro del vano a porta chiusa (a pavimento).
func centro_vano() -> Vector3:
	var genitore: Transform3D = (get_parent() as Node3D).global_transform if get_parent() is Node3D else Transform3D()
	return genitore * Transform3D(Basis(Vector3.UP, _angolo_chiuso), position) * Vector3(larghezza * .5, 0, 0)


## Il giocatore la sbatte dietro di sé correndo: si chiude in un attimo, con il botto. Con una
## creatura nel vano rimbalza (come `chiudi`).
func sbatti() -> void:
	if not puo_sbattere():
		return
	if _vano_occupato():
		chiudi()
		return
	stato = CHIUSA
	_aggiorna_collisione()
	_ruota(_angolo_chiuso, .2)
	_suona("porta_sbatti")
	chiusa.emit()


## Rimette la porta in uno stato (checkpoint), senza suoni.
func imposta(nuovo: int) -> void:
	if _tw:
		_tw.kill()
	for r in _rottami:
		if is_instance_valid(r):
			r.queue_free()
	_rottami.clear()
	if anta:
		anta.show()
	e_rotta = false
	_colpi = 0
	si_chiude = _si_chiude_iniziale
	giro = _giro_iniziale
	stato = nuovo
	_aggiorna_collisione()
	rotation.y = _angolo_chiuso + (deg_to_rad(giro) if nuovo == APERTA else 0.0)
	for a in _assi:
		a.queue_free()
	_assi.clear()
	if nuovo == SBARRATA:
		_crea_assi()


## Spallata di una creatura (da `da`): la porta trema, si scheggia e si sposta un poco dal telaio;
## al colpo numero `resistenza` salta via. Tagliafuoco e porte murate incassano e basta.
## Vero se la porta non ferma più (era aperta o è appena saltata).
func colpo_mostro(da: Vector3) -> bool:
	if stato == APERTA:
		return true
	if tagliafuoco or statica:
		urto(1.4)
		return false
	_colpi += 1
	if _colpi >= resistenza:
		rompi(da)
		return true
	_spallata(da)
	return false


## Una creatura dall'altra parte (a `da`) la prende a spallate `colpi` volte e poi la sfonda (scene:
## `await porta.assalto(...)`). Il giocatore sente e vede l'anta tremare e ha qualche secondo.
func assalto(da: Vector3, colpi := 3, intervallo := .7) -> void:
	# Già sfondata o aperta (una creatura sveglia ci è passata prima): niente da fare.
	if e_rotta or stato == APERTA:
		return
	for i in colpi:
		if e_rotta:
			return
		_colpi = i + 1
		_spallata(da)
		await get_tree().create_timer(intervallo * randf_range(.85, 1.15)).timeout
	rompi(da)


func _spallata(da: Vector3) -> void:
	var verso := -signf(giro) * deg_to_rad(2.5 + _colpi * 1.6)
	var resta := -signf(giro) * deg_to_rad(_colpi * .7)
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "rotation:y", _angolo_chiuso + verso, .05)
	_tw.tween_property(self, "rotation:y", _angolo_chiuso + resta, .3).set_trans(Tween.TRANS_BOUNCE)
	_suona("porta_urto")
	if _colpi >= 2:
		_suona("legno_strappo")
	_schegge(da, 10 + _colpi * 8)


## L'anta salta via dai cardini, spinta lontano da `da` (la creatura), e cade nella stanza.
## Con `subito` (checkpoint) l'anta semplicemente non c'è più.
func rompi(da := Vector3.ZERO, subito := false) -> void:
	if e_rotta:
		return
	e_rotta = true
	for a in _assi:
		a.queue_free()
	_assi.clear()
	if _tw:
		_tw.kill()
	rotation.y = _angolo_chiuso
	stato = APERTA
	si_chiude = false
	_aggiorna_collisione()
	if subito:
		anta.hide()
		return
	var centro := global_transform * Vector3(larghezza * .5, altezza * .5, 0)
	var spinta := centro - da
	spinta.y = 0.0
	if da == Vector3.ZERO or spinta.length() < .1:
		spinta = normale_chiusa()
	spinta = spinta.normalized()
	var corpo := RigidBody3D.new()
	corpo.name = "AntaRotta"
	corpo.collision_layer = 0
	corpo.collision_mask = 1
	corpo.mass = 22.0
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(larghezza - .02, altezza, spessore + .02)
	forma.shape = box
	forma.position = Vector3(larghezza * .5, altezza * .5, 0)
	corpo.add_child(forma)
	for figlio in anta.get_children():
		if figlio is GeometryInstance3D or (figlio is Node3D and not figlio is CollisionShape3D):
			corpo.add_child(figlio.duplicate())
	get_parent().add_child(corpo)
	corpo.global_transform = anta.global_transform
	# Il lato della serratura cede per primo: l'anta ruota sul lato dei cardini mentre vola.
	corpo.linear_velocity = spinta * randf_range(3.5, 5.0) + Vector3(0, 1.2, 0)
	corpo.angular_velocity = Vector3(randf_range(-2, 2), randf_range(-4, 4), randf_range(-3, 3))
	_rottami.append(corpo)
	anta.hide()
	_schegge(da, 60)
	_suona("porta_sbatti")
	_suona("legno_strappo")
	corpo.create_tween().tween_callback(corpo.set.bind("freeze", true)).set_delay(4.0)
	rotta.emit()
	aperta.emit()


## Schegge di legno dal lato della serratura, verso l'altra parte rispetto a `da`.
func _schegge(da: Vector3, quante: int) -> void:
	var p := global_transform * Vector3(larghezza * .75, 1.1, 0)
	var verso := p - da
	verso.y = 0.0
	verso = verso.normalized() if verso.length() > .1 else normale_chiusa()
	var s := CPUParticles3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(.02, .02, .09)
	q.material = materiale if materiale else _tinta(Color("#4a4842"), .7, .2)
	s.mesh = q
	s.amount = quante
	s.one_shot = true
	s.explosiveness = .95
	s.lifetime = 1.2
	s.direction = verso + Vector3(0, .3, 0)
	s.spread = 50.0
	s.initial_velocity_min = 1.5
	s.initial_velocity_max = 4.0
	s.gravity = Vector3(0, -9.8, 0)
	s.angular_velocity_min = -600.0
	s.angular_velocity_max = 600.0
	s.particle_flag_rotate_y = true
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = Vector3(.2, .6, .05)
	get_parent().add_child(s)
	s.global_position = p
	s.emitting = true
	_rottami.append(s)
	s.create_tween().tween_callback(s.queue_free).set_delay(2.0)


## Compatibilità: una creatura che ci si butta contro con tutto il peso (una spallata).
func sfonda() -> bool:
	return colpo_mostro(global_transform * Vector3(larghezza * .5, 1.0, 0) - normale_chiusa())


## Un mostro sbatte contro la porta chiusa.
func urto(forza := 1.0) -> void:
	if stato == APERTA:
		return
	if _tw and _tw.is_running():
		return
	var verso := -signf(giro) * deg_to_rad(2.2) * forza
	_tw = create_tween()
	_tw.tween_property(self, "rotation:y", _angolo_chiuso + verso, .06)
	_tw.tween_property(self, "rotation:y", _angolo_chiuso, .22).set_trans(Tween.TRANS_BOUNCE)
	_suona("porta_urto")


func _ruota(fine: float, durata: float) -> void:
	if _tw:
		_tw.kill()
	if durata <= 0.0:
		rotation.y = fine
		return
	_tw = create_tween()
	_tw.tween_property(self, "rotation:y", fine, durata).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _scatto() -> void:
	if _tw and _tw.is_running():
		return
	_tw = create_tween()
	_tw.tween_property(self, "rotation:y", _angolo_chiuso + deg_to_rad(.8) * signf(giro), .05)
	_tw.tween_property(self, "rotation:y", _angolo_chiuso, .1)
	_suona("porta_maniglia")


func _suona(nome: String) -> void:
	if livello and livello.suoni:
		livello.suoni.suona(nome, global_transform * Vector3(larghezza * .5, 1.2, 0))


func _maniglia() -> void:
	var mat := materiale_maniglia if materiale_maniglia else _tinta(Color("#8d877a"), .35, .85)
	if tagliafuoco:
		# Maniglione antipanico su entrambe le facce.
		for lato in [-1.0, 1.0]:
			var barra := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(larghezza * .7, .05, .05)
			barra.mesh = b
			barra.material_override = mat
			barra.position = Vector3(larghezza * .5, 1.0, lato * (spessore * .5 + .05))
			anta.add_child(barra)
		return
	# Maniglia a leva su rosetta, con la bocchetta della serratura sotto, sulle due facce.
	for lato: float in [-1.0, 1.0]:
		var z := lato * (spessore * .5)
		var rosetta := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = .03
		cil.bottom_radius = .032
		cil.height = .012
		cil.radial_segments = 16
		rosetta.mesh = cil
		rosetta.material_override = mat
		rosetta.rotation.x = PI * .5
		rosetta.position = Vector3(larghezza - .1, 1.0, z + lato * .006)
		anta.add_child(rosetta)
		var collo := MeshInstance3D.new()
		var c2 := CylinderMesh.new()
		c2.top_radius = .009
		c2.bottom_radius = .009
		c2.height = .05
		c2.radial_segments = 10
		collo.mesh = c2
		collo.material_override = mat
		collo.rotation.x = PI * .5
		collo.position = Vector3(larghezza - .1, 1.0, z + lato * .03)
		anta.add_child(collo)
		var leva := MeshInstance3D.new()
		leva.mesh = _scatola(Vector3(.12, .02, .022))
		leva.material_override = mat
		leva.position = Vector3(larghezza - .155, 1.0, z + lato * .055)
		anta.add_child(leva)
		var bocchetta := MeshInstance3D.new()
		bocchetta.mesh = _scatola(Vector3(.028, .06, .006))
		bocchetta.material_override = mat
		bocchetta.position = Vector3(larghezza - .1, .87, z + lato * .003)
		anta.add_child(bocchetta)


## Anta a quattro pannelli: il corpo e, su tutte e due le facce, le cornici in rilievo attorno ai
## pannelli (una sola mesh, una sola chiamata di disegno). Coordinate centrate sull'anta.
func _anta_a_pannelli() -> Mesh:
	var st := SurfaceTool.new()
	var w := larghezza - .02
	var h := altezza - .01
	_aggiungi_scatola(st, Vector3.ZERO, Vector3(w, h, spessore))
	var margine := .1
	var tra := .06
	var col := (w - margine * 2.0 - tra) * .5
	var basso := (h - margine * 2.0 - .1) * .38
	var alto := h - margine * 2.0 - .1 - basso
	var pannelli := [
		[-w * .5 + margine + col * .5, -h * .5 + margine + basso * .5, col, basso],
		[w * .5 - margine - col * .5, -h * .5 + margine + basso * .5, col, basso],
		[-w * .5 + margine + col * .5, h * .5 - margine - alto * .5, col, alto],
		[w * .5 - margine - col * .5, h * .5 - margine - alto * .5, col, alto],
	]
	var listello := .028
	var rilievo := .007
	for lato: float in [-1.0, 1.0]:
		var z := lato * (spessore * .5 + rilievo * .5)
		for pn: Array in pannelli:
			var cx: float = pn[0]
			var cy: float = pn[1]
			var pw: float = pn[2]
			var ph: float = pn[3]
			_aggiungi_scatola(st, Vector3(cx, cy + ph * .5 - listello * .5, z), Vector3(pw, listello, rilievo))
			_aggiungi_scatola(st, Vector3(cx, cy - ph * .5 + listello * .5, z), Vector3(pw, listello, rilievo))
			_aggiungi_scatola(st, Vector3(cx - pw * .5 + listello * .5, cy, z), Vector3(listello, ph - listello * 2.0, rilievo))
			_aggiungi_scatola(st, Vector3(cx + pw * .5 - listello * .5, cy, z), Vector3(listello, ph - listello * 2.0, rilievo))
			# Il pannello è un poco più in dentro: un filo d'ombra lungo le cornici.
			_aggiungi_scatola(st, Vector3(cx, cy, lato * (spessore * .5 - .004)), Vector3(pw - listello * 2.0, ph - listello * 2.0, .002))
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _aggiungi_scatola(st: SurfaceTool, centro: Vector3, misura: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = misura
	st.append_from(b, 0, Transform3D(Basis(), centro))


static func _scatola(misura: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = misura
	return b


## Tre cerniere sul lato del cardine, visibili dal lato verso cui la porta si apre.
func _cerniere() -> void:
	var mat := materiale_maniglia if materiale_maniglia else _tinta(Color("#5d5850"), .45, .8)
	for y: float in [.22, altezza * .5 + .1, altezza - .22]:
		var c := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = .011
		cil.bottom_radius = .011
		cil.height = .1
		cil.radial_segments = 8
		c.mesh = cil
		c.material_override = mat
		c.position = Vector3(.0, y, 0)
		anta.add_child(c)


func _crea_assi() -> void:
	var legno := _tinta(Color("#5b4a37"), .9)
	# Tre assi inchiodate sul lato -Z del telaio (dentro la stanza), leggermente storte.
	for i in 3:
		var asse := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(larghezza + .34, .16, .035)
		asse.mesh = b
		asse.material_override = legno
		var perno := Node3D.new()
		perno.position = Vector3(larghezza * .5, .55 + i * .55, -(spessore * .5 + .05))
		perno.rotation.z = deg_to_rad([-7.0, 4.0, -3.0][i])
		add_child(perno)
		perno.add_child(asse)
		_assi.append(perno)


func _togli_assi() -> void:
	var i := 0
	for perno in _assi:
		# Le assi cadono a terra e non devono più seguire l'anta.
		perno.reparent(get_parent())
		var tw := create_tween()
		tw.tween_interval(i * .35)
		tw.tween_callback(func() -> void: _suona("legno_strappo"))
		tw.tween_property(perno, "rotation:z", perno.rotation.z + deg_to_rad(38.0 * (1 - 2 * (i % 2))), .25)
		tw.parallel().tween_property(perno, "position:z", perno.position.z - .25, .25)
		tw.tween_property(perno, "position:y", .03, .35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		i += 1
	_assi.clear()
	stato = CHIUSA
	sbarrata_tolta.emit()


func _tinta(c: Color, r: float, m := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = r
	mat.metallic = m
	return mat
