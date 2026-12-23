# Auftrag: Regeln

Branch `agent/regeln`. Du überträgst die Regeln des Web-Prototyps nach GDScript und beweist mit Prüfdaten, dass sie dasselbe rechnen.

**Vorlage:** `referenz/web-prototyp/regeln.js` und `karte.js`. **Vertrag:** `docs/SCHNITTSTELLEN.md`.

## Schritte
1. **Gerüst und Prüflauf.** `spiel/regeln/regeln.gd` mit allen Funktionen aus dem Vertrag. Größere Teile in eigene Dateien im selben Ordner. `spiel/tests/pruefe.gd` läuft mit `godot --headless --path spiel -s res://tests/pruefe.gd`, zeigt je Prüfung OK oder Fehler und endet bei Fehlern mit Exitcode 1.
2. **Land.** Zufall, `hash`, `noise`, Felder, Höhe, Fluss, Wind, Sonne, Raster. Prüfung gegen `land.json`, Toleranz 0,0001.
   Falle: `Math.imul` und `|0` rechnen mit 32 Bit und Vorzeichen, GDScript mit 64 Bit. Die Funktion `R(s)` muss den Zustand `rs` exakt treffen.
3. **Bauen.** `darf_bauen`, `plane_leitung`. Prüfung gegen `bauplaetze` und `leitungsplaene` in `rechnung_*.json`. Die Prüfdaten enthalten deutsche Sätze, du lieferst Textschlüssel: Prüfe, ob es geht oder nicht, und ordne die Sätze einmal den Schlüsseln zu.
4. **Netz und Tag.** `heute`, `ausblick`, `kritisch`. Prüfung gegen `rechnung_*.json` mit `stand_*.json` als Eingabe. Summen je Stunde, Geldwerte und Versorgung je Kunde auf 0,001 genau. Einzelne Leitungsflüsse dürfen abweichen, wenn es mehrere gleich gute Wege gibt.
5. **Ganzer Verlauf.** `verlauf_77.json` und `verlauf_231.json` enthalten 60 Monate mit allen Aktionen. Neues Spiel mit dem `seed`, Aktionen in Reihenfolge ausführen, `monat_weiter`, mit `danach` vergleichen. `{"leitung": id}` steht für die Leitung mit dieser Nummer, `null` für ein weggelassenes Argument (bei `answer`: Absage). Weicht nach einem Monat etwas ab, zuerst dort suchen.
   **Danach „Bereit zum Einbauen: ja“ in die Statusdatei schreiben.** Der Bereich Welt wartet darauf.
6. **Neues.** `bilanz` und `vorschau` mit eigenen Prüfungen. Ebenfalls als bereit melden.
7. **Tempo.** Messen und beschleunigen, ohne Ergebnisse zu ändern. Ziel: `heute` auf `stand_77_m50` unter 60 ms.
8. **Automatische Prüfung.** `.github/workflows/pruefen.yml`: bei jedem Push Godot laden, Projekt importieren, Prüflauf starten.
9. **Windows-Version.** `.github/workflows/windows.yml`, von Hand startbar und bei Push auf `main`: exportiert `Gridmaster.exe` und stellt sie als Artefakt bereit. `spiel/export_presets.cfg` darfst du dafür anlegen. Teste den Export so weit wie möglich lokal.
10. **Automatischer Spieler.** `referenz/web-prototyp/test/klug.js` als `spiel/tests/spieler.gd` nachbauen, 20 Spiele zu 96 Monaten auf `buchtal`, Ergebnis als Tabelle nach `docs/status/balancing.md`: Geld, Kunden, Ausfälle, Felder je Jahr, ab wann das Geld nicht mehr knapp ist. Vorschläge dazu als Vorschlag kennzeichnen, Werte nicht ändern.

Schritte 1 bis 6 sind Pflicht, danach so weit du kommst.
