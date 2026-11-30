extends "res://Game/Deposito/ambiente_deposito.gd"
## Halden Cross e Service Annex, montati dai gusci dei settori (Produzione/Metro/DIRETTIVE_SCENARIO.md).
##
## Ogni guscio è in coordinate del mondo: entra in (0, 0, 0) con la sua collisione. Gli empty
## dentro i gusci dicono dove vanno i prop (`A_*`) e dove stanno i punti di gioco
## (`P_ C_ R_ E_ I_ K_ T_ L_`): qui li si legge per nome, una volta per epoca.

const SETTORI := "res://Game/Metro/modelli/settori/%s_%s.glb"
const MODELLI_METRO := "res://Game/Metro/modelli/%s_%s.glb"
const PACCHETTO := "res://Game/Mondo/pacchetto/SM_OC_%s_%s.glb"
const HALDEN := ["hc_s0_street", "hc_s1_entrance_stair", "hc_s2_ticket_hall", "hc_s3_staff_room",
		"hc_s4_escalator_shaft", "hc_s5_lower_concourse", "hc_s6_pump_room", "hc_s7_platform1",
		"hc_s8_platform2", "hc_s9_service_gallery", "hc_s9b_signal_cabin"]
const ANNEX := ["ax_a1_platform", "ax_a2_side_hall", "ax_a3_stair_checkpoint"]
const PREFISSI := ["A_", "P_", "C_", "R_", "E_", "I_", "K_", "T_", "L_"]

## Quote e asse dei binari di Halden Cross (direttiva, §0.2 e S7/S8).
const FERRO := -15.05
const BINARIO_1 := -8.5
const BINARIO_2 := 6.8
## Porta stagna: vano nella parete x 30 del corridoio inferiore.
const PORTA_STAGNA := Vector3(30.0, -15.6, -59.0)

## Per epoca: nome dell'empty → trasformazione nel mondo.
var punti: Array[Dictionary] = [{}, {}]
## Per epoca: nome del nemico → punti di ronda nel mondo.
var ronde: Array[Dictionary] = [{}, {}]
var allagamento: Node3D
var porta_stagna_chiusa: StaticBody3D
## Il treno speciale nel Prima, da sud a nord (o dalla coda alla testa all'Annex).
var carrozze: Array[Node3D] = []
var volantino: Node3D
var paratoia: Node3D
var anta_cancello: Node3D
var anta_magnetica: Node3D
var segnale_p2: OmniLight3D
var luci: Array[Light3D] = []
var _sotto := false
## Materiali sostituiti a runtime nei GLB: i gradini delle scale mobili (che nel Prima scorrono).
var materiali_gradini: Array[StandardMaterial3D] = []
var acqua: ShaderMaterial


func _init(livello: Node3D) -> void:
	super(livello)
	acqua = ShaderMaterial.new()
	acqua.shader = preload("res://Game/Metro/acqua_metro.gdshader")
	for ep in [PRIMA, DOPO]:
		var m := StandardMaterial3D.new()
		m.resource_name = "gradini_%d" % ep
		m.albedo_texture = _scanalature(ep)
		m.albedo_color = Color("#c9cfcc") if ep == PRIMA else Color("#8a7a66")
		m.metallic = .55 if ep == PRIMA else .25
		m.roughness = .48 if ep == PRIMA else .86
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		materiali_gradini.append(m)


## Trama dei gradini: scanalature longitudinali e la riga gialla del bordo, ripetuta.
func _scanalature(ep: int) -> ImageTexture:
	var img := Image.create(64, 64, true, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var c := Color("#9aa3a1") if x % 4 < 2 else Color("#5f6766")
			if y < 5:
				c = Color("#d6b445") if ep == PRIMA else Color("#7d6a3c")
			elif y > 60:
				c = Color("#2a2e2d")
			if ep == DOPO and (x * 7 + y * 13) % 23 < 5:
				c = c.lerp(Color("#6b4a32"), .55)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Le superfici `steps_*` dei GLB prendono il materiale dei gradini, quelle `water_*` l'acqua
## della metro (scura e torbida: il piano chiaro del modello sembrava un buco nel mondo).
func _gradini(n: Node, ep: int) -> void:
	for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			if mat == null:
				continue
			var nome := String(mat.resource_name)
			if nome.begins_with("steps_"):
				(mi as MeshInstance3D).set_surface_override_material(i, materiali_gradini[ep])
			elif nome.begins_with("water_"):
				(mi as MeshInstance3D).set_surface_override_material(i, acqua)
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Nel Prima le scale mobili sono in funzione: i gradini (con i loro bordi gialli) scorrono davvero.
## Rampa sinistra e destra scendono, la centrale sale. Si sale sopra e si viene trasportati.
const SCALE_X := [-2.2, 0.0, 2.2]
const SCALE_VERSO := [1.0, -1.0, 1.0]
const SCALE_CIMA := -37.4
const SCALE_CORSA := 15.6
const SCALE_PEDATA := .325
const SCALE_VELOCITA := .45
var _gradini_mm: Array[MultiMesh] = []
var _gradini_scarto := 0.0


func _scale_mobili_prima() -> void:
	for c: Node in L.get_children():
		if String(c.name) == "hc_s4_escalator_shaft_before":
			for nome in ["StepsLeft", "StepsMiddle", "StepsRight"]:
				var n := c.get_node_or_null(nome) as Node3D
				if n:
					n.visible = false
	var mesh := _mesh_gradino()
	var n_gradini := int(SCALE_CORSA / SCALE_PEDATA)
	for i in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = n_gradini
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		L.add_child(mmi)
		L._strato(mmi, PRIMA)
		_gradini_mm.append(mm)
		# Il nastro: una rampa invisibile un centimetro sopra quella del guscio, con la velocità
		# lungo il pendio, che trasporta chi ci sta sopra.
		var x: float = SCALE_X[i]
		var da := Vector3(x, -5.0 + .01, SCALE_CIMA)
		var a := Vector3(x, -14.0 + .01, SCALE_CIMA - SCALE_CORSA)
		var nastro: StaticBody3D = L.rampa(da, a, 1.0, PRIMA)
		var lungo := (a - da).normalized()
		nastro.constant_linear_velocity = lungo * SCALE_VERSO[i] * SCALE_VELOCITA / cos(deg_to_rad(30.0))
	scorri_gradini(0.0)


func _mesh_gradino() -> ArrayMesh:
	var st := SurfaceTool.new()
	var mesh := ArrayMesh.new()
	var acciaio := StandardMaterial3D.new()
	acciaio.albedo_texture = _scanalature(PRIMA)
	acciaio.albedo_color = Color("#c9cfcc")
	acciaio.metallic = .55
	acciaio.roughness = .45
	var giallo := StandardMaterial3D.new()
	giallo.albedo_color = Color("#d6b445")
	giallo.roughness = .6
	# Pedata con alzata (scende sotto la pedata successiva), poi i bordi gialli davanti e ai lati.
	for parte in [[Vector3(0, -.24, -SCALE_PEDATA * .5), Vector3(1.0, .48, SCALE_PEDATA), acciaio],
			[Vector3(0, .004, -.02), Vector3(1.0, .01, .04), giallo],
			[Vector3(-.48, .004, -SCALE_PEDATA * .5), Vector3(.04, .01, SCALE_PEDATA), giallo],
			[Vector3(.48, .004, -SCALE_PEDATA * .5), Vector3(.04, .01, SCALE_PEDATA), giallo]]:
		var box := BoxMesh.new()
		box.size = parte[1]
		st.clear()
		st.create_from(box, 0)
		var t := Transform3D(Basis(), parte[0])
		var arr := box.get_mesh_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for k in verts.size():
			verts[k] = t * verts[k]
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, parte[2])
	return mesh


