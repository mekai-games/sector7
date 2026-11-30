extends RefCounted
## Costruttore della città (Fase 3). Carica i modelli dei kit del progetto, mette i moduli delle
## facciate in MultiMesh per epoca, costruisce blocchi, pavimenti, grattacieli (anche inclinati e
## spezzati nel Dopo) e cartelli. Tutto quello che crea è figlio del livello.
##
##   kit(nome, p, yaw, ep, solido)       modello Overgrown City (moduli del quartiere, moduli, Overgrown)
##   coppia(base, p, yaw, solido)        pezzo del pacchetto Sector 7: base_Prima nel Prima, base_Dopo nel Dopo
##   lotto(nome, xf, ep)                 modulo da disegnare in MultiMesh (chiudi_lotti() a fine costruzione)
##   palazzo(...)                        facciate a moduli 4 × 3,5 m: Intact nel Prima, Damaged/Collapsed nel Dopo
##   grattacielo(...)                    torre a moduli con inclinazione e cima spezzata nel Dopo
##   blocco(...), pavimento(...)         geometria semplice (con collisione)

const SCRITTE := preload("res://Game/Nucleo/scritte.gd")
const PRIMA := 0
const DOPO := 1
const COMUNE := -1
const CARTELLE_KIT := ["res://Game/Mappa/moduli_quartiere/SM_OC_", "res://Game/Mappa/moduli/SM_OC_",
		"res://Overgrown/assets/SM_OC_"]
const PACCHETTI := ["res://Game/Mondo/pacchetto/SM_OC_", "res://Game/Mappa/moduli_quartiere/settore7/SM_OC_"]
const VISSUTA := preload("res://Game/Fase1/effetti/superficie_vissuta.gdshader")
const CARTELLE_PBR := ["res://Game/Fase1/texture/pbr/", "res://Game/Deposito/texture/pbr/"]
const ALTEZZA_PIANO := 3.5
const MATERIALI_PRIMA := preload("res://Game/Atmosfera/materiali_prima.gd")
## Torri del kit che nascono già rotte: nel Prima al loro posto c'è la sorella integra.
const TORRI_SOLO_DOPO := {"GlassFault": "GlassTower", "ConcreteDrift": "ConcreteHabitat"}
const ORDINE := ["N", "E", "S", "O"]

var l: Node3D
var cache := {}
var lotti := {}
var mesh_cache := {}
## I lotti di moduli: il dettaglio pieno fino a LOTTO_VICINO metri, la versione semplificata fino a LOTTO_FINE.
const LOTTO_VICINO := 80.0
const LOTTO_FINE := 260.0
var materiali := {}
## Volumi solidi dei palazzi (per la pianta e per le prove).
var sagome: Array[AABB] = []


func _init(livello: Node3D) -> void:
	l = livello


# --- Modelli ------------------------------------------------------------------------------

func _trova(nome: String) -> PackedScene:
	if cache.has(nome):
		return cache[nome]
	var trovata: PackedScene = null
	for cartella in CARTELLE_KIT:
		for estensione in [".gltf", ".glb"]:
			if trovata == null and ResourceLoader.exists(cartella + nome + estensione):
				trovata = load(cartella + nome + estensione)
	for cartella in PACCHETTI:
		if trovata == null and ResourceLoader.exists(cartella + nome + ".glb"):
			trovata = load(cartella + nome + ".glb")
	cache[nome] = trovata
	return trovata


func _scena(nome: String) -> PackedScene:
	var trovata := _trova(nome)
	if trovata == null:
		push_warning("kit_citta: modello mancante " + nome)
	return trovata


func esiste(nome: String) -> bool:
	return _trova(nome) != null


## Modello del kit Overgrown City. Nel Prima i materiali si ripuliscono, le foglie prendono il vento.
## `distanza` 0 = automatica (oggetti piccoli spariscono prima).
func kit(nome: String, p: Vector3, yaw := 0.0, ep := COMUNE, solido := false, scala := Vector3.ONE,
		distanza := 0.0) -> Node3D:
	var scena := _scena(nome)
	if scena == null:
		return Node3D.new()
	var item: Node3D = scena.instantiate()
	l.add_child(item)
	item.position = p
	item.rotation.y = deg_to_rad(yaw)
	item.scale = scala
	var grande := nome.begins_with("Prefab_")
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := nodo as MeshInstance3D
		_lod(mesh, grande, distanza)
		_materiali_epoca(mesh, ep, nome.begins_with("Vegetation_"))
		if solido and not ("_LOD1" in mesh.name or "_LOD2" in mesh.name):
			l.collisione_mesh(mesh)
	l._strato(item, ep)
	return item


func _lod(mesh: MeshInstance3D, grande: bool, distanza: float) -> void:
	var soglie := Vector2(60, 130) if grande else Vector2(24, 60)
	if "_LOD0" in mesh.name:
		mesh.visibility_range_end = soglie.x
		mesh.visibility_range_end_margin = 1.5
	elif "_LOD1" in mesh.name:
		mesh.visibility_range_begin = soglie.x
		mesh.visibility_range_end = soglie.y if not grande else 0.0
		mesh.visibility_range_begin_margin = 1.5
		mesh.visibility_range_end_margin = 2.0
		if grande:
			# Le torri restano visibili da tutta la zona: il LOD2 non serve.
			mesh.visibility_range_end = 0.0
	elif "_LOD2" in mesh.name:
		if grande:
			mesh.queue_free()
			return
		mesh.visibility_range_begin = soglie.y
		mesh.visibility_range_begin_margin = 2.0
	elif not grande:
		mesh.visibility_range_end = distanza if distanza > 0.0 else 110.0
		mesh.visibility_range_end_margin = 4.0


