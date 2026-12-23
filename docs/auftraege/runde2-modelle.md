# Runde 2: Feinschliff im Bild (Codex)

Branch `agent/modelle`. Die Modelle sind stark geworden. Heute Nacht hat Claude Code nach `docs/DESIGN.md` ein Design-System gebaut (`spiel/ui/stil/`) und die Oberfläche neu geordnet. Jetzt braucht es dein Auge. Merge zuerst `origin/main` und, falls `docs/status/welt.md` „Stil bereit: ja“ meldet, `origin/agent/welt`.

1. **Größen der Kraftwerke.** Modelle in klein, mittel, groß nach `spiel/regeln/REGELWERK2.md` (falls bereit). Größer heißt anders, nicht nur skaliert: mehr oder größere Anlagen, andere Gebäude, eigene Umrisse. Man muss auf der Karte und als 76 Pixel kleines Bild im Baumenü sofort sehen, welche Größe es ist. Kleine lassen sich am selben Platz zu mittleren und großen ausbauen, darum teilen sich die drei Größen Ausrichtung, Mittelpunkt und Anschluss für die Leitung, dazu je eine Umbau-Stufe. Alle Erzeugungsarten, auch Speicher und Umspannwerke.
2. **Stil prüfen.** Mach Bilder von jedem Bildschirm und vergleiche sie mit `docs/DESIGN.md` und dem Entwurf H. Beurteile wie ein Art Director: Was wirkt noch wie eine Vorlage? Schreib höchstens zehn konkrete Verbesserungen auf, die drei wichtigsten als fertiges Bild in `docs/bilder/stil/`. Die Struktur bleibt.
3. **Entscheidungsfenster:** Bilder für neue Anfragen (Stahlwerk, Rechenzentrum, Flughafen …), im Stil der Modelle.
4. **Bilder für das Baumenü** einheitlich ausleuchten, Symbole für alle Fähigkeiten im Skilltree, Abzeichen für Meilensteine.
5. **Hauptmenü:** Schriftzug „Gridmaster“ und Kartenbilder.
6. Dorf- und Stadtvarianten, kleine Fahrzeuge und Schiffe.

Änderungen an `spiel/ui/stil/` nur nach Leons Auswahl.
