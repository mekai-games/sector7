extends Node3D
## Edifici esplorabili della strada del Settore 7:
## - condominio al civico 7 (sinistra, z -14..-26);
## - ufficio di collegamento del Ministero (destra, z -28..-40, con il vicolo fino a z -42);
## - biblioteca civica sulla piazza (sinistra, z -80..-92, con l'uscita di sicurezza fino a z -94).
## prototipo.gd chiama solo costruisci(self). I prefabbricati decorativi dei tre lotti vengono tolti qui.

const CANTIERE := preload("res://Game/Mappa/edifici/cantiere.gd")
const CONDOMINIO := preload("res://Game/Mappa/edifici/condominio.gd")
const MINISTERO := preload("res://Game/Mappa/edifici/ministero.gd")
const BIBLIOTECA := preload("res://Game/Mappa/edifici/biblioteca.gd")
const UCCELLI := preload("res://Game/Mappa/edifici/uccelli.gd")
const LOTTI := [Vector2(-22.7, -14.0), Vector2(6.7, -28.0), Vector2(-22.7, -80.0)]
## Volumi coperti: dentro si usa una luce ambiente più bassa.
const INTERNI := [AABB(Vector3(-22.7, -.5, -26.0), Vector3(16.0, 21.3, 12.0)),
		AABB(Vector3(-22.7, 20.8, -22.1), Vector3(6.8, 3.2, 4.2)),
		AABB(Vector3(6.7, -.5, -40.0), Vector3(12.0, 10.9, 12.0)),
		AABB(Vector3(-22.7, -.5, -92.0), Vector3(16.0, 7.5, 12.0))]

var liv: Node3D
var cantiere: CANTIERE
var edifici: Array = []
var oggetti: Array[String] = []
var hud: Label
var ambienti_interni: Array[Environment] = []
var dentro := false
## Zone (x, z) dei lotti dove il Quartiere ha messo volumi pieni invisibili: qui ci sono interni
## e il vicolo del ministero. Vedi STATO.md, «Problemi».
const ZONE_LIBERE := [Rect2(6.62, -42.25, 12.3, 14.25)]


## Costruisce i tre edifici. Chiamata una volta da prototipo.gd in _costruisci().
func costruisci(livello: Node3D) -> void:
	liv = livello
	name = "Edifici"
	livello.add_child(self)
	_togli_prefab()
	_libera_lotti()
	cantiere = CANTIERE.new(livello, self)
	for script in [CONDOMINIO, MINISTERO, BIBLIOTECA]:
		var e = script.new()
		e.costruisci(cantiere, self)
		edifici.append(e)
	cantiere.finisci()
	_ambienti()
	_hud()


func _togli_prefab() -> void:
	for figlio in liv.get_children():
		if not (figlio is Node3D) or not "Prefab_" in str(figlio.scene_file_path) + str(figlio.name):
			continue
		var p: Vector3 = (figlio as Node3D).position
		for lotto: Vector2 in LOTTI:
			if Vector2(p.x, p.z).distance_to(lotto) < .1:
				figlio.queue_free()


## Ritaglia dai volumi invisibili del Quartiere la parte che cade nei lotti degli edifici esplorabili.
func _libera_lotti() -> void:
	var q := liv.get_node_or_null("Quartiere")
	if q == null:
		return
	for corpo in q.find_children("*", "StaticBody3D", true, false):
		if not corpo.find_children("*", "MeshInstance3D", true, false).is_empty():
			continue
		for forma in corpo.get_children():
			if not (forma is CollisionShape3D and forma.shape is BoxShape3D):
				continue
			var c: Vector3 = (forma as CollisionShape3D).global_position
			var d: Vector3 = (forma.shape as BoxShape3D).size
			var r := Rect2(c.x - d.x * .5, c.z - d.z * .5, d.x, d.z)
			for zona: Rect2 in ZONE_LIBERE:
				if not r.intersects(zona) or r.intersection(zona).get_area() < .01:
					continue
				for pezzo in _sottrai(r, zona):
					var nuova := CollisionShape3D.new()
					var b := BoxShape3D.new()
					b.size = Vector3(pezzo.size.x, d.y, pezzo.size.y)
					nuova.shape = b
					corpo.add_child(nuova)
					nuova.global_position = Vector3(pezzo.get_center().x, c.y, pezzo.get_center().y)
				forma.queue_free()
				break


## Rettangolo `r` meno `via`: fino a quattro rettangoli.
func _sottrai(r: Rect2, via: Rect2) -> Array[Rect2]:
	var esito: Array[Rect2] = []
	var i := r.intersection(via)
	if i.position.y > r.position.y:
		esito.append(Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y))
	if i.end.y < r.end.y:
		esito.append(Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y))
	if i.position.x > r.position.x:
		esito.append(Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y))
	if i.end.x < r.end.x:
		esito.append(Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y))
	return esito


func _ambienti() -> void:
	for e in 2:
		var interno := (liv.ambienti[e] as Environment).duplicate() as Environment
		interno.ambient_light_energy = .22 if e == 0 else .3
		interno.ambient_light_color = Color("#d9cdb8") if e == 0 else Color("#9fb5a6")
		interno.fog_density = .0015 if e == 0 else .007
		interno.fog_light_color = interno.fog_light_color if e == 0 else Color("#56655b")
		interno.glow_intensity = .45
		ambienti_interni.append(interno)


func _hud() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 5
	add_child(strato)
	hud = Label.new()
	hud.position = Vector2(28, 84)
	hud.add_theme_font_size_override("font_size", 16)
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .8))
	hud.add_theme_constant_override("shadow_offset_x", 1)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(hud)


func aggiungi_oggetto(nome: String) -> void:
	if not nome in oggetti:
		oggetti.append(nome)
	_aggiorna_hud()


func togli_oggetto(nome: String) -> void:
	oggetti.erase(nome)
	_aggiorna_hud()


func ha_oggetto(nome: String) -> bool:
	return nome in oggetti


func _aggiorna_hud() -> void:
	hud.text = "" if oggetti.is_empty() else "Carrying: " + ", ".join(oggetti).to_lower()


## Stormo che gira sopra `centro`: visibile da lontano.
func stormo(centro: Vector3, raggio: float, quanti: int, colore: Color, ep: int) -> void:
	var s := UCCELLI.new()
	add_child(s)
	s.position = centro
	s.prepara(quanti, raggio, colore, CANTIERE.bit(ep))


func _process(_dt: float) -> void:
	var g = liv.giocatore
	if g == null or not is_instance_valid(g):
		return
	var p: Vector3 = g.global_position + Vector3(0, .9, 0)
	var ora := false
	for volume: AABB in INTERNI:
		if volume.has_point(p):
			ora = true
			break
	if ora:
		if g.occhio.environment != ambienti_interni[g.epoca]:
			g.aggiorna_ambienti(ambienti_interni)
	elif dentro and not liv.nel_bunker:
		g.aggiorna_ambienti(liv.ambienti)
	dentro = ora
