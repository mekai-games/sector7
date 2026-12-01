extends Control
## Schermata di caricamento tra il titolo e il gioco. La torre si costruisce all'avvio (qualche
## secondo): qui si vede nero con la scritta invece del fondo blu di Godot. La scena si carica in
## un thread; poi la costruzione blocca il fotogramma, ma resta a schermo questa schermata.

const FONT := preload("res://Game/UI/font/BarlowCondensed-Medium.ttf")

## Scena da caricare (la imposta il titolo prima di cambiare scena).
static var destinazione := "res://Game/Fase1/Fase1.tscn"

var _scritta: Label
var _t := 0.0
var _richiesta := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	_scritta = Label.new()
	_scritta.text = "LOADING"
	_scritta.add_theme_font_override("font", FONT)
	_scritta.add_theme_font_size_override("font_size", 26)
	_scritta.add_theme_color_override("font_color", Color("#8f9a96"))
	_scritta.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_scritta.position = Vector2(-220, -80)
	_scritta.size = Vector2(180, 40)
	_scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_scritta.anchor_left = 1.0
	_scritta.anchor_top = 1.0
	_scritta.anchor_right = 1.0
	_scritta.anchor_bottom = 1.0
	_scritta.offset_left = -260
	_scritta.offset_top = -84
	_scritta.offset_right = -48
	_scritta.offset_bottom = -44
	add_child(_scritta)


func _process(dt: float) -> void:
	_t += dt
	_scritta.modulate.a = .55 + .45 * sin(_t * 3.0)
	# Due fotogrammi a schermo prima di chiedere la scena: la scritta si vede subito.
	if not _richiesta and _t > .1:
		_richiesta = true
		if destinazione == "res://Game/Fase1/Fase1.tscn":
			preload("res://Game/Nucleo/resa/avviso_web.gd").mostra()
		ResourceLoader.load_threaded_request(destinazione)
		return
	if not _richiesta:
		return
	match ResourceLoader.load_threaded_get_status(destinazione):
		ResourceLoader.THREAD_LOAD_LOADED:
			set_process(false)
			_scritta.modulate.a = 1.0
			if destinazione == "res://Game/Fase1/Fase1.tscn":
				_scritta.text = "LOADING · BUILDING THE TOWER"
			await get_tree().process_frame
			await get_tree().process_frame
			get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(destinazione))
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			set_process(false)
			get_tree().change_scene_to_file(destinazione)
