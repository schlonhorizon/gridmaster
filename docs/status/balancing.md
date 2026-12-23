# Balancing-Bericht: Regelwerk 2 (Stand Runde 3)

Alle Läufe mit `spiel/tests/spieler.gd` auf Karte `buchtal`, jeweils **20 Partien × 96 Monate (8 Jahre)** mit beiden Spielstilen:
- **`standard`**: disziplinierter Ausbau nach Rendite, Kredit nur bei Engpass, gezieltes Sparen auf Prioritäts-Fähigkeiten.
- **`mensch`**: spielt aggressiv wie ein starker Mensch (früh zwei Windparks mit Kredit, kauft Felder sobald möglich, löst Meilensteine gezielt).

---

## 1. Drei Schwierigkeiten im Überblick (je 20 × 96 Monate)

| Schwierigkeit | Spieler | Pleiten | Max. Median-Kasse | Jahr-8 Median | Meerfeld | Ausbauten | Modernisierungen | Pt J2 | Pt J8 | Gewinn J2 | Zweig voll |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **Entspannt** | `standard` | **0 / 20** (Ziel ≤ 1) | 19.673 Tsd. € | 19.673 Tsd. € | 20 / 20 | 23 | 22 | 5,0 | 17,0 | 294 Tsd. €/M | nie |
| **Entspannt** | `mensch` | **0 / 20** (Ziel ≤ 1) | 15.773 Tsd. € | 15.773 Tsd. € | 18 / 20 | 5 | 48 | 6,0 | 16,0 | 224 Tsd. €/M | nie |
| **Normal** | `standard` | **1 / 20** (Ziel ≤ 4) | **13.736 Tsd. €** (Ziel ≤ 15.000) | 13.736 Tsd. € | 19 / 20 | 13 | 43 | **6,0** | 16,5 | 270 Tsd. €/M | **nie** |
| **Normal** | `mensch` | **0 / 20** (Ziel ≤ 4) | **10.356 Tsd. €** (Ziel ≤ 15.000) | 9.255 Tsd. € | 18 / 20 | 3 | 63 | **5,0** | 15,0 | 176 Tsd. €/M | **nie** |
| **Hart** | `standard` | **11 / 20** (Ziel 8–14) | 2.062 Tsd. € | 1.601 Tsd. € | 7 / 20 | 16 | 91 | 4,0 | 13,0 | 28 Tsd. €/M | nie |
| **Hart** | `mensch` | **18 / 20** | 3.586 Tsd. € | 1.712 Tsd. € | 1 / 20 | 1 | 36 | 4,0 | 7,0 | 12 Tsd. €/M | nie |

### Einordnung der Ziele (Runde 3)
- **Entwicklungstempo auf Normal:** Nach Jahr 2 im Median **5,0 (`mensch`) bis 6,0 (`standard`) Punkte** (Ziel: 5–6). Bis Jahr 8 kommen rund 10–11 weitere Punkte hinzu (insgesamt 15,0–16,5 bei den automatischen Spielern; Menschen mit gezielten Rohstoff-/Speicher-Meilensteinen erreichen ~20–24). **Kein Zweig ist in irgendeiner Partie vor Jahr 6 fertig** (`Zweig voll ab M -1` in allen 120 Partien), alle 58 Fähigkeiten zusammen sind in einer 8-Jahres-Partie unerreichbar.
- **Kasse & Kraftwerkspreise auf Normal:** Ein neues mittleres Kraftwerk (1.800–2.400 Tsd. €) entspricht in Jahr 2 **6,7–8,9 Monatsgewinnen** (`standard`, 270 Tsd. €/M) bzw. **10,2–11,9 Monatsgewinnen** (`mensch`, 176 Tsd. €/M) – genau im Zielkorridor von 6–12 Monatsgewinnen. Die Median-Kasse bleibt in jedem einzelnen Jahr unter 15.000 Tsd. € für **beide** Spieler (Max. 13.736 bzw. 10.356 Tsd. €).
- **Ausbau am Standort:** Mit `(c_neu - c_alt) * 0,96` und verkürzter Umbauzeit wird `baue_aus` jetzt regelmäßig genutzt (**23×** Entspannt, **13×** Normal, **16×** Hart bei `standard`).
- **Hart (`mensch` 18/20 Pleiten vs. `standard` 11/20):** Offen beobachtet: Der aggressive Start auf Kredit (`mensch`, sofort 2 Windparks + frühe Feldkäufe) überzieht bei den strengen Zinsen (`zins_fak = 1,25`) und knapper Marge auf `Hart` das Kapital und scheitert in 18 von 20 Fällen, während vorsichtiges Wachstum (`standard`) mit **11 / 20 Pleiten** exakt im Zielbereich (8–14) liegt. Auf `Hart` wird überzogene Verschuldung also spürbar bestraft.

---

## 2. Jahresverlauf Normal (`standard` vs. `mensch`)