func scorri_gradini(dt: float) -> void:
	if _gradini_mm.is_empty():
		return
	_gradini_scarto += dt * SCALE_VELOCITA
	var pendenza := tan(deg_to_rad(30.0))
	for i in 3:
		var mm := _gradini_mm[i]
		for k in mm.instance_count:
			var u := fposmod(k * SCALE_PEDATA + _gradini_scarto * SCALE_VERSO[i], SCALE_CORSA)
			# La pedata copre [u, u + pedata]; il suo piano è alla quota del bordo più basso.
			var z := SCALE_CIMA - u
			var y := -5.0 - (u + SCALE_PEDATA) * pendenza
			mm.set_instance_transform(k, Transform3D(Basis(), Vector3(SCALE_X[i], y, z)))


# --- Lettura dei gusci -------------------------------------------------------------------------

func guscio(nome: String, ep: int) -> Node3D:
	var n := _istanza(SETTORI % [nome, "after" if ep == DOPO else "before"], Transform3D.IDENTITY, ep)
	n.name = "%s_%s" % [nome, "after" if ep == DOPO else "before"]
	_gradini(n, ep)
	# Muri, volte e soffitti dei gusci sono facce singole: con l'ombra a una faccia sola una
	# lampada che sta dietro un muro lo attraversa (strisce di luce nei passaggi e negli spigoli).
	# Plafoniere e diffusori però racchiudono il punto luce: se fanno ombra (a due facce) la
	# lampada resta chiusa nel suo stesso guscio e non illumina niente (nel Dopo, dove tutte le
	# luci fanno ombra, intere sale restavano nere). Non fanno ombra.
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		var parte := String(m.name)
		if parte.begins_with("Diffusers") or parte.begins_with("Fixtures"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for c: Node in n.find_children("*", "Node3D", true, false):
		var s := String(c.name)
		if c.get_class() != "Node3D" or s.length() < 3 or s.left(2) not in PREFISSI:
			continue
		punti[ep][s] = (c as Node3D).global_transform
		if s.begins_with("E_"):
			var giro: Array[Vector3] = []
			for q: Node in c.get_children():
				if q is Node3D and String(q.name).begins_with("N"):
					giro.append((q as Node3D).global_position)
			ronde[ep][s] = giro
	return n


func _istanza(percorso: String, t: Transform3D, ep: int) -> Node3D:
	if not scene.has(percorso):
		scene[percorso] = load(percorso)
	var n: Node3D = scene[percorso].instantiate()
	n.transform = t
	L.add_child(n)
	L._strato(n, ep)
	return n


func ha(nome: String, ep: int) -> bool:
	return punti[ep].has(nome)


## Posizione di un empty: nell'epoca chiesta, o nell'altra se esiste solo lì.
func punto(nome: String, ep := COMUNE) -> Vector3:
	return trasformazione(nome, ep).origin


func trasformazione(nome: String, ep := COMUNE) -> Transform3D:
	if ep != COMUNE and punti[ep].has(nome):
		return punti[ep][nome]
	for e in [PRIMA, DOPO]:
		if punti[e].has(nome):
			return punti[e][nome]
	push_error("Empty mancante: " + nome)
	return Transform3D.IDENTITY


## Dimensioni di un volume (empty «Cube»: la scala è metà della misura).
func misura(nome: String, ep := COMUNE) -> Vector3:
	return trasformazione(nome, ep).basis.get_scale() * 2.0


## Rettangolo x/z di un volume, per le cadute e gli inneschi.
func rettangolo(nome: String, ep := COMUNE) -> Rect2:
	var c := punto(nome, ep)
	var m := misura(nome, ep)
	return Rect2(c.x - m.x * .5, c.z - m.z * .5, m.x, m.z)


func dentro(nome: String, p: Vector3, ep := COMUNE) -> bool:
	var c := punto(nome, ep)
	var m := misura(nome, ep) * .5
	return absf(p.x - c.x) <= m.x and absf(p.y - c.y) <= m.y and absf(p.z - c.z) <= m.z


func nomi(prefisso: String, ep: int) -> Array[String]:
	var elenco: Array[String] = []
	for k: String in punti[ep]:
		if k.begins_with(prefisso):
			elenco.append(k)
	elenco.sort()
	return elenco


## Un prop separato sul suo ancoraggio, senza scala.
func ancora(nome_ancora: String, modello_metro: String, ep: int, scarto := Vector3.ZERO) -> Node3D:
	var t := trasformazione(nome_ancora, ep)
	t.basis = t.basis.orthonormalized()
	t.origin += scarto
	return _istanza(MODELLI_METRO % [modello_metro, "after" if ep == DOPO else "before"], t, ep)


func ancora_pacchetto(nome_ancora: String, modello_pacchetto: String, ep: int) -> Node3D:
	var t := trasformazione(nome_ancora, ep)
	t.basis = t.basis.orthonormalized()
	return _istanza(PACCHETTO % [modello_pacchetto, "Dopo" if ep == DOPO else "Prima"], t, ep)


## Un modello-composizione intero (washroom_set, store_shelving…) in `t`, senza i pezzi in `togli`.
func composizione(modello: String, t: Transform3D, ep: int, togli: Array = []) -> Node3D:
	var n := _istanza(MODELLI_METRO % [modello, "after" if ep == DOPO else "before"], t, ep)
	for nome: String in togli:
		var c := n.find_child(nome, true, false)
		if c:
			c.free()
	return n


## Un solo pezzo di un modello-composizione (con la sua collisione), con la sua origine in `t`.
## Restituisce il pezzo.
func parte(modello: String, figlio: String, t: Transform3D, ep: int) -> Node3D:
	# Il modello intero si istanzia una volta sola (lo stampo, fuori dall'albero) e di ogni pezzo si fa una copia:
	# istanziarlo a ogni pezzo e buttare il resto costava 3,3 s alla costruzione della stazione.
	var percorso := MODELLI_METRO % [modello, "after" if ep == DOPO else "before"]
	var stampo: Node3D = _stampi.get(percorso)
	if stampo == null:
		if not scene.has(percorso):
			scene[percorso] = load(percorso)
		stampo = scene[percorso].instantiate()
		_stampi[percorso] = stampo
		if _stampi.size() == 1:
			L.tree_exiting.connect(libera_stampi)
	var p := stampo.find_child(figlio, true, false) as Node3D
	if p == null:
		push_error("Pezzo %s mancante in %s" % [figlio, modello])
		return _istanza(percorso, Transform3D.IDENTITY, ep)
	var relativa := Transform3D.IDENTITY
	var q: Node = p
	while q != stampo:
		relativa = (q as Node3D).transform * relativa
		q = q.get_parent()
	var radice := Node3D.new()
	radice.name = stampo.name
	radice.transform = t * relativa.affine_inverse()
	var copia := p.duplicate() as Node3D
	copia.transform = relativa
	radice.add_child(copia)
	L.add_child(radice)
	L._strato(radice, ep)
	return copia


var _stampi := {}


## Gli stampi dei modelli (vedi `parte`) non stanno nell'albero: si liberano a costruzione finita.
func libera_stampi() -> void:
	for percorso: String in _stampi:
		if is_instance_valid(_stampi[percorso]):
			(_stampi[percorso] as Node).free()
	_stampi.clear()


static func posa(p: Vector3, yaw_gradi := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_gradi)), p)


