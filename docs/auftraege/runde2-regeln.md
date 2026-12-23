# Runde 2: Regelwerk 2 und Hauptmenü (Antigravity)

Branch `agent/regeln`. Runde 1 war sehr gut: Die Regeln rechnen exakt wie der Prototyp. Jetzt bekommt das Spiel mehr Tiefe und einen richtigen Rahmen. Lies zuerst `docs/FEATURES.md` und `docs/DESIGN.md`.

Nimm dir vor Teil B Zeit zum Nachdenken: Entwirf Skilltree, Größen, Alterung und Finanzierung zusammen auf Papier (`docs/status/entwurf-regelwerk2.md`), prüfe, ob sie sich gegenseitig interessante Entscheidungen liefern, und verwirf, was nur Verwaltung ist.

## A. GitHub-Workflows reparieren
`pruefen.yml` und `windows.yml` sind kein gültiges YAML: Zeilen wie `run: "${{ steps.godot.outputs.bin }}" --headless …` beginnen mit einem Anführungszeichen und gehen danach weiter. Schreib sie als Block (`run: |`). Prüfe nach dem Push mit `gh run list` und `gh run view`, bis beide grün sind und `Gridmaster.exe` als Artefakt herunterladbar ist. `windows.yml` darf dafür auch auf `agent/regeln` laufen.

## B. Regelwerk 2
`neues_spiel(seed, regelwerk := 1)` schreibt `s.regelwerk`. Regelwerk 1 bleibt unverändert, alle bisherigen Prüfungen bestehen weiter ohne Abweichung. Alles Folgende gilt nur für Regelwerk 2 und bekommt eigene Prüfungen.

1. **Größen.** Jede Erzeugungsart in klein, mittel, groß (wo es Sinn ergibt), nacheinander freigeschaltet. Größer ist je MW günstiger, braucht aber mehr Platz, höhere Spannung und schmerzt mehr beim Ausfall. Klein bleibt sinnvoll. **Leon hat entschieden:** Man wählt die Größe beim Bauen und kann ein kleineres Kraftwerk später am selben Platz ausbauen (`darf_ausbauen(s, o)`, `baue_aus(s, o)`). Ausbauen spart Platz und Anschluss, kostet zusammen etwas mehr, und während des Umbaus fehlt die Leistung. Reicht der Platz oder die Spannung nicht, sagt die Funktion warum. Eigene Schlüssel je Größe, dazu `art` und `stufe`, damit die Welt passende Modelle wählt.
2. **Zeit.** Baukosten, Unterhalt und Reparaturen steigen jährlich, Kundenpreise langsamer. Steigender CO₂-Preis.
3. **Alterung.** Leistung sinkt, Unterhalt steigt, später häufen sich Ausfälle. `zustand(s, o)`, `darf_modernisieren(s, o)`, `modernisiere(s, o)`. Modernisieren ist günstiger als neu, neu ist besser: eine echte Entscheidung.
4. **Entwicklung.** Skilltree mit etwa 35 bis 45 Fähigkeiten in Bau, Netz, Erzeugung, Handel. Erzeugung teilt sich in erneuerbar und klassisch. Mehrstufige Verbesserungen (Rotoren I bis III, Gasturbinen mit mehr Leistung aus gleichem Brennstoff). Als Baum mit Verzweigungen, nicht nur Ketten. Jede Fähigkeit spürbar, keine versteckten 2 %. Bedingungen sichtbar: sturmfeste Masten erst nach dem ersten Sturm. „Private Investoren“ schaltet fremde Wind- und Solarparks frei. Daten mit `eltern`, `bedingung`, `kosten`, `symbol`, Lage im Baum.
5. **Finanzierung.** Verständlich ohne Vorwissen, höchstens drei bis vier Arten mit klarem Charakter: zum Beispiel schneller Bankkredit (teuer), Projektkredit für ein bestimmtes Kraftwerk (günstig, das Kraftwerk haftet), Anleihe ab einer gewissen Größe, Förderung für Erneuerbare. Eine einfache Kreditwürdigkeit in Buchstaben, die von Schulden, Ergebnis und Versorgung abhängt und den Zins bestimmt. Sondertilgung.
6. **Preise und Verlauf.** Je Monat merken: Einnahmen und Ausgaben nach Gruppen, Durchschnittspreise für Einkauf, Verkauf und eigene Erzeugung, Brennstoffpreise, Bedarf, Reserve. Dazu `ertrag(s, o)`: was ein Ort oder Kraftwerk im Monat bringt oder kostet. Die Leitwarte zeichnet daraus Graphen.
7. **Sturmvorsorge.** Warnung mit Vorlauf. `gefaehrdet(s)` liefert die Leitungen mit Risiko. Mindestens zwei Antworten: Leitung verstärken oder einen Bautrupp in Bereitschaft halten.
8. **Balancing** mit `spieler.gd`, 20 Spiele zu 96 Monaten auf `buchtal`. Der Spieler nutzt Größen, Modernisieren, Kredite und das Meerfeld. **Drei Schwierigkeiten**, `neues_spiel` bekommt dafür einen weiteren Parameter: Entspannt (höchstens 1 von 20 Pleiten), Normal (fordernd, höchstens 4 von 20, Kasse im Median in keinem Jahr über 15 Mio. €), Hart (8 bis 14 von 20). Der Unterschied kommt aus Startgeld, Preisen, Zinsen, Ausfällen und Fristen, nicht aus versteckten Boni. Ziele für alle: Gas, Kohle und Erneuerbare alle spielbar, bis Jahr 8 gibt es sinnvolle Entscheidungen. Ergebnisse nach `docs/status/balancing.md`. Klappt ein Ziel nicht, schreib ehrlich, woran es liegt.
9. Alle neuen Funktionen und Felder in `spiel/regeln/REGELWERK2.md`, neue Schlüssel in `TEXTSCHLUESSEL.md`. Dann „**Regelwerk 2 bereit: ja**“ melden. Melde ruhig Zwischenstände (Größen, Alterung …), damit die Welt früh einbauen kann.