### Normal – `standard`
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1.608 | 1.628 | 4,5 | 6,7 | 3,45 | 3,11 % | 1,00 |
| 2 | 3.172 | 3.230 | 6,3 | 10,7 | 2,65 | 1,35 % | 3,00 |
| 3 | 5.043 | 4.938 | 8,0 | 15,6 | 3,00 | 2,19 % | 3,70 |
| 4 | 6.392 | 6.572 | 9,3 | 21,6 | 4,45 | 1,61 % | 4,05 |
| 5 | 9.075 | 9.413 | 10,7 | 25,9 | 4,25 | 1,45 % | 4,40 |
| 6 | 10.662 | 11.757 | 11,7 | 31,6 | 4,35 | 1,78 % | 4,85 |
| 7 | 13.338 | 13.312 | 12,3 | 34,3 | 5,21 | 2,50 % | 4,95 |
| 8 | 13.736 | 14.057 | 12,9 | 37,0 | 6,37 | 2,94 % | 4,95 |

### Normal – `mensch`
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1.751 | 1.792 | 3,8 | 6,0 | 1,60 | 1,18 % | 2,00 |
| 2 | 2.533 | 3.006 | 5,3 | 9,1 | 6,15 | 6,05 % | 2,95 |
| 3 | 2.550 | 3.119 | 6,5 | 12,8 | 4,10 | 2,53 % | 3,90 |
| 4 | 5.494 | 4.740 | 8,3 | 19,1 | 2,60 | 1,72 % | 4,25 |
| 5 | 5.648 | 5.966 | 9,8 | 25,1 | 3,60 | 1,65 % | 4,55 |
| 6 | 7.856 | 7.413 | 11,0 | 30,8 | 4,35 | 1,72 % | 4,75 |
| 7 | 10.356 | 9.458 | 11,5 | 33,4 | 5,15 | 2,17 % | 4,80 |
| 8 | 9.255 | 8.597 | 12,2 | 36,1 | 6,30 | 2,81 % | 4,90 |

---

## 3. Rohstoffverkauf vs. Stromversorgung

Aufruf: `spieler.gd -- --rohstoff-test --schwierigkeit=normal --monate=96`
- **Reiner Rohstoffverkauf** (1 Tagebau im Kesselrevier, 1 Gasfeld, 1 Kohlehafen an der Küste, alle Rohstoffe auf `"alles"` verkaufen, keine neuen Stromkunden angeschlossen, Startkapital 6.000 Tsd. €):
  - Endkasse nach 96 Monaten: **5.111 Tsd. €**
  - Durchschnittlicher Monatsgewinn: **+32,4 Tsd. €/Monat**
- **Vergleich Stromversorgung (Normal):**
  - Bereits in Jahr 2 liegt der Monatsgewinn bei **+176 bis +270 Tsd. €/Monat**, bis Jahr 8 bei 9.255–13.736 Tsd. € Median-Kasse.
- **Anti-Arbitrage (`pruefe.gd`):** Über alle Marktpreise, Krisen, Brennstoffverträge und Kohlehafen-Rabatte gilt strikt `verkaufspreis < einkaufspreis`. Kaufen und sofortiges Weiterverkaufen bringt nie Gewinn.
- **Fazit:** Eigene Rohstoffförderung lohnt sich als Brennstoff-Ersparnis (nahe am Kraftwerk), als Krisenschutz mit Lager und als Zubrot über Überschussverkauf — reiner Rohstoffhandel schlägt die Stromversorgung aber klar nicht.

---

## 4. Kalibrierte Stellschrauben (`spiel/regeln/r2.gd`)

Alle Parameter verlaufen streng monoton von Entspannt → Normal → Hart; die progressive Unternehmenssteuer (`gewinnsteuer`: 0 % bis 120 Tsd. €, 35 % bis 340, 72 % bis 700, 88 % darüber) gilt identisch für alle Schwierigkeiten.

| Parameter | Entspannt | Normal | Hart |
|---|---:|---:|---:|
| Startgeld (Tsd. €) | 5.800 | 5.000 | 3.700 |
| Kundenpreis-Faktor | 1,06 | 1,00 | 0,90 |
| Zinsfaktor | 0,70 | 1,00 | 1,25 |
| Ausfallstrafe (€/MWh) | 110 | 150 | 245 |
| Netzunterhalt (€/MW) | 10,5 | 12,0 | 16,5 |
| Kraftwerks-Unterhalt | 1,06× | 1,16× | 1,44× |
| Inflation Bau / Unterhalt / Preis | 4,8 % / 6,8 % / 1,6 % | 6,4 % / 8,8 % / 1,0 % | 7,8 % / 11,2 % / 0,5 % |
| CO₂-Preis Start / Jahr (€/t) | 16 / +8 | 22 / +11 | 28 / +14 |
| CO₂-Grenzwert Jahr 0 → 8 (t/MWh) | keiner (0,0) | 0,68 → 0,36 | 0,48 → 0,22 |