## Impianti della cabina segnali, del magazzino e della galleria di servizio (modelli
## relay_cabinet, store_shelving, gallery_fittings). I modelli hanno il fronte verso +Z.
var quadro_fusibili: Array[Node3D] = [null, null]
var armadi_rele: Array[Node3D] = []
var telefoni: Array[Vector3] = []
var anta_armadio_linea: Node3D
var distributore: Array[Node3D] = [null, null]
var porta_magazzino_prima: Node3D


func _impianti_halden() -> void:
	for ep in [PRIMA, DOPO]:
		# Cabina segnali: sei armadi dei relè contro il muro sud (z −133,5), la canalina sopra,
		# il quadro dei fusibili principali accanto.
		for i in 6:
			var armadio := parte("relay_cabinet", "RelayCabinet", posa(Vector3(10.85 + i * .8, -14.0, -133.23)), ep)
			if ep == PRIMA:
				armadi_rele.append(armadio)
			elif i != 1 and i != 4:
				# Nel Dopo l'anta resta appesa aperta solo su due armadi.
				var anta := armadio.find_child("Door", true, false) as Node3D
				if anta:
					anta.quaternion = Quaternion.IDENTITY
		for x in [11.85, 13.85]:
			parte("relay_cabinet", "CableTray", posa(Vector3(x, -14.0 + 2.363, -133.27)), ep)
		quadro_fusibili[ep] = parte("relay_cabinet", "FuseBoard", posa(Vector3(15.8, -14.0 + 1.04, -133.5)), ep)
		# Magazzino della galleria (x 35–39, z −104…−98): scaffale con contenitori, cassette,
		# bobina sul muro nord; un secondo scaffale sul muro sud; la tavola degli attrezzi sopra
		# il banco da lavoro (muro est).
		composizione("store_shelving", posa(Vector3(36.74, -14.0, -103.79)), ep, ["Toolboard"])
		composizione("store_shelving", posa(Vector3(36.74, -14.0, -98.21), 180), ep,
				["Toolboard", "CableReel", "LampCrate", "RailClips"])
		parte("store_shelving", "Toolboard", posa(Vector3(39.0, -14.0 + 1.32, -101.0), -90), ep)
		# Galleria: cassette di derivazione tra una centina e l'altra (sui cavi), sui due muri.
		var vani_est := [Vector2(-80.6, -79.4), Vector2(-95.6, -94.4), Vector2(-110.6, -109.4), Vector2(-102.18, -100.88)]
		if ep == DOPO:
			vani_est.append(Vector2(-89.95, -86.02))
		for z in range(-65, -128, -8):
			var suolo := -15.6 + clampf((-64.0 - z) / 8.0, 0.0, 1.0) * 1.6
			parte("gallery_fittings", "JunctionBox", posa(Vector3(32.0, suolo + 1.77, z), 90), ep)
			var libero := true
			for v: Vector2 in vani_est:
				if z >= v.x - .3 and z <= v.y + .3:
					libero = false
			if libero:
				parte("gallery_fittings", "JunctionBox", posa(Vector3(35.0, suolo + 1.77, z), -90), ep)
		# Telefoni a magnete nelle nicchie di rifugio (fondo della nicchia, x 36).
		for zn in [-80.0, -95.0, -110.0]:
			parte("gallery_fittings", "WallPhone", posa(Vector3(36.0, -14.0 + 1.0, zn - .15), -90), ep)
			if ep == PRIMA:
				telefoni.append(Vector3(35.7, -14.0 + 1.2, zn - .15))
		# Saracinesche dell'acqua: nell'atrio stagno e in fondo alla galleria.
		parte("gallery_fittings", "ValveWheel", posa(Vector3(35.0, -15.6 + .25, -60.6), -90), ep)
		parte("gallery_fittings", "ValveWheel", posa(Vector3(32.0, -14.0 + .2, -127.55), 90), ep)
		# Banchine (platform_furniture): cestini accanto alle panchine, schemi della linea tra
		# una panchina e l'altra, il pulsante d'emergenza vicino all'uscita, l'orologio appeso
		# alla volta, il segnale di partenza sul muro di testata accanto alla galleria.
		for j in 5:
			parte("platform_furniture", "PlatformBin", posa(Vector3(-17.66, -14.0, -70.45 - 11.6 * j)), ep)
			parte("platform_furniture", "PlatformBin", posa(Vector3(14.66, -14.0, -73.55 - 11.6 * j)), ep)
		for z in [-89.4, -112.6]:
			parte("platform_furniture", "LineMap", posa(Vector3(-18.0, -14.0 + 1.25, z), 90), ep)
			parte("platform_furniture", "LineMap", posa(Vector3(15.0, -14.0 + 1.25, z), -90), ep)
		parte("platform_furniture", "StopPlunger", posa(Vector3(-18.0, -14.0 + 1.15, -68.6), 90), ep)
		parte("platform_furniture", "StopPlunger", posa(Vector3(15.0, -14.0 + 1.15, -68.6), -90), ep)
		parte("platform_furniture", "VaultClock", posa(Vector3(-14.0, -7.66, -98.0), 90), ep)
		parte("platform_furniture", "VaultClock", posa(Vector3(11.65, -7.98, -98.0), -90), ep)
		parte("platform_furniture", "Starter", posa(Vector3(10.3, -14.0 + 1.62, -126.0)), ep)
		if ep == PRIMA:
			# Il segnale di partenza del binario 2: rosso finché la cabina 4 non dà l'itinerario.
			segnale_p2 = OmniLight3D.new()
			segnale_p2.light_color = Color("#ff3a2a")
			segnale_p2.light_energy = 1.1
			segnale_p2.omni_range = 2.6
			segnale_p2.omni_attenuation = 1.4
			segnale_p2.layers = L._bit(PRIMA)
			segnale_p2.light_cull_mask = L.L_COMUNE | L._bit(PRIMA)
			segnale_p2.position = Vector3(10.3, -14.0 + 2.0, -125.7)
			L.add_child(segnale_p2)
		parte("platform_furniture", "Starter", posa(Vector3(-11.1, -14.0 + 1.62, -126.0)), ep)
		# In fondo alla banchina 2, contro il muro di testata: l'armadio di linea dello scambio 4.
		# L'armadio di linea dello scambio 4, nel corridoio fuori dalla cabina (muro sud).
		var armadio := parte("track_furniture", "TrackCabinet", posa(Vector3(25.0, -14.0, -130.75)), ep)
		if ep == PRIMA:
			anta_armadio_linea = armadio.find_child("CabinetDoor", true, false) as Node3D
			if anta_armadio_linea:
				anta_armadio_linea.set_meta("mobile", true)
		parte("track_furniture", "SpeedBoard", posa(Vector3(4.62, -15.05, -123.8)), ep)
		# Atrio (concourse_machines): biglietterie e cambiamonete sul muro ovest, distributore
		# sul muro est, telefono pubblico sul muro ovest verso le scale.
		parte("concourse_machines", "TicketMachine", posa(Vector3(-14.72, -5.0, -11.4), 90), ep)
		parte("concourse_machines", "ChangeMachine", posa(Vector3(-14.79, -5.0, -12.35), 90), ep)
		distributore[ep] = parte("concourse_machines", "SnackVending", posa(Vector3(14.56, -5.0, -21.0), -90), ep)
		parte("concourse_machines", "Payphone", posa(Vector3(-15.0, -5.0 + 1.07, -25.2), 90), ep)
		# Magazzino: la porta (Prima chiusa e sigillata, Dopo strappata dai cardini) e la cassa
		# dei fusibili: sul banco, chiusa, nel Prima; rovesciata a terra, vuota, nel Dopo.
		var porta := parte("store_door", "Frame", posa(Vector3(35.0, -14.0, -101.53), -90), ep)
		if ep == DOPO:
			# L'anta strappata sta appoggiata al muro della galleria accanto al vano, non dentro.
			var anta_rotta := porta.find_child("Leaf", true, false) as Node3D
			if anta_rotta:
				anta_rotta.position += Vector3(-1.46, 0, .12)
		if ep == PRIMA:
			porta_magazzino_prima = porta
		else:
			parte("fuse_case", "FuseCase", posa(Vector3(37.6, -14.0, -100.1), 20), ep)
		# Targhette chilometriche sul muro ovest.
		var km := 0
		for z in [-76.0, -91.0, -106.0, -121.0]:
			var targa := parte("gallery_fittings", "DistanceMarker", posa(Vector3(32.0, -14.0 + 1.62, z), 90), ep)
			km += 1
			var t := Label3D.new()
			t.text = "S4 · %d.%02d" % [0, 15 * km]
			t.font_size = 40
			t.pixel_size = .0016
			t.modulate = Color("#1d2420") if ep == PRIMA else Color("#3a3226")
			t.outline_size = 0
			t.position = Vector3(0, .06, .032)
			targa.add_child(t)
			SCRITTE.dopo(t, "stampa")


