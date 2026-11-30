extends RefCounted
## Testi in inglese della Fase 3 (Calder Square): battute del protagonista, documenti e taccuino (J).

const ARRIVO := [
	["Outside. After that warehouse, even the rain feels like air.", 4.0],
	["The Annex is past Calder Square. Line 2 runs right under it.", 4.2],
]
const ATRIO := [
	["Transit Police. They ran the Line 2 stations from here.", 3.8],
]
const VORAGINE := [
	["The avenue's gone. The subway took it — all the way across.", 4.0],
]
const PIAZZA_ALLAGATA := [
	["The stairs to Line 2 are under black water. Right to the top step.", 4.2],
	["If the flood barrier had gone down that morning, they'd still be dry.", 4.4],
]
const CHIAVI := [
	["Line 2, Calder Square. Panel keys, gate keys, all on one ring.", 4.0],
]
const BARRIERA := [
	["It's down. Nobody comes back to lift a barrier in an evacuation.", 4.2],
	["Years from now those stairs should still be dry.", 3.6],
]
const INSEGUIMENTO := [
	["No — not now. The E-07 is dead.", 2.6],
	["They heard it.", 1.8],
]
const FINE := [
	["Halden Cross. Line S runs from these platforms to the Annex.", 4.2],
]

const REGISTRO_SERVIZIO := """LINE 2 TRANSIT POLICE — CALDER SQUARE POST
DUTY LOG, TRANSFER DAY

04:40  Temporal Operations order received by teleprinter. Line 2 closed to the public
       from 05:30. Service tunnel to the Annex reserved for TO convoys.
05:10  Evacuation pens set up on Calder Road. North Transfer buses arriving.
05:30  Halden Cross station shutter down. Station staff withdrawn.
05:41  Forecast: storm surge, heavy rain. Flood barrier on standby.
       Barrier keys on the board in the sergeant's office (ring L2-CS).
05:52  Sgt. Okafor and two officers to the avenue checkpoint.
       Post locked. Staff door on code.

[the rest of the page is blank]"""

const ORDINE_BARRIERA := """CALDER SQ. STATION — FLOOD BARRIER
OPERATING INSTRUCTIONS

1. Insert panel key (ring L2-CS) and turn to ARMED.
2. Pull the release lever. Stop-logs drop in 40 seconds.
3. The barrier seals the stair head to street level +0.9 m.
   It stays down until a maintenance crew lifts it.

DO NOT DROP WHILE THE STATION IS OCCUPIED."""

const NOTA_TENTATIVO := """[a page torn from a notebook, wrapped in plastic]

Attempt 05.

The square is theirs. They sleep in the helicopter.
Line 2 is flooded to the street. Nobody dropped the barrier that morning.
The control is in the Transit Police post, back room.

When I shifted out by the square the E-07 just died. Something under
the station pulls the charge out of it. No BEFORE to hide in.
They come the moment it starts whining.

Whoever reads this: drop the barrier first. Then run. Don't stop at the fountain."""

const CARTELLO_EVACUAZIONE := """CITY OF CALDER — EMERGENCY NOTICE

ALL RESIDENTS OF CALDER SQUARE, CALDER ROAD AND STATION AVENUE
REPORT TO THE NORTH TRANSFER PENS WITH ONE BAG PER PERSON.

LINE 2 IS CLOSED. DO NOT ENTER THE STATION.
FOLLOW THE INSTRUCTIONS OF POLICE AND MILITARY PERSONNEL.

Buses depart from 06:00."""

const BIGLIETTO_FARMACIA := """[handwritten, taped to the till]

Took the insulin and the antibiotics.
Left the dressings — couldn't carry them.
Two of those things came in through the window at night.
They don't leave. They EAT.

— M."""

var letto := {}


func taccuino(liv: Node) -> String:
	var righe := PackedStringArray()
	righe.append("CALDER SQUARE")
	righe.append("")
	righe.append("Goal: %s" % liv.PROSSIMO_OBIETTIVO)
	righe.append("")
	righe.append("[x] Out of North Transfer" if liv.tutorial >= 3 or liv.ripresa != &"cortile" else "[ ] Out of North Transfer")
	righe.append("[x] Line 2 key ring" if liv.chiavi else "[ ] Line 2 key ring (Transit Police post)")
	righe.append("[x] Flood barrier dropped in BEFORE" if liv.barriera else "[ ] Flood barrier for Halden Cross station")
	righe.append("")
	if letto.has("nota_05"):
		righe.append("Attempt 05: the E-07 dies by the square. Drop the barrier first, then run.")
	if letto.has("registro"):
		righe.append("Duty log: barrier keys on ring L2-CS, sergeant's office.")
	if letto.has("istruzioni"):
		righe.append("Barrier: key to ARMED, then pull the release lever.")
	if letto.has("farmacia"):
		righe.append("Pharmacy note: two of them came in at night. They don't leave.")
	return "\n".join(righe)
