extends Node3D
## La gente del Prima a Calder Square: le 05:58 del giorno del trasferimento, la città si svuota.
## Civili in coda nei recinti con i bagagli, coppie che discutono, chi passeggia nervoso; militari ai posti di
## blocco e alla piazza (stessi modelli Rocketbox del catalogo con uniforme, elmetto e fucile a tracolla),
## agenti della Transit Police davanti alla Line 2. Esistono solo nel Prima (si vedono anche con la lente).
## Chi sta fermo ha una sagoma solida (nel Prima): non si passa attraverso le persone.
##
##   _persona(id, punto, verso, azione, fase, ruolo)   ruolo: "" civile, "soldato", "agente"
##   _coppia(a, b, punto_a, punto_b, fase, ruolo_a, ruolo_b)
##   _passeggia(id, centro, mezza_larghezza, mezza_lunghezza, fase)

const PRIMA := 0
const MODELLI := {
	"Female_Adult_04": preload("res://Catalogo/Civili/Female_Adult_04.glb"),
	"Female_Adult_06": preload("res://Catalogo/Civili/Female_Adult_06.glb"),
	"Female_Adult_09": preload("res://Catalogo/Civili/Female_Adult_09.glb"),
	"Female_Adult_13": preload("res://Catalogo/Civili/Female_Adult_13.glb"),
	"Female_Adult_14": preload("res://Catalogo/Civili/Female_Adult_14.glb"),
	"Male_Adult_03": preload("res://Catalogo/Civili/Male_Adult_03.glb"),
	"Male_Adult_04": preload("res://Catalogo/Civili/Male_Adult_04.glb"),
	"Male_Adult_07": preload("res://Catalogo/Civili/Male_Adult_07.glb"),
	"Male_Adult_12": preload("res://Catalogo/Civili/Male_Adult_12.glb"),
	"Male_Adult_17": preload("res://Catalogo/Civili/Male_Adult_17.glb"),
}
const PASSI := preload("res://Catalogo/Civili/walk_speed.tres")
## Oltre questa distanza le animazioni si fermano (posa congelata).
const VICINO := 45.0

var l: Node3D
var agenti: Array[Dictionary] = []
var tempo := 0.0
var _materiali := {}
var _controllo := 0.0


func costruisci(livello: Node3D) -> void:
	l = livello
	name = "FollaPrima"
	_recinto_cancello()
	_calder_road()
	_posto_di_blocco()
	_piazza()
	_metro()
	l._strato(self, PRIMA)


# --- Dove sta la gente ------------------------------------------------------------------------------

## Il recinto davanti al cancello del cortile: la coda lungo la rete, un militare che la tiene ordinata.
## Il corridoio centrale (x -34) resta libero: è da lì che passa il giocatore.
func _recinto_cancello() -> void:
	_persona("Female_Adult_06", Vector3(-39.2, 0, -10.6), Vector3(0, 0, -1), &"idle", .1, "", "valigia")
	_persona("Male_Adult_12", Vector3(-39.1, 0, -12.0), Vector3(0, 0, -1), &"look_around", 2.2, "", "borsa")
	_coppia("Female_Adult_14", "Male_Adult_03", Vector3(-39.0, 0, -14.0), Vector3(-38.0, 0, -15.1), 1.3)
	_persona("Male_Adult_17", Vector3(-38.9, 0, -17.6), Vector3(.3, 0, -1), &"idle", 3.1, "", "scatola")
	_persona("Female_Adult_09", Vector3(-29.0, 0, -17.8), Vector3(-1, 0, -.2), &"look_around", 4.0, "", "valigia")
	_persona("Male_Adult_04", Vector3(-30.2, 0, -9.4), Vector3(-.4, 0, -1), &"wave", 5.5, "soldato")


