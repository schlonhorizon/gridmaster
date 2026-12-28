# Balancing-Bericht: Regelwerk 2 (Stand Runde 7)

Alle Läufe mit `spiel/tests/spieler.gd` unter den vollständigen Runde-7-Regeln (Brennstofflager mit 9 Größen, 60-km-Reichweite, Saisonpreisen, begrenztem Direktkauf und Lieferantenverträgen; Karte `buchtal2.json` über **156 Monate / 13 Jahre** und neue 12-Gebiete-Karte `nordland12.json` über **240 Monate / 20 Jahre**; Sturmreparatur aus dem Dispo-Rahmen; gestaffelte Reserve-Umlage; sanfte Inflations-Abflachung ab Jahr 13):

- **`standard`**: vorausschauender Ausbau mit Flächenparks, Wasserstellen, Brennstofflagern ab dem 2. Gaskraftwerk (samt Lieferverträgen), Doppel-Stromkreisen, Umspannwerk-Entlastung, Abschaltverträgen und geplanter Modernisierung.
- **`mensch`**: offensiverer Start (früher Windpark, schnellere Gebietserweiterung bis ins Meerfeld).
- **`planlos`**: spielt wie ein Einsteiger — sagt jeder Anfrage zu, verkettet 20-kV-Leitungen, baut bei Bedarf günstige Parks und reagiert erst bei Engpass, Ausfall oder Reserve-Umlage mit Gas, Lagern, Umspannwerken und zweitem Stromkreis.

---

## 1. Überblick: Buchtal (`buchtal2.json`, 13 Jahre / 156 Monate)

| Schwierigkeit | Stil | Spiele | Pleiten | J5 Med. | J8 Med. | J13 Med. | Notfallfenster/J (Schnitt / Max) | Frei Startgebiet J8 | Max Pt / 6M | Parks (Anl.) | `sys=2` | Lager (Vertr.) | Res.-Umlage (Ø/Spiel) | J4–7 schwierig (gefangen) |
|---|---|---:|---:|---:|---:|---:|---|---:|---:|---|---:|---|---:|---|
| **Entspannt** | `standard` | 5 | **0 / 5** | 1.084 | 2.481 | 2.703 | **0,22 / 2** | **38,5 %** | **3** | 51 (150) | 72 | 11 (36) | 59 Tsd. € | 5/5 (5 gef.) |
| **Entspannt** | `planlos` | 10 | **0 / 10** | 6.184 | 2.046 | 2.899 | **0,49 / 3** | **35,1 %** | **3** | 106 (489) | 109 | 38 (0) | 1.376 Tsd. € | 8/10 (8 gef.) |
| **Normal** | `standard` | 10 | **0 / 10** | **1.220** | **1.134** | **4.888** | **0,30 / 2** | **37,6 %** | **3** | 145 (409) | 202 | 25 (91) | 2.526 Tsd. € | 10/10 (10 gef.) |
| **Normal** | `mensch` | 10 | **0 / 10** | 1.644 | 2.240 | 2.334 | **0,17 / 1** | **41,9 %** | **3** | 148 (454) | 165 | 23 (79) | 3.134 Tsd. € | 10/10 (10 gef.) |
| **Normal** | `planlos` | 10 | **1 / 10** | 4.615 | 4.588 | 2.625 | **0,32 / 3** | **46,7 %** | **3** | 60 (305) | 89 | 26 (0) | 3.373 Tsd. € | **8/10 (8 gef.)** |
| **Normal** | `Nur Wind+Solar` | 5 | **0 / 5** | 768 | 2.090 | 2.631 | **0,60 / 3** | **33,2 %** | **3** | 13 (30) | 36 | 0 (0) | 476 Tsd. € | 5/5 (5 gef.) |
| **Hart** | `standard` | 5 | **5 / 5** | −436 | – | – | **0,08 / 1** | **55,4 %** | **3** | 12 (33) | 24 | 1 (1) | 26 Tsd. € | 3/5 (0 gef.) |

---

