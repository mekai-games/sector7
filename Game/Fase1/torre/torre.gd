extends Node3D
## La torre della Fase 1: cinque piani giocabili (31, 30, 29, il 22 della S-Corp e il cunicolo del 21),
## il vano scala che
## collega 30 e 31, l'ascensore di servizio dal 29 al 22, i solai con i loro crolli e l'involucro
## esterno dei piani che si vedono solo da fuori.
##
## Ogni piano giocabile ha la sua radice ("Piano31"...) e il suo cantiere: geometria unita per
## materiale e zona, collisioni a scatole, occlusori. `aggiorna_visibili()` tiene accesi solo il piano
## del giocatore e quelli accanto (attraverso scale e crolli si vede al massimo un piano più in là).

const M := preload("res://Game/Fase1/torre/misure.gd")
const CANTIERE := preload("res://Game/Mappa/edifici/cantiere.gd")
const MATERIALI := preload("res://Game/Fase1/torre/materiali_torre.gd")
const VANO_SCALA := preload("res://Game/Fase1/torre/vano_scala.gd")
const DETTAGLI := preload("res://Game/Fase1/torre/dettagli.gd")
const PIANI := {
	31: preload("res://Game/Fase1/torre/piano_31.gd"),
	30: preload("res://Game/Fase1/torre/piano_30.gd"),
	29: preload("res://Game/Fase1/torre/piano_29.gd"),
	22: preload("res://Game/Fase1/torre/piano_22.gd"),
	21: preload("res://Game/Fase1/torre/piano_21.gd"),
}
const ASCENSORE := preload("res://Game/Fase1/torre/ascensore.gd")
const COMUNE := -1
## Piani dell'involucro esterno sopra e sotto quelli giocabili.
const INVOLUCRO := Vector2i(18, 32)

var livello: Node3D
var mat
var piani := {}        # numero -> istanza di piano_NN.gd
var radici := {}       # numero -> Node3D
var _cantieri := {}    # numero -> cantiere
var _visibile := -1
## Piani da tenere accesi anche lontani dal giocatore: il 21 (crepa e orda) visto dal palazzo di fronte,
## tre piani più in basso, nel finale della fuga.
var sempre_visibili: Array[int] = []
## Luci di ogni piano (numero -> Array[Light3D]), raccolte la prima volta che servono.
var _luci := {}
## Ombre da riaccendere dopo un cambio di piano, poche per fotogramma (vedi `aggiorna_visibili`).
var _ombre_in_coda: Array[Light3D] = []
## Quante mappe d'ombra si riaccendono per fotogramma. `-- --ombre_subito` le accende tutte insieme
## (com'era prima: serve solo a misurare lo scatto).
const OMBRE_PER_FOTOGRAMMA := 2
## Materiali creati dal cantiere (superfici, tinte, vetri), condivisi da tutti i piani.
var materiali_cantiere: Dictionary
## Dettagli di scena (dettagli.gd): tiene le punte dei cavi per gli effetti vivi.
var dettagli
## Ascensore di servizio 29 → 22 (ascensore.gd).
var ascensore: Node3D


func costruisci(liv: Node3D) -> void:
	livello = liv
	name = "Torre"
	var tavolozza := CANTIERE.new(livello, self)
	mat = MATERIALI.new(tavolozza)
	materiali_cantiere = tavolozza._mat
	for n in PIANI:
		var r := Node3D.new()
		r.name = "Piano%d" % n
		add_child(r)
		radici[n] = r
		var c = CANTIERE.new(livello, r)
		# Le superfici e le tinte già create restano condivise tra i cantieri.
		c._mat = tavolozza._mat
		_cantieri[n] = c
		var piano = PIANI[n].new(livello, c, mat, n)
		piani[n] = piano
		piano.costruisci()
	_solai()
	_vano_scala()
	_involucro()
	dettagli = DETTAGLI.new(self, mat)
	dettagli.costruisci()
	ascensore = ASCENSORE.new()
	add_child(ascensore)
	ascensore.costruisci(self)
	for n in _cantieri:
		_cantieri[n].finisci()


## Punto notevole registrato da un piano ("spawn", "pistola"...): cerca in tutti i piani.
func punto(nome: String) -> Variant:
	for n in piani:
		if piani[n].punti.has(nome):
			return piani[n].punti[nome]
	return null


