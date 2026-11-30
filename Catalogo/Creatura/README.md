# Creatura di Shift Jam

| Variante | Blender | GLB |
|---|---|---|
| Base | [creatura.blend](Blender/creatura.blend) | [creatura.glb](creatura.glb) |
| Ferita, con lacerazioni e tracce di sangue | [creatura_ferita.blend](Blender/creatura_ferita.blend) | [creatura_ferita.glb](creatura_ferita.glb) |
| Mutata, con escrescenze dorsali e cranio asimmetrico | [creatura_mutata.blend](Blender/creatura_mutata.blend) | [creatura_mutata.glb](creatura_mutata.glb) |

## Altre creature della famiglia

| Creatura | Tratti | Blender | GLB |
|---|---|---|---|
| Custode | Cranio alto e scanalato, collo esposto e corazza stratificata su spalle e dorso | [creatura_custode.blend](Blender/creatura_custode.blend) | [creatura_custode.glb](creatura_custode.glb) |
| Eco | Baricentro basso, lamelle sensoriali al cranio e fasci muscolari a rilievo | [creatura_eco.blend](Blender/creatura_eco.blend) | [creatura_eco.glb](creatura_eco.glb) |
| Nidiata | I piccoli, in branco da 4–6: sempre a quattro zampe, 1 m di lunghezza, cranio ancora morbido, mandibole sproporzionate | [nidiata_animata.blend](../../Produzione/Creatura/Nidiata/nidiata_animata.blend) | [creatura_nidiata.glb](creatura_nidiata.glb) |
| Urlatore | L'allarme: 1,9 m, gracile, sacco gutturale floscio sotto le mandibole, pelle malata e noduli. Si muove come uno zombie, corre su due zampe | [urlatore_animata.blend](../../Produzione/Creatura/Urlatore/urlatore_animata.blend) | [creatura_urlatore.glb](creatura_urlatore.glb) |

### Urlatore

Stesso rig a 40 ossa della base, adattato al suo corpo (`Produzione/Creatura/anima_forma.py --nome urlatore`,
modello da `prepara_forma.py`). 30.000 triangoli, mappe 2048. Niente clip a quattro zampe: Idle, Walk e Run sono
nuove, da zombie (gamba destra che trascina, bacino che cede, busto che barcolla, braccia a penzoloni, testa che
ciondola); Roar_Standing, Swipe_Standing e Death_Standing sono quelle della base adattate.

| Clip | Durata | Uso |
|---|---|---|
| Idle | 2,0 s, ciclo | Peso su una gamba, testa che ciondola e ogni tanto scatta, mandibola molle |
| Walk | 2,2 s, ciclo | Passo zoppo e trascinato, circa 0,2 m/s (i piedi stanno fermi a terra a questa velocità) |
| Run | 1,0 s, ciclo | Corsa sgraziata su due zampe, busto in avanti, braccia che annaspano, circa 1,4 m/s |
| Roar_Standing | 2,1 s | Urlo in piedi |
| Swipe_Standing | 1,2 s | Graffio in piedi |
| Death_Standing | 1,9 s | Nel file; in gioco si può usare la caduta con le ossa fisiche |

### Nidiata

Rig e clip diversi dalla famiglia: è un quadrupede. 24 ossa (`root`, `pelvis`, `spine`, `chest`, `neck`, `head`,
`jaw`, `tail`; per lato `upper_arm`/`forearm`/`hand`/`fingers` e `thigh`/`shin`/`foot`/`toes`), 30.000 triangoli,
mappe 2048. Guarda verso +Z in Godot come le altre.

