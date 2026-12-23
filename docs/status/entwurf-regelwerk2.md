# Entwurf: Regelwerk 2

Stand: 2026-12-23, Runde 2. Ziel: Tiefe durch ineinandergreifende Entscheidungen statt bloßer Verwaltung. Regelwerk 1 (`s.regelwerk = 1`) bleibt unverändert und 100 % abwärtskompatibel zu allen Prüfdaten aus Runde 1.

---

## 1. Leitgedanken & Zusammenspiel der Systeme

In Runde 1 zeigte das Balancing auf `buchtal`, dass ab Jahr 3–4 das Geld explodiert (~337 Mio. € in Jahr 8), kaum Sparzwang besteht und das Meerfeld `bucht` nie nötig ist. Regelwerk 2 löst das nicht durch künstliche Strafen, sondern durch ein eng verzahntes System aus sechs Spielmechaniken:

1. **Größen vs. Ausfallrisiko & Platz:** Größere Kraftwerke sind je MW günstiger und sparen Baufläche, fordern aber 110/380 kV, binden Kapital und reißen bei Alterung oder Leitungsausfall große Löcher ins Netz. Ausbauen am selben Platz (`baue_aus`) spart Standort und Netzanschluss, kostet aber vorübergehend die Erzeugung (Umbauzeit) und zusammen ~12 % mehr als direkter Neubau.
2. **Zeit & CO₂-Preis:** Baukosten (+4,5 %/Jahr), Unterhalt (+4,0 %/Jahr) und CO₂-Preis (+10 €/t/Jahr ab 25 €/t) steigen schneller als Kundenpreise (+1,5 %/Jahr). Dadurch bleiben fossile Kraftwerke anfangs attraktiv (schnelle, sichere MW), geraten aber ab Jahr 4–6 unter Druck – man muss entweder in Effizienz/CO₂-Abscheidung investieren oder auf Erneuerbare + Speicher + Offshore/Kernkraft umsteigen.
3. **Alterung vs. Modernisieren vs. Neubau/Ausbau:** Kraftwerke altern monatlich. Ab halber Lebensdauer sinkt die Leistung und der Unterhalt steigt; unter 45 % Zustand drohen ungeplante Ausfallmonate. **Modernisieren** kostet nur 45 % des aktuellen Neupreises und geht schneller, deckelt den maximalen Zustand aber dauerhaft (92 %, beim zweiten Mal 84 %). **Ausbauen** oder **Neubauen** ist teurer, liefert aber 100 % frischen Zustand und höhere Leistung.
4. **Entwicklung (Skilltree, 42 Fähigkeiten):** Vier Abteilungen (`Bau`, `Netz`, `Erzeugung` mit den Zweigen *Erneuerbar* und *Klassisch*, `Handel`). Jede Fähigkeit verändert eine echte Entscheidung (Größenfreischaltung, Rotoren I–III, Gasturbinen/GuD, CO₂-Abscheidung, Private Investoren, Finanzierungsarten, Sturmvorsorge). Sichtbare Erfahrungsbedingungen (z. B. `sturm_erlebt`, `alter_ort`, `co2_hoch`) sorgen dafür, dass Fähigkeiten erst erscheinen/freischaltbar werden, wenn man das Problem kennt.
5. **Finanzierung & Bonität (A–E):** Weil Geld durch Inflation, Ausbau und Modernisierung dauerhaft knapp bleibt, wird Finanzierung strategisch: schneller **Bankkredit** (teuer, flexibel), günstiger **Projektkredit** (an ein Kraftwerk gebunden, das haftet), große endfällige **Anleihe** (niedrige laufende Rate, hohe Schlusszahlung erfordert Planung) und **Förderung** (günstig + Zuschuss, nur Erneuerbare/Speicher). Gute Zuverlässigkeit und niedrige Schuldenquote verbessern die Bonität (A–E) und senken die Zinsen spürbar.
6. **Sturmvorsorge:** Zwei Monate Vorwarnung zeigen gefährdete Leitungen (`gefaehrdet`). Man wählt zwischen dauerhafter **Leitungsverstärkung** (einmalige Kosten, -75 % Risiko) und flexibler **Bautrupp-Bereitschaft** (geringe laufende Kosten für den Sturmmonat, fängt umgestürzte Leitungen sofort ab).

