# Runde 4: Regeln (Antigravity)

Branch `agent/regeln`. Ziel: Leon soll verstehen, was passiert. Namen und Felder stehen in `docs/auftraege/runde4-absprache.md`. Regelwerk 1 und Prüfdaten bleiben unverändert, alte Spielstände laden weiter. Claude Code wartet auf Abschnitt 1, 2 und 3, melde sie einzeln als bereit.

## 1. Geld darf nicht springen
**Leon:** „Ich mache 700.000 minus, dann 200.000 plus, dann 500.000 plus, dann 80.000 minus. Ich verstehe gar nicht, warum.“
**Ursache, nachgemessen:** Ein Monat besteht aus einem einzigen Wettertag, der mal 30 gerechnet wird. Gleiches Netz, 14 Monate ohne Zutun: Ergebnis zwischen +372 und −14 Tsd. €. Allein Brennstoff schwankt je nach Wind zwischen 201 und 748 Tsd. €, Entschädigungen springen von 0 auf 230 Tsd. €.
- Die Monatsrechnung mittelt über mehrere typische Tage des Monats (windig, normal, flau, passend zur Jahreszeit). Der gezeigte Tag zählt mit, aber nicht allein.
- Ausfälle kosten nur für die Zeit, die sie wirklich dauern, nicht einen ganzen Monat lang.
- **Ziel:** Ohne Umbau, Sturm oder Krise weicht kein Monat mehr als 20 % vom Mittel der umliegenden sechs Monate ab. Sommer und Winter dürfen sich unterscheiden. Als Prüfung einbauen, mit kleinem, mittlerem und großem Netz.
- `geld_lage`, `guv` und `vermoegen` nach Absprache. Jede Abweichung über 10 % hat mindestens einen genannten Grund.
- Achte auf die Rechenzeit, der Monatswechsel darf nicht ruckeln.

## 2. Weniger Anfragen, mehr Zeit, eine Liste
**Leon:** „Es kommen definitiv zu viele Anfragen, da kommt man überhaupt nicht hinterher.“
- Auf Normal höchstens eine neue Anfrage alle sechs Monate und nie mehr als drei offene. Orte, die durch ein neues Feld dazukommen, melden sich nacheinander statt alle auf einmal.
- Mehr Zeit: Bauplatz aussuchen 12 Monate, Anschluss 24 Monate, Wünsche 3 bis 5 Jahre je nach Größe.
- Ablehnen kostet nichts. Annehmen ist ein Versprechen, erst dann gibt es eine Folge, wenn man es bricht.
- Alles zusammen über `auftraege(s)`.
- Wünsche werden echte Aufträge mit guter Belohnung. Nur Ziele, die zum Stand des Spielers passen und erreichbar sind.

## 3. Ökostrom zuteilen
Altdorf wollte 55 % Ökostrom. Gerechnet wurde bisher der Anteil im ganzen Netz, das ergibt für einen Ort keinen Sinn. Vorbild ist die Wirklichkeit: Strom mischt sich im Netz, verkauft wird Ökostrom über **Herkunftsnachweise**, und jede erneuerbare MWh zählt nur einmal.
- Alles erneuerbar Erzeugte eines Monats kommt in einen Topf. Orte mit Tarif „Ökostrom“ werden zuerst daraus bedient, der Rest bekommt, was übrig ist.
- Reicht der Topf nicht, bekommen alle Ökostrom-Orte anteilig weniger, und der Spieler sieht das.
- Ökostrom-Kunden zahlen etwas mehr. Reicht der Anteil nicht, entfällt der Aufschlag und die Zufriedenheit sinkt.
- Der Wunsch „55 % Ökostrom“ gilt dann genau für Altdorf und wird über das Jahr gemittelt, nicht an einem Tag gemessen.