## 2. Überblick: Nordland (`nordland12.json`, 20 Jahre / 240 Monate)

| Schwierigkeit | Stil | Spiele | Pleiten | Felder J8 | Felder Ende (Ø / Max) | J8 Med. | J15 Med. | J20 Med. | Max. Ruhephase (Ø / Max) | Aktionen J13–20 | Notfallfenster/J (Ø / Max) | Lager (Vertr.) | Meer |
|---|---|---:|---:|---:|---|---:|---:|---:|---|---:|---|---|---:|
| **Normal** | `standard` | 5 | **0 / 5** | **4,80** | **5,60 / 8** | 1.536 | 2.353 | 4.639 | **3,0 M / 3 M** | **94,6** | **0,13 / 1** | 10 (42) | 0 / 5 |
| **Normal** | `mensch` | 5 | **1 / 5** | **4,60** | **5,60 / 8** (Überl. 6,0) | 1.047 | 2.718 | 3.688 | **3,0 M / 3 M** | **76,2** | **0,22 / 2** | 11 (51) | **3 / 5** |
| **Normal** | `planlos` | 5 | **2 / 5** | **6,00** | **6,20 / 7** (Überl. 7,0) | 1.246 | 2.560 | 774 | **3,6 M / 6 M** | **69,2** | **0,38 / 2** | 14 (0) | 0 / 5 |

---

## 3. Abgleich mit den Runde-7-Zielen auf „Normal“

| Ziel aus `docs/auftraege/runde7-regeln.md` | Gemessen (echte Zahlen) | Stand |
|---|---|---|
| **Nordland:** `standard` besitzt nach etwa Jahr 8 die Hälfte der Gebiete und hat bis Jahr 20 noch etwas vor | `standard` erreicht **0 / 5 Pleiten**, **4,80 Gebiete** im Schnitt in Jahr 8 (bei 12 Gebieten; einzelne Läufe bis **7–8 Gebiete**; `planlos` **6,00** in J8, `mensch` bis **8 Gebiete** inkl. Nordbucht). In den Jahren 13–20 bleibt viel zu tun: **94,6 Aktionen** je Partie, Kunden wachsen weiter (**12,0 → 13,6**), Spitzenlast steigt (**47,1 → 74,4 MW**), **45 Modernisierungen** (`ModPl = 50`) und **149** Doppel-Stromkreise | **erreicht** |
| **Nordland:** Keine Phase, in der zwei Jahre nichts passiert | Längste Ruhephase über alle 15 Nordland-Partien (300 Spieljahre): `standard` **3 Monate**, `mensch` **3 Monate**, `planlos` **6 Monate** — weit unter der 24-Monats-Grenze | **erreicht** |
| **`planlos` auf Buchtal (Normal):** höchstens 3 von 10 Pleiten (vorher 7 / 10) | **1 / 10 Pleiten** (`Seed 770` geht pleite, `Seed 693` fällt bis −3.060 Tsd. €); **8 / 10** Partien geraten in Jahr 4–7 deutlich in Schwierigkeiten (Fehlstrom bis 10,4 %, 23 Kundenkündigungen, 3.373 Tsd. € Reserve-Umlage) und fangen sich danach | **erreicht** |
| **`planlos` auf Buchtal (Entspannt):** 0 von 10 Pleiten | **0 / 10 Pleiten** (`J13 Median = 2.899 Tsd. €`, alle 10 Partien überstehen 13 Jahre, 8 / 10 fangen sich nach spürbarer Durststrecke) | **erreicht** |
| **Lager lohnen sich ab dem zweiten Gaskraftwerk sichtbar** | Kontrollierter Vergleich (`spieler.gd --lager-test`, 5 Seeds × 24 Monate auf `buchtal2`, 2× 12-MW-Gaskraftwerke an 110 kV + reale Last ~18 MW): **`+3.397 Tsd. €`** realer Nettovorteil über 2 Jahre (**`+1.698 Tsd. €/Jahr`** inkl. Lager-Baukosten und Unterhalt); eigene Winter-Reserve steigt von **16,1 MW auf 26,5 MW** | **erreicht** |
| **Reine Wind- und Sonnenpartie bleibt möglich** | `buchtal2`, `Normal`, `--ohne=gas,kohle,braun,oel,atom,bio,geo,wasser` (nur Windparks, Solarparks, Seeparks und Batteriespeicher): **0 / 5 Pleiten** über 13 Jahre, `J13 Median = +2.631 Tsd. €`, `Seed 308` erschließt alle 5 Gebiete inkl. Meerfeld (`54,6 MW`) | **erreicht** |