## Le code lungo Calder Road: gente che aspetta gli autobus di North Transfer, discussioni, un militare
## per ogni linea di transenne.
func _calder_road() -> void:
	_persona("Female_Adult_04", Vector3(-24.0, 0, -23.0), Vector3(1, 0, .2), &"idle", .7, "", "valigia")
	_persona("Male_Adult_07", Vector3(-22.8, 0, -24.2), Vector3(1, 0, .4), &"look_around", 1.9, "", "borsa")
	_persona("Female_Adult_13", Vector3(-21.4, 0, -25.4), Vector3(1, 0, 0), &"idle", 2.8, "", "scatola")
	_coppia("Male_Adult_12", "Female_Adult_06", Vector3(-12.6, 0, -22.2), Vector3(-11.4, 0, -23.1), 3.4)
	_persona("Male_Adult_17", Vector3(2.0, 0, -24.0), Vector3(-.2, 0, 1), &"look_around", 4.6, "", "valigia")
	_persona("Female_Adult_14", Vector3(3.2, 0, -22.6), Vector3(-.5, 0, 1), &"idle", 5.2, "", "borsa")
	_persona("Male_Adult_03", Vector3(-17.4, 0, -27.6), Vector3(1, 0, 0), &"idle", 1.1, "soldato")
	_persona("Male_Adult_04", Vector3(7.2, 0, -20.2), Vector3(-1, 0, .2), &"wave", 2.6, "soldato")
	_persona("Female_Adult_09", Vector3(-46.0, 0, -22.0), Vector3(1, 0, .3), &"idle", 3.9, "", "valigia")
	_persona("Male_Adult_07", Vector3(-45.0, 0, -20.8), Vector3(1, 0, .6), &"look_around", 6.1, "")
	_persona("Male_Adult_12", Vector3(55.0, 0, -14.6), Vector3(-1, 0, 0), &"idle", .4, "soldato")
	_persona("Male_Adult_17", Vector3(55.2, 0, -21.0), Vector3(-1, 0, .3), &"look_around", 2.0, "soldato")


## Il posto di blocco di Station Avenue: militari dietro la rete, civili che chiedono di passare.
func _posto_di_blocco() -> void:
	_persona("Male_Adult_03", Vector3(17.0, 0, -35.2), Vector3(0, 0, 1), &"idle", .5, "soldato")
	_persona("Male_Adult_07", Vector3(23.4, 0, -35.6), Vector3(-.2, 0, 1), &"look_around", 1.7, "soldato")
	_coppia("Male_Adult_04", "Male_Adult_12", Vector3(20.2, 0, -37.0), Vector3(21.3, 0, -38.0), 2.4, "soldato", "soldato")
	_coppia("Female_Adult_13", "Male_Adult_17", Vector3(18.4, 0, -31.9), Vector3(18.4, 0, -35.0), 4.2, "", "soldato")
	_persona("Female_Adult_04", Vector3(22.6, 0, -31.9), Vector3(0, 0, -1), &"wave", 3.3, "", "borsa")


## Calder Square: la registrazione degli sfollati, i militari al recinto del posto di polizia, chi passeggia
## attorno al monumento.
func _piazza() -> void:
	_persona("Male_Adult_03", Vector3(46.4, 0, -84.4), Vector3(-1, 0, .3), &"idle", .9, "soldato")
	_persona("Female_Adult_06", Vector3(40.0, 0, -88.6), Vector3(0, 0, 1), &"look_around", 2.1, "soldato")
	for i in range(5):
		var id: String = ["Female_Adult_04", "Male_Adult_17", "Female_Adult_13", "Male_Adult_07", "Female_Adult_09"][i]
		_persona(id, Vector3(-46.0 + i * 1.3, 0, -114.6 + (i % 2) * .35), Vector3(0, 0, -1),
				&"idle" if i % 2 == 0 else &"look_around", i * 1.7, "", ["valigia", "borsa", "", "scatola", "valigia"][i])
	_coppia("Male_Adult_12", "Female_Adult_14", Vector3(-30.0, 0, -118.0), Vector3(-29.0, 0, -119.0), 2.9)
	_persona("Male_Adult_04", Vector3(-36.2, 0, -118.4), Vector3(-1, 0, 0), &"wave", 4.4, "soldato")
	_coppia("Male_Adult_03", "Male_Adult_07", Vector3(-7.0, 0, -129.4), Vector3(-8.2, 0, -128.4), 1.6, "soldato", "soldato")
	for i in range(4):
		var id: String = ["Male_Adult_03", "Female_Adult_14", "Male_Adult_12", "Female_Adult_06"][i]
		_persona(id, Vector3(-52.6 + i * 4.0, 0, -123.4), Vector3(0, 0, -1), &"idle" if i % 2 == 0 else &"look_around",
				i * 2.3 + .7, "", ["borsa", "valigia", "", "scatola"][i])
	# Il posto medico: un'infermiera e chi aspetta (una divisa chiara), due militari al camion.
	_coppia("Female_Adult_09", "Male_Adult_07", Vector3(40.4, 0, -103.0), Vector3(41.4, 0, -104.2), 2.2, "medico", "")
	_persona("Female_Adult_13", Vector3(42.0, 0, -100.0), Vector3(-1, 0, 0), &"look_around", 3.1, "", "borsa")
	_coppia("Male_Adult_17", "Male_Adult_04", Vector3(-13.4, 0, -114.0), Vector3(-12.4, 0, -115.0), 5.0, "soldato", "soldato")
	_passeggia("Female_Adult_06", Vector3(0, 0, -100), 6.6, 9.0, .15)
	_passeggia("Male_Adult_17", Vector3(0, 0, -100), 6.6, 9.0, .62)
	_passeggia("Male_Adult_04", Vector3(20.0, 0, -108.0), .9, 7.0, .3)