func porta(piano: int, nome: String) -> Node3D:
	return piani[piano].porte.get(nome)


## Mostra il piano del giocatore e i due vicini; gli altri si spengono (geometria, luci, arredi).
func aggiorna_visibili(quota: float) -> void:
	var p := M.piano_di(quota)
	if p == _visibile:
		return
	_visibile = p
	_ombre_in_coda.clear()
	for n in radici:
		radici[n].visible = absi(n - p) <= 1 or n in sempre_visibili
		# Le luci dei piani accanto illuminano quel poco che si vede da scale e crolli, ma senza
		# ombre: le loro mappe d'ombra costavano quanto quelle del piano del giocatore.
		for l: Light3D in _luci_del_piano(n):
			if not is_instance_valid(l):
				continue
			if n == p and l.get_meta("ombra"):
				if not l.shadow_enabled:
					_ombre_in_coda.append(l)
			else:
				l.shadow_enabled = false
	# Ogni ombra che si accende ridisegna la sua mappa (sei facce per una luce omni): tutte nello stesso
	# fotogramma facevano lo scatto del cambio di piano. Si accendono a coppie, le più vicine prima.
	if "--ombre_subito" in OS.get_cmdline_user_args():
		for l in _ombre_in_coda:
			l.shadow_enabled = true
		_ombre_in_coda.clear()
	else:
		var occhio := Vector3(0, quota, 0)
		var g: Node3D = livello.get("giocatore") if livello else null
		if g:
			occhio = g.global_position
		_ombre_in_coda.sort_custom(func(a: Light3D, b: Light3D) -> bool:
			return a.global_position.distance_squared_to(occhio) > b.global_position.distance_squared_to(occhio))
	set_process(not _ombre_in_coda.is_empty())
	# Il vano dell'ascensore va dal 22 al 29: sopra non si vede.
	if ascensore:
		ascensore.visible = p <= 29


func tieni_visibili(lista: Array) -> void:
	var nuovi: Array[int] = []
	nuovi.assign(lista)
	if nuovi == sempre_visibili:
		return
	sempre_visibili = nuovi
	var p := _visibile
	_visibile = -1
	if p > 0:
		aggiorna_visibili(M.y(p) + 1.0)


func _process(_dt: float) -> void:
	for k in OMBRE_PER_FOTOGRAMMA:
		if _ombre_in_coda.is_empty():
			set_process(false)
			return
		var l: Light3D = _ombre_in_coda.pop_back()
		if is_instance_valid(l) and l.is_visible_in_tree():
			l.shadow_enabled = true


## Le luci di un piano, con l'ombra che avevano alla costruzione (meta "ombra"). Si raccolgono una volta
## sola: cercarle in tutto l'albero a ogni cambio di piano costava anche quello.
func _luci_del_piano(n: int) -> Array:
	if not _luci.has(n):
		var lista: Array = []
		for nodo in radici[n].find_children("*", "Light3D", true, false):
			var l := nodo as Light3D
			if not l.has_meta("ombra"):
				l.set_meta("ombra", l.shadow_enabled)
			lista.append(l)
		_luci[n] = lista
	return _luci[n]


# --- Solai ---------------------------------------------------------------------------

func _solai() -> void:
	# Ogni piano posa il proprio pavimento; il solaio sopra fa da soffitto (il 32 al 31, il 23 al 22).
	var solai: Array[int] = []
	for p in piani:
		for n in [p, p + 1]:
			if not n in solai:
				solai.append(n)
	for n in solai:
		var c = _cantieri[n if _cantieri.has(n) else n - 1]
		c.gruppo = "%d_solaio" % n
		var fori: Array = []
		if piani.has(n):
			fori = piani[n].fori_pavimento()
		if piani.has(n - 1):
			fori.append_array(piani[n - 1].fori_soffitto())
		var soffitto: Material = mat.soffitto_macchiato if n == 32 else mat.soffitto
		c.solaio(M.X0, M.X1, M.Z0, M.Z1, M.y(n), null, soffitto, COMUNE, fori, M.SOLAIO)


# --- Vano scala principale (30 ↔ 31) ---------------------------------------------------------

func _vano_scala() -> void:
	VANO_SCALA.new(self, mat).costruisci()


# --- Involucro esterno ---------------------------------------------------------------------

