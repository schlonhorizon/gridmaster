# Design-System

Gilt für jede Oberfläche im Spiel. Ziel: Eine Änderung an einer Stelle wirkt überall, so wie CSS auf einer Webseite. In Godot heißt das `Theme`. Es gilt der Entwurf H „Kompakt“, von Leon am 2026-12-23 ausgewählt.

## So ist es gebaut
`spiel/ui/stil/` ist die einzige Quelle:
- `werte.gd`: alle Farben, Schriftgrößen, Abstände, Rundungen, Zeiten als benannte Konstanten
- `stil.gd`: baut daraus **ein** `Theme` mit Varianten (`theme_type_variation`), zum Beispiel `KnopfHaupt`, `KnopfLeise`, `Zahl`, `Beschriftung`, `Fenster`, `Zeile`
- `bausteine/`: fertige Szenen: Knopf, Reiter, Fenster, Zeile, Tabelle, Kennzahl, Graph, Meldung, Fristsymbol, Ortskarte, Tooltip
- `schau.tscn`: zeigt alle Bausteine in allen Zuständen

Regeln, die ein Prüfskript `stil/pruefe_stil.gd` kontrolliert: Außerhalb von `stil/` keine Farbwerte, keine Schriftgrößen, keine `StyleBoxFlat.new()`. `thema.gd` wird darin aufgelöst.

## Der Entwurf H: kompakt, um den Knopf herum gebaut
Bilder: `docs/entwuerfe/H-*.jpg`. Alle Maße, Farben, Formen und die Bewegung stehen im Quelltext `docs/entwuerfe/Kompakt.dc.html` (2560 × 1440, die Zahlen im Spiel sind Beispiele). A bis G sind verworfen. Leons Gründe: einzelne Kästen und Text unter jedem Symbol wirken wie ein Mobile-Game, G war viel zu groß und unübersichtlich, die Ausbuchtung oben und Baustellen als Bilder oben links gefallen nicht, Tastenkürzel gehören nicht in die Leiste.

**Grundsätze**
1. **Klein und ruhig.** Symbole ohne Beschriftung, der Name kommt beim Überfahren (nach 0,3 s, kleines Schild direkt darüber). Details gibt es nur zu dem, was ausgewählt ist.
2. **Eine Form.** Die Leiste unten ist eine einzige gezeichnete Kontur, die sich um den gelben Sechseck-Knopf wölbt. Eine feine zweite Linie läuft 6 px innen mit. Beide werden aus denselben Maßen berechnet, siehe Funktion `pfad()` im Quelltext. In Godot: `_draw()` mit Polygon und Linie, nicht aus mehreren `StyleBox` zusammengesetzt.
3. **Alles wächst aus dieser Form.** Nichts erscheint als loser Kasten daneben.

**Zustände der Leiste**
- **Ruhe:** links Netzplan, Karten, Entwicklung, rechts Leitwarte, Baustellen, Menü, in der Mitte „Bauen“. Freie Entwicklungspunkte sind ein gelber Punkt am Symbol.
- **Bauen:** Die Form wird breiter und höher. Unten stehen jetzt die Kategorien, darüber links und rechts vom Knopf je vier Bauwerke als Bild. Gesperrtes ist blass. Der Knopf bleibt an seinem Platz und heißt „Fertig“.
- **Bauwerk gewählt:** Nur der Flügel, in dem es liegt, wächst nach oben und zeigt Name, Preis, Größe (klein, mittel, groß) und eine Zeile Kennzahlen.
- **Mehr als acht Bauwerke** in einer Kategorie: blättern oder feiner unterteilen, die Leiste wird nicht größer.
- **Karten, Baustellen:** Der passende Flügel wächst nach oben. **Leitwarte, Entwicklung:** Die ganze Form wächst zu einem großen Bereich, gleiche Kontur, Seiten als Symbol-Reiter unten.
- Bewegung 0,2 bis 0,3 s, weich auslaufend, alle Maße laufen zusammen. Zurück geht es mit Esc oder Rechtsklick, eine Stufe je Druck.

**Oben links:** Geld mit Monatsergebnis, Stromreserve, freie Bautrupps, nur Symbol und Zahl. Erklärung beim Überfahren. **Oben rechts:** Datum, Uhrzeit, Tempo. Beide liegen bündig in der Ecke. **Oben Mitte:** Anfragen und Warnungen als runde Symbole mit Restzeit-Ring, frei auf der Welt. **Rechts unten am Rand:** Meldungen als schmale Laschen. Die wichtigste ist ausgeklappt, die übrigen zeigen nur ihr Symbol, Klick klappt auf und bietet die Lösung an. **Am Ort:** kleine Karte mit Zeiger auf das Objekt.

