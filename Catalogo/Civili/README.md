# Civili del Prima

Il quartiere del Prima usa dieci adulti della [libreria Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox/tree/master/Assets/Avatars). I GLB incorporano scheletro, materiali e sette clip trasferite dai [movimenti della libreria](https://github.com/microsoft/Microsoft-Rocketbox/tree/master/Assets/Animations).

| Clip | Movimento |
|---|---|
| `idle` | Riposo in piedi con respirazione |
| `walk` | Camminata sul posto |
| `wave` | Saluto con la mano |
| `talk` | Conversazione con gesti delle braccia e della testa |
| `listen` | Ascolto e cenni di risposta |
| `look_around` | Sguardo intorno durante l’attesa |
| `sit` | Attesa da seduti |

Per il corpo del giocatore (Game/Nucleo/corpo.gd) c'è anche [Male_Adult_07_corsa.glb](Male_Adult_07_corsa.glb): solo scheletro e tre clip in-place dalla stessa libreria, `run` (m_run_neutral, 2,95 m/s), `sprint` (m_run_fast_01, 5,84 m/s) e `sprint_b` (m_run_fast_02, 5,91 m/s). Si rigenera con [corsa.py](../../Produzione/Civili/corsa.py) a partire dall'FBX dell'avatar e dalle clip della cartella `all_animations_max_motextr_xy`.

La camminata è in-place. [Velocità di riferimento](walk_speed.tres) in metri al secondo, ricavate dal moto originale. Nei GLB la direzione in avanti è +Z.

Apri [Game/Prototipo.tscn](../../Game/Prototipo.tscn) in Godot, avvia con **F6** e usa **Tab** per passare al Prima. I civili si trovano vicino all’ingresso, lungo i marciapiedi e alla fermata. [Script dei percorsi e delle attività](../../Game/Civili/quartiere.gd).

## Famiglia del protagonista

- [Compagna.tscn](../../Game/Civili/Compagna.tscn) usa [Female Adult 01](Female_Adult_01.glb).
- [Figlia.tscn](../../Game/Civili/Figlia.tscn) usa [Female Child 01](Female_Child_01.glb), con i movimenti adattati alle proporzioni del suo scheletro.

Compagna e figlia hanno anche le clip della [clip di apertura](../../Game/Intro/COPIONE.md): `sit_relaxed`, `sit_look`, `stand_up`, `laugh`, `laugh_loud`, `clap`, `cheer`, `crouch_in`, `crouch`, `crouch_out`, `drink`, `drink_idle`, `work`, `touch_hair`, `talk_relaxed`, `listen_relaxed`, `talk_excited`, `listen_sad`, `wave_small`, `walk_slow`, `run_slow` (elenco `FAMILY_CLIPS` nel generatore).

Apri [Game/Prove/famiglia.tscn](../../Game/Prove/famiglia.tscn) e premi **F6** per vederle insieme. Entrambe le scene partono in `idle`. Per cambiare movimento durante una scena, chiama `interpreta(&"wave")` sul personaggio. Per `sit`, allinea la seduta alla posa del personaggio.

[Generatore Blender](../../Produzione/Civili/build.py) · [Licenza Microsoft Rocketbox (MIT)](LICENSE-Rocketbox.txt)

## Personale del deposito

Construction_Female_01, Construction_Male_02, 03, 05, 07 e 08 (avatar Rocketbox «Professions»)
sono il turno di notte di North Transfer nel Prima ([lavoratori.gd](../../Game/Deposito/lavoratori.gd)).
Oltre a idle, walk, talk, listen e look_around hanno le clip `work_table`, `work_mid`,
`documents` e `crouch`. Si rigenerano con `build.py` passando i loro nomi.