## Modulo di galleria in coordinate locali (origine sul ferro, asse lungo Z).
func modulo(nome: String, p: Vector3, yaw: float, ep: int) -> Node3D:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
	var n := _istanza(MODELLI_METRO % [nome, "after" if ep == DOPO else "before"], t, ep)
	# Nelle canne strette le lampade di galleria sono fioche: segnano il ritmo, non illuminano.
	for c: Node in n.find_children("L_*", "Node3D", true, false):
		_luce(String(c.name), (c as Node3D).global_position, ep, .45)
	return n


# --- Montaggio ---------------------------------------------------------------------------------

func allestisci_halden() -> void:
	for pezzo: Callable in pezzi_halden():
		pezzo.call()


## I gusci delle due epoche e quello che ci si monta sopra, a pezzi (il Metro sotto la Città li costruisce a
## fette mentre si gioca: metro.gd, `_costruisci_a_tappe`). `senza_strada`: la strada e la scala d'ingresso
## (S0, S1) non servono, se ne leggono solo gli empty (lì c'è la trincea di Calder Square, raccordo_citta.gd).
func pezzi_halden(senza_strada := false) -> Array[Callable]:
	var pezzi: Array[Callable] = []
	for ep in [PRIMA, DOPO]:
		for nome: String in HALDEN:
			pezzi.append(func() -> void:
				var g := guscio(nome, ep)
				if senza_strada and nome in STRADA_E_SCALA:
					g.free())
	pezzi.append(func() -> void:
		allagamento = guscio("hc_s5_flood", DOPO)
		# Sparisce quando si apre la saracinesca: niente infestazione appoggiata (Game/Nucleo/infezione/infezione.gd).
		if allagamento:
			allagamento.set_meta("mobile", true))
	for ep in [PRIMA, DOPO]:
		pezzi.append(func() -> void: _ancore_epoca(ep, senza_strada))
	pezzi.append(func() -> void:
		# Porta stagna: chiusa dal quadro del lockdown nel Prima, aperta nel Dopo.
		porta_stagna_chiusa = L.blocco(PORTA_STAGNA + Vector3(0, 1.2, 0), Vector3(.5, 2.4, 2.6), null, PRIMA)
		var valvola := ancora("A_sluice_valve_1", "sluice_valve", PRIMA)
		volantino = valvola.get_node("Handwheel")
		paratoia = valvola.get_node("Gate")
		# Si muovono: niente infestazione appoggiata (Game/Nucleo/infezione/infezione.gd).
		volantino.set_meta("mobile", true)
		paratoia.set_meta("mobile", true)
		ancora("A_sluice_valve_1", "sluice_valve", DOPO)
		anta_cancello = _cancello_prima()
		if anta_cancello:
			anta_cancello.set_meta("mobile", true))
	pezzi.append(_treno_halden)
	if not senza_strada:
		pezzi.append(_auto_strada)
	pezzi.append(_carrozza_abbandonata)
	pezzi.append(_gallerie_halden)
	pezzi.append(_impianti_halden)
	pezzi.append(_tabelloni_halden)
	pezzi.append(_scale_mobili_prima)
	pezzi.append(func() -> void:
		for ep in [PRIMA, DOPO]:
			for nome in nomi("L_", ep):
				_luce(nome, punto(nome, ep), ep))
	return pezzi


const STRADA_E_SCALA := ["hc_s0_street", "hc_s1_entrance_stair"]


func _ancore_epoca(ep: int, senza_strada: bool) -> void:
	var gabbiotto := ancora("A_ticket_office_1", "ticket_office", ep)
	_interno_biglietteria(gabbiotto, ep)
	# Bagno e angolo ristoro dello spogliatoio: composizioni già disposte lungo un muro
	# (fronte +Z, muro dietro). Il bagno sta contro il muro sud (z −26), il ristoro contro
	# il muro ovest (x 15,3) tra l'angolo e la porta.
	_istanza(MODELLI_METRO % ["washroom_set", "after" if ep == DOPO else "before"],
			Transform3D(Basis(Vector3.UP, PI), Vector3(19.50, -5.0, -26.306)), ep)
	_istanza(MODELLI_METRO % ["staff_kitchenette", "after" if ep == DOPO else "before"],
			Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(15.54, -5.0, -27.1)), ep)
	for i in range(1, 5):
		ancora("A_departure_board_%d" % i, "departure_board", ep)
	ancora("A_cordon_gate_1", "cordon_gate", ep)
	ancora("A_track_gate_1", "track_gate", ep)
	_banco_al_muro(ancora("A_signal_desk_1", "signal_desk", ep))
	# Porta stagna nostra (Produzione/Metro/puzzle.py): l'anta è modellata chiusa. Nel Prima
	# resta chiusa (sigillata dal lockdown); nel Dopo è spalancata verso il corridoio.
	var porta := ancora("A_watertight_door_1", "watertight_door", ep)
	if ep == DOPO:
		var anta := porta.find_child("Door", true, false) as Node3D
		if anta:
			anta.rotation.y = deg_to_rad(-100.0)
	if senza_strada:
		return
	# Edicola e panchina stanno sulla strada (S0).
	ancora_pacchetto("A_news_kiosk_1", "City_NewsKiosk", ep)
	ancora_pacchetto("A_bench_1", "City_Bench", ep)
	# Il prop del pacchetto non ha collisione: edicola e panchina la ricevono qui.
	_solido("A_news_kiosk_1", Vector3(2.2, 2.4, 1.6), ep)
	_solido("A_bench_1", Vector3(1.9, .8, .6), ep)