## Due agenti della Transit Police davanti alla saracinesca della Line 2.
func _metro() -> void:
	_persona("Male_Adult_12", Vector3(2.8, 0, -122.6), Vector3(0, 0, 1), &"idle", 1.2, "agente")
	_persona("Female_Adult_13", Vector3(-2.8, 0, -122.4), Vector3(.2, 0, 1), &"look_around", 3.6, "agente")


# --- Costruzione delle persone ------------------------------------------------------------------------

func _persona(id: String, punto: Vector3, verso: Vector3, azione: StringName, fase: float, ruolo := "",
		bagaglio := "", solido := true) -> Dictionary:
	var nodo := Node3D.new()
	nodo.name = "%s_%d" % [id, agenti.size()]
	add_child(nodo)
	nodo.position = punto
	nodo.rotation.y = atan2(verso.x, verso.z)
	var corpo: Node3D = (MODELLI[id] as PackedScene).instantiate()
	nodo.add_child(corpo)
	var animatore := corpo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip in [&"idle", &"walk", &"sit", &"talk", &"listen"]:
		if animatore.has_animation(clip):
			animatore.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animatore.play(&"idle")
	animatore.seek(fmod(fase, 3.0), true)
	animatore.active = false
	var scheletro := corpo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var agente := {"nodo": nodo, "animatore": animatore, "azione": azione, "fase": fase, "scheletro": scheletro,
			"testa": scheletro.find_bone("Bip01 Head"), "attrezzi": []}
	if ruolo != "":
		_divisa(corpo, ruolo)
		_attrezzi(agente, ruolo)
	if bagaglio != "":
		_bagaglio(nodo, bagaglio, fase)
	if solido:
		var sagoma := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var capsula := CapsuleShape3D.new()
		capsula.radius = .27
		capsula.height = 1.72
		forma.shape = capsula
		forma.position.y = .86
		sagoma.add_child(forma)
		nodo.add_child(sagoma)
	agenti.append(agente)
	return agente


func _coppia(a: String, b: String, punto_a: Vector3, punto_b: Vector3, fase: float, ruolo_a := "", ruolo_b := "") -> void:
	var asse := punto_b - punto_a
	_persona(a, punto_a, asse, &"talk", fase, ruolo_a)
	_persona(b, punto_b, -asse, &"talk", fase + 6.0, ruolo_b)


