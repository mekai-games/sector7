extends RefCounted
## Dati del quartiere condivisi da costruzione, prova del percorso e pianta.
## Coordinate in metri; -Z verso il Settore 7, x < 0 a sinistra (ovest), x > 0 a destra (est).

# Strade laterali: carreggiata da 12 m e marciapiede lungo il retro della fascia di torri.
const OVEST_X := -32.0          # asse della strada ovest (Via dei Tintori), carreggiata -38..-26
const EST_X := 32.0             # asse della strada est (Viale della Stazione), carreggiata 26..38
const FILA := 38.0              # facciata delle case basse esterne (|x|)
const FONDO := 54.0             # retro delle case basse (|x|): bordo del quartiere
const FASCIA := 22.9            # retro della fascia di torri lungo la strada principale (|x|)
const NORD := 16.0              # testata nord delle strade laterali
const BANCHINA := -56.0         # inizio delle banchine sul canale
const CANALE := -60.0           # bordo del canale (acqua a y -2.6)
const TETTO := 10.5             # quota dei tetti percorribili (tre piani da 3,5 m)

# Vicoli che attraversano la fascia di torri (z nord, z sud).
const V_OVEST_1 := Vector2(3.8, -.5)      # Vicolo del Forno: aperto PRIMA, crollo DOPO
const V_OVEST_2 := Vector2(-27.2, -31.5)  # Vicolo delle Felci: varco militare PRIMA, aperto DOPO
const V_EST_1 := Vector2(-12.1, -16.0)    # Passaggio della Farmacia: macerie all'imbocco DOPO
const V_EST_2 := Vector2(-55.2, -59.8)    # Calata della Fermata: ingresso della metro (Game/Mondo), chiuso

# Sottopasso pedonale sotto la strada principale.
const SOTTO_Y := -3.35          # piano di calpestio (sopra la soglia di caduta -3.5)
const SOTTO_TETTO := -.35       # intradosso del soffitto
const SOTTO_Z := Vector2(-46.0, -49.0)
const SOTTO_X := Vector2(-26.0, 26.0)
const SCALA_OVEST := Rect2(-25.8, -46.0, 2.4, 7.5)   # x, z (sud), larghezza, lunghezza verso nord
const SCALA_EST := Rect2(23.4, -56.0, 2.4, 7.0)
const CANCELLO_X := -14.0
const CROLLO := Vector2(-4.5, 4.5)
const CUNICOLO_Z := Vector2(-42.8, -45.7)
const BRECCE := [-7.22, 7.22]   # centri delle brecce (larghe 2,89 m, una lastra di parete)

# Cordone militare sulla strada est.
const RECINTO_Z := -36.0
const FOSSO := Vector2(-38.0, -44.0)

# Torre del Settore 7, riferimento visibile dalla strada principale e dai tetti.
const TORRE := Vector3(0, 0, -168)

