extends RefCounted
## Pianta della Fase 3 (metri; -Z verso la metro, x < 0 a ovest). Condivisa da livello, pezzi e prove.

## Cortile di North Transfer: x -48..-24, z -8..12. La porta antincendio è a x -34 sul muro sud (z 12).
const CORTILE := Rect2(-48, -8, 24, 20)
const PORTA_DEPOSITO := Vector3(-34, 0, 12)
## Varco del cancello del cortile, sul muretto a z -8.
const CANCELLO := Vector2(-38, -30)
## Calder Road: facciate a z -8 (sud) e -32 (nord), carreggiata z -14..-26, da x -64 a 60.
const STRADA := Vector2(-8, -32)
const STRADA_X := Vector2(-64, 60)
## Station Avenue: facciate a x 10 e 30, carreggiata x 14..26, da z -32 a -76.
const VIALE := Vector2(10, 30)
## La voragine allagata del Dopo, attraverso tutto il viale (z).
const VORAGINE := Vector2(-50, -62)
## Posto della Transit Police: x 30..60, z -76..-32. Porta sul viale, porta sul retro in piazza.
const PRESIDIO := Rect2(30, -76, 30, 44)
const PORTA_PRESIDIO := Vector3(30, 0, -44)
const RETRO_PRESIDIO := Vector3(36, 0, -76)
## Calder Square: x -64..60, z -140..-76.
const PIAZZA := Rect2(-64, -140, 124, 64)
## Erba alta del Dopo (x, z, larghezza, profondità): accovacciati lì dentro le creature non ti vedono.
const ERBA := [Rect2(-40, -29, 6, 7), Rect2(30, -26, 8, 6), Rect2(22, -40, 6, 4.5), Rect2(-30, -96, 10, 10),
		Rect2(20, -120, 8, 8), Rect2(50, -136, 8, 8),
		# I prati della piazza e del viale oltre la voragine.
		Rect2(-62, -114, 20, 12), Rect2(-36, -124, 10, 6), Rect2(33, -138, 10, 6), Rect2(14, -74, 12, 8)]
## Testa delle scale della Line 2: si scende verso -Z per 6 m.
const METRO_INGRESSO := Vector3(0, 0, -124)
