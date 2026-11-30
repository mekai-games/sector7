extends RefCounted
## Tutte le righe della Fase 1 mostrate al giocatore (in inglese). Le sequenze leggono da qui:
## per cambiare una battuta non serve toccare la logica.

# --- Risveglio ---------------------------------------------------------------------------

const INTRO := [
	["Ugh… I keep having the same dream.", 4.1],
	["Again. The jump spat me back out. Same room, same rain.", 3.6],
	["The E-07 is reading zero. The shard cell is empty — the last one burned out on the way back.", 4.8],
	["No shards, no jumps. I'm stuck in the After.", 3.2],
	["There were shards in this tower once. Someone down there had them.", 3.6],
	["I can't stay in here. Gear first. Then I go and find them.", 3.4],
]
const OBIETTIVO_STANZA := "Search the apartment for supplies"
const OBIETTIVO_LUCE := "Find a light"
const OBIETTIVO_ATTREZZO := "Find something to pry the planks off the door"
const OBIETTIVO_ESCI := "Pry the planks off and leave the apartment"
const OBIETTIVO_SCENDI := "Find a way down"
const OBIETTIVO_SCAPPA := "RUN — get through the fire door and shut it"
const OBIETTIVO_SERVIZIO := "Take the service stairs down"
const OBIETTIVO_29B := "Find apartment 29B — the courier's place"
const OBIETTIVO_SHARD := "Take the shard case"
const OBIETTIVO_CHIAVE := "Get the plant room key — security post, 29D"
const OBIETTIVO_QUADRI := "Start the backup generator in the plant room (29H)"
const OBIETTIVO_ASCENSORE := "Call the service lift — east end of the corridor"
const OBIETTIVO_DISCESA := "Take the lift down to Level 22"
const OBIETTIVO_BOTOLA := "Get out through the roof hatch"
const OBIETTIVO_PORTE_22 := "Force the landing doors of Level 22"
const OBIETTIVO_LAB := "Find Lab A-07"
const OBIETTIVO_CODICE := "Find the code for the A-07 vault"
const OBIETTIVO_CAVEAU := "Open the A-07 vault"
const OBIETTIVO_SHARD_22 := "Take the shards"

const CAMBIO_NEGATO := [
	"The E-07 has no charge. I need shards.",
	"Nothing. Dead cell.",
	"Not without a shard. Stop trying.",
]

# --- Oggetti -------------------------------------------------------------------------------

const TORCIA := ["[E] Take the flashlight", "Flashlight. Batteries still hold.  [F] toggle the light"]
const PIEDE_DI_PORCO := ["[E] Take the crowbar", "A crowbar. That'll do for the planks."]
const KIT := ["[E] Take the medkit", "Medkit.  [H] to patch myself up."]
const MUNIZIONI := ["[E] Take the ammo", "Ammo. Ten rounds. Make them count."]
const PISTOLA := ["[E] Take the pistol", "Haskell's sidearm. He never made it to the stairs."]
const SHARD := ["[E] Take the shards", ""]
const VALIGETTA := ["[E] Open the case", ""]
const CHIAVE_QUADRI := ["[E] Take the key", "PLANT ROOM — 29H. That's the one."]
const MUNIZIONI_6 := ["[E] Take the ammo", "Six rounds. Not enough for all of them."]
const MUNIZIONI_5 := ["[E] Take the ammo", "Five rounds. That's all they kept in here?"]
const MUNIZIONI_8 := ["[E] Take the ammo", "Eight rounds. Somebody here was expecting trouble."]
const MUNIZIONI_10 := ["[E] Take the ammo", "Ten rounds."]
const MUNIZIONI_14 := ["[E] Take the ammo", "Fourteen rounds. Somebody here was expecting trouble."]

const DIARIO_TITOLO := "Notes in my handwriting"
const DIARIO := """Attempt 6. Or 7. I stopped trusting the count.

The E-07 pulls me back here every time the shard runs dry — this room, this bed. I've nailed the door shut. They come up the stairwells at night.

What I know:
— A shard is good for one jump, maybe two.
— Okafor in 29B ran crystals for the Sector before it all went quiet. He kept a case.
— Haskell from security went down after him with his gun. Neither came back.

If I wake up empty again: crowbar's in the kitchen. Don't waste time."""