## Nel Prima edifici, mezzi e arredi sono puliti: niente muschio né rampicanti (le foglie restano solo
## alle piante vere, `pianta`).
func _materiali_epoca(mesh: MeshInstance3D, ep: int, pianta := false) -> void:
	if mesh.mesh == null:
		return
	for i in range(mesh.mesh.get_surface_count()):
		var m := mesh.mesh.surface_get_material(i)
		if m == null:
			continue
		if ep == PRIMA and not pianta and m.resource_name in MATERIALI_PRIMA.FOGLIE_MUSCHIO:
			mesh.set_surface_override_material(i, MATERIALI_PRIMA.nascosto())
		elif l.foglie.has(m.resource_name):
			mesh.set_surface_override_material(i, l.foglie[m.resource_name])
		elif ep == PRIMA:
			var pulito: Material = l._pulito(m)
			if pulito:
				mesh.set_surface_override_material(i, pulito)


## Pezzo del pacchetto Sector 7 (coppie _Prima/_Dopo): ognuno nella sua epoca, stesso punto.
func coppia(base: String, p: Vector3, yaw := 0.0, solido := false, scala := 1.0, suffisso := "") -> Array[Node3D]:
	var fatti: Array[Node3D] = []
	for ep in [PRIMA, DOPO]:
		var nome: String = base + ("_Prima" if ep == PRIMA else "_Dopo") + suffisso
		if not esiste(nome):
			continue
		var item: Node3D = _scena(nome).instantiate()
		l.add_child(item)
		item.position = p
		item.rotation.y = deg_to_rad(yaw)
		item.scale = Vector3.ONE * scala
		for nodo in item.find_children("*", "MeshInstance3D", true, false):
			(nodo as MeshInstance3D).visibility_range_end = 95.0
			if solido:
				l.collisione_mesh(nodo)
		l._strato(item, ep)
		fatti.append(item)
	return fatti


## Pezzo singolo del pacchetto (una sola epoca).
func pacchetto(nome: String, p: Vector3, yaw := 0.0, ep := PRIMA, solido := false, scala := 1.0) -> Node3D:
	var scena := _scena(nome)
	if scena == null:
		return Node3D.new()
	var item: Node3D = scena.instantiate()
	l.add_child(item)
	item.position = p
	item.rotation.y = deg_to_rad(yaw)
	item.scale = Vector3.ONE * scala
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		(nodo as MeshInstance3D).visibility_range_end = 95.0
		if solido:
			l.collisione_mesh(nodo)
	l._strato(item, ep)
	return item


