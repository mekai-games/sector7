extends RefCounted
## Il raccordo fra la trincea della Line 2 su Calder Square (Game/Citta/metro_citta.gd) e l'atrio biglietti di
## Halden Cross (Game/Metro, settore S2): il portale nel fondo della trincea, la saracinesca e la rampa coperta
## che scende da y -2,3 a -5 fino all'apertura sud dell'atrio (z -10,4 dalla testa delle scale).
##
## Lo costruiscono uguale i due livelli, ognuno nelle sue coordinate: la Città con l'origine nella testa delle
## scale (0, 0, -124), il Metro nella sua origine (la bocca della scala di Halden Cross). Così, quando la
## saracinesca del Dopo crolla alle spalle di chi è sceso, il Metro prende il posto della Città nello stesso
## punto, con la stessa geometria intorno (citta.gd, `_scendi_nella_metro`; metro.gd, `prendi_il_posto_della_citta`).
##
## Niente materiali triplanari «del mondo»: le due copie stanno in punti diversi del mondo e allo scambio le
## texture salterebbero. Qui la triplanare è nelle coordinate dell'oggetto.

const PRIMA := 0
const DOPO := 1
const COMUNE := -1
## Il filo del portale (fine della trincea della Città, inizio della scala coperta S1 del Metro).
const PORTALE_Z := -6.2
const SOGLIA_Y := -2.3
## Dove finisce il pianerottolo e comincia la scala; dove la scala arriva all'atrio (y -5).
const SCALA_Z := -6.95
const ATRIO_Z := -10.4
const ATRIO_Y := -5.0
const GRADINI := 16
const LARGO := 2.6
const TRINCEA := 2.2
## La saracinesca: filo, cassonetto (sotto l'architrave), altezza da chiusa; nel Dopo è incastrata in alto.
const SERRANDA_Z := -6.42
const SERRANDA_CIMA := -.15
const SERRANDA_CHIUSA := SERRANDA_CIMA - SOGLIA_Y
const SERRANDA_APERTA := .3
## Oltre la soglia del portale: chi ci arriva nel Dopo fa crollare la saracinesca.
const OLTRE_Z := SERRANDA_Z - .7

static var _materiali := {}

var l: Node3D
var o: Vector3
var _maglia_serranda: BoxMesh
var _serranda: MeshInstance3D
var _barra: MeshInstance3D
var _corpo_serranda: StaticBody3D
var chiusa := false


## `origine`: la testa delle scale nel livello. `chiusa_dopo`: nel Metro la saracinesca del Dopo è già giù.
func _init(livello: Node3D, origine: Vector3, chiusa_dopo: bool) -> void:
	l = livello
	o = origine
	chiusa = chiusa_dopo


