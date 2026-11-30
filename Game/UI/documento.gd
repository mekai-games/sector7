extends CanvasLayer
## Lettore di documenti a tutto schermo. Quattro varianti:
##   "registro"      registro dattiloscritto su carta d'ufficio ingiallita
##   "nota"          appunto scritto a mano su un foglio a quadretti
##   "foto"          stampa fotografica con la didascalia a mano
##   "trascrizione"  trascrizione di un nastro su modulo continuo
##   "pianta"        un foglio già pronto (l'immagine passata, per esempio la pianta del quartiere)
## API: mostra_documento(titolo, testo, tipo, immagine), chiudi(). E, Esc (o B del pad) chiudono.
## Mentre è aperto il giocatore resta fermo: segnali aperto/chiuso, oppure `blocca` = livello.

signal aperto
signal chiuso

const UI := preload("res://Game/UI/interfaccia.gd")
const HUD := preload("res://Game/UI/hud.gd")
const FOTO_PREDEFINITA := preload("res://Game/UI/immagini/foto_pendolo.jpg")
const F := "res://Game/UI/font/"

## Riferimento: l'altezza del foglio è una frazione dell'altezza dello schermo; i rettangoli
## sono frazioni del foglio; le dimensioni dei caratteri valgono per uno schermo alto 800.
const VARIANTI := {
	"registro": {
		"carta": preload("res://Game/UI/immagini/carta_registro.png"), "altezza": .88, "rotazione": -.35,
		"titolo": Rect2(.09, .118, .82, .05), "corpo": Rect2(.09, .18, .82, .71),
		"font_titolo": "CourierPrime-Bold.ttf", "dim_titolo": 19, "colore_titolo": Color("#1f1d1a"),
		"stile": "TestoMacchina", "dim_corpo": 15, "colore_corpo": Color("#2b2925"), "maiuscolo": true,
		"battitura": true,
	},
	"trascrizione": {
		"carta": preload("res://Game/UI/immagini/carta_trascrizione.png"), "altezza": .9, "rotazione": .25,
		"titolo": Rect2(.115, .088, .77, .04), "corpo": Rect2(.115, .138, .77, .79),
		"font_titolo": "CourierPrime-Bold.ttf", "dim_titolo": 16, "colore_titolo": Color("#22362e"),
		"stile": "TestoMacchina", "dim_corpo": 14, "colore_corpo": Color("#2c3b35"), "maiuscolo": true,
		"battitura": true,
	},
	"nota": {
		"carta": preload("res://Game/UI/immagini/carta_nota.png"), "altezza": .78, "rotazione": -1.8,
		"titolo": Rect2(.155, .072, .78, .08), "corpo": Rect2(.155, .158, .78, .8),
		"font_titolo": "Caveat-wght.ttf", "peso_titolo": 700, "dim_titolo": 31, "colore_titolo": Color("#1d2944"),
		"stile": "TestoMano", "dim_corpo": 26, "colore_corpo": Color("#22304a"), "maiuscolo": false,
		"battitura": false,
	},
	"foto": {
		"carta": preload("res://Game/UI/immagini/carta_foto.png"), "altezza": .8, "rotazione": 1.3,
		"foto": Rect2(70.0 / 1300.0, 70.0 / 1220.0, 1160.0 / 1300.0, 870.0 / 1220.0),
		"titolo": Rect2(.06, .795, .88, .07), "corpo": Rect2(.06, .86, .88, .12),
		"font_titolo": "Caveat-wght.ttf", "peso_titolo": 700, "dim_titolo": 26, "colore_titolo": Color("#34322d"),
		"stile": "TestoMano", "dim_corpo": 22, "colore_corpo": Color("#3d3b36"), "maiuscolo": false,
		"battitura": false,
	},
	"pianta": {
		"carta": preload("res://Game/UI/immagini/carta_registro.png"), "carta_da_immagine": true,
		"altezza": .84, "rotazione": -.5,
		"titolo": Rect2(0, -.06, 1, .045), "corpo": Rect2(0, 0, 0, 0),
		"font_titolo": "BarlowCondensed-Medium.ttf", "dim_titolo": 16, "colore_titolo": Color("#ece5d6"),
		"stile": "TestoMacchina", "dim_corpo": 14, "colore_corpo": Color("#2b2925"), "maiuscolo": true,
		"battitura": false,
	},
}

