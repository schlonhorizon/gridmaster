# Design-System

Gilt für jede Oberfläche im Spiel. Ziel: Eine Änderung an einer Stelle wirkt überall, so wie CSS auf einer Webseite. In Godot heißt das `Theme`. Welche Richtung gilt, sagt Leon im Startauftrag (D, E, F oder F+E). Steht dort keine, frag ihn einmal, bevor du das Aussehen baust.

## So ist es gebaut
`spiel/ui/stil/` ist die einzige Quelle:
- `werte.gd`: alle Farben, Schriftgrößen, Abstände, Rundungen, Zeiten als benannte Konstanten
- `stil.gd`: baut daraus **ein** `Theme` mit Varianten (`theme_type_variation`), zum Beispiel `KnopfHaupt`, `KnopfLeise`, `Zahl`, `Beschriftung`, `Fenster`, `Zeile`
- `bausteine/`: fertige Szenen: Knopf, Reiter, Fenster, Zeile, Tabelle, Kennzahl, Graph, Meldung, Fristsymbol, Ortskarte, Tooltip
- `schau.tscn`: zeigt alle Bausteine in allen Zuständen

Regeln, die ein Prüfskript `stil/pruefe_stil.gd` kontrolliert: Außerhalb von `stil/` keine Farbwerte, keine Schriftgrößen, keine `StyleBoxFlat.new()`. `thema.gd` wird darin aufgelöst.

## Die Richtungen
Bilder und Quelltext mit allen Maßen und Farben liegen in `docs/entwuerfe/`, gezeichnet in 2560 × 1440. Die Zahlen darin sind Beispiele. A, B und C hat Leon verworfen (`docs/entwuerfe/verworfen/`): Swiss Design passt nicht zum Spiel, A wirkt wie ein Mobile-Game.

| | Fläche | Schrift | Merkmale |
|---|---|---|---|
| **D Schaltpult** | graugrünes Blech `#8DA297` bis `#75897E`, schwarze Vertiefungen `#131A1B` | B612 | Zeigerinstrument, Zählwerk, Schreiberpapier, Leuchttafel für Meldungen, echte Tasten |
| **E Modellwelt** | Petrol `#17404A`, eckige Kanten, Facetten wie im Gelände, Leisten über die volle Breite | Bricolage Grotesque | Bauwerke stehen auf Sechsecken, „Bauen“ ist ein gelbes Sechseck-Feld |
| **F Rahmenlos** | keine Kästen, das Bild dunkelt oben und unten weich ab (`#08141E`) | Instrument Sans | große Zahlen, feine Linien, Auswahl mit gelbem Strich `#FFCE5C` |
| **F+E** | wie F | wie F | Bauwerke im Baumenü, in Anfragen und Baustellen stehen auf den Sechsecken aus E |

## Was für alle gilt
- **Kein Mobile-Look.** Keine einzeln schwebenden dicken Kästen, keine Knöpfe mit großem Symbol über kleinem Text, keine Pillen. Maus statt Finger: Schaltflächen dürfen kleiner und dichter sein, Details kommen beim Überfahren.
- Farbe bedeutet immer etwas: Gelb für die Hauptaktion und Auswahl, Rot nur für Probleme, Grün für gut. Farben der Energiequellen überall gleich.
- Vier Schriftgrößen, zwei bis drei Stärken, Zahlen mit fester Breite. Abstände als Vielfache von 4.
- Nie Kästen in Kästen. Keine farbigen Balken an der Kante.
- **Bewegung:** 0,1 bis 0,25 s, weich auslaufend. Zahlen laufen zum neuen Wert, Neues kommt von dort, wo es hingehört. In den Optionen abschaltbar.

## Größe
Die Entwürfe zeigen 2560 × 1440 bei 100 %, Fließtext 16 Pixel. Bei 1920 × 1080 ist die Oberfläche 0,8-mal so groß. Skalierung über `content_scale_factor`: automatisch nach Auflösung, in den Optionen 70 bis 150 %. Jetzt streckt `canvas_items` mit 1600 × 900 alles auf das 1,6-Fache, das fällt weg.

## Feste Plätze
| Platz | Inhalt | Höchstens |
|---|---|---|
| oben links | Geld mit Monatsergebnis, Stromreserve, Bautrupps mit „Im Bau“ | 3 Instrumente |
| oben Mitte | Entscheidungen mit Frist, als Symbole | 5, danach „+3“ zum Aufklappen |
| oben rechts | Datum, Uhrzeit, Wetter, Zeitsteuerung | 1 |
| unten Mitte | zentrale Leiste: Netzplan, Karten, **Bauen**, Entwicklung, Leitwarte, Menü | 1 |
| unten rechts | alle Meldungen: Probleme zuerst und bleibend, Erledigtes läuft durch | 4 sichtbar, Rest zusammengefasst |
| am Objekt | Infos zum angeklickten Ort, Hinweise der Einführung | 1 |
| Mitte | Entscheidungsfenster, Leitwarte, Entwicklung | 1, das Spiel hält an |

Gleiche Probleme werden zusammengefasst: „Leitung umgestürzt, 2 Orte ohne Strom“ statt drei Meldungen. Jeder Platz wird mit 0, 1, 5 und 15 Einträgen getestet. Nichts darf überlaufen oder sich überdecken.

## Stromreserve statt „Habe ich / Brauche ich“
Eine große Aussage: **„Reserve 4,2 MW“** in Grün oder **„Es fehlen 2,1 MW“** in Rot, gemessen an der härtesten Stunde des Jahres. Dazu ein kleines, ruhiges Instrument mit gesicherter Leistung und Spitze. Klick öffnet die Leitwarte mit dem Jahresbild (gesichert, mit Wetter, Bedarf). Beim Überfahren ändert sich oben nichts Großes: Die Folge steht direkt am Objekt, „danach fehlen 2,1 MW“.
