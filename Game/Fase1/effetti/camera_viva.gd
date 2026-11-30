extends Node
## La camera di chi ha paura (Fase 1):
##   filtro      grana, vignetta, aberrazione ai bordi, ombre fredde e luci calde, PSX leggero
##               (filtro_camera.gdshader)
##   passo       la testa ondeggia camminando, di più correndo; da fermi il respiro la muove appena
##   paura       sale quando una creatura sveglia è vicina: battito sempre più forte e veloce, vignetta
##               che si stringe e pulsa
##   affanno     dopo una corsa lunga si sente il fiato
##   musica      la guida musica_paura.gd (figlio di questo nodo) con `inquietudine`, `caccia` e
##               `nuove_in_caccia`
##
##   var cv := CAMERA_VIVA.new(); cv.livello = self; add_child(cv)

const FILTRO := preload("res://Game/Fase1/effetti/filtro_camera.gdshader")
const ALTEZZA := 1.65
## Distanza (m) oltre la quale una creatura sveglia non fa più paura.
const DISTANZA_PAURA := 14.0
## Oltre questa distanza (m) una creatura sveglia non mette inquietudine né caccia (la musica tace).
const DISTANZA_MUSICA := 22.0
const MUSICA_PAURA := preload("res://Game/Fase1/effetti/musica_paura.gd")

var livello: Node
var paura := 0.0
var _filtro: ShaderMaterial
var _fase := 0.0
var _ampiezza := 0.0
var _prossimo_battito := 0.0
var _impulso := 0.0
var _corsa := 0.0
var _prossimo_fiato := 0.0
var _controllo := 0.0
var _paura_voluta := 0.0
## 0..1: quanto è vicina la creatura sveglia più vicina, anche se vaga tranquilla (fondo della musica).
var inquietudine := 0.0
## Una creatura dà la caccia al giocatore (insegue, attacca, sfonda, sale le scale, corre guidata).
var caccia := false
## Creature entrate in caccia dall'ultimo controllo: la musica fa uno stacco.
var nuove_in_caccia := 0
var _in_caccia := {}
var _posizioni := {}


func _ready() -> void:
	var musica: Node = MUSICA_PAURA.new()
	musica.name = "MusicaPaura"
	musica.camera = self
	musica.livello = livello
	add_child(musica)
	if "--senza_filtro" in OS.get_cmdline_user_args():
		_filtro = ShaderMaterial.new()
		return
	var strato := CanvasLayer.new()
	strato.name = "FiltroCamera"
	strato.layer = -1
	add_child(strato)
	var rett := ColorRect.new()
	rett.set_anchors_preset(Control.PRESET_FULL_RECT)
	rett.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filtro = ShaderMaterial.new()
	_filtro.shader = FILTRO
	# PSX leggero di serie; `-- --senza_psx` lo toglie, `-- --psx_forte` lo porta ai valori della prova vecchia.
	var args := OS.get_cmdline_user_args()
	_filtro.set_shader_parameter("psx", 0.0 if "--senza_psx" in args else 1.0)
	if "--psx_forte" in args:
		_filtro.set_shader_parameter("righe", 300.0)
		_filtro.set_shader_parameter("livelli", 31.0)
		_filtro.set_shader_parameter("retinatura", 1.0)
	rett.material = _filtro
	strato.add_child(rett)


func _process(dt: float) -> void:
	var g: CharacterBody3D = livello.get("giocatore")
	if g == null:
		return
	var occhio: Camera3D = g.occhio
	var t := Time.get_ticks_msec() * .001
	var attivo: bool = livello.attivo and not g.get("_caduto")
	# Paura: la creatura sveglia più vicina (controllo 4 volte al secondo).
	_controllo -= dt
	if _controllo <= 0.0:
		_controllo = .25
		var p := _paura_dalle_creature(g.global_position)
		_paura_voluta = p if attivo else 0.0
	paura = move_toward(paura, _paura_voluta, dt * (1.5 if _paura_voluta > paura else .35))
	_battito(dt)
	_impulso = maxf(_impulso - dt * 3.0, 0.0)
	_filtro.set_shader_parameter("paura", paura)
	_filtro.set_shader_parameter("battito", _impulso)
	if not attivo:
		return
	# Passo e respiro.
	var orizzontale := Vector2(g.velocity.x, g.velocity.z).length()
	var corre := orizzontale > 5.0
	var altezza: float = g.get("altezza_occhio") if g.get("altezza_occhio") != null else ALTEZZA
	# Accovacciati (0..1 dall'altezza dell'occhio): passi corti e più fitti, poco su e giù, più ondeggiamento
	# di lato e un leggero rollio a ogni passo, come chi avanza curvo e piano.
	var giu := clampf((ALTEZZA - altezza) / (ALTEZZA - 1.12), 0.0, 1.0)
	var voluta := 0.0
	if g.is_on_floor() and orizzontale > .5:
		_fase += dt * orizzontale * lerpf(1.75, 2.7, giu)
		voluta = .05 if corre else lerpf(.032, .026, giu)
	_ampiezza = move_toward(_ampiezza, voluta, dt * .25)
	var respiro := (1.0 + paura * 1.5) * .007
	var x := sin(_fase) * _ampiezza * lerpf(1.0, 1.5, giu) + sin(t * .9) * .004
	var y := sin(_fase * 2.0) * _ampiezza * lerpf(.55, .3, giu) + sin(t * (1.6 + paura * 1.4)) * respiro
	occhio.position = Vector3(x, altezza + y, 0)
	# Il rollio non si somma alla scossa dei colpi (giocatore.gd), che quando c'è comanda lei.
	if float(g.get("_scossa")) <= 0.0 and not g.get("_caduto"):
		occhio.rotation.z = -sin(_fase) * _ampiezza * 1.1 * giu
	# Affanno dopo una corsa lunga.
	_corsa = _corsa + dt if corre else maxf(_corsa - dt * .5, 0.0)
	_prossimo_fiato -= dt
	if _corsa > 4.0 and _prossimo_fiato <= 0.0 and livello.suoni:
		_prossimo_fiato = 2.4
		livello.suoni.suona("respiro", null, -10.0)


