# Runde 8: Geräusche, Netzplan und Mauern

Leon will Geräusche beim Klicken und eigene Geräusche für Fabriken, Kraftwerke und Umgebung. **Noch keine Musik.** Das Spiel soll dadurch lebendiger wirken, aber nach zwei Stunden nicht nerven. Im Zweifel leiser und seltener.

Klänge liefert Codex, eingebaut werden sie von Claude Code. Die Regler Gesamt, Effekte und Umgebung in den Optionen gibt es schon (Busse `Effekte` und `Umgebung`).

## Netzplan wird beim Bewegen leer (Claude Code, zuerst)
Bewegt man sich im Netzplan, verschwindet oft der ganze Plan und nur die graue Fläche bleibt. Manchmal bleibt er auch im Stand leer. Nachgestellt und Lösung ausprobiert.
- **Ursache:** `_unten`, `_mitte` und `_oben` in `ui/netzplan.gd` sind `Control` mit Größe null. Godot prüft bei einem `Control` dessen Rechteck. Wird die Ebene nach links oder oben verschoben, liegt es außerhalb des Bilds, und alles darauf wird weggelassen.
- **Lösung:** Die drei Ebenen als `Node2D` anlegen und `mouse_filter` dort streichen. Danach bleibt der Plan in alle Richtungen stehen. Nachsehen, ob es anderswo verschobene `Control` ohne Größe gibt.
- **Kartenrand:** Im Netzplan kann man so weit über die Karte hinausfahren, dass nichts mehr zu sehen ist. Die Bildmitte bleibt künftig innerhalb der Gebiete.
- **Prüfen:** Mit Tasten, gedrückter Maus und am Bildrand in alle acht Richtungen fahren, dabei zoomen, in Pause und im Zeitraffer, in jeder Ansicht. Bilder während der Bewegung auswerten, nicht nur danach.

## Mauern um Orte (Claude Code, danach)
Um Orte am Hang liegen auffällige grüne Ringe, siehe `docs/bilder/runde8/ringe.png`. Das sind die Stützmauern aus `welt/mauern.gd`.
- **Ursache:** Die `MultiMeshInstance3D` dort haben kein `material_override`. Deshalb verblassen sie in fremden Gebieten nicht, bekommen keinen Schnee und haben ein anderes Grün. Mit `bau_menge.gdshader` wie in `welt/orte.gd` verblassen sie richtig, das ist ausprobiert.
- **Im eigenen Gebiet** sollen sie auch nicht als Ring auffallen: Die Oberseite hat die Farbe des Bodens darunter, der grüne Streifen ist schmal, nichts steht als Klotz aus dem Hang, und um einen Ort läuft nie ein fast geschlossener Kreis. Wo es geht, den Hang weich auslaufen lassen, statt eine Mauer zu setzen.
- Kesselstadt, Waldheim und den Steinbruch auf Nordland ansehen, je einmal fremd und einmal im eigenen Besitz, im Sommer und im Winter.
- `--stand` lädt immer das Gelände von Buchtal. Dafür einen Schalter `--karte=nordland12` ergänzen.

## Klänge (Codex)
Ordner `spiel/modelle/ton/`, Format `.ogg`, Mono, 44,1 kHz. Namen genau wie unten. Bei „×3“ drei Varianten mit `_1`, `_2`, `_3`.

**Herkunft:** Echte Aufnahmen klingen fast immer besser als berechnete Töne. Darum zuerst freie Sammlungen mit **CC0** durchsuchen, zum Beispiel Kenney oder OpenGameArt. Bei jeder Datei die Lizenz auf der Quellseite prüfen. Nichts herunterladen, was eine Anmeldung verlangt. Selbst berechnen nur, was sich dafür eignet: Klicks, Trafobrummen, Wind. Jede Datei mit Quelle, Link und Lizenz in `spiel/modelle/ton/LIZENZEN.md`.

