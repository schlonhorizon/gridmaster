# Status: regeln

**Bereit zum Einbauen:** ja (alle 10 Schritte abgeschlossen, vollständiger Vertrag aus `docs/SCHNITTSTELLEN.md` inkl. `bilanz`, `vorschau` und Optimierung, bereit ab Commit `523f129` bzw. aktuellem Stand auf `agent/regeln`)

## Fertig
- Schritt 1 (Gerüst und Prüflauf): `spiel/regeln/regeln.gd` mit allen Vertragsfunktionen aus `docs/SCHNITTSTELLEN.md`, aufgeteilt in `daten.gd`, `land.gd`, `bauen.gd`, `netz.gd`, `ablauf.gd`, `bilanz.gd`, `TEXTSCHLUESSEL.md` und Prüflauf `spiel/tests/pruefe.gd`.
- Schritt 2 (Land): 32-Bit-Zufall (`zufall`, `rs` bitgenau wie JS `R(s)`), `hash_wert`, `noise`, Felder, `hoehe`, `fluss_abstand`, `gelaende`, `wind`, `sonne`, `einrasten`, `hat_wasser`, `nachbar`. Gegen alle 441 Proben in `land.json` geprüft: max. Abweichung 0,0000005.
- Schritt 3 (Bauen): `darf_bauen`, `baue`, `plane_leitung`, `baue_leitung`, `repariere`, `nimm_zurueck`, `reisse_ab`, `darf_feld`, `kaufe_feld`, `darf_lernen`, `lerne`, `kredit`, `vertrag`, `anfrage_erzeugen`, `antworte`. Gegen alle 8 `rechnung_*.json` geprüft: 640 Bauplatz-Proben und 480 Leitungsplan-Proben mit 0 Abweichungen.
- Schritt 4 (Netz und Tag): `loese` (Minimale-Kosten-Fluss), `rechne_tag`, `heute`, `ausblick`, `kritisch`, `ergebnis`, `erreichbar`. Gegen alle 8 `stand_*.json`/`rechnung_*.json` geprüft: max. Abweichung 0,000001 bei `heute`/`ausblick`, 0 Abweichungen bei `kritisch`.
- Schritt 5 (Ganzer Verlauf, Commit `523f129`): `neues_spiel`, `wetter`, `sturm`, `verbinde_kunden`, `ziele_pruefen`, `monat_weiter`. Gegen `verlauf_77.json` (60 Monate) und `verlauf_231.json` (60 Monate) geprüft: `max_cash=0.000000`, `max_tag=0.000000`.
- Schritt 6 (Neues: `bilanz` & `vorschau`, Commit `fedabda`): `Regeln.bilanz(s, h := 12.0, mit_netz := true)` und `Regeln.vorschau(s, aktion, h := 12.0)` für `ort`, `bauen`, `anfrage`. `bilanz` (ohne `kommt_an`) ~0,1 ms, `vorschau` ~0,1 ms (Ziel < 2 ms).
- Schritt 7 (Tempo, Commit `db2ff97`): Graph-Wiederverwendung über alle 24 Stunden, kompakte Knotenvergabe, Primal-Dual-Dijkstra mit Johnson-Potenzialen, einmaliger Graphbau in `kritisch`, 4-Jahreszeiten-Profilsummierung in `ausblick`. Gemessen auf `stand_77_m50`: `heute` ~26–34 ms (vorher 45,6 ms, Ziel < 60 ms), `ausblick` ~1,5 ms (vorher 6,8 ms), `kritisch` ~30 ms (vorher 73,8 ms).
- Schritt 8 (Automatische Prüfung, Commit `7310110`): `.github/workflows/pruefen.yml` angelegt (lädt Godot 4.8 mit Cache, importiert `spiel/`, prüft Projektstart `--quit-after 5` und startet `res://tests/pruefe.gd`).
- Schritt 9 (Windows-Version, Commit `ab16c89`): `spiel/export_presets.cfg` (`Windows Desktop`, `embed_pck=true`, `include_filter="*.json"`, `exclude_filter="tests/*"`) und `.github/workflows/windows.yml` (`workflow_dispatch` + Push auf `main`, Export nach `export/Gridmaster.exe` als Artefakt `Gridmaster-Windows`). Lokal getestet per `--export-pack` (108 KB `.pck` mit allen Karten/Texten/Skripten, ohne `tests/*`).
- Schritt 10 (Automatischer Spieler): `spiel/tests/spieler.gd` (Nachbau von `klug.js` + `bots.js`, parallelisiert über `WorkerThreadPool`), 20 Spiele × 96 Monate auf `buchtal` erfolgreich durchgelaufen (0/20 Pleiten, Dauerhaft ≥ 2.000 Tsd. € im Median ab Monat 12, Jahr-8-Kasse Ø 337.419 Tsd. €), Ergebnisse und gekennzeichnete Vorschläge in `docs/status/balancing.md`.

