# Design-System

Gilt für jede Oberfläche im Spiel. Ziel: Eine Änderung an einer Stelle wirkt überall, so wie CSS auf einer Webseite. In Godot heißt das `Theme`. Es gilt der Entwurf H „Kompakt“, von Leon am 2026-12-23 ausgewählt. Seit Runde 3 mit kälterem Grau, Umriss am Rand und getrennter Stromanzeige: Bilder `docs/entwuerfe/I-*.jpg`.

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
2. **Eine Form.** Die Leiste unten ist eine einzige gezeichnete Kontur, die sich um den gelben Sechseck-Knopf wölbt. Ein einfacher Umriss von 1,5 px sitzt genau auf der Kante. **Keine nach innen versetzte zweite Linie mehr**, das gilt für alle Flächen, Karten und Fenster. Form siehe Funktion `pfad()` im Quelltext. In Godot: `_draw()` mit Polygon und Linie, nicht aus mehreren `StyleBox` zusammengesetzt.
3. **Alles wächst aus dieser Form.** Nichts erscheint als loser Kasten daneben.

**Zustände der Leiste**
- **Ruhe:** links Netzplan, Karten, Entwicklung, rechts Leitwarte, Baustellen, Menü, in der Mitte „Bauen“. Freie Entwicklungspunkte sind ein gelber Punkt am Symbol.
- **Bauen:** Die Form wird breiter und höher. Unten stehen jetzt die Kategorien, darüber links und rechts vom Knopf je vier Bauwerke als Bild. Gesperrtes ist blass. Der Knopf bleibt an seinem Platz und heißt „Fertig“.
- **Bauwerk gewählt:** Nur der Flügel, in dem es liegt, wächst nach oben und zeigt Name, Preis, Größe (klein, mittel, groß) und eine Zeile Kennzahlen.
- **Mehr als acht Bauwerke** in einer Kategorie: blättern oder feiner unterteilen, die Leiste wird nicht größer.
- **Karten, Baustellen:** Der passende Flügel wächst nach oben. **Leitwarte, Entwicklung:** Die ganze Form wächst zu einem großen Bereich, gleiche Kontur, Seiten als Symbol-Reiter unten.
- Bewegung 0,2 bis 0,3 s, weich auslaufend, alle Maße laufen zusammen. Zurück geht es mit Esc oder Rechtsklick, eine Stufe je Druck.

**Oben links:** Geld mit Monatsergebnis, Stromreserve, freie Bautrupps, nur Symbol und Zahl. Erklärung beim Überfahren. **Oben rechts:** Datum, Uhrzeit, Tempo. Beide liegen bündig in der Ecke. **Oben Mitte:** Anfragen und Warnungen als runde Symbole mit Restzeit-Ring, frei auf der Welt. **Rechts unten am Rand:** Meldungen als schmale Laschen. Alle gleich groß (340 × 56 bei 1440p) mit Symbol, Titel und einer Zeile. Alle anklickbar: Klick klappt mehr Informationen und die Lösung auf. **Am Ort:** kleine Karte mit Zeiger auf das Objekt.

| Wert | Farbe |
|---|---|
| Fläche | `#393E43`, ein kühles, neutrales Grau. Nicht braun oder grün, aber auch kein Blau |
| Vertiefung, Auswahl | `#4A5056` |
| Kontur | `#7B838B` |
| Text, leiser Text | `#FFFFFF`, `#DDE1E5` |
| Strom (Hauptaktion, Auswahl) | `#FFC933`, Kante `#E0A413`, Text darauf `#243640` |
| Problem, Achtung, gut | `#FFAB99`, `#FFD36B`, `#B4ECC6` |

Es gibt nur diesen dunklen Farbsatz, keinen Umschalter. Leon will den Ton später vielleicht noch ändern: Die Fläche darf deshalb nur an einer Stelle stehen.

**Schrift:** Barlow (OFL, Lizenz dazulegen), drei Größen: 18 für Zahlen und Namen, 16 für Text, 14 für Nebensachen, dazu 19 im Knopf. **Rundung:** 18 außen, 12 innen, 0 am Bildschirmrand. **Symbole:** Bauwerke, Größen und Leitungen als Bild vom Modell, Menüs und Kategorien als Linien-Symbole. In der Spielleiste ohne Text. **In den großen Bereichen (Leitwarte, Entwicklung) steht der Name direkt beim Symbol**, dort will man lesen.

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

