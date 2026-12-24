# Runde 6: Gemeinsame Absprache

Grundlage ist Leons Partie bis Jahr 13. **Ziel der Runde: mehr Platz, ein Netz, das man versteht, weniger Klickerei, mehr Entscheidungen mit Folgen.** Namen und Felder gelten genau so. Was Leon entschieden hat, steht ohne Zeichen da. 💡 ist ein Vorschlag von Claude und muss abschaltbar sein.

**Alte Spielstände müssen nicht mehr laden.** Leon fängt immer neu an. Keine Umrechnung schreiben. Ältere Stände zeigen im Menü „Aus einer älteren Version“ und lassen sich nur löschen. Regelwerk 1 mit seinen Prüfdaten bleibt eingefroren.

## Was seine Partie gezeigt hat
- In 41 von 151 Monaten fehlte irgendwo Strom, in Jahr 9 in zehn von zwölf. Es gab nur elf Stürme. Das Notfallfenster kam jeden Monat neu, weil derselbe Engpass blieb.
- Reserve −31 MW und trotzdem über 1 Mio. € Gewinn im Monat. Mangel nervt, kostet aber kaum etwas.
- Selbst für einen kleinen Speicher waren in Altdorf nur 9 % der Fläche frei, an der Hafenküste 8 %, im Kesselrevier 14 %. Bei Anfragen gab es darum oft keine Auswahl.
- Kraftwerke fielen nach fünf bis sechs Jahren ohne sichtbare Warnung aus.
- Viele Leitungen lagen nur doppelt, um Ausfälle abzufangen. Das macht das Bild voll.

## Karte
- Neue Karte `buchtal2.json`, im Spiel „Buchtal“, Standard für neue Spiele. `R` = 50 statt 32, alle Koordinaten von Orten, Fluss und Vorkommen mal 1,5625. Die alte `buchtal.json` bleibt nur für Regelwerk 1. Eine Probe lief schon: `docs/bilder/feedback/runde6/probe-groessere-karte.jpg`.
- Reichweiten in Regelwerk 2: 20 kV 32 km, 110 kV 100 km, 380 kV 235 km. Baukosten und Verluste je km geteilt durch 1,5625, damit sich das Geld nicht verschiebt.
- Gebäude bleiben gleich groß, Masten werden etwa 30 % kleiner.

## Flächen: Wind, Solar, Wind auf See, Tagebau
Man markiert eine Fläche, sie hat **einen** Anschluss, gebaut wird nach und nach. Ersetzt `wind`, `solar`, `off` und ihre Stufen im Baumenü. Im Spielstand ein Ort mit `k` = `windpark`, `solarpark`, `seepark` oder `tagebau`:
`{zellen: [{id, x, z, st, alter}], anschluss: {x, z}, ...}`, `st` = `frei`, `bau`, `ok` oder `leer` (abgebaut).
- `Regeln.parkzellen(s, k, x, z, umkreis) -> Array` `{id, x, z, frei, grund, guete}`, Sechsecke mit 2,5 km Radius
- `Regeln.park_vorschau(s, k, ids) -> Dictionary` `{grund, pacht_monat, hoechst_mw, anlagen_max, mwh_jahr, kosten_je_anlage}`
- `Regeln.lege_park_an(s, k, ids) -> Dictionary`, `Regeln.erweitere_park(s, ort_id, ids) -> String`
- `Regeln.baue_anlagen(s, ort_id, anzahl) -> String`: nimmt von selbst die besten freien Zellen
Zellen müssen zusammenhängen. Fremde Leitungen dürfen darüberlaufen.

## Wasserkraft
Feste Stellen in der Karte: `"wasserstellen": [{id, x, z, winkel, groesse}]`, `groesse` = `wasser`, `wasser_m` oder `wasser_g`. `Regeln.wasserstellen(s) -> Array` ergänzt `{frei, hoechst_mw, kosten}`. Nur dort baubar, je Stelle ein Kraftwerk, die Größe gibt der Fluss vor.

