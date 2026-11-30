extends CanvasLayer
## Strato di sopravvivenza sopra l'HUD: vita e kit medici (in basso a sinistra), colpi (in basso
## a destra, solo con la pistola) e sopra di loro l'oggetto da lanciare in mano, bordo rosso dei colpi subiti, bande nere delle scene e schermo
## nero di morte e dissolvenze.

## Vita e colpi stanno sopra la riga dei comandi in basso (hud.gd, `mostra_aiuto`), che va su due righe.
const ALZATA := 44
const UI := preload("res://Game/UI/interfaccia.gd")
const TEMA := preload("res://Game/UI/tema.tres")
const FONT := preload("res://Game/UI/font/BarlowCondensed-SemiBold.ttf")
const FONT_LEGGERO := preload("res://Game/UI/font/BarlowCondensed-Medium.ttf")
const ROSSO := Color("#b3271f")

const SHADER_BORDO := """
shader_type canvas_item;
uniform float forza : hint_range(0.0, 1.0) = 0.0;
uniform float battito : hint_range(0.0, 1.0) = 0.0;
uniform vec4 colore : source_color = vec4(0.26, 0.012, 0.008, 1.0);
float caso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV - 0.5;
	p.x *= 1.6;
	float r = length(p);
	// Bordo sporco e irregolare, non un ovale: sangue scuro che entra dai lati.
	float n = rumore(UV * vec2(9.0, 6.0)) * 0.6 + rumore(UV * vec2(27.0, 18.0)) * 0.4;
	float bordo = smoothstep(0.32, 0.85, r + (n - 0.5) * 0.24);
	float a = bordo * (forza * 0.9 + battito * 0.35);
	COLOR = vec4(colore.rgb * (0.65 + 0.6 * n), clamp(a, 0.0, 0.92));
}
"""

var _radice: Control
var _bordo: ColorRect
var _mat_bordo: ShaderMaterial
var _barra_fondo: ColorRect
var _barra: ColorRect
var _kit: Label
var _gruppo_vita: Control
var _colpi: Label
var _riserva: Label
var _gruppo_colpi: Control
var _nome_arma: Label
var _lanciabile: Label
var _basso: Label
var _allerta: Allerta


## Archi attorno al centro dello schermo verso le creature sospettose che stanno notando il giocatore
## (mostro.sospetto): corti e chiari all'inizio, lunghi e rossi quando sta per scoprirlo o lo caccia.
class Allerta extends Control:
	## [angolo (0 = davanti, positivo a destra), livello 0..1]
	var archi: Array = []
	var colore_basso := Color.WHITE
	var colore_alto := Color.RED

	func _draw() -> void:
		var centro := size * .5
		for a in archi:
			var verso: float = a[0] - PI * .5
			var l: float = a[1]
			var mezzo := .1 + .28 * l
			var c := colore_basso.lerp(colore_alto, smoothstep(.35, 1.0, l))
			c.a = .3 + .6 * minf(l * 1.4, 1.0)
			draw_arc(centro, 70.0, verso - mezzo, verso + mezzo, 20, Color(0, 0, 0, c.a * .5), 6.0 + 3.0 * l, true)
			draw_arc(centro, 70.0, verso - mezzo, verso + mezzo, 20, c, 3.0 + 3.0 * l, true)
var _nero: ColorRect
var _testo_nero: Label
var _banda_su: ColorRect
var _banda_giu: ColorRect
var _forza := 0.0
var _vita := 1.0
var _visibile_vita := 0.0
var _tw_nero: Tween
var _tw_bande: Tween


