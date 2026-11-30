extends RefCounted
## Misure della torre della Fase 1, condivise da piani, sequenze, mostri e prove.
##
## Pianta di ogni piano (vista dall'alto, -Z in alto):
##
##   z -10 ┌────────┬────────┬────────┬────────┬───────────┐  facciata sud
##         │  A     │  B     │  C     │  D     │  servizi  │
##   z-1,2 ├──┬─────┴──┬─────┴──┬─────┴──┬─────┼──┬ scala ─┤
##         │  └ corridoio  (z -1,2 .. 1,2)    vestibolo   │
##   z 1,2 ├────────┬────────┬──┬──┬──┬────────┼─ ascensori┤
##         │  E     │  F     │ G / servizio │  H  │         │
##   z 10  └────────┴────────┴──────────────┴─────┴─────────┘  facciata nord
##        x -20    -12      -4       4       12   13,5      20
##
## Piano 31 a quota 0; ogni piano sotto scende di H.

const H := 3.5
const PIANO_ALTO := 31
const SOLAIO := .25
## Altezza libera delle stanze (dal pavimento al soffitto).
const LIBERA := H - SOLAIO
const X0 := -20.0
const X1 := 20.0
const Z0 := -10.0
const Z1 := 10.0
const CORRIDOIO := 1.2
const FINE_CORRIDOIO := 13.5
const LARGO_APPARTAMENTO := 8.0
## Lato del corridoio: SUD = verso -Z, NORD = verso +Z.
const SUD := -1
const NORD := 1
## Spigoli X degli appartamenti A..D (sud) ed E..H (nord).
const APPARTAMENTI := {
	"A": [-20.0, SUD], "B": [-12.0, SUD], "C": [-4.0, SUD], "D": [4.0, SUD],
	"E": [-20.0, NORD], "F": [-12.0, NORD], "G": [-4.0, NORD], "H": [4.0, NORD],
}
## Vano scala principale (collega solo 30 e 31: sotto è crollato).
const SCALA_X0 := 13.5
const SCALA_Z0 := -6.5
const SCALA_Z1 := 1.2
## Vano della scala di servizio (collega solo 29 e 30), dietro la porta tagliafuoco del 30.
const SERVIZIO_Z := 4.0
## Quota del suolo della città: la torre è alta 32 piani.
const SUOLO := -31.0 * H - 1.0


static func y(piano: int) -> float:
	return (piano - PIANO_ALTO) * H


static func piano_di(quota: float) -> int:
	return PIANO_ALTO + floori((quota + .4) / H)
