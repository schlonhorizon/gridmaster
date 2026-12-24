# Balancing-Bericht: Regelwerk 2 (Stand Runde 5)

Alle Läufe mit `spiel/tests/spieler.gd` auf Karte `buchtal`, jeweils **20 Partien × 96 Monate (8 Jahre)** mit beiden Spielstilen unter den Runde-5-Regeln (Start-Netzanschluss mit teurem Import und günstigem Export, Importverträge, Abregelungs-Reihenfolge, Notfälle mit Notstrom/Abschalten/Kündigung/Lizenzverlust, ruhigeres Anfrage-Tempo, geskriptetes Jahr 1 und P90-Projektkredit):
- **`standard`**: disziplinierter Ausbau nach Rendite (inkl. Flauten-Bewertung), Erneuerbare als Grundlast, gezielte gesicherte Reserve gegen Notfälle, Brennstoff- und Importverträge, Abregelung, Projektkredite mit Schuldendisziplin.
- **`mensch`**: spielt offensiver wie ein starker Mensch (frühe Windparks über Projektkredit, frühe 110-kV-Anbindung und schnelle Felderschließung bis ins Meerfeld).

---

## 1. Drei Schwierigkeiten im Überblick (je 20 × 96 Monate)

| Schwierigkeit | Spieler | Pleiten | Jahr-5 Median | Max. Median-Kasse | Jahr-8 Median | Meerfeld | Ausb. / Mod. | Pt J2 / J8 | Gewinn J2 | Zweig voll | R5 (ImpVt / NetzA / Abreg / Notst / Absch / Künd / Liz) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| **Entspannt** | `standard` | **0 / 20** (Ziel ≤ 1) | 4.189 Tsd. € | 6.525 Tsd. € | 6.451 Tsd. € | 19 / 20 | 46 / 27 | 6,0 / 22,0 | 266 Tsd. €/M | nie | 99 / 33 / 74 / 159 / 12 / 0 / 0 |
| **Entspannt** | `mensch` | **1 / 20** (Ziel ≤ 1) | 2.578 Tsd. € | 8.540 Tsd. € | 8.540 Tsd. € | 20 / 20 | 39 / 24 | 6,5 / 22,0 | 303 Tsd. €/M | nie | 81 / 28 / 58 / 112 / 27 / 1 / 0 |
| **Normal** | `standard` | **2 / 20** (Ziel ≤ 4) | **2.564 Tsd. €** | **6.705 Tsd. €** | 4.107 Tsd. € | 17 / 20 | 28 / 34 | **6,0** / 21,0 | **246 Tsd. €/M** | **nie** | 90 / 18 / 72 / 119 / 9 / 0 / 0 |
| **Normal** | `mensch` | **0 / 20** (Ziel ≤ 4) | **2.610 Tsd. €** | **4.612 Tsd. €** | 4.404 Tsd. € | 19 / 20 | 38 / 33 | **7,0** / 23,0 | **271 Tsd. €/M** | **nie** | 96 / 23 / 72 / 181 / 16 / 0 / 0 |
| **Hart** | `standard` | **4 / 20** | 2.215 Tsd. € | 5.280 Tsd. € | 2.685 Tsd. € | 12 / 20 | 35 / 61 | 6,0 / 22,0 | 217 Tsd. €/M | nie | 59 / 10 / 69 / 85 / 15 / 0 / 0 |
| **Hart** | `mensch` | **11 / 20** | 1.699 Tsd. € | 3.797 Tsd. € | 2.753 Tsd. € | 9 / 20 | 16 / 46 | 6,0 / 16,5 | 233 Tsd. €/M | nie | 42 / 6 / 52 / 91 / 16 / 10 / **1** |

