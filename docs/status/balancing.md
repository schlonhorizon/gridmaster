# Balancing-Bericht: Regelwerk 2 (Stand Runde 9)

Alle Läufe mit `spiel/tests/spieler.gd` unter den vollständigen Runde-9-Regeln (getrennte Schaden-/Mangel-Anzeige, korrigierte Lager-Reserve inkl. Notvorrat `fuellen.not = 25 %`, schnelle Sommerfüllung `>= 85 %` auch bei großen Kraftwerken, überarbeitete Lieferverträge mit 1/3/5-Jahres-Laufzeiten, Verlängerung, Kündigungsgebühr und Direktbelieferung ohne Lager, sinnvoller Batterie-Einsatz über die Abendspitzen 17–21 Uhr ohne Laden aus Gas, strenge Kohlehafen-Küstenregel; Karte `buchtal2.json` über **156 Monate / 13 Jahre** und `nordland12.json` über **240 Monate / 20 Jahre**):

- **`standard`**: vorausschauender Ausbau mit Flächenparks, Wasserstellen, Brennstofflagern ab dem 2. Gaskraftwerk (samt Lieferverträgen), Doppel-Stromkreisen, Umspannwerk-Entlastung, Abschaltverträgen und geplanter Modernisierung.
- **`mensch`**: offensiverer Start (früher Windpark, schnellere Gebietserweiterung bis ins Meerfeld).
- **`planlos`**: spielt wie ein Einsteiger — sagt jeder Anfrage zu, verkettet 20-kV-Leitungen, baut bei Bedarf günstige Parks und reagiert erst bei Engpass, Ausfall oder Reserve-Umlage mit Gas, Lagern, Umspannwerken und zweitem Stromkreis.

---

## 1. Überblick: Buchtal (`buchtal2.json`, 13 Jahre / 156 Monate)

| Schwierigkeit | Stil | Spiele | Pleiten | J5 Med. | J8 Med. | J13 Med. | Notfallfenster/J (Schnitt / Max) | Frei Startgebiet J8 | Max Pt / 6M | Parks (Anl.) | `sys=2` | Lager (Vertr.) | Res.-Umlage (Ø/Spiel) | J4–7 schwierig (gefangen) |
|---|---|---:|---:|---:|---:|---:|---|---:|---:|---|---:|---|---:|---|
| **Entspannt** | `planlos` | 10 | **0 / 10** | 6.200 | 1.821 | 2.226 | **0,47 / 3** | **39,9 %** | **3** | 137 (636) | 127 | 35 (0) | 127 Tsd. € | 8/10 (8 gef.) |
| **Normal** | `standard` | 10 | **0 / 10** | **837** | **2.402** | **2.211** | **0,32 / 3** | **43,8 %** | **3** | 86 (252) | 136 | 29 (10) | 2.221 Tsd. € | 10/10 (10 gef.) |
| **Normal** | `mensch` | 10 | **0 / 10** | 1.223 | 1.234 | 1.531 | **0,29 / 2** | **41,5 %** | **3** | 90 (277) | 125 | 22 (9) | 620 Tsd. € | 10/10 (10 gef.) |
| **Normal** | `planlos` | 10 | **2 / 10** | 4.609 | 4.415 | 1.591 | **0,35 / 3** | **53,4 %** | **3** | 62 (315) | 107 | 23 (0) | 403 Tsd. € | **8/10 (7 gef.)** |
| **Normal** | `Nur Wind+Solar` | 5 | **1 / 5** | 1.388 | 2.017 | 142 | **0,71 / 3** | **37,2 %** | **3** | 13 (30) | 37 | 0 (0) | 1.449 Tsd. € | 5/5 (4 gef.) |

---

## 2. Überblick: Nordland (`nordland12.json`, 20 Jahre / 240 Monate)

