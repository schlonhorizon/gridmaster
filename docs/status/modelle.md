# Status der Modelle

**Bereit zum Einbauen:** ja, ab dem Commit `modelle: Alle 54 Modelle als schlichte Fassung bereitstellen` auf `agent/modelle`.

## Fertig

- Schritt 1. Alle 26 Orte und 28 Einzelmeshes, Palette, Baukasten und gemeinsame Meshes mit flachen Normalen. Alle sechs Masten und Portale haben Seilpunkte.
- Godot 4.8 stable. Import und Projektstart mit fünf Frames erfolgreich. Eine erste Laufzeitprobe erzeugte alle 54 Modelle, prüfte die Bodenkontakte und ermittelte die Radien einschließlich der Rotorkreise. Die Grundflächen passen zu den Vorgaben aus `regeln.js`.

## Offen

- Galerie mit Tag und Nacht, Ausarbeitung und Bildkontrolle je Gruppe, Symbole, dauerhaftes Prüfskript, Zusatzvarianten und Verkehr.

## Selbst entschieden

- `Modelle.arten()` umfasst beide Listen. `ORTE` und `NETZE` sind getrennt verfügbar. Fremde Parks akzeptieren zusätzlich `pw` und `ps`. Unbekannte Schlüssel liefern `null`.
- Die Haus- und Gewerbevarianten sind mit `erzeuge(art, saat)` auf vier je Schlüssel begrenzt. `netz(art)` liefert das gemeinsame Hauptmesh mit Saat 0.
- Die Seilpunkte folgen der Reihenfolge des Prototyps. Für Portale sind sie bereits auf 80 % Breite und die jeweilige Anschlusshöhe gesetzt. Plattformen bleiben innerhalb der Radien, auch an den Ecken.
- `Koerper` und Rotoren teilen ihr Material. `Licht*` und `Ladung*` besitzen je Instanz ein eigenes `material_override`. Für Nachtfenster im Weltsystem das Material am Knoten überschreiben.

## Wünsche an andere

- Keine Änderung am Vertrag nötig. Der Bereich Welt kann den schlichten Stand bereits einbauen.

## Nicht getestet

- Zusammenspiel mit der fertigen Welt, Fenster bei Nacht und bei Stromausfall, Sichtprüfung und Export.
