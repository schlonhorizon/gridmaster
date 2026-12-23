# Runde 3: Regeln (Antigravity)

Branch `agent/regeln`. Regelwerk 2 trägt. Leon hat bis Jahr 2 gespielt und sagt: Es macht Spaß, aber die Entwicklung geht viel zu schnell, das Geld vervielfacht sich leicht, und es gibt zu wenig Auswahl. Lies `docs/auftraege/runde3-absprache.md`, dort stehen Namen und Felder. Regelwerk 1 und die Prüfdaten bleiben unverändert, alte Spielstände laden weiter.

## 1. Fehler
- **Reparieren im Sturmmonat.** Leitungen in `s.hit` gelten für den Spieler als umgestürzt, `repariere` muss sie sofort annehmen. Die Arbeit beginnt gleich, eine Leitung liegt höchstens so lange wie bisher.
- **Leitungen und Gebäude.** Anfragen und neue Kunden bekommen keinen Platz auf oder unter einer bestehenden Leitung. Eigene Bauten auf einer Trasse sind nicht erlaubt, mit Grund. Neue Leitungen umgehen Gebäude mit bis zu drei Knicken (`l.weg`), die Länge zählt mit. Bestehende Leitungen in alten Ständen bleiben gerade.
- **Doppelte Leitung neben umgestürzter:** `darf_leitung` meldet einen eigenen Grund, damit die Welt Reparieren anbieten kann.

## 2. Tempo der Entwicklung
Leon war im Juli von Jahr 2 im Windzweig fast am Ende. Ein Meilenstein gibt einen Punkt, viele fallen am Anfang von selbst. Der automatische Spieler ist langsamer als ein Mensch und zeigt das Problem nicht.
- Ziel auf Normal: nach Jahr 2 etwa 5 bis 6 Punkte, danach etwa 3 im Jahr. Kein Zweig ist vor Jahr 6 fertig, alles zusammen in einer Partie nie.
- Frühe Meilensteine schwerer oder ohne Punkt, spätere Stufen teurer. Stufe II und III brauchen etwas Erlebtes, zum Beispiel ein Jahr Betrieb.
- **Sturmfeste Masten** nicht mehr am Anfang: erst nach zwei Stürmen mit Schäden, zweite Ebene, 2 Punkte. Man soll spüren, wie es ohne ist. Prüfe alle Fähigkeiten auf dasselbe Problem.
- Bau einen zweiten automatischen Spieler, der wie ein guter Mensch spielt (baut früh zwei Windparks, nimmt sofort Kredit, kauft Felder, sobald es geht, löst Meilensteine gezielt). Balancing gilt ab jetzt für beide.

## 3. Geld
Leons Stand in Jahr 2: 450 Tsd. € in der Kasse, 367 Tsd. € Gewinn im Monat, mit Kredit. Gewinn wächst zu schnell im Verhältnis zu den Preisen. Gleichzeitig hatte er dauernd zu wenig Strom, das darf so bleiben. Ziele: Ein neues Kraftwerk kostet auf Normal immer etwa 6 bis 12 Monatsgewinne. In Jahr 8 liegt die Kasse bei beiden Spielern im Median unter 15 Mio. €. Der Ausbau am Standort muss sich in manchen Lagen klar lohnen, bisher nutzt ihn kaum jemand.

## 4. Rohstoffe und neue Bauwerke
Alles aus der Absprache. Einfach halten, keine Lastwagen verwalten:
- Kraftwerke nehmen zuerst eigene Förderung, dann den Vorrat, dann den Einkauf. Überschuss wird verkauft.
- Entfernung zwischen Förderung und Kraftwerk kostet Transport. Nah bauen lohnt sich.
- Lager gleichen teure Monate aus und retten durch die Gaskrise.
- Tagebau und Förderung machen Dörfer in der Nähe unzufrieden und belasten die Umwelt.
- Vorkommen je Karte fest, in einer eigenen Datei `spiel/regeln/vorkommen_buchtal.json` (`spiel/daten/karten/` bleibt unberührt), auf `buchtal` so, dass der klassische Weg sich anders anfühlt als der erneuerbare. Braunkohle liegt im Kesselrevier.
- Neue Kraftwerke `bio`, `geo`, `oel`, `psw` brauchen je eine Lage, in der sie die beste Wahl sind.

