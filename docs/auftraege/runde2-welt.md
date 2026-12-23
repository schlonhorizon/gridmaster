# Runde 2: Welt und Oberfläche (Claude Code)

Branch `agent/welt`. Leon hat gespielt und ist von Welt, Leitungen, Rad, Einrasten und Nebel begeistert. Die Oberfläche findet er schlecht: zu groß, zu viel gleichzeitig, sieht nach KI-Baukasten aus. Heute Nacht wird daraus ein richtiges Spiel.

Lies zuerst `docs/DESIGN.md` und `docs/FEATURES.md`. Sieh dir `docs/bilder/feedback/` und die Entwürfe in `docs/entwuerfe/` an. Der Spielbildschirm soll so aussehen und sich so bewegen wie der Entwurf H „Kompakt“. Leg dein Ergebnis bei 2560 × 1440 daneben und gleiche ab. Für alles, was der Entwurf nicht zeigt (Leitwarte, Entwicklung, Netzplan, Fenster), entwirfst du zwei, drei Aufteilungen in derselben Sprache und hältst fest, warum du dich wofür entschieden hast. Du darfst von DESIGN.md abweichen, wenn etwas nachweislich besser ist, mit Begründung.

## 1. Design-System
`spiel/ui/stil/` nach `docs/DESIGN.md`: Werte, Theme mit Varianten, Bausteine, Schauszene, Prüfskript. Skalierung neu, bei 2560 × 1440 deutlich kleiner als jetzt. Früh pushen und in der Statusdatei „**Stil bereit: ja**“ melden, das Hauptmenü des anderen Agenten baut darauf auf.

## 2. Spielbildschirm neu ordnen
- Feste Plätze aus `docs/DESIGN.md`. Alles, was heute links oben erscheint, verschwindet dort.
- **Zentrale Leiste** genau nach DESIGN.md, Entwurf H: eine gezeichnete Form, die sich um den gelben Knopf wölbt und aus der alles herauswächst. Taste `B` oder Klick öffnet das Bauen. Das ist für Leon der wichtigste Punkt der ganzen Runde: Bau erst die Leiste mit allen Übergängen fertig, prüf sie mit einer Bildfolge während der Bewegung (alle 40 ms ein Bild), vergleiche sie bei 2560 × 1440 Pixel für Pixel mit dem Entwurf und mach erst dann weiter. Größe wählt man beim Bauen, ausbauen kann man später über die Ortskarte. Halte dich an die kleine Größe, im Zweifel weniger Text.
- **Stromreserve** ersetzt „Habe ich / Brauche ich“. Zum Fehler im alten Balken: `_zeig.skala` läuft langsam nach, der rote Teil wird aber sofort mit dem Zielwert gezeichnet, darum schießt er über den Rand. Achte bei jedem neuen Instrument darauf und zeichne nie außerhalb der eigenen Fläche.
- **Anfragen** oben Mitte als lebendige Symbole: Bild, Ring mit Restzeit, sanftes Pulsieren, kein Wort „wartet“. Neue Anfragen kommen erst groß in die Mitte. Kunden ohne Frist sind keine Entscheidung: Sie zeigen sich in der Welt mit einem Zeichen über dem Ort und zusammengefasst in einem Symbol.
- **Meldungen** alle unten rechts. Probleme bleiben, werden zusammengefasst und lassen sich dort lösen (Reparieren).
- **Ortskarte** neben dem angeklickten Objekt, weicht dem Bildschirmrand aus. Mehr Inhalt: kleine Tageskurve, was der Ort im Monat bringt oder kostet, Zustand, Auslastung. „Verbinden mit“ fällt weg, Leitungen zieht man.
- **Preise verständlich:** Statt nur „218 € je MWh“ steht da, was es bringt: „etwa 96 Tsd. € im Monat“, dazu eigene Kosten im Vergleich zum Durchschnitt.
- **Im Bau:** Das Symbol „Baustellen“ in der Leiste zeigt die Anzahl. Klick lässt den Flügel wachsen: Bild, Fortschrittsring, Restzeit, Reihenfolge änderbar, Klick fliegt hin. Keine Baustellen-Bilder oben links. In der Welt trägt jede Baustelle selbst einen kleinen Ring.
- **Einführung** zeigt auf die Stelle, um die es geht, mit Pfeil oder Hervorhebung.
- **Sturmwarnung** klein als Symbol mit Countdown. Klick zeigt die gefährdeten Leitungen auf der Karte und was man tun kann.
- **Entwicklungspunkte** als leuchtende Marke am Knopf „Entwicklung“, kein „Firma (1)“.

