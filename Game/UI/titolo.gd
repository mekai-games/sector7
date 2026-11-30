extends Control
## Schermata del titolo. Sullo sfondo il Prima e il Dopo dello stesso viale, separati da un
## confine morbido che oscilla piano come il Pendolo. Menu con mouse, tastiera e pad.

const UI := preload("res://Game/UI/interfaccia.gd")
const IMPOSTAZIONI := preload("res://Game/UI/impostazioni.gd")
const SALVATAGGIO := preload("res://Game/Nucleo/salvataggio.gd")
const CARICAMENTO := preload("res://Game/UI/caricamento.gd")
const SCENA_CARICAMENTO := "res://Game/UI/Caricamento.tscn"
## Un'oscillazione completa del confine, in secondi.
const PERIODO := 34.0
const AMPIEZZA := 0.44

var _tempo := PERIODO * 0.25
## "Continue": compare solo se c'è un salvataggio su disco.
var continua: Button
var _epoca_mostrata := -1
var _in_uscita := false

@onready var sfondo: TextureRect = %Sfondo
@onready var colonna: Control = %Colonna
@onready var menu: VBoxContainer = %Menu
@onready var nuova: Button = %NuovaPartita
@onready var impostazioni: Button = %Impostazioni
@onready var esci: Button = %Esci
@onready var titolo: Label = %Titolo
@onready var epoca: Label = %Epoca
@onready var studio: Label = %Studio
@onready var pannello: Control = %PannelloImpostazioni
@onready var nero: ColorRect = %Nero


func _ready() -> void:
	# Mai al rallentatore (il salto finale della torre lascia time_scale basso se si esce a metà).
	Engine.time_scale = 1.0
	IMPOSTAZIONI.carica()
	get_tree().paused = false
	# Per provare una fase senza rigiocare quelle prima: `-- --fase=metro` (anche dal gioco esportato).
	if "--fase=citta" in OS.get_cmdline_user_args():
		_avvia_citta.call_deferred()
		return
	if "--fase=metro" in OS.get_cmdline_user_args():
		_avvia_metro.call_deferred()
		return
	if "--fase=laboratorio" in OS.get_cmdline_user_args():
		_avvia_laboratorio.call_deferred()
		return
	if "--fase=annex" in OS.get_cmdline_user_args():
		_avvia_annex.call_deferred()
		return
	var suoni = preload("res://Game/Audio/suoni.gd").new()
	add_child(suoni)
	suoni.musica("titolo")
	suoni.collega_interfaccia(self)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	titolo.text = UI.TITOLO.to_upper()
	studio.text = UI.STUDIO
	nuova.pressed.connect(_nuova_partita)
	if SALVATAGGIO.esiste():
		continua = nuova.duplicate() as Button
		continua.unique_name_in_owner = false
		continua.name = "Continua"
		continua.text = "Continue"
		menu.add_child(continua)
		menu.move_child(continua, nuova.get_index())
		continua.pressed.connect(_continua)
	impostazioni.pressed.connect(_apri_impostazioni)
	esci.pressed.connect(_esci)
	pannello.chiuso.connect(_chiudi_impostazioni)
	for b: Button in _pulsanti():
		b.mouse_entered.connect(func() -> void:
			if not _in_uscita and not pannello.visible:
				b.grab_focus())
	if OS.has_feature("web"):
		esci.hide()
	_aggiorna_sfondo(0.0)
	_entrata()
	(continua if continua else nuova).grab_focus()
	# Collaudo automatico (Game/Nucleo/collaudo): dal titolo si parte da soli con "New game".
	if "--collaudo" in OS.get_cmdline_user_args() or "--esploratore" in OS.get_cmdline_user_args():
		get_tree().create_timer(4.0).timeout.connect(_nuova_partita)