## Modello Poly Haven con la base appoggiata in `p` e la misura più lunga pari a `lato` (0 = originale).
func ph(nome: String, p: Vector3, yaw := 0.0, ep := COMUNE, solido := false, lato := 0.0, solo: Array = []) -> Node3D:
	var item: Node3D = l.ph(nome, p, yaw, ep, solido, 1.0, solo)
	if lato > 0.0:
		var box: AABB = l.aabb_locale(item)
		var f := lato / maxf(box.size.x, maxf(box.size.y, box.size.z))
		item.scale = Vector3.ONE * f
		var c := box.get_center()
		item.position = p - (Vector3(c.x, box.position.y, c.z) * f).rotated(Vector3.UP, item.rotation.y)
	for nodo in item.find_children("*", "MeshInstance3D", true, false):
		(nodo as MeshInstance3D).visibility_range_end = 70.0 if lato == 0.0 or lato > .8 else 35.0
		if lato > 0.0 and lato < .8:
			(nodo as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item


# --- Moduli in MultiMesh -------------------------------------------------------------------

## Accoda un modulo del kit da disegnare in MultiMesh (per nome, epoca e cella di 32 m).
func lotto(nome: String, xf: Transform3D, ep: int) -> void:
	var cella := Vector2i(floori(xf.origin.x / 32.0), floori(xf.origin.z / 32.0))
	var chiave := "%s|%d|%d,%d" % [nome, ep, cella.x, cella.y]
	if not lotti.has(chiave):
		lotti[chiave] = []
	lotti[chiave].append(xf)


## Le parti di un modulo: [mesh, trasformata]. `lontano` falso: il dettaglio pieno (LOD0); vero: la versione
## semplificata fatta dagli autori del pacchetto (LOD2, o LOD1 se manca), o nessuna parte se il modulo non ne ha.
func _mesh_modulo(nome: String, ep: int, lontano := false) -> Array:
	var chiave := "%s|%d|%s" % [nome, ep, lontano]
	if mesh_cache.has(chiave):
		return mesh_cache[chiave]
	var parti := []
	var scena := _scena(nome)
	if scena == null:
		mesh_cache[chiave] = parti
		return parti
	var esempio: Node3D = scena.instantiate()
	var livello := ""
	if lontano:
		for nodo in esempio.find_children("*", "MeshInstance3D", true, false):
			if "_LOD2" in nodo.name:
				livello = "_LOD2"
				break
			if "_LOD1" in nodo.name:
				livello = "_LOD1"
		if livello == "":
			esempio.free()
			mesh_cache[chiave] = parti
			return parti
	for nodo in esempio.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		if lontano:
			if not livello in mi.name:
				continue
		elif "_LOD1" in mi.name or "_LOD2" in mi.name:
			continue
		var t := Transform3D()
		var n: Node = mi
		while n != esempio:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		var mesh := mi.mesh
		var copia := mesh.duplicate() as ArrayMesh
		for i in range(copia.get_surface_count()):
			var m := copia.surface_get_material(i)
			if m == null:
				continue
			if ep == PRIMA and m.resource_name in MATERIALI_PRIMA.FOGLIE_MUSCHIO:
				copia.surface_set_material(i, MATERIALI_PRIMA.nascosto())
			elif l.foglie.has(m.resource_name):
				copia.surface_set_material(i, l.foglie[m.resource_name])
			elif ep == PRIMA:
				var pulito: Material = l._pulito(m)
				if pulito:
					copia.surface_set_material(i, pulito)
		parti.append([copia, t])
	esempio.free()
	mesh_cache[chiave] = parti
	return parti


func chiudi_lotti() -> void:
	for chiave in lotti:
		var campi: PackedStringArray = (chiave as String).split("|")
		var ep := int(campi[1])
		var trasformate: Array = lotti[chiave]
		# LOD per lotto: il dettaglio pieno da vicino, la versione semplificata del modulo da lontano. Misurato
		# dalla partenza della Città: i palazzi a 160-200 m erano 70-215.000 triangoli per lotto, tutti al LOD0.
		var lontane := _mesh_modulo(campi[0], ep, true)
		var fasce := [[_mesh_modulo(campi[0], ep), 0.0, LOTTO_VICINO if not lontane.is_empty() else LOTTO_FINE]]
		if not lontane.is_empty():
			fasce.append([lontane, LOTTO_VICINO, LOTTO_FINE])
		for fascia: Array in fasce:
			for parte in fascia[0]:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = parte[0]
				mm.instance_count = trasformate.size()
				for i in range(trasformate.size()):
					mm.set_instance_transform(i, (trasformate[i] as Transform3D) * (parte[1] as Transform3D))
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				mmi.name = "Lotto_" + campi[0]
				# Erba, felci e foglie a terra: niente ombre (costano molto e non si notano).
				if campi[0].begins_with("Vegetation_") or campi[0].begins_with("Street_Cobble") or campi[0].begins_with("Street_Sidewalk"):
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.visibility_range_begin = fascia[1]
				mmi.visibility_range_end = fascia[2]
				# Il passaggio fra i due livelli avviene alla stessa distanza, senza margini: con un margine per parte
				# per qualche metro si vedrebbero tutti e due (sovrapposti) o nessuno dei due.
				mmi.visibility_range_end_margin = 10.0 if fascia[2] == LOTTO_FINE else 0.0
				l.add_child(mmi)
				l._strato(mmi, ep)
	lotti.clear()
	mesh_cache.clear()


# --- Materiali ------------------------------------------------------------------------------

## Il materiale di un modello del kit (per nome) steso in coordinate del mondo: una superficie continua con la
## stessa texture dei moduli, senza fessure. Nel Prima ripulito come il resto. `metri` = lato di una ripetizione.
func materiale_kit(modello: String, nome: String, metri: float, ep: int, tinta := Color.WHITE) -> Material:
	var chiave := "kit|%s|%s|%.2f|%d|%s" % [modello, nome, metri, ep, tinta.to_html()]
	if materiali.has(chiave):
		return materiali[chiave]
	var trovato: BaseMaterial3D = null
	var scena := _trova(modello)
	if scena:
		var esempio := scena.instantiate()
		for m in esempio.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var mt := mi.mesh.surface_get_material(i) as BaseMaterial3D
				if mt and mt.resource_name == nome:
					trovato = mt
		esempio.free()
	var finale: BaseMaterial3D
	if trovato == null:
		finale = colore(Color("#6f6b62"))
	else:
		var base: BaseMaterial3D = trovato
		if ep == PRIMA:
			var pulito: Material = l._pulito(trovato)
			if pulito is BaseMaterial3D:
				base = pulito
		finale = base.duplicate() as BaseMaterial3D
		finale.uv1_triplanar = true
		finale.uv1_world_triplanar = true
		finale.uv1_scale = Vector3.ONE / metri
		finale.uv1_triplanar_sharpness = 8.0
		finale.albedo_color = finale.albedo_color * tinta
		# Opaco: il materiale del modulo, steso in piano, rifletteva il cielo come uno specchio.
		finale.metallic = 0.0
		finale.metallic_texture = null
		finale.roughness = 1.0
		finale.roughness_texture = null
		finale.metallic_specular = .25
		finale.clearcoat_enabled = false
	materiali[chiave] = finale
	return finale


## Superficie fotografica (Poly Haven) con lo shader "vissuto" della torre: sporco, colature, umido.
func pbr(id: String, tinta: Color, metri: float, sporco := 1.35) -> Material:
	var chiave := "pbr|%s|%s|%.2f|%.2f" % [id, tinta.to_html(), metri, sporco]
	if materiali.has(chiave):
		return materiali[chiave]
	var cartella := ""
	for c in CARTELLE_PBR:
		if ResourceLoader.exists("%s%s/%s_diff.jpg" % [c, id, id]):
			cartella = "%s%s/%s_" % [c, id, id]
	var v := ShaderMaterial.new()
	v.shader = VISSUTA
	if cartella != "":
		v.set_shader_parameter("albedo_tex", load(cartella + "diff.jpg"))
		v.set_shader_parameter("normal_tex", load(cartella + "nor_gl.jpg"))
		v.set_shader_parameter("rough_tex", load(cartella + "rough.jpg"))
	v.set_shader_parameter("tinta", tinta)
	v.set_shader_parameter("metri", metri)
	v.set_shader_parameter("sporco", sporco)
	materiali[chiave] = v
	return v


func colore(c: Color, ruvidita := .9, metallo := 0.0, emissione := 0.0) -> StandardMaterial3D:
	var chiave := "col|%s|%.2f|%.2f|%.2f" % [c.to_html(), ruvidita, metallo, emissione]
	if materiali.has(chiave):
		return materiali[chiave]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = ruvidita
	m.metallic = metallo
	if emissione > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emissione
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiali[chiave] = m
	return m


# --- Geometria semplice -----------------------------------------------------------------------

func scatola(p: Vector3, dim: Vector3, m: Material, ep := COMUNE, solido := true, yaw := 0.0) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.position = p
	corpo.rotation.y = deg_to_rad(yaw)
	l.add_child(corpo)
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
	l._strato(corpo, ep)
	return corpo


## Parallelepipedo dagli estremi (x0,z0)–(x1,z1), da y0 a y1.
func blocco(x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, m: Material = null,
		ep := COMUNE, solido := true) -> StaticBody3D:
	var a := Vector3(minf(x0, x1), y0, minf(z0, z1))
	var b := Vector3(maxf(x0, x1), y1, maxf(z0, z1))
	return scatola((a + b) * .5, b - a, m, ep, solido)


## Solo collisione (pareti di contenimento, sagome piene dei palazzi).
func muro(x0: float, z0: float, x1: float, z1: float, y0 := 0.0, y1 := 4.0, ep := COMUNE) -> StaticBody3D:
	return blocco(x0, z0, x1, z1, y0, y1, null, ep, true)


## Pavimento calpestabile (spessore 0,4 m sotto la quota).
func pavimento(x0: float, z0: float, x1: float, z1: float, y := 0.0, m: Material = null, ep := COMUNE) -> StaticBody3D:
	return blocco(x0, z0, x1, z1, y - .4, y, m, ep, true)


## Rampa percorribile da `da` ad `a` (la superficie passa per i due punti).
func rampa(da: Vector3, a: Vector3, larghezza: float, ep: int, m: Material = null) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	l.add_child(corpo)
	corpo.look_at_from_position((da + a) * .5, a, Vector3.UP)
	var dim := Vector3(larghezza, .3, da.distance_to(a))
	var forma := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dim
	forma.shape = shape
	forma.position.y = -.15
	corpo.add_child(forma)
	if m:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = dim
		mesh.mesh = box
		mesh.material_override = m
		mesh.position.y = -.15
		corpo.add_child(mesh)
	l._strato(corpo, ep)
	return corpo


## Scritta su una targa (testo in inglese). `p` è il punto sulla superficie del muro (o del supporto): il retro
## della piastra la tocca e il davanti guarda verso `yaw`. Il testo è misurato
## con il font vero e rimpicciolito finché non sta tutto dentro la targa (con un margine): mai fuori dal bordo.
func targa(testo: String, p: Vector3, yaw: float, dim: Vector2, fondo := Color("#1f2a26"),
		inchiostro := Color("#e9e4d4"), ep := COMUNE, corpo_testo := 64) -> Node3D:
	var nodo := Node3D.new()
	l.add_child(nodo)
	nodo.rotation.y = deg_to_rad(yaw)
	nodo.position = p + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, .016)
	var piastra := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(dim.x, dim.y, .03)
	piastra.mesh = box
	piastra.material_override = colore(fondo, .6, .3)
	nodo.add_child(piastra)
	var scritta := Label3D.new()
	scritta.text = testo
	scritta.font_size = corpo_testo
	scritta.outline_size = 0
	scritta.modulate = inchiostro
	scritta.shaded = true
	scritta.double_sided = false
	scritta.autowrap_mode = TextServer.AUTOWRAP_OFF
	scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scritta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Misura: riga più larga e altezza di tutte le righe, in pixel del font.
	var font: Font = ThemeDB.fallback_font
	var righe := testo.split("\n")
	var largo := 1.0
	for riga in righe:
		largo = maxf(largo, font.get_string_size(riga, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo_testo).x)
	var alto := font.get_height(corpo_testo) * righe.size() + scritta.line_spacing * (righe.size() - 1)
	scritta.pixel_size = minf(dim.x * .86 / largo, dim.y * .78 / alto)
	scritta.position = Vector3(0, 0, .018)
	nodo.add_child(scritta)
	SCRITTE.dopo(scritta, "stampa", Vector2(dim.x * .86, dim.y * .78))
	l._strato(nodo, ep)
	return nodo


