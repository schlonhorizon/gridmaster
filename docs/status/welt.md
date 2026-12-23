# Status: welt

**Bereit zum Einbauen:** nein

## Fertig
- Schritt 1 (Land und Kamera): Gelände als ein Mesh aus `hoehe`, Farben nach Feldart, Wasser mit Ufersaum, Fluss. Fremde Felder liegen blass im Dunst mit weichem Rand. Kamera mit WASD oder Pfeiltasten, Ziehen, Mausrad zum Mauszeiger.

## Offen
- Schritte 2 bis 12

## Selbst entschieden
- Das Gelände wird einmal beim Start in mehreren Threads berechnet und als Gitter gehalten. Die Welt fragt die Höhe danach aus dem Gitter ab.
- `welt/probe.gd` bedient das Spiel über `--tu="kamera 0 0 80;warte 1;bild a.png;ende"`. So entstehen die Bilder und Bedienprüfungen.
- Schrift: Figtree (OFL), Quelle in `spiel/ui/schrift/LIZENZEN.md`.

## Wünsche an andere

## Nicht getestet
- Andere Grafikkarten als die in diesem Rechner, Linux, Compatibility-Renderer
