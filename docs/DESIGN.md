# Design-System

Gilt für jede Oberfläche im Spiel. Ziel: Eine Änderung an einer Stelle wirkt überall, so wie CSS auf einer Webseite. In Godot heißt das `Theme`. Es gilt der Entwurf G „Aus einem Guss“, den Leon als Grundlage beschrieben hat.

## So ist es gebaut
`spiel/ui/stil/` ist die einzige Quelle:
- `werte.gd`: alle Farben, Schriftgrößen, Abstände, Rundungen, Zeiten als benannte Konstanten
- `stil.gd`: baut daraus **ein** `Theme` mit Varianten (`theme_type_variation`), zum Beispiel `KnopfHaupt`, `KnopfLeise`, `Zahl`, `Beschriftung`, `Fenster`, `Zeile`
- `bausteine/`: fertige Szenen: Knopf, Reiter, Fenster, Zeile, Tabelle, Kennzahl, Graph, Meldung, Fristsymbol, Ortskarte, Tooltip
- `schau.tscn`: zeigt alle Bausteine in allen Zuständen

Regeln, die ein Prüfskript `stil/pruefe_stil.gd` kontrolliert: Außerhalb von `stil/` keine Farbwerte, keine Schriftgrößen, keine `StyleBoxFlat.new()`. `thema.gd` wird darin aufgelöst.

## Der Entwurf: aus einem Guss
Bilder: `docs/entwuerfe/G-*.jpg`. Alle Maße, Farben und Zeiten stehen im Quelltext `docs/entwuerfe/Guss.dc.html` (gezeichnet in 2560 × 1440, die Zahlen im Spiel sind Beispiele). A bis F sind verworfen (`verworfen/`). Leons Gründe: Swiss Design passt nicht zum Spiel, einzelne schwebende Kästen wirken wie ein Mobile-Game und selbst gebastelt, dunkles Nachtblau ist zu harter Kontrast.

**Die wichtigste Regel: Alles wächst aus einer Fläche.** Nichts poppt irgendwo als eigener Kasten auf.

1. Unten in der Mitte liegt **eine** Leiste, direkt am Bildschirmrand, alles darin gleich hoch. In der Mitte der gelbe Knopf „Bauen“, er bewegt sich nie. Links und rechts davon Netzplan, Karten, Entwicklung und Leitwarte, Baustellen, Menü.
2. Klick auf „Bauen“: Die Einträge links und rechts wechseln weich zu den Kategorien, die Leiste wird breiter, darüber fährt die Ebene mit den Bauwerken aus derselben Fläche heraus.
3. Klick auf ein Bauwerk: Darüber wächst die nächste Ebene mit Größe (klein, mittel, groß) und Kennzahlen.
4. Jede Ebene ist etwas heller als die darunter. Der gewählte Eintrag hat die Farbe der Ebene, die aus ihm wächst, und geht ohne Kante in sie über, wie ein Karteireiter. So sieht man immer, was wozu gehört.
5. Das gilt für **alle** Einträge: „Karten“ und „Baustellen“ klappen eine Ebene auf, der Netzplan eine mit Legende und Umschaltern. „Entwicklung“ und „Leitwarte“ wachsen aus der Leiste zu einem großen Bereich, ihre Seiten sind Reiter derselben Bauart.
6. Zurück geht es in umgekehrter Reihenfolge, eine Ebene je Esc oder Rechtsklick.

In Godot: ein Container mit `clip_contents`, dessen Größe per Tween läuft (Breite und Höhe zusammen, 0,28 s, weich auslaufend), darin die Ebenen. Kein zweites Panel daneben. Ein Baustein `Leiste` mit Ebenen, den alle Menüs benutzen.

**Oben** genauso: eine durchgehende Leiste am Rand. In der Mitte wächst sie zu einer Ausbuchtung für Anfragen und Warnungen, breiter bei mehr Einträgen. **Unten rechts** eine Fläche für alle Meldungen, am Rand angedockt, getrennt durch feine Linien. Klick klappt die Meldung in derselben Fläche auf und zeigt, was man tun kann. **Am Ort** eine Karte mit Zeiger auf das Objekt, gleiche Fläche und Rundung.

| Wert | Schiefer (Standard) | Hell |
|---|---|---|
| Fläche, Ebene 1, Ebene 2 | `#486064`, `#546C70`, `#5F787C` | `#DDE5E1`, `#E9EFEC`, `#F7FAF8` |
| Text, leiser Text | `#FFFFFF`, `#F0F6F4` | `#21323A`, `#4B5D64` |
| Strom (Hauptaktion, Auswahl) | `#FFC933` mit Text `#21323A` | gleich |
| Problem, gut, Achtung | `#FFB4A4`, `#BDF0CD`, `#FFD56B` | `#B3301F`, `#1C6B45`, `#8A5A00` |

Beide Farbsätze baust du, umschaltbar in den Optionen. Das ist zugleich die Probe, ob das Design-System funktioniert: Ein Wechsel darf nur Werte ändern.

**Schrift:** Barlow (OFL, Lizenz dazulegen), drei Größen: 20 für Zahlen und Titel, 16 für Einträge, 14 für Nebensachen. Kein Condensed. **Rundung:** 14 an freien Ecken, 12 bei Reitern, 0 am Bildschirmrand. **Symbole:** Bauwerke immer als Bild vom Modell, Menüs und Kategorien als einfache Linien-Symbole.

Schau dir vor dem Bauen Bilder der Oberflächen von Anno 1800, Anno 117 und Cities: Skylines 2 an: Wie docken Baumenü und Zusatzinfos an? Nur zum Lernen, nichts übernehmen.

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
| oben links | Geld mit Monatsergebnis, Stromreserve, Bautrupps mit „Im Bau“ | 3 Instrumente |
| oben Mitte | Entscheidungen mit Frist, als Symbole | 5, danach „+3“ zum Aufklappen |
| oben rechts | Datum, Uhrzeit, Wetter, Zeitsteuerung | 1 |
| unten Mitte | zentrale Leiste: Netzplan, Karten, **Bauen**, Entwicklung, Leitwarte, Menü | 1 |
| unten rechts | alle Meldungen: Probleme zuerst und bleibend, Erledigtes läuft durch | 4 sichtbar, Rest zusammengefasst |
| am Objekt | Infos zum angeklickten Ort, Hinweise der Einführung | 1 |
| Mitte | nur Entscheidungsfenster (neue Anfrage), das Spiel hält an | 1 |
| aus der Leiste | Baumenü, Karten, Baustellen, Entwicklung, Leitwarte | 1 |

Gleiche Probleme werden zusammengefasst: „Leitung umgestürzt, 2 Orte ohne Strom“ statt drei Meldungen. Jeder Platz wird mit 0, 1, 5 und 15 Einträgen getestet. Nichts darf überlaufen oder sich überdecken.

## Stromreserve statt „Habe ich / Brauche ich“
Eine große Aussage: **„Reserve 4,2 MW“** in Grün oder **„Es fehlen 2,1 MW“** in Rot, gemessen an der härtesten Stunde des Jahres. Dazu ein kleines, ruhiges Instrument mit gesicherter Leistung und Spitze. Klick öffnet die Leitwarte mit dem Jahresbild (gesichert, mit Wetter, Bedarf). Beim Überfahren ändert sich oben nichts Großes: Die Folge steht direkt am Objekt, „danach fehlen 2,1 MW“.
