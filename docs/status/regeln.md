# Status: regeln

**Bereit zum Einbauen:** ja (Runde 1 komplett, `5eda9d0`) · **Regelwerk 2 bereit:** Zwischenstand B1–B3 (Größen, Zeit/CO₂, Alterung fertig, 56 OK, 0 Fehler) · **Menü bereit:** nein

## Fertig
- **Runde 1 (Schritte 1–10):** Alle Regeln 1:1 zum Web-Prototyp, 48 Prüfungen (0 Abweichungen), `heute` ~26–30 ms, `bilanz`/`vorschau` ~0,1 ms.
- **Runde 2 – Teil A (`21313a4`):** `pruefen.yml` (Run `51235499086`, grün) und `windows.yml` (Run `51235499088`, grün, Artefakt `Gridmaster-Windows`).
- **Runde 2 – B0 (`84fa7d0`):** `docs/status/entwurf-regelwerk2.md`.
- **Runde 2 – B1 (`8c0501e`):** 14 neue Kraftwerksgrößen (`wind_m/g`, `solar_m/g`, `wasser_m/g`, `off_g`, `bat_m/g`, `gas_m/g`, `kohle_g`, `braun_g`, `atom_g`), `darf_ausbauen`, `baue_aus`, `ausbaukosten`, `bauarten`, `groessen_fuer`.
- **Runde 2 – B2 & B3 (Zeit, CO₂ & Alterung):** Jährliche Bau-, Unterhalts- und Reparatur-Inflation (schneller als Kundenpreis-Steigerung), steigender CO₂-Preis mit getrennter Ausweisung (`D.co2c`) und Merit-Order-Wirkung, Alterung mit Leistungsabfall/Unterhaltsanstieg/Ausfallrisiko (`zustand`, `darf_modernisieren`, `modernisiere`, `modernisierungskosten`, Deckel 0,92/0,84 nach Modernisierung). 56 OK, 0 Fehler.

## Offen
- Runde 2 – B4: 42-Knoten-Skilltree (`entwicklung`) & R2-Meilensteine
- Runde 2 – B5: Finanzierung (4 Arten, Bonität A–E, Sondertilgung)
- Runde 2 – B6 & B7: Preise/Verlauf, `ertrag(s, o)`, Sturmvorsorge
- Runde 2 – C: Hauptmenü, Spielstände, Optionen, Pausemenü (`spiel/menue/`)
- Runde 2 – B8 & B9: Balancing 3 Schwierigkeiten (20×96 auf `buchtal`), `REGELWERK2.md`
- Runde 2 – D: Eigene Ideen (`spiel/daten/ideen.json`)

## Selbst entschieden
- Regelwerk 2 strikt über `s.regelwerk >= 2` gekapselt; Regelwerk 1 unverändert.
- Alle 14 neuen Größen liegen mit `rw: 2`, `modell`, `stufe`, `naechste` in `Regeln.arten()`, damit `Regeln.arten()[o.k]` immer funktioniert; `Regeln.bauarten(s)` filtert nach `s.regelwerk`.
- Alterungsausfall setzt das betroffene Kraftwerk für einen Monat auf `st = "defekt"` mit Notfall-Reparaturkosten (`3× Unterhalt`), danach selbsttätig wieder `ok` (vermeidet Klick-Verwaltung).

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die neuen Schlüssel in `spiel/regeln/TEXTSCHLUESSEL.md` übernehmen.

## Nicht getestet
- Schritte B4–B9, C und D noch in Arbeit.
