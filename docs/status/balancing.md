# Balancing-Bericht: Regelwerk 2 (Stand Runde 6)

Alle Läufe mit `spiel/tests/spieler.gd` auf der neuen größeren Karte **`buchtal2.json` (`R = 50`)** über **156 Monate (13 Jahre)** unter den vollständigen Runde-6-Regeln (Flächenparks `windpark`/`solarpark`/`seepark`, feste Wasserstellen im Bergfluss, Vorsorge statt Einzelfragen, Abschaltverträge, eskalierende Mangelfolgen, seltenere Stürme ab Jahr 3 mit max. 3 Treffern, Laufzeiten 15–30 Jahre samt geplanter Modernisierung, Doppel-Stromkreis `sys = 2`, Ökostrom-Jahresgrenze, Entwicklungspunkte max. 3 je 6 Monate, Reserve-Gewinnbremse):
- **`standard`** (10 × 156 Monate auf `Normal`, je 5 × 156 Monate auf `Entspannt` & `Hart`): vorausschauender Ausbau mit Flächenparks, Wasserstellen, Doppel-Stromkreisen, Abschaltverträgen, geplanter Modernisierung und Reserve-Disziplin.
- **`mensch`** (10 × 156 Monate auf `Normal`): offensiverer Start (früher Windpark, schnelle Expansion bis ins Meerfeld).
- **`planlos`** (10 × 156 Monate auf `Normal`): spielt wie Leon in seiner 13-Jahres-Partie — sagt jeder Anfrage zu, verkettet 20-kV-Leitungen, baut zunächst nur bei steigendem Import günstige Parks und reagiert erst bei Engpass, Ausfall oder Reserve-Umlage mit Gas, Umspannwerk und zweitem Stromkreis.

---

## 1. Überblick über alle Runde-6-Läufe (bis Jahr 13 / 156 Monate)

| Schwierigkeit | Stil | Spiele | Pleiten | J5 Med. | J8 Med. | J13 Med. | Notfallfenster/J (Schnitt / Max) | Frei Startgebiet J8 | Max Pt / 6M | Parks (Anl.) | `sys=2` | AbschV / ModPl | Res.-Umlage (Ø/Spiel) | J4–7 schwierig (gefangen) |
|---|---|---:|---:|---:|---:|---:|---|---:|---:|---|---:|---|---:|---|
| **Entspannt** | `standard` | 5 | **0 / 5** | 3.038 | 10.387 | 24.804 | **0,11 / 1** | **45,6 %** | **3** | 14 (33) | 29 | 20 / 6 | 2.356 Tsd. € | 5/5 (5 gef.) |
| **Normal** | `standard` | 10 | **1 / 10** | **3.503** | **3.867** | **11.947** | **0,10 / 1** | **43,2 %** | **3** | 50 (140) | 109 | 38 / 11 | 3.184 Tsd. € | 9/10 (8 gef.) |
| **Normal** | `mensch` | 10 | **4 / 10** | 1.540 | 5.631 | 21.503 | **0,13 / 1** | **43,9 %** | **3** | 32 (109) | 74 | 24 / 9 | 3.774 Tsd. € | 10/10 (6 gef.) |
| **Normal** | `planlos` | 10 | **7 / 10** | 1.391 | 902 | 1.381 | **0,25 / 2** | **49,0 %** | **3** | 134 (573) | 72 | 0 / 0 | 7.010 Tsd. € | **10/10 (3 gef.)** |
| **Hart** | `standard` | 5 | **5 / 5** | 1.850 | 7.216 | – | **0,14 / 2** | **53,2 %** | **3** | 18 (51) | 36 | 10 / 4 | 7.183 Tsd. € | 5/5 (0 gef.) |

---

## 2. Abgleich mit den Runde-6-Zielen auf „Normal“

