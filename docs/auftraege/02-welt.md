# Auftrag: Welt und Oberfläche

Branch `agent/welt`. Du baust das spielbare Spiel: Landschaft, Kamera, Bauen, Leitungen, Oberfläche, Netzplan. Bei dir läuft alles zusammen.

**Vorlage:** Web-Prototyp (`referenz/web-prototyp/src/`, Bilder in `docs/bilder/`). **Ziel:** Abschnitt „Erste Godot-Version“ in `docs/KONZEPT.md`. **Vertrag:** `docs/SCHNITTSTELLEN.md`.

## Ohne die anderen anfangen
Solange `Regeln` fehlt, arbeitest du mit `welt/regeln_ersatz.gd`: Es lädt `stand_77_m30.json` und `rechnung_77_m30.json` und beantwortet damit dieselben Funktionen. Gelände (`hoehe`, `feld_bei` …) überträgst du dafür vorläufig aus `regeln.js`. Alle Aufrufe laufen über eine einzige Stelle (`welt/spiel.gd`), damit das Umschalten auf die echten Regeln eine Zeile ist. Modelle fehlen anfangs: Quader in passender Größe und Farbe.

Schau zu Beginn jedes Schritts mit `git fetch` in `docs/status/` der anderen Branches. Steht dort „bereit“, merge sie in deinen Branch und schalte um. `welt/start.gd` ist ein Platzhalter, ersetze ihn.

## Schritte
1. **Land und Kamera.** Gelände als Mesh aus `hoehe`, Farben nach Feldart, Wasser, Fluss. Nicht gekaufte Felder blass im Dunst mit weichem Rand. Kamera mit WASD, Ziehen, Mausrad zum Mauszeiger hin, weich gefedert.
2. **Orte, Häuser, Bäume, Leitungen** aus dem Prüfstand. Bäume und Häuser mit `MultiMesh`, Bäume weichen Bauten und Trassen. Leitungen mit durchhängenden Seilen, Masten je Spannung, wandernde Lichtpunkte in Flussrichtung, Farbe nach Auslastung.
3. **Licht und Wetter.** Tag und Nacht, vier Jahreszeiten, Fenster leuchten nur mit Strom, Rotoren nach Wind, Sturm mit umgestürzten Masten.
4. **Bauen.** Baumenü unten, Vorschau am Raster mit Farbe nach Eignung (Wind, Sonne), Leitung von Ort zu Ort ziehen mit Kosten und Grund, falls es nicht geht. Ein Klick baut genau ein Bauwerk. Das Raster darf sich nicht überlappen: eine Fläche je Rasterpunkt.
5. **Zeit und Spielstand.** Pause und drei Geschwindigkeiten, Monatswechsel, Sturm um 16 Uhr, Speichern und Laden in `user://`, neues Spiel. Regelrechnung in einem eigenen Thread, damit nichts ruckelt.
6. **Bilanz oben** mit Vorschau beim Überfahren.
7. **Nachrichten** in drei Arten, Entscheidungsfenster mit Fahnen in der Welt.
8. **Auswahlrad** mit kurzer Animation.
9. **Netzplan** auf `N` mit Kamerafahrt, frei zoombar, mit Legende.
10. **Firma** und ein schlichtes Klemmbrett (Geld, Kraftwerke mit Merit Order, Netz, Kunden).
11. **Einführung** für die ersten Schritte auf `buchtal`.
12. **Tempo messen.** Bildrate und Zeichenaufrufe mit `stand_77_m50` notieren, größte Bremsen beheben.

Nach jedem Schritt muss das Projekt starten und spielbar bleiben. Lieber Schritte 1 bis 7 gut als alle halb.

## Prüfen
Mit Grafikkarte: Projekt starten, Bilder über einen Startparameter speichern (`-- --bild=<datei> --stand=<json>`) und ansehen. Ohne Grafikkarte unter Linux: `xvfb-run godot --rendering-driver opengl3`. Bilder der fertigen Schritte nach `docs/bilder/godot/`, dafür darfst du den Ordner anlegen.

## Aussehen
Warm, freundlich, ruhig. Oberfläche mit klaren Leisten und Flächen, gute Typografie, kleine Rundungen (höchstens 6 px), keine Verläufe und keine Glas-Effekte. Schrift: Figtree oder eine ähnliche mit OFL-Lizenz, Lizenzdatei dazulegen.
