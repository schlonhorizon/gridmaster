# Auftrag: Modelle und Symbole

Branch `agent/modelle`. Du baust alles, was in der Welt steht: Kraftwerke, Umspannwerke, Fabriken, Häuser, Masten, Bäume. Dazu die Symbole für die Oberfläche.

**Vertrag:** Abschnitt `Modelle` und `Symbole` in `docs/SCHNITTSTELLEN.md`. **Vorlage:** `BAU` in `referenz/web-prototyp/src/scene.js`, Bilder in `docs/bilder/`. Der Prototyp zeigt Inhalt und Größe, du darfst und sollst ihn deutlich übertreffen.

## Stil
- Low-Poly mit klaren Kanten und flacher Schattierung. Gemütlich wie ein liebevoll gebautes Diorama, nicht realistisch und nicht kindlich.
- Warme, leicht gedämpfte Farben aus **einer** gemeinsamen Palette (`spiel/modelle/palette.gd`). Dächer rot bis braun, Technik kühl grau, Akzente sparsam.
- Aus der Ferne sofort erkennbar: Die Kamera schaut meist aus 40 bis 120 Einheiten Abstand schräg von oben. Die Silhouette zählt mehr als kleine Details.
- Kleine Dinge, die Leben zeigen: Kohlehaufen, Zaun, Lieferwagen, Kran, Holzstapel. Nichts, was wie eine echte Marke aussieht.

## Technik
- Alles aus Code in GDScript (`SurfaceTool` oder `ArrayMesh`) mit Vertexfarben und einem gemeinsamen Material. Keine Downloads.
- Je Modell ein bis drei Meshes plus die besonderen Knoten. Richtwerte: Haus 150 Dreiecke, Baum 100, Mast 400, Kraftwerk 3.000, Kernkraftwerk 6.000.
- `saat` sorgt bei Fabriken und Häusern für kleine Unterschiede.
- Meshes einmal bauen und zwischenspeichern, nicht bei jedem Aufruf neu.

## Schritte
1. Palette, Baukasten (Quader, Dach, Zylinder, Kühlturm, Gittermast, Rohr) und `Modelle.erzeuge`/`netz` für **alle** Schlüssel, zuerst schlicht. Danach „Bereit zum Einbauen: ja“ in die Statusdatei, damit der Bereich Welt nicht wartet.
2. Galerie `spiel/modelle/galerie.tscn`: alle Modelle nebeneinander auf Wiese mit Beschriftung, Tag und Nacht umschaltbar, Bilder per Startparameter speicherbar.
3. Modelle ausarbeiten, in dieser Reihenfolge: Umspannwerke und Masten (die sieht man am häufigsten), Wind, Solar, Gas, Häuser und Kirche, Bäume und Felsen, Hafen, Stahlwerk, Kohle, Wasser, Speicher, Kernkraft, Wind auf See, übrige Kunden.
4. Nach jeder Gruppe Bilder aus schräger Sicht (etwa 40 Grad, 60 Einheiten Abstand) rendern, **ansehen**, verbessern. Bilder nach `docs/bilder/modelle/`.
5. Symbole.
6. Prüfskript `spiel/modelle/pruefe_modelle.gd`: Jeder Schlüssel vorhanden, steht auf dem Boden, bleibt im Radius, Dreieckszahl, besondere Knoten vorhanden.
7. Wenn Zeit bleibt: Baustelle in drei Stufen, Varianten für Dorf, Stadt und Bergdorf, kleine Fahrzeuge und Schiffe als `netz`.

Ohne Grafikkarte unter Linux rendern: `xvfb-run godot --rendering-driver opengl3`.