## I file dei gusci e dei modelli montati, per caricarli in un thread prima di costruire a fette.
static func file_da_caricare() -> PackedStringArray:
	var file := PackedStringArray()
	for ep in ["before", "after"]:
		for nome: String in HALDEN:
			file.append(SETTORI % [nome, ep])
	file.append(SETTORI % ["hc_s5_flood", "after"])
	for modello: String in MODELLI_HALDEN:
		for ep in ["before", "after"]:
			if ResourceLoader.exists(MODELLI_METRO % [modello, ep]):
				file.append(MODELLI_METRO % [modello, ep])
	return file


## I modelli di Game/Metro/modelli montati a Halden Cross (stazione, metro.gd, allestimento, vissuto). Uno che manca
## qui si carica lo stesso, solo non in un thread (un fermo nella costruzione a fette sotto la Città).
const MODELLI_HALDEN := ["arrivals_board", "concourse_machines", "cordon_gate", "departure_board", "flood_debris_kit",
		"fuse_case", "gallery_fittings", "metro_car", "metro_car_cab", "platform_furniture", "queue_barrier_set",
		"relay_cabinet", "signal_desk", "sluice_valve", "staff_kitchenette", "store_door", "store_shelving",
		"ticket_office", "ticket_office_interior", "track_furniture", "track_gate", "tunnel_blocker", "tunnel_collapse",
		"tunnel_portal", "tunnel_segment", "tunnel_segment_niche", "waiting_bench_row", "washroom_set", "watertight_door"]


	# Niente sonde di riflesso: catturate una volta sola, all'avvio, prima che gusci e luci
	# fossero pronti, stampavano cunei neri su volte e pavimenti (banchine, sala pompe). I riflessi
	# vengono dal «cielo interno» di `sfondo()`.


## Il banco della cabina segnali sta con la schiena al muro sud e la console verso la stanza.
func _banco_al_muro(banco: Node3D) -> void:
	banco.rotation.y = PI
	banco.position.z = -126.32 - .62


## Ruota l'anta della porta stagna attorno al suo cardine: chiusa è la posa in cui l'anta è più
## sottile lungo Z (nel piano del telaio), aperta quella in cui sporge di più, verso il corridoio.
func _orienta_anta(porta: Node3D, chiusa: bool) -> void:
	var anta := porta.find_child("Door", true, false) as MeshInstance3D
	if anta == null:
		return
	var scelta := anta.rotation.y
	var migliore := INF if chiusa else -INF
	for gradi in [0.0, 90.0, -90.0, 180.0]:
		anta.rotation.y = deg_to_rad(gradi)
		var b: AABB = anta.transform * anta.get_aabb()
		var sporge := b.size.z
		# Chiusa: l'anta piatta che sta dentro il telaio (centro in X vicino a 0); le due pose
		# piatte hanno lo stesso spessore e senza questo termine vinceva quella dentro il muro.
		if chiusa:
			sporge += absf(b.get_center().x)
		# Aperta: l'anta deve sporgere dal lato del corridoio (Z locale positiva del telaio).
		if not chiusa and b.position.z + b.size.z * .5 < 0.0:
			continue
		if (chiusa and sporge < migliore) or (not chiusa and sporge > migliore):
			migliore = sporge
			scelta = anta.rotation.y
	anta.rotation.y = scelta


## Interno del gabbiotto: scrivania sotto il vetro dello sportello (l'operatore siede verso
## l'interno), lo sgabello dietro e l'orario sul muro di fondo. Coordinate nel gabbiotto: vetro
## dello sportello a +Z (faccia interna z 1,07), pavimento a y 0,078.
func _interno_biglietteria(gabbiotto: Node3D, ep: int) -> void:
	var t := gabbiotto.global_transform
	var n := _istanza(MODELLI_METRO % ["ticket_office_interior", "after" if ep == DOPO else "before"],
			t * Transform3D(Basis(Vector3.UP, PI), Vector3(-.78, .078, .732)), ep)
	var orario := n.find_child("Timetable", true, false) as Node3D
	if orario:
		orario.global_transform = t * Transform3D(Basis(), Vector3(-.45, .078 + 1.25, -1.066))
	# Nel Prima la lampada da tavolo è accesa: il gabbiotto non è più una scatola buia.
	if ep == PRIMA:
		var luce := OmniLight3D.new()
		luce.position = (t * Vector3(-.2, 1.12, .95))
		luce.light_color = Color("#ffd9a0")
		luce.light_energy = .9
		luce.omni_range = 2.6
		luce.shadow_enabled = true
		luce.layers = L._bit(PRIMA)
		luce.light_cull_mask = L.L_COMUNE | L._bit(PRIMA)
		L.add_child(luce)


func _cancello_prima() -> Node3D:
	for c: Node in L.get_children():
		if String(c.name).begins_with("track_gate_before"):
			return c.get_node("Leaf")
	return null


func _solido(nome_ancora: String, dim: Vector3, ep: int) -> void:
	var t := trasformazione(nome_ancora, ep)
	var corpo: StaticBody3D = L.blocco(t.origin + Vector3(0, dim.y * .5, 0), dim, null, ep)
	corpo.rotation.y = t.basis.get_euler().y


func _treno_halden() -> void:
	var tipi := {"A_car_south": "metro_car_cab", "A_car_mid": "metro_car", "A_car_north": "metro_car_cab"}
	for nome: String in ["A_car_south", "A_car_mid", "A_car_north"]:
		var c := ancora(nome, tipi[nome], PRIMA)
		c.set_meta("carrozza", true)
		carrozze.append(c)
		_luci_carrozza(c)
		var relitto := ancora(nome, tipi[nome], DOPO)
		opacizza_carrozza(relitto)
		# Il relitto del Dopo non ha corrente: le plafoniere (materiale emissivo) restano spente.
		var plafoniere := relitto.find_child("InteriorLights", true, false) as Node3D
		if plafoniere:
			plafoniere.visible = false


## La cassa delle carrozze usa l'atlante metallico (metallic 1): sottoterra, senza cielo da
## riflettere, la fiancata diventava nera anche sotto le plafoniere. La si rende vernice.
var _vernice_carrozza := {}


func opacizza_carrozza(c: Node3D) -> void:
	for m: Node in c.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if mat and mat.resource_name.begins_with("glass"):
				mi.set_surface_override_material(i, _vetro_carrozza(mat))
				continue
			if mat == null or not mat.resource_name.begins_with("hc_trim"):
				continue
			if not _vernice_carrozza.has(mat):
				var d := mat.duplicate() as BaseMaterial3D
				d.metallic = .3
				d.roughness = .8
				_vernice_carrozza[mat] = d
			mi.set_surface_override_material(i, _vernice_carrozza[mat])


## Il vetro fumé mantiene leggibili la banchina e la galleria sotto le luci di bordo.
var _vetri := {}