| Ziel aus `docs/auftraege/runde6-regeln.md` | Gemessen (Normal, 13 Jahre) | Stand |
|---|---|---|
| `standard` kommt gut durch | **9 / 10** Partien überstehen alle 13 Jahre, Fehlstrom **0,00 % – 0,88 %**, Median-Kasse bleibt über alle 13 Jahre fordernd (**1,6 – 11,9 Mio. €**), **10 / 10** erschließen das Meerfeld, nur **3** Kündigungen in 130 Spieljahren | **erreicht** |
| `planlos` gerät in Jahr 4–7 sichtbar in Schwierigkeiten, kann sich aber fangen | **10 / 10** Partien geraten in Jahr 4–7 deutlich in Schwierigkeiten (Kasse sinkt auf 1,3–1,5 Mio. €, Fehlstrom steigt auf **14,7 % – 15,3 %**, **24** Kundenkündigungen, **7.010 Tsd. €** Reserve-Umlage Ø/Partie); **3 / 10** Partien (`Seed 231`, `308`, `693`) fangen sich danach und erreichen Jahr 13 mit 0,44 % Fehlstrom | **erreicht** |
| Notfallfenster höchstens 2 im Jahr, im Schnitt unter 1 | `standard`: **0,10 / Jahr** (Max **1**) · `mensch`: **0,13 / Jahr** (Max **1**) · `planlos`: **0,25 / Jahr** (Max **2**) | **erreicht** |
| In Jahr 8 sind im Startgebiet (`alt`) noch mindestens 25 % der Fläche frei | Gemessen über freien Bauplatz für einen kleinen Speicher (`bat`) auf Landfeldern in `alt` in Monat 96: `standard` **43,2 %**, `mensch` **43,9 %**, `planlos` **49,0 %** (vorher bei Leon: 9 %) | **erreicht** |
| Entwicklungspunkte: nie mehr als 3 Punkte in 6 Monaten | **Max. 3 Punkte** in jedem rollierenden 6-Monats-Fenster über alle 40 Läufe (520 Spieljahre) | **erreicht** |

### Ehrliche Hinweise zu offenen Punkten / Beobachtungen
- **`Hart` über 13 Jahre (`5 / 5` Pleiten bei `standard`):** Auf `Hart` übersteht der automatische Spieler 8 Jahre noch teilweise (`Seed 385` erreicht Jahr 9 mit 110,7 MW und 5 Feldern), scheitert im 13-Jahres-Lauf aber an der Kombination aus hoher Unterhalts-Inflation (6,4 %/Jahr), strengen CO₂-Grenzwerten (bis 0,22 t/MWh) und 16 Tsd. €/MW Reserve-Umlage. Für einen menschlichen Spieler auf `Hart` bleibt das Ende nach Jahr 8 damit sehr eng.
- **`mensch` auf `Normal` (`4 / 10` Pleiten über 13 Jahre):** Durch den offensiven Frühstart mit frühem Windpark-Ausbau und schneller Felderschließung geraten 4 von 10 Partien bei unglücklichen Gaskrisen/Engpässen in Jahr 5–9 in Zahlungsnot; die übrigen 6 Partien landen bei 21,5 Mio. € Median-Kasse in Jahr 13.

---

## 3. Jahresverlauf Normal (13 Jahre: `standard` vs. `planlos`)

### Normal – `standard` (10 × 156 Monate)
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 5.484 | 4.935 | 3,7 | 5,0 | 0,00 | 0,00 % | 1,00 |
| 2 | 1.603 | 2.216 | 4,6 | 10,6 | 0,30 | 0,00 % | 1,70 |
| 3 | 1.821 | 1.970 | 7,5 | 21,0 | 2,00 | 1,85 % | 2,50 |
| 4 | 3.263 | 3.416 | 10,3 | 37,1 | 0,20 | 0,00 % | 3,50 |
| 5 | 3.503 | 3.654 | 12,5 | 51,4 | 1,90 | 0,24 % | 4,30 |
| 6 | 3.530 | 3.877 | 14,1 | 63,3 | 1,90 | 0,22 % | 4,60 |
| 7 | 4.721 | 4.747 | 15,6 | 77,1 | 0,90 | 0,03 % | 4,80 |
| 8 | 3.867 | 4.426 | 16,6 | 89,0 | 2,50 | 0,24 % | 4,90 |
| 9 | 5.973 | 7.588 | 17,0 | 93,3 | 1,78 | 0,20 % | 5,00 |
| 10 | 5.657 | 8.975 | 17,7 | 106,9 | 3,33 | 0,63 % | 5,00 |
| 11 | 9.815 | 9.980 | 18,8 | 114,7 | 3,44 | 0,83 % | 5,00 |
| 12 | 9.832 | 13.167 | 19,3 | 125,8 | 3,67 | 0,88 % | 5,00 |
| 13 | 11.947 | 16.055 | 19,6 | 134,6 | 3,78 | 0,75 % | 5,00 |