## Comparsa lenta: dal nero, poi marchio, titolo e menu uno dopo l'altro.
func _entrata() -> void:
	nero.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(nero, "color:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	var i := 0
	for c: Control in [%Marchio, titolo, epoca, menu, %Suggerimento]:
		c.modulate.a = 0.0
		var t := create_tween()
		t.tween_interval(.5 + i * .22)
		t.tween_property(c, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
		i += 1


func _process(dt: float) -> void:
	_tempo += dt
	_aggiorna_sfondo(dt)


func _aggiorna_sfondo(_dt: float) -> void:
	var fase := sin(_tempo * TAU / PERIODO)
	var mat := sfondo.material as ShaderMaterial
	mat.set_shader_parameter("angolo", fase * AMPIEZZA)
	mat.set_shader_parameter("zoom", 1.035 + .025 * sin(_tempo * TAU / 71.0))
	mat.set_shader_parameter("spostamento", Vector2(sin(_tempo * TAU / 97.0) * .006, cos(_tempo * TAU / 83.0) * .004))
	# la didascalia segue l'epoca che occupa più schermo
	var dominante := UI.PRIMA if fase > 0.0 else UI.DOPO
	if dominante != _epoca_mostrata:
		_mostra_epoca(dominante)


func _mostra_epoca(e: int) -> void:
	var prima_volta := _epoca_mostrata < 0
	_epoca_mostrata = e
	var testo := "%s  ·  %s" % [UI.NOMI_EPOCA[e], UI.ORE_EPOCA[e]]
	if prima_volta:
		epoca.text = testo
		epoca.add_theme_color_override("font_color", UI.colore_epoca(e, true))
		return
	var tw := create_tween()
	tw.tween_property(epoca, "self_modulate:a", 0.0, .8)
	tw.tween_callback(func() -> void:
		epoca.text = testo
		epoca.add_theme_color_override("font_color", UI.colore_epoca(e, true)))
	tw.tween_property(epoca, "self_modulate:a", 1.0, 1.2)


func _pulsanti() -> Array[Button]:
	var tutti: Array[Button] = [nuova, impostazioni, esci]
	if continua:
		tutti.push_front(continua)
	return tutti


func _nuova_partita() -> void:
	# Una partita nuova riparte da capo: il vecchio salvataggio non serve più.
	SALVATAGGIO.cancella()
	SALVATAGGIO.da_caricare = {}
	# Prima la mattina del test nell'appartamento 31C (la clip d'apertura); a fine clip la Fase 1.
	CARICAMENTO.destinazione = UI.SCENA_APERTURA
	_esci_verso(func() -> void: get_tree().change_scene_to_file(SCENA_CARICAMENTO))


## Halden Cross (Fase 4) come la si raggiunge dalla città: nel Dopo, pistola e fucile, un kit, il nero della
## fuga giù per le scale. Il salvataggio su disco poi segue la metro.
## Calder Square (Fase 3) come la si raggiunge dal deposito: nel Dopo, dalla porta antincendio, con la pistola e un kit.
func _avvia_citta() -> void:
	SALVATAGGIO.da_caricare = {}
	var citta: Node = load(UI.SCENA_FASE3).instantiate()
	citta.configura_ingresso({"dal_deposito": true, "epoca": 1, "salute": 100.0, "kit": 1, "colpi": 8, "riserva": 16})
	var albero := get_tree()
	albero.root.add_child(citta)
	albero.current_scene = citta
	queue_free()


func _avvia_metro() -> void:
	SALVATAGGIO.da_caricare = {}
	var metro: Node = load(UI.SCENA_FASE4).instantiate()
	metro.configura_ingresso({"dalla_citta": true, "epoca": 1, "salute": 100.0, "kit": 1, "colpi": 8, "riserva": 16,
			"fucile": {"presente": true, "cartucce": 4, "riserva": 8, "attiva": "pistola"}})
	var albero := get_tree()
	albero.root.add_child(metro)
	albero.current_scene = metro
	queue_free()


## Il Lab A-07 (Fase 5) come lo si raggiunge dall'Annex: nel Dopo, dal nero, con pistola e fucile, un kit e il
## pass A-07 preso alla reception. Il salvataggio su disco poi segue il bunker.
func _avvia_laboratorio() -> void:
	SALVATAGGIO.da_caricare = {}
	var lab: Node = load(UI.SCENA_FASE5).instantiate()
	lab.configura_ingresso({"dall_annex": true, "pass_a07": true, "epoca": 1, "salute": 100.0, "kit": 1, "colpi": 8,
			"riserva": 16, "fucile": {"presente": true, "cartucce": 4, "riserva": 8, "attiva": "pistola"}})
	var albero := get_tree()
	albero.root.add_child(lab)
	albero.current_scene = lab
	queue_free()


## Il Service Annex (fine della Fase 4) come ci si arriva col treno della Line S: per provare la sua uscita e il
## passaggio al Lab A-07 senza rifare Halden Cross.
func _avvia_annex() -> void:
	SALVATAGGIO.da_caricare = {}
	var annex: Node = load("res://Game/Metro/Annex.tscn").instantiate()
	annex.configura_ingresso({"epoca": 1, "salute": 100.0, "kit": 1, "colpi": 8, "riserva": 16,
			"fucile": {"presente": true, "cartucce": 4, "riserva": 8, "attiva": "pistola"}})
	var albero := get_tree()
	albero.root.add_child(annex)
	albero.current_scene = annex
	queue_free()


## Riparte dall'ultimo checkpoint salvato (anche nella Fase 2).
func _continua() -> void:
	var dati := SALVATAGGIO.leggi()
	if dati.is_empty():
		_nuova_partita()
		return
	SALVATAGGIO.da_caricare = dati
	CARICAMENTO.destinazione = dati.scena
	_esci_verso(func() -> void: get_tree().change_scene_to_file(SCENA_CARICAMENTO))


func _esci() -> void:
	_esci_verso(func() -> void: get_tree().quit())


func _esci_verso(fine: Callable) -> void:
	if _in_uscita:
		return
	_in_uscita = true
	for b: Button in _pulsanti():
		b.disabled = true
	var tw := create_tween()
	tw.tween_property(nero, "color:a", 1.0, .9).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(fine)


func _apri_impostazioni() -> void:
	var tw := create_tween()
	tw.tween_property(colonna, "modulate:a", 0.0, .2)
	tw.tween_callback(colonna.hide)
	pannello.apri()


func _chiudi_impostazioni() -> void:
	colonna.show()
	create_tween().tween_property(colonna, "modulate:a", 1.0, .25)
	impostazioni.grab_focus()