## Strom zeigen (Entwurf K, von Leon abgenommen)
Anklickbar: `docs/entwuerfe/K-strom/index.html`. Ersetzt die Leiste aus Entwurf J.
- **Oben, was gerade passiert. Im Fenster, was eine Entscheidung auslöst.** Die Leiste muss keine Entscheidung abnehmen.
- **Farben**, überall dieselben, im Balken, in Kurven, Fenstern und Legenden. Ersetzt `QUELLE` in `werte.gd`. Bild: `docs/entwuerfe/K-strom/farben.png`.

| Gruppe | Farben |
|---|---|
| Brennstoff | Kernkraft `#F29AC8`, Braunkohle `#9A6540`, Steinkohle `#858B93`, Gas `#F2954B`, Öl `#8F8B3E` |
| Erneuerbar | Wasser `#4FA3E8`, Biogas `#C3E05A`, Erdwärme `#E0BC94`, Wind `#7FE0D0`, Sonne `#FFD257` |
| Speicher | Batterie `#7CCB77`, Pumpspeicher `#3F9468` |
| Netz | Import `#B9A2FF`, Export `#9CC7A4`, ohne Strom `#FF7F73` |
| Abnehmer | Städte `#E9ECEF`, Industrie `#B9C1C9` |

- **Feste Reihenfolge** von links nach rechts und in Kurven von unten nach oben: Kernkraft, Braunkohle, Steinkohle, Wasser, Biogas, Erdwärme, Gas, Öl, Wind, Sonne, Batterie, Pumpspeicher, Import. Zwischen zwei Quellen eine feine dunkle Trennlinie. Nur zeigen, was gerade liefert.
- **Farbe steht nie allein:** Im Balken Name und Wert, wo Platz ist, sonst beim Überfahren. Einige Farben sind bei Rot-Grün-Schwäche schwer zu unterscheiden.
- **Einfarbig ist verlässlich, gestreift hängt vom Wetter ab.**
- **Zustände immer mit Zeichen und Wort:** Haken „Genug“, Pfeil „Mit Import“, Ausrufezeichen „Zu wenig“.
- **Feste Größen:** Kein Element ändert seine Breite, wenn sich Zahlen ändern.
- **Erklärungen** öffnen nach 0,3 s und bleiben stehen, wenn der Ring voll ist.

## Netzplan und Jonas (Entwurf L von Claude, noch nicht von Leon abgenommen)
Vorlage: `docs/entwuerfe/L-netz/`. Netzplan: Leiste rechts mit Ansicht und Legende, einklappbar, Mittelknopf „Fertig“. Klick auf einen Eintrag blendet ihn aus, Doppelklick zeigt nur ihn. Jonas: festes Fenster unten links, Bild, Name, Text, Seiten mit „Weiter“. Seine Texte sind persönlich und kommen nur aus `docs/texte/begleiter.json`. Alle anderen Texte im Spiel bleiben sachlich und knapp.

## Liste links (Entwurf J)
Am Bildrand: nächster Schritt, Aufträge, Probleme. Höchstens sechs Zeilen, einklappbar. Einzelheiten öffnen sich direkt daneben. Bild: `docs/entwuerfe/J-uebersicht.jpg`.

## Texte
Die Texte im Spiel klingen noch nach KI. Regeln:
- Beschriften, nicht erzählen. Kurze Hauptwörter, wie man sie aus anderen Aufbauspielen kennt.
- Keine ganzen Sätze, wo ein Wort und eine Zahl reichen. Keine Frage als Überschrift. Keine Bedienhinweise unter Überschriften, die gehören in den Tooltip.
- Kein bemühter Plauderton, keine Ermunterung, keine Wortspiele.
- Ein Begriff je Sache, überall derselbe.

| Jetzt | Besser |
|---|---|
| Im Dezember um 18 Uhr können dir 10,2 MW fehlen. | Dezember, 18 Uhr: 10,2 MW zu wenig |
| Das Jahr, Klick auf einen Monat zeigt einen Tag daraus | Jahresübersicht |
| Wer läuft um 0 Uhr? Das Billigste zuerst | Einsatzreihenfolge, 0 Uhr |
| Immer sicher / Im Schnitt mit Wetter | Gesichert / Durchschnitt |
| Schwerste Stunde | Spitzenlast |
| Speicher: Für den Abend / Nur im Notfall | Speicher: Abends entladen / Als Reserve |
| Zukauf, gekauft, verkauft | Import, Export |
| Passt, anschließen / Was hilft? | Leitung bauen, 140 Tsd. € |
| Import: Wenn billiger / Nur wenn nötig | Import: Wenn günstiger / Nur bei Mangel |
| Läuft, aber es kommt etwas auf dich zu. | Winterreserve zu klein |
| Leitung umgestürzt | bleibt so, kurz und klar |