### Einordnung der Ziele (Runde 5)
- **Geld in Jahr 5 deutlich enger (gegen fast 10 Mio. €):** Auf `Normal` liegt die Median-Kasse in Jahr 5 bei **2.564 Tsd. €** (`standard`) bzw. **2.610 Tsd. €** (`mensch`) und bleibt über alle 8 Jahre klar unter 7 Mio. € (Max. **6.705** bzw. **4.612 Tsd. €**, knapp bis Median Monat 68 bzw. 82).
- **Wirtschaft mit teurem Import & niedrigerem Export neu kalibriert:** Nach Umstellung auf realistische R5-Handelspreise (Import ~190–280 €/MWh > eigene Kraftwerke, Export ~38–70 €/MWh < Kundenpreis), langsameres Anfragen-Tempo (≥ 8 Monate, max. 1 offen) und bereinigte Batterie-Startladung (`0,0` statt Phantom-Energie bei Neubau in R2) wurden Netz- und Kraftwerks-Unterhalt sowie Unterhalts-Inflation in `spiel/regeln/r2.gd` sauber nachjustiert (weiterhin streng monoton Entspannt → Normal → Hart).
- **Notfälle selten, aber ernst:** Über alle 120 achtjährigen Partien traten im Schnitt **~6,2 Notstrom-Einsätze** und **~0,8 Abschaltungen** je 8-Jahres-Partie auf (< 1 Notfall pro Jahr). Auf `Hart` führten wiederholte Ausfälle zu **10 Kundenkündigungen** und **1 echten Lizenzverlust** (Seed 693 trotz positiver Kasse von +4.673 Tsd. €).
- **Geskripteter Anfang & Jahr 1:** Alle 120 Partien verbringen Jahr 1 vollständig auf dem Startfeld (`Felder = 1,00`) mit **0,00 Ausfällen** und **0,00 % Fehlstrom**. Die 6 kausalen Schritte (Altdorf → Mühlbach+Sägewerk mit 22,2 MWh/Tag Import → erster Windpark senkt Import auf 1,6 MWh/Tag → Einführungs-Flaute hebt Import auf 23,1 MWh/Tag bei freier Wahl zwischen Speicher und Gas → frühes Umspannwerk gegen 20-kV-Engpass → erster Winter & genau 1 Anfrage, 0 Defekte, 0 Stürme) sind deterministisch in `pruefe.gd` (`R5 Einfuehrung`) geprüft.
- **Runde-5-Funktionen im Dauereinsatz (120 Partien):** Importverträge **467×**, Netzanschluss-Ausbau **118×**, Abregelung **397×**, Notstrom **747×**, Abschalten **95×**, Kundenkündigungen **11×**, Lizenzverlust **1×** (sowie R4: 583 Abzweige, 3.933 Ökostrom-Zuteilungen, 2.743 Aufträge, 893 Projektkredite).
- **Entwicklungstempo:** Auf `Normal` nach Jahr 2 im Median **6,0–7,0 Punkte**, **kein Zweig vor Jahr 6 fertig** (`Zweig voll ab M -1` in allen 120 Partien).
- **Ruhige Monatsrechnung (`pruefe.gd`):** Maximale Abweichung eines ruhigen Monats vom 6-Monats-Umfeld **13,7 % / 8,9 % / 6,6 %** (klein / mittel / groß, alle ≤ 20 %).
- **Wichtiger Fehlerfund beim Balancing:** Durch die R5-Bereinigung von `ertrag()` (0 € Einnahmen bei Kraftwerken gegen Doppelzählung) bewertete `finanz.gd` Projektkredite zunächst dauerhaft negativ und verwertete laufende Windparks nach 6 Monaten. Nach Korrektur über den realen Stromwert der erzeugten MWh (ohne Doppelzählung in `ertrag()`) verschwanden die Fehl-Verwertungen komplett.

---

## 2. Jahresverlauf Normal (`standard` vs. `mensch`)

### Normal – `standard`
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 6.705 | 6.526 | 3,8 | 5,0 | 0,00 | 0,00 % | 1,00 |
| 2 | 3.466 | 3.543 | 4,5 | 10,2 | 1,35 | 1,20 % | 2,05 |
| 3 | 2.073 | 2.380 | 7,0 | 21,0 | 1,05 | 0,99 % | 2,90 |
| 4 | 2.228 | 2.450 | 9,5 | 36,0 | 1,55 | 1,50 % | 3,50 |
| 5 | 2.564 | 2.763 | 10,6 | 48,1 | 2,26 | 1,23 % | 4,11 |
| 6 | 4.185 | 4.069 | 11,6 | 56,8 | 1,95 | 1,40 % | 4,47 |
| 7 | 3.508 | 4.139 | 11,8 | 64,3 | 2,28 | 0,68 % | 4,61 |
| 8 | 4.107 | 4.571 | 12,9 | 74,9 | 2,94 | 0,72 % | 4,72 |

