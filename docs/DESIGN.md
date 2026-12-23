# Design-System

Gilt für jede Oberfläche im Spiel. Ziel: Eine Änderung an einer Stelle wirkt überall, so wie CSS auf einer Webseite. In Godot heißt das `Theme`. Welche Richtung gilt, sagt Leon im Startauftrag (A, B, C oder A+C). Steht dort keine, frag ihn einmal, bevor du das Aussehen baust.

## So ist es gebaut
`spiel/ui/stil/` ist die einzige Quelle:
- `werte.gd`: alle Farben, Schriftgrößen, Abstände, Rundungen, Zeiten als benannte Konstanten
- `stil.gd`: baut daraus **ein** `Theme` mit Varianten (`theme_type_variation`), zum Beispiel `KnopfHaupt`, `KnopfLeise`, `Zahl`, `Beschriftung`, `Fenster`, `Zeile`
- `bausteine/`: fertige Szenen: Knopf, Reiter, Fenster, Zeile, Tabelle, Kennzahl, Graph, Meldung, Fristsymbol, Ortskarte, Tooltip
- `schau.tscn`: zeigt alle Bausteine in allen Zuständen

Regeln, die ein Prüfskript `stil/pruefe_stil.gd` kontrolliert: Außerhalb von `stil/` keine Farbwerte, keine Schriftgrößen, keine `StyleBoxFlat.new()`. `thema.gd` wird darin aufgelöst.

## Die Richtungen
Bilder und Quelltext mit allen Maßen und Farben liegen in `docs/entwuerfe/`. Die Aufteilung des Bildschirms ist in allen gleich, die Zahlen darin sind Beispiele.

| | Fläche | Schrift | Hauptaktion | Merkmale |
|---|---|---|---|---|
| **A Leitwarte** | Tinte `#14212B`, schwebend, Rundung 6 | Barlow, Barlow Condensed | gelbes Sechseck | Zeigerinstrument für die Reserve, Ringe für Baustellen und Fristen |
| **B Schweizer Plakat** | Weiß, bündig am Bildschirmrand, Rundung 5 nur nach innen | Inter Tight, Zahlen 38 | schwarzer Block | Reserve wird bei Mangel zur roten Fläche, Fortschritt als Balken |
| **C Straßenschilder** | Schilderblau `#0B4A94` mit weißem Innenrand, Rundung 10 | Overpass | gelbe Raute | Ortstafel, Warndreieck, weiße Zusatzschilder |
| **A+C** | wie A | wie A, auf Schildern Overpass | wie A | Was in der Welt steht, ist ein Schild aus C: Ortstafel am Dorf, Wegweiser am Kraftwerk, Warndreieck bei Gefahr |

Der nächste Abschnitt beschreibt A. Bei B oder C ersetzt du Farben, Schrift und Rundung durch die Werte aus dem Entwurf, die Regeln darunter gelten weiter.

## Gestalt
Bildwelt: Leitwarte und Schweizer Grafik. Ruhige dunkle Instrumente auf der hellen Welt, Schrift und Raster tragen die Gestaltung, Farbe bedeutet immer etwas. Freundlich, nicht technisch kalt.

| Name | Wert | Wofür |
|---|---|---|
| Tinte | `#14212B` | Instrumente auf der Welt: Zahlen, Leiste, Zeit |
| Tinte hell | `#233642` | überfahren, Unterteilung |
| Papier | `#F4F6F5` | Fensterfläche, neutral statt creme |
| Text / Text leise | `#14212B` / `#5A6872` | auf Papier; auf Tinte Weiß und `#A9B7BF` |
| Linie | `#CBD3D6` | einzige Linienfarbe |
| Strom | `#FFC629` | die eine Hauptaktion, aktiv, Punkte |
| Problem | `#D7372B` | nur wenn etwas schiefgeht |
| Gut | `#1E8E5A` | gedeckt, Gewinn |
| Quellen | wie bisher in `thema.gd` | Wind, Sonne, Gas … überall gleich |

- **Schrift:** Barlow und Barlow Condensed (OFL, Lizenz dazulegen). Vier Größen bei Skalierung 1: 13, 15, 20, 28. Zwei Stärken. Zahlen mit fester Breite.
- **Abstände:** Vielfache von 4. **Rundung:** 6 außen, 3 innen, die leichte Rundung mag Leon. **Linien:** 1 px, Betonung 2 px.
- **Eine Ebene Kasten.** Nie Kästen in Kästen, gliedern mit Abstand und Linie. Keine farbigen Balken an der Kante, keine Pillen, keine Verläufe, kein Glas. Schatten nur unter schwebenden Fenstern.
- **Bewegung:** 0,1 bis 0,25 s, weich auslaufend. Zahlen laufen zum neuen Wert, Neues kommt von dort, wo es hingehört. In den Optionen abschaltbar.

## Größe
Grundlage ist 1920 × 1080 bei Skalierung 1. Bei 2560 × 1440 soll die Oberfläche etwa so viele Pixel haben wie bei 1080p plus 15 %, nicht das 1,6-Fache wie jetzt (`canvas_items` mit 1600 × 900). Skalierung über `content_scale_factor`: automatisch nach Auflösung, in den Optionen 70 bis 150 %.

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
