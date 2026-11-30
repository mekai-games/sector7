extends RefCounted
## Testi della metro (Halden Cross, Linea S) e taccuino del capitolo.

const TURNI := """HALDEN CROSS / STAFF ROSTER

Night shift: station closed to the public from 05:30 by order of Temporal Operations.
Escalators locked at the top landing. Platform 2 handed over to T.O. at 05:15.
Pumps on automatic. Sluice 3 to stay CLOSED during the transfer (T.O. request:
"no noise from the deep collector").

Day shift starts 06:00. If anyone asks, the station had a power fault."""
const ORDINE := """TEMPORAL OPERATIONS / CORDON ORDER 7-S

Platform 2 reserved for the Line S special from 05:15 to 06:15.
One train, three cars. Departs 06:00 for the Service Annex, Temporal Operations dock.
Personnel only. The platform 2 gate is interlocked: Signal Cabin 4 releases it
once the special's route is set.
Civilians found below the ticket hall are to be escorted out without questions."""
const NOTA_02 := """ATTEMPT 02 / NOTE PINNED BY THE LINE MAP

The gate on platform 2 is not locked with a key. The cabin holds it.
The console is dead here. Shift, and the cabin is lit — but the relays
were dead there too: T.O. pulled the main fuses that morning and locked
them in the gallery store. The store's been gutted since. Look on the bench.

Then the board: platform 2 to Line S, every point you cross, in order,
then RELEASE. One of the points is tagged. Don't argue with it, go round.

I set it once. I heard the gate roll open down the gallery. I didn't go."""
const BACHECA := """SIGNAL CABIN 4 / TRAIN REGISTER

05:15  Platform 2 isolated. Special formed: three cars, T.O. crew.
05:20  T.O. order 7-S: relay main fuses withdrawn, sealed in gallery store.
       Cabin to stay dead until the special is due. (Signed: illegible.)
05:30  Point 8 failed in reverse. Clamped and padlocked. Fitter called.
05:35  Point 4 out of correspondence. Crank by hand at its location
       cabinet, corridor outside the cabin.
05:41  Annex confirms: T.O. dock ready to receive.
05:52  Special for 06:00 — route P2 to LINE S, via the DOWN LOOP.
       Points along the route, in order, then RELEASE: frees the P2 gate.
05:58  —"""
const AVVISO := """HALDEN CROSS / NOTICE TO PASSENGERS

This station is closed from 05:30 until further notice.
Line S and all city services are suspended.

By order of Temporal Operations. Do not approach the cordon.
Staff on duty: keep the escalators locked at the top landing."""
const POMPE := """PUMP ROOM / LOG

05:10  Pumps 1–3 on automatic. Sump level normal.
05:20  T.O. request: sluice 3 to the deep collector stays CLOSED during the transfer.
       Reason given: noise. Reason not given: anything else.
05:44  Sump rising. Pump 2 running hot.
05:58  If the sump tops the rim, the lower corridor floods first.
       Sluice 3 opens with the handwheel. Three turns. Nobody signed for it."""
const NOTA_02A := """ATTEMPT 02 / PAGE TORN FROM A NOTEBOOK

Platform 1 is a nest now. They sleep in the old car.
Don't run. The thin ones hear you running from the far end of a tunnel.

The good platform is the other one, behind the gate. I've seen it in BEFORE
through the bars: lights on, a train with its doors open. Nobody on it."""
const NOTA_02B := """ATTEMPT 02 / NOTE ON THE SHELF

Store room, service gallery. Shells in the second box.
The big one stands outside the signal cabin and doesn't move.
Aim for the neck, where the plates part. Twice, close.

Somebody cut the T.O. seal on this door long before me and took the
fuse case. One carrier rolled under the bench — I put it on top.
I'm keeping my camp in the cabin. Only door frame down here I can watch.

The phones in the niches still ring if you crank them. The thin ones
go to the bell. Ring the far one before you walk."""
const TELEFONO := """FIELD TELEPHONE / NICHE TO CABIN 4

A click, a hiss, then a recorded loop — the duty message for the shift:

«Cabin four. Point eight failed in reverse at oh-five-thirty, clamped.
 Specials for Line S run by the down loop. Point four won't prove:
 crank it by hand at its cabinet, in the corridor outside the cabin. Relay fuses withdrawn by
 T.O. order, held in the gallery store. Cabin four, out.»

The loop starts again. Nobody is listening at the other end."""
const PARTENZE := """HALDEN CROSS / DEPARTURES

LINE S   SERVICE ANNEX   06:00   PLATFORM 2   T.O. SPECIAL
LINE S   ALL OTHER SERVICES SUSPENDED FROM 05:30"""

var turni := false
var ordine := false
var nota_02 := false
var bacheca := false
var avviso := false
var pompe := false
var nota_02a := false
var nota_02b := false
## La saracinesca di scarico è stata aperta nel Prima.
var scarico := false
## Non più usata: il cancello del binario 2 si sblocca dalla console della cabina segnali.
var chiave := false
var cancello := false
var buca_vista := false
var vuoto_visto := false
var acqua_vista := false
## La corrente dei relè della cabina 4: il portafusibili preso nel Dopo, montato nel Prima.
var fusibile := false
var corrente := false
var senza_corrente := false
var magazzino_visto := false
var telefono := false
var botola := false
var scambio4 := false
var scambio4_visto := false
var squillo := false


func taccuino() -> String:
	var righe := PackedStringArray([
		"Halden Cross, Line S — the service line down to the Annex, where convoy NT-065 was taken.",
		"Ticket hall — " + ("the paid corridor has caved in AFTER: cross it in BEFORE." if buca_vista else "below the street stairs."),
		"Escalators — " + ("the left run has a gap in AFTER; in BEFORE the run is whole but the top is grilled and the foot is cordoned." if vuoto_visto else "locked at the top in BEFORE."),
	])
	if acqua_vista and not scarico:
		righe.append("Lower corridor — the east half is flooded in AFTER. Sluice 3 in the pump room was kept shut in BEFORE.")
	if scarico:
		righe.append("Sluice 3 opened in BEFORE. Years later the east corridor and the service tunnel are drained.")
	if not cancello:
		righe.append("Platform 2 gate — interlocked from Signal Cabin 4, through the service gallery. The console only has power in BEFORE: set the route from platform 2 to Line S, every point in order, then RELEASE.")
	if senza_corrente and not corrente:
		righe.append("Cabin 4 relays — no supply. The main fuses were withdrawn by T.O. and sealed in the gallery store (BEFORE)." + (" One carrier taken from the looted store in AFTER." if fusibile else " In AFTER the store has been broken into."))
	if corrente:
		righe.append("Cabin 4 relays powered: the fuse carrier from AFTER is in the board in BEFORE.")
	if telefono:
		righe.append("Point 8 failed and was clamped at 05:30: the special runs by the DOWN LOOP.")
	if scambio4_visto and not scambio4:
		righe.append("Point 4 won't prove from the console: crank it by hand at its location cabinet, in the corridor outside the cabin (BEFORE).")
	if scambio4:
		righe.append("Point 4 cranked over by hand in BEFORE.")
	if squillo:
		righe.append("The niche telephones still ring in AFTER. The thin ones go to the bell.")
	if nota_02:
		righe.append("Attempt 02 set the route once, heard the gate open, and never boarded the train.")
	if cancello:
		righe.append("Platform 2 is open. The special to the Service Annex waits with its doors open.")
	return "\n\n".join(righe)