func _ready() -> void:
	layer = 7
	_radice = Control.new()
	_radice.theme = TEMA
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_radice)

	_bordo = ColorRect.new()
	_bordo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bordo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER_BORDO
	_mat_bordo = ShaderMaterial.new()
	_mat_bordo.shader = shader
	_bordo.material = _mat_bordo
	_radice.add_child(_bordo)

	# Vita: una barra sottile, piena di avorio, che arrossisce sotto il 35%.
	_gruppo_vita = Control.new()
	_gruppo_vita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gruppo_vita.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_gruppo_vita.offset_left = 30
	_gruppo_vita.offset_top = -62 - ALZATA
	_gruppo_vita.modulate.a = 0.0
	_radice.add_child(_gruppo_vita)
	var titolo := _etichetta("VITALS", 14, Color(UI.AVORIO, .55), FONT)
	titolo.position = Vector2(0, -20)
	_gruppo_vita.add_child(titolo)
	_barra_fondo = ColorRect.new()
	_barra_fondo.color = Color(0, 0, 0, .45)
	_barra_fondo.size = Vector2(220, 7)
	_gruppo_vita.add_child(_barra_fondo)
	_barra = ColorRect.new()
	_barra.color = UI.AVORIO
	_barra.size = Vector2(220, 7)
	_gruppo_vita.add_child(_barra)
	_kit = _etichetta("", 17, UI.AVORIO, FONT_LEGGERO)
	_kit.position = Vector2(232, -9)
	_gruppo_vita.add_child(_kit)

	_gruppo_colpi = Control.new()
	_gruppo_colpi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gruppo_colpi.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_gruppo_colpi.offset_left = -150
	_gruppo_colpi.offset_top = -96 - ALZATA
	_gruppo_colpi.hide()
	_radice.add_child(_gruppo_colpi)
	_colpi = _etichetta("8", 46, UI.AVORIO, FONT)
	_colpi.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_colpi.size = Vector2(70, 50)
	_gruppo_colpi.add_child(_colpi)
	_riserva = _etichetta("/ 0", 22, Color(UI.AVORIO, .6), FONT_LEGGERO)
	_riserva.position = Vector2(76, 18)
	_gruppo_colpi.add_child(_riserva)
	# Il nome dell'arma in mano, piccolo sopra i colpi (con due armi).
	_nome_arma = _etichetta("", 13, Color(UI.AVORIO, .55), FONT)
	_nome_arma.position = Vector2(4, -14)
	_gruppo_colpi.add_child(_nome_arma)

	# Accovacciato: una parola piccola sotto la vita.
	_basso = _etichetta("CROUCHED", 15, Color(UI.AVORIO, .7), FONT)
	_basso.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_basso.offset_left = 30
	_basso.offset_top = -40 - ALZATA
	_basso.modulate.a = 0.0
	_radice.add_child(_basso)
	_allerta = Allerta.new()
	_allerta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_allerta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_allerta.colore_basso = UI.AVORIO
	_allerta.colore_alto = ROSSO
	_radice.add_child(_allerta)

	# Bottiglia o mattone in mano: una riga sopra i colpi.
	_lanciabile = _etichetta("", 18, Color(UI.AVORIO, .8), FONT_LEGGERO)
	_lanciabile.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_lanciabile.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lanciabile.offset_left = -300
	_lanciabile.offset_right = -34
	_lanciabile.offset_top = -126 - ALZATA
	_lanciabile.offset_bottom = -102 - ALZATA
	_radice.add_child(_lanciabile)

	for su in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if su else Control.PRESET_BOTTOM_WIDE)
		b.offset_top = 0
		b.offset_bottom = 0
		_radice.add_child(b)
		if su:
			_banda_su = b
		else:
			_banda_giu = b

	_nero = ColorRect.new()
	_nero.color = Color.BLACK
	_nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nero.modulate.a = 0.0
	_radice.add_child(_nero)
	_testo_nero = _etichetta("", 34, Color(UI.AVORIO, .85), FONT_LEGGERO)
	_testo_nero.set_anchors_preset(Control.PRESET_CENTER)
	_testo_nero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_testo_nero.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_testo_nero.grow_vertical = Control.GROW_DIRECTION_BOTH
	_nero.add_child(_testo_nero)


func _etichetta(testo: String, dim: int, colore: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .55))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _process(dt: float) -> void:
	_forza = move_toward(_forza, 0.0, dt * 1.4)
	var basso := clampf((.4 - _vita) / .4, 0.0, 1.0)
	var battito := basso * (.55 + .45 * sin(Time.get_ticks_msec() * .006))
	_mat_bordo.set_shader_parameter("forza", _forza)
	_mat_bordo.set_shader_parameter("battito", battito)
	_bordo.visible = _forza > .001 or basso > 0.0
	# La barra si mostra quando serve (ferito, kit in tasca) e poi si attenua.
	var obiettivo := 1.0 if (_vita < .999 or _kit.text != "") else .0
	_visibile_vita = move_toward(_visibile_vita, obiettivo, dt * 1.5)
	_gruppo_vita.modulate.a = _visibile_vita
	var liv := get_parent()
	var g: Node = liv.get("giocatore") if liv else null
	var giu: bool = g != null and g.get("accovacciato") == true
	_basso.modulate.a = move_toward(_basso.modulate.a, 1.0 if giu else 0.0, dt * 5.0)
	_aggiorna_allerta(liv)


