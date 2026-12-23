# Runde 5: Modelle (Codex)

Branch `agent/modelle`. Runde 4 war komplett, danke. Leon mag die Funken an kaputten Anschlüssen und die neuen Umspannwerke. Schlüssel in `docs/auftraege/runde5-absprache.md`.

1. **Netzanschluss** in drei Stufen: `netz`, `netz_m`, `netz_g`. Steht am Kartenrand und verbindet die Region mit dem Landesnetz. Klein beginnt er als schlichte Übergabestation mit einem Abgang nach außen, groß wird er zum Knoten mit mehreren Feldern. Auf einen Blick anders als Umspannwerk und Grenzleitung. `felder()` wie bei Umspannwerken, dazu ein Punkt für die Leitung nach draußen.
2. **Eigene Gebäude für die Industrie.** Molkerei, Großbäckerei und Kühlhaus sehen bisher gleich aus, Sägewerk und Tischlerei auch. Neu: `molkerei`, `baeckerei`, `tischlerei`, `papier`, `moebel`, `fahrrad`. Jede mit einem eigenen Merkmal, das man von weit oben erkennt. Gleiche Grundfläche wie bisher, Anschlussplätze dazu.
3. **`notstrom`:** Container mit Dieselaggregat, steht im Notfall neben einem Ort.
4. **Dunkel und hell:** Dörfer, Städte und Fabriken brauchen einen klaren Zustand ohne Strom, auch am Tag erkennbar.
5. **Symbole:** `import`, `export`, `reserve`, `abgeregelt`, `stadt`, `industrie`, `speicher`, `notfall` als SVG wie die vorhandenen, lesbar bei 18 Pixeln.
6. **Dörfer wachsen sichtbar:** Einwohner sind jetzt eine Zahl im Spiel. Mehr Zwischenstufen, damit man Wachstum bemerkt.
7. **Fahrzeuge** für die Karte abrunden, falls Claude Code etwas braucht: Blick in dessen Statusdatei.

Nach jedem Punkt auf der Karte und als kleines Bild ansehen, committen, pushen und in `docs/status/modelle.md` als bereit melden. Punkt 1 und 2 zuerst.
