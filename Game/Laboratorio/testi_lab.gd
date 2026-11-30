extends RefCounted
## Testi del Lab A-07 (Fase 5): battute di Lucius, documenti, obiettivi e la scelta finale.
## In inglese come il resto del gioco.

const ARRIVO := [
	["Lab A-07. Where the test began.", 3.2],
	["If the Pendulum still answers, it answers down there.", 3.6],
]
const PORTA_FORZATA := [["The bulkhead's buckled. They never fixed it. Nobody was left to.", 3.6]]
const PORTA_A07 := [["A-07 is dead in AFTER. In BEFORE it still has power to cut.", 3.6]]
const LABORATORIO := [["The decon corridor. I walked it at 05:55, with the run sheet in my hand.", 3.8]]
const CAMERA_SIGILLATA := [["Sealed for the run. In AFTER the roots tore the door out of the wall.", 3.6]]
const CAMERA := [
	["...", 1.2],
	["The device. Dead.", 2.2],
	["The Pendulum's drowning it. No more BEFORE in here.", 3.4],
	["Something's moving in the cell.", 2.8],
]
## Si entra nella camera dal Prima: il campo del Pendolo riporta al Dopo.
const RIPORTATO := [["It pulled me back. In here there's only AFTER.", 3.2]]
const DISPOSITIVO_MORTO := ["No signal. The Pendulum's field swallows it.", "Dead. Not in this room.", "Nothing. The field's too strong in here."]
const CELLA := [
	["No.", 1.6],
	["Marta.", 2.0],
	["Isabelle...", 2.6],
]
const PRIMA_FOTO := [["The photo. I left it here. Last time.", 3.2]]

## La scena della foto. [testo, durata]; le battute di Lucius non hanno nome.
const FOTO_FRONTE := ["Marta. Isabelle.", 3.0]
const FOTO_RETRO := ["I never stopped loving you.", 4.2]
const FOTO_DOPO := ["Not for a second.", 2.6]
const DOPO_FOTO := [["No more guns. Not in here.", 3.0], ["Wake the Pendulum. Then it ends.", 3.2]]

const PENDOLO_PRIMA := [["The rings... BEFORE, bleeding through. The 03/17 run, still turning inside it.", 4.2]]
const SPINA_RUGGINE := "Rusted into the trunnion. Someone left the maintenance pin in, decades ago."
const RADICI_FATTE := [["The rings are free.", 2.4]]
const SINCRONIA := [
	["It needs a reference. The run from that morning...", 3.4],
	["There. The ghost ring. Catch it on the mark.", 3.2],
]
const SINCRONIA_FALLITA := ["Out of phase.", "Missed the beat.", "Too late. Again."]

const RISVEGLIO := [["It's turning.", 1.8]]
const A_TERRA := [["Marta! Isabelle, it's me—", 2.2]]

# --- Documenti --------------------------------------------------------------------------------

const RUN_SHEET := """LAB A-07 · RUN SHEET · FULL TEST 03/17

06:00   Full test, Pendulum assembly A-07.
Operator   Lucius, A-07 lead (on site 05:40).

[x] Cooling stable.
[x] Photocells in service, chamber sealed from 05:55.
[ ] Maintenance brake pin (red tag) to be removed before the run.
[ ] Harmonic lock: released by the operator at the chamber console only.

06:00   NT-065 passengers 2 and 3 brought down to C-1, for the duration of the run.
Precaution only. Operator NOT to be informed before the run."""

const NOTA_TENTATIVO := """ATTEMPT 05

They're in C-1. Both of them.

I left the photo on the cabinet where they can see it. I don't think they see anything any more.
Isabelle still holds her head the way she did when she was listening.

The Pendulum is seized, not dead. It turns if you give it back the morning.
BEFORE is still at 05:58. The run is still spinning in there, waiting for 06:00.

1. Pull the red pin in BEFORE.
2. Tear the roots off the inner ring.
3. Hold the lens up at the console and match the BEFORE run. Three beats.

I couldn't do the last part. I kept looking at the cell."""

const REGISTRO_TECNICO := """03/17 · 06:00:04 · A-07 chamber log (handwritten)

Resonance runaway at release.
Field collapse INTO C-1. The anchors took the whole wave.

Subjects 2 and 3

God.

Operator is gone. Not dead. Gone. The Pendulum took him somewhere.
Sealing the chamber. Whoever reads this: do not wake it for us."""

const CARTELLA_C1 := """C-1 · HOLDING · PREPARED 05:45

06:00   NT-065 / passengers 2, 3, from receiving.
         Marta  ·  Isabelle (child)

Hold for the duration of the run. Lights on. Blankets.
Crayons for the child. She will ask for her father. Tell her he is busy."""

const CARTELLO_CELLA := "C-1  ·  CONTAINMENT"

# --- Scelta finale ------------------------------------------------------------------------------

const SCELTA_TITOLO := "THE PENDULUM IS AWAKE"
const SCELTA_SOTTO := "Time is holding its breath. Choose."
const SCELTE := [
	{"tasto": "1", "nome": "THROW THE SHARD",
		"righe": ["The world goes back to the morning before the test.",
			"The city wakes. Marta and Isabelle live, and never know.",
			"You stay here, in the After, among the monsters. Forever."]},
	{"tasto": "2", "nome": "TOUCH THE PENDULUM",
		"righe": ["You cross into a new world, and you live.",
			"No one you love exists there.",
			"Marta and Isabelle stay here, as they are, in the ruins."]},
]

# --- Obiettivi --------------------------------------------------------------------------------

const OB_INGRESSO := "Get inside Lab A-07."
const OB_FORZA := "Force the buckled bulkhead [E]."
const OB_A07_DOPO := "The A-07 door is dead in AFTER. Shift to BEFORE [Tab] and restore its power."
const OB_CORRENTE := "Restore A-07 power at the breaker, in the plant room (BEFORE)."
const OB_PASS := "Show the A-07 pass at the reader (BEFORE)."
const OB_SENZA_PASS := "The reader wants an A-07 pass. The control room keeps a spare (BEFORE)."
const OB_CAMERA := "Reach the Pendulum chamber, south of the prep lab."
const OB_CAMERA_PRIMA := "The chamber is sealed in BEFORE. Shift to AFTER: the roots broke the door."
const OB_FOTO := "The cabinet by the cell."
const OB_SVEGLIA := "Wake the Pendulum."
const OB_GASOLIO := "The Pendulum has no power and attempt 05's generator (west bay) is dry. Diesel: the plant room by the bunker entrance, under the emergency lamp."
const OB_VERSA := "Pour the diesel into the generator, west bay."
const OB_ARIA := "Generator · 1/3: close the choke (the red lever on its side) for a cold start."
const OB_AVVIA := "Generator · 2/3: pull the starter. Hold [E] on the generator, let go when the bar is in the green."
const OB_ARIA_APERTA := "Generator · 3/3: it's running rough. Open the choke now [E on the red lever]."
const OB_PRESA := "Plug the generator into the Pendulum's emergency feed, on the west wall."
const OB_CHIAVE := "Turn the operator key in the console (AFTER)."
const OB_GRU := "A girder lies across the rings. Lift it clear with the overhead crane (controls by the door)."
const OB_SBLOCCO := "Release the harmonic lock at the console."
const OB_SPINA := "The maintenance pin is rusted into the outer ring's pivot. Work it out [hold E]."
const OB_RADICI := "Tear the three bundles of roots off the inner ring [hold E]."
const OB_SINCRONIA := "At the console, press [E] when the ghost ring of the BEFORE run crosses the mark. %d / 3"