### Normal – `mensch`
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 4.612 | 4.465 | 3,8 | 5,0 | 0,00 | 0,00 % | 1,00 |
| 2 | 4.062 | 3.885 | 4,7 | 9,4 | 1,35 | 2,98 % | 2,30 |
| 3 | 1.829 | 1.999 | 8,0 | 22,3 | 2,40 | 2,39 % | 3,15 |
| 4 | 2.071 | 2.295 | 9,9 | 37,4 | 2,45 | 2,09 % | 3,75 |
| 5 | 2.610 | 2.743 | 11,2 | 51,8 | 2,15 | 1,29 % | 4,35 |
| 6 | 2.879 | 3.286 | 12,3 | 60,7 | 2,10 | 1,13 % | 4,70 |
| 7 | 3.772 | 3.722 | 13,1 | 70,0 | 3,05 | 0,85 % | 4,75 |
| 8 | 4.404 | 4.832 | 13,7 | 78,5 | 4,30 | 1,13 % | 4,90 |

---

## 3. Rohstoffverkauf vs. Stromversorgung

Aufruf: `spieler.gd -- --rohstoff-test --schwierigkeit=normal --monate=96`
- **Reiner Rohstoffverkauf** (1 Tagebau im Kesselrevier, 1 Gasfeld, 1 Kohlehafen an der Küste, alle Rohstoffe auf `"alles"` verkaufen, keine neuen Stromkunden angeschlossen, Startkapital 6.000 Tsd. €):
  - Endkasse nach 96 Monaten: **8.783 Tsd. €**
  - Durchschnittlicher Monatsgewinn: **+67,6 Tsd. €/Monat**
- **Vergleich Stromversorgung (Normal):**
  - Bereits in Jahr 2 liegt der Monatsgewinn bei **+246 bis +271 Tsd. €/Monat** (rund das 3,8-Fache).
- **Anti-Arbitrage (`pruefe.gd`):** Sowohl bei Rohstoffen (`verkaufspreis < einkaufspreis`) als auch beim Strom-Außenhandel (`preis_export < preis_import`) ist reiner Durchhandel dauerhaft ausgeschlossen.

---

## 4. Kalibrierte Stellschrauben (`spiel/regeln/r2.gd`)

Alle Parameter verlaufen streng monoton von Entspannt → Normal → Hart; die progressive Unternehmenssteuer (`gewinnsteuer`: 0 % bis 120 Tsd. €, 35 % bis 340, 72 % bis 700, 88 % darüber) gilt identisch für alle Schwierigkeiten.

| Parameter | Entspannt | Normal | Hart |
|---|---:|---:|---:|
| Startgeld (Tsd. €) | 5.800 | 5.200 | 4.200 |
| Kundenpreis-Faktor | 1,06 | 1,00 | 0,94 |
| Zinsfaktor | 0,70 | 0,92 | 1,15 |
| Ausfallstrafe (€/MWh) | 110 | 150 | 210 |
| Netzunterhalt (€/MW) | 6,5 | 7,8 | 9,8 |
| Kraftwerks-Unterhalt | 0,92× | 0,98× | 1,10× |
| Inflation Bau / Unterhalt / Preis | 3,8 % / 4,2 % / 1,8 % | 5,0 % / 5,2 % / 1,4 % | 6,0 % / 6,4 % / 1,0 % |
| CO₂-Preis Start / Jahr (€/t) | 15 / +7 | 20 / +9 | 24 / +11 |
| CO₂-Grenzwert Jahr 0 → 8 (t/MWh) | keiner (0,0) | 0,68 → 0,36 | 0,48 → 0,22 |
| Feldkauf-Abstand ab Feld 3 (Monate) | 8 | 10 | 12 |
| Anfrage-Abstand / Bauplatz / Anschluss (Mon.) | 9 / 15 / 28 | 8 / 12 / 24 | 8 / 9 / 18 |
| Kunden-Kündigungsgrenze (Ausfälle) | 4 | 3 | 2 |
| Notstrom-Grundkosten / Arbeitspreis | 0,75× (49 Tsd. € / 360 €/MWh) | 65 Tsd. € / 480 €/MWh | 65 Tsd. € / 480 €/MWh (0,8× MW-Limit) |
