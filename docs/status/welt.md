# Status: welt

**Bereit zum Einbauen:** nein

## Fertig
- Schritt 1 (Land und Kamera): Gelände als ein Mesh aus `hoehe`, Farben nach Feldart, Wasser mit Ufersaum, Fluss. Fremde Felder liegen blass im Dunst mit weichem Rand. Kamera mit WASD oder Pfeiltasten, Ziehen, Mausrad zum Mauszeiger.
- Schritt 2 (Orte, Häuser, Bäume, Leitungen): alle Modelle eingebaut, Dörfer und Städte aus Häusern, die mit dem Bedarf wachsen. Bäume weichen Bauten und Trassen. Leitungen mit durchhängenden Seilen und Lichtpunkten in Flussrichtung, orange ab 80 %, rot ab 97 %.
- Schritt 3 (Licht und Wetter): Tageslauf, vier Jahreszeiten, Fenster leuchten nur mit Strom, Rotoren nach Wind, Wolken, Schnee, Sturm mit Regen und umgestürzten Masten.
- Schritt 4 (Bauen): Leiste unten mit Bild und Preis aller Bauwerke, Vorschau am Raster (eine Fläche je Rasterpunkt, Farbe nach Wind oder Sonne), Leitungen von Ort zu Ort ziehen mit Kosten, Bauzeit und Grund, `Q` wechselt die Spannung. Auswahltafel links zum Verbinden, Reparieren, Abreißen, Freischalten. Geprüft: Zwei Klicks nach der Wahl eines Bauwerks ergeben genau ein Bauwerk, 0 doppelte Rasterflächen.
- Echte Regeln (`agent/regeln`) und Modelle (`agent/modelle`) eingebaut, der Regeln-Ersatz ist gelöscht.

## Offen
- Schritte 5 bis 12

## Selbst entschieden
- Das Gelände wird einmal beim Start in mehreren Threads berechnet und als Gitter gehalten. Die Welt fragt die Höhe danach aus dem Gitter ab.
- `welt/probe.gd` bedient das Spiel über `--tu="kamera 0 0 80;warte 1;bild a.png;ende"`. So entstehen die Bilder und Bedienprüfungen.
- Schrift: Figtree (OFL), Quelle in `spiel/ui/schrift/LIZENZEN.md`.

## Wünsche an andere
- Modelle: In `SEILPUNKTE` die Werte bitte als `PackedVector3Array([...])` schreiben. Als einfache Klammern bleiben es je nach Ladeweg gewöhnliche Arrays, und typisierter Zugriff liest dann falschen Speicher. Die Welt liest sie vorerst Punkt für Punkt aus.

## Nicht getestet
- Andere Grafikkarten als die in diesem Rechner, Linux, Compatibility-Renderer
