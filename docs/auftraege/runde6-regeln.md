# Runde 6: Regeln (Antigravity)

Branch `agent/regeln`. Lies zuerst `runde6-absprache.md`. Bilder in `docs/bilder/feedback/runde6/`. Leon beauftragt dich in dieser Runde ausdrücklich, unter `spiel/daten/karten/` die neue Datei `buchtal2.json` anzulegen.

**Zuerst Abschnitt 1 pushen, darauf warten die anderen.** Danach für jeden Abschnitt die Funktionen mit richtigen Feldnamen früh pushen, das Feintuning später.

## 1. Größere Karte
`buchtal2.json` und Vorkommen wie in der Absprache, dazu vier bis sechs Wasserstellen am Bergfluss: mehrere kleine, eine mittlere, eine große. Neue Spiele starten dort, Spieler-Skript und Prüfungen für Regelwerk 2 ebenfalls. Nordland auf dieselbe Art anpassen, falls es noch auswählbar ist. Baugründe klar trennen: Wasserkraft meldet überall „Nur an den markierten Stellen im Bergfluss“, nicht erst „Nur am Fluss“ und dann „Nur am Bergfluss“.

## 2. Flächen und Wasserkraft
- Wind, Solar, Wind auf See und Tagebau als Flächen. Kleine Pacht, Kosten je Anlage. Die bisherigen Stufen `_m` und `_g` in der Entwicklung werden zu stärkeren Anlagen und größeren Flächen.
- Ein Park altert und wird als Ganzes modernisiert.
- Der Tagebau gräbt sich Zelle für Zelle weiter, abgebaute Zellen bleiben als Loch.
- Kernkraft, Kohle, Gas und Speicher bleiben einzelne Bauwerke.

## 3. Weniger Fenster, mehr Folgen
Leon hat irgendwann nur noch auf „Notstrom“ geklickt. Er fand es anstrengend und trotzdem leicht.
- **Vorsorge** statt Einzelfragen, siehe Absprache.
- **Dauerhafter Mangel tut weh**, auf „Normal“ bis zur Kündigung großer Kunden. Alles mit Vorwarnung, damit es fair bleibt. Die Schwellen stehen an einer Stelle je Schwierigkeit.
- **Stürme:** Bisher kommt ab Jahr 2 jeden Oktober einer und trifft umso mehr Leitungen, je größer das Netz ist. Neu: im Schnitt alle zwei bis drei Jahre, frühestens in Jahr 3, höchstens drei Leitungen. Es trifft vor allem alte und lange überlastete, das zeigt `netzansicht("risiko")` vorher.
- Höchstens ein großes Ereignis je Quartal.

## 4. Laufzeiten
Speicher 15 Jahre, Wind und Solar 20, Gas, Öl, Biogas und Kohle 25, Wasser, Erdwärme und Kernkraft 30. Nur das alte Dorfkraftwerk bleibt kurzlebig. Ab 24 Monate vor dem Ende Hinweis, Modernisierung auf einen Monat planbar. Niemand fällt ohne diese Warnung wegen Alters aus.

## 5. Leitungen, Entlastung, Ansichten, Planungsmodus
Wie in der Absprache. Zu `entlastung`: Leon hatte rund um Altdorf dauernd volle 20-kV-Leitungen, obwohl daneben 110 kV lief. Der Grund war, dass drei Fabriken nur am 20-kV-Ring hingen. Genau das soll die Funktion erkennen und sagen. Baue den Fall als Prüfung nach.

## 6. Ein Spiel, das Entscheidungen verlangt
- **Ökostrom:** Leon hat den Tarif überall eingeschaltet und gehofft. Zuteilen geht nur, soweit übers Jahr wirklich Ökostrom da ist. Zu viel versprochen kostet Vertrauen. `Regeln` liefert, wie viel noch frei ist.
- **Entwicklungspunkte:** Er hatte plötzlich etwa zehn auf einmal. Wachstum erreicht heute mehrere Meilensteine zugleich. Verteilen, im Balancing nie mehr als drei Punkte in sechs Monaten.
- **Gewinn:** Wer dauerhaft zu wenig Reserve hat, darf nicht jeden Monat Rekordgewinne machen.
- Gruppen wie in der Absprache.

## 7. Balancing
Das Spieler-Skript auf die neuen Regeln umstellen und bis Jahr 13 laufen lassen. Dazu ein dritter Stil `planlos`, der spielt wie Leon: baut erst, wenn etwas fehlt, sagt jeder Anfrage zu, verkettet Leitungen. Ziele auf „Normal“:
- `planlos` gerät in Jahr 4 bis 7 sichtbar in Schwierigkeiten, kann sich aber fangen. `standard` kommt gut durch.
- Notfallfenster höchstens zwei im Jahr, im Schnitt unter einem.
- In Jahr 8 sind im Startgebiet noch mindestens 25 % der Fläche frei.
Bericht mit echten Zahlen in `docs/status/balancing.md`, auch wenn ein Ziel nicht erreicht ist.

Reihenfolge wie nummeriert. Nach jedem Abschnitt prüfen, committen, pushen, Status aktualisieren.
