# Status: regeln

**Bereit zum Einbauen:** ja (Runde 1 komplett, `5eda9d0`) · **Regelwerk 2 bereit:** Zwischenstand B1–B4 (Größen, Zeit/CO₂, Alterung, 44-Knoten-Skilltree fertig, 61 OK, 0 Fehler) · **Menü bereit:** nein

## Fertig
- **Runde 1 (Schritte 1–10):** Alle Regeln 1:1 zum Web-Prototyp, 48 Prüfungen (0 Abweichungen), `heute` ~26–30 ms, `bilanz`/`vorschau` ~0,1 ms.
- **Runde 2 – Teil A (`21313a4`):** `pruefen.yml` (Run `51235499086`, grün) und `windows.yml` (Run `51235499088`, grün, Artefakt `Gridmaster-Windows`).
- **Runde 2 – B0 (`84fa7d0`):** `docs/status/entwurf-regelwerk2.md`.
- **Runde 2 – B1 (`8c0501e`):** 14 neue Kraftwerksgrößen, `darf_ausbauen`, `baue_aus`, `ausbaukosten`, `bauarten`, `groessen_fuer`.
- **Runde 2 – B2 & B3 (`8a7cbec`):** Jährliche Inflation, steigender CO₂-Preis, Alterung & Modernisieren (`zustand`, `darf_modernisieren`, `modernisiere`, `modernisierungskosten`).
- **Runde 2 – B4 (Entwicklung):** 44-Knoten-Skilltree in `spiel/regeln/entwicklung.gd` (`Regeln.entwicklung()`, `Regeln.firma(s)`, `Regeln.meilensteine(s)` mit 27 R2-Meilensteinen) über `Bau`, `Netz`, `Erzeugung` (*Erneuerbar* + *Klassisch*) und `Handel`. Verzweigungen mit Mehrfach-Eltern, mehrstufige Rotoren I–III und Gasturbinen/GuD, sichtbare Erfahrungsbedingungen (`sturm_erlebt`, `alter_ort`, `co2_hoch`, `mw`, `feld_typ`), „Private Investoren“ schaltet `pw`/`ps` frei. 61 OK, 0 Fehler.

## Offen
- Runde 2 – B5: Finanzierung (4 Arten, Bonität A–E, Sondertilgung)
- Runde 2 – B6 & B7: Preise/Verlauf, `ertrag(s, o)`, Sturmvorsorge
- Runde 2 – C: Hauptmenü, Spielstände, Optionen, Pausemenü (`spiel/menue/`)
- Runde 2 – B8 & B9: Balancing 3 Schwierigkeiten (20×96 auf `buchtal`), `REGELWERK2.md`
- Runde 2 – D: Eigene Ideen (`spiel/daten/ideen.json`)

## Selbst entschieden
- Regelwerk 2 strikt über `s.regelwerk >= 2` gekapselt; Regelwerk 1 unverändert.
- Alle 14 neuen Größen liegen mit `rw: 2`, `modell`, `stufe`, `naechste` in `Regeln.arten()`; `Regeln.bauarten(s)` filtert nach `s.regelwerk`.
- Alterungsausfall setzt das betroffene Kraftwerk für einen Monat auf `st = "defekt"` mit Notfall-Reparaturkosten (`3× Unterhalt`), danach selbsttätig wieder `ok`.
- 44 Fähigkeiten (genau im Zielkorridor 35–45) mit Baumkoordinaten `(x, y)`, `eltern`, `bedingung`, `kosten`/`c`, `symbol`, `abt` und `zweig`.

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die neuen Schlüssel in `spiel/regeln/TEXTSCHLUESSEL.md` übernehmen.

## Nicht getestet
- Schritte B5–B9, C und D noch in Arbeit.