const VICINO_TITOLO := "Note on the desk"
const VICINO := """To whoever finds this,

We're going down to the 29th. Mr. Haskell says the service stairs behind the fire door on 30 are still clear — the main stairs collapsed below 30.

They nest in the west end. They come up through the hole in the corridor at dusk. If you hear them, don't run toward the light. Shut the fire door behind you. It's the only door on this floor that holds.

Okafor's case is in 29B. He said whatever's inside is worth more than all of us.

— M. Reyes, 31B"""

const AVVISO_TITOLO := "Evacuation notice"
const AVVISO := """CITY COUNCIL — DISTRICT 7
MANDATORY EVACUATION

All residents above the 20th floor must proceed to the street-level assembly point via the main stairwell.

DO NOT use elevators.
DO NOT return for belongings.

The Pendulum test area is closed until further notice."""

const REGISTRO_TITOLO := "Courier's delivery log"
const REGISTRO := """OKAFOR, J. — SECTOR 7 COURIER

Mar 02  Case S-4 (4 shards)  → Lab A-07, signed
Mar 09  Case S-5 (6 shards)  → Lab A-07, signed
Mar 14  Case S-6 (5 shards)  → HELD. Lab not answering.

Keeping S-6 here until someone from the Sector comes for it.
Nobody is coming.

Bedroom, by the bed. Combination is the date of the test."""

const RICEVUTA_TITOLO := "Slip inside the case"
const RICEVUTA := """S-CORP · APPLIED TEMPORAL RESEARCH
RECOVERY SLIP

Item:        Case S-6 (5 shards)
Collected:   Mar 15, residence 29B (courier J. Okafor — absent)
Destination: Lab A-07, Level 22

Main stairs impassable below 30.
Use the SERVICE LIFT. Backup line only:
main breaker in the plant room (29H).
Key held by building security (29D)."""

const SICUREZZA_TITOLO := "Security log — R. Haskell"
const SICUREZZA := """Mar 15  S-Corp people came for Okafor's case. Two of them, armed. Signed it out and took the service lift down to their lab on 22. Told me to cut the backup line behind them. I did.

Mar 16  Scratching in the ceiling void all night. Moving between the floors. Taped the vents.

Mar 18  Okafor's gone. Reyes and the others want to go down. I'm taking them through the service stairs.

Plant room key is on the board. If anyone needs the lift: main breaker, 29H. God help you down there."""

const MEMO_TITOLO := "Internal memo — Level 22"
const MEMO := """S-CORP INTERNAL · LEVEL 22 LOCKDOWN

Containment breach in Lab C (Subject 4). All staff to evacuate via the service lift.

Lab A-07 is SEALED. Pendulum hardware and case S-6 remain inside.

The A-07 keypad has been reset to the date of the Pendulum full test. Senior staff only.

Do not attempt to recover Subject 4."""

const VALE_TITOLO := "Note on the break room table"
const VALE := """If you're reading this you came down the lift, so the power's back. Don't make noise.

The courier's crystals got here on the 15th. Pendulum ran on them for six hours and something came back with the field — not from outside. From before.

Subject 4 got into A-07 when the power dropped. It hasn't left. It sits in the dark next to the case like it's keeping it warm.

Code's on the whiteboard in the office. Paul always wrote everything down.

— Dr. I. Vale"""

const LAVAGNA_TITOLO := "Whiteboard"
const LAVAGNA := """PENDULUM — FULL TEST
03 / 17   done

A-07 = test date (month, day)
(don't write it here, Paul)"""

# --- Esplorazione ----------------------------------------------------------------------------

const PENSIERI := {
	"vista_nord": "The whole district is leaning on itself. Some of those towers were taller than this one.",
	"fine_ovest": "The roof gave in here. Don't get close to the edge.",
	"ascensore": "The shaft goes down forever. No cables left to climb.",
	"macerie_tetto": "The stairs up are buried. Down it is.",
	"macerie_scala": "Collapsed. The main stairs end here.",
	"porta_casa_aperta": "Out. Keep moving.",
	"arrivo_30": "Floor 30. That smell...",
	"servizio_29": "Someone fought here. Recently.",
	"corridoio_29": "Something's moving at the end of the corridor.",
	"porta_29b": "29B. The door's been torn open.",
	"posto_guardia": "Haskell's post. He was watching the whole floor from here. Those lockers — I could fit in one.",
	"sala_quadri": "Plant room. The lights are going. That generator must feed the lift's backup line.",
	"arrivo_22": "Level 22. S-Corp. They built their lab in a residential tower...",
	"vetrata": "Something's walking in there. Behind the glass. Don't let it see you.",
	"caveau": "A-07. The shards are in there. So is whatever's guarding them.",
	"server": "Servers still running on battery. Somebody wanted this place to keep breathing.",
}