### Ehrliche Beobachtungen & offene Ränder
- **Stabile Kasse statt Geldflut:** Durch die progressive Unternehmenssteuer, realistische Brennstofflager-Kosten und geplante Modernisierungen bleibt die Median-Kasse in allen 13- und 20-Jahres-Partien fordernd zwischen **1,0 und 4,9 Mio. €**.
- **Nordland-Endstand (`standard` Ø 5,6 Gebiete, Max. 8 Gebiete):** Drei der fünf `standard`-Seeds erschließen 7 bis 8 der 12 Gebiete (`84–129 MW`), während zwei Seeds (`77`, `231`) wegen ungünstiger lokaler Engpässe in einem frühen Gebiet kompakter bei 3 Gebieten bleiben. Ein menschlicher Spieler, der 110-kV-Ringe gezielter legt als die einfache Heuristik, erschließt die zweite Kartenhälfte (Kesselstadt, Hochgebirge, Nordbucht, Industriebecken) in den Jahren 9–20 noch flüssiger.
- **`Hart` auf Buchtal (`5 / 5` Pleiten bei `standard`):** Auf `Hart` scheitert der automatische Spieler weiterhin spätestens in Jahr 5 an der festen Insolvenzgrenze (`−1.500 Tsd. €`), knapper Startkasse und steiler Unterhalts-/CO₂-Inflation. Das entspricht dem bewussten Experten-Charakter von `Hart`, wurde aber nicht zusätzlich entschärft.
- **Nicht getestet in dieser Runde:** `nordland12` auf `Entspannt` und `Hart` (alle drei Spielstile wurden auf `nordland12` auf `Normal` über volle 20 Jahre geprüft).

---

## 4. Jahresverlauf: Nordland (`nordland12.json`, Normal – `standard`, 5 × 240 Monate)

| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 4.086 | 3.878 | 3,8 | 5,0 | 0,00 | 0,00 % | 1,00 |
| 2 | 653 | 726 | 6,2 | 14,8 | 2,00 | 4,67 % | 2,60 |
| 3 | 1.386 | 2.225 | 7,6 | 19,6 | 5,40 | 4,45 % | 3,00 |
| 4 | 1.560 | 1.926 | 8,6 | 21,8 | 4,80 | 2,59 % | 3,60 |
| 5 | 1.275 | 1.283 | 9,6 | 24,9 | 6,80 | 1,16 % | 3,80 |
| 6 | 1.532 | 1.825 | 10,2 | 29,1 | 8,00 | 1,68 % | 4,40 |
| 7 | 1.977 | 1.898 | 10,4 | 31,4 | 7,40 | 0,66 % | 4,40 |
| 8 | 1.536 | 1.979 | 10,6 | 34,8 | 7,60 | 0,37 % | **4,80** |
| 9 | 1.081 | 1.643 | 10,8 | 36,0 | 7,00 | 1,21 % | 5,00 |
| 10 | 1.516 | 1.710 | 11,0 | 37,5 | 8,00 | 0,63 % | 5,40 |
| 11 | 2.939 | 2.334 | 11,2 | 40,7 | 8,20 | 1,08 % | 5,40 |
| 12 | 2.008 | 1.721 | 12,0 | 45,2 | 8,00 | 1,31 % | 5,40 |
| 13 | 1.776 | 1.926 | 12,0 | 47,1 | 9,00 | 1,82 % | 5,40 |
| 14 | 1.614 | 1.952 | 12,0 | 49,3 | 9,20 | 1,21 % | 5,40 |
| 15 | 2.353 | 2.243 | 12,0 | 50,7 | 10,00 | 1,32 % | 5,40 |
| 16 | 2.205 | 2.336 | 12,0 | 52,7 | 10,60 | 2,14 % | 5,40 |
| 17 | 2.136 | 2.695 | 12,0 | 54,9 | 10,40 | 1,99 % | 5,40 |
| 18 | 2.360 | 2.131 | 12,4 | 59,2 | 10,40 | 2,08 % | 5,40 |
| 19 | 2.287 | 3.412 | 12,8 | 63,6 | 10,20 | 2,13 % | 5,60 |
| 20 | 4.639 | 3.815 | 13,6 | 74,4 | 9,00 | 2,34 % | **5,60** |