func _aggiorna_allerta(liv: Node) -> void:
	var archi: Array = []
	var cam := get_viewport().get_camera_3d()
	if cam and liv and liv.get("attivo") == true:
		for m in get_tree().get_nodes_in_group("creature"):
			if not m.get("sospettosa") or not m.is_visible_in_tree() or not m.e_viva():
				continue
			var l: float = m.sospetto
			if m.stato in [m.ALLERTA, m.INSEGUE, m.ATTACCA, m.SFONDA, m.ALLA_PORTA, m.SCALA, m.STORDITA]:
				l = 1.0
			if l < .03:
				continue
			var locale: Vector3 = cam.global_transform.affine_inverse() * (m.global_position as Vector3)
			archi.append([atan2(locale.x, -locale.z), l])
	archi.sort_custom(func(a, b): return a[1] > b[1])
	if archi.size() > 4:
		archi.resize(4)
	if archi != _allerta.archi:
		_allerta.archi = archi
		_allerta.queue_redraw()


func imposta_vita(frazione: float, kit: int) -> void:
	_vita = clampf(frazione, 0.0, 1.0)
	var tw := create_tween()
	tw.tween_property(_barra, "size:x", 220.0 * _vita, .25).set_trans(Tween.TRANS_SINE)
	_barra.color = ROSSO.lerp(UI.AVORIO, clampf((_vita - .2) / .3, 0.0, 1.0))
	_kit.text = ("[H] Medkit ×%d" % kit) if kit > 0 else ""


func colpo(intensita: float) -> void:
	_forza = clampf(_forza + intensita, 0.0, 1.0)


func curato() -> void:
	var tw := create_tween()
	tw.tween_property(_barra, "modulate", Color(UI.SALVIA_CHIARA, 1.0), .15)
	tw.tween_property(_barra, "modulate", Color.WHITE, .8)


func imposta_colpi(visibile: bool, caricatore := 0, riserva := 0) -> void:
	_gruppo_colpi.visible = visibile
	_colpi.text = str(caricatore)
	_colpi.add_theme_color_override("font_color", UI.AVORIO if caricatore > 0 else ROSSO)
	_riserva.text = "/ %d" % riserva


## Il nome dell'arma in mano ("" = niente).
func imposta_arma(nome: String) -> void:
	if _nome_arma:
		_nome_arma.text = nome


## Oggetto da lanciare in mano ("" = niente).
func imposta_lanciabile(nome: String) -> void:
	_lanciabile.text = "" if nome == "" else "[G] %s" % nome


## Bande nere sopra e sotto (scene guidate).
func bande(attive: bool, durata := .6) -> void:
	if _tw_bande:
		_tw_bande.kill()
	var alto := get_viewport().get_visible_rect().size.y * (.11 if attive else 0.0)
	_tw_bande = create_tween().set_parallel()
	_tw_bande.tween_property(_banda_su, "offset_bottom", alto, durata).set_trans(Tween.TRANS_SINE)
	_tw_bande.tween_property(_banda_giu, "offset_top", -alto, durata).set_trans(Tween.TRANS_SINE)


## Schermo nero con testo facoltativo. `await hud_vita.nero(...)` attende la fine della dissolvenza.
func nero(durata := .8, testo := "") -> Signal:
	if _tw_nero:
		_tw_nero.kill()
	_testo_nero.text = testo
	_testo_nero.reset_size()
	_testo_nero.position = -_testo_nero.size * .5
	_tw_nero = create_tween()
	_tw_nero.tween_property(_nero, "modulate:a", 1.0, durata)
	return _tw_nero.finished


func dissolvi_da_nero(durata := 1.4) -> Signal:
	if _tw_nero:
		_tw_nero.kill()
	_tw_nero = create_tween()
	_tw_nero.tween_property(_nero, "modulate:a", 0.0, durata).set_trans(Tween.TRANS_SINE)
	_tw_nero.tween_callback(func() -> void: _testo_nero.text = "")
	return _tw_nero.finished


func nero_subito() -> void:
	if _tw_nero:
		_tw_nero.kill()
	_nero.modulate.a = 1.0


func morte() -> void:
	_forza = 1.0
	nero(1.8, "")
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void:
		_testo_nero.text = "You didn't make it."
		_testo_nero.reset_size()
		_testo_nero.position = -_testo_nero.size * .5)