## Leitungen
- `l.sys` = 1 oder 2 Stromkreise auf denselben Masten 💡. `Regeln.zweites_system(s, l) -> String` rüstet nach. Ein Sturm trifft höchstens einen, der andere läuft weiter.
- `l.kabel` = 1 für Erdkabel 💡: nur 20 kV, bis 15 km, etwa dreifacher Preis, sturmsicher.
- `Regeln.plane_leitung(s, a, b, wunsch, {sys, kabel})`, ebenso `baue_leitung`.
- `Regeln.entlastung(s, l) -> Array`: für eine volle Leitung `{art, text, kosten, nachher, a, b}`, höchstens drei wirklich durchgerechnete Vorschläge. `text` ist ein Textschlüssel mit Werten.
- `Regeln.netzansicht(s, art) -> Dictionary`: `{linien: {id: wert}, orte: {id: wert}, felder: {id: wert}}`, Werte 0 bis 1, Richtung bei `fluss` als Vorzeichen. `art` = `auslastung`, `winter`, `ausfall`, `fluss`, `bilanz`, `risiko`, `spannung`.

## Planungsmodus 💡
`s.plan = {bau: [{a, b, v, sys, kabel} oder {k, x, z}], abriss: [leitungs_id]}`
- `Regeln.plan_vorschau(s) -> Dictionary` `{kosten, monate, reserve: [vorher, nachher], grund}`, `Regeln.plan_starte(s) -> String`, `Regeln.plan_verwirf(s)`
- Gebaut wird nacheinander mit den vorhandenen Trupps. **Alte Leitungen verschwinden erst, wenn alles Neue läuft.**

## Vorsorge und Mangel
- `s.vorsorge = {notstrom: true, grenze: 200, reihenfolge: [ort_id]}`, `grenze` in Tsd. € je Monat. `Regeln.setze_vorsorge(s, werte)`. Danach wird gehandelt, ohne zu fragen.
- Das Notfallfenster kommt nur beim ersten Mal, wenn die Grenze nicht reicht oder ein Kunde sonst kündigt. Für dieselbe Ursache höchstens einmal im Jahr.
- `Regeln.mangel(s) -> Array`: `{ort, seit, ursache, leitung, folge, naechste_folge, in_monaten}`. Folgen, wenn es Monat für Monat fehlt: Kunde zahlt weniger, dann keine neuen Anfragen, dann Kündigung mit Vorwarnung.
- `Regeln.abschaltvertrag(s, ort_id, an)` 💡, `o.abschaltbar`: große Betriebe zahlen weniger und dürfen dafür mehrmals im Jahr ohne Strafe vom Netz.

## Leiste oben
`Regeln.strom_jetzt` bekommt `moeglich`: MW, die alle Quellen samt Import in dieser Stunde liefern könnten.

## Alter
`Regeln.altern(s) -> Array`: `{id, monate_rest, kosten, geplant}`, ab 24 Monate vorher. `Regeln.plane_modernisierung(s, ort_id, monat) -> String`.

## Gruppen
`s.gruppen = [{id, name, orte: [ort_id]}]`, `Regeln.setze_gruppen(s, liste)`. `Regeln.gruppenbild(s, ids, tag) -> Dictionary` `{last, quellen, fehlt}` mit je 24 Werten: Was können diese Kraftwerke für diese Orte leisten? `tag` wie bei `typtage`.

## Der Begleiter (Aiden)
Er heißt Aiden. **Der Name steht nur in `begleiter.json` unter `name`**, sonst heißt er in Code, Dateien und Schlüsseln `begleiter`.

Texte stehen fertig in `docs/texte/begleiter.json`, geschrieben von Claude, Leon überarbeitet sie später. **Nicht umschreiben, nichts dazuerfinden.** Fehlt ein Text, unter „Wünsche an andere“ eintragen.

**Es werden viele Schritte und Hinweise dazukommen.** Ablauf, Bedingungen, Seiten und Ziele kommen darum vollständig aus der Datei, wie in `docs/texte/LIESMICH.md` beschrieben. Ein neuer Eintrag darf keine Änderung am Code brauchen.

Bilder kommen aus `spiel/modelle/begleiter/`: `neutral`, `freut_sich`, `besorgt`, `erklaert`, `ueberrascht` als PNG, 512 × 576, durchsichtiger Hintergrund.
