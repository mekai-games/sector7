extends Node
## La musica della paura (torre e deposito), guidata dalle creature che vede camera_viva.gd:
##   silenzio      nessuna creatura sveglia vicina: si sentono solo l'edificio e la pioggia
##   tensione      una creatura sveglia entro ~20 m (anche se vaga tranquilla): pedale grave, tremoli
##                 di archi che salgono e spariscono; più è vicina, più è forte
##   inseguimento  una creatura dà la caccia: ostinato di archi, timpani e ottoni; resta qualche
##                 secondo dopo l'ultima caccia, poi lascia il posto alla tensione
##   stacco        quando una creatura si accorge del giocatore (o quando una scena chiama `stacco()`)
## Musiche originali con campioni VSCO 2 CE (CC0), vedi Game/Audio/CREDITS_PARTE.md.
## La crea camera_viva.gd come suo figlio; volume dal bus "Musica" (menu delle opzioni).

const TENSIONE := preload("res://Game/Audio/Musica/tensione.ogg")
const INSEGUIMENTO := preload("res://Game/Audio/Musica/inseguimento.ogg")
const STACCHI := [
	preload("res://Game/Audio/Musica/stacco_1.ogg"), preload("res://Game/Audio/Musica/stacco_2.ogg"),
	preload("res://Game/Audio/Musica/stacco_3.ogg"), preload("res://Game/Audio/Musica/stacco_4.ogg"),
]
## Volumi pieni (dB) dei due strati e degli stacchi.
const VOL_TENSIONE := -3.0
const VOL_CACCIA := -3.0
const VOL_STACCO := -2.0
## Secondi in cui l'inseguimento resta dopo che nessuna creatura dà più la caccia (persa di vista,
## dietro una porta), e in cui dopo resta almeno la tensione.
const CODA_CACCIA := 4.0
const CODA_TENSIONE := 16.0
## Tra uno stacco e l'altro.
const PAUSA_STACCHI := 18.0

var camera: Node
var livello: Node
var tensione := 0.0
var inseguimento := 0.0
var _tensione: AudioStreamPlayer
var _caccia: AudioStreamPlayer
var _stacco: AudioStreamPlayer
var _da_caccia := 1000.0
var _attesa_stacco := 0.0
var _ultimo_stacco := -1
var _muta := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("pulizia_checkpoint")
	_rng.randomize()
	_tensione = _lettore(TENSIONE)
	_caccia = _lettore(INSEGUIMENTO)
	_stacco = _lettore(null)
	var vita: Node = livello.get("vita") if livello else null
	if vita and vita.has_signal("morto"):
		vita.morto.connect(_alla_morte)


func _lettore(flusso: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Musica" if AudioServer.get_bus_index("Musica") >= 0 else "Master"
	if flusso:
		var copia: AudioStreamOggVorbis = flusso.duplicate()
		copia.loop = true
		p.stream = copia
	p.volume_db = -80.0
	add_child(p)
	return p


func _process(dt: float) -> void:
	if camera == null:
		return
	_attesa_stacco = maxf(_attesa_stacco - dt, 0.0)
	_muta = maxf(_muta - dt, 0.0)
	if camera.caccia:
		_da_caccia = 0.0
	else:
		_da_caccia += dt
	if camera.nuove_in_caccia > 0 and inseguimento < .5:
		camera.nuove_in_caccia = 0
		stacco()
	var caccia_voluta := 1.0 if _da_caccia < CODA_CACCIA else 0.0
	var tensione_voluta: float = clampf(camera.inquietudine * 1.3, 0.0, 1.0)
	if _da_caccia < CODA_TENSIONE:
		tensione_voluta = maxf(tensione_voluta, .75)
	# Sotto l'inseguimento la tensione si ritira: suonano insieme solo nel passaggio.
	tensione_voluta *= 1.0 - inseguimento
	if _muta > 0.0:
		caccia_voluta = 0.0
		tensione_voluta = 0.0
	inseguimento = move_toward(inseguimento, caccia_voluta, dt * (1.6 if caccia_voluta > inseguimento else .3))
	tensione = move_toward(tensione, tensione_voluta, dt * (.3 if tensione_voluta > tensione else .18))
	if _muta > 0.0:
		inseguimento = move_toward(inseguimento, 0.0, dt * 2.0)
		tensione = move_toward(tensione, 0.0, dt * 2.0)
	_regola(_caccia, inseguimento, VOL_CACCIA, true)
	_regola(_tensione, tensione, VOL_TENSIONE, false)


## Accende, regola e spegne uno strato. L'inseguimento riparte sempre dall'inizio (attacco pieno);
## la tensione da un punto a caso, così non si riconosce il giro.
func _regola(p: AudioStreamPlayer, livello_strato: float, pieno: float, da_capo: bool) -> void:
	if livello_strato <= .001:
		if p.playing:
			p.stop()
		return
	if not p.playing:
		var da := 0.0 if da_capo else _rng.randf_range(0.0, p.stream.get_length())
		p.play(da)
	p.volume_db = pieno + linear_to_db(livello_strato)


## Un colpo d'orchestra (mai lo stesso due volte di fila), al massimo uno ogni PAUSA_STACCHI secondi.
func stacco(forza := false) -> void:
	if (_attesa_stacco > 0.0 and not forza) or _muta > 0.0:
		return
	_attesa_stacco = PAUSA_STACCHI
	var i := _rng.randi_range(0, STACCHI.size() - 2)
	if i >= _ultimo_stacco:
		i += 1
	_ultimo_stacco = i
	_stacco.stream = STACCHI[i]
	_stacco.volume_db = VOL_STACCO
	_stacco.play()


func _alla_morte() -> void:
	_muta = 3.5
	if _stacco.playing:
		create_tween().tween_property(_stacco, "volume_db", -60.0, .6)


## Ripartenza dal checkpoint: tutto zitto, si riparte dal silenzio.
func pulisci_checkpoint() -> void:
	tensione = 0.0
	inseguimento = 0.0
	_da_caccia = 1000.0
	_attesa_stacco = 3.0
	for p in [_tensione, _caccia, _stacco]:
		p.stop()
	if camera and camera.has_method("dimentica_creature"):
		camera.dimentica_creature()