## Luce puntiforme di una sola epoca (o di tutte e due).
func luce(p: Vector3, c: Color, energia: float, raggio: float, ep := PRIMA, ombre := false) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = p
	o.light_color = c
	o.light_energy = energia
	o.omni_range = raggio
	o.omni_attenuation = 1.4
	o.shadow_enabled = ombre
	o.distance_fade_enabled = true
	o.distance_fade_begin = 55.0
	o.distance_fade_length = 15.0
	l.add_child(o)
	l._strato(o, ep)
	o.light_cull_mask = 7 if ep == COMUNE else (l.L_COMUNE | l._bit(ep))
	return o


# --- Palazzi a moduli ---------------------------------------------------------------------------

## Origine e base della campata `i` della faccia `f` di un rettangolo (il modulo va lungo il suo +x locale,
## la facciata guarda fuori). `passo` è la scala lungo x che fa tornare il lato in moduli interi.
static func posa(x0: float, z0: float, x1: float, z1: float, f: String, i: int, y: float, passo: float) -> Transform3D:
	var o := Vector3.ZERO
	var yaw := 0.0
	match f:
		"N":
			o = Vector3(x0 + passo * 4.0 * i, y, z1)
			yaw = 0.0
		"E":
			o = Vector3(x1, y, z1 - passo * 4.0 * i)
			yaw = 90.0
		"S":
			o = Vector3(x1 - passo * 4.0 * i, y, z0)
			yaw = 180.0
		"O":
			o = Vector3(x0, y, z0 + passo * 4.0 * i)
			yaw = -90.0
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(Vector3(passo, 1, 1)), o)


static func campate(lunghezza: float) -> Vector2:
	var n := maxi(1, int(roundf(lunghezza / 4.0)))
	return Vector2(n, lunghezza / (4.0 * n))