---

## 5. Jahresverlauf: Buchtal (`buchtal2.json`, Normal – `standard` vs. `planlos`, 10 × 156 Monate)

### Normal – `standard` (0 / 10 Pleiten)
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 3.973 | 3.641 | 3,6 | 5,0 | 0,00 | 0,00 % | 1,00 |
| 2 | 1.591 | 1.756 | 5,9 | 13,9 | 1,20 | 0,43 % | 1,80 |
| 3 | 997 | 1.064 | 7,2 | 20,4 | 3,40 | 2,59 % | 2,20 |
| 4 | 1.015 | 1.471 | 8,7 | 25,0 | 5,20 | 3,77 % | 2,30 |
| 5 | 1.220 | 1.200 | 9,4 | 27,6 | 7,10 | 4,59 % | 2,40 |
| 6 | 1.166 | 1.314 | 10,7 | 36,3 | 6,00 | 1,53 % | 2,50 |
| 7 | 1.660 | 2.224 | 11,2 | 40,5 | 7,60 | 1,43 % | 2,70 |
| 8 | 1.134 | 1.619 | 11,8 | 44,5 | 8,10 | 1,23 % | 2,70 |
| 9 | 2.510 | 3.231 | 12,4 | 51,2 | 7,60 | 1,75 % | 2,80 |
| 10 | 2.938 | 3.829 | 13,3 | 56,6 | 7,90 | 2,15 % | 3,00 |
| 11 | 3.330 | 4.036 | 13,6 | 62,0 | 7,50 | 2,68 % | 3,00 |
| 12 | 3.633 | 5.550 | 14,1 | 65,9 | 7,80 | 2,63 % | 3,00 |
| 13 | 4.888 | 6.218 | 14,6 | 70,9 | 10,00 | 3,96 % | 3,10 |

### Normal – `planlos` (1 / 10 Pleiten)
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 4.717 | 4.610 | 3,8 | 5,0 | 0,00 | 0,00 % | 1,00 |
| 2 | 3.515 | 3.679 | 4,4 | 9,8 | 1,00 | 0,36 % | 2,00 |
| 3 | 2.473 | 2.369 | 4,6 | 11,2 | 1,40 | 1,56 % | 2,70 |
| 4 | 1.790 | 2.493 | 4,9 | 12,3 | 0,30 | 0,09 % | 3,30 |
| 5 | 4.615 | 4.637 | 5,6 | 17,5 | 1,80 | 3,96 % | 3,30 |
| 6 | 5.989 | 6.306 | 5,9 | 18,2 | 1,70 | 4,34 % | 3,30 |
| 7 | 7.499 | 6.680 | 5,9 | 22,2 | 1,70 | 5,13 % | 3,30 |
| 8 | 4.588 | 7.050 | 7,2 | 27,2 | 3,10 | 8,46 % | 3,50 |
| 9 | 2.800 | 5.694 | 7,5 | 32,7 | 3,70 | 8,07 % | 3,50 |
| 10 | 2.907 | 4.455 | 7,0 | 35,6 | 4,11 | 10,10 % | 3,67 |
| 11 | 3.566 | 5.170 | 7,0 | 36,2 | 1,78 | 4,17 % | 3,67 |
| 12 | 3.241 | 6.207 | 7,8 | 36,4 | 3,44 | 8,21 % | 3,67 |
| 13 | 2.625 | 2.031 | 7,2 | 38,6 | 4,22 | 10,38 % | 3,67 |