## `fondale`: in fondo alla rampa un nero senza luce (nella Città oltre non c'è niente: lì c'è l'atrio vero).
func costruisci(fondale: bool) -> void:
	var cemento := _pbr("res://Game/Fase1/texture/pbr/concrete_wall_006/concrete_wall_006_", Color("#8f8b80"), 1.6)
	# Dentro la scala coperta non arriva la luce del giorno: niente luce ambiente né nebbia chiara, solo la lampada
	# rossa e la torcia. Così è buia uguale vista dalla trincea (Città) e da sotto (Metro, dove l'ambiente è quasi nero).
	var dentro := _pbr("res://Game/Fase1/texture/pbr/concrete_wall_006/concrete_wall_006_", Color("#8f8b80"), 1.6, true)
	var pavimento := _pbr("res://Game/Deposito/texture/pbr/concrete_floor_damaged_01/concrete_floor_damaged_01_",
			Color("#6d6a62"), 1.4, true)
	var ruggine := _pbr("res://Game/Deposito/texture/pbr/rusty_metal_shutter/rusty_metal_shutter_", Color("#7a5f3e"), 1.0)
	var vernice := _pbr("res://Game/Deposito/texture/pbr/painted_metal_shutter/painted_metal_shutter_", Color("#c7a32a"), 1.0)
	var ferro := _colore(Color("#2a2826"), .55, .6)
	# Il portale: architrave a filo del lastricato, stipiti dove la trincea (4,4 m) si allarga alla scala (5,2 m).
	_scatola(Vector3(-LARGO, SERRANDA_CIMA, PORTALE_Z - .4), Vector3(LARGO, 0.0, PORTALE_Z), cemento, COMUNE, true)
	for s in [-1.0, 1.0]:
		_scatola(Vector3(s * TRINCEA, SOGLIA_Y - .05, PORTALE_Z - .4), Vector3(s * (LARGO + .3), SERRANDA_CIMA, PORTALE_Z),
				cemento, COMUNE, true)
		# Le guide della saracinesca.
		_scatola(Vector3(s * (TRINCEA + .02), SOGLIA_Y, SERRANDA_Z - .05), Vector3(s * (TRINCEA + .09), SERRANDA_CIMA,
				SERRANDA_Z + .05), ferro, COMUNE, false)
		# Le pareti della scala coperta.
		_scatola(Vector3(s * LARGO, ATRIO_Y - .2, PORTALE_Z - .4), Vector3(s * (LARGO + .3), 0.0, ATRIO_Z - .05),
				dentro, COMUNE, true)
	# Pianerottolo e scala: quindici alzate da 17 cm, in una sola maglia; sotto, la rampa di collisione.
	_scatola(Vector3(-LARGO, SOGLIA_Y - .3, PORTALE_Z - .02), Vector3(LARGO, SOGLIA_Y, SCALA_Z), pavimento, COMUNE, true)
	_scala(pavimento)
	_rampa(Vector3(0, SOGLIA_Y, SCALA_Z), Vector3(0, ATRIO_Y, ATRIO_Z), LARGO * 2.0)
	# Il soffitto: piano sotto il lastricato, poi parallelo alla scala, 2,4 m sopra i gradini.
	var piega := Vector3(0, -.15, SCALA_Z - .3)
	var fondo := Vector3(0, ATRIO_Y + 2.4, ATRIO_Z)
	_scatola(Vector3(-LARGO, piega.y, PORTALE_Z - .4), Vector3(LARGO, piega.y + .12, piega.z), dentro, COMUNE, false)
	_lastra(piega, fondo, LARGO * 2.0 + .6, .12, dentro)
	# Sopra l'apertura dell'atrio, fino al suo soffitto (-0,8): dietro il muro dell'atrio, se è più basso.
	_scatola(Vector3(-LARGO, fondo.y, ATRIO_Z + .1), Vector3(LARGO, -.8, ATRIO_Z - .02), dentro, COMUNE, false)
	# La luce rossa d'emergenza sul soffitto, a metà scala: la stessa nei due livelli.
	var lampada := Vector3(0, -1.62, -9.0)
	_scatola(lampada + Vector3(-.16, -.05, -.08), lampada + Vector3(.16, .06, .08),
			_colore(Color("#c81e10"), .3, 0.0, 1.4), COMUNE, false)
	var luce := OmniLight3D.new()
	luce.light_color = Color("#ff2a18")
	luce.light_energy = .75
	luce.omni_range = 5.5
	luce.position = o + lampada + Vector3(0, -.25, 0)
	l.add_child(luce)
	# Accesa solo nel Dopo: nel Prima, il lockdown delle 05:58, ci sono i neon a mezza potenza dell'atrio.
	l._strato(luce, DOPO)
	# Prima: un neon a mezza potenza sul soffitto della scala, come quelli della scala d'ingresso di Halden Cross.
	var neon_p := Vector3(0, -2.05, -9.6)
	_scatola(neon_p + Vector3(-.6, -.04, -.06), neon_p + Vector3(.6, .04, .06),
			_colore(Color("#e6f0dc"), .4, 0.0, 1.6), PRIMA, false)
	var neon := OmniLight3D.new()
	neon.light_color = Color("#dfe9da")
	neon.light_energy = .7
	neon.omni_range = 7.5
	neon.position = o + neon_p + Vector3(0, -.3, 0)
	l.add_child(neon)
	l._strato(neon, PRIMA)
	if fondale:
		var nero := StandardMaterial3D.new()
		nero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		nero.albedo_color = Color.BLACK
		# Solido: nella Città oltre non c'è niente (si arriva qui solo se la saracinesca non è crollata).
		_scatola(Vector3(-LARGO, ATRIO_Y - .2, ATRIO_Z - .05), Vector3(LARGO, fondo.y + .05, ATRIO_Z - .1), nero, COMUNE, true)
	# Prima: il lockdown delle 05:30, giù fino a terra e chiusa coi lucchetti.
	_scatola(Vector3(-TRINCEA - .05, SOGLIA_Y + .08, SERRANDA_Z - .03),
			Vector3(TRINCEA + .05, SERRANDA_CIMA, SERRANDA_Z + .03), vernice, PRIMA, false)
	_scatola(Vector3(-TRINCEA - .05, SOGLIA_Y, SERRANDA_Z - .05),
			Vector3(TRINCEA + .05, SOGLIA_Y + .08, SERRANDA_Z + .05), ferro, PRIMA, false)
	for x in [-1.4, 1.4]:
		for verso in [-1.0, 1.0]:
			_scatola(Vector3(x - .05, SOGLIA_Y + .02, SERRANDA_Z + verso * .05),
					Vector3(x + .05, SOGLIA_Y + .14, SERRANDA_Z + verso * .09), _colore(Color("#b0a890"), .4, .8),
					PRIMA, false)
	_scatola(Vector3(-TRINCEA, SOGLIA_Y, SERRANDA_Z - .03), Vector3(TRINCEA, SERRANDA_CIMA, SERRANDA_Z + .03), null, PRIMA, true)
	# Dopo: arrugginita, incastrata in alto; crolla (`cala`) dietro a chi scende.
	_maglia_serranda = BoxMesh.new()
	_serranda = MeshInstance3D.new()
	_serranda.mesh = _maglia_serranda
	_serranda.material_override = ruggine
	_barra = MeshInstance3D.new()
	var barra := BoxMesh.new()
	barra.size = Vector3(TRINCEA * 2.0 + .1, .07, .09)
	_barra.mesh = barra
	_barra.material_override = ferro
	var sostegno := Node3D.new()
	sostegno.position = o + Vector3(0, 0, SERRANDA_Z)
	sostegno.rotation.z = deg_to_rad(0.0 if chiusa else 1.4)
	l.add_child(sostegno)
	sostegno.add_child(_serranda)
	sostegno.add_child(_barra)
	l._strato(sostegno, DOPO)
	_serranda.set_meta("mobile", true)
	_barra.set_meta("mobile", true)
	_corpo_serranda = _scatola(Vector3(-TRINCEA, SOGLIA_Y, SERRANDA_Z - .03), Vector3(TRINCEA, SERRANDA_CIMA,
			SERRANDA_Z + .03), null, DOPO, true)
	if not chiusa:
		_corpo_serranda.collision_layer = 0
	_altezza(SERRANDA_CHIUSA if chiusa else SERRANDA_APERTA)