## Palazzo a moduli sul rettangolo x0..x1 × z0..z1 (in qualunque ordine). Facce come nel quartiere:
## "N" è il lato a z maggiore e guarda +Z, "S" il lato a z minore e guarda -Z, "E" guarda +X, "O" guarda -X.
## opzioni: "facce" (lati con facciata), "terra" (Dizionario "F|i" → modulo del piano terra o pezzo del
## pacchetto "pac:Nome|_Porta", con "|aperta" se dietro c'è una stanza vera), "da_piano" (primo piano con
## facciata: 1 se il piano terra lo costruisce il livello), "rotti" (0..1 quota di moduli Collapsed nel Dopo), "pieno" (sagoma solida),
## "edera" e "viti" (quota di campate con edera dal basso e rampicanti appesi in cima, nel Dopo), "seme".
func palazzo(x0: float, z0: float, x1: float, z1: float, piani: int, stile: String, opzioni := {}) -> void:
	var facce: Array = opzioni.get("facce", ["N", "E", "S", "O"])
	var terra: Dictionary = opzioni.get("terra", {})
	var rotti: float = opzioni.get("rotti", .12)
	var seme: int = opzioni.get("seme", absi(int(x0 * 7.0 + z0 * 13.0)))
	var tipi_terra: Array = opzioni.get("terra_tipi", ["Storefront4m", "Entry4m", "Shutter4m", "Storefront4m"])
	var edera: float = opzioni.get("edera", .3)
	var h := piani * ALTEZZA_PIANO
	var za := maxf(z0, z1)
	var zb := minf(z0, z1)
	if opzioni.get("pieno", true):
		_anima(x0, za, x1, zb, h, opzioni.get("buco", Rect2()))
		sagome.append(AABB(Vector3(x0, 0, zb), Vector3(x1 - x0, h, za - zb)))
	for f in facce:
		var lunghezza := (x1 - x0) if f in ["N", "S"] else (za - zb)
		var c := campate(lunghezza)
		var n := int(c.x)
		var k := ORDINE.find(f)
		var prossima: String = ORDINE[(k + 1) % 4]
		var precedente: String = ORDINE[(k + 3) % 4]
		# Il modulo d'angolo chiude lo spigolo per tutte e due le facce: senza (cemento, vetro) ogni faccia
		# parte dal suo primo modulo, altrimenti allo spigolo resta un buco largo 4 m.
		var ha_angolo := esiste("Tower_%sCorner4m_Intact" % stile)
		var angolo_fine: bool = prossima in facce and ha_angolo
		var salta_inizio: bool = precedente in facce and ha_angolo
		for piano in range(int(opzioni.get("da_piano", 0)), piani):
			for i in range(n):
				if i == 0 and salta_inizio:
					continue
				var t := posa(x0, zb, x1, za, f, i, piano * ALTEZZA_PIANO, c.y)
				var tipo := "Mid4m"
				if i == n - 1 and angolo_fine:
					tipo = "Corner4m"
				elif piano == 0:
					tipo = tipi_terra[(i + seme) % tipi_terra.size()]
				elif (i + piano + seme) % 3 == 1 and stile != "Glass" and stile != "Concrete":
					tipo = "Balcony4m"
				elif stile == "Concrete" and (i + piano) % 2 == 0:
					tipo = "DeepWindow4m"
				var chiave := "%s|%d" % [f, i]
				if piano == 0 and terra.has(chiave):
					var speciale: String = terra[chiave]
					if speciale.begins_with("pac:"):
						# "pac:City_PharmacyStorefront|_Porta": vetrina del pacchetto nelle due epoche.
						var parti := speciale.substr(4).split("|")
						var yaw_pac := rad_to_deg(Basis(t.basis.get_rotation_quaternion()).get_euler().y)
						coppia(parti[0], t.origin, yaw_pac, false, 1.0, parti[1] if parti.size() > 1 else "")
						if parti.size() == 2:
							# Dietro la porta aperta della vetrina: il buio del negozio chiuso.
							var dentro := t.origin + t.basis.x.normalized() * 2.0 - t.basis.z.normalized() * 1.6
							scatola(dentro + Vector3(0, 1.4, 0), Vector3(1.6, 2.8, 1.6), colore(Color("#0b0c0b"), 1.0),
									COMUNE, false, yaw_pac)
						continue
					if speciale == "":
						continue
					tipo = speciale
				_modulo_coppia(stile, tipo, t, (i * 5 + piano * 3 + seme) % 100 < int(rotti * 100.0) and piano > 0)
				# Nel Dopo l'edera sale dai pianterreni su un terzo delle campate, le radici su qualche altra.
				var h_edera := (i * 13 + piano * 7 + seme * 3) % 100
				if piano < 2 and h_edera < int(edera * 100.0):
					var su := t * Transform3D(Basis(), Vector3(0, 0, .14))
					lotto("Vegetation_IvyPanel4m_Mature", su, DOPO)
				elif piano == 0 and h_edera > 88:
					lotto("Vegetation_WallStrangle_Mature", t * Transform3D(Basis(), Vector3(1.4, 0, .1)), DOPO)
				# Nel Dopo i rampicanti pendono dai cornicioni dell'ultimo piano, a volte giù per un altro piano.
				if piano == piani - 1 and piano >= 1:
					var h_vite := (i * 17 + seme * 5 + 11) % 100
					if h_vite < int(opzioni.get("viti", .4) * 100.0):
						lotto("Vegetation_VineSwag4m_Mature", t * Transform3D(Basis(), Vector3(2.0, ALTEZZA_PIANO - 3.5, .55)), DOPO)
						if h_vite % 3 == 0 and piano >= 2:
							lotto("Vegetation_VineSwag4m_Mature", t * Transform3D(Basis(), Vector3(2.0, -3.3, .5)), DOPO)
	_tetto(x0, za, x1, zb, h, stile, facce, seme)