**Bewusst verworfen (weil nur Verwaltung):**
- Einzelne Wartungsregler je Kraftwerk (ersetzt durch klares Modernisieren / Ausbauen / Abreißen).
- Separates Brennstoff-Lager/Logistik-Mikromanagement (bleibt für später laut `docs/KONZEPT.md`).
- Versteckte KI-/Schwierigkeits-Multiplikatoren auf Wind oder Nachfrage (Schwierigkeiten wirken nur über offene, nachvollziehbare Wirtschaftswerte).

---

## 2. Größen & Ausbauen (B1)

Alle neuen Schlüssel stehen in `Regeln.arten()` mit `rw: 2` (Basisarten haben `rw: 1`). Jede Erzeugungsart trägt `modell` (Basis-Modellschlüssel wie `"wind"`, `"gas"`), `art_id` (identisch zum Modellschlüssel, zur einfachen Abfrage durch Welt/Modelle), `stufe` (`1`, `2`, `3`), `naechste` (nächste Ausbaustufe oder `""`), `co2` (t CO₂/MWh) und `leben` (Nennlebensdauer in Monaten).

| Reihe | Stufe 1 (klein) | Stufe 2 (mittel) | Stufe 3 (groß) |
|---|---|---|---|
| **Wind** | `wind` · 6 MW · 1.800 · r 4,0 · 20 kV | `wind_m` · 16 MW · 4.300 · r 5,2 · 20/110 kV | `wind_g` · 36 MW · 8.800 · r 6,8 · 110 kV |
| **Solar** | `solar` · 5 MW · 950 · r 4,0 · 20 kV | `solar_m` · 14 MW · 2.350 · r 5,4 · 20/110 kV | `solar_g` · 30 MW · 4.600 · r 7,0 · 110 kV |
| **Wasser** | `wasser` · 10 MW · 3.200 · r 4,0 · 20/110 kV | `wasser_m` · 24 MW · 6.900 · r 5,2 · 110 kV | `wasser_g` · 48 MW · 12.600 · r 6,6 · 110/380 kV |
| **Offshore** | `off` · 40 MW · 11.500 · r 8,0 · 110 kV | `off_g` · 90 MW · 22.800 · r 10,0 · 110/380 kV | – |
| **Speicher** | `bat` · 6 MW / 24 MWh · 1.100 · r 3,4 · 20/110 kV | `bat_m` · 16 MW / 64 MWh · 2.600 · r 4,4 · 110 kV | `bat_g` · 40 MW / 160 MWh · 5.900 · r 5,6 · 110/380 kV |
| **Gas** | `gas` · 12 MW · 1.900 · r 4,4 · 20/110 kV | `gas_m` · 28 MW · 3.900 · r 5,4 · 110 kV | `gas_g` · 60 MW · 7.600 · r 6,6 · 110/380 kV |
| **Steinkohle** | `kohle` · 30 MW · 4.700 · r 5,5 · 110 kV | `kohle_g` · 70 MW · 9.800 · r 7,2 · 110/380 kV | – |
| **Braunkohle** | `braun` · 36 MW · 5.200 · r 6,5 · 110 kV | `braun_g` · 80 MW · 10.400 · r 8,2 · 110/380 kV | – |
| **Kernkraft** | `atom` · 90 MW · 21.000 · r 8,0 · 110/380 kV | `atom_g` · 180 MW · 38.000 · r 10,0 · 380 kV | – |

- **Ausbaukosten:** `(c_neu - c_alt * 0.72) * baukosten_faktor(s)` (mit Skill `umbau`: -15 %). Dadurch gilt `c_alt + ausbaukosten > c_neu`, man spart aber Standort, Neubau-Fläche und bestehende Leitungen.
- **Ausbauzeit:** `max(1, mon_neu - 1)` (mit `fertig` und/oder `umbau` verkürzbar, mind. 1 Monat). Während des Umbaus gilt `o.st = "umbau"` (0 MW Leistung).
- **Prüfungen in `darf_ausbauen(s, o)`:** Regelwerk ≥ 2, `o.st == "ok"`, `naechste` vorhanden, Fähigkeit für `naechste` gelernt, genügend Platz für `r_neu` (ohne `o` selbst, inkl. Flussabstand/Nachbarn/reservierte Anfragen), alle bestehenden Leitungen an `o` passen zu `t_neu.lv` (sonst `grund.spannung_passt_nicht`), ausreichend Geld.
- **Nach Abschluss:** `o.k = naechste`, `o.stufe = t_neu.stufe`, `o.st = "ok"`, `o.alter = 0`, `o.mod = 0`.

