# Status: regeln

**Bereit zum Einbauen:** ja (Runde 1 komplett, `5eda9d0`) · **Regelwerk 2 bereit:** nein (in Arbeit, Entwurf fertig) · **Menü bereit:** nein

## Fertig
- **Runde 1 (Schritte 1–10):** Alle Regeln 1:1 zum Web-Prototyp, 48 Prüfungen (0 Abweichungen), `heute` ~26 ms, `bilanz`/`vorschau` ~0,1 ms, Balancing-Auswertung in `docs/status/balancing.md`.
- **Runde 2 – Teil A (GitHub-Workflows, Commit `21313a4`):** `pruefen.yml` und `windows.yml` auf gültige YAML-Blöcke (`run: |`) umgestellt, `windows.yml` auch für `agent/regeln` aktiviert. Beide Läufe auf GitHub Actions **grün**:
  - `pruefen.yml` (Run `51235499086`, 22 s, alle 48 Prüfungen OK)
  - `windows.yml` (Run `51235499088`, 50 s, Artefakt `Gridmaster-Windows` mit `Gridmaster.exe` hochgeladen)
- **Runde 2 – Entwurf Regelwerk 2:** `docs/status/entwurf-regelwerk2.md` erstellt (Größen & Ausbauen, Inflation & CO₂, Alterung & Modernisieren, 42-Knoten-Skilltree, 4 Finanzierungsarten + Bonität A–E, Preis-/Ertragsverlauf, Sturmvorsorge, 3 Schwierigkeiten).

## Offen
- Runde 2 – B1 bis B7: Umsetzung Regelwerk 2 (Größen, Zeit/CO₂, Alterung, Skilltree, Finanzierung, Preise/Verlauf, Sturmvorsorge)
- Runde 2 – C: Hauptmenü, Spielstände, Optionen, Pausemenü (`spiel/menue/`)
- Runde 2 – B8 & B9: Balancing 3 Schwierigkeiten (20×96 auf `buchtal`), `REGELWERK2.md`
- Runde 2 – D: Eigene Ideen (`spiel/daten/ideen.json`)

## Selbst entschieden
- Regelwerk 2 bleibt strikt über `s.regelwerk == 2` gekapselt; Regelwerk 1 (`s.regelwerk == 1`, Standard bei `neues_spiel(seed)`) bleibt unverändert.
- Alle 14 neuen Kraftwerksgrößen bekommen eigene Schlüssel (`wind_m`, `wind_g`, `solar_m`, `solar_g`, `wasser_m`, `wasser_g`, `off_g`, `bat_m`, `bat_g`, `gas_m`, `gas_g`, `kohle_g`, `braun_g`, `atom_g`) und liegen mit `rw: 2`, `modell`, `stufe` und `naechste` in `Regeln.arten()`, damit `Regeln.arten()[o.k]` immer direkt funktioniert.
- Einzelne Wartungsregler je Werk verworfen (reine Verwaltung); stattdessen klare Entscheidung zwischen Modernisieren (günstiger, aber gedeckelter Maximalzustand), Ausbauen und Neubau.

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die Schlüssel in `spiel/regeln/TEXTSCHLUESSEL.md` (wird im Zuge von B1–B7 erweitert) in `texte.json` übernehmen.

## Nicht getestet
- Regelwerk 2 und Menü noch nicht umgesetzt.