## Sagoma piena del palazzo (collisione) e volume scuro dietro le finestre. `buco` (x, z) lascia libera una
## stanza al piano terra (la farmacia): lì l'anima parte da 3,6 m.
func _anima(x0: float, za: float, x1: float, zb: float, h: float, buco: Rect2) -> void:
	var scuro := colore(Color("#141514"), 1.0)
	var rientro := 1.35
	occlusore(Vector3((x0 + x1) * .5, h * .5, (za + zb) * .5), Vector3(x1 - x0 - 2.0, h - .6, za - zb - 2.0))
	if buco.size == Vector2.ZERO:
		muro(x0 + .15, za - .15, x1 - .15, zb + .15, 0.0, h)
		blocco(x0 + rientro, za - rientro, x1 - rientro, zb + rientro, .2, h - .3, scuro, COMUNE, false)
		return
	muro(x0 + .15, za - .15, x1 - .15, zb + .15, 3.6, h)
	blocco(x0 + rientro, za - rientro, x1 - rientro, zb + rientro, 3.6, h - .3, scuro, COMUNE, false)
	var bx0 := buco.position.x
	var bx1 := buco.end.x
	var bz0 := buco.position.y
	var bz1 := buco.end.y
	for r in [[x0 + .15, za - .15, bx0, zb + .15], [bx1, za - .15, x1 - .15, zb + .15], [bx0, bz0, bx1, zb + .15]]:
		if absf(r[2] - r[0]) > .05 and absf(r[3] - r[1]) > .05:
			muro(r[0], r[1], r[2], r[3], 0.0, 3.6)


## Un modulo nelle due epoche: integro nel Prima, rovinato (o crollato) nel Dopo.
func _modulo_coppia(stile: String, tipo: String, t: Transform3D, crollato: bool) -> void:
	var integro := "Tower_%s%s_Intact" % [stile, tipo]
	if not esiste(integro):
		integro = "Tower_%sMid4m_Intact" % stile
	lotto(integro, t, PRIMA)
	var rovinato := "Tower_%s%s_%s" % [stile, tipo, "Collapsed" if crollato else "Damaged"]
	if not esiste(rovinato):
		rovinato = "Tower_%s%s_Damaged" % [stile, tipo]
	if not esiste(rovinato):
		rovinato = "Tower_%sMid4m_Damaged" % stile
	lotto(rovinato, t, DOPO)


func _tetto(x0: float, za: float, x1: float, zb: float, h: float, stile: String, facce: Array, seme: int) -> void:
	for ep in [PRIMA, DOPO]:
		blocco(x0 + .2, za - .2, x1 - .2, zb + .2, h - .1, h + .05,
				pbr("concrete_wall_006", Color("#7e7b73") if ep == PRIMA else Color("#5d5f56"), 3.0), ep, false)
	for f in facce:
		var lunghezza := (x1 - x0) if f in ["N", "S"] else (za - zb)
		var c := campate(lunghezza)
		for i in range(int(c.x)):
			var t := posa(x0, zb, x1, za, f, i, h, c.y)
			var nome := "Tower_%sParapet4m_Intact" % stile
			if not esiste(nome):
				continue
			lotto(nome, t, PRIMA)
			lotto("Tower_%sParapet4m_%s" % [stile, "Collapsed" if (i * 7 + seme) % 5 == 2 else "Damaged"], t, DOPO)


## Torre a moduli (grattacielo) sul rettangolo; nel Dopo si inclina di `inclinazione` gradi attorno allo
## spigolo di base verso `verso` (Vector3 orizzontale) e perde i piani sopra `piani_dopo` (cima seghettata).
## Il fusto resta senza collisione sopra il terzo piano: è sfondo, non si sale.
func grattacielo(x0: float, za: float, x1: float, zb: float, piani: int, stile: String, inclinazione := 0.0,
		verso := Vector3.ZERO, piani_dopo := -1, seme := 3) -> void:
	if piani_dopo < 0:
		piani_dopo = piani
	muro(x0 + .2, za - .2, x1 - .2, zb + .2, 0.0, 10.0)
	occlusore(Vector3((x0 + x1) * .5, 9.0, (za + zb) * .5), Vector3(x1 - x0 - 3.0, 18.0, za - zb - 3.0))
	sagome.append(AABB(Vector3(x0, 0, zb), Vector3(x1 - x0, piani * ALTEZZA_PIANO, za - zb)))
	var centro := Vector3((x0 + x1) * .5, 0, (za + zb) * .5)
	# Perno sullo spigolo di base dal lato verso cui cade.
	var perno := centro
	var asse := Vector3.ZERO
	if inclinazione != 0.0 and verso.length() > .01:
		var v := verso.normalized()
		perno = centro + Vector3(v.x * (x1 - x0) * .5, 0, v.z * (za - zb) * .5)
		asse = Vector3.UP.cross(v).normalized()
	var piega := Transform3D(Basis(asse, deg_to_rad(inclinazione)) if asse != Vector3.ZERO else Basis(), Vector3.ZERO)
	var verso_perno := Transform3D(Basis(), perno) * piega * Transform3D(Basis(), -perno)
	var ha_angolo := esiste("Tower_%sCorner4m_Intact" % stile)
	for f in ORDINE:
		var lunghezza := (x1 - x0) if f in ["N", "S"] else (za - zb)
		var c := campate(lunghezza)
		var n := int(c.x)
		for piano in range(piani):
			for i in range(n):
				if i == 0 and ha_angolo:
					continue
				var t := posa(x0, zb, x1, za, f, i, piano * ALTEZZA_PIANO, c.y)
				var tipo: String = "Mid4m" if piano > 0 else ["Entry4m", "Storefront4m"][(i + seme) % 2]
				if stile == "Concrete" and piano > 0 and (i + piano) % 2 == 0:
					tipo = "DeepWindow4m"
				if i == n - 1 and ha_angolo:
					tipo = "Corner4m"
				var integro := "Tower_%s%s_Intact" % [stile, tipo]
				if not esiste(integro):
					integro = "Tower_%sMid4m_Intact" % stile
				lotto(integro, t, PRIMA)
				# Dopo: cima seghettata, l'ultimo piano rimasto è crollato a tratti.
				var taglio := piani_dopo - ((i * 3 + seme) % 3 if piani_dopo < piani else 0)
				if piano >= taglio:
					continue
				var rotto := piano >= taglio - 2 and piani_dopo < piani
				var nome := "Tower_%s%s_%s" % [stile, tipo, "Collapsed" if rotto else "Damaged"]
				if not esiste(nome):
					nome = "Tower_%sMid4m_%s" % [stile, "Collapsed" if rotto else "Damaged"]
				if not esiste(nome):
					nome = "Tower_%sMid4m_Damaged" % stile
				lotto(nome, verso_perno * t, DOPO)
	# Solai a vista sulla cima spezzata (Dopo) e tetto con parapetto (Prima).
	var h := piani * ALTEZZA_PIANO
	blocco(x0 + .2, za - .2, x1 - .2, zb + .2, h - .1, h + .05, pbr("concrete_wall_006", Color("#7e7b73"), 3.0), PRIMA, false)
	var solaio := scatola(Vector3.ZERO, Vector3(x1 - x0 - .4, .35, za - zb - .4),
			pbr("concrete_wall_006", Color("#55574f"), 2.0), DOPO, false)
	solaio.transform = verso_perno * Transform3D(Basis(), centro + Vector3(0, (piani_dopo - 2) * ALTEZZA_PIANO, 0))
	# Il volume interno della torre (perché dalle finestre rotte non si veda il cielo).
	for ep in [PRIMA, DOPO]:
		var anima := scatola(Vector3.ZERO, Vector3(x1 - x0 - 2.6, (piani if ep == PRIMA else piani_dopo) * ALTEZZA_PIANO - 1.0,
				za - zb - 2.6), colore(Color("#1c1d1b"), 1.0), ep, false)
		var alto := (piani if ep == PRIMA else piani_dopo) * ALTEZZA_PIANO
		var xf := Transform3D(Basis(), centro + Vector3(0, alto * .5, 0))
		anima.transform = (verso_perno if ep == DOPO else Transform3D()) * xf


