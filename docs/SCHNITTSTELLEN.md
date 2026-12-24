# Schnittstellen

Neuere Absprachen stehen je Runde in `docs/auftraege/runde*-absprache.md`, die höchste Runde gilt. Spielstände älterer Runden müssen nicht laden.

So greifen die drei Bereiche ineinander. Wer sich daran hält, kann bauen, ohne auf die anderen zu warten.

## Grundsatz
`referenz/web-prototyp/regeln.js` ist die genaue Beschreibung der Regeln. Die Godot-Fassung rechnet dasselbe und benutzt **dieselben Datenstrukturen und Schlüssel** wie der Prototyp (`sites`, `lines`, `proj`, `ask`, `own`, `st`, `cash`, `m` …). Ein Spielstand ist ein `Dictionary`, das sich ohne Umwandlung als JSON speichern lässt. Beispiele liegen in `spiel/tests/pruefdaten/stand_*.json`, passende Ergebnisse von `heute`, `ausblick` und `kritisch` in `rechnung_*.json`.

Achtung bei JSON in Godot: Zahlen kommen als `float` zurück. Schlüssel wie Leitungsnummern beim Laden mit `int()` umwandeln.

## `Regeln` (Bereich Regeln)
Datei `spiel/regeln/regeln.gd`, `class_name Regeln`, nur statische Funktionen. `s` ist der Spielstand.

| Funktion | im Prototyp | Ergebnis |
|---|---|---|
| `lade_karte(id: String) -> void` | `K`, `F` | Karte aus `res://daten/karten/<id>.json`, vor allem anderen aufrufen |
| `karte() -> Dictionary` | `K` | Felder mit berechnetem Mittelpunkt `x`, `z` |
| `neues_spiel(seed: int) -> Dictionary` | `newGame` | neuer Spielstand |
| `monat_weiter(s) -> Array` | `advance` | Ereignisse `{t: ...}` |
| `heute(s) -> Dictionary` | `today` | Tagesrechnung `D` mit 24 Stundenwerten |
| `ausblick(s) -> Dictionary` | `outlook` | Jahresausblick |
| `kritisch(s, nur: Array = []) -> Dictionary` | `critical` | je Leitung, wer dunkel wird |
| `ergebnis(s, d) -> float` | `result` | Monatsergebnis in Tsd. € |
| `hoehe(x, z)`, `feld_bei(x, z)`, `fluss_abstand(x, z)`, `gelaende(x, z)` | `H`, `feldAt`, `fd`, `wt` | Gelände |
| `wind(x, z)`, `sonne(x, z)`, `einrasten(x, z) -> Array` | `windQ`, `sonnQ`, `snap` | Bauplatz |
| `darf_bauen(s, k, x, z) -> String` | `canPlace` | leer = ja, sonst Grund |
| `baue(s, k, x, z) -> Dictionary` | `place` | neuer Ort oder `{}` |
| `plane_leitung(s, a, b, wunsch := -1) -> Dictionary` | `planLine` | Kosten, Spannung, Fehler `e` |
| `baue_leitung(s, a, b, wunsch := -1) -> Dictionary` | `buildLine` | neue Leitung oder `{}` |
| `repariere(s, l)`, `nimm_zurueck(s, p)`, `reisse_ab(s, o)` | `fix`, `cancel`, `scrap` | |
| `darf_feld(s, f) -> String`, `kaufe_feld(s, f) -> bool` | `canField`, `buyField` | |
| `antworte(s, id, platz: int) -> Dictionary` | `answer` | `platz = -1` sagt ab |
| `darf_lernen(s, k) -> String`, `lerne(s, k) -> bool` | `canSkill`, `learn` | |
| `kredit(s) -> bool`, `vertrag(s, k) -> bool`, `sturm(s, h) -> Array` | `loan`, `deal`, `storm` | |
| `arten()`, `spannungen()`, `firma()`, `meilensteine()` | `T`, `L`, `SK`, `MS` | Stammdaten |
| `bautrupps(s) -> int`, `spitze(o) -> float`, `kosten_je_mwh(s, o) -> float` | `crews`, `peakOf`, `mcost` | |

Gründe und Fehler kommen als Textschlüssel zurück, nicht als fertiger Satz: `grund.zu_nah|Altdorf`. Vor dem `|` steht der Schlüssel für `texte.json`, danach die Werte zum Einsetzen. Die Liste aller Schlüssel führt der Bereich Regeln in `spiel/regeln/TEXTSCHLUESSEL.md`.