## Va e viene su un anello stretto (rettilinei e curve) attorno a `centro`.
func _passeggia(id: String, centro: Vector3, larghezza: float, lunghezza: float, fase: float) -> void:
	var curva := Curve3D.new()
	curva.bake_interval = .05
	var dritto := maxf(lunghezza - larghezza, .1)
	var arco := .552285 * larghezza
	var tratto := dritto * 2.0 / 3.0
	curva.add_point(centro + Vector3(-larghezza, 0, -dritto), Vector3.FORWARD * arco, Vector3.BACK * tratto)
	curva.add_point(centro + Vector3(-larghezza, 0, dritto), Vector3.FORWARD * tratto, Vector3.BACK * arco)
	curva.add_point(centro + Vector3(0, 0, lunghezza), Vector3.LEFT * arco, Vector3.RIGHT * arco)
	curva.add_point(centro + Vector3(larghezza, 0, dritto), Vector3.BACK * arco, Vector3.FORWARD * tratto)
	curva.add_point(centro + Vector3(larghezza, 0, -dritto), Vector3.BACK * tratto, Vector3.FORWARD * arco)
	curva.add_point(centro + Vector3(0, 0, -lunghezza), Vector3.RIGHT * arco, Vector3.LEFT * arco)
	curva.add_point(centro + Vector3(-larghezza, 0, -dritto), Vector3.FORWARD * arco)
	var agente := _persona(id, centro, Vector3.FORWARD, &"walk", fase, "", "", false)
	agente["percorso"] = curva
	var velocita: Dictionary = PASSI.get_meta(&"metri_al_secondo", {})
	agente["velocita"] = float(velocita.get(id, 1.25))


## Divisa: il materiale del corpo (vestiti e mani) tinto d'oliva per i militari, di blu notte per gli agenti.
## Le mani prendono il colore dei guanti.
func _divisa(corpo: Node3D, ruolo: String) -> void:
	var tinta := {"soldato": Color(.47, .5, .36), "agente": Color(.3, .33, .45), "medico": Color(.92, .93, .9)}.get(ruolo, Color.WHITE) as Color
	for m in corpo.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null or not mat.resource_name.ends_with("_body"):
				continue
			var chiave := "%s|%s" % [mat.resource_name, ruolo]
			if not _materiali.has(chiave):
				var copia := mat.duplicate() as BaseMaterial3D
				copia.albedo_color = tinta
				copia.roughness = maxf(copia.roughness, .85)
				_materiali[chiave] = copia
			mi.set_surface_override_material(i, _materiali[chiave])


## Elmetto e fucile a tracolla (militari), berretto con visiera (agenti). Seguono la testa e il busto.
func _attrezzi(agente: Dictionary, ruolo: String) -> void:
	if ruolo == "medico":
		return
	var nodo: Node3D = agente.nodo
	var verde := _colore(Color("#3e4632"), .75, .1)
	var nero := _colore(Color("#1a1b1a"), .5, .6)
	var blu := _colore(Color("#1c2436"), .7, .1)
	var copricapo := Node3D.new()
	nodo.add_child(copricapo)
	if ruolo == "soldato":
		var calotta := MeshInstance3D.new()
		var sfera := SphereMesh.new()
		sfera.radius = .158
		sfera.height = .16
		sfera.is_hemisphere = true
		calotta.mesh = sfera
		calotta.material_override = verde
		calotta.scale = Vector3(1.0, 1.0, 1.12)
		copricapo.add_child(calotta)
		var tesa := MeshInstance3D.new()
		var anello := CylinderMesh.new()
		anello.top_radius = .172
		anello.bottom_radius = .178
		anello.height = .02
		tesa.mesh = anello
		tesa.material_override = verde
		tesa.scale = Vector3(1.0, 1.0, 1.12)
		copricapo.add_child(tesa)
		# Fucile in spalla, di traverso sulla schiena.
		var fucile := Node3D.new()
		nodo.add_child(fucile)
		fucile.position = Vector3(.02, 1.22, -.17)
		fucile.rotation = Vector3(0, 0, deg_to_rad(58))
		for pezzo in [[Vector3(0, 0, 0), Vector3(.62, .07, .05)], [Vector3(.42, .01, 0), Vector3(.34, .03, .03)],
				[Vector3(-.36, -.02, 0), Vector3(.24, .1, .045)], [Vector3(.05, -.09, 0), Vector3(.06, .14, .04)]]:
			var parte := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = pezzo[1]
			parte.mesh = box
			parte.position = pezzo[0]
			parte.material_override = nero
			fucile.add_child(parte)
		var cinghia := MeshInstance3D.new()
		var striscia := BoxMesh.new()
		striscia.size = Vector3(.05, .62, .012)
		cinghia.mesh = striscia
		cinghia.material_override = verde
		cinghia.position = Vector3(0, 1.22, .13)
		cinghia.rotation = Vector3(0, 0, deg_to_rad(-38))
		nodo.add_child(cinghia)
	else:
		var berretto := MeshInstance3D.new()
		var cilindro := CylinderMesh.new()
		cilindro.top_radius = .135
		cilindro.bottom_radius = .125
		cilindro.height = .09
		berretto.mesh = cilindro
		berretto.material_override = blu
		berretto.position.y = .03
		copricapo.add_child(berretto)
		var visiera := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(.18, .012, .09)
		visiera.mesh = box
		visiera.material_override = nero
		visiera.position = Vector3(0, -.005, .13)
		copricapo.add_child(visiera)
	agente.attrezzi.append(copricapo)
	_segui_testa(agente)


