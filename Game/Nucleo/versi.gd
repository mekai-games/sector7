extends Node
## I versi di Lucius (Game/Audio/Voci/Versi_1 e Versi_2): esclamazioni brevi su quello che succede al giocatore.
## Li chiama livello_base.gd (ferite, morte, cose chiuse o rotte, oggetti presi, creature, cadute, arma scarica) e
## qualche livello (l'inseguimento in piazza). Mai due versi troppo vicini, ognuno con la sua attesa, e niente
## versi nelle scene (livello spento), salvo la morte.
##
##   versi.di("ouch")                       subito, se le attese lo permettono
##   versi.di("so_annoying", .35)           con una probabilità

const CARTELLA := "res://Game/Audio/Voci/"
## nome → [file, attesa propria in secondi]
const VERSI := {
	"shit": ["Versi_1/01_shit.wav", 14.0],
	"so_annoying": ["Versi_1/02_theyre_so_annoying.wav", 50.0],
	"so_close": ["Versi_1/03_so_close.wav", 25.0],
	"ahg": ["Versi_1/04_ahg.wav", 2.5],
	"mh": ["Versi_1/05_mh.wav", 30.0],
	"hh": ["Versi_1/06_hh.wav", 4.0],
	"ohw": ["Versi_1/07_ohw.wav", 30.0],
	"fuck": ["Versi_1/08_fuck.wav", 25.0],
	"ahhh": ["Versi_2/01_ahhh.wav", 0.0],
	"doesnt_work": ["Versi_2/02_it_doesnt_work.wav", 14.0],
	"closed": ["Versi_2/03_this_is_closed.wav", 10.0],
	"ouch": ["Versi_2/04_ouch.wav", 2.5],
	"oof": ["Versi_2/05_oof.wav", 3.0],
	"got_it": ["Versi_2/06_got_it.wav", 4.0],
	"run": ["Versi_2/07_run_run_run.wav", 60.0],
}
## Fra un verso e l'altro, qualunque.
const PAUSA := 2.2

var livello: Node
var _voce: AudioStreamPlayer
var _ultimo := {}
var _ultimo_qualunque := -100.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_voce = AudioStreamPlayer.new()
	_voce.bus = &"Effetti" if AudioServer.get_bus_index(&"Effetti") >= 0 else &"Master"
	_voce.volume_db = -3.0
	add_child(_voce)


## `probabilita` < 1: a volte sì, a volte no. `sempre`: anche a livello spento o mentre si parla (la morte).
func di(nome: String, probabilita := 1.0, sempre := false) -> void:
	if not VERSI.has(nome) or not is_inside_tree():
		return
	var ora := Time.get_ticks_msec() / 1000.0
	if not sempre:
		if livello and not livello.get("attivo"):
			return
		if ora - _ultimo_qualunque < PAUSA or ora - float(_ultimo.get(nome, -100.0)) < float(VERSI[nome][1]):
			return
		if _rng.randf() > probabilita:
			return
	var flusso := load(CARTELLA + VERSI[nome][0]) as AudioStream
	if flusso == null:
		return
	_ultimo[nome] = ora
	_ultimo_qualunque = ora
	_voce.stream = flusso
	_voce.pitch_scale = _rng.randf_range(.97, 1.03)
	_voce.play()


func ferito(rimasti: float) -> void:
	if rimasti < .2:
		if _rng.randf() < .5:
			di("fuck")
		else:
			di("ahg")
	elif rimasti < .5:
		di("ahg", .8)
	else:
		di("ouch", .8)


## Un messaggio dopo aver usato qualcosa: chiuso, sigillato, bloccato → «This is closed»; morto, senza corrente
## → «It doesn't work».
const CHIUSO := ["locked", "sealed", "closed", "jammed", "won't open", "won't budge", "barred", "shut", "padlock"]
const ROTTO := ["doesn't work", "no power", "dead", "no charge", "nothing happens", "won't start", "empty sockets"]
func dopo_un_uso(testo: String) -> void:
	var t := testo.to_lower()
	for parola: String in CHIUSO:
		if t.contains(parola):
			di("closed")
			return
	for parola: String in ROTTO:
		if t.contains(parola):
			di("doesnt_work")
			return


func creatura_sveglia(creatura: Node3D) -> void:
	var g: Node3D = livello.get("giocatore") if livello else null
	if g and is_instance_valid(creatura) and creatura.global_position.distance_to(g.global_position) < 20.0:
		di("ohw", .7)


func creatura_morta(creatura: Node3D) -> void:
	var g: Node3D = livello.get("giocatore") if livello else null
	if g == null or not is_instance_valid(creatura):
		return
	if creatura.global_position.distance_to(g.global_position) < 3.0:
		di("so_close")
	else:
		di("so_annoying", .35)