| Wert | Farbe |
|---|---|
| Fläche | `#3A4542`, ein warmes Anthrazit mit etwas Grün, **kein Blau** |
| Vertiefung, Auswahl | `#4A5652` |
| Kontur | `#76847E` |
| Text, leiser Text | `#FFFFFF`, `#DDE4E0` |
| Strom (Hauptaktion, Auswahl) | `#FFC933`, Kante `#E0A413`, Text darauf `#243640` |
| Problem, Achtung, gut | `#FFAB99`, `#FFD36B`, `#B4ECC6` |

Es gibt nur diesen dunklen Farbsatz, keinen Umschalter. Leon will den Ton später vielleicht noch ändern: Die Fläche darf deshalb nur an einer Stelle stehen.

**Schrift:** Barlow (OFL, Lizenz dazulegen), drei Größen: 18 für Zahlen und Namen, 16 für Text, 14 für Nebensachen, dazu 19 im Knopf. **Rundung:** 18 außen, 12 innen, 0 am Bildschirmrand. **Symbole:** Bauwerke als Bild vom Modell, Menüs und Kategorien als Linien-Symbole.

Vorbilder für Größe und Dichte: Anno 117, Anno 1800, Cities: Skylines 2. Nur zum Lernen, nichts übernehmen.

## Was für alle gilt
- **Kein Mobile-Look.** Keine einzeln schwebenden dicken Kästen, keine Knöpfe mit großem Symbol über kleinem Text, keine Pillen. Maus statt Finger: Schaltflächen dürfen kleiner und dichter sein, Details kommen beim Überfahren.
- Farbe bedeutet immer etwas: Gelb für die Hauptaktion und Auswahl, Rot nur für Probleme, Grün für gut. Farben der Energiequellen überall gleich.
- Drei Schriftgrößen, zwei bis drei Stärken, Zahlen mit fester Breite. Abstände als Vielfache von 4.
- Nie Kästen in Kästen. Keine farbigen Balken an der Kante.
- **Bewegung:** 0,1 bis 0,25 s, weich auslaufend. Zahlen laufen zum neuen Wert, Neues kommt von dort, wo es hingehört. In den Optionen abschaltbar.

## Größe
Die Entwürfe zeigen 2560 × 1440 bei 100 %, Fließtext 16 Pixel. Bei 1920 × 1080 ist die Oberfläche 0,8-mal so groß. Skalierung über `content_scale_factor`: automatisch nach Auflösung, in den Optionen 70 bis 150 %. Jetzt streckt `canvas_items` mit 1600 × 900 alles auf das 1,6-Fache, das fällt weg.

## Feste Plätze
| Platz | Inhalt | Höchstens |
|---|---|---|
| oben links | Geld mit Monatsergebnis, Stromreserve, freie Bautrupps | 3 Zahlen |
| oben Mitte | Entscheidungen mit Frist, als Symbole | 5, danach „+3“ zum Aufklappen |
| oben rechts | Datum, Uhrzeit, Wetter, Zeitsteuerung | 1 |
| unten Mitte | zentrale Leiste: Netzplan, Karten, Entwicklung, **Bauen**, Leitwarte, Baustellen, Menü | 1 |
| unten rechts | alle Meldungen: Probleme zuerst und bleibend, Erledigtes läuft durch | 4 sichtbar, Rest zusammengefasst |
| am Objekt | Infos zum angeklickten Ort, Hinweise der Einführung | 1 |
| Mitte | nur Entscheidungsfenster (neue Anfrage), das Spiel hält an | 1 |
| aus der Leiste | Baumenü, Karten, Baustellen, Entwicklung, Leitwarte | 1 |

Gleiche Probleme werden zusammengefasst: „Leitung umgestürzt, 2 Orte ohne Strom“ statt drei Meldungen. Jeder Platz wird mit 0, 1, 5 und 15 Einträgen getestet. Nichts darf überlaufen oder sich überdecken.

## Stromreserve statt „Habe ich / Brauche ich“
Oben steht nur eine Zahl: **+4,2 MW** oder in Rot **−1,3 MW**, gemessen an der härtesten Stunde des Jahres. Beim Überfahren steht dabei, wann das ist, was gesichert ist und was gebraucht wird. Klick öffnet die Leitwarte mit dem Jahresbild (gesichert, mit Wetter, Bedarf). Beim Bauen ändert sich oben nichts: Die Folge steht direkt am Objekt, „danach fehlen 2,1 MW“.