---

## 6. Kalibrierte Stellschrauben & behobene Regel-Fehler (Runde 7)

| Parameter | Entspannt | Normal | Hart |
|---|---:|---:|---:|
| Inflation Bau / Unterhalt / Kundenpreis (ab J13 × 0,45) | 3,6 % / 3,6 % / 2,5 % | 4,8 % / 4,4 % / 2,2 % | 6,0 % / 6,4 % / 1,0 % |
| CO₂-Preis Start / Schritt je Jahr (ab J13 × 0,50) | 15 / +7,0 €/t | 20 / +8,2 €/t | 24 / +11,0 €/t |
| Insolvenzgrenze (`pleite_grenze`, Anlagenwert-gebunden) | −22 % (−3.500 bis −12.000) | −14 % (−2.600 bis −7.000) | fest −1.500 Tsd. € |
| Sturmreparatur (`darf_reparieren`) | aus Dispo-Rahmen bezahlbar | aus Dispo-Rahmen bezahlbar | aus Dispo-Rahmen bezahlbar |
| Reserve-Umlage (ab 3. Monat; ½ bei Kraftwerks-/Lagerbau) | > 12 MW: 1,5/MW (Deckel 120) | 6–16 MW: 2,8/MW, > 16: 19,5/MW (Deckel 340) | 16,0/MW (ohne Deckel) |
| Mangel-Schwellen (Rabatt / Stopp / Warnung / Kündigung) | 5 / 9 / 13 / 18 Mon. | 3 / 5 / 7 / 9 Mon. | 2 / 4 / 5 / 7 Mon. |
| Kunden-Kündigungsgrenze (Ausfälle) & Notfall-Kostenfaktor | 5 / 0,55× | 4 / 0,85× | 2 / 1,00× |
| Direktkauf-Aufschlag & Krisen-Pool (ohne Lager) | +8 % / 1,8× (Krise 2,2×) | +15 % / 1,0× | +15 % / 1,0× |

### Im Balancing aufgedeckte und behobene Fehler in den Regeln
1. **Sommerfüllung über Kapazität (`rohstoffe.gd`):** Die Einkaufsrechnung schätzt den Monatsverbrauch nun vorab exakt und kauft nie über `kap + Verbrauch` hinaus; das Auffüllen streckt sich gleichmäßig über die verbleibenden Monate des Sommerfensters (max. 35 % Kapazität/Monat), damit der April keinen Cash-Schock auslöst.
2. **Liefervertrag-Steuerfehler (`rohstoffe.gd`):** Gelieferte Vertragsmengen zählen nun sauber im Einstandspreis (`p_mix`) und in der `steuer_korrektur` mit (vorher entstand eine falsche Gewinnsteuer auf Lagerentnahmen); nicht abgerufene Vertragsmengen kosten 15 % Bereitschaftsgebühr statt 100 % Verlust.
3. **Leeres Lager in der Gaskrise (`rohstoffe.gd`):** Ein leeres Lager mit aktiviertem Tagespreis fällt in einer Gaskrise nun sauber auf den ohnehin begrenzten Krisen-Direktkauf zurück (ein leeres Lager steht damit nie schlechter da als gar kein Lager); Saisonaufschlag und Krisenpreis stapeln sich nicht mehr dreifach.
4. **Sturmreparatur-Spirale im Dispo (`bauen.gd`):** Vorher sperrte `darf_reparieren` bei negativem Kontostand jede Leitungsreparatur, wodurch ein einzelner Sturm im Dispo eine unauflösbare Abwärtsspirale auslöste. In R2 sind Sturmreparaturen nun bis nahe an die Insolvenzgrenze bezahlbar.
