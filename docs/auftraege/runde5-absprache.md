# Runde 5: Gemeinsame Absprache

**Vorlage ist der anklickbare Entwurf `docs/entwuerfe/K-strom/index.html`** (im Browser öffnen, Bilder daneben). Leon hat ihn abgenommen: „Setzt das jetzt so um.“ Er zeigt Verhalten, Aufbau und Wortwahl. Zahlen darin sind Beispiele.

Ziel: Man versteht auf einen Blick, woher der Strom kommt, wohin er geht und was ein neuer Kunde auslöst. Alles gilt nur für Regelwerk 2, alte Spielstände laden weiter. Namen und Felder gelten genau so.

## Begriffe, überall gleich
| Begriff | Bedeutung |
|---|---|
| **Quellen / Abnehmer** | Woher Strom gerade kommt, wohin er geht. Beide Seiten sind immer gleich groß. |
| **Eigener Strom, bei jedem Wetter** | Was eigene Kraftwerke ohne Wind und Sonne dauerhaft liefern können, solange nichts ausfällt. |
| **Mit Import** | Derselbe Wert plus Netzanschluss. |
| **Reserve** | „Mit Import“ minus höchster Verbrauch an einem Wintertag ohne Wind und Sonne. |
| **Import / Export** | Nie „Zukauf“, „gekauft“ oder „verkauft“. |
| **Abgeregelt** | Strom, der erzeugt werden könnte, aber nirgends hinkann. |
| **Netzanschluss** | Leitung ins Landesnetz. |

## Die sechs Tage
Jahreszeit `so` oder `wi`, Wetter `a` (kein Wind, keine Sonne), `b` (normal), `c` (viel Wind und Sonne). Schlüssel `soa` bis `wic`.
- `Regeln.typtage(s, mit = {}) -> Dictionary`: je Schlüssel `{status, last, quellen, import, export, laden, abgeregelt, fehlt}`. `status` ist `genug`, `import` oder `fehlt`, Reihen haben 24 Werte in MW, `quellen` ist nach Art getrennt. `mit` = `{"ort": id}` rechnet einen noch nicht angeschlossenen Kunden dazu, `{"bau": k}` ein Kraftwerk.
- `Regeln.reserve(s, mit = {}) -> Dictionary`: `{eigen, import_max, export_max, verbrauch_max, reserve}`
- `Regeln.anschlussvorschau(s, ort_id) -> Dictionary`: `{reserve: [vorher, nachher], import_mwh: [vorher, nachher], ohne_strom: [stunden], ergebnis: [vorher, nachher], kosten}`

## Was gerade passiert
- `Regeln.strom_jetzt(s, h) -> Dictionary`: `{quellen: [{art, mw, orte: [{id, mw, hoechst}]}], abnehmer: [{gruppe, mw, orte}], import, export, laden, fehlt, abgeregelt, preis_import, preis_export}`. `gruppe` ist `staedte`, `industrie`, `speicher` oder `export`. Summe Quellen plus `fehlt` = Summe Abnehmer, immer.
- `Regeln.aussenhandel(s) -> Array`: je Jahr `{jahr, import_mwh, export_mwh, kosten, erloes}`

## Netzanschluss und Handel
- Bauwerk `netz` mit Stufen `netz`, `netz_m`, `netz_g`, steht von Anfang an im Startfeld.
- `Regeln.netzanschluss(s) -> Dictionary`: `{import_max, export_max, wege: [{id, name, import, export}], ausbau: {moeglich, grund, kosten, import, export}}`
- `Regeln.importvertraege(s)` und `Regeln.schliesse_importvertrag(s, id)`
- `Regeln.setze_abregelung(s, ort_id, rang)` mit `rang` = `"zuerst"`, `"normal"` oder `"zuletzt"`, Feld `o.abregeln`

## Orte
- `Regeln.ortsdaten(s, ort_id) -> Dictionary`, für alle gleich aufgebaut: `{groesse, groesse_art, kurve, jetzt, spitze, spitze_stunde, mwh_monat}`. `groesse_art` ist `einwohner` oder `beschaeftigte`.
- Kunden zusätzlich `{preis, zahlt}`, Kraftwerke `{hoechst, kosten_mwh: {brennstoff, co2, betrieb, summe}}`. **Kraftwerke haben keine Einnahmen.**

## Notfall und Ereignisse
- `s.notfall`: `{ursache, fehlt_mw, von, bis, orte}` oder `null`. `Regeln.notfall_optionen(s)` und `Regeln.notfall_entscheide(s, wahl, orte = [])` mit `wahl` = `"notstrom"` oder `"abschalten"`
- `Regeln.ereignisinfo(s, id) -> Dictionary`: `{wirkung_monat, dauer, ursachen: [...], massnahmen: [...]}`

## Modelle
`netz`, `netz_m`, `netz_g`, `notstrom`, `molkerei`, `baeckerei`, `tischlerei`, `papier`, `moebel`, `fahrrad`. Anfragen bekommen ein Feld `modell`, damit eine Molkerei nicht wie ein Kühlhaus aussieht.
