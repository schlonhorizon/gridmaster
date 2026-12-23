# Status: regeln

**Bereit zum Einbauen:** ja (vollständiger Vertrag aus `docs/SCHNITTSTELLEN.md` inkl. `bilanz`, `vorschau` und Optimierung, ab Commit `523f129` bzw. aktuellem Stand auf `agent/regeln`)

## Fertig
- Schritt 1 (Gerüst und Prüflauf): `spiel/regeln/regeln.gd` mit allen Vertragsfunktionen aus `docs/SCHNITTSTELLEN.md`, aufgeteilt in `daten.gd`, `land.gd`, `bauen.gd`, `netz.gd`, `ablauf.gd`, `bilanz.gd`, `TEXTSCHLUESSEL.md` und Prüflauf `spiel/tests/pruefe.gd`.
- Schritt 2 (Land): 32-Bit-Zufall (`zufall`, `rs` bitgenau wie JS `R(s)`), `hash_wert`, `noise`, Felder, `hoehe`, `fluss_abstand`, `gelaende`, `wind`, `sonne`, `einrasten`, `hat_wasser`, `nachbar`. Gegen alle 441 Proben in `land.json` geprüft: max. Abweichung 0,0000005.
- Schritt 3 (Bauen): `darf_bauen`, `baue`, `plane_leitung`, `baue_leitung`, `repariere`, `nimm_zurueck`, `reisse_ab`, `darf_feld`, `kaufe_feld`, `darf_lernen`, `lerne`, `kredit`, `vertrag`, `anfrage_erzeugen`, `antworte`. Gegen alle 8 `rechnung_*.json` geprüft: 640 Bauplatz-Proben und 480 Leitungsplan-Proben mit 0 Abweichungen.
- Schritt 4 (Netz und Tag): `loese` (Minimale-Kosten-Fluss), `rechne_tag`, `heute`, `ausblick`, `kritisch`, `ergebnis`, `erreichbar`. Gegen alle 8 `stand_*.json`/`rechnung_*.json` geprüft: max. Abweichung 0,000001 bei `heute`/`ausblick`, 0 Abweichungen bei `kritisch`.
- Schritt 5 (Ganzer Verlauf, Commit `523f129`): `neues_spiel`, `wetter`, `sturm`, `verbinde_kunden`, `ziele_pruefen`, `monat_weiter`. Gegen `verlauf_77.json` (60 Monate) und `verlauf_231.json` (60 Monate) geprüft: `max_cash=0.000000`, `max_tag=0.000000`.
- Schritt 6 (Neues: `bilanz` & `vorschau`, Commit `fedabda`): `Regeln.bilanz(s, h := 12.0, mit_netz := true)` und `Regeln.vorschau(s, aktion, h := 12.0)` für `ort`, `bauen`, `anfrage`. `bilanz` (ohne `kommt_an`) ~0,08–0,11 ms, `vorschau` ~0,10 ms (Ziel < 2 ms).
- Schritt 7 (Tempo): Graph-Wiederverwendung über alle 24 Stunden, kompakte Knotenvergabe ohne überflüssige Zwischenknoten bei einzelner Spannungsebene, Primal-Dual-Dijkstra mit Johnson-Potenzialen statt SPFA, einmaliger Graphbau in `kritisch`, 4-Jahreszeiten-Profilsummierung in `ausblick`. Gemessen auf `stand_77_m50`:
  - `heute`: **45,57 ms → 26,27 ms** (Median, Ziel < 60 ms)
  - `ausblick`: **6,76 ms → 1,52 ms**
  - `kritisch`: **73,78 ms → 29,75 ms**
  - Alle 48 Prüfungen weiterhin 0 Fehler (`max_cash=0.000000`, `max_tag=0.000000`).

## Offen
- Schritt 8: Automatische Prüfung (`.github/workflows/pruefen.yml`)
- Schritt 9: Windows-Version (`.github/workflows/windows.yml`, `spiel/export_presets.cfg`)
- Schritt 10: Automatischer Spieler (`spiel/tests/spieler.gd`, `docs/status/balancing.md`)

## Selbst entschieden
- Regeln auf sechs Untermodule aufgeteilt (`daten.gd`, `land.gd`, `bauen.gd`, `netz.gd`, `ablauf.gd`, `bilanz.gd`) mit `Regeln` (`regeln.gd`) als reiner statischer Fassade.
- `meilensteine()` liefert reine Daten (`id`, `n`, `d`); die Bedingungsprüfung liegt in `RegelnDaten.ziel_erfuellt`.
- Alle Gründe und Fehlermeldungen folgen einheitlich dem Schema `grund.<schluessel>` bzw. `grund.<schluessel>|arg1|...`, dokumentiert in `spiel/regeln/TEXTSCHLUESSEL.md`.
- `js_round` rundet wie JS `Math.round` (`floor(x + 0.5)`) statt GDScript-`round`, damit negative Koordinaten beim Bauraster (`einrasten`) exakt übereinstimmen.
- `kritisch()` verwendet `int`-Leitungsnummern als Dictionary-Schlüssel (gemäß `docs/SCHNITTSTELLEN.md`).
- `bilanz()` bietet optionales `mit_netz: bool = true`, sodass die UI für schnelle Maus-Vorschau auch `bilanz(s, h, false)` unter 0,1 ms nutzen kann. `bedarf_jetzt` interpoliert linear bei Nachkomma-Stunden `h`.
- Minimale-Kosten-Fluss per Primal-Dual-Dijkstra mit Johnson-Potenzialen (initiale Potenziale `0` überall, `-1500` an der Senke) statt SPFA; liefert identische optimale Flüsse bei deutlich geringerer Laufzeit.
- Hinweis zu `verlauf_*.json`: `referenz/web-prototyp/test/pruefdaten.js` speicherte `danach.px` als Live-Referenz auf `s.px`, sodass alle Monate dort den Endwert von Monat 59 tragen. Der Prüflauf prüft `px` am Ende von Monat 59 direkt; die Zwischenmonate sind implizit über `fuels`, `impc` und `cash` (0,000000 Abweichung) abgesichert.

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die in `spiel/regeln/TEXTSCHLUESSEL.md` gelisteten Schlüssel `grund.*` in `texte.json` eintragen.

## Nicht getestet
- Schritte 8 bis 10 noch nicht umgesetzt.