## Offen
- Keine offenen Punkte aus `docs/auftraege/01-regeln.md`.

## Selbst entschieden
- Regeln auf sechs Untermodule aufgeteilt (`daten.gd`, `land.gd`, `bauen.gd`, `netz.gd`, `ablauf.gd`, `bilanz.gd`) mit `Regeln` (`regeln.gd`) als reiner statischer Fassade.
- `meilensteine()` liefert reine Daten (`id`, `n`, `d`); die Bedingungsprüfung liegt in `RegelnDaten.ziel_erfuellt`.
- Alle Gründe und Fehlermeldungen folgen einheitlich dem Schema `grund.<schluessel>` bzw. `grund.<schluessel>|arg1|...`, dokumentiert in `spiel/regeln/TEXTSCHLUESSEL.md`.
- `js_round` rundet wie JS `Math.round` (`floor(x + 0.5)`) statt GDScript-`round`, damit negative Koordinaten beim Bauraster (`einrasten`) exakt übereinstimmen.
- `kritisch()` verwendet `int`-Leitungsnummern als Dictionary-Schlüssel (gemäß `docs/SCHNITTSTELLEN.md`).
- `bilanz()` bietet optionales `mit_netz: bool = true`, sodass die UI für schnelle Maus-Vorschau auch `bilanz(s, h, false)` unter 0,1 ms nutzen kann. `bedarf_jetzt` interpoliert linear bei Nachkomma-Stunden `h`.
- Minimale-Kosten-Fluss per Primal-Dual-Dijkstra mit Johnson-Potenzialen statt SPFA; liefert identische optimale Flüsse bei deutlich geringerer Laufzeit.
- Windows-Export: `binary_format/embed_pck=true` für eine einzelne ausführbare `Gridmaster.exe`, `include_filter="*.json"` für Karten und `texte.json`, `exclude_filter="tests/*"` damit Prüfdaten nicht ins fertige Spiel gelangen.
- `spieler.gd` nutzt `WorkerThreadPool.add_group_task`, um die 20 Partien parallel über alle Kerne auszuführen (beweist zugleich die Thread-Sicherheit von `Regeln` im realen Dauerbetrieb).
- Hinweis zu `verlauf_*.json`: `referenz/web-prototyp/test/pruefdaten.js` speicherte `danach.px` als Live-Referenz auf `s.px`, sodass alle Monate dort den Endwert von Monat 59 tragen. Der Prüflauf prüft `px` am Ende von Monat 59 direkt; die Zwischenmonate sind implizit über `fuels`, `impc` und `cash` (0,000000 Abweichung) abgesichert.

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die in `spiel/regeln/TEXTSCHLUESSEL.md` gelisteten Schlüssel `grund.*` in `texte.json` eintragen.

## Nicht getestet
- GitHub-Actions-Läufe von `.github/workflows/pruefen.yml` und `.github/workflows/windows.yml` auf `ubuntu-latest`.
- Voller Windows-`.exe`-Export (lokal fehlten die Godot-4.8-Exportvorlagen unter `%APPDATA%/Godot/export_templates/4.8.stable/`; `--export-pack` wurde lokal erfolgreich getestet).
