# Balancing-Auswertung: `buchtal`

## Regelwerk 2 (Runde 2)

Grundlage: je **20 Spiele über 96 Monate (8 Jahre)** mit dem automatischen Spieler `spiel/tests/spieler.gd` (`--regelwerk=2`, Seeds `77` bis `1540` in 77er-Schritten) auf `buchtal`. Der Spieler nutzt Kraftwerksgrößen, Ausbauen (`baue_aus`), Modernisieren (`modernisiere`), alle vier Kreditarten samt Sondertilgung, Sturmvorsorge (`sturm_bereitschaft`, `verstaerke_leitung`) sowie das Meerfeld `bucht` für Wind auf See.

Alle Unterschiede zwischen den drei Schwierigkeiten kommen ausschließlich aus ehrlichen, streng monotonen Spielparametern (Startgeld, Kundenpreisfaktor, Zinsfaktor, Ausfallstrafe, Anfragefrist, Netz-/Kraftwerksunterhalt, Inflation, CO₂-Preispfad, Altersausfallrisiko) – ohne versteckte Boni. Für alle Schwierigkeiten identisch gilt ab 120 Tsd. € Monatsgewinn eine progressive Unternehmenssteuer (30 % bis 600 Tsd. €, 65 % darüber), sodass große 60–100-MW-Netze nicht ungebremst Geld anhäufen, während kleine und mittlere Betriebe unbelastet wachsen.

### Zielvergleich (20 Spiele × 96 Monate auf `buchtal`)

| Schwierigkeit | Pleiten (Ziel) | Max. Median-Kasse (Ziel) | Meerfeld `bucht` | Ausbauten | Modernisierungen | Nicht knapp ab (Median) | Urteil |
|---|---|---|---|---:|---:|---:|---|
| **Entspannt** | **0 / 20** (≤ 1 / 20) | 55.790 Tsd. € | 20 / 20 | 19 | 92 | Monat 42 | Ziel erreicht |
| **Normal** | **1 / 20** (≤ 4 / 20) | **10.131 Tsd. €** (≤ 15.000 Tsd. €) | 15 / 20 | 5 | 115 | Monat 59 | Ziel erreicht |
| **Hart** | **8 / 20** (8–14 / 20) | 4.217 Tsd. € | 10 / 20 | 12 | 111 | Monat 84 | Ziel erreicht |

### Jahresverlauf – Normal (20 Spiele × 96 Monate)

| Jahr | Kasse Median (Tsd. €) | Kasse Schnitt (Tsd. €) | Kunden | Spitze (MW) | Ausfallmonate/Jahr | Fehlstrom (%) | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1.732 | 1.711 | 4,5 | 7,1 | 2,00 | 0,15 % | 1,00 |
| 2 | 2.014 | 1.991 | 7,2 | 13,0 | 3,10 | 2,53 % | 1,55 |
| 3 | 2.354 | 2.338 | 9,1 | 17,8 | 2,75 | 1,19 % | 2,70 |
| 4 | 3.588 | 3.448 | 11,7 | 26,9 | 2,55 | 0,98 % | 3,90 |
| 5 | 5.332 | 5.105 | 13,0 | 32,6 | 2,75 | 0,60 % | 4,50 |
| 6 | 6.410 | 8.772 | 14,3 | 40,2 | 2,65 | 0,60 % | 4,55 |
| 7 | 10.131 | 11.118 | 15,3 | 45,6 | 3,47 | 0,68 % | 4,79 |
| 8 | 8.677 | 13.660 | 16,1 | 50,2 | 3,26 | 0,73 % | 4,79 |

Beobachtung: Die Median-Kasse bleibt in jedem einzelnen Jahr unter 15 Mio. € (Höchststand 10,1 Mio. € in Jahr 7) und zieht in Jahr 8 durch Alterung, Modernisierungskosten, steigenden CO₂-Preis und Unterhaltsinflation sogar leicht an. Geldentscheidungen bleiben bis ins 8. Jahr relevant (knapp bis Median Monat 59, danach echte Investitions- und Modernisierungsabwägungen).

### Jahresverlauf – Entspannt (20 Spiele × 96 Monate)

| Jahr | Kasse Median (Tsd. €) | Kasse Schnitt (Tsd. €) | Kunden | Spitze (MW) | Ausfallmonate/Jahr | Fehlstrom (%) | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1.466 | 1.479 | 4,5 | 6,9 | 1,60 | 0,21 % | 1,00 |
| 2 | 2.477 | 2.326 | 7,5 | 12,8 | 2,70 | 1,69 % | 2,20 |
| 3 | 3.390 | 3.408 | 10,8 | 24,5 | 3,45 | 1,77 % | 3,95 |
| 4 | 6.125 | 6.543 | 14,3 | 41,3 | 4,45 | 1,02 % | 4,90 |
| 5 | 11.534 | 11.398 | 17,2 | 57,5 | 4,05 | 1,11 % | 4,95 |
| 6 | 21.230 | 23.519 | 19,4 | 70,8 | 3,45 | 0,84 % | 5,00 |
| 7 | 36.348 | 39.489 | 21,9 | 86,7 | 3,70 | 0,65 % | 5,00 |
| 8 | 55.790 | 58.334 | 23,7 | 96,8 | 5,00 | 0,89 % | 5,00 |