func _vetro_carrozza(mat: BaseMaterial3D) -> BaseMaterial3D:
	if _vetri.has(mat):
		return _vetri[mat]
	var v := StandardMaterial3D.new()
	v.resource_name = mat.resource_name + "_fume"
	v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	v.cull_mode = BaseMaterial3D.CULL_DISABLED
	v.albedo_color = Color(.42, .5, .48, .13) if mat.resource_name.ends_with("before") else Color(.3, .32, .28, .10)
	_vetri[mat] = v
	return v


func _luci_carrozza(c: Node3D) -> void:
	opacizza_carrozza(c)
	for z in [-5.0, 0.0, 5.0]:
		var luce := OmniLight3D.new()
		luce.light_color = Color("#f2f4ea")
		luce.light_energy = .9
		luce.omni_range = 6.5
		luce.omni_attenuation = 1.2
		luce.layers = L._bit(PRIMA)
		luce.light_cull_mask = L.L_COMUNE | L._bit(PRIMA)
		c.add_child(luce)
		luce.position = Vector3(0, 3.0, z)
	var sigla := c.get_node_or_null("DestinationSign") as Node3D
	if sigla and String(c.name).begins_with("metro_car_cab"):
		var t := insegna("SERVICE ANNEX", Vector3.ZERO, 0, .0034, Color("#ffb347"), PRIMA)
		t.reparent(c, false)
		t.position = sigla.position + Vector3(0, 0, .03)
		t.rotation = Vector3.ZERO


func _auto_strada() -> void:
	if not ha("A_city_car_1", DOPO):
		return
	var t := trasformazione("A_city_car_1", DOPO)
	L.metti("Vehicle_Sedan_Abandoned", t.origin, rad_to_deg(t.basis.get_euler().y), Vector3.ONE, DOPO, true)


func _carrozza_abbandonata() -> void:
	if not ha("A_abandoned_car_1", DOPO):
		return
	var t := trasformazione("A_abandoned_car_1", DOPO)
	var e := t.basis.get_euler()
	var n: Node3D = L.metti("Vehicle_MetroCar_Abandoned", t.origin, rad_to_deg(e.y), Vector3.ONE, DOPO, true)
	n.rotation = e


## La galleria nord dei due binari, a moduli. Il binario 2 è la galleria del viaggio.
func _gallerie_halden() -> void:
	var z0 := -126.0
	for ep in [PRIMA, DOPO]:
		modulo("tunnel_portal", Vector3(BINARIO_1, FERRO, z0), 0, ep)
		# Binario 2: il raccordo largo 10,7 m entrava nella cabina segnali (x > 10) con il suo
		# rivestimento e la sua collisione (muri invisibili, bulloni nei muri, tasti della console
		# irraggiungibili). Qui basta un modulo normale, largo 5,9 m: la testata è il muro di fondo
		# della banchina 2.
		modulo("tunnel_segment", Vector3(BINARIO_2, FERRO, z0 - 5.15), 0, ep)
	# Binario 1: cieco dopo 20 m nel Prima, crollato nel Dopo.
	for i in 2:
		modulo("tunnel_segment", Vector3(BINARIO_1, FERRO, z0 - 15.0 - i * 10.0), 0, PRIMA)
	modulo("tunnel_blocker", Vector3(BINARIO_1, FERRO, z0 - 31.0), 0, PRIMA)
	modulo("tunnel_collapse", Vector3(BINARIO_1, FERRO, z0 - 15.0), 0, DOPO)
	modulo("tunnel_collapse", Vector3(BINARIO_2, FERRO, z0 - 15.0), 0, DOPO)
	# Dietro i crolli del Dopo la galleria continua e poi si chiude: prima, dai lati del cumulo
	# (sotto la volta), si vedeva il vuoto.
	for asse in [BINARIO_1, BINARIO_2]:
		modulo("tunnel_segment", Vector3(asse, FERRO, z0 - 25.0), 0, DOPO)
		modulo("tunnel_blocker", Vector3(asse, FERRO, z0 - 31.0), 0, DOPO)
	# Binario 2: 18 moduli (180 m), una nicchia ogni quattro.
	for i in 18:
		var nome := "tunnel_segment_niche" if i % 4 == 3 else "tunnel_segment"
		modulo(nome, Vector3(BINARIO_2, FERRO, z0 - 15.0 - i * 10.0), 0, PRIMA)
	modulo("tunnel_blocker", Vector3(BINARIO_2, FERRO, z0 - 10.0 - 18 * 10.0 - 1.0), 0, PRIMA)


## Le superfici del modulo si vedono solo dal lato interno (le facce del rivestimento
## guardano l'asse della galleria).
func _solo_da_dentro(n: Node3D) -> void:
	# Anelli d'acciaio, mattoni della testata e bulloni (Fittings) sono pieni: il portale è largo
	# 10,7 m e arriverebbe dentro la cabina segnali (x > 10), dove i bulloni restavano come
	# pallini argentati nei muri.
	for nome in ["Joints", "Headwall", "Fittings"]:
		var pezzo := n.find_child(nome, true, false) as Node3D
		if pezzo:
			pezzo.visible = false
	for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			var d := m.duplicate() as BaseMaterial3D
			d.cull_mode = BaseMaterial3D.CULL_BACK
			(mi as MeshInstance3D).set_surface_override_material(i, d)


## Testi dei tabelloni delle partenze: il gioco li scrive sullo schermo `Screen`.
func _tabelloni_halden() -> void:
	var testi := {
		"A_departure_board_1": "LINE S   SERVICE ANNEX   06:00   P2\nALL OTHER SERVICES SUSPENDED",
		"A_departure_board_2": "1  SERVICE SUSPENDED\n2  LINE S  T.O. SPECIAL",
		"A_departure_board_3": "PLATFORM 1\nSERVICE SUSPENDED",
		"A_departure_board_4": "LINE S  SERVICE ANNEX\n06:00   T.O. SPECIAL",
	}
	for c: Node in L.get_children():
		var s := String(c.name)
		if not s.begins_with("departure_board_before"):
			continue
		var schermo := c.get_node_or_null("Screen") as Node3D
		if schermo == null:
			continue
		var p := (c as Node3D).global_position
		var piu_vicino := ""
		var distanza := INF
		for k: String in testi:
			var d := punto(k, PRIMA).distance_to(p)
			if d < distanza:
				distanza = d
				piu_vicino = k
		var t := insegna(testi[piu_vicino], Vector3.ZERO, 0, .0026, Color("#ffb347"), PRIMA)
		t.reparent(c, false)
		t.position = schermo.position + Vector3(0, 0, .02)
		t.rotation = Vector3.ZERO


