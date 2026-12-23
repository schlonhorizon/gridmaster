# Status: regeln

**Bereit zum Einbauen:** ja (Runde 1 komplett, `5eda9d0`) · **Regelwerk 2 bereit:** Zwischenstand B1 (Größen & Ausbauen fertig, 53 OK, 0 Fehler) · **Menü bereit:** nein

## Fertig
- **Runde 1 (Schritte 1–10):** Alle Regeln 1:1 zum Web-Prototyp, 48 Prüfungen (0 Abweichungen), `heute` ~26–30 ms, `bilanz`/`vorschau` ~0,1 ms.
- **Runde 2 – Teil A (GitHub-Workflows, `21313a4`):** `pruefen.yml` (Run `51235499086`, grün) und `windows.yml` (Run `51235499088`, grün, Artefakt `Gridmaster-Windows`).
- **Runde 2 – B0 (Entwurf, `84fa7d0`):** `docs/status/entwurf-regelwerk2.md`.
- **Runde 2 – B1 (Größen & Ausbauen):** 14 neue Größen (`wind_m/g`, `solar_m/g`, `wasser_m/g`, `off_g`, `bat_m/g`, `gas_m/g`, `kohle_g`, `braun_g`, `atom_g`) in `Regeln.arten()` mit `rw: 2`, `modell`, `stufe`, `naechste`, `co2`, `leben`. `neues_spiel(seed, regelwerk := 1, schwierigkeit := "normal")`, `darf_ausbauen(s, o)`, `baue_aus(s, o)`, `ausbaukosten(s, o)`, `bauarten(s)`, `groessen_fuer(basis)`. Speicher-Größen voll im Netzsolver unterstützt. Alle 48 R1-Prüfungen + 5 neue R2-Prüfungen bestanden (53 OK, 0 Fehler).

## Offen
- Runde 2 – B2 & B3: Zeit, Inflation, CO₂-Preis, Alterung & Modernisieren
- Runde 2 – B4: 42-Knoten-Skilltree (`entwicklung`)
- Runde 2 – B5: Finanzierung (4 Arten, Bonität A–E, Sondertilgung)
- Runde 2 – B6 & B7: Preise/Verlauf, `ertrag(s, o)`, Sturmvorsorge
- Runde 2 – C: Hauptmenü, Spielstände, Optionen, Pausemenü (`spiel/menue/`)
- Runde 2 – B8 & B9: Balancing 3 Schwierigkeiten (20×96 auf `buchtal`), `REGELWERK2.md`
- Runde 2 – D: Eigene Ideen (`spiel/daten/ideen.json`)

## Selbst entschieden
- Regelwerk 2 strikt über `s.regelwerk >= 2` gekapselt; Regelwerk 1 unverändert.
- Alle 14 neuen Größen liegen mit `rw: 2`, `modell`, `stufe`, `naechste` in `Regeln.arten()`, damit `Regeln.arten()[o.k]` immer funktioniert; `Regeln.bauarten(s)` filtert nach `s.regelwerk`.

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die neuen Schlüssel in `spiel/regeln/TEXTSCHLUESSEL.md` übernehmen.

## Nicht getestet
- Schritte B2–B9, C und D noch in Arbeit.