## Occlusore a scatola: ciò che sta dietro (palazzi, stanze) non si disegna.
func occlusore(centro: Vector3, dim: Vector3) -> void:
	if dim.x < .5 or dim.y < .5 or dim.z < .1:
		return
	var o := OccluderInstance3D.new()
	var box := BoxOccluder3D.new()
	box.size = dim
	o.occluder = box
	o.position = centro
	l.add_child(o)


# --- Pezzi ricorrenti -----------------------------------------------------------------------------

## Veicolo del kit con una scatola di collisione sulla sua sagoma (in tutte e due le epoche se COMUNE).
func veicolo(nome: String, p: Vector3, yaw: float, ep: int, solido := true) -> Node3D:
	var item := kit(nome, p, yaw, ep, false, Vector3.ONE, 140.0)
	if solido:
		_sagoma(item, ep, .92)
	return item


## Scatola di collisione sulla sagoma di un modello già piazzato (`stringi` < 1 la rientra un poco).
func _sagoma(item: Node3D, ep: int, stringi := 1.0) -> StaticBody3D:
	var box: AABB = l.aabb_locale(item)
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(box.size.x * stringi, box.size.y, box.size.z * stringi)
	forma.shape = shape
	forma.position = box.get_center()
	corpo.add_child(forma)
	item.add_child(corpo)
	l._strato(corpo, ep)
	return corpo


## Modello GLB per percorso (pezzi del deposito, catalogo), nell'epoca data.
func glb(percorso: String, p: Vector3, yaw := 0.0, ep := COMUNE, scala := Vector3.ONE) -> Node3D:
	if not cache.has(percorso):
		cache[percorso] = load(percorso) if ResourceLoader.exists(percorso) else null
	if cache[percorso] == null:
		push_warning("kit_citta: manca " + percorso)
		return Node3D.new()
	var item: Node3D = (cache[percorso] as PackedScene).instantiate()
	l.add_child(item)
	item.position = p
	item.rotation.y = deg_to_rad(yaw)
	item.scale = scala
	l._strato(item, ep)
	return item


## Recinzione da `a` a `b` (punti sul suolo, x/z): pannelli del kit ogni 3,9 m e una lama di collisione
## alta 2,3 m (non si scavalca con un salto). `modello` vuoto = solo collisione.
func recinto(a: Vector2, b: Vector2, ep: int, modello := "Street_FencePanel_Overgrown", solido := true) -> void:
	var lungo := a.distance_to(b)
	var dir := (b - a) / maxf(lungo, .001)
	var yaw := rad_to_deg(atan2(-dir.y, dir.x))
	if modello != "":
		var n := maxi(1, int(ceilf(lungo / 3.87)))
		var passo := lungo / n
		for i in range(n):
			var c := a + dir * (passo * (i + .5))
			kit(modello, Vector3(c.x, 0, c.y), yaw, ep, false, Vector3(passo / 3.87, 1, 1), 90.0)
	if solido:
		var centro := (a + b) * .5
		scatola(Vector3(centro.x, 1.15, centro.y), Vector3(lungo, 2.3, .25), null, ep, true, yaw)


