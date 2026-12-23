# Runde 4: Gemeinsame Absprache

Ziel der Runde: **Übersicht statt neuer Inhalte.** Leon mag Aussehen, Tempo, Baurad, Netzplan und Baumenü. Er verliert aber den Überblick: über Leitungen, Anfragen, Geld und Strom. Keine neuen Bauwerke außer denen, die in Runde 3 schon vereinbart sind.

Namen und Felder gelten genau so. Wer etwas noch nicht hat, benutzt eine Übergangslösung. Alles nur für Regelwerk 2, alte Spielstände laden weiter.

## Anschlüsse und Leitungen
**Jedes Bauwerk hat genau einen Anschluss.** Alle Leitungen dieses Orts enden dort, nicht mehr jede an ihrem eigenen Portal.
- `Modelle.anschlussplaetze(schluessel: String, stufe: int = 0) -> Array[Dictionary]`: vier bis sechs erlaubte Plätze am Rand der wirklichen Grundfläche, je `{ort: Vector3, richtung: Vector2}`. Die Welt wählt einen davon und bleibt dabei.
- Modelle `anschluss_mv`, `anschluss_hv`, `anschluss_ehv`: ein kompakter Anschlussmast, an dem Seile aus jeder Richtung ankommen, sichtbar mit dem Gebäude verbunden.
- Umspannwerke und Schaltpunkte haben stattdessen **Felder**: `Modelle.felder(schluessel) -> Array[Dictionary]`, je `{v: int, ort: Vector3, richtung: Vector2, seile: PackedVector3Array}`. `seile` sind die drei Punkte, an denen die Seile wirklich festgemacht sind. Oberspannung auf der einen Seite, Unterspannung auf der anderen, je mindestens vier Felder.
- `mast_doppel_mv`, `mast_doppel_hv`, `mast_misch` (oben 110 kV, unten 20 kV), `mast_doppel_ehv`, `mast_abzweig_mv`, `mast_abzweig_hv`. Seilpunkte in `SEILPUNKTE` wie bisher, bei Doppelmasten sechs Punkte, zuerst System 1, dann System 2.

**Abzweigen:** Eine Leitung darf an einer bestehenden gleicher Spannung beginnen oder enden.
- `Regeln.plane_abzweig(s, leitung_id, x, z, nach) -> Dictionary` (wie `plane_leitung`) und `Regeln.baue_abzweig(s, leitung_id, x, z, nach)`. Teilt die Leitung und setzt einen kleinen Knoten, Bauwerksart `abzw`.
- `Regeln.darf_umwandeln(s, ort_id, ziel)` und `Regeln.wandle_um(s, ort_id, ziel)`: Abzweig → Schaltpunkt → Umspannwerk am selben Platz, Leitungen bleiben dran.

**Wasserseite:** Modelle am Wasser (`hafen`, `kohlehafen`, `wasser*`) haben ihre Wasserseite in Richtung +Z. Die Welt dreht sie zum nächsten Wasser.

## Aufträge
- `Regeln.auftraege(s) -> Array[Dictionary]`: alles, was jemand vom Spieler will, in einer Form: `{id, art, ort, k, name, status, fortschritt, ziel, bis, belohnung, folge}`. `art` ist `anschluss`, `bauplatz` oder `wunsch`, `status` ist `neu`, `laeuft`, `geschafft` oder `verpasst`.
- `Regeln.nimm_an(s, id)`, `Regeln.lehne_ab(s, id)`

## Ökostrom zuteilen
- `Regeln.setze_tarif(s, ort_id, tarif)` mit `"normal"` oder `"gruen"`, Feld `o.tarif`
- `Regeln.gruenstrom(s) -> Dictionary`: `{erzeugt, vergeben, uebrig, orte: {id: {anteil, bekommt, braucht}}}` in MWh im Monat

## Geld und Strom
- `Regeln.geld_lage(s) -> Dictionary`: `{erwartet, schnitt_12, letzter, gruende: [{schluessel, betrag}]}`. `erwartet` ist der normale Monat bei heutigem Ausbau, `gruende` erklärt, warum der letzte Monat davon abwich.
- `Regeln.guv(s, monate) -> Dictionary`: `{einnahmen: [{schluessel, betrag}], ausgaben: [...], ergebnis}` für 1 oder 12 Monate
- `Regeln.vermoegen(s) -> Dictionary`: `{anlagen, kasse, schulden, eigenkapital}`
- `Regeln.spannweite(s) -> Dictionary`: `{erzeugung: {sicher, schnitt, hoechst}, verbrauch: {mindest, schnitt, hoechst}, orte: [{id, art, mindest, schnitt, hoechst}]}`
- `Regeln.wetterbericht(s)` gibt es schon

## Bezahlen und Baufirmen
- `Regeln.projektangebot(s, k, x, z) -> Dictionary`: `{moeglich, grund, eigenanteil, betrag, zins, laufzeit, rate, ertrag, deckung}`
- `Regeln.baue(…, {"bezahlen": "kasse" | "projekt"})`
- `Regeln.baufirmen(s)` liefert zusätzlich `{firma, wappen, spezialgebiet, staerken: [], schwaechen: [], ruf}`