# --- Valigetta vuota, corrente, ascensore ------------------------------------------------------

const VALIGETTA_VUOTA := [
	["Empty.", 1.6],
	["Someone got here first. There's a slip inside.", 3.0],
]
const GRAFFI := [
	["...", 1.0],
	["Something's moving in the ceiling. Right above me.", 3.0],
]
const CONDOTTO := [
	["It came through the ceiling—", 1.6],
	["Hide. The lockers. Or make every shot count.", 3.2],
]
## 31C: preso il piede di porco, qualcosa prende a colpi la porta sbarrata (sequenze/agguati.gd).
const BUSSANO := "It's gone. For now. Those planks won't hold forever."
const LEVA := "[E] Start the generator"
const LEVA_SENZA := "[E] Start the generator"
const CORRENTE := [
	["Come on…", 1.6],
	["There.", 1.4],
]
const CORRENTE_TORNATA := [
	["It's running. Backup line's live — the lift should answer now.", 3.4],
]
const CHIAMA := "[E] Call the lift"
const CHIAMA_SPENTO := "No power. The button's dead."
const ASCENSORE_ARRIVA := [
	["It's coming up.", 2.0],
]
const PULSANTIERA := "[E] Press 22"
const DISCESA := [
	["Twenty-two. Let's go.", 2.2],
]
const SCOSSA := [
	["Hold on—", 1.0],
	["Still moving. Barely.", 1.8],
]
const BLOCCO := [
	["That's it. It's not going any further.", 3.0],
	["The hatch. Up through the roof.", 2.6],
]
const BOTOLA := "[E] Climb through the roof hatch"
const SUL_TETTO := [
	["Level 22's doors are right here. Shut tight.", 3.0],
]
const PORTE_22 := "[E] Force the landing doors open"
const PORTE_22_SENZA := "Shut tight. I'd need something to lever them with."

# --- Laboratorio ----------------------------------------------------------------------------------

const TASTIERINO := "[E] Use the keypad"
const TASTIERINO_SBAGLIATO := "Wrong code. The display flashes red."
const TASTIERINO_GIUSTO := [
	["Green. It's opening.", 2.2],
]
const TASTIERINO_AIUTO := "Type the code with the number keys   [Backspace] delete   [Esc] step back"
const GUARDIANO := [
	["There it is.", 1.6],
]
const VETRO_ROTTO := "It heard me."

# --- Fuga --------------------------------------------------------------------------------------

const FUGA := [
	["What was that—", 1.4],
]
const FUGA_CORRI := "RUN!"
# Il piano 30 sventrato (sequenze/fuga.gd): da attraversare senza farsi vedere.
const FURTIVO := [
	["There. Two of them.", 1.8],
	["They haven't seen me.", 1.8],
	["Light off.", 1.2],
	["Stay low. Stay out of their sight.", 2.4],
]
const FURTIVO_AIUTO := "[C] crouch   [F] light   [G] throw to draw them away   — they only see what's in front of them"
const FURTIVO_SCOPERTO := "It's seen me—"
const FURTIVO_FATTO := [
	["...", 1.0],
	["Easy. Easy...", 1.6],
	["Service stairs. Down.", 2.2],
]
const OBIETTIVO_FURTIVO := "Reach the fire door without being seen"
const PORTA_CHIUSA := [
	["...", 1.2],
	["That door won't hold forever.", 2.8],
	["Service stairs. Down. Now.", 2.6],
]
const PORTA_NON_APRIRE := "Not a chance. They're right behind it."

# --- Pistola e scontro ------------------------------------------------------------------------

## La stanza di servizio del 29: la pistola a terra nel fascio della torcia, la porta chiusa a lucchetto.
const PISTOLA_VISTA := "There. On the floor, in the light. A gun."
const PRIMA_LA_PISTOLA := "I should grab that pistol on the floor first."
const LUCCHETTO := "Chained shut, padlock on this side. One round should do it."
const LUCCHETTO_ROTTO := "That'll do."
const PISTOLA_RACCOLTA := [
	["Haskell's gun. Eight in the mag.", 2.8],
	["Finally something that bites back.", 2.6],
]
const AIUTO_PISTOLA := "[Click] shoot   [Right mouse] aim   [R] reload   [V] strike   [G] throw   [C] crouch   [E] use"