## Specchio d'acqua scura e ferma (voragine, scale allagate, fontana).
func acqua(x0: float, z0: float, x1: float, z1: float, y: float, ep: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = Vector2(absf(x1 - x0), absf(z1 - z0))
	m.mesh = piano
	m.position = Vector3((x0 + x1) * .5, y, (z0 + z1) * .5)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(.035, .05, .045, .93)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = .04
	mat.metallic = .2
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(m)
	l._strato(m, ep)
	return m


## Albero del kit: nel Prima giovane (scala ridotta), nel Dopo cresciuto. Tronco solido in tutte e due.
func albero(nome: String, p: Vector3, yaw: float, scala_prima := .42, scala_dopo := 1.0) -> void:
	kit(nome, p, yaw, PRIMA, false, Vector3.ONE * scala_prima, 140.0)
	kit(nome, p, yaw + 17.0, DOPO, false, Vector3.ONE * scala_dopo, 160.0)
	scatola(p + Vector3(0, 1.5, 0), Vector3(.55, 3.0, .55), null, PRIMA)
	scatola(p + Vector3(0, 1.5, 0), Vector3(1.1, 3.0, 1.1), null, DOPO)


## Prefab di sfondo (torre intera del kit). Nel Dopo può pendere di `inclinazione` gradi verso `verso`,
## facendo perno sullo spigolo di base da quel lato.
func torre_sfondo(nome: String, p: Vector3, yaw: float, scala_y := 1.0, inclinazione := 0.0, verso := Vector3.ZERO) -> void:
	kit("Prefab_%s_Assembled" % TORRI_SOLO_DOPO.get(nome, nome), p, yaw, PRIMA, false, Vector3(1, scala_y, 1))
	var dopo := kit("Prefab_%s_Assembled" % nome, p, yaw, DOPO, false, Vector3(1, scala_y, 1))
	if inclinazione == 0.0 or verso.length() < .01:
		return
	var box: AABB = l.aabb_locale(dopo)
	var centro := dopo.transform * box.get_center()
	centro.y = p.y
	var v := verso.normalized()
	var mezzo := maxf(box.size.x, box.size.z) * .5
	var perno := centro + Vector3(v.x, 0, v.z) * mezzo
	var asse := Vector3.UP.cross(v).normalized()
	var piega := Transform3D(Basis(asse, deg_to_rad(inclinazione)), Vector3.ZERO)
	dopo.transform = Transform3D(Basis(), perno) * piega * Transform3D(Basis(), -perno) * dopo.transform


# --- Arredi senza oggetti sospesi -------------------------------------------------------------------

## Pezzo di un pacchetto Oxygen (CC0, ThirdParty/Oxygen/<pacco>.glb). La base del pezzo poggia esattamente
## su `p` (centro in pianta, quota della base): niente oggetti sospesi o sprofondati.
## `solido` aggiunge una scatola di collisione sulla sua sagoma.
func oxy(pacco: String, pezzo: String, p: Vector3, yaw := 0.0, ep := COMUNE, solido := false, scala := 1.0) -> Node3D:
	var chiave := "oxy_" + pacco
	if not cache.has(chiave):
		cache[chiave] = (load("res://ThirdParty/Oxygen/%s.glb" % pacco) as PackedScene).instantiate()
	var radice: Node = cache[chiave]
	var sorgente := radice.find_child(pezzo, true, false) as Node3D
	if sorgente == null:
		push_warning("kit_citta: pezzo Oxygen mancante %s/%s" % [pacco, pezzo])
		return Node3D.new()
	var copia := sorgente.duplicate() as Node3D
	var involucro := Node3D.new()
	involucro.name = pezzo
	copia.transform = Transform3D(sorgente.transform.basis, Vector3.ZERO)
	involucro.add_child(copia)
	var box: AABB = l.aabb_locale(involucro)
	copia.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	l.add_child(involucro)
	involucro.position = p
	involucro.rotation.y = deg_to_rad(yaw)
	involucro.scale = Vector3.ONE * scala
	var piccolo: bool = l.aabb_locale(involucro).size.length() * scala < .9
	var pezzi := involucro.find_children("*", "MeshInstance3D", true, false)
	if copia is MeshInstance3D:
		pezzi.append(copia)
	for m in pezzi:
		(m as MeshInstance3D).visibility_range_end = 30.0 if piccolo else 70.0
		if piccolo:
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if solido:
		_sagoma(involucro, ep)
	l._strato(involucro, ep)
	return involucro


## I pacchetti Oxygen servono solo come sorgente dei pezzi: a costruzione finita si liberano.
func libera_sorgenti() -> void:
	for chiave in cache.keys():
		if (chiave as String).begins_with("oxy_") and cache[chiave] is Node:
			(cache[chiave] as Node).free()
			cache.erase(chiave)


## Quota del piano superiore di un arredo già piazzato (per appoggiarci sopra le cose).
func cima(nodo: Node3D) -> float:
	var box: AABB = l.aabb_locale(nodo)
	return (nodo.global_transform * box).end.y


## Punto sul piano di un arredo, spostato di (dx, dz) nel riferimento dell'arredo.
func sopra(nodo: Node3D, dx := 0.0, dz := 0.0) -> Vector3:
	var box: AABB = l.aabb_locale(nodo)
	var c := box.get_center()
	var p := nodo.global_transform * Vector3(c.x + dx, 0, c.z + dz)
	return Vector3(p.x, cima(nodo), p.z)


## Pezzo del pacchetto Sector 7 appeso a un muro: il retro tocca il muro (piano a distanza `muro` dal
## punto lungo la normale verso la stanza) e il centro è all'altezza `y`. `yaw` gira il davanti verso la stanza.
func appendi(base: String, sul_muro: Vector3, yaw: float, y: float) -> void:
	for ep in [PRIMA, DOPO]:
		var nome: String = base + ("_Prima" if ep == PRIMA else "_Dopo")
		if not esiste(nome):
			continue
		var item: Node3D = _scena(nome).instantiate()
		l.add_child(item)
		var box: AABB = l.aabb_locale(item)
		var giro := Basis(Vector3.UP, deg_to_rad(yaw))
		# Il retro (z minimo del modello) contro il muro, il centro in altezza a `y`.
		item.position = sul_muro + giro * Vector3(-box.get_center().x, y - box.get_center().y, -box.position.z)
		item.rotation.y = deg_to_rad(yaw)
		for m in item.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).visibility_range_end = 60.0
		l._strato(item, ep)


## Pezzo Oxygen contro un muro: `punto_muro` sta sulla superficie del muro, `verso` è la direzione in cui
## guarda il davanti del pezzo (verso la stanza). I mobili Oxygen hanno il davanti su +X.
func oxy_a_muro(pacco: String, pezzo: String, punto_muro: Vector3, verso: Vector3, ep := COMUNE, solido := true) -> Node3D:
	var yaw := rad_to_deg(atan2(-verso.z, verso.x))
	var item := oxy(pacco, pezzo, punto_muro, yaw, ep, solido)
	var box: AABB = l.aabb_locale(item)
	item.position += verso.normalized() * (box.size.x * .5 + .015)
	return item
