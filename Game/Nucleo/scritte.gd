extends RefCounted
## Le scritte nel mondo sono immagini generate (Game/Scritte/*.png, da Game/Fase1/strumenti/genera_scritte.py),
## non testo col font disegnato a runtime: cartelli, targhe, numeri delle porte, la lavagna, la vernice sui
## muri. Ogni scritta ha uno stile e una misura (m): l'immagine è fatta per starci tutta dentro (va a capo
## e si rimpicciolisce), con l'usura dello stile.
##   stampa   caratteri stampati (cartelli, targhe, calendario), un po' consumati
##   stencil  sagoma a spruzzo con i ponticelli (sigle, il camion)
##   gesso    a mano, gesso sulla lavagna (Caveat), grana e sbavature
##   vernice  a mano, vernice spray con le colature (avvisi, i muri della città)
##
## Uso: costruita la Label3D come prima, `SCRITTE.sostituisci(label, "stile")` (o con la misura del pannello).
## Se l'immagine c'è, al posto della Label3D va un quadrato con l'immagine; se no resta la Label3D e la
## scritta finisce nell'elenco (`salva_elenco`, Game/Scritte/elenco.json) da cui lo script genera le immagini.

const CARTELLA := "res://Game/Scritte/"
const ELENCO := "res://Game/Scritte/elenco.json"

static var _elenco := {}
static var _materiali := {}


static func chiave(testo: String, stile: String, misura: Vector2) -> String:
	return "%s_%s" % [stile, ("%s|%s|%.3f|%.3f" % [stile, testo, misura.x, misura.y]).md5_text().substr(0, 12)]


## La misura della scritta come la disegnava la Label3D (righe, corpo, pixel), o quella data.
static func misura_di(l: Label3D) -> Vector2:
	var font: Font = l.font if l.font else ThemeDB.fallback_font
	var righe := l.text.split("\n")
	var largo := 1.0
	for riga in righe:
		largo = maxf(largo, font.get_string_size(riga, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x)
	if l.width > 0.0 and l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		largo = minf(largo, l.width)
	var alto := font.get_height(l.font_size) * righe.size()
	return Vector2(largo, alto) * l.pixel_size


## Mette l'immagine generata al posto della Label3D `l` (stessa posizione, stessi strati). Torna il nodo
## che resta in scena (il quadrato, o la Label3D se l'immagine non c'è ancora).
static func sostituisci(l: Label3D, stile: String, misura := Vector2.ZERO) -> Node3D:
	if l == null or l.text.strip_edges() == "":
		return l
	var m := misura if misura != Vector2.ZERO else misura_di(l)
	m = Vector2(snappedf(m.x, .005), snappedf(m.y, .005))
	var k := chiave(l.text, stile, m)
	_elenco[k] = {"chiave": k, "testo": l.text, "stile": stile, "largo": m.x, "alto": m.y,
			"colore": Color(l.modulate.r, l.modulate.g, l.modulate.b).to_html(false)}
	var percorso := CARTELLA + k + ".png"
	if not ResourceLoader.exists(percorso):
		return l
	var q := MeshInstance3D.new()
	q.name = "Scritta"
	var quad := QuadMesh.new()
	quad.size = m
	q.mesh = quad
	q.material_override = _materiale(percorso, l.shaded)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.layers = l.layers
	q.transform = l.transform
	var padre := l.get_parent()
	if padre:
		padre.add_child(q)
		padre.remove_child(l)
	l.queue_free()
	return q


static func _materiale(percorso: String, ombreggiato: bool) -> StandardMaterial3D:
	var id := percorso + ("|o" if ombreggiato else "|l")
	if _materiali.has(id):
		return _materiali[id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(percorso)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.roughness = .85
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if not ombreggiato:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materiali[id] = m
	return m


## Come `sostituisci`, ma a fine fotogramma: chi crea la Label3D può ancora ritoccarla (font, larghezza,
## colore, rotazione, spostarla sotto un altro nodo). Metadati sulla Label3D: "stile_scritta" e
## "misura_scritta" (Vector2, m) cambiano lo stile e la misura dati qui.
static func dopo(l: Label3D, stile := "stampa", misura := Vector2.ZERO) -> void:
	_rimanda.call_deferred(l, stile, misura)


static func _rimanda(l: Label3D, stile: String, misura: Vector2) -> void:
	if not is_instance_valid(l) or l.is_queued_for_deletion():
		return
	var s: String = l.get_meta("stile_scritta", stile)
	var m: Vector2 = l.get_meta("misura_scritta", misura)
	sostituisci(l, s, m)


## Scrive l'elenco delle scritte incontrate (unito a quello che c'è già) per lo script che genera le immagini.
static func salva_elenco() -> int:
	var tutto := {}
	if FileAccess.file_exists(ELENCO):
		var vecchio: Variant = JSON.parse_string(FileAccess.get_file_as_string(ELENCO))
		if vecchio is Array:
			for v in vecchio:
				tutto[v.chiave] = v
	for k in _elenco:
		tutto[k] = _elenco[k]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARTELLA))
	var f := FileAccess.open(ELENCO, FileAccess.WRITE)
	f.store_string(JSON.stringify(tutto.values(), "\t"))
	f.close()
	return tutto.size()