## Fasce di cemento e vetro scuro sui fronti che nessuno vede da dentro: piani non giocabili e
## appartamenti chiusi dei piani giocabili. Una mesh per materiale, nessuna collisione.
func _involucro() -> void:
	var r := Node3D.new()
	r.name = "Involucro"
	add_child(r)
	var c = CANTIERE.new(livello, r)
	c._mat = _cantieri[31]._mat
	c.gruppo = "involucro"
	var pietra: Material = c.superficie("intonaco_sporco", Color("#5d5e58"), 3.0, .95, "intonaco_n", 1.0)
	var vetro_scuro: Material = c.tinta(Color("#141a1c"), .15, .6)
	var montante: Material = c.tinta(Color("#2a2c2a"), .5, .6)
	# Nel Prima (si vede solo dal palazzo di fronte, alla fine della fase) la torre è pulita.
	var pietra_pulita: Material = c.superficie("intonaco", Color("#a7a398"), 3.0, .9, "intonaco_n", 1.0)
	var vetro_pulito: Material = c.tinta(Color("#22323a"), .06, .8)
	var montante_pulito: Material = c.tinta(Color("#3a3d3d"), .4, .7)
	for n in range(INVOLUCRO.x, INVOLUCRO.y + 1):
		var y := M.y(n)
		var fatti: Array = piani[n].facciate_fatte() if piani.has(n) else []
		for fronte in _fronti():
			for i in fronte.n:
				var chiave := "%s%d" % [fronte.nome, i]
				if chiave in fatti:
					continue
				var a: Vector3 = fronte.da + fronte.dir * 4.0 * i
				var b: Vector3 = a + fronte.dir * 4.0
				var fuori: Vector3 = fronte.fuori
				# Parapetto pieno, nastro di vetro, architrave.
				for ep in [0, 1]:
					var p_: Material = pietra_pulita if ep == 0 else pietra
					_lastra(c, a, b, fuori, y - .25, y + .95, p_, .3, ep)
					_lastra(c, a, b, fuori, y + .95, y + 3.0, vetro_pulito if ep == 0 else vetro_scuro, .06, ep)
					_lastra(c, a, b, fuori, y + 3.0, y + 3.25, p_, .3, ep)
					_lastra(c, a + fronte.dir * 1.98, a + fronte.dir * 2.02, fuori, y + .95, y + 3.0,
							montante_pulito if ep == 0 else montante, .14, ep)
		if n == INVOLUCRO.y:
			# Coronamento in cima alla torre.
			for fronte in _fronti():
				_lastra(c, fronte.da, fronte.da + fronte.dir * 4.0 * fronte.n, fronte.fuori, y + 3.25, y + 4.4, pietra_pulita, .4, 0)
				_lastra(c, fronte.da, fronte.da + fronte.dir * 4.0 * fronte.n, fronte.fuori, y + 3.25, y + 4.4, pietra, .4, 1)
	c.finisci()


func _fronti() -> Array:
	return [
		{"nome": "S", "da": Vector3(M.X0, 0, M.Z0), "dir": Vector3(1, 0, 0), "n": 10, "fuori": Vector3(0, 0, -1)},
		{"nome": "N", "da": Vector3(M.X0, 0, M.Z1), "dir": Vector3(1, 0, 0), "n": 10, "fuori": Vector3(0, 0, 1)},
		{"nome": "O", "da": Vector3(M.X0, 0, M.Z0), "dir": Vector3(0, 0, 1), "n": 5, "fuori": Vector3(-1, 0, 0)},
		{"nome": "E", "da": Vector3(M.X1, 0, M.Z0), "dir": Vector3(0, 0, 1), "n": 5, "fuori": Vector3(1, 0, 0)},
	]


func _lastra(c, a: Vector3, b: Vector3, fuori: Vector3, y0: float, y1: float, m: Material, sp: float, ep := COMUNE) -> void:
	var p0 := Vector3(minf(a.x, b.x), y0, minf(a.z, b.z)) + fuori * (sp * .5 + .02)
	var p1 := Vector3(maxf(a.x, b.x), y1, maxf(a.z, b.z)) + fuori * (sp * .5 + .02)
	var spessore := Vector3(absf(fuori.x), 0, absf(fuori.z)) * sp * .5
	c.tra(p0 - spessore, p1 + spessore, m, ep, false)