---

## 3. Zeit, Inflation & CO₂-Preis (B2)

Nur aktiv für `s.regelwerk >= 2`, mit `jahr = float(s.m) / 12.0`:

- **Baukostenfaktor:** `pow(1.0 + diff.inf_bau, jahr)` (Normal: +4,5 %/Jahr → Jahr 8 ≈ 1,42×).
- **Unterhalts- & Reparaturfaktor:** `pow(1.0 + diff.inf_up, jahr)` (Normal: +4,0 %/Jahr → Jahr 8 ≈ 1,37×).
- **Kundenpreisfaktor:** `pow(1.0 + diff.inf_preis, jahr)` (Normal: +1,5 %/Jahr → Jahr 8 ≈ 1,13×). Die Schere zwischen Kosten und Preisen bremst den späten Geldüberschuss natürlich ab.
- **CO₂-Preis (`co2_preis(s)`):** `diff.co2_start + floor(s.m / 12) * diff.co2_schritt` (Normal: 25 €/t in Jahr 1, +10 €/t je Jahr → 95 €/t in Jahr 8).
- **Emissionen (`t CO₂ / MWh`):** `braun: 1.05`, `kohle: 0.85`, `alt: 0.55`, `gas: 0.40` (mit `gasturbine2`: -18 %, mit `kohle_g`/`braun_g`: -15 %, mit `abscheidung`: -40 %).
- **Integration in Merit Order:** `kosten_je_mwh(s, o)` addiert `co2_faktor * co2_preis(s)` direkt auf die Grenzkosten; im Tagessolver wird der CO₂-Anteil zusätzlich getrennt als `D.co2c` ausgewiesen.

---

## 4. Alterung & Modernisieren (B3)

Gilt für alle eigenen Erzeugungsanlagen (`t == "g"` und nicht `priv`) in Regelwerk ≥ 2.

- **Nennlebensdauer (`leben` in Monaten):** `alt: 120` (startet mit `alter = 96`), `wind*/solar*/bat*/off*: 144`, `gas*: 168`, `kohle*/braun*: 180`, `wasser*/atom*: 240`.
- **Alterungsgeschwindigkeit:** 1 Monat pro `monat_weiter` (`0.7` mit Skill `wartung`).
- **`zustand(s, o)`:**
  - `max_wert = max(0.76, 1.0 - mod * 0.08)` (1. Modernisierung max. 0,92; 2. max. 0,84).
  - `anteil = alter / leben`: bis `0.25` voller Zustand `max_wert`, danach linearer Abfall bis `0.15` bei `anteil = 1.25`.
  - `leistung_fak`: `1.0` ab `wert >= 0.65`, darunter linear bis `0.62` bei `wert = 0.15`.
  - `unterhalt_fak`: `1.0` ab `wert >= 0.70`, darunter linear bis `2.2` bei `wert = 0.15`.
  - `ausfall_risiko`: `0.0` ab `wert >= 0.45`, darunter linear bis `0.24` pro Monat bei `wert = 0.15` (multipliziert mit Schwierigkeitsfaktor).
- **Alterungsausfall:** Tritt ein Ausfall ein, ist `o` im Folgemonat `st = "defekt"` (0 MW Leistung) und verursacht Notfall-Reparaturkosten (`up * 3 * unterhalt_faktor`), wird aber nach 1 Monat automatisch wieder `ok` (kein lästiges Wegklicken).
- **`darf_modernisieren(s, o)` / `modernisiere(s, o)`:**
  - Erlaubt ab `wert < 0.85` (bzw. `alter >= 24`), `o.st == "ok"`, `mod < 2`, nicht `priv`.
  - Kosten: `0.45 * c_aktuell` (mit `umbau`: -15 %). Dauer: `max(1, ceil(mon * 0.5))` Monate (`o.st = "umbau"`).
  - Ergebnis: `alter = 0`, `mod += 1`. Günstiger als Neubau, aber mit dauerhaft geringerem Maximalzustand – ab der 2. Modernisierung lohnt oft Ausbau oder Ersatz.