## 3. Netzplan
Zurück zur Darstellung der Webdemo. Vorbild `docs/bilder/netzplan.jpg`, Code in `referenz/web-prototyp/src/plan.js` (`planGrid`, `octo`, `drawPlan`):
- Orte rutschen auf ein Raster. Linien nur waagerecht, senkrecht oder 45 Grad, mit sauberen Knicken wie bei einem U-Bahn-Plan. Parallele liegen nebeneinander, keine Linie läuft durch fremde Orte.
- Ruhig: eigene Felder weiß, Rest hellgrau, Linien dunkel. Farbe nur bei Problemen: orange ab 80 %, rot wenn voll, rot gepunktet wenn umgestürzt.
- Kreise für Kunden, Rauten für Kraftwerke in ihrer Farbe, dunkle Quadrate für Umspannwerke, Sechsecke für Grenzleitungen. Gute Legende.
- Prozent nur ab 110 kV, ab 80 % oder beim Überfahren. Namen weichen einander aus.
- Eigener, frei zoombarer Modus, Leitungen ziehen geht weiter.
Vergleiche mit `stand_77_m50` direkt neben dem Vorbild, bis es mindestens so klar ist.

## 4. Leitwarte statt Klemmbrett
Komplett neu. Sie wächst aus der zentralen Leiste nach oben zu einem großen Bereich, die Seiten sind Reiter derselben Bauart. Kein eigenes Fenster. Nur Schriftgrößen und Linien aus dem System. Seiten:
- **Übersicht:** Dashboard mit den wichtigsten vier bis sechs Zahlen und zwei großen Graphen, beim Überfahren mit Werten, Klick führt zur passenden Seite. Beantwortet: Wie geht es mir? Was ist das nächste Problem?
- **Strom:** Jahr und Tag zum Durchklicken: gesichert, mit Wetter, Bedarf. Merit Order. Regeln für Speicher und Import.
- **Kraftwerke:** Tabelle, dazu je Kraftwerk eine Seite: Ertrag, Kosten, Auslastung, Alter, „modernisieren oder neu bauen?“
- **Netz:** Auslastung, wo es bei Ausfall dunkel wird, Knopf „auf der Karte zeigen“
- **Kunden:** gruppiert, was sie bringen, Versorgung
- **Geld:** Einnahmen und Ausgaben als Bild, Verlauf über Monate, Strompreise (Einkauf, Verkauf, eigene Kosten)
- **Finanzierung:** Kredite aufnehmen und verwalten
- **Baustellen**

## 5. Entwicklung statt Firma
Wächst wie die Leitwarte aus der Leiste. Der Skilltree als echter Baum mit Ästen, gezeichneten Verbindungen, Symbolen und Zuständen, in dem man ziehen und zoomen kann. Freischalten fühlt sich gut an (kurze Animation). Gesperrtes zeigt seine Bedingung. Meilensteine als eigene, schöne Reihe von Abzeichen. Bau ihn so, dass er mit den Daten aus Regelwerk 2 wächst.

„Leitwarte“ und „Entwicklung“ hat Leon bestätigt. Namen stehen nur in `texte.json`.

## 6. Bauraster und Kartenansichten
Das Raster zeichnet der Gelände-Shader mit einer Datentextur, statt eigener Platten. Dann verformt sich am Hang nichts und nichts überlappt. Windkarte und Sonnenkarte als Ansicht unter „Karten“, mit Legende. Nachts beim Bauen gut lesbar.

## 7. Einbauen, was die anderen liefern
Neueste Modelle (`agent/modelle`), Symbole aus `spiel/modelle/symbole/`, Baustelle in drei Stufen. Regelwerk 2, sobald `spiel/regeln/REGELWERK2.md` als bereit gemeldet ist: Größen der Kraftwerke (fehlt ein Modell, das vorhandene in Anzahl und Größe anpassen), Alterung, Finanzierung, neuer Skilltree, Sturmvorsorge. Hauptmenü aus `spiel/menue/`: Startszene umstellen, Welt mit gewählter Karte und Spielstand starten, zurück ins Menü.

## 8. Durchspielen
Eine lange Partie mit `probe.gd` und echten Mausklicks bis alle fünf Felder gekauft sind, mit Sturm, Anfragen, Wasserkraft, 380 kV, Wind auf See, Kernkraft, einmal absichtlich pleite. Fehler beheben und auflisten. Danach jedes Fenster bei 1280 × 720, 1920 × 1080 und 2560 × 1440 als Bild ansehen.

## 9. Eigene Ideen
Siehe `AGENTS.md`. Startpunkte: eine Zeitung zum Jahresende („Buchtaler Anzeiger“) mit Schlagzeilen aus dem, was wirklich passiert ist. Kleine Reaktionen in der Welt, wenn ein Ort Licht bekommt. Ein Fotomodus.

Prüfe vor jedem Schritt die Statusdateien der anderen. Nach jedem Schritt starten, Bilder ansehen, committen, pushen, Status aktualisieren. Lieber 1 bis 5 richtig gut als alles halb.
