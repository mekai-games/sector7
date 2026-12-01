extends CanvasLayer
## Solo nella versione per browser: la demo finisce sul camion, dopo la fuga dalla torre. Nero, due righe
## e l'invito a scaricare il gioco completo; poi si torna al titolo.
##   FINE_DEMO.mostra(get_tree())

const UI := preload("res://Game/UI/interfaccia.gd")
const FONT := preload("res://Game/UI/font/BarlowCondensed-Medium.ttf")
const CAMION := preload("res://Game/Nucleo/camion.gd")

var _nero: ColorRect
var _testi: VBoxContainer


static func mostra(albero: SceneTree) -> void:
	var s: CanvasLayer = load("res://Game/UI/fine_demo_web.gd").new()
	albero.root.add_child(s)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_nero = ColorRect.new()
	_nero.color = Color(0, 0, 0, 0)
	_nero.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_nero)
	_testi = VBoxContainer.new()
	_testi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_testi.alignment = BoxContainer.ALIGNMENT_CENTER
	_testi.add_theme_constant_override("separation", 18)
	_testi.modulate.a = 0.0
	add_child(_testi)
	_riga("END OF THE BROWSER DEMO", 54, Color("#e8dcc0"))
	_riga("Lucius made it out of the tower. The depot, the city, the metro and Lab A-07 are still ahead.", 24,
			Color("#a9a493"))
	_riga("Download Sector 7 for Windows or macOS on itch.io to play the complete, optimized game.", 24,
			Color("#c8873e"))
	var torna := Button.new()
	torna.text = "Back to title"
	torna.flat = true
	torna.add_theme_font_override("font", FONT)
	torna.add_theme_font_size_override("font_size", 26)
	torna.add_theme_color_override("font_color", Color("#e8dcc0"))
	torna.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	torna.pressed.connect(_al_titolo)
	_testi.add_child(torna)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tw := create_tween()
	tw.tween_property(_nero, "color:a", 1.0, 2.0)
	tw.tween_callback(func() -> void:
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	tw.tween_property(_testi, "modulate:a", 1.0, 1.4)
	tw.tween_callback(torna.grab_focus)


func _riga(testo: String, dimensione: int, colore: Color) -> void:
	var l := Label.new()
	l.text = testo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 900
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", dimensione)
	l.add_theme_color_override("font_color", colore)
	_testi.add_child(l)


func _al_titolo() -> void:
	var albero := get_tree()
	albero.paused = false
	CAMION.spegni_motore(albero)
	queue_free()
	albero.change_scene_to_file(UI.SCENA_TITOLO)