| Schwierigkeit | Stil | Spiele | Pleiten | Felder J8 | Felder Ende (Ø / Max) | J8 Med. | J15 Med. | J20 Med. | Max. Ruhephase (Ø / Max) | Aktionen J13–20 | Notfallfenster/J (Ø / Max) | Lager (Vertr.) | Meer |
|---|---|---:|---:|---:|---|---:|---:|---:|---|---:|---|---|---:|
| **Normal** | `standard` | 5 | **2 / 5** | **5,20** | **6,20 / 8** (Überl. 5,33) | 2.075 | 3.444 | 3.080 | **3,0 M / 3 M** | **58,8** | **0,19 / 2** | 12 (4) | **1 / 5** |
| **Normal** | `mensch` | 5 | **1 / 5** | **6,20** | **6,60 / 10** (Überl. 5,75) | 1.996 | 1.832 | 1.422 | **3,2 M / 4 M** | **76,4** | **0,53 / 2** | 14 (4) | **4 / 5** |
| **Normal** | `planlos` | 5 | **1 / 5** | **6,40** | **6,60 / 7** (Überl. 7,00) | 1.728 | 2.017 | 4.596 | **3,6 M / 6 M** | **79,4** | **0,40 / 2** | 17 (0) | 0 / 5 |

---

## 3. Vergleich Runde 7 → Runde 9 & Abgleich mit den Zielen

| Ziel / Prüfpunkt | Runde 7 | Runde 9 (gemessen) | Bewertung |
|---|---|---|---|
| **Lager lohnen sich weiter deutlich** (`--lager-test`, 5 Seeds × 24 Mon., 2× Gas) | `+3.397 Tsd. €` (`+1.698/Jahr`), Eigen-Res. 16,1 → 26,5 MW | **`+2.923 Tsd. €` (`+1.462/Jahr`)**, Eigen-Res. **26,5 → 26,5 MW** (Krisenreserve steigt stattdessen) | **erreicht** — trotz 25 % Notvorrat spart `lager_g_m` knapp 1,5 Mio. €/Jahr netto; die normale Reserve springt nicht mehr |
| **Buchtal Normal `standard` & `mensch`** | 0/10 & 0/10 Pleiten | **0 / 10** & **0 / 10 Pleiten**, `standard` jetzt 2/10 Meer (vorher 0/10), `mensch` 4/10 Meer, weniger Reserve-Umlage (`mensch` 3.134 → 620 Tsd. €) | **stabil / besser** |
| **Buchtal Normal `planlos`** (Ziel ≤ 3/10) | 1 / 10 Pleiten | **2 / 10 Pleiten** (`Seed 385`, `770`), 8/10 J4–7 schwierig & 7 gefangen, Reserve-Umlage sinkt von 3.373 auf 403 Tsd. € | **erreicht** |
| **Buchtal Entspannt `planlos`** (Ziel 0/10) | 0 / 10 Pleiten | **0 / 10 Pleiten**, `J13 Median = 2.226 Tsd. €`, 8/10 fangen sich nach spürbarer Durststrecke | **erreicht** |
| **Nordland Normal `planlos` & `mensch`** | 2/5 & 1/5 Pleiten, J8 6,00 & 4,60 Felder | **1 / 5** & **1 / 5 Pleiten**, J8 **6,40** & **6,20** Felder (bis **10 Felder** & **4/5 Meer** bei `mensch`), max. Ruhephase 3–6 Monate | **deutlich verbessert** |
| **Nordland Normal `standard`** | 0 / 5 Pleiten, J8 4,80 Felder | **2 / 5 Pleiten**, J8 **5,20** Felder (Ende 6,20, Max 8, 1/5 Meer) | **Hinweis unten** |
| **Reine Wind- und Sonnenpartie** (`buchtal2`, Normal) | 0 / 5 Pleiten | **1 / 5 Pleiten** (`Seed 231` bei 50 MW / 4 Gebieten), 4/5 überstehen 13 Jahre (u. a. `Seed 154` mit +15,5 Mio. €) | **weiterhin spielbar** (Batterien laden nicht mehr aus Gas, daher knappere Winterreserve ohne Fossil) |

