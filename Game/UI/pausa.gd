extends CanvasLayer
## Menu di pausa (Esc o Start del pad). Mette in pausa l'albero, libera il mouse e lo
## ricattura alla ripresa se prima era catturato. Non si apre se un pannello modale
## (documento, scelta finale) è aperto: vedi UI.GRUPPO_MODALE.

signal aperta
signal chiusa

const UI := preload("res://Game/UI/interfaccia.gd")
const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")

## Falso durante i momenti in cui la pausa non ha senso (per esempio i titoli di coda).
@export var abilitata := true
@export var sottotitolo_personalizzato := ""
## Apre la pausa se la finestra perde il fuoco mentre si gioca.
@export var pausa_se_perde_fuoco := true

var e_aperta := false
var _mouse_prima := Input.MOUSE_MODE_CAPTURED
var _tw: Tween

@onready var radice: Control = %Radice
@onready var velo: ColorRect = %Velo
@onready var colonna: Control = %Colonna
@onready var riprendi_pulsante: Button = %Riprendi
@onready var impostazioni: Button = %Impostazioni
@onready var titolo: Button = %TornaTitolo
@onready var pannello: Control = %PannelloImpostazioni


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	IMPOSTAZIONI.carica()
	radice.hide()
	%Sottotitolo.text = UI.TITOLO.to_upper() if sottotitolo_personalizzato.is_empty() else sottotitolo_personalizzato
	riprendi_pulsante.pressed.connect(riprendi)
	impostazioni.pressed.connect(_apri_impostazioni)
	titolo.pressed.connect(_torna_al_titolo)
	pannello.chiuso.connect(_chiudi_impostazioni)
	for b: Button in [riprendi_pulsante, impostazioni, titolo]:
		b.mouse_entered.connect(func() -> void:
			if not pannello.visible:
				b.grab_focus())


func _input(event: InputEvent) -> void:
	if not abilitata:
		return
	var tasto: bool = event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == KEY_ESCAPE
	var pad: bool = event is InputEventJoypadButton and event.pressed \
			and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START
	if not (tasto or pad):
		return
	if e_aperta:
		if pannello.visible:
			return  # il pannello si chiude da solo con Esc
		get_viewport().set_input_as_handled()
		riprendi()
	elif not UI.modale_aperto(get_tree()):
		get_viewport().set_input_as_handled()
		apri()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pausa_se_perde_fuoco and abilitata and not e_aperta \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not UI.modale_aperto(get_tree()):
		apri()


func apri() -> void:
	if e_aperta:
		return
	e_aperta = true
	_mouse_prima = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	radice.show()
	colonna.show()
	colonna.modulate.a = 0.0
	var mat := velo.material as ShaderMaterial
	mat.set_shader_parameter("forza", 0.0)
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel()
	_tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("forza", v), 0.0, 1.0, .25)
	_tw.tween_property(colonna, "modulate:a", 1.0, .3).set_delay(.05)
	riprendi_pulsante.grab_focus()
	aperta.emit()


func riprendi() -> void:
	if not e_aperta:
		return
	pannello.chiudi()
	e_aperta = false
	if _tw:
		_tw.kill()
	radice.hide()
	get_tree().paused = false
	Input.mouse_mode = _mouse_prima
	chiusa.emit()


func _apri_impostazioni() -> void:
	colonna.hide()
	pannello.apri()


func _chiudi_impostazioni() -> void:
	if not e_aperta:
		return
	colonna.show()
	impostazioni.grab_focus()


func _torna_al_titolo() -> void:
	e_aperta = false
	get_tree().paused = false
	get_tree().change_scene_to_file(UI.SCENA_TITOLO)