func allestisci_annex() -> void:
	for ep in [PRIMA, DOPO]:
		for nome: String in ANNEX:
			guscio(nome, ep)
		ancora("A_reception_desk_1", "reception_desk", ep)
		var cancello := ancora("A_maglock_gate_1", "maglock_gate", ep)
		if ep == PRIMA:
			anta_magnetica = cancello.get_node_or_null("Leaf")
		else:
			# Nel Dopo l'anta pendeva in diagonale ai piedi della scala (il giocatore ci restava
			# incastrato) e girata verso la rampa entrava nei gradini, che salgono. È spalancata
			# dall'altra parte, nell'atrio, dove il pavimento è piano: dalla cerniera (ovest) verso
			# sud-ovest, fuori dal vano e dal passaggio.
			var anta := cancello.get_node_or_null("Leaf") as Node3D
			if anta:
				anta.rotation.y = deg_to_rad(175.0)
	ancora("A_luggage_nt065_1", "luggage_nt065", PRIMA)
	var tipi := {"A_car_south": "metro_car_cab", "A_car_mid": "metro_car", "A_car_north": "metro_car_cab"}
	for nome: String in ["A_car_south", "A_car_mid", "A_car_north"]:
		var c := ancora(nome, tipi[nome], PRIMA)
		carrozze.append(c)
		_luci_carrozza(c)
	# Gallerie: a nord quella d'arrivo (il treno, girato rispetto a Halden, arriva andando avanti
	# verso +Z e frena per 60 m), a sud un tratto cieco.
	for ep in [PRIMA, DOPO]:
		modulo("tunnel_portal", Vector3(0, -1.05, 0), 180, ep)
		modulo("tunnel_segment", Vector3(0, -1.05, 15.0), 180, ep)
		modulo("tunnel_blocker", Vector3(0, -1.05, 21.0), 180, ep)
		modulo("tunnel_portal", Vector3(0, -1.05, -54.0), 0, ep)
		# 10 moduli: il treno d'arrivo parte dal nero 85 m prima dell'arresto e la sua coda
		# deve restare in galleria.
		for i in 10:
			modulo("tunnel_segment", Vector3(0, -1.05, -69.0 - i * 10.0), 0, ep)
		modulo("tunnel_blocker", Vector3(0, -1.05, -165.0), 0, ep)
	for ep in [PRIMA, DOPO]:
		for nome in nomi("L_", ep):
			_luce(nome, punto(nome, ep), ep)
	# L'anta sfondata del posto di blocco è a terra, spessa 20 cm: il giocatore non sale i
	# gradini, quindi le si dà una rampa sui due lati percorsi.
	smussa("ax_a3_stair_checkpoint_after/BlastLeaf", DOPO)


## Rampe di collisione sui lati nord e sud di un ostacolo basso a terra (fino a 35 cm), così che
## lo si possa scavalcare camminando, come si vede.
func smussa(percorso: String, ep: int) -> void:
	var corpo := L.get_node_or_null(percorso) as CollisionObject3D
	if corpo == null:
		push_error("Ostacolo da smussare mancante: " + percorso)
		return
	var limiti := AABB()
	var primo := true
	for f: Node in corpo.get_children():
		if f is CollisionShape3D:
			var m := (f as CollisionShape3D).shape.get_debug_mesh()
			var b: AABB = (f as CollisionShape3D).global_transform * m.get_aabb()
			limiti = b if primo else limiti.merge(b)
			primo = false
	var cima := limiti.end.y
	var base := limiti.position.y
	if cima - base > .35:
		return
	var x := limiti.get_center().x
	var largo := limiti.size.x
	for lato in [-1.0, 1.0]:
		var bordo: float = limiti.get_center().z + lato * limiti.size.z * .5
		L.rampa(Vector3(x, base, bordo + lato * .9), Vector3(x, cima, bordo - lato * .05), largo, ep)


# --- Luci --------------------------------------------------------------------------------------

## Una luce per ogni `L_` (direttiva §0.5). Nel Prima sono tutte accese; nel Dopo restano solo
## le lampade d'emergenza dell'atrio, il raggio dalla volta crepata, la lanterna del bivacco e
## la luce del giorno. La galleria di servizio nel Dopo è buia: si va con la torcia.
func _luce(nome: String, p: Vector3, ep: int, intensita := 1.0) -> void:
	var tipo := nome.split("_")[1]
	var colore := Color("#eef2e6")
	var energia := 1.0
	var raggio := 7.5
	var sopra := false
	match tipo:
		"strip":
			colore = Color("#eef2e6")
			energia = .95
			raggio = 8.0
			sopra = true
		"globe":
			colore = Color("#ffd9a0")
			energia = .85
			raggio = 6.5
			sopra = true
		"spot":
			colore = Color("#ffe2b0")
			energia = 1.2
			raggio = 9.0
			sopra = true
		"emergency":
			colore = Color("#ffe8c8")
			energia = .45
			raggio = 5.0
		"sign":
			colore = Color("#7dff9a")
			energia = .35
			raggio = 3.0
		"daylight":
			colore = Color("#d8e6dc")
			energia = 1.6
			raggio = 14.0
	if ep == DOPO:
		match tipo:
			"emergency":
				# Nell'atrio le lampade d'emergenza sono ancora rosse e vive; sotto (corridoi,
				# banchine, galleria) restano accese a tratti, fioche: segnano la strada.
				colore = Color("#d9806a")
				energia = .4
				if p.y < -6.0:
					energia = .3
					raggio = 5.0
			"spot":
				# Il raggio di luce dalla volta crepata del nido.
				colore = Color("#c8d8cf")
				energia = .9
			"globe":
				# La lanterna del bivacco (cabina segnali); i lampioni della strada sono spenti.
				if p.y > -2.0:
					return
				colore = Color("#ffc27a")
				energia = .7
				raggio = 4.5
			"daylight":
				pass
			_:
				return
	var luce := OmniLight3D.new()
	luce.position = p + (Vector3.DOWN * .25 if sopra else Vector3.ZERO)
	luce.light_color = colore
	luce.light_energy = energia * intensita
	luce.omni_range = raggio * (.8 if intensita < 1.0 else 1.0)
	luce.omni_attenuation = 1.25
	luce.distance_fade_enabled = true
	luce.distance_fade_begin = 45.0
	luce.distance_fade_length = 10.0
	luce.layers = L._bit(ep)
	luce.light_cull_mask = L.L_COMUNE | L._bit(ep)
	# Senza ombre la luce passa i muri: le lampade vicine alle stanze piccole le proiettano
	# (prima la luce rossa d'emergenza dell'atrio macchiava i muri dello spogliatoio).
	var fioca := ep == DOPO and tipo == "emergency" and p.y < -6.0
	if (ep == DOPO and not fioca) or _vicino_a_stanza(p, raggio):
		luce.shadow_enabled = true
		luce.shadow_bias = .06
		luce.distance_fade_shadow = 25.0
	L.add_child(luce)
	luci.append(luce)


## Nel Prima la stazione funziona (il lockdown delle 05:30 l'ha chiusa, non spenta): i neon di servizio dove i
## gusci non hanno lampade. Zone trovate con Game/Prove/sonda_buio_prima.gd: corridoio inferiore (S5), sala pompe
## (S6), bordo della banchina 1, galleria di servizio (S9), lato sud dell'atrio (S2), spogliatoio (S3). Ogni
## neon va sul soffitto vero sopra il punto (un raggio verso l'alto): va chiamato con le collisioni pronte.
const NEON_PRIMA := [
	Vector3(-22, -14, -59.3), Vector3(-14, -14, -59.3), Vector3(-6, -14, -59.3), Vector3(4, -15, -59.3),
	Vector3(11, -15.6, -59.3), Vector3(18, -15.6, -59.3), Vector3(25, -15.6, -59.3), Vector3(32.5, -15.6, -59.3),
	Vector3(-31.5, -14, -59.5),
	Vector3(-12, -14, -70), Vector3(-12, -14, -82), Vector3(-12, -14, -94), Vector3(-12, -14, -106), Vector3(-12, -14, -118),
	Vector3(13, -14, -70),
	Vector3(33.5, -14, -70), Vector3(33.5, -14, -80), Vector3(33.5, -14, -90), Vector3(33.5, -14, -100),
	Vector3(33.5, -14, -110), Vector3(33.5, -14, -120),
	Vector3(-9, -5, -13.5), Vector3(0, -5, -13.5), Vector3(9, -5, -13.5),
	Vector3(18, -5, -31),
]