## Bagaglio ai piedi: valigia (scatola scura), borsa (sacco), scatolone.
func _bagaglio(nodo: Node3D, tipo: String, fase: float) -> void:
	var lato := {"valigia": .62, "borsa": .55, "scatola": .48}.get(tipo, .5) as float
	var modello := {"valigia": "plastic_crate_01", "borsa": "trashbag", "scatola": "cardboard_box_01"}.get(tipo, "cardboard_box_01") as String
	var accanto := Vector3(.42 if int(fase * 10.0) % 2 == 0 else -.42, 0, .15)
	var item: Node3D = l.k.ph(modello, nodo.position + accanto.rotated(Vector3.UP, nodo.rotation.y), fase * 40.0, PRIMA, false, lato)
	item.reparent(self)


func _colore(c: Color, ruvidita: float, metallo: float) -> StandardMaterial3D:
	var chiave := "%s|%.2f|%.2f" % [c.to_html(), ruvidita, metallo]
	if not _materiali.has(chiave):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = ruvidita
		m.metallic = metallo
		_materiali[chiave] = m
	return _materiali[chiave]


## Elmetto e berretto sulla testa: posizione dell'osso della testa, sempre dritti e girati come il corpo.
func _segui_testa(agente: Dictionary) -> void:
	if agente.attrezzi.is_empty() or agente.testa < 0:
		return
	var sk: Skeleton3D = agente.scheletro
	var nodo: Node3D = agente.nodo
	var testa: Vector3 = (sk.global_transform * sk.get_bone_global_pose(agente.testa)).origin
	var copricapo: Node3D = agente.attrezzi[0]
	copricapo.global_position = testa + Vector3.UP * .085
	copricapo.global_rotation = Vector3(0, nodo.global_rotation.y, 0)


# --- Animazione --------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	tempo += delta
	if l == null or l.giocatore == null:
		return
	var visibili: bool = l.epoca == PRIMA or l.giocatore.lente_rect.visible
	var osservatore: Vector3 = l.giocatore.global_position
	for agente in agenti:
		var player: AnimationPlayer = agente.animatore
		var nodo: Node3D = agente.nodo
		var anima := visibili and osservatore.distance_squared_to(nodo.global_position) < VICINO * VICINO
		if player.active != anima:
			player.active = anima
		if not anima:
			continue
		var clip: StringName = agente.azione
		var fase: float = agente.fase
		match clip:
			&"walk":
				var curva: Curve3D = agente.percorso
				var giro := curva.get_baked_length()
				var passo: float = fposmod(tempo * agente.velocita + fase * giro, giro)
				nodo.position = curva.sample_baked(passo, true)
				var avanti := curva.sample_baked(fposmod(passo + .13, giro), true)
				var indietro := curva.sample_baked(fposmod(passo - .13, giro), true)
				var asse := avanti - indietro
				nodo.rotation.y = atan2(asse.x, asse.z)
			&"talk":
				clip = &"talk" if fposmod(tempo + fase, 12.0) < 6.0 else &"listen"
			&"look_around", &"wave":
				var durata := player.get_animation(clip).length
				if fposmod(tempo + fase, durata + 9.0) >= durata:
					clip = &"idle"
		if player.current_animation != clip:
			player.play(clip, .3)
			if clip == &"walk":
				player.seek(fase * player.get_animation(clip).length, true)
		_segui_testa(agente)