func _battito(dt: float) -> void:
	if paura < .15:
		_prossimo_battito = 0.0
		return
	_prossimo_battito -= dt
	if _prossimo_battito <= 0.0:
		_prossimo_battito = lerpf(1.05, .42, paura)
		_impulso = 1.0
		if livello.suoni:
			livello.suoni.suona("battito", null, lerpf(-16.0, -1.0, paura))


## Ripartenza dal checkpoint (la chiama musica_paura.gd): si dimentica chi correva prima.
func dimentica_creature() -> void:
	_in_caccia = {}
	_posizioni = {}
	caccia = false
	nuove_in_caccia = 0
	inquietudine = 0.0
	_controllo = .5


## 0..1: quanto è vicina la creatura sveglia (che insegue, attacca o cerca) più vicina.
## Aggiorna anche `inquietudine`, `caccia` e `nuove_in_caccia` per la musica.
func _paura_dalle_creature(p: Vector3) -> float:
	var minima := INF
	var vicina := INF
	var in_caccia := {}
	var ora := {}
	var gruppi: Array = []
	for s in [livello.get("fuga"), livello.get("scontro"), livello.get("laboratorio"), livello.get("discesa"),
			livello.get("evasione")]:
		if s != null and s.get("mostri") != null:
			gruppi.append(s.mostri)
	# Livelli senza sequenze (il deposito): le creature stanno in `nemici`.
	if livello.get("nemici") is Array:
		gruppi.append(livello.nemici)
	for gruppo: Variant in gruppi:
		var lista: Array = gruppo.values() if gruppo is Dictionary else gruppo
		for m in lista:
			# Prima la validità: l'orda ricrea le creature uccise e qui restavano quelle cancellate (errore ogni
			# 0,25 s, e battito, paura e musica d'inseguimento non si aggiornavano più).
			if not is_instance_valid(m):
				continue
			if m.has_method("_irraggiungibile") and m._irraggiungibile():
				continue
			if not m.visible or not m.e_viva() or m.process_mode == Node.PROCESS_MODE_DISABLED:
				continue
			var d: float = p.distance_to(m.global_position)
			var id: int = m.get_instance_id()
			var prima: Variant = _posizioni.get(id)
			# Corre se in un quarto di secondo ha fatto più di 0,6 m; oltre 4 m è stata spostata di peso
			# (checkpoint, parcheggio), non corre.
			var passo: float = (prima as Vector3).distance_to(m.global_position) if prima != null else 0.0
			var veloce: bool = passo > .6 and passo < 4.0
			ora[id] = m.global_position
			if m.stato != m.DORME and d < DISTANZA_MUSICA:
				vicina = minf(vicina, d)
				# Caccia: chi corre dietro al giocatore, l'orda, e le creature che una scena fa correre.
				if m.stato in [m.INSEGUE, m.ATTACCA, m.ALLA_PORTA, m.SFONDA, m.SCALA] or m.has_meta("orda") \
						or (m.stato == m.GUIDATA and veloce):
					in_caccia[id] = true
			# Le creature dell'orda (fuga finale) sono guidate: fanno paura comunque.
			if not m.stato in [m.ALLERTA, m.INSEGUE, m.ATTACCA, m.ALLA_PORTA, m.CERCA, m.SFONDA] and not m.has_meta("orda"):
				continue
			minima = minf(minima, d)
	nuove_in_caccia = 0
	for id in in_caccia:
		if not _in_caccia.has(id):
			nuove_in_caccia += 1
	_in_caccia = in_caccia
	_posizioni = ora
	caccia = not in_caccia.is_empty()
	inquietudine = 0.0 if vicina == INF else clampf(1.0 - (vicina - 4.0) / (DISTANZA_MUSICA - 4.0), 0.0, 1.0)
	if minima == INF:
		return 0.0
	return clampf(1.0 - (minima - 2.0) / (DISTANZA_PAURA - 2.0), 0.0, 1.0)