func neon_prima() -> void:
	var spazio := L.get_world_3d().direct_space_state
	var maschera: int = L.L_COMUNE | L.L_EPOCA[PRIMA]
	var tubo := StandardMaterial3D.new()
	tubo.albedo_color = Color("#dfe7d8")
	tubo.emission_enabled = true
	tubo.emission = Color("#e6f0dc")
	tubo.emission_energy_multiplier = 1.6
	var cassa: StandardMaterial3D = L._mat(Color("#2f3a33"), .6, .4)
	for q: Vector3 in NEON_PRIMA:
		var su := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.0, q + Vector3.UP * 9.0, maschera))
		if su.is_empty():
			continue
		var cima: Vector3 = su.position
		# Nel verso del passaggio: il corridoio inferiore e il fondo dell'atrio corrono lungo X.
		var lungo_x: bool = absf(q.z + 59.3) < 1.0 or absf(q.z + 13.5) < 1.0
		var cassa_dim := Vector3(1.3, .1, .16) if lungo_x else Vector3(.16, .1, 1.3)
		var tubo_dim := Vector3(1.2, .03, .05) if lungo_x else Vector3(.05, .03, 1.2)
		L.blocco(cima + Vector3(0, -.05, 0), cassa_dim, cassa, PRIMA, false)
		L.blocco(cima + Vector3(0, -.11, 0), tubo_dim, tubo, PRIMA, false)
		_luce("L_strip_servizio", cima, PRIMA)


const STANZE := [Rect2(15, -34.4, 6, 8.4), Rect2(-38, -65, 12, 12), Rect2(10, -133.5, 8, 8),
		Rect2(30, -62, 9, 6), Rect2(-22, -38, 13.5, 24)]


func _vicino_a_stanza(p: Vector3, raggio: float) -> bool:
	for r: Rect2 in STANZE:
		if r.grow(raggio * .8).has_point(Vector2(p.x, p.z)):
			return true
	return false


## Sonde di riflesso, una coppia (Prima, Dopo) per stanza: senza il cielo da riflettere i metalli
## (tornelli, acciaio, specchi) diventavano neri. Ogni sonda vede e illumina solo la sua epoca.
const SONDE_HALDEN := [
	[Vector3(0, -2.9, -22.4), Vector3(30, 4.2, 24)], [Vector3(0, -2.5, -5.2), Vector3(5.2, 5.5, 10.4)],
	[Vector3(18.15, -3.5, -30.2), Vector3(5.7, 3, 8.4)],
	[Vector3(2, -12.6, -59), Vector3(56, 4, 6)], [Vector3(-32, -11.75, -59), Vector3(12, 4.5, 12)],
	[Vector3(-11.75, -11, -96), Vector3(12.5, 8, 60)], [Vector3(9.65, -11, -96), Vector3(10.7, 8, 60)],
	[Vector3(33.5, -12.6, -95), Vector3(7, 4, 70)], [Vector3(14, -12.5, -129.5), Vector3(8, 3, 8)],
]
const SONDE_ANNEX := [
	[Vector3(-3, 2, -27), Vector3(11.1, 7.5, 54)], [Vector3(-15.25, 2, -26), Vector3(13.5, 4, 24)],
	[Vector3(-16, 6, -56), Vector3(10, 12, 36)],
]


func sonde(aree: Array) -> void:
	for area: Array in aree:
		for ep in [PRIMA, DOPO]:
			var s := ReflectionProbe.new()
			s.position = area[0]
			s.size = area[1]
			s.box_projection = true
			s.interior = true
			s.update_mode = ReflectionProbe.UPDATE_ONCE
			s.cull_mask = L.L_COMUNE | L._bit(ep)
			s.reflection_mask = L.L_COMUNE | L._bit(ep)
			s.layers = L._bit(ep)
			L.add_child(s)


## Sottoterra lo sfondo non è il cielo: qualsiasi fessura tra i pezzi resta buia.
## Il sole illumina solo quello che sta all'aperto (livello 8): sottoterra la sua ombra a
## mappa lasciava passare strisce di luce dalle fessure tra muri e volte. Va chiamata dopo
## l'arredo. `quota`: sopra questa altezza un oggetto è all'aperto.
const L_APERTO := 8
var _sole_fuori := false


func sole_fuori(quota: float, gusci_aperti: Array) -> void:
	for v: Node in L.find_children("*", "GeometryInstance3D", true, false):
		var g := v as GeometryInstance3D
		var aperto := false
		for nome: String in gusci_aperti:
			if String(g.get_path()).contains(nome):
				aperto = true
		if not aperto:
			var b: AABB = g.global_transform * g.get_aabb()
			aperto = b.get_center().y > quota and b.size.length() < 40.0
		if aperto:
			g.layers |= L_APERTO
	_sole_fuori = true
	_maschera_sole()


func _maschera_sole() -> void:
	if not _sole_fuori:
		return
	# L'arma in mano prende il sole solo quando si è fuori.
	L.sole.light_cull_mask = L_APERTO | (0 if _sotto else 256)


## Sottoterra i metalli non hanno niente da riflettere: con i riflessi spenti ogni superficie
## metallica (l'atlante dei gusci, tornelli, pompe, carrozze, ringhiere) diventava nera. Sotto si
## riflette un «cielo interno» uniforme e fioco, del colore delle sale (piastrelle sopra, pavimento
## sotto); fuori il cielo vero.
var _cieli_esterni := {}
var _cieli_interni: Array[Sky] = []


func _cielo_interno(ep: int) -> Sky:
	if _cieli_interni.is_empty():
		var tinte := [[Color("#bdbbab"), Color("#8f9187"), Color("#4b4b45"), .55],
				[Color("#728077"), Color("#535f57"), Color("#262c28"), .45]]
		for t: Array in tinte:
			var img := Image.create(8, 32, false, Image.FORMAT_RGB8)
			for y in 32:
				var v := float(y) / 31.0
				var c: Color = (t[0] as Color).lerp(t[1], v * 2.0) if v < .5 else (t[1] as Color).lerp(t[2], (v - .5) * 2.0)
				for x in 8:
					img.set_pixel(x, y, c)
			var pano := PanoramaSkyMaterial.new()
			pano.panorama = ImageTexture.create_from_image(img)
			pano.energy_multiplier = t[3]
			var cielo := Sky.new()
			cielo.sky_material = pano
			cielo.radiance_size = Sky.RADIANCE_SIZE_32
			_cieli_interni.append(cielo)
	return _cieli_interni[ep]


func sfondo(sotto: bool) -> void:
	if sotto == _sotto and not _cieli_esterni.is_empty():
		return
	_sotto = sotto
	_maschera_sole()
	for i in L.ambienti.size():
		var amb: Environment = L.ambienti[i]
		if not _cieli_esterni.has(i):
			_cieli_esterni[i] = amb.sky
		amb.background_mode = Environment.BG_COLOR if sotto else Environment.BG_SKY
		amb.background_color = Color("#050606")
		amb.sky = _cielo_interno(i) if sotto else _cieli_esterni[i]
		amb.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