### Handel mit Rohstoffen
Wer selbst fördert, soll damit auch Geld verdienen können. Wenige Regeln statt Handsteuerung, wie bei Speicher und Import.
- Je Rohstoff eine Regel: nichts verkaufen, Überschuss verkaufen (Standard), alles verkaufen.
- Verkauf im Inland geht immer, zu einem etwas schlechteren Preis. Über den Kohlehafen kauft man Kohle günstiger ein und verkauft sie besser ins Ausland, je Hafen begrenzte Menge im Monat.
- Der Verkaufspreis liegt immer unter dem Einkaufspreis und folgt den vorhandenen Brennstoffpreisen. Kaufen und sofort wieder verkaufen darf nie Gewinn bringen, dafür eine Prüfung.
- Reiner Rohstoffverkauf darf nicht besser sein als Strom zu liefern. Im Balancing beide Wege prüfen.
- Vorhandene Brennstoffverträge gelten weiter, sie betreffen nur den Einkauf.
- Erlöse stehen in der Monatsrechnung als eigener Posten.

### In der Entwicklung
Rohstoffe und neue Kraftwerke werden im Baum freigeschaltet, nicht alles von Anfang an. Kohle, Gas und Öl gehören zum klassischen Pfad, Biogas und Geothermie zum erneuerbaren, Baufirmen zum Zweig Bau, Hafenhandel zum Zweig Handel. Alles im Tempo aus Abschnitt 2.

## 5. Umwelt und Ziele
`umwelt(s)`: CO₂, Strommix, Luft. Grenzwert je Schwierigkeit: Entspannt keiner, Normal großzügig und langsam sinkend, Hart streng. Wer darüber liegt, zahlt und verliert Ansehen. Vorbereiten, aber noch nicht zeigen: Szenarien als Daten (`spiel/regeln/szenarien.json`) mit Zielen wie „nur Erneuerbare“ oder „unter 200 g je kWh bis Jahr 8“.

## 6. Baufirmen
Leons Idee: Verträge mit Baufirmen, die sich im Grundsatz unterscheiden. Vorschlag, verbessere ihn:
- **Eigene Trupps** (Standard): billig, wenige Baustellen gleichzeitig
- **Rundum-Paket:** Vertrag über 12 Monate, alles deutlich teurer, dafür Festpreis, pünktlich, ohne eigenen Trupp
- **Projektfirma:** je Bauwerk dazubuchen, etwas teurer, schneller
- **Billiganbieter:** günstiger, kann sich verspäten oder nachfordern
Freischaltung über den Zweig Bau. Im Spiel heißt es „Baufirma“, nicht „EPC“.

## 7. Anzeige-Daten
`lage_jetzt`, `lage_schlimmste` und `rohstoffe` nach Absprache, schnell genug für jedes Bild oder mit Zwischenspeicher.

## 8. Menü
Das Hauptmenü funktioniert, wirkt aber schlicht. Neue Farben und Umrisse aus `agent/welt` übernehmen, Schriftzug und Kartenbild von Codex einbauen, sobald da. „Regelwerk“ aus dem Fenster „Neues Spiel“ entfernen, Spieler kennen das Wort nicht. Texte nach DESIGN.md.

## 9. Abschluss
Neue Textschlüssel wie bisher in `TEXTSCHLUESSEL.md`, `texte.json` pflegt die Welt.
Balancing mit beiden Spielern, 20 Partien je Schwierigkeit, ehrlich nach `docs/status/balancing.md`. Neue Prüfungen für alles. `REGELWERK2.md` aktualisieren und Zwischenstände früh als bereit melden, die Welt wartet auf Punkt 1, 4 und 7.
