# Status: regeln

**Bereit zum Einbauen:** ja (Runde 1 komplett, `5eda9d0`) · **Regelwerk 2 bereit:** Zwischenstand B1–B7 komplett (73 OK, 0 Fehler; B8/B9 folgen) · **Menü bereit:** ja (Technik, Szenen, Spielstände, Optionen, Pausemenü & `MENUE.md` fertig; bindet `res://ui/stil/stil.gd` automatisch ein, sobald `agent/welt` „Stil bereit: ja“ meldet)

## Fertig
- **Runde 1 (Schritte 1–10):** Alle Regeln 1:1 zum Web-Prototyp, 48 Prüfungen (0 Abweichungen), `heute` ~26 ms, `bilanz`/`vorschau` ~0,1 ms.
- **Runde 2 – Teil A (`21313a4`):** `pruefen.yml` (grün) und `windows.yml` (grün, Artefakt `Gridmaster-Windows`).
- **Runde 2 – B0–B7 (`84fa7d0` bis `a605220`):** Entwurf, 14 Kraftwerksgrößen & Ausbauen, Inflation & CO₂-Preis, Alterung & Modernisieren, 44-Knoten-Skilltree + 27 R2-Meilensteine, 4 Finanzierungsarten + Bonität A–E + Sondertilgung, Preis-/Ertragsverlauf (`ertrag`), Sturmvorsorge (`sturm_vorlauf`, `gefaehrdet`, Verstärkung, Bereitschaft).
- **Runde 2 – Teil C (Hauptmenü, Spielstände, Optionen, Pausemenü):**
  - `spiel/menue/hauptmenue.tscn` + `hauptmenue.gd` vor lebendiger 3D-Welt (`hintergrund_welt.gd`: `buchtal` mit gleitender Kamera und Tag/Nacht-Lauf).
  - `spiel/menue/neues_spiel_panel.gd`: Kartenauswahl (`buchtal` + `nordland` als „Später“ gesperrt, Relief-Vorschau), Firmenname, 3 Schwierigkeiten mit ehrlicher Beschreibung, Regelwerk 2 als Standard.
  - `spiel/menue/spielstaende.gd` + `spielstaende_panel.gd`: Mehrere Plätze mit Bild/Datum/Geld, Schnellspeichern, 3 rotierende Autosaves, Löschen mit Rückfrage, automatische Übernahme aus `user://spielstand.json`, Versionierung, Absturzsicherheit bei defekten Dateien.
  - `spiel/menue/optionen.gd` + `optionen_panel.gd`: Bild (Monitor, Auflösung, Modus, VSync, FPS, Qualität, Schatten, MSAA, SSAO, 10-Sekunden-„Behalten?“-Rücksprung), Oberfläche (Skala 70–150 %, Animationen, Kameratempo, Rand-Scrollen), Ton (Busse `Musik`/`Effekte`/`Umgebung`), Steuerung (alle Tasten änderbar + Zurücksetzen), Spiel (Autosave-Abstand, Pause bei Ereignissen). Sofort wirksam, gespeichert in `user://optionen.cfg`.
  - `spiel/menue/pausemenue.tscn` + `pausemenue.gd`, `spiel/menue/uebergabe.gd`, `spiel/menue/MENUE.md`, `spiel/menue/menue_texte.gd` + `menue_texte_standard.json`.
  - Design-System-Konformität: 0 Farbwerte, 0 Schriftgrößen, 0 `StyleBoxFlat.new()` in `spiel/menue/`. Beide Szenen starten headless fehlerfrei. 73 OK, 0 Fehler.

## Offen
- Runde 2 – B8 & B9: Balancing 3 Schwierigkeiten (20×96 auf `buchtal`), `spiel/regeln/REGELWERK2.md`
- Runde 2 – D: Eigene Ideen (`spiel/daten/ideen.json`)

## Selbst entschieden
- Da `origin/agent/welt` zum Zeitpunkt von Teil C noch kein „Stil bereit: ja“ meldete, nutzt `spiel/menue/` gemäß `docs/DESIGN.md` ausschließlich `theme_type_variation` (`KnopfHaupt`, `KnopfLeise`, `Zahl`, `Beschriftung`, `Fenster`, `Zeile`) ohne eigene Farbwerte/Schriftgrößen/`StyleBoxFlat.new()` und lädt `res://ui/stil/stil.gd` automatisch, sobald vorhanden.
- Alle sichtbaren Menü-Texte liegen in `spiel/menue/menue_texte_standard.json` und werden vorrangig aus `spiel/daten/texte.json` überschrieben.
- `MenueUebergabe` arbeitet statisch ohne Pflicht-Autoload in `project.godot`.

## Wünsche an andere
- Bereich Welt (`spiel/daten/texte.json`): Die Schlüssel aus `spiel/regeln/TEXTSCHLUESSEL.md` und `spiel/menue/menue_texte_standard.json` übernehmen.
- Bereich Welt (`spiel/project.godot` & `spiel/welt/start.gd`): Startszene auf `res://menue/hauptmenue.tscn` umstellen und Übergabe laut `spiel/menue/MENUE.md` einbinden.

## Nicht getestet
- Grafisches Aussehen von `spiel/menue/` im finalen Entwurf-H-Theme (wartet auf `Stil bereit: ja` aus `agent/welt`).
- Schritte B8, B9 und D noch in Arbeit.