## Mappe condivise (BaseColor, Normal) per i materiali triplanari.
const MAPPE := {
	"cemento": ["res://Overgrown/runtime/material_maps/5f99f0c5f7fad61e5e9b.jpg",
		"res://Overgrown/runtime/material_maps/ce59fe1fbdd52cfeb27b.jpg"],
	"cemento_dopo": ["res://Overgrown/runtime/material_maps/9ea76d1c0e9100fcc258.jpg",
		"res://Overgrown/runtime/material_maps/c25ad6ff039b3e9dd2af.jpg"],
	"asfalto": ["res://Overgrown/runtime/material_maps/e4f4b773738c93fb1ee4.jpg",
		"res://Overgrown/runtime/material_maps/a9bcd7d3882d0602fa28.jpg"],
	"asfalto_dopo": ["res://Overgrown/runtime/material_maps/b8a08363bcb687424d08.jpg",
		"res://Overgrown/runtime/material_maps/8f496e290675523a5d58.jpg"],
	"pietra": ["res://Overgrown/runtime/material_maps/1c2f221b7295c6713771.jpg",
		"res://Overgrown/runtime/material_maps/acbf5d0bb14b0ed323dc.jpg"],
	"pietra_dopo": ["res://Overgrown/runtime/material_maps/137b855b47106a1a4c6b.jpg",
		"res://Overgrown/runtime/material_maps/3150abfcb4acc001a14e.jpg"],
	"cotto": ["res://Overgrown/runtime/material_maps/3a2e8297e027b860b7be.jpg",
		"res://Overgrown/runtime/material_maps/6df4f44a5a64e5d2c013.jpg"],
	"cotto_dopo": ["res://Overgrown/runtime/material_maps/46ab2af4213a8bbd7d0e.jpg",
		"res://Overgrown/runtime/material_maps/d7db9f895a3febeda104.jpg"],
	"guaina_dopo": ["res://Overgrown/runtime/material_maps/148ca5df04317b0e9389.jpg",
		"res://Overgrown/runtime/material_maps/5ff4d07443a2010b3234.jpg"],
	"piastrelle_dopo": ["res://Overgrown/runtime/material_maps/fea75aa35c992958b51d.jpg",
		"res://Overgrown/runtime/material_maps/a33292dbb2be22af9513.jpg"],
	"terra_galleria": ["res://Overgrown/runtime/material_maps/99f100eaafe6fd35a7e4.jpg",
		"res://Overgrown/runtime/material_maps/fc66c62afde149187aef.jpg"],
	"legno": ["res://Overgrown/runtime/material_maps/d723f2733815267b4210.jpg",
		"res://Overgrown/runtime/material_maps/557492795b266d575dde.jpg"],
	"ruggine": ["res://Overgrown/runtime/material_maps/0f2f51cc44883a326e22.jpg",
		"res://Overgrown/runtime/material_maps/c131d9fd6bf5444162a5.jpg"],
}

## Case basse esterne: rettangolo, piani, stile e facce viste (N +z, E +x, S -z, O -x).
## `negozi`: indice del modulo al piano terra -> modello (facciata principale verso la strada).
const EDIFICI := [
	{"nome": "Lavatoio", "x": [-62.0, -22.9], "z": [16.0, 26.0], "piani": 3, "stile": "Limestone",
		"facce": ["S"], "tetto": false},
	{"nome": "Ovest 1", "x": [-54.0, -38.0], "z": [-12.0, 0.0], "piani": 3, "stile": "Limestone",
		"facce": ["N", "E", "S"], "tetto": true},
	{"nome": "Ovest 2", "x": [-54.0, -38.0], "z": [-28.0, -16.0], "piani": 3, "stile": "Terracotta",
		"facce": ["N", "E", "S"], "tetto": true},
	{"nome": "Ovest 3", "x": [-54.0, -38.0], "z": [-56.0, -40.0], "piani": 3, "stile": "Limestone",
		"facce": ["N", "E", "S"], "tetto": true},
	{"nome": "Stazione", "x": [22.9, 62.0], "z": [16.0, 26.0], "piani": 3, "stile": "Terracotta",
		"facce": ["S"], "tetto": false},
	{"nome": "Est 1", "x": [38.0, 54.0], "z": [-4.0, 16.0], "piani": 2, "stile": "Terracotta",
		"facce": ["O", "S"], "tetto": false},
	{"nome": "Est 2", "x": [38.0, 54.0], "z": [-24.0, -4.0], "piani": 3, "stile": "Limestone",
		"facce": ["O", "S"], "tetto": false},
	{"nome": "Est 3", "x": [38.0, 54.0], "z": [-56.0, -36.0], "piani": 3, "stile": "Terracotta",
		"facce": ["N", "O", "S"], "tetto": false},
]

