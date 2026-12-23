# Balancing-Auswertung: `buchtal`

Grundlage: 20 Spiele über je 96 Monate (8 Jahre) mit dem automatischen Spieler `spiel/tests/spieler.gd` (Nachbau von `referenz/web-prototyp/test/klug.js`, Seeds `77` bis `1540` in 77er-Schritten) auf der Karte `buchtal`. Keine Regelwerte verändert.

## Jahresdurchschnitt über 20 Spiele

| Jahr | Geld (Tsd. €) | Kunden | Spitze (MW) | Ausfallmonate/Jahr | Fehlstrom (%) | Felder | Meilensteine |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 2.594 | 4,1 | 7,1 | 5,45 | 6,72 % | 2,00 | 2,5 |
| 2 | 5.257 | 6,0 | 12,7 | 7,95 | 7,39 % | 2,85 | 4,8 |
| 3 | 12.595 | 9,3 | 29,9 | 6,00 | 5,88 % | 3,85 | 7,4 |
| 4 | 37.125 | 13,0 | 54,6 | 4,40 | 2,68 % | 4,00 | 9,3 |
| 5 | 84.486 | 15,8 | 71,0 | 3,60 | 1,16 % | 4,00 | 10,4 |
| 6 | 152.955 | 18,2 | 86,6 | 3,05 | 0,95 % | 4,00 | 11,0 |
| 7 | 239.459 | 20,8 | 100,0 | 2,80 | 0,56 % | 4,00 | 11,4 |
| 8 | 337.419 | 22,8 | 113,4 | 4,20 | 1,04 % | 4,00 | 11,8 |

## Ab wann ist das Geld nicht mehr knapp?

- **Pleiten:** `0 / 20` (alle 20 Läufe überleben 8 Jahre).
- **Dauerhaft ≥ 2.000 Tsd. €:** Median ab **Monat 12** (Ende Jahr 1; Spanne: Monat 7 bis Monat 27; in **20 / 20** Spielen erreicht).
- **Letzter Sparmonat** (letzter Monat, in dem eine lohnende Maßnahme mangels Geld verschoben wurde): Median **Monat 0** (in 15 / 20 Spielen musste überhaupt nicht gespart werden; in den übrigen 5 Spielen zuletzt in Monat 11 bis 26).
- **Spätes Spiel (ab Jahr 4):** Ab Jahr 4 sind alle 4 Landfelder erschlossen (`bucht` als reines Meerfeld lässt `klug.js` bewusst aus). Das Guthaben wächst danach nahezu ungebremst von ~37 Mio. € (Jahr 4) auf ~337 Mio. € (Jahr 8), also rund +75–100 Mio. € pro Jahr.

## Einzelergebnisse (20 Spiele, nach 96 Monaten)

| Seed | Ende | Geld (Tsd. €) | Kunden | Spitze (MW) | Ausfallmonate | Fehlstrom (%) | Felder | Ziele | Nicht knapp ab Monat | Letzter Sparmonat |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 77 | ok | 348.320 | 27 | 127,3 | 29 | 0,87 % | 4 | 13 | 20 | 12 |
| 154 | ok | 236.228 | 19 | 75,8 | 50 | 1,22 % | 4 | 11 | 11 | 0 |
| 231 | ok | 77.829 | 14 | 61,2 | 33 | 2,59 % | 4 | 12 | 27 | 0 |
| 308 | ok | 339.007 | 23 | 114,6 | 35 | 0,84 % | 4 | 11 | 7 | 0 |
| 385 | ok | 497.289 | 26 | 152,5 | 42 | 1,27 % | 4 | 13 | 27 | 0 |
| 462 | ok | 493.829 | 21 | 141,2 | 25 | 1,04 % | 4 | 13 | 26 | 24 |
| 539 | ok | 373.679 | 26 | 129,2 | 25 | 1,04 % | 4 | 12 | 8 | 0 |
| 616 | ok | 398.187 | 23 | 113,6 | 31 | 0,37 % | 4 | 12 | 8 | 0 |
| 693 | ok | 338.778 | 22 | 110,8 | 47 | 1,28 % | 4 | 11 | 7 | 0 |
| 770 | ok | 296.876 | 24 | 131,3 | 41 | 2,10 % | 4 | 12 | 8 | 0 |
| 847 | ok | 451.185 | 23 | 109,2 | 41 | 0,73 % | 4 | 11 | 25 | 0 |
| 924 | ok | 384.219 | 25 | 127,9 | 38 | 1,85 % | 4 | 12 | 17 | 25 |
| 1001 | ok | 188.730 | 19 | 78,9 | 35 | 1,18 % | 4 | 11 | 12 | 0 |
| 1078 | ok | 169.916 | 20 | 92,7 | 43 | 1,60 % | 4 | 12 | 7 | 0 |
| 1155 | ok | 415.323 | 27 | 121,9 | 16 | 0,34 % | 4 | 13 | 19 | 26 |
| 1232 | ok | 331.007 | 25 | 127,5 | 34 | 1,27 % | 4 | 13 | 10 | 0 |
| 1309 | ok | 505.888 | 24 | 151,3 | 37 | 2,04 % | 4 | 11 | 11 | 0 |
| 1386 | ok | 221.577 | 23 | 91,9 | 41 | 1,56 % | 4 | 11 | 17 | 0 |
| 1463 | ok | 292.909 | 21 | 93,3 | 47 | 2,30 % | 4 | 11 | 15 | 11 |
| 1540 | ok | 387.598 | 24 | 116,4 | 59 | 2,65 % | 4 | 11 | 11 | 0 |

## Beobachtungen und Vorschläge (nur Vorschläge, Werte unverändert)

1. **Vorschlag – Frühe Geldknappheit etwas straffer halten:** Mit 3.600 Tsd. € Startgeld muss der Spieler in 15 von 20 Partien nie sparen, und schon ab Monat 12 liegt die Kasse im Median dauerhaft über 2.000 Tsd. €. Ein Startkapital um 2.600–3.000 Tsd. € oder leicht höhere 20-kV-Leitungskosten würden Kredite und Priorisierung im 1. Jahr spürbarer machen.
2. **Vorschlag – Ausfälle stärker bestrafen:** In Jahr 1–2 nimmt der Spieler im Schnitt 5,5 bis 8,0 Ausfallmonate in Kauf, weil die Strafzahlung (`150 €/MWh`) gegenüber den Kundenpreisen (`158–218 €/MWh`) und Anschlussprämien gering bleibt. Eine höhere Ausfallstrafe (z. B. `250–350 €/MWh`) oder spürbar sinkende Anschlussprämien bei schlechter Zuverlässigkeit würden ein sauberes Netz belohnen.
3. **Vorschlag – Geldabfluss im Spätspiel schaffen (passt zu `docs/KONZEPT.md`):** Ab Jahr 4 explodiert der Kassenbestand auf über 300.000 Tsd. €. Steigende Betriebskosten/Instandhaltung für ältere Kraftwerke (Alterung/Erneuerung) und steigende Baukosten/Brennstoffpreise über die Jahre würden verhindern, dass Geld nach dem 3. Jahr bedeutungslos wird.
4. **Vorschlag – Anreiz für das Meerfeld (`bucht`) und 380 kV auf `buchtal`:** Alle 20 Läufe erreichen 113 MW Spitze ohne das Meerfeld. Begrenzte Landflächen für Wind/Fossil oder ein spät steigender CO₂-/Brennstoffpreis würden `bucht` und Wind auf See auch auf der kleinen Karte attraktiv machen.