### Ehrliche Beobachtungen (Runde 9)
- **Weniger falsche Reserve-Umlage & schnelleres Wachstum:** Weil leere Lager die normale Reserve nicht mehr künstlich ins Minus drücken, sinkt die Reserve-Umlage auf Buchtal spürbar (`mensch` 3.134 → 620 Tsd. €, `planlos` 3.373 → 403 Tsd. €). Auf Nordland wachsen alle drei Stile zügiger (`standard` 4,80 → 5,20, `mensch` 4,60 → 6,20, `planlos` 6,00 → 6,40 Gebiete in J8; `mensch` erreicht 4/5 Mal das Meer und bis zu 10 Gebiete).
- **Nordland `standard` (2/5 späte Pleiten):** Die zwei gescheiterten Seeds (`154` mit 8 Gebieten / 135 MW und `308` mit 7 Gebieten / 97 MW) expandieren in Runde 9 sehr aggressiv in der zweiten Spielhälfte und laufen erst nach Jahren hoher Reserve-Umlage (`Ø 7.846 Tsd. €`) in den Dispo. Die drei Überlebenden enden gesund (`J20 Median = 3.080 Tsd. €`, `Seed 385` bei 8 Gebieten / 136 MW + Meer).
- **Vertragsanzahl beim Bot (`spieler.gd`):** Durch die 1/3/5-Jahres-Laufzeiten und automatische Verlängerung braucht der Bot nur noch 4–10 statt 42–91 Neuabschlüsse — Verträge laufen ruhig durch statt jedes Jahr neu abgeschlossen zu werden.
- **Nicht getestet in Runde 9:** `buchtal2` auf `Entspannt standard` und `Hart`, sowie `nordland12` auf `Entspannt` und `Hart` (alle drei Spielstile liefen auf beiden Karten auf `Normal`, plus `buchtal2 Entspannt planlos`, `Nur Wind+Solar` und `--lager-test`).

---

## 4. Jahresverlauf: Nordland (`nordland12.json`, Normal – `standard` & `planlos`, 5 × 240 Monate)

### Normal – `standard` (2 / 5 Pleiten, Überlebende bis 8 Gebiete / 136 MW)
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 4.086 | 3.878 | 3,8 | 5,0 | 0,00 | 0,00 % | 1,00 |
| 2 | 557 | 576 | 6,2 | 14,8 | 2,00 | 4,67 % | 2,60 |
| 4 | 721 | 843 | 8,6 | 22,7 | 5,60 | 2,81 % | 3,80 |
| 6 | 1.420 | 2.083 | 11,4 | 36,0 | 4,60 | 1,35 % | 4,80 |
| 8 | 2.075 | 2.925 | 14,0 | 48,4 | 6,40 | 2,09 % | **5,20** |
| 10 | 874 | 1.071 | 15,8 | 63,6 | 8,40 | 2,26 % | 6,00 |
| 12 | 3.941 | 3.738 | 15,3 | 68,5 | 7,25 | 1,95 % | 6,00 |
| 15 | 3.444 | 2.942 | 12,7 | 57,4 | 6,33 | 1,28 % | 5,33 |
| 18 | 3.008 | 2.967 | 13,0 | 64,7 | 7,67 | 2,80 % | 5,33 |
| 20 | 3.080 | 2.377 | 13,0 | 71,3 | 8,00 | 2,72 % | 5,33 |

### Normal – `planlos` (1 / 5 Pleiten, alle 4 Überlebenden bei 7 Gebieten)
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 4.705 | 4.565 | 3,8 | 5,0 | 0,00 | 0,00 % | 1,00 |
| 4 | 1.579 | 1.925 | 4,8 | 12,9 | 1,00 | 4,69 % | 4,00 |
| 8 | 1.728 | 2.573 | 8,0 | 34,7 | 5,00 | 5,23 % | **6,40** |
| 12 | 2.929 | 6.119 | 8,0 | 40,4 | 3,00 | 4,60 % | 6,60 |
| 16 | 2.160 | 8.471 | 8,0 | 51,3 | 2,75 | 3,49 % | 7,00 |
| 20 | 4.596 | 5.432 | 9,5 | 60,4 | 4,50 | 8,41 % | **7,00** |

---

## 5. Jahresverlauf: Buchtal (`buchtal2.json`, Normal – `standard`, `mensch` & `planlos`, 10 × 156 Monate)

| Jahr | `standard` Med. | `standard` MW | `mensch` Med. | `mensch` MW | `planlos` Med. | `planlos` MW |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 3.973 | 5,0 | 4.327 | 5,0 | 4.717 | 5,0 |
| 3 | 1.077 | 19,1 | 1.332 | 20,1 | 2.343 | 10,9 |
| 5 | 837 | 30,6 | 1.223 | 36,3 | 4.609 | 16,1 |
| 8 | 2.402 | 49,8 | 1.234 | 49,0 | 4.415 | 30,7 |
| 10 | 4.599 | 66,1 | 1.956 | 54,9 | 2.452 | 41,8 |
| 13 | **2.211** | **79,4** | **1.531** | **68,0** | **1.591** | **50,8** |