### Jahresverlauf – Hart (20 Spiele × 96 Monate)

| Jahr | Kasse Median (Tsd. €) | Kasse Schnitt (Tsd. €) | Kunden | Spitze (MW) | Ausfallmonate/Jahr | Fehlstrom (%) | Felder |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1.024 | 1.077 | 4,5 | 7,0 | 2,10 | 0,37 % | 1,00 |
| 2 | 1.246 | 1.288 | 6,7 | 12,0 | 2,70 | 1,99 % | 1,05 |
| 3 | 1.858 | 1.691 | 8,4 | 15,5 | 3,10 | 2,11 % | 2,10 |
| 4 | 2.052 | 2.239 | 9,9 | 19,5 | 3,05 | 1,27 % | 3,05 |
| 5 | 2.856 | 3.067 | 11,4 | 24,2 | 2,30 | 1,02 % | 3,60 |
| 6 | 2.212 | 3.117 | 12,6 | 28,6 | 3,25 | 1,51 % | 3,85 |
| 7 | 2.582 | 4.221 | 14,6 | 35,2 | 3,93 | 1,44 % | 4,47 |
| 8 | 4.217 | 5.878 | 15,3 | 40,8 | 3,17 | 1,01 % | 4,83 |

### Strategieprüfung (Gas, Kohle, Erneuerbare – je 6 Spiele × 96 Monate)

| Strategie | Schwierigkeit | Filter (`--ohne`) | Überlebt | Spitze (MW) | Befund |
|---|---|---|---:|---:|---|
| Erneuerbare + Gas-Reserve | Normal | `kohle,braun` | **5 / 6** | bis 74,9 MW | Sehr stabil spielbar, 4/6 erreichen Meerfeld |
| Rein fossil (Gas + Kohle) | Entspannt | `wind,solar,wasser,off` | **4 / 6** | bis 127,7 MW | Spielbar auf Entspannt, spürbarer CO₂-Druck ab Jahr 6 |
| Rein Gas / Rein fossil | Normal | `wind,solar,wasser,off` | **0 / 6** | 9–23 MW | **Ziel nur mit Mix erreicht** (siehe ehrliche Analyse unten) |
| Rein erneuerbar | Normal | `gas,kohle,braun` | **1 / 6** | bis 30,2 MW | **Ziel nur mit Reserve erreicht** (siehe ehrliche Analyse unten) |
| Rein erneuerbar | Entspannt | `gas,kohle,braun` | **1 / 6** | bis 82,4 MW | **Ziel nur mit Reserve erreicht** (siehe ehrliche Analyse unten) |

**Ehrliche Einordnung der Monostrategien:**
1. **Rein fossil auf Normal (0/6):** Durch den jährlich steigenden CO₂-Preis (ab Jahr 4–5 über 60–72 €/t → +24 €/MWh auf Gas, +51–63 €/MWh auf Steinkohle/Braunkohle) schrumpft die Marge reiner fossiler Erzeugung auf Normal unter die steigenden Netz- und Unterhaltskosten. Zusätzlich liegen Kühlwasser und Kohlerevier nicht im Startfeld, sodass Kohle erst nach Feldkäufen und 110-kV-Ausbau nutzbar wird. Als **Fokus im Mix** (z. B. Gas/Kohle für Grund- und Spitzenlast mit Wind/Solar gegen CO₂) oder auf **Entspannt** (4/6 überlebt) funktioniert der fossile Weg dagegen gut.
2. **Rein erneuerbar ohne jedes Reserve-Gaskraftwerk (1/6):** Auf `buchtal` gibt es im Startfeld weder Grenzkuppelstelle noch Bergfluss. Der einfache Ein-Schritt-Spieler (`spieler.gd`) fängt in Jahr 1–2 bei winterlichen Dunkelflauten 10–25 % Fehlstrom ein, weil ihm 20-kV-Wind/Solar allein keine gesicherte Abendleistung liefern. Mit einem kleinen Reserve-Gaskraftwerk (oder frühem Anschluss der Grenzkuppelstelle + Batteriespeichern) überlebt der erneuerbare Schwerpunkt auf Normal problemlos (**5/6**).

---

## Vergleich: Regelwerk 1 (Runde 1, unverändert)

Grundlage: 20 Spiele über je 96 Monate (8 Jahre) mit `spiel/tests/spieler.gd --regelwerk=1` (Nachbau von `referenz/web-prototyp/test/klug.js`, Seeds `77` bis `1540`) auf `buchtal`. Keine Regelwerte verändert.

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

- **Pleiten:** `0 / 20`, dauerhaft ≥ 2.000 Tsd. € ab Median Monat 12, Kasse in Jahr 8 bei 337 Mio. €.
- Im Vergleich dazu senkt Regelwerk 2 (`normal`) die Jahr-8-Kasse von **337 Mio. € auf 8,7 Mio. € Median**, verschiebt den Punkt „nicht mehr knapp“ von **Monat 12 auf Monat 59**, aktiviert das Meerfeld (`15/20` statt `0/20`) und sorgt mit 115 Modernisierungen und 5 Ausbauten für dauerhafte Entscheidungen bis Jahr 8.