## Chi è sceso oltre la soglia, nel sistema del livello (coordinate locali del livello).
func oltre(p: Vector3) -> bool:
	return p.z < o.z + OLTRE_Z and p.y < o.y + SOGLIA_Y + 1.0 and absf(p.x - o.x) < LARGO


## La saracinesca del Dopo crolla in `durata` secondi; `chiusa_ora` alla battuta.
func cala(durata: float, chiusa_ora: Callable) -> void:
	var tw := l.create_tween()
	tw.tween_method(_altezza, SERRANDA_APERTA, SERRANDA_CHIUSA, durata).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		chiusa = true
		_corpo_serranda.collision_layer = l.L_EPOCA[DOPO]
		chiusa_ora.call())


func _altezza(h: float) -> void:
	_maglia_serranda.size = Vector3(TRINCEA * 2.0 + .1, h, .05)
	_serranda.position = Vector3(0, SERRANDA_CIMA - h * .5, 0)
	_barra.position = Vector3(0, SERRANDA_CIMA - h, 0)


# --- Geometria -------------------------------------------------------------------------------------

## Parallelepipedo dagli estremi `a` e `b` (relativi alla testa delle scale).
func _scatola(a: Vector3, b: Vector3, m: Material, ep: int, solido: bool) -> StaticBody3D:
	var minimo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var dim := (a - b).abs()
	var corpo := StaticBody3D.new()
	corpo.position = o + minimo + dim * .5
	if m:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = dim
		mesh.mesh = box
		mesh.material_override = m
		corpo.add_child(mesh)
	if solido:
		var forma := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dim
		forma.shape = shape
		corpo.add_child(forma)
	l.add_child(corpo)
	l._strato(corpo, ep)
	return corpo


