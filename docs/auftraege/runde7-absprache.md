# Runde 7: Gemeinsame Absprache

**Ziel: eine Demo, die Leon zwei Freunden geben kann.** Sie kennen das Spiel nicht und bekommen keine Erklärung. Dafür braucht es eine Einführung, die im richtigen Moment kommt, eine größere Karte und Rohstoffe, die eine Rolle spielen. 💡 ist ein Vorschlag von Claude. Alte Spielstände müssen nicht laden.

Alle drei Branches zuerst auf denselben Stand bringen: `agent/regeln` merged `origin/agent/welt`, `agent/welt` merged danach `origin/agent/regeln`. Antigravitys Ordner enthielt nach Runde 6 neue Regeln mit alter Oberfläche. Leon hat ihn gestartet und hing im Tutorial fest. **Am Ende der Runde muss jeder Branch für sich spielbar sein.**

## Karte „Nordland“
Neue Datei `nordland12.json`, zwölf zusammenhängende Gebiete aus `nordland.json`: `alt, aue, marsch, west, huegel, hafen, see, kohle, stadt, becken, hoch, bucht` mit ihren Orten und Wasserstellen. Dazu `vorkommen_nordland12.json`. Im Menü wählbar neben Buchtal. Buchtal ist die kurze Partie, Nordland die lange. Die Einführung läuft auf beiden, Altdorf mit Kraftwerk, Mühlbach und Sägewerk ist gleich.

## Aiden: zwei Wege
`docs/texte/begleiter.json` ist neu geschrieben und neu aufgebaut, Format in `docs/texte/LIESMICH.md`.
- `einfuehrung`: 15 feste Schritte bis zum ersten Windpark.
- `themen`: 54 Themen, unabhängig voneinander. Ausgelöst **durch das Spiel oder weil jemand selbst darauf klickt**, je nachdem, was zuerst kommt.

Bisher war alles eine Kette. In Leons Partie kam die Erklärung zur ersten Anfrage deshalb erst in Monat 37, nach vier Betrieben.

## Brennstoff und Lager
Leon will **keine Strecken**: niemand zieht Straßen, Schienen oder Rohre. Es geht darum, ob genug da ist, woher es kommt und welches Lager wen beliefert. Wer nur auf Erneuerbare setzt, hat damit nichts zu tun.

**Lager sind Bauwerke** `lager_k` (Kohle), `lager_g` (Gas), `lager_o` (Öl), je in drei Größen (`_m`, `_g`). Das kleine gibt es von Anfang an, `lager_sk` schaltet die größeren frei. Ein Kohlelager führt entweder Stein- oder Braunkohle.

Im Spielstand am Ort: `{roh, stand, ziele: [kraftwerk_id], bezug: [{art, id, anteil}], fuellen: {ziel: 0.9, ab: 4, bis: 10}}`
- `ziele`: welche Kraftwerke es beliefert, Reihenfolge ist Vorrang. Ohne Zuordnung nimmt es von selbst die nächsten in Reichweite. Ein Kraftwerk darf mehrere Lager haben.
- `bezug`: `foerderung` (eigene Anlage), `vertrag` (Lieferant) oder `tagespreis`.
- `fuellen`: Zielstand und Monate, in denen eingekauft wird.
- Entfernung kostet, bis zur Reichweite von etwa 60 km. Nur Geld, kein Weg auf der Karte.

**Ohne Lager** kauft ein Kraftwerk direkt zum Tagespreis mit Aufschlag, es hat nur einen kleinen Handvorrat. Darum bleibt der Anfang so einfach wie bisher. Bei Krise oder Lieferausfall ist direkter Einkauf begrenzt.

**Preise** schwanken übers Jahr, Gas im Sommer günstig, im Winter teuer. **Lieferanten** sind erfunden, zwei bis drei je Brennstoff, mit Preis, Menge und Zuverlässigkeit. Keine echten Länder oder Firmen. Ein Kohlehafen bringt mehr Menge und bessere Preise.

**Folge:** Ohne Brennstoff steht das Kraftwerk. Zur Reserve zählt es nur, soweit der Vorrat für einen Wintermonat reicht oder direkter Einkauf sicher möglich ist.

- `Regeln.lager(s) -> Array` `{id, name, roh, kap, stand, anteil, zugang, abgang, reicht_monate, leer_im, ziele: [{id, menge, km, weg_eur}], bezug, fuellen, reichweite}`
- `Regeln.setze_lager(s, id, {ziele, bezug, fuellen}) -> String`
- `Regeln.lager_vorschau(s, k, x, z) -> Dictionary` `{ziele, km, reicht_monate, spart_monat}` beim Bauen
- `Regeln.versorgung(s, kraftwerk_id) -> Dictionary` `{roh, lager: [id], bedarf, gedeckt, direkt, reicht_monate, grund}`
- `Regeln.vorrat_verlauf(s, roh, id = "") -> Dictionary` `{gewesen: [12], voraus: [12], kap, leer_im}`
- `Regeln.lieferanten(s, roh) -> Array` `{id, name, preis, menge_max, zuverlaessig, vertrag, grund}`, `Regeln.schliesse_liefervertrag(s, lieferant, roh, menge)`, `Regeln.kuendige_liefervertrag(s, id)`
- Ereignisse: `vorrat_knapp` (`lager, reicht_monate`), `lieferausfall` (`lieferant, roh, monate`), `kraftwerk_ohne_brennstoff` (`ort`)

## Testfassung
- Beim neuen Spiel wählbar: Karte, Schwierigkeit, **Einführung an oder aus**.
- 💡 `Regeln`/Menü schreiben ein **Spielprotokoll** in den Ordner der Spielstände: wann welcher Schritt und welches Thema kam und wie lange es offen war, Kasse, Ausfälle, gebaute Dinge je Jahr, Spieldauer, Fehler. Nur lokal, nichts wird verschickt, kein Name aus dem Rechner. Im Menü „Protokoll öffnen“, damit Freunde die Datei an Leon schicken können. Schalter in `ideen.json`.
- Die Windows-Datei aus `.github/workflows/windows.yml` muss allein starten, ohne Godot.