## C. Hauptmenü, Spielstände, Optionen
Ordner `spiel/menue/`, Start über `menue/hauptmenue.tscn`. Warte, bis `docs/status/welt.md` „Stil bereit: ja“ meldet, merge dann `origin/agent/welt` und benutze ausschließlich dessen Bausteine und Werte. Bis dahin baust du die Technik ohne Aussehen.

1. **Hauptmenü** vor der lebendigen Spielwelt: Kamera zieht langsam über die Karte, Tag und Nacht laufen. Fortsetzen, Neues Spiel, Spielstände, Optionen, Beenden. Ruhig, groß, mit Charakter, nicht nur Knöpfe untereinander.
2. **Neues Spiel:** Kartenauswahl mit Vorschaubild und Beschreibung (`buchtal`, `nordland` als „später“), Firmenname, Schwierigkeit (Entspannt, Normal, Hart, mit einem ehrlichen Satz zu jeder), Regelwerk 2 als Standard.
3. **Spielstände:** mehrere Plätze mit Bild, Firmenname, Datum im Spiel, Geld. Schnellspeichern, Autosave-Plätze, Löschen mit Rückfrage. Alte Stände aus `user://spielstand.json` übernehmen. Dateien mit Version, defekte Dateien führen nie zum Absturz.
4. **Optionen:**
   - Bild: Monitor, Auflösung, Fenster, randlos, Vollbild, VSync, Bildratenbegrenzung, Qualität (niedrig bis ultra), Schatten, Kantenglättung, Umgebungsverdeckung
   - Oberfläche: Größe 70 bis 150 %, Animationen, Kamerageschwindigkeit, Rand-Scrollen
   - Ton: Gesamt, Musik, Effekte, Umgebung (Busse anlegen, Klänge folgen später)
   - Steuerung: alle Tasten änderbar, Zurücksetzen
   - Spiel: Autosave-Abstand, Pause bei Ereignissen
   Wirkt sofort, gespeichert in `user://optionen.cfg`, bei Auflösung mit „Behalten?“ und Rücksprung nach 10 Sekunden.
5. **Pausemenü** im Spiel mit denselben Bausteinen.
6. `spiel/menue/MENUE.md`: wie die Welt das Menü startet, einen Stand übergibt und zurückkehrt. Autoloads und die Startszene trägt der Bereich Welt in `project.godot` ein, zum Testen startest du deine Szene direkt. Dann „**Menü bereit: ja**“ melden.

## D. Eigene Ideen
Siehe `AGENTS.md`. Startpunkte: Wetterbericht mit Vorhersage für die nächsten Monate, langfristige Verträge mit Großkunden, Bürgermeister mit Wünschen.

Reihenfolge: A, dann B 1 bis 7, dann C, dann B 8 und 9 abschließen, dann D. Nach jedem Punkt prüfen, committen, pushen, Status aktualisieren.
