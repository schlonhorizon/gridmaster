# Balancing-Bericht: Regelwerk 2 (Stand Runde 4)

Alle Läufe mit `spiel/tests/spieler.gd` auf Karte `buchtal`, jeweils **20 Partien × 96 Monate (8 Jahre)** mit beiden Spielstilen unter der ruhigen Mehr-Tages-Monatsrechnung, dem ruhigeren Anfang (Jahr 1 auf dem Startfeld + Feldkauf-Abstand) sowie aktiver Nutzung von **Abzweigen**, **Ökostrom**, **Aufträgen** und **Projektkrediten**:
- **`standard`**: disziplinierter Ausbau nach Rendite, Projektkredite beim Kraftwerksbau, gezieltes Sparen auf Prioritäts-Fähigkeiten.
- **`mensch`**: spielt aggressiv wie ein starker Mensch (früh zwei Windparks über Projektkredit, kauft Felder sobald erlaubt, schließt früh ans 110-kV-Netz an).

---

## 1. Drei Schwierigkeiten im Überblick (je 20 × 96 Monate)

| Schwierigkeit | Spieler | Pleiten | Max. Median-Kasse | Jahr-8 Median | Meerfeld | Ausbauten | Mod. | Pt J2 | Pt J8 | Gewinn J2 | Zweig voll | R4 (Abzw / Öko / Auftr / ProjKr) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| **Entspannt** | `standard` | **0 / 20** (Ziel ≤ 1) | 13.927 Tsd. € | 13.927 Tsd. € | 12 / 20 | 37 | 26 | 7,0 | 17,5 | 259 Tsd. €/M | nie | 66 / 683 / 423 / 113 |
| **Entspannt** | `mensch` | **0 / 20** (Ziel ≤ 1) | 12.705 Tsd. € | 12.705 Tsd. € | 20 / 20 | 36 | 23 | 6,0 | 19,0 | 230 Tsd. €/M | nie | 80 / 699 / 511 / 144 |
| **Normal** | `standard` | **1 / 20** (Ziel ≤ 4) | **6.519 Tsd. €** (Ziel ≤ 15.000) | 6.120 Tsd. € | 5 / 20 | 24 | 45 | **6,0** | 13,5 | **198 Tsd. €/M** | **nie** | 59 / 560 / 470 / 105 |
| **Normal** | `mensch` | **0 / 20** (Ziel ≤ 4) | **4.699 Tsd. €** (Ziel ≤ 15.000) | 4.699 Tsd. € | 14 / 20 | 31 | 50 | **6,0** | 17,0 | **175 Tsd. €/M** | **nie** | 68 / 612 / 537 / 116 |
| **Hart** | `standard` | **7 / 20** | 2.736 Tsd. € | 1.025 Tsd. € | 2 / 20 | 21 | 87 | 6,0 | 12,5 | 84 Tsd. €/M | nie | 51 / 651 / 555 / 58 |
| **Hart** | `mensch` | **12 / 20** | 1.865 Tsd. € | 1.249 Tsd. € | 2 / 20 | 8 | 48 | 5,0 | 9,5 | 22 Tsd. €/M | nie | 34 / 464 / 507 / 69 |

### Einordnung der Ziele (Runde 4)
- **Ruhigerer Anfang:** Beide Spielstile verbringen Jahr 1 vollständig auf dem Startfeld (`Felder = 1,00` in Jahr 1 über alle 120 Partien). Danach bremst der Feldkauf-Abstand (8 / 10 / 12 Monate) zu rasche Expansion, ohne das Wachstum abzuwürgen (Jahr 8 auf Entspannt 4,05–5,00 Felder, auf Normal 3,42–4,65 Felder).
- **Ruhige Monatsrechnung:** Geprüft in `pruefe.gd` ohne Umbau/Sturm/Krise über kleines, mittleres und großes Netz: maximale Abweichung eines Monats vom Mittel der umliegenden 6 Monate beträgt **19,3 % / 15,6 % / 11,3 %** (alle ≤ 20 %).
- **Kasse & Kraftwerkspreise auf Normal:** Ein neues mittleres Kraftwerk (1.800–2.400 Tsd. €) entspricht in Jahr 2 rund **9–12 Monatsgewinnen** (`standard`: 198 Tsd. €/M, `mensch`: 175 Tsd. €/M). Die Median-Kasse bleibt in allen 8 Jahren deutlich unter 15.000 Tsd. € (Max. **6.519** bzw. **4.699 Tsd. €**) und bleibt bis Jahr 5–6 knapp (`Nicht knapp ab M 55 / 71`).
- **Entwicklungstempo auf Normal:** Nach Jahr 2 im Median exakt **6,0 Punkte** bei beiden Spielern (Ziel: 5–6), bis Jahr 8 **13,5–17,0 Punkte**. **Kein Zweig ist vor Jahr 6 fertig** (`Zweig voll ab M -1` in allen 120 Partien).
- **Hart (Nachkalibrierung in Runde 4):** Mit den alten Runde-3-Werten (für schnelleres Expandieren kalibriert) führte das ruhigere Tempo von Runde 4 zunächst zu **20 / 20 Pleiten** bei beiden Spielern auf `Hart`. Nach gezielter Anpassung von `hart` (Startgeld 4.000, Kundenpreis 0,94, Netzunterhalt 14,5, Kraftwerks-Unterhalt 1,30×, Unterhalt-Inflation 10,0 %) liegen die Pleiten bei **7 / 20 (`standard`)** und **12 / 20 (`mensch`)** – fordernd, aber mit sauberem Netz- und Schuldenmanagement gewinnbar. `Entspannt` und `Normal` blieben unverändert.
- **Runde-4-Funktionen im Dauereinsatz:** Beide automatischen Spieler nutzen über die 120 Partien hinweg aktiv Abzweige (338×), Ökostrom-Tarifzuweisung (3.469×), die einheitliche Auftragsliste (2.858×) und den neuen Projektkredit beim Kraftwerksbau (605×).