| Gruppe | Namen |
|---|---|
| Oberfläche | `klick` ×3, `umschalten`, `oeffnen`, `schliessen`, `geht_nicht`, `aiden` |
| Bauen | `leitung_ansetzen`, `leitung_fertig`, `auftrag` (Bau bestellt), `fertig` (Bau fertig), `abriss` |
| Ereignisse | `anfrage`, `vertrag`, `punkt`, `strom_an` (ein Ort bekommt zum ersten Mal Strom), `warnung`, `notfall`, `geld` |
| Kraftwerke, Schleife | `gas`, `kohle`, `kernkraft`, `bio`, `wind`, `wasser`, `trafo` |
| Kunden, Schleife | `saegewerk`, `fabrik`, `chemie`, `rechenzentrum`, `hafen`, `tagebau`, `dorf`, `stadt` |
| Arbeit, Schleife | `baustelle` |
| Umgebung, Schleife | `wiese`, `nacht`, `wind_leicht`, `sturm`, `regen`, `meer`, `fluss` |
| Umgebung, einzeln | `donner` ×3, `kirchglocke`, `schiffshorn` |

- Oberfläche kurz und trocken, unter 150 ms, höchstens 300 ms bei `oeffnen`. Kein Piepsen, kein Spielautomat.
- Schleifen 8 bis 20 Sekunden, ohne hörbare Naht. Anfang und Ende rechnerisch prüfen.
- Keine Stimmen mit verständlichen Worten.
- Lautheit je Gruppe gleich, mit `ffmpeg` gemessen: Oberfläche etwa −24 LUFS, Ereignisse −20, Schleifen −28. Spitzen unter −3 dB. Sehr kurze Klänge nach Spitze angleichen, etwa −12 dB.
- Zusammen höchstens 12 MB.
- **Hörprobe für Leon:** `docs/hoerprobe/index.html` mit allen Klängen nach Gruppen zum Anklicken, dazu Länge und Quelle. Läuft ohne Internet und ohne Server.
- Niemand von euch kann die Klänge wirklich hören. Schreib in die Statusdatei, welche unsicher sind. Leon entscheidet nach der Hörprobe.

## Einbau (Claude Code)
- Eine Stelle für alles: `welt/ton.gd` mit `Ton.spiele(name)` für einzelne Klänge. Eine fehlende Datei bleibt still und erzeugt keinen Fehler. So kannst du anfangen, bevor Codex fertig ist.
- **Oberfläche:** zentral an allen Knöpfen, nicht einzeln. Kein Klang beim bloßen Darüberfahren. Varianten abwechseln, Tonhöhe leicht verändern (±4 %).
- **Welt:** Klänge kommen vom Ort des Bauwerks. Von nah hört man das einzelne Werk, von weit nur noch Wind und Umgebung. Höchstens sechs Bauwerke gleichzeitig, weich ein- und ausblenden.
- Werke klingen nur, wenn sie laufen: Fabrik ohne Strom, Windrad bei Flaute und Kraftwerk ohne Brennstoff sind still. Verblasste, fremde Gebiete ebenfalls.
- Tageszeit und Wetter bestimmen die Umgebung, mit weichen Übergängen. Meer und Fluss hört man in ihrer Nähe.
- **Zeitraffer:** Tonhöhe bleibt gleich. Meldungen im selben Moment ergeben nur einen Klang, der wichtigste gewinnt. Gleicher Klang höchstens alle 0,15 Sekunden, Meldungen höchstens alle 2 Sekunden.
- **Pause:** Werke und Baustellen werden leise, die Umgebung bleibt.
- Fenster im Hintergrund: Ton aus.
- Hauptmenü mit Umgebung und Klicks.
- Startwerte: Effekte 70 %, Umgebung 50 %. Regler sofort hörbar. Den Regler für Musik ausblenden, solange es keine gibt.
- **Prüfen:** Klänge als Datei mitschneiden (`--write-movie`) und messen: nichts übersteuert, nichts bricht ab, im Zeitraffer bleibt die Lautheit gleich. Bei 80 Orten weiter 60 Bilder je Sekunde. Wie es klingt, beurteilt Leon.