## Punti in cui il percorso previsto chiede di cambiare epoca: devono essere liberi in tutte e due.
const CAMBI := [
	{"nome": "Vicolo del Forno, davanti al crollo", "p": Vector3(-11.0, 0, 1.6)},
	{"nome": "Via dei Tintori, davanti agli autobus", "p": Vector3(-30.0, 0, -16.5)},
	{"nome": "Vicolo delle Felci, dietro il varco", "p": Vector3(-13.0, 0, -29.3)},
	{"nome": "Cortile del Tentativo", "p": Vector3(-46.0, 0, -34.0)},
	{"nome": "Tetto Ovest 1, prima della passerella", "p": Vector3(-48.0, 10.5, -9.5)},
	{"nome": "Tetto Ovest 2, prima del ponte di corda", "p": Vector3(-48.0, 10.5, -25.0)},
	{"nome": "Tetto Ovest 3, osservatorio", "p": Vector3(-44.0, 10.5, -50.0)},
	{"nome": "Sottopasso, davanti al cancello (ovest)", "p": Vector3(-16.5, -3.35, -47.5)},
	{"nome": "Sottopasso, oltre il cancello (est)", "p": Vector3(-11.5, -3.35, -47.5)},
	{"nome": "Sottopasso, piede della scala ovest", "p": Vector3(-21.0, -3.35, -47.5)},
	{"nome": "Passaggio della Farmacia", "p": Vector3(12.0, 0, -14.05)},
	{"nome": "Cordone est, striscia tra recinto e fosso", "p": Vector3(31.0, 0, -37.1)},
]

## Percorsi del giro di prova: punti [x, y, z] da raggiungere camminando, oppure
## ["epoca", 0|1] per cambiare epoca sul posto. Il primo punto è la partenza.
const PERCORSI := {
	"anello_ovest": {"epoca": 0, "punti": [
		[0.0, 0.1, 2.0], [-4.0, 0.1, 1.6], [-11.0, 0.1, 1.6], [-20.0, 0.1, 1.6], [-29.0, 0.1, 1.0],
		[-30.0, 0.1, -12.0], [-30.0, 0.1, -16.5], ["epoca", 1], [-30.0, 0.1, -26.0],
		[-36.0, 0.1, -32.0], [-44.0, 0.1, -33.0], [-36.0, 0.1, -32.0], [-27.0, 0.1, -29.3],
		[-13.0, 0.1, -29.3], [-7.0, 0.1, -29.6], [-4.9, 0.1, -28.35], [-3.2, 0.1, -28.1], [-5.6, 0.1, -28.35], [-13.0, 0.1, -29.3]]},
	"tetti": {"epoca": 1, "punti": [
		[-32.0, 0.1, 6.0], [-39.5, 0.1, 1.16], [-41.2, 0.1, 1.16], [-46.4, 3.6, 1.16], [-47.0, 3.6, 2.1],
		[-46.4, 3.6, 3.08], [-41.1, 7.1, 3.08], [-40.5, 7.1, 2.1], [-41.1, 7.1, 1.16], [-46.4, 10.6, 1.16],
		[-47.0, 10.6, .6], [-48.0, 10.6, -1.5], [-48.0, 10.6, -9.5], ["epoca", 0], [-48.0, 10.6, -17.5],
		[-48.0, 10.6, -25.0], ["epoca", 1], [-48.0, 10.6, -30.0], [-48.0, 10.6, -38.0],
		[-48.0, 10.6, -42.0], [-44.0, 10.6, -50.0], [-40.0, 10.6, -55.0], [-40.0, 10.6, -57.5],
		[-37.0, 10.4, -57.5], [-25.5, 0.1, -57.5], [-24.0, 0.1, -57.0], [-30.0, 0.1, -52.0]]},
	"sottopasso": {"epoca": 0, "punti": [
		[-31.0, 0.1, -36.0], [-24.6, 0.1, -37.4], [-24.6, -3.25, -46.6], [-23.0, -3.25, -47.5],
		[-16.5, -3.25, -47.5], ["epoca", 1], [-11.5, -3.25, -47.5], [-7.22, -3.25, -47.2],
		[-7.22, -3.25, -44.2], [0.0, -3.25, -44.2], [7.22, -3.25, -44.2], [7.22, -3.25, -47.0],
		[9.0, -3.25, -46.8], [13.0, -3.25, -46.8], [23.0, -3.25, -47.5], [24.6, -3.25, -49.4],
		[24.6, 0.1, -56.4], [24.6, 0.1, -58.0], [34.0, 0.1, -58.2], [44.0, 0.1, -57.8]]},
	"cordone_est": {"epoca": 0, "punti": [
		[0.0, 0.1, -9.0], [5.2, 0.1, -11.2], [5.3, 0.1, -13.9], [12.0, 0.1, -14.05], ["epoca", 1], [20.0, 0.1, -14.05],
		[30.0, 0.1, -14.0], [31.0, 0.1, -30.0], [31.0, 0.1, -37.1], ["epoca", 0], [31.0, 0.1, -46.0],
		[31.0, 0.1, -54.0], [30.0, 0.1, -57.6], [24.6, 0.1, -58.2], [24.6, 0.1, -56.6], [24.6, -3.25, -49.6]]},
}

