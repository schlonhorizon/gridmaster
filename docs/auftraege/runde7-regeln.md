# Runde 7: Regeln und Menü (Antigravity)

Branch `agent/regeln`. Lies zuerst `runde7-absprache.md` und `docs/TEXTE.md`. Leon beauftragt dich ausdrücklich, unter `spiel/daten/karten/` die neue Datei `nordland12.json` anzulegen.

**Schritt 0:** `origin/agent/welt` mergen, prüfen, pushen. Ab dann ist dein Branch spielbar.

## 1. Karte Nordland
Wie in der Absprache, zuerst pushen. Bedingungen und Preise der Gebiete so anpassen, dass sich die Karte nach und nach öffnet und es immer zwei mögliche nächste Gebiete gibt. Vorkommen: Braun- und Steinkohle im Kohlerevier, Gas in Marschen und Hafenküste, Öl und Gas in der Nordbucht, Erdwärme im Hochgebirge. Im Menü freischalten, Bild von Codex.

## 2. Brennstoff und Lager
Wie in der Absprache, ersetzt den heutigen Ablauf in `rohstoffe.gd`. Feldnamen früh pushen.
- Heute kann man unbegrenzt nachkaufen, und Förderung wirkt sofort im ganzen Land. Beides fällt weg.
- Voreinstellungen müssen allein gut funktionieren: Wer ein Lager baut und nichts einstellt, bekommt die nächsten Kraftwerke, Tagespreis und „im Sommer füllen“.
- Prüfungen: Zuordnung, Vorrang bei Knappheit, Füllen im Sommer, Ausfall eines Lieferanten, Kraftwerk ohne Brennstoff, Reserve mit und ohne Vorrat, Altdorf ganz ohne Lager.

## 3. Offene Punkte aus Runde 6
- Windräder halten Abstand zu Häusern, mindestens eine Zelle.
- `netze()` trennt Orte ohne Umspannwerk zwischen den Spannungen, wie die Rechnung.
- `darf_abschaltvertrag(s, ort_id)`. `entlastung` nennt bei mehreren Betrieben alle Leitungen als Liste.
- `tagebau`: Radius wie im Modell, die Modellprüfung meldet ihn als einzigen Fehler.
- Ereignis `leitung_knapp` ab 80 % im Monatsschnitt der Spitzenstunde.

## 4. Menü und Testfassung
Neues Spiel mit Karte, Schwierigkeit und Einführung an oder aus. Zeilen für Aiden fest in die Optionen, auch im Hauptmenü. Spielprotokoll. Versionsnummer im Hauptmenü. Windows-Datei bauen und den Bau in CI prüfen.

## 5. Texte
Alle Beschreibungen in `entwicklung.gd`, `daten.gd` und im Menü nach `docs/TEXTE.md` durchgehen: vollständige Sätze, keine Gedankenstriche, keine Werbesprache, Angaben am Spiel geprüft.

## 6. Balancing
Alle drei Spielstile auf beiden Karten, Nordland bis Jahr 20. Ziele auf „Normal“:
- Nordland: `standard` besitzt nach etwa Jahr 8 die Hälfte der Gebiete und hat bis Jahr 20 noch etwas vor. Keine Phase, in der zwei Jahre nichts passiert.
- `planlos` geht auf Buchtal heute in etwa 7 von 10 Partien pleite. Für Neulinge zu viel, Ziel höchstens 3 von 10. Auf „Entspannt“ keine.
- Lager lohnen sich ab dem zweiten Gaskraftwerk sichtbar. Eine reine Wind- und Sonnenpartie bleibt möglich.
Bericht mit echten Zahlen in `docs/status/balancing.md`.

Reihenfolge wie nummeriert. Nach jedem Abschnitt prüfen, committen, pushen, Status aktualisieren.