## 4. Leitungen aufräumen
- **Abzweigen** nach Absprache. So entsteht ein Netz mit Ästen statt eines Sterns, in dem jede Leitung am Umspannwerk beginnt.
- **Umwandeln:** Schaltpunkt oder Abzweig am selben Platz zum Umspannwerk ausbauen. Leon hatte mitten im Netz keinen Platz mehr für eins.
- Prüfe, ob Umspannwerke mit weniger Abstand auskommen.
- **Abreißen geht immer**, auch im Bau und auch, wenn schon Leitungen dranhängen. Im selben Monat gibt es das ganze Geld zurück, danach anteilig nach Baufortschritt.

## 5. Ruhigerer Anfang
**Leon:** „Es läuft schnell darauf hinaus, dass man super viel expandiert und irgendwie auch sau viel Geld hat.“
- Das erste Jahr spielt auf dem Startfeld: Altdorf, Mühlbach, Sägewerk, erster eigener Windpark, erste Anfrage. Das zweite Feld öffnet erst danach, die Bedingung ist für den Spieler sichtbar.
- Neue Felder danach mit Abstand, nicht mehrere in einem Jahr.
- Geldziele aus Runde 3 bleiben, mit der neuen Monatsrechnung neu prüfen.

## 6. Projektkredit, der seinen Namen verdient
Leon studiert Finance und hat recht: Bisher haftet ein beliebiges bestehendes Kraftwerk. Neu:
- Man nimmt ihn **beim Bauen eines Kraftwerks** auf und nur dafür. Eigenanteil etwa 25 bis 35 %.
- Wie viel die Bank gibt, hängt vom erwarteten Ertrag ab: Der Überschuss des Projekts muss die Rate mindestens etwa 1,3-mal decken. Wasser und Gas mit Vertrag bekommen mehr als Wind ohne.
- Zurückgezahlt wird aus dem Projekt. Trägt es sich länger nicht, nimmt die Bank das Kraftwerk, die Firma selbst haftet nicht.
- Kosten: etwas höherer Zins als ein Bankkredit mit guter Bewertung, einmalige Gebühr, dauert einen Monat länger. **Der Bankkredit** ist sofort da, frei verwendbar und kürzer, dafür haftet die ganze Firma.
- Alte Projektkredite laufen nach alten Regeln aus.

## 7. Baufirmen mit Charakter
Leon will erfundene Namen und mehr Eigenheiten. Vorschlag, du darfst ihn verbessern:
| Zeichen | Firma | Charakter |
|---|---|---|
| `firma_1` | Brandt & Söhne | Familienbetrieb, pünktlich, gut bei Leitungen, nur eine Baustelle zur Zeit |
| `firma_2` | Nordwerk Anlagenbau | Alles aus einer Hand zum Festpreis, teuer, stark bei Großkraftwerken |
| `firma_3` | Windhoff Energietechnik | Spezialist für Wind und Sonne, schnell, macht kein Gas und keine Kohle |
| `firma_4` | Billig-Bau Krause | Günstig, kommt oft später, fordert manchmal nach |
Ein Ruf, der mit guten und schlechten Baustellen steigt und fällt, Rabatt für Stammkunden. Prüfe kurz im Netz, dass kein Name eine echte Firma dieser Branche trifft, sonst ändere ihn. Mindestens eine Firma ist früh verfügbar, nicht erst nach mehreren Punkten.

## 8. Kleinigkeiten
- Strom-Spannweite nach Absprache, `spannweite(s)`.
- Laststeuerung: Leon wusste nicht, was das ist. Liefere für jede Fähigkeit einen zweiten, einfachen Satz, wie sie wirkt, über `TEXTSCHLUESSEL.md`.
- Meilensteine „7 Felder“ und „12 Felder“ sind auf Buchtal unerreichbar. Kunden mit gleichem Namen vermeiden.
- Wünsche von Claude Code zum Hauptmenü in dessen Statusdatei übernehmen.

## Abschluss
Beide automatischen Spieler, 20 Partien je Schwierigkeit. Sie sollen Abzweige, Ökostrom, Aufträge und Projektkredit benutzen. Ehrlich nach `docs/status/balancing.md`.