### Normal – `planlos` (10 × 156 Monate)
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 4.730 | 4.622 | 3,8 | 5,0 | 0,00 | 0,00 % | 1,00 |
| 2 | 3.563 | 3.679 | 4,3 | 9,6 | 1,10 | 0,36 % | 2,00 |
| 3 | 3.165 | 3.467 | 4,4 | 11,0 | 1,50 | 1,58 % | 2,70 |
| 4 | 1.497 | 1.220 | 4,9 | 12,9 | 0,80 | 2,34 % | 2,70 |
| 5 | 1.391 | 1.493 | 4,7 | 12,3 | 2,22 | 3,13 % | 2,56 |
| 6 | 1.346 | 1.320 | 5,8 | 15,7 | 4,63 | **14,73 %** | 2,50 |
| 7 | 1.286 | 1.138 | 6,0 | 16,8 | 6,63 | **15,29 %** | 2,50 |
| 8 | 902 | 912 | 5,8 | 17,2 | 6,75 | 12,86 % | 2,50 |
| 9 | 1.243 | 1.050 | 5,9 | 18,5 | 5,50 | 8,66 % | 2,50 |
| 10 | 514 | 604 | 6,0 | 19,2 | 6,63 | 13,89 % | 2,50 |
| 11 | 1.314 | 918 | 6,5 | 22,6 | 6,33 | 9,31 % | 2,83 |
| 12 | 783 | 1.185 | 6,8 | 23,8 | 6,00 | 5,79 % | 3,00 |
| 13 | 1.381 | 1.290 | 6,3 | 24,1 | 3,00 | **0,44 %** | 3,00 |

---

## 4. Kalibrierte Stellschrauben (Runde 6)

| Parameter | Entspannt | Normal | Hart |
|---|---:|---:|---:|
| Karte / Radius / Spannungs-Reichweiten | `buchtal2` / `R = 50` / 32, 100, 235 km | `buchtal2` / `R = 50` / 32, 100, 235 km | `buchtal2` / `R = 50` / 32, 100, 235 km |
| Reserve-Umlage (ab 3. Mangelmonat, > 2,5 MW Defizit) | 7 Tsd. €/MW/Mon. (½ bei Bau) | 11 Tsd. €/MW/Mon. (½ bei Bau) | 16 Tsd. €/MW/Mon. (½ bei Bau) |
| Mangel-Schwellen (Rabatt / Stopp / Warnung / Kündigung) | 4 / 7 / 9 / 11 Mon. | 3 / 5 / 7 / 9 Mon. | 2 / 4 / 5 / 7 Mon. |
| Stürme (ab Jahr 3, alle 2–3 Jahre) | max. 3 Leitungen (2 mit `sturm`) | max. 3 Leitungen (2 mit `sturm`) | max. 3 Leitungen (2 mit `sturm`) |
| Laufzeiten (Speicher / Wind+Solar / Fossil+Bio / Wasser+Geo+Atom) | 15 / 20 / 25 / 30 Jahre | 15 / 20 / 25 / 30 Jahre | 15 / 20 / 25 / 30 Jahre |
| Entwicklungspunkte (rollierendes 6-Monats-Fenster) | max. 3 Punkte / 6 Mon. | max. 3 Punkte / 6 Mon. | max. 3 Punkte / 6 Mon. |
| Kunden-Kündigungsgrenze (Ausfälle) | 4 | 3 | 2 |