---

## 2. Jahresverlauf Normal (`standard` vs. `mensch`)

### Normal – `standard`
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 2.626 | 2.711 | 3,9 | 5,1 | 2,95 | 0,79 % | 1,00 |
| 2 | 3.563 | 3.410 | 5,2 | 9,6 | 3,05 | 1,56 % | 2,50 |
| 3 | 4.788 | 3.853 | 5,5 | 11,5 | 5,40 | 2,01 % | 2,85 |
| 4 | 3.909 | 4.251 | 5,7 | 13,5 | 4,55 | 1,73 % | 2,95 |
| 5 | 5.531 | 5.294 | 5,8 | 15,6 | 3,65 | 1,33 % | 3,10 |
| 6 | 5.117 | 5.231 | 6,1 | 18,1 | 3,55 | 1,81 % | 3,15 |
| 7 | 6.519 | 6.372 | 6,2 | 20,1 | 2,55 | 0,88 % | 3,25 |
| 8 | 6.120 | 6.596 | 6,3 | 22,4 | 2,11 | 0,93 % | 3,42 |

### Normal – `mensch`
| Jahr | Geld Median | Geld Schnitt | Kunden | Spitze MW | Ausfälle/J | Fehlstrom | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 2.358 | 2.359 | 3,9 | 6,4 | 3,25 | 0,77 % | 1,00 |
| 2 | 2.101 | 2.324 | 5,2 | 9,3 | 3,55 | 2,45 % | 2,80 |
| 3 | 1.927 | 2.066 | 5,8 | 13,1 | 5,30 | 2,10 % | 3,50 |
| 4 | 1.488 | 2.825 | 6,5 | 19,1 | 4,10 | 1,68 % | 3,80 |
| 5 | 2.888 | 3.884 | 6,7 | 22,4 | 3,35 | 1,16 % | 4,00 |
| 6 | 3.213 | 4.881 | 7,0 | 27,2 | 2,80 | 1,07 % | 4,20 |
| 7 | 3.781 | 4.926 | 7,1 | 29,6 | 2,40 | 0,93 % | 4,50 |
| 8 | 4.699 | 4.235 | 7,2 | 32,6 | 2,50 | 0,81 % | 4,65 |

---

## 3. Rohstoffverkauf vs. Stromversorgung

Aufruf: `spieler.gd -- --rohstoff-test --schwierigkeit=normal --monate=96`
- **Reiner Rohstoffverkauf** (1 Tagebau im Kesselrevier, 1 Gasfeld, 1 Kohlehafen an der Küste, alle Rohstoffe auf `"alles"` verkaufen, keine neuen Stromkunden angeschlossen, Startkapital 6.000 Tsd. €):
  - Endkasse nach 96 Monaten: **5.650 Tsd. €**
  - Durchschnittlicher Monatsgewinn: **+37,9 Tsd. €/Monat**
- **Vergleich Stromversorgung (Normal):**
  - Bereits in Jahr 2 liegt der Monatsgewinn bei **+175 bis +198 Tsd. €/Monat** (knapp das 5-Fache).
- **Anti-Arbitrage (`pruefe.gd`):** Über alle Marktpreise, Krisen, Brennstoffverträge und Kohlehafen-Rabatte gilt strikt `verkaufspreis < einkaufspreis`.

---

## 4. Kalibrierte Stellschrauben (`spiel/regeln/r2.gd`)

Alle Parameter verlaufen streng monoton von Entspannt → Normal → Hart; die progressive Unternehmenssteuer (`gewinnsteuer`: 0 % bis 120 Tsd. €, 35 % bis 340, 72 % bis 700, 88 % darüber) gilt identisch für alle Schwierigkeiten.

| Parameter | Entspannt | Normal | Hart |
|---|---:|---:|---:|
| Startgeld (Tsd. €) | 5.800 | 5.000 | 4.000 |
| Kundenpreis-Faktor | 1,06 | 1,00 | 0,94 |
| Zinsfaktor | 0,70 | 1,00 | 1,25 |
| Ausfallstrafe (€/MWh) | 110 | 150 | 225 |
| Netzunterhalt (€/MW) | 10,5 | 12,0 | 14,5 |
| Kraftwerks-Unterhalt | 1,06× | 1,16× | 1,30× |
| Inflation Bau / Unterhalt / Preis | 4,8 % / 6,8 % / 1,6 % | 6,4 % / 8,8 % / 1,0 % | 7,5 % / 10,0 % / 0,6 % |
| CO₂-Preis Start / Jahr (€/t) | 16 / +8 | 22 / +11 | 26 / +13 |
| CO₂-Grenzwert Jahr 0 → 8 (t/MWh) | keiner (0,0) | 0,68 → 0,36 | 0,48 → 0,22 |
| Feldkauf-Abstand ab Feld 3 (Monate) | 8 | 10 | 12 |
| Anfrage-Abstand / Bauplatz / Anschluss (Mon.) | 7 / 15 / 28 | 6 / 12 / 24 | 5 / 9 / 18 |