### Neu gegenüber dem Prototyp
`bilanz(s) -> Dictionary`, alles in MW, nur Orte mit fertiger Leitung:
- `sicher`: Leistung, die immer da ist. Brennstoff, Speicher, Import (70 %), Wasserkraft (72 %).
- `mittel`: `sicher` plus Jahresdurchschnitt von Wind und Sonne.
- `hoechstens`: `sicher` plus volle Leistung von Wind und Sonne.
- `bedarf_jetzt` (Stunde als Parameter `h: float = 12.0`), `bedarf_max`, `bedarf_mittel`, dazu `monat` und `stunde` der Spitze.
- `kommt_an`: was in der härtesten Stunde ohne Wind und Sonne wirklich ankommt (`ausblick.safe`).
- `netz_bremst`: `true`, wenn `sicher` reicht, aber `kommt_an` kleiner als `bedarf_max` ist.

`vorschau(s, aktion: Dictionary) -> Dictionary` liefert dieselbe Struktur für den Stand danach, ohne `s` zu ändern. Neues gilt als angeschlossen. Es wird nur addiert, `kommt_an` entfällt. Aktionen: `{art = "ort", id}` für einen wartenden Kunden, `{art = "bauen", k, x, z}`, `{art = "anfrage", id, platz}`.

### Rechenzeit
Ein Tag mit 72 Orten und 69 Leitungen dauert in GDScript etwa 140 ms (gemessen in der Cloud, ohne Optimierung). Darum:
- `heute` und `ausblick` darf die Welt in einem `WorkerThreadPool`-Auftrag auf einer Kopie des Spielstands rechnen (`s.duplicate(true)`). `Regeln` hält außer Karte und Stammdaten keinen veränderlichen Zustand.
- `bilanz` und `vorschau` ohne `kommt_an` müssen unter 2 ms bleiben, damit sie beim Überfahren mit der Maus laufen.

## `Modelle` (Bereich Modelle)
Datei `spiel/modelle/modelle.gd`, `class_name Modelle`.

- `Modelle.erzeuge(art: String, saat: int = 0) -> Node3D`: Ursprung am Boden in der Mitte, Vorderseite zeigt nach +Z.
- `Modelle.netz(art: String) -> Mesh`: ein einzelnes Mesh für `MultiMesh`.
- `Modelle.arten() -> PackedStringArray`

Eine Einheit entspricht einem Kilometer im Spiel, die Größen sind bewusst übertrieben. Grundfläche höchstens der Radius `r` aus der Tabelle `T` in `regeln.js`.

| `erzeuge` | Schlüssel |
|---|---|
| Netz | `sp`, `uw`, `uw3`, `grenz` |
| Erzeugung | `alt`, `wind`, `solar`, `wasser`, `off`, `bat`, `gas`, `kohle`, `braun`, `atom` |
| Kunden | `saege`, `kuehl`, `fabrik`, `hafen`, `flug`, `rz`, `stahl`, `chemie`, `kirche`, `rathaus` |
| Sonstiges | `baustelle`, `fahne` |

| `netz` | Schlüssel |
|---|---|
| Häuser | `haus_1` bis `haus_6`, `stadthaus_1` bis `stadthaus_4`, `hochhaus_1` bis `hochhaus_3` |
| Natur | `nadelbaum_1` bis `_3`, `laubbaum_1` bis `_3`, `busch`, `fels_1`, `fels_2` |
| Masten | `mast_20`, `mast_110`, `mast_380`, `portal_20`, `portal_110`, `portal_380` |

Fremde Parks `pw` und `ps` benutzen die Modelle von `wind` und `solar`. Dörfer und Städte (`dorf`, `kstadt`, `stadt`, `gstadt`) setzt die Welt aus Häusern plus `kirche` oder `rathaus` zusammen.

Besondere Knoten findet die Welt über den Namen:
- `Rotor*`: dreht um die eigene Z-Achse
- `Rauch*` (`Marker3D`): hier steigt Dampf oder Rauch auf
- `Licht*`: Mesh mit eigenem Material, das nachts leuchtet und bei Stromausfall dunkel ist
- `Ladung*`: Ladeanzeige am Speicher, `Ladung1` bis `Ladung3`

Fenster an Häusern und Fabriken tragen **Vertexfarbe mit Alpha 0**, alles andere Alpha 1. Daran erkennt der Shader der Welt, was nachts leuchtet. Masten: Aufhängepunkte der Seile als Konstante `Modelle.SEILPUNKTE[art] -> PackedVector3Array`.

Solange ein Modell fehlt, zeigt die Welt einen einfachen Quader.

## Symbole
SVG, einfarbig, 48 × 48, in `spiel/modelle/symbole/<schluessel>.svg` für alle Schlüssel aus `erzeuge`, dazu `leitung`, `problem`, `anfrage`, `sturm`, `fertig`, `geld`, `bautrupp`, `firma`, `klemmbrett`, `netzplan`, `pause`, `play`.
