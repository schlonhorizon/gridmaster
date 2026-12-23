# Runde 4: Modelle (Codex)

Branch `agent/modelle`. Dieser Auftrag ersetzt Runde 3 und enthält alles, was dort noch offen war. Deine angefangene Geothermie zuerst fertig machen, committen und pushen. Namen stehen in `docs/auftraege/runde4-absprache.md`, Bilder von Leon in `docs/bilder/feedback/runde4/`.

**Warum die Reihenfolge neu ist:** Bei Leon stehen neben jedem Umspannwerk mehrere Portale herum, an denen Leitungen enden, ohne wirklich angeschlossen zu sein. Dadurch sieht man nicht mehr, was wohin geht. Claude Code wartet auf Punkt 1 und 2.

1. **Echte Anschlüsse.** `anschlussplaetze()` für alle Bauwerke, Dörfer und Städte je Wachstumsstufe. Dazu `anschluss_mv`, `anschluss_hv`, `anschluss_ehv`: klein, zeigt klar „hier kommt der Strom an“. Bei Kraftwerken gehört er sichtbar zum Generatorhaus, bei Fabriken zu einem Trafohäuschen.
2. **Umspannwerke und Schaltpunkt mit Feldern.** Die Seile enden an Trägern und Isolatoren im Umspannwerk selbst. Je Seite mindestens vier Felder, links und rechts getrennt nach Spannung, das Ganze so klein wie möglich, weil der Platz knapp ist. `felder()` mit genauen Seilpunkten.
3. **Gemeinsame Masten:** `mast_doppel_mv`, `mast_doppel_hv`, `mast_misch`, `mast_doppel_ehv`, dazu `mast_abzweig_mv` und `mast_abzweig_hv`. Schlank, gut zu unterscheiden, eine Familie mit den vorhandenen.
4. **Hafen:** Wasserseite nach +Z. Das eigene Wasserstück unter dem Schiff muss weg oder nahtlos ins Meer passen, bei Leon liegt das Schiff mitten auf der Wiese. Prüfe alle Modelle am Wasser.
5. **Rest der neuen Bauwerke:** `oel`, `psw`, `tagebau`, `bergwerk`, `gasfeld`, `bohrinsel`, `kohlehafen`, `lager_k`, `lager_g`, mit Größen, wo vereinbart. Mit Bewegung, wo es passt.
6. **`bauplatz`:** abgesteckter Platz mit Schild, freundlich statt Alarm.
7. **Symbole:** `rohstoffe` (ein kleiner Berg mit Kohle oder Fässern, die Spitzhacke ist bei kleiner Größe nur ein Strich) und `auftrag` (Klemmbrett oder Zettel) als SVG wie die vorhandenen.
8. **Vier Wappen für Baufirmen:** `firma_1` bis `firma_4`, einfache Zeichen im Stil der Symbole. Namen und Eigenschaften stehen im Regelauftrag.
9. **Hauptmenü:** Schriftzug „Gridmaster“ und ein farbiges Kartenbild von Buchtal.
10. **Leben auf der Karte**, wenn noch Zeit ist: kleine Fahrzeuge, Schiffe, Kohlezug.

In `SEILPUNKTE` und `felder()` die Werte bitte als `PackedVector3Array([...])` schreiben. Jedes Modell auf der Karte und als kleines Bild kritisch ansehen, Umspannwerke auch mit sechs angeschlossenen Leitungen. Nach jedem Punkt committen, pushen und in `docs/status/modelle.md` als bereit melden.