---

## 5. Entwicklung: Verzweigter Skilltree (42 Fähigkeiten, B4)

`Regeln.firma(s)` liefert in Regelwerk 1 die 16 klassischen Fähigkeiten und in Regelwerk 2 den neuen 42-Knoten-Baum (`Regeln.entwicklung(s)` liefert den Baum als strukturierte Knotenliste mit `id`, `n`, `d`, `abt`, `zweig`, `c`, `eltern`, `bedingung`, `symbol`, `x`, `y`).

- **Bau (7):** `crew2` → `fertig` → `crew3` → `crew4`; sowie `crew2` → `bauplanung` (-10 % Baukosten) → `umbau` (Ausbau/Modernisieren -1 Mon, -15 %) → `wartung` (-30 % Alterung, Bed.: erstes gealtertes Werk `alter_ort`).
- **Netz (10):**
  - Ast Sturm: `sturm` (Bed.: `sturm_erlebt`) → `verstaerkung` (+15 % Kap. auf verstärkten Leitungen), `bereitschaft` (Sturm-Bereitschaft für Bautrupps), `auto` (Sofortreparatur).
  - Ast Kapazität: `trafo` (+50 % Trafo) → `hv` (380 kV) & `verlust` (-30 % Leitungsverlust) → `leittechnik` (+15 % Kap. 110/380 kV) → `smartgrid` (-6 % Abendspitze); `hv` → `seekabel` (110 kV bis 85 km).
- **Erzeugung – Erneuerbar (12):**
  - Wind: `rotor1` (+15 %) → `wind_m` → `rotor2` (+15 %) → `wind_g` → `rotor3` (+15 %).
  - Offshore: `wind_m` → `off` (40 MW); `[off, wind_g]` → `off_g` (90 MW).
  - Solar & Wasser: `solar_m` → `solar_g` (+12 % Sonne); `solar_m` → `wasser_m` (Bed.: `berg_feld`) → `wasser_g`.
  - Speicher: `bat` → `bat_m` → `bat_g` (94 % Wirkungsgrad).
- **Erzeugung – Klassisch (9):**
  - Gas: `gasturbine1` (+12 % Leistung aus gleichem Brennstoff) → `gas_m` → `gasturbine2` (-18 % Gas & CO₂) → `gas_g`.
  - Kohle/CO₂: `gas_m` → `kohle_g` (-15 % CO₂), `braun_g` (-15 % CO₂); `gasturbine2` → `abscheidung` (-40 % CO₂-Kosten, Bed.: `co2_hoch`).
  - Kernkraft: `gas_m` → `atom` → `atom_g`.
- **Handel (8):**
  - Markt: `boerse` → `vertrag` & `investoren` (schaltet fremde Wind-/Solarparks `pw`/`ps` frei) → `ruf` → `grosshandel` (+15 €/MWh Export).
  - Finanzen: `bank` (bessere Zinsen & Limit) → `anleihe_sk` (Bed.: `mw_20`), `foerderung_sk` (Förderkredite & 15 % grüner Bauzuschuss).

**Meilensteine in Regelwerk 2:** 28 Meilensteine (die 16 bestehenden + 12 neue für Größen, Modernisieren, Offshore, grüne Quote, 380 kV, schuldenfreies Wachstum, 200 MW), sodass über 8 Jahre genug Entwicklungspunkte für Spezialisierung (aber nicht blind für alles gleichzeitig!) entstehen.

---

## 6. Finanzierung & Bonität (B5)