## Passaggi che devono restare chiusi in un'epoca: [nome, da, verso, chiuso PRIMA, chiuso DOPO].
const BLOCCHI := [
	["Vicolo del Forno: crollo solo DOPO", Vector3(-11, 1, 1.6), Vector3(-7, 0, 0), false, true],
	["Vicolo delle Felci: varco solo PRIMA", Vector3(-13, 1, -29.3), Vector3(6, 0, 0), true, false],
	["Passaggio della Farmacia: macerie solo DOPO", Vector3(12, 1, -14.05), Vector3(-6.5, 0, 0), false, true],
	["Via dei Tintori: autobus di traverso solo PRIMA", Vector3(-30, 1, -16.5), Vector3(0, 0, -8), true, false],
	["Cortile del Tentativo: cancello PRIMA, muro crollato DOPO", Vector3(-34, 1, -32.5), Vector3(-6, 0, 0), true, false],
	["Recinto est: solo PRIMA", Vector3(31, 1, -33), Vector3(0, 0, -4), true, false],
	["Fosso est: pavimento solo PRIMA", Vector3(31, 2, -41), Vector3(0, -3, 0), true, false],
	["Sottopasso: cancello chiuso PRIMA", Vector3(-17, -2.3, -47.5), Vector3(6, 0, 0), true, false],
	["Sottopasso: crollo sotto la strada solo DOPO", Vector3(-6, -2.3, -47.5), Vector3(12, 0, 0), false, true],
	["Sottopasso: breccia solo DOPO", Vector3(-8, -2.3, -47.5), Vector3(0, 0, 4), true, false],
	["Scala ovest del sottopasso: crollata DOPO", Vector3(-24.6, .3, -38.0), Vector3(0, 0, -5), false, true],
	["Passerella sul vicolo: solo PRIMA", Vector3(-48, 13, -14), Vector3(0, -3, 0), true, false],
	["Ponte di corda: solo DOPO", Vector3(-48, 13, -34), Vector3(0, -3, 0), false, true],
]

## Luoghi da visitare (pianta e PIANTA.md).
const LUOGHI := [
	{"nome": "Corte del Lavatoio", "p": Vector3(-46, 0, 8), "perche": "scala ai tetti, avviso del Comune"},
	{"nome": "Cortile del Tentativo", "p": Vector3(-46, 0, -34), "perche": "accampamento, mappa annotata"},
	{"nome": "Osservatorio sui tetti", "p": Vector3(-46, 10.5, -52), "perche": "vista sul canale e sulla torre"},
	{"nome": "Banchina ovest", "p": Vector3(-34, 0, -58), "perche": "gradini sull'acqua, barca"},
	{"nome": "Sottopasso pedonale", "p": Vector3(0, -3.35, -47.5), "perche": "scorciatoia oltre il posto di blocco"},
	{"nome": "Farmacia Nord", "p": Vector3(38, 0, -14), "perche": "insegna verde, passaggio dalla strada"},
	{"nome": "Cortile della Caserma", "p": Vector3(46, 0, -30), "perche": "mezzi militari, radio"},
	{"nome": "Cordone est", "p": Vector3(31, 0, -40), "perche": "recinto PRIMA, fosso DOPO"},
	{"nome": "Banchina est", "p": Vector3(40, 0, -58), "perche": "uscita del sottopasso, gradini sull'acqua"},
]
