# Interface credits (Game/UI)

## Fonts

Downloaded from the official Google Fonts repository (`github.com/google/fonts`, raw files on the `main` branch).
All are licensed under the **SIL Open Font License 1.1**. The license text, with the three copyright notices,
is in [font/OFL.txt](font/OFL.txt).

| File | Family | Source | Copyright |
|---|---|---|---|
| `BarlowCondensed-Light.ttf`, `-Regular`, `-Medium`, `-SemiBold` | Barlow Condensed | `ofl/barlowcondensed/` | 2017 The Barlow Project Authors |
| `CourierPrime-Regular.ttf`, `-Bold`, `-Italic` | Courier Prime | `ofl/courierprime/` | 2015 The Courier Prime Project Authors |
| `Caveat-wght.ttf` (variable font, `Caveat[wght].ttf` in the repository) | Caveat | `ofl/caveat/` | 2014 The Caveat Project Authors |

Barlow Condensed is used for titles, menus and the HUD, Courier Prime for logs and transcripts,
and Caveat for handwritten notes and captions.

## Artwork and images

- Logo, emblem, HUD icons and theme controls were drawn for this project. The SVG files come from
  `strumenti/genera_logo.py` and `strumenti/genera_icone.py`. The logo lettering is Barlow Condensed
  SemiBold converted to outlines.
- Document papers are procedural (`strumenti/genera_carta.py`).
- The title background, the ending illustrations and the archive photo are renders of the game level
  (`strumenti/CatturaUI.tscn`), using the models already credited in `Overgrown/`, `Catalogo/` and
  `ThirdParty/`, retouched with `strumenti/elabora_immagini.py`.

No other external material is used.
