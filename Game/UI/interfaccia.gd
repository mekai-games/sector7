extends RefCounted
## Costanti condivise dall'interfaccia: titolo, scene, colori ed epoche.
## Uso: `const UI := preload("res://Game/UI/interfaccia.gd")`, poi `UI.TITOLO`, `UI.AMBRA`...

## Titolo provvisorio: cambiarlo qui aggiorna schermata del titolo, pausa e finali.
## Il logo disegnato (Game/UI/logo/logo.svg) va rigenerato a parte con strumenti/genera_logo.py.
const TITOLO := "Sector 7"
const STUDIO := "MEKAI GAMES"

## "New game" parte dalla Fase 1 (il grattacielo); a fine fase si prosegue nella Fase 2 (il deposito
## North Transfer) e da lì nella Fase 3 (Calder Square, la città).
const SCENA_GIOCO := "res://Game/Fase1/Fase1.tscn"
## La clip d'apertura «05:31» (Game/Intro/COPIONE.md): una partita nuova parte da qui, poi la Fase 1.
const SCENA_APERTURA := "res://Game/Intro/Clip_Apertura.tscn"
const SCENA_FASE2 := "res://Game/Deposito/Deposito.tscn"
const SCENA_FASE3 := "res://Game/Citta/Citta.tscn"
const SCENA_FASE4 := "res://Game/Metro/Metro.tscn"
## La Fase 5, l'ultima: il bunker del Lab A-07 col Pendolo (di Pietro: Game/Laboratorio), dopo il Service Annex.
const SCENA_FASE5 := "res://Game/Laboratorio/Laboratorio.tscn"
const SCENA_SETTORE7 := "res://Game/UI/PrototipoUI.tscn"
const SCENA_TITOLO := "res://Game/UI/Titolo.tscn"

const PRIMA := 0
const DOPO := 1
const NOMI_EPOCA := ["BEFORE", "AFTER"]
const ORE_EPOCA := ["05:58, the day of the test", "years later"]

const AVORIO := Color("#ece5d6")
const AVORIO_TENUE := Color(0.925, 0.898, 0.839, 0.62)
const AMBRA := Color("#e8b47c")
const AMBRA_CHIARA := Color("#f3d2a2")
const SALVIA := Color("#93c4a1")
const SALVIA_CHIARA := Color("#bfe3c9")
const INCHIOSTRO := Color("#0e1413")
const COLORI_EPOCA := [AMBRA, SALVIA]
const COLORI_EPOCA_CHIARI := [AMBRA_CHIARA, SALVIA_CHIARA]

## Gruppo dei pannelli che, aperti, tengono il giocatore fermo e bloccano la pausa.
const GRUPPO_MODALE := "ui_modale"


static func colore_epoca(e: int, chiaro := false) -> Color:
	return (COLORI_EPOCA_CHIARI if chiaro else COLORI_EPOCA)[clampi(e, 0, 1)]


## Vero se un pannello modale (documento, scelta, finale) è aperto.
static func modale_aperto(albero: SceneTree) -> bool:
	return not albero.get_nodes_in_group(GRUPPO_MODALE).is_empty()
