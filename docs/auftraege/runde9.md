# Runde 9: Häfen am Wasser, alle Orte prüfen, drei Klänge

Ein Auftrag für Claude Code allein, letzte Runde vor der Demo für Leons Freunde. Aus Leons Probespiel vom 28.12.2026.

## 1. Häfen ans Wasser
Bild: `runde9/hafen.png`. Der Hafen steht mitten auf der Wiese, auf **beiden** Karten. Gemessen: Wasser beginnt 19 (Nordland) und 20 (Buchtal) Einheiten vom Mittelpunkt. Die Kaikante des Modells liegt aber 5,2 vor der Mitte.

- **Nordland:** `haf` in `nordland12.json` auf `x -78.125, z -87.5` setzen. Ausprobiert, der Hafen steht dort richtig herum an der Küste.
- **Buchtal:** `haf` in `buchtal2.json` an die Küste. `x 62.5, z -112.5` liegt am Wasser, aber zu nah am Rand des Gebiets: Der halbe Hafen verblasst im Dunst. Eine bessere Stelle suchen, zum Beispiel an der Westküste um `x 21, z -105`, mit genug Abstand zu Deichdorf und zur Flussmündung. Findet sich keine, den Dunst dort zurücknehmen.
- **Wasser unter den Kränen:** Der eingeebnete Bauplatz schüttet das Wasser vor der Kaimauer zu, der Container hängt über Erde. Vor der Kaikante bleibt Wasser. Dort soll ein Schiff anlegen können.
- **Zufahrt:** Die Straße endet sichtbar vor dem Hafentor, ebenso beim Stahlwerk auf Nordland. Straßen reichen immer bis an die Bodenplatte.
- Schiffe, Schiffshorn und Anschlusspunkte der Leitungen auf die neuen Stellen prüfen.

## 2. Kohlehafen
Selbst gebaute Kohlehäfen haben denselben Fehler. `ist_kueste` erlaubt jede Stelle, die im Umkreis von 10 Wasser hat, die Kaikante liegt aber nur etwa 4 vor der Mitte. Auf Nordland liegt an 57 von 113 erlaubten Stellen kein Wasser am Kai. Außerdem ist auf Buchtal das Flussufer erlaubt.
- Nur Stellen erlauben, an denen die Kaikante wirklich im Meer steht und das Land dahinter trocken ist. Beim Platzieren rückt der Hafen an die nächste passende Stelle der Küste, damit man nicht lange suchen muss.
- Vorschau und fertiges Bauwerk stehen gleich.

## 3. Alle Bauwerke prüfen
Ich habe alle Orte beider Karten angesehen. Außer den Häfen und den Zufahrten steht alles richtig. Damit das so bleibt:
- **Neue Prüfung** `tests/pruefe_orte.gd`, läuft in CI mit: für jeden Ort jeder spielbaren Karte Lage im richtigen Gebiet, nicht im Wasser, Abstand zu Nachbarn, Gefälle der Grundfläche, Häfen am Meer, Straße bis zum Tor (oder bewusst keine).
- **Jede baubare Art** einmal an fünf erlaubte Stellen setzen, auf beiden Karten, auch am Hang, am Ufer und am Rand eines Gebiets. Automatisch prüfen: nichts schwebt, nichts steckt im Boden, nichts steht im Wasser, was dort nicht hingehört. Dazu gehören alle Größen, Parks, Lager, Umspannwerke, Seewind, Tagebau, Bohrinsel und Wasserkraft.
- Von jeder Art ein Bild ansehen und Fehler beheben. Bilder nach `docs/bilder/godot/r9/`.

## 4. Klänge
Leon hat Varianten angehört und ausgewählt. Die Dateien liegen in `runde9/`, unverändert nach `spiel/modelle/ton/` übernehmen.

| Datei | Wann |
|---|---|
| `aiden.ogg` | ersetzt den alten Klang. Der helle Ton hat genervt |
| `leitung_an.ogg` | neue Leitung ist fertig und führt Strom, ebenso Solarpark, Batterie, Umspannwerk |
| `kraftwerk_an.ogg` | neues Kraftwerk mit Turbine ist fertig: Gas, Kohle, Kernkraft, Biogas, Erdwärme, Wasser, Wind, Pumpspeicher |
| `fertig.ogg` | bleibt für alles andere, was fertig wird |

- Bekommt durch die Leitung ein Ort zum ersten Mal Strom, kommt erst `leitung_an`, gut eine Sekunde später `strom_an`.
- Werden im selben Monat mehrere Dinge fertig, klingt nur das wichtigste: Kraftwerk vor Leitung vor allem anderen.
- Aiden klingt nur, wenn ein neuer Hinweis erscheint, nicht beim Weiterblättern. Kommt er direkt nach einem Klick zum Bauen, klingt nur das Bauen.
- Herkunft in `LIZENZEN.md`: alle drei selbst berechnet mit `runde9/klaenge.py`.

## 5. Zum Schluss
Versionsnummer auf „Demo 0.8“, damit man die Protokolle unterscheiden kann. Ein neues Spiel auf Nordland bis zum Hafen spielen. Alle Prüfungen und der Windows-Bau müssen grün sein.
