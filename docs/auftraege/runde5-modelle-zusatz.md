# Runde 5: Zusatzauftrag Modelle (Codex)

Branch `agent/modelle`. Alle sieben Punkte aus Runde 5 sind fertig und sehr gut geworden. Das hier ist Vorrat für die nächste Runde, niemand wartet darauf. Qualität geht vor Menge. Kein neues Bauwerk mit eigenen Spielregeln.

**Wichtig für alles:** Leon kämpft gerade um Übersicht auf der Karte. Umgebung bleibt ruhig und zurückhaltend in der Farbe, Bauwerke und Leitungen stehen im Vordergrund.

1. **Symbole `import` und `export` neu.** Sie sehen aus wie „Anmelden“ und „Abmelden“. Besser ein Strommast oder Netz mit einem Pfeil hinein und hinaus, bei 18 Pixeln noch zu unterscheiden.
2. **Dörfer, die man wiedererkennt.** Bisher haben alle denselben Kreis um die Kirche. Drei Grundrisse mit je acht Stufen: rund um den Platz (vorhanden), entlang einer Straße, am Ufer oder Hang. Dazu je Dorf ein eigenes Merkmal, zum Beispiel Mühle, Wasserturm, Fachwerkscheune, Kapelle. `Modelle.dorfmodell(einwohner, form = 0)`, bestehende Aufrufe bleiben gültig.
3. **Städte in Stufen.** `kstadt`, `stadt`, `gstadt` wachsen sichtbar in je vier Stufen, mit eigenem Wahrzeichen und klarer Mitte. Anschlussplätze bleiben beim Wachsen gleich.
4. **Straßen und Schienen als Bausteine.** Die Fahrzeuge brauchen etwas, worauf sie fahren: gerade, Kurve, Abzweig, Kreuzung, Ende, Brücke über den Fluss, Bahnübergang. Schmal, folgt dem Gelände, als MultiMesh geeignet. Maße und Verbindungspunkte in der `README.md` beschreiben.
5. **Bilder für Ereignisse.** Sechs kleine Szenen aus deinen eigenen Modellen, gerendert als PNG mit 960 × 540 unter `spiel/modelle/szenen/`: `gaskrise`, `sturm`, `flaute`, `hitze`, `kaelte`, `notfall`. Ohne Text, Ränder dunkel auslaufend, passend zu Fenstern in `#393E43`. Sie sollen die Leitwarte weniger wie ein Web-Dashboard wirken lassen.
6. **Alter sichtbar machen.** Kraftwerke altern im Spiel, man sieht es nur nicht. Ein gemeinsames Material mit einem Wert von 0 (neu) bis 1 (alt): ausgeblichen, Rost, Flecken. Nach dem Modernisieren wieder frisch.
7. **Ruhige Landschaft**, nur wenn noch Zeit ist: Felder mit Furchen, Hecken, einzelne Höfe, Bootsstege. Gedämpft und sparsam.

Nach jedem Punkt auf der Karte und als kleines Bild ansehen, committen, pushen und in `docs/status/modelle.md` als bereit melden. Leistung im Blick behalten, das Spiel läuft bisher sehr flüssig.
