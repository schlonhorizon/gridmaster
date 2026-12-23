# Runde 3: Modelle (Codex)

Branch `agent/modelle`. Ersetzt den Auftrag aus Runde 2, der noch nicht begonnen war. Leon wartet auf die Bilder: „Die Größen könnten schöner sein, dafür fehlen noch die Grafiken.“ Lies `docs/auftraege/runde3-absprache.md`, dort stehen alle Schlüssel.

Merge zuerst `origin/main`. Den Spielstand aus `origin/agent/regeln` nur, wenn Leon es dir im Startprompt erlaubt. Sieh dir an, wie das Spiel jetzt aussieht (`docs/entwuerfe/`, `docs/bilder/godot/`).

1. **Kraftwerksgrößen:** `wind_m`, `wind_g`, `solar_m`, `solar_g`, `wasser_m`, `wasser_g`, `gas_m`, `gas_g`, `bat_m`, `bat_g`, `kohle_g`, `braun_g`, `atom_g`, `off_g`. Größer heißt anders, nicht nur skaliert: eigene Umrisse, andere Gebäude. Auf der Karte und als 76 Pixel kleines Bild sofort zu unterscheiden. Gleiche Ausrichtung, gleicher Mittelpunkt, weil man am selben Platz ausbaut, dazu eine Umbau-Stufe. In `Modelle.ORTE` eintragen, dann benutzt das Spiel sie von selbst.
2. **Leitungen:** `leitung_20`, `leitung_110`, `leitung_380` als hübsche Musterstücke fürs Baumenü. Umgestürzte Masten und liegende Seile (`mast_liegt_mv`, `mast_liegt_hv`, `mast_liegt_ehv`, `seil_liegt`), von weit oben erkennbar. Bisher verschwinden kaputte Leitungen einfach.
3. **Neue Bauwerke:** `bio`, `geo`, `oel`, `psw`, `tagebau`, `bergwerk`, `gasfeld`, `bohrinsel`, `kohlehafen`, `lager_k`, `lager_g`. Mit Bewegung, wo es passt (Förderrad, Bagger, Kran, Flamme).
4. **`bauplatz`:** freundliche Markierung für einen neuen Bauplatz statt der roten Fahne mit Blitz, zum Beispiel abgesteckter Platz mit Schild.
5. **Anschlusspunkte:** Jedes Modell sagt, wo Leitungen ankommen dürfen (`anschluesse`, mindestens sechs rund um die wirkliche Grundfläche). Dörfer und Städte je Wachstumsstufe. Bisher stehen Portale in Häusern (`docs/bilder/feedback/runde3/`).
6. **Hauptmenü:** Schriftzug „Gridmaster“ und ein farbiges Kartenbild von Buchtal (das jetzige ist grau).
7. **Leben auf der Karte:** Kleine Fahrzeuge, Schiffe, Kohlezug, Abzeichen für Meilensteine, Bilder für große Anfragen.

Einheitlich ausleuchten. Jedes Modell auf der Karte und als kleines Bild ansehen. Nach jedem Punkt committen, pushen, Status aktualisieren und fertige Schlüssel als bereit melden.