# --- Shard e fine fase --------------------------------------------------------------------------

const SHARD_PRESA := [
	["Case S-6. Five shards... still glowing.", 3.0],
	["The E-07 is drinking it in. Charge is coming back.", 3.0],
]
# --- La fuga finale (sequenze/evasione.gd) ------------------------------------------------------

const IMPULSO := [
	["What was that—", 1.6],
	["The whole building heard it.", 2.6],
	["The lift's dead. The floor grate— there's a service tunnel under it.", 3.2],
]
const OBIETTIVO_POZZO := "Get out — back to the lift shaft"
const OBIETTIVO_FUGA := "RUN — back west, to the light"
const OBIETTIVO_SALTO := "JUMP — to the building across"
## La grata e il cunicolo del 21 (sequenze/evasione.gd).
const OBIETTIVO_GRATA := "Pry open the floor grate in the corridor (crowbar)"
const GRATA_APERTA := "Open. A tunnel down there. Pitch black."
const OBIETTIVO_CALATI := "Drop into the tunnel"
const CUNICOLO := "Service tunnel... Which way?"
const OBIETTIVO_CUNICOLO := "Find a way out"
const CUNICOLO_ARRIVANO := [
	["Oh no.", 1.0],
	["They're coming— all of them!", 1.6],
]
const CUNICOLO_CORRI := "RUN!"
const OBIETTIVO_CUNICOLO_CORRI := "RUN — to the light"
const DEVO_SALTARE := "I have to jump— it's the only way!"
## Percentuale di calibrazione dell'E-07 accanto all'obiettivo.
const CALIBRAZIONE := "%s   ·   E-07 calibrating %d%%"
const RIVELAZIONE := [
	["The shaft— they're coming down the shaft!", 2.0],
]
const MURO_CROLLA := "The wall's down— out, out!"
## Le travi chiudono la porta del caveau e il fondo del corridoio: resta lo squarcio, a sinistra.
const TRAVI := "Blocked— LEFT! Through the wall!"
const CALIBRA_NEGATO := [
	"Calibrating. Not yet— not yet!",
	"Come on, come on...",
	"It won't let me. RUN.",
]
## Atterrati nel palazzo di fronte, voltati verso la torre: l'orda sul bordo, una salta il vuoto.
const ARRIVANO := [
	["...They're not stopping.", 2.2],
	["Come on, come ON—", 2.0],
]
## La creatura salta il vuoto: l'E-07 è pronto, tocca al giocatore.
const OROLOGIO := "E-07 READY   ·   [Tab] SHIFT"
const OROLOGIO_AIUTO := "[Tab] SHIFT — NOW"
## L'uscita dal palazzo di fronte (sequenze/fine_fase.gd): montacarichi, garage, camion del convoglio.
const OBIETTIVO_MONTACARICHI := "The service lift — down to the street."
const GARAGE := [
	["LOUDSPEAKER: Convoy NT-966, last load. Doors closing in two minutes.", 3.6],
	["NT-966. North Transfer... that's where they're taking the cases.", 3.4],
]
const OBIETTIVO_CAMION := "Convoy NT-966 — get into the back of the truck."
const CAMION_SALI := "[E] Climb into the truck"
const CAMION_VIAGGIO := [
	["...", 2.2],
	["Nobody checked the back. Nobody's checking anything this morning.", 3.8],
	["Case S-6 is somewhere in this convoy. Wherever it goes, I go.", 3.8],
]
## Tab dopo il salto, tornati nel Prima: l'E-07 ha dato tutto (si ricarica al magazzino, Fase 2).
const DOPO_IL_SALTO := [
	"The E-07 gave everything it had for that jump. It won't hold another one.",
	"Dead again. Whatever's left of the charge is keeping me here, in the morning.",
	"Not now. Not until it recharges.",
]

const SALTO_PRIMA := [
	["...Gone. All of them.", 2.4],
	["Morning. Sunlight. Somebody's coffee is still warm.", 3.0],
	["March 17. The day of the test.", 2.8],
]