## Se impostato (di solito il livello), `blocca.attivo` resta falso finché il documento è aperto.
@export var blocca: Node
@export var carta_registro: Texture2D
@export var carta_trascrizione: Texture2D

var e_aperto := false
var tipo := "registro"
var _aperto_al := 0
var _attivo_prima := true
var _tw: Tween
var _font := {}

@onready var radice: Control = %Radice
@onready var velo: ColorRect = %Velo
@onready var foglio: Control = %Foglio
@onready var ombra: ColorRect = %Ombra
@onready var carta: TextureRect = %Carta
@onready var foto: TextureRect = %Foto
@onready var titolo: Label = %TitoloDocumento
@onready var corpo: RichTextLabel = %Corpo
@onready var chiudi_riga: HBoxContainer = %Chiudi


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	radice.hide()
	chiudi_riga.add_child(HUD._tasto("E"))
	var l := Label.new()
	l.text = "close"
	l.theme_type_variation = "Didascalia"
	chiudi_riga.add_child(l)
	get_viewport().size_changed.connect(_disponi)


func mostra_documento(titolo_documento: String, testo: String, tipo_documento := "registro",
		immagine: Texture2D = null) -> void:
	tipo = tipo_documento if VARIANTI.has(tipo_documento) else "registro"
	var v: Dictionary = VARIANTI[tipo]
	carta.texture = immagine if v.get("carta_da_immagine", false) and immagine else v.carta
	if tipo == "registro" and carta_registro:
		carta.texture = carta_registro
	elif tipo == "trascrizione" and carta_trascrizione:
		carta.texture = carta_trascrizione
	foto.visible = tipo == "foto"
	if foto.visible:
		foto.texture = immagine if immagine else FOTO_PREDEFINITA
	# le immagini di altri moduli possono non avere mipmap: col filtro a mipmap sparirebbero
	for r: TextureRect in [carta, foto]:
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if _ha_mipmap(r.texture) \
				else CanvasItem.TEXTURE_FILTER_LINEAR
	titolo.text = titolo_documento.to_upper() if v.maiuscolo else titolo_documento
	titolo.add_theme_font_override("font", _carattere(v.font_titolo, v.get("peso_titolo", 0)))
	titolo.add_theme_color_override("font_color", v.colore_titolo)
	corpo.theme_type_variation = v.stile
	corpo.add_theme_color_override("default_color", v.colore_corpo)
	corpo.text = _bbcode(testo)
	corpo.scroll_to_line(0)
	_disponi()
	if not e_aperto:
		e_aperto = true
		_aperto_al = Time.get_ticks_msec()
		add_to_group(UI.GRUPPO_MODALE)
		if blocca and "attivo" in blocca:
			_attivo_prima = blocca.attivo
			blocca.attivo = false
		aperto.emit()
	_anima_apertura(v.battitura)


func chiudi() -> void:
	if not e_aperto:
		return
	e_aperto = false
	remove_from_group(UI.GRUPPO_MODALE)
	if blocca and "attivo" in blocca:
		# Morti mentre si leggeva (il fuoco ferisce anche a documento aperto): si resta fermi, la ripartenza
		# dal checkpoint riaccende il livello. Prima si camminava e si sparava da morti.
		var v: Variant = blocca.get("vita")
		var morto: bool = v != null and is_instance_valid(v) and v.get("e_morto") == true
		blocca.attivo = _attivo_prima and not morto
	if _tw:
		_tw.kill()
	var mat := velo.material as ShaderMaterial
	_tw = create_tween().set_parallel()
	_tw.tween_property(foglio, "modulate:a", 0.0, .22)
	_tw.tween_property(foglio, "position:y", foglio.position.y + 18.0, .22)
	_tw.tween_property(chiudi_riga, "modulate:a", 0.0, .15)
	_tw.tween_method(func(f: float) -> void: mat.set_shader_parameter("forza", f), 1.0, 0.0, .28)
	_tw.chain().tween_callback(radice.hide)
	chiuso.emit()