- **Bonität (`bonitaet(s)`):** Note `A` bis `E` (Score 0–100 aus Schuldenquote, 3-Monats-Ergebnis, Zuverlässigkeit). Zinsaufschlag p.a.: `A: -1,5 %`, `B: 0 %`, `C: +2,0 %`, `D: +4,5 %`, `E: +8,0 %`.
- **Vier Finanzierungsarten (`kredit_aufnehmen(s, art, ziel_id := "")`):**
  1. `bank`: 1.500 Tsd. € (3.000 mit `bank`), 24 Mon., Annuität, Basis-Zins 10 % p.a., max. 2 (4 mit `bank`).
  2. `projekt`: 75 % der aktuellen Baukosten eines konkreten Kraftwerks `ziel_id`, 48 Mon., Annuität, Basis-Zins 5 % p.a., Kraftwerk haftet (bei Abriss sofortige Resttilgung; max. 1 Projektkredit je Werk).
  3. `anleihe`: 6.000 Tsd. €, 60 Mon., endfällig (monatlich nur Zinsen, Tilgung komplett im letzten Monat), Basis-Zins 6 % p.a., erfordert `anleihe_sk`, `st.mw >= 20`, Bonität mind. `C`, max. 2.
  4. `foerderung`: 70 % der Baukosten eines erneuerbaren Werks/Speichers `ziel_id`, 48 Mon., Basis-Zins 2 % p.a., 10 % Tilgungszuschuss, erfordert `foerderung_sk`, max. 2.
- **Sondertilgung (`sondertilgung(s, idx, betrag := -1.0)`):** Teil- oder Volltilgung jederzeit (`betrag <= 0` = vollständig); bei `anleihe` 2 % Vorfälligkeitsgebühr, sonst kostenlos.

---

## 7. Preise, Verlauf & Sturmvorsorge (B6 & B7)

- **Monatsverlauf (`s.hist`):** In Regelwerk 2 um strukturierte Blöcke erweitert (`einnahmen`, `ausgaben`, `preise`, `bedarf_max`, `reserve`), während alle R1-Felder erhalten bleiben.
- **`ertrag(s, o, d := {})`:** Liefert monatliche Einnahmen, Brennstoff-/CO₂-/PPA-Kosten, Unterhalt (inkl. Alterung), Nettoergebnis, Auslastung (0..1), Zustand und Vergleichswert bei Modernisierung/Neubau.
- **Sturmvorsorge:**
  - Vorwarnung in Monaten `m % 12 == 5` (2 Monate vorher) und `m % 12 == 6` (1 Monat vorher).
  - `gefaehrdet(s)` liefert aktive Leitungen sortiert nach Risiko (`risiko` 0..1, `verstaerkt`, `grund`).
  - `verstaerke_leitung(s, l)`: 35 % Leitungskosten (mit Inflation), setzt `l.verstaerkt = 1`, senkt Sturmgewicht um 75 %.
  - `sturm_bereitschaft(s, anzahl)`: setzt `s.bereitschaft` (max. `bautrupps(s)`), kostet 40 Tsd. €/Trupp im Sturmmonat; jeder bereite Trupp fängt eine getroffene Leitung sofort ab (Ausfallzeit 1 h statt 8 h, Leitung bleibt `ok`).

---

## 8. Drei Schwierigkeiten (`entspannt`, `normal`, `hart`)

| Parameter | Entspannt | Normal | Hart |
|---|---:|---:|---:|
| Startgeld (Tsd. €) | 4.800 | 3.400 | 2.400 |
| Kundenpreis-Multiplikator | 1,08 | 0,94 | 0,84 |
| Zins-Multiplikator | 0,75 | 1,00 | 1,35 |
| Ausfallstrafe (€/MWh) | 120 | 240 | 360 |
| Anschlussfrist Anfragen (Mon.) | 13 | 10 | 7 |
| Bau-/Unterhaltsinflation p.a. | 3,0 % / 2,5 % | 4,5 % / 4,0 % | 6,0 % / 5,5 % |
| Kundenpreis-Inflation p.a. | 2,0 % | 1,5 % | 1,0 % |
| CO₂ Start / jährl. Anstieg (€/t) | 15 / +7 | 25 / +10 | 35 / +14 |
| Alterungs-Ausfallfaktor | 0,6 | 1,0 | 1,4 |

*(Die exakten Werte werden in Schritt B8 per 20×96-Monate-Balancing auf `buchtal` feinjustiert.)*