## I gradini, pieni fino alla quota dell'atrio, in una maglia sola.
func _scala(m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alzata := (SOGLIA_Y - ATRIO_Y) / GRADINI
	var pedata := (SCALA_Z - ATRIO_Z) / GRADINI
	for i in GRADINI:
		var cima := SOGLIA_Y - (i + 1) * alzata
		var box := BoxMesh.new()
		box.size = Vector3(LARGO * 2.0, cima - (ATRIO_Y - .2), pedata + .01)
		st.append_from(box, 0, Transform3D(Basis(), Vector3(0, (cima + ATRIO_Y - .2) * .5,
				SCALA_Z - (i + .5) * pedata)))
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = m
	mesh.position = o
	l.add_child(mesh)
	l._strato(mesh, COMUNE)


## Rampa di collisione dalla superficie `da` alla superficie `a`.
func _rampa(da: Vector3, a: Vector3, larghezza: float) -> void:
	var corpo := StaticBody3D.new()
	l.add_child(corpo)
	corpo.look_at_from_position(o + (da + a) * .5, o + a, Vector3.UP)
	var forma := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(larghezza, .3, da.distance_to(a))
	forma.shape = shape
	forma.position.y = -.15
	corpo.add_child(forma)
	l._strato(corpo, COMUNE)


## Lastra inclinata da `da` ad `a` (il soffitto della scala): la faccia di sotto passa per i due punti.
func _lastra(da: Vector3, a: Vector3, larghezza: float, spessore: float, m: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(larghezza, spessore, da.distance_to(a))
	mesh.mesh = box
	mesh.material_override = m
	l.add_child(mesh)
	mesh.look_at_from_position(o + (da + a) * .5, o + a, Vector3.UP)
	mesh.translate_object_local(Vector3(0, spessore * .5, 0))
	l._strato(mesh, COMUNE)


# --- Materiali (condivisi dalle due copie, caricati una volta) ----------------------------------------

static func _pbr(radice: String, tinta: Color, metri: float, senza_ambiente := false) -> StandardMaterial3D:
	var chiave := radice + ("|dentro" if senza_ambiente else "")
	if _materiali.has(chiave):
		return _materiali[chiave]
	var m := StandardMaterial3D.new()
	m.albedo_color = tinta
	m.albedo_texture = load(radice + "diff.jpg")
	m.normal_enabled = true
	m.normal_texture = load(radice + "nor_gl.jpg")
	m.roughness_texture = load(radice + "rough.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3.ONE / metri
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.disable_ambient_light = senza_ambiente
	m.disable_fog = senza_ambiente
	_materiali[chiave] = m
	return m


static func _colore(c: Color, ruvidita: float, metallo := 0.0, emissione := 0.0) -> StandardMaterial3D:
	var chiave := "%s|%.2f|%.2f|%.2f" % [c.to_html(), ruvidita, metallo, emissione]
	if _materiali.has(chiave):
		return _materiali[chiave]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = ruvidita
	m.metallic = metallo
	if emissione > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emissione
	_materiali[chiave] = m
	return m