func _input(event: InputEvent) -> void:
	if not e_aperto:
		return
	var chiusura: bool = event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") \
			or (InputMap.has_action("g_usa") and event.is_action_pressed("g_usa")) \
			or (event is InputEventKey and event.pressed and not event.echo
				and ((event as InputEventKey).physical_keycode in [KEY_E, KEY_ESCAPE]
					or (tipo == "pianta" and (event as InputEventKey).physical_keycode == KEY_M)))
	if chiusura:
		get_viewport().set_input_as_handled()
		if Time.get_ticks_msec() - _aperto_al > 220:
			chiudi()
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_up", true):
		get_viewport().set_input_as_handled()
		var barra := corpo.get_v_scroll_bar()
		barra.value += 48.0 * (1.0 if event.is_action_pressed("ui_down", true) else -1.0)


func _anima_apertura(battitura: bool) -> void:
	radice.show()
	if _tw:
		_tw.kill()
	var mat := velo.material as ShaderMaterial
	var y := foglio.position.y
	foglio.position.y = y + 26.0
	foglio.modulate.a = 0.0
	chiudi_riga.modulate.a = 0.0
	corpo.visible_ratio = 0.0 if battitura else 1.0
	_tw = create_tween().set_parallel()
	_tw.tween_method(func(f: float) -> void: mat.set_shader_parameter("forza", f), 0.0, 1.0, .3)
	_tw.tween_property(foglio, "modulate:a", 1.0, .35).set_delay(.05)
	_tw.tween_property(foglio, "position:y", y, .5).set_delay(.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(chiudi_riga, "modulate:a", 1.0, .4).set_delay(.45)
	if battitura:
		# il testo compare come battuto a macchina, ma in fretta: si legge subito
		var durata := clampf(corpo.get_total_character_count() / 260.0, .5, 1.6)
		_tw.tween_property(corpo, "visible_ratio", 1.0, durata).set_delay(.3)


## Dimensioni e posizioni secondo la variante e lo schermo.
func _disponi() -> void:
	if not is_node_ready():
		return
	var v: Dictionary = VARIANTI[tipo]
	var schermo := radice.get_viewport_rect().size
	var tex: Texture2D = carta.texture
	var rapporto := float(tex.get_width()) / tex.get_height()
	var alto: float = schermo.y * float(v.altezza)
	var largo := alto * rapporto
	if largo > schermo.x * .9:
		largo = schermo.x * .9
		alto = largo / rapporto
	var k: float = alto / (800.0 * v.altezza)
	foglio.size = Vector2(largo, alto)
	foglio.position = Vector2((schermo.x - largo) * .5, (schermo.y - alto) * .5 - 18.0)
	foglio.pivot_offset = foglio.size * .5
	foglio.rotation_degrees = v.rotazione
	carta.position = Vector2.ZERO
	carta.size = foglio.size
	var m := 42.0
	ombra.position = Vector2(-m, -m + 10.0)
	ombra.size = foglio.size + Vector2(m, m) * 2.0
	(ombra.material as ShaderMaterial).set_shader_parameter("dimensione", ombra.size)
	(ombra.material as ShaderMaterial).set_shader_parameter("margine", m)
	if v.has("foto"):
		_colloca(foto, v.foto)
	_colloca(titolo, v.titolo)
	_colloca(corpo, v.corpo)
	titolo.add_theme_font_size_override("font_size", roundi(v.dim_titolo * k))
	for nome in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		corpo.add_theme_font_size_override(nome, roundi(v.dim_corpo * k))
	chiudi_riga.position = Vector2((schermo.x - chiudi_riga.size.x) * .5, foglio.position.y + alto + 22.0)


func _colloca(c: Control, r: Rect2) -> void:
	c.position = r.position * foglio.size
	c.size = r.size * foglio.size


func _carattere(file: String, peso: int) -> Font:
	var chiave := "%s:%d" % [file, peso]
	if not _font.has(chiave):
		var base: FontFile = load(F + file)
		if peso > 0:
			var fv := FontVariation.new()
			fv.base_font = base
			fv.variation_opentype = {"wght": peso}
			_font[chiave] = fv
		else:
			_font[chiave] = base
	return _font[chiave]


var _mipmap := {}


func _ha_mipmap(tex: Texture2D) -> bool:
	if tex == null:
		return false
	if not _mipmap.has(tex):
		var img := tex.get_image()
		_mipmap[tex] = img != null and img.has_mipmaps()
	return _mipmap[tex]


## Il testo arriva dal livello: niente BBCode involontario.
func _bbcode(testo: String) -> String:
	return testo.replace("[", "[lb]")
