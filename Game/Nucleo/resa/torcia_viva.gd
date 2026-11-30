extends Node
## Torcia con la batteria che non è più quella di una volta: ogni tanto sfarfalla per un attimo,
## qualche volta si spegne quasi del tutto e riparte a scatti. Sfarfalla sempre quando si viene colpiti.
##   var t := TORCIA_VIVA.new(); t.torcia = giocatore.torcia; add_child(t)
##   t.scossa()   (da collegare a vita.ferito)

var torcia: SpotLight3D
var _base := -1.0
var _attesa := 14.0
var _tw: Tween
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_attesa = _rng.randf_range(12.0, 28.0)


func _process(dt: float) -> void:
	if torcia == null:
		return
	if _base < 0.0:
		_base = torcia.light_energy
	if not torcia.visible:
		return
	_attesa -= dt
	if _attesa <= 0.0:
		_attesa = _rng.randf_range(16.0, 40.0)
		sfarfalla(_rng.randf() < .25)


## Una raffica di sfarfallii; con `lunga` la luce muore quasi del tutto prima di riprendersi.
func sfarfalla(lunga := false) -> void:
	if torcia == null or _base < 0.0:
		return
	if _tw and _tw.is_running():
		return
	_tw = create_tween()
	for i in _rng.randi_range(4, 8):
		_tw.tween_property(torcia, "light_energy", _base * _rng.randf_range(.05, .6), _rng.randf_range(.03, .07))
		_tw.tween_property(torcia, "light_energy", _base * _rng.randf_range(.7, 1.05), _rng.randf_range(.03, .09))
	if lunga:
		_tw.tween_property(torcia, "light_energy", _base * .04, .15)
		_tw.tween_interval(_rng.randf_range(.6, 1.3))
		for i in 3:
			_tw.tween_property(torcia, "light_energy", _base * .8, .04)
			_tw.tween_property(torcia, "light_energy", _base * .1, .06)
	_tw.tween_property(torcia, "light_energy", _base, .12)


func scossa() -> void:
	sfarfalla(false)
