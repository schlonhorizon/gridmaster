# Status: regeln

**Bereit zum Einbauen:** ja (Runde 1 komplett, `5eda9d0`) · **Regelwerk 2 bereit:** Zwischenstand B1–B7 komplett (70 OK, 0 Fehler; Balancing B8 und `REGELWERK2.md` folgen nach Teil C) · **Menü bereit:** nein

## Fertig
- **Runde 1 (Schritte 1–10):** Alle Regeln 1:1 zum Web-Prototyp, 48 Prüfungen (0 Abweichungen), `heute` ~26–30 ms, `bilanz`/`vorschau` ~0,1 ms.
- **Runde 2 – Teil A (`21313a4`):** `pruefen.yml` (grün) und `windows.yml` (grün, Artefakt `Gridmaster-Windows`).
- **Runde 2 – B0 (`84fa7d0`):** `docs/status/entwurf-regelwerk2.md`.
- **Runde 2 – B1 (`8c0501e`):** 14 neue Kraftwerksgrößen, `darf_ausbauen`, `baue_aus`, `ausbaukosten`, `bauarten`, `groessen_fuer`.
- **Runde 2 – B2 & B3 (`8a7cbec`):** Jährliche Inflation, steigender CO₂-Preis, Alterung & Modernisieren (`zustand`, `darf_modernisieren`, `modernisiere`).
- **Runde 2 – B4 (`0ce3131`):** 44-Knoten-Skilltree (`spiel/regeln/entwicklung.gd`, 27 R2-Meilensteine), sichtbare Erfahrungsbedingungen, Private Investoren.
- **Runde 2 – B5 (`ed17e8b`):** 4 Finanzierungsarten (`bank`, `projekt` inkl. Haftung, `anleihe`, `foerderung`), Bonität A–E, Sondertilgung (`spiel/regeln/finanz.gd`).
- **Runde 2 – B6 & B7 (Verlauf, Ertrag & Sturmvorsorge):** Erweiterter Monatsverlauf in `s.hist` (`einnahmen`, `ausgaben`, `preise`, `bedarf_max`, `reserve`), `ertrag(s, o, d := {})` für Kunden/Kraftwerke/Grenzen/Netz inkl. Modernisierungsempfehlung, Sturmvorsorge mit 2-Monats-Vorlauf (`sturm_vorlauf`, `warn_nah`), `gefaehrdet(s)`, Leitungsverstärkung (`verstaerke_leitung`) und Bautrupp-Bereitschaft (`sturm_bereitschaft`, verkürzt abgefangene Ausfälle auf 1 Stunde ohne `aus`-Status). 70 OK, 0 Fehler.

## Offen
- Runde 2 – C: Hauptmenü, Spielstände, Optionen, Pausemenü (`spiel/menue/`)
- Runde 2 – B8 & B9: Balancing 3 Schwierigkeiten (20×96 auf `buchtal`), `REGELWERK2.md`
- Runde 2 – D: Eigene Ideen (`spiel/daten/ideen.json`)

## Selbst entschieden
- Regelwerk 2 strikt über `s.regelwerk >= 2` gekapselt; Regelwerk 1 unverändert.
- Alle 14 neuen Größen liegen mit `rw: 2`, `modell`, `stufe`, `naechste` in `Regeln.arten()`; `Regeln.bauarten(s)` filtert nach `s.regelwerk`.
- Alterungsausfall setzt das betroffene Kraftwerk für einen Monat auf `st = "defekt"` mit Notfall-Reparaturkosten (`3× Unterhalt`), danach selbsttätig wieder `ok`.
- 44 Fähigkeiten mit Baumkoordinaten `(x, y)`, `eltern`, `bedingung`, `kosten`/`c`, `symbol`, `abt` und `zweig`.
- Sondertilgung bei `bank`/`projekt`/`foerderung` kostenlos, bei `anleihe` 2 % Vorfälligkeitsgebühr; bei Teiltilgung wird die Annuität sofort neu berechnet.
- Leitungsverstärkung wirkt sofort (35 % Leitungskosten, -75 % Sturmgewicht); Bautrupp-Bereitschaft kostet 40 Tsd. € je Trupp im Sturmmonat und fängt je 1 Treffer ab (1 h Ausfall statt 8 h, Leitung bleibt `ok`).

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die neuen Schlüssel in `spiel/regeln/TEXTSCHLUESSEL.md` übernehmen.

## Nicht getestet
- Schritte C, B8, B9 und D noch in Arbeit.
