extends RefCounted
## Le prove descrivono eventi indipendenti e si possono trovare in qualsiasi ordine.

const REGISTRO := """TRANSFER MANIFEST / NT-065

05:41. Three workers scheduled for evacuation through Bay D.
05:46. Dispatch order amended by Temporal Operations.
Original destination: Service Annex.
Amended destination: Hold at North Transfer.

The override uses dispatch seal NT-065. A carbon copy remains at Receiving R."""
const ORDINE_RISERVA := """ATTEMPT 05 / NOTE TAPED TO A FIELD CASE

They moved the reserve lockbox out of here, into the guard's vault in Bonded Store C.
It still takes the old service order:
2 / 1 / 3

Enter it in sequence and wait for the motor. Attempt 04 locked a shotgun in it.
At 05:58 it stands open and empty. Everything in there was put there by one of us.
I left what I could spare around this room."""
const NOTA_CASSETTO := """ATTEMPT 04 / NOTE IN THE DRAWER

If you are reading this, the wrist unit is dead again.
The magazine is all I could fit in here.

I left something better in Bonded Store C: the guard's reserve, beside the store keeper's desk.
I locked it with the old service order. The store only opens at 06:00. Find another way in."""
const NASTRO := """ATTEMPT 04 / RECORDER

I woke up in that room in the tower again. The wrist unit was dead, just like before. I left a spare magazine in the desk drawer. If I make it back, I want to know who keeps putting me in that room."""
const LETTERA_VETTURA := """BONDED STORE C / CONVOY WAYBILL NT-065

05:44. Convoy NT-065 loaded at Bay D. Three evacuees, one sealed records crate.
05:46. Destination amended by Temporal Operations.
    Struck out: Service Annex, public reception.
    Entered: Lab A-07 (S-Corp), residential tower, level 22. Service lift.
05:50. Driver to return empty. Passenger names to be removed from all copies.

Filed copy. Do not release before 06:00."""
const NOTA_03 := """ATTEMPT 03 / NOTE LEFT ON THE COT

If you are reading this, it happened again.
In here the floor only holds in BEFORE, and the fire curtain only lifts in AFTER.
Cross in BEFORE. Change back once you are past the hole, never on top of it.
The supervisor key works the cabin panel. The panel wants a fuse too: the last one went to Bay 04.
I am not going back to that room. I am going after the convoy."""
const REGISTRO_FUSIBILI := """MAINTENANCE M4 / SPARE FUSE LOG

24 V control fuses, opening stock: 6.
05:12   2 out   Receiving R lighting
05:31   3 out   Sorting conveyor
05:40   1 out   Bay 04 dock leveller  (last one)
Stock now 0. Reorder after the transfer."""
const BACHECA_CONVOGLI := """DISPATCH D / CONVOY BOARD

NT-063   05:20   Bay 02   Service Annex   DEPARTED
NT-064   05:35   Bay 03   Service Annex   DEPARTED
NT-065   06:00   Bay D    Service Annex   HOLD / TEMPORAL OPS

Records crate for NT-065 sealed in Bonded Store C until 06:00."""
const TURNI_BAIA := """BAY 04 / SHIFT ROSTER

Loaders on shift: Varga, Okafor, Lindqvist.
Leveller 04: fuse replaced 05:40, last spare (see M4 log).
Bay D is held for the Temporal Ops convoy. Nobody loads D without the supervisor."""
const TURNO_NOTTE := """STAFF ROOM / NIGHT SHIFT LOG

04:50   Temporal Ops on site. Three passengers brought in through Bay D, no names given.
05:30   Transfer lockdown. Staff passage and catwalk gates locked, fire curtains down.
05:44   NT-065 loaded. Records crate sealed in Bonded Store C.
05:52   Told to keep the staff entrance shut until six. Nobody in, nobody out.

Whoever reads this on the day shift: the coffee is finished and so am I."""
var manifesto := false
var ordine_riserva := false
var nastro := false
var chiave := false
var nota_cassetto := false
var nota_03 := false
var scorciatoia := false
var registro_cella := false
var cella_vista := false
## Il fucile a pompa preso dalla riserva del caveau.
var fucile := false
## La chiave dell'interblocco dell'uscita antincendio (armadietto del guardiano).
var chiave_uscita := false
## L'interblocco armato è già stato provato.
var uscita_vista := false


func taccuino() -> String:
	if not manifesto and not nastro and not ordine_riserva:
		return ("North Transfer — the depot where the evacuation of the test morning was supposed to start. "
				+ "Whoever put me in that room in the tower, the paperwork went through here. "
				+ "Hold Q to look through the lens into BEFORE, the morning of the test at 05:58. "
				+ "Tab shifts between the two. "
				+ "The creatures only exist AFTER.\n\nThe original transfer manifest should still be at the Receiving R desk, in BEFORE.")
	var contenuto := PackedStringArray([
		"Receiving R / BEFORE — " + ("manifest NT-065 copied." if manifesto else "find the carbon copy at the receiving desk."),
		"Pallet Storage E / AFTER — " + ("attempt 05's note: the reserve code is 2 / 1 / 3." if ordine_riserva else "attempt 05 camped where the old reserve stood."),
		"Bonded Store C — " + ("override key taken from the guard's issue locker." if chiave_uscita else ("the store opens at 06:00. BEFORE never gets there." if cella_vista else "not reached yet.")),
	])
	if manifesto and not ordine_riserva:
		contenuto.append("The staff passage is sealed in BEFORE during the transfer. In AFTER the gate is gone.")
	if ordine_riserva and not chiave_uscita:
		contenuto.append("Main shutter: the control cabin panel (BEFORE) takes the supervisor key and a 24 V fuse. "
				+ ("Key recovered. " if chiave else "The keys hang in Records Store D2, behind Maintenance, and only BEFORE still has them. ")
				+ "The last fuse went to the Bay 04 leveller.")
	if cella_vista and not chiave_uscita:
		contenuto.append("Pallet C-17 is tagged for C-DOCK, under the conveyor hatch. In AFTER the hatch has lost its shutter. Things moved in BEFORE stay where they are left.")
	if ordine_riserva and not fucile:
		contenuto.append("The guard's reserve in Bonded Store C opens with 2 / 1 / 3 in AFTER. Attempt 04 locked a shotgun in it. In BEFORE it stands open and empty.")
	if nota_03:
		contenuto.append("Attempt 03 camped in Records Store D2. Five marks on the wall. They went after the convoy.")
	if nastro:
		contenuto.append("Attempt 04 — a prior recording describes waking up with a dead wrist unit. The spare magazine is in the drawer.")
	if registro_cella:
		contenuto.append("The waybill shows where convoy NT-065 really went: Lab A-07, in the tower — to the Pendulum. I was one of its three passengers. The returns were ordered by Temporal Operations, at the Sector 7 Service Annex.")
	if uscita_vista and not chiave_uscita:
		contenuto.append("The fire exit at the south end of Dispatch is interlocked. The guard's override key is in the Bonded Store C issue locker.")
	if chiave_uscita:
		contenuto.append("Fire exit — unlock it with the override key, in AFTER. Next: the Service Annex.")
	return "\n\n".join(contenuto)