| Clip | Durata | Uso |
|---|---|---|
| Idle | 2,0 s, ciclo | Respiro, scatti della testa, mandibola che si muove |
| Walk | 1,2 s, ciclo | Passo laterale lento, coda che oscilla |
| Run | 0,53 s, ciclo | Corsa a scatti a coppie diagonali, corpo basso |
| Pounce | 1,53 s | Si acquatta muovendo il bacino, spinge, vola allungandosi e poi raccogliendosi (1,2 m in avanti sull'osso `root`), atterra sugli anteriori e ammortizza |
| Roar | 1,6 s | Si alza sul davanti e stride con la mandibola spalancata e un tremito |
| Bite | 0,8 s | Affondo con la testa e morso che si chiude |
| Death | 1,67 s | Nel file ma non usata: nel gioco la Nidiata muore con le ossa fisiche (`Game/Nucleo/ragdoll.gd`), il corpo cade dalla parte del colpo |

Andature sul posto. Modello da `Produzione/Creatura/Nidiata/prepara_nidiata.py` (dal modello sorgente in
`sorgente/`), rig e clip da `anima_nidiata.py`.

Dal 21/11 base, ferita e mutata sono la versione **rifinita** (`build.py --stile rifinita`, default): arti
scarni con articolazioni e tendini, coste, scapole e vertebre, artigli neri, scudo cranico scuro a creste,
pelle bagnata a chiazze con vene e lividi. Stesso rig, stesse clip. Confronto:
[prima e dopo](../../Produzione/Creatura/rifinita/anteprime/confronto.jpg). `--stile originale` rifà il modello di prima.

Ogni GLB ha un materiale, mappe PBR da 2048 px incorporate, il rig a 40 ossa
in posa di riposo e le 15 clip adattate alle proporzioni della specie.
Nella [scena di revisione](../../Game/Creatura/Revisione.tscn) seleziona
**F4** per Custode o **F5** per Eco. I file `*_scatter.png` localizzano
l’effetto sulle zone sottili nel materiale della scena. Il bagliore pulsante
del Custode usa la mappa emissiva incorporata.
[Generatore delle due creature](../../Produzione/Creatura/famiglia.py).

## Rig e animazioni della creatura originale

I GLB sono in scala metrica. Ogni variante ha lo stesso rig a 40 ossa, 15 animazioni, un materiale e tre mappe PBR da 2048 px incorporate. [Dati delle clip](animazioni.json).

Nella scena Godot, usa **F1–F3** per cambiare variante. Le clip si selezionano con **1–9**, **0** per il salto, **A** per l’attacco in piedi, **Q** per l’urlo in piedi, **W** per l’urlo a quattro zampe, **Z** per la morte in piedi e **X** per la morte a quattro zampe. Trascina per ruotare, usa la rotella per lo zoom, **Spazio** per la pausa e **R** per ripetere la clip. [Scena di revisione](../../Game/Creatura/Revisione.tscn).

| Clip | Uso |
|---|---|
| Idle | Riposo bipede |
| Walk | Camminata bipede |
| Run | Corsa bipede |
| Crawl | Passo a quattro zampe con appoggio sulle nocche e spinta finale dell’avampiede |
| Gallop | Corsa a quattro zampe con mani chiuse durante la ricezione |
| Lunge | Affondo da accovacciato con braccio caricato di lato e graffiata diagonale |
| Drop | Discesa a quattro zampe |
| Rise | Ritorno in piedi |
| Idle_Quadruped | Riposo a quattro zampe |
| Pounce | Salto d’attacco con due graffiate sfasate, rotazione dei polsi e ricezione sulle nocche |
| Roar_Standing | Urlo bipede con gambe piegate, oscillazione alternata delle braccia e apertura delle mandibole |
| Roar_Quadruped | Urlo a quattro zampe appoggiato sulle nocche |
| Swipe_Standing | Attacco in piedi con passo, torsione del busto e graffiata |
| Death_Standing | Le ginocchia cedono, il busto ruota sul fianco e il corpo si assesta |
| Death_Quadruped | Gli anteriori perdono l’appoggio, il torace scende e il bacino segue |

Le andature sono in-place. `Pounce` contiene 1,58 m di avanzamento nell’osso `root`. In gioco il controller può estrarre questa traccia per muovere il personaggio attraverso le collisioni. I GLB contengono le animazioni corporee e facciali.

Discesa, risalita, urli e attacchi partono dalla posa di riposo pertinente e vi rientrano a fine clip. L’atterraggio del salto usa la posa a quattro zampe alla posizione raggiunta. Cranio, gola, nocche e zona degli stinchi hanno rilievi rifiniti nella mesh e nella mappa normale.

Le clip di morte partono dalla rispettiva posa di riposo e mantengono la posa
a terra al termine. Il controller del deposito sceglie la clip dalla postura
in uso al colpo letale.

In Blender seleziona le azioni dal Dope Sheet in modalità Action Editor. La testa, le due mandibole e le quattro dita di ogni mano hanno ossa proprie. Il generatore Blender accetta `--variant base|ferita|mutata`, `--motion-only` per rigenerare le clip e `--textures-only` per rigenerare le mappe PBR. [Generatore](../../Produzione/Creatura/build.py).

- Per camminata e corsa bipedi, le sequenze di Muybridge mostrano la rullata del piede, il movimento opposto delle braccia e la sospensione nella corsa. [Camminata](https://commons.wikimedia.org/wiki/File:Muybridge_human_male_walking_animated.gif), [corsa](https://commons.wikimedia.org/wiki/File:Descriptive_Zoopraxography_Athletes_Running_Animated_12.gif).
- Il passo basso riprende la presa di peso sulle nocche dei grandi primati, applicata alle dita della creatura. [North Carolina Zoo](https://www.nczoo.org/conservation/research/learning-how-our-close-relatives-move), [Berggorilla & Regenwald Direkthilfe](https://www.berggorilla.org/en/gorillas/general/facts/how-do-gorillas-walk-and-can-they-walk-upright/).
- Il galoppo segue la sequenza rotatoria con ricezione sugli anteriori, raccolta e spinta dei posteriori. [Analisi di cavallo e ghepardo](https://pmc.ncbi.nlm.nih.gov/articles/PMC2696142/).
- Lo stacco del salto riprende il caricamento breve e la spinta improvvisa del servalo. Le due scariche degli urli riprendono la successione di movimenti di torace, spalle e gola nelle parate dei gorilla. [Riprese del servalo, BBC](https://www.bbclearninghub.com/videos/how-servals-hunt), [studio con sequenze video delle parate](https://doi.org/10.1093/jole/lzx012).

[Render della revisione](../../Anteprime/Creatura/varianti_e_movimento.jpg) · [Dettaglio del cranio](../../Anteprime/Creatura/cranio_profilo.png) · [Dettaglio degli appoggi](../../Anteprime/Creatura/appoggio.png) · [Video di azioni e varianti in Godot](../../Anteprime/Creatura/azioni_e_varianti.mp4) · [Confronto del primo ridisegno](../../Anteprime/Creatura/confronto.jpg)
