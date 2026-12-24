# Runde 6: Welt und Oberfläche (Claude Code)

Branch `agent/welt`. Lies zuerst `runde6-absprache.md`. Bilder in `docs/bilder/feedback/runde6/`. **Klick den Entwurf `docs/entwuerfe/L-netz/index.html` durch**, er zeigt Netzplan und Aiden. Er stammt von Claude und ist von Leon noch nicht abgenommen: Aufbau und Verhalten übernehmen, die Schrift ist die aus dem Spiel. Was gut war und so bleibt: Leiste oben, Liste links mit Aufträgen und Problemen, Übersichten der Leitwarte, Umwelt.

## 1. Fehler
- **Neue Fabriken sind unsichtbar.** Orte haben ein Feld `modell` (`molkerei`, `baeckerei`, `papier`, `fahrrad` …), die Welt nimmt aber `o.k`. Die Käserei steht als Kühlhaus da. Gilt auch für Vorschau, Fahnen und kleine Bilder.
- `uebersicht.gd:148`: Zugriff auf `hin` bei Problemen ohne dieses Feld, 32-mal in Leons Protokoll.
- „Bauplatz ansehen“ braucht manchmal zwei Klicks.
- **Namen im Netzplan** springen bei jeder kleinen Bewegung. Die Lage der Namen einmal je Zoomstufe berechnen und behalten, beim Schieben nie neu verteilen. Wichtige zuerst: Städte, Umspannwerke, Kraftwerke. Auch Gebietsnamen nicht unter Symbole.
- Schwebende Kirchen, Häuser im Hang, Straßen und Lastwagen durch den Berg.
- Die gleiche Zahl zweimal rechts neben den Balken verwirrt. Dort steht künftig einmal „151 von 230 MW möglich“. Unter der Reserve: „an einem Winterabend ohne Wind“.

## 2. Größere Karte und Gelände
- Neue Karte aus `agent/regeln` übernehmen, Kamera, Dunst, Straßen und Beschriftung darauf einstellen. Masten etwa 30 % kleiner.
- **Boden unter jedem Bauwerk und jedem Haus einebnen**, mit weichem Übergang ins Gelände. Wo es zu steil ist, Stützmauern von Codex. Keine hohen Klötze mehr. Häuser an zu steilen Stellen weglassen oder verschieben.
- Straßen gehen bis an Tor oder Dorfplatz, Fahrzeuge verschwinden nicht mitten auf der Strecke.

## 3. Flächen und Wasserkraft
- Fläche mit gedrückter Maustaste aufziehen oder Zellen einzeln an- und abwählen. Dabei zeigt die Karte die Güte, daneben Pacht, mögliche MW und Kosten je Anlage. Später erweitern und Anlagen nachbauen, direkt im Fenster des Parks.
- Windräder stehen einzeln im Gelände, leicht unregelmäßig, ohne große Betonplatte. Eine feine Umrandung nur beim Überfahren und Bauen.
- Staumauern sitzen quer im Fluss und schließen an beide Ufer an, dahinter ein Stausee. Beim Bauen sind nur die freien Stellen markiert.

## 4. Leitungen
- **Umschalter „Genau / Vereinfacht“** im Kartenmenü, Taste `L`. Vereinfacht ist die Ansicht, die es heute beim Herauszoomen gibt, dann in jeder Entfernung. Leon findet sie gut. „Genau“ verhält sich wie bisher.
- Umgestürzte Leitungen in der Ferne und in „Vereinfacht“ ebenfalls als einfache, unterbrochene Linie.
- Zwei Stromkreise auf einem Mast und Erdkabel beim Ziehen wählbar. Erdkabel sind in der Welt nur beim Bauen und Überfahren zu sehen, im Netzplan immer.
- Klick auf eine volle Leitung zeigt die Vorschläge aus `entlastung` und markiert sie auf der Karte.
- **Planungsmodus:** Neues halb durchsichtig zeichnen, Altes zum Abriss markieren, Kosten und Dauer sehen, dann „Bauen, 4,2 Mio. €“. Funktioniert in der Welt und im Netzplan.

## 5. Netzplan
- Mittelknopf wird zu „Fertig“ wie in der Leitwarte.
- Rechts eine einklappbare Leiste mit Ansicht und Legende. **Klick blendet aus, Doppelklick zeigt nur dieses**, noch ein Doppelklick wieder alles.
- Ansichten aus `netzansicht`: Auslastung, Engpässe im Winter, Ausfallfolgen, Stromfluss, Überschuss und Bedarf, Alter und Sturm, Spannungsebenen. Dazu die vorhandenen Karten für Wind, Sonne und Rohstoffe. Jede mit einem Satz, was man sieht, und einer Farbskala.

## 6. Aiden und die Einführung
- Fenster unten links wie im Entwurf, feste Größe, Bild passend zur Stimmung. Seiten mit „Weiter“ und „Zurück“, die Zeit steht. `zeige` hebt in der Welt, der Leiste oder der Kurve genau das Gemeinte hervor.
- **Ablauf und Texte aus `docs/texte/begleiter.json`**, Schritt für Schritt. Neu ist, dass man erst etwas ansieht und versteht, bevor man baut: Kurve von Altdorf, Leitwarte, Netzplan. `tun` ist die Aufforderung, sie bleibt stehen, bis es getan ist.
- **Baue es als Ablauf aus Daten**, nicht als feste Kette wie heute in `einfuehrung.gd`: Eine Stelle prüft die Bedingungen, eine findet die Ziele, der Rest kommt aus der Datei. Format und Beispiele: `docs/texte/LIESMICH.md`. Die Datei liegt im Spiel als `spiel/ui/begleiter/begleiter.json`, inhaltlich gleich.
- Eine Prüfung geht alle Einträge durch: doppelte `id`, unbekannte Bedingungen, Ziele oder Platzhalter. Zum Beweis einen Probeeintrag nur in der Datei ergänzen, ansehen, wieder entfernen.
- `erstmals` gilt für das ganze Spiel: Beim ersten Solarpark, Sturm oder Erdkabel meldet er sich einmal. Nie zwei hintereinander, nie während eines Notfalls, mindestens eine halbe Minute Abstand.
- Jederzeit abschaltbar, im Fenster selbst und in den Optionen, dort auch wieder an.
- Sieht sein Bild nicht gut aus, lieber nur Name und Text zeigen (`ideen.json`, `begleiter_bild`).

## 7. Leitwarte
- **Orte gruppieren:** voreingestellt nach Gebiet, umschaltbar nach Art, dazu eigene Gruppen. Eigene Gruppen legt man an, indem man Orte in der Liste oder auf der Karte auswählt. Gilt überall, wo Orte aufgelistet sind, auch bei Umwelt. Zugeklappt eine Zeile je Gruppe mit Summe. Prüfen mit 60 Orten.
- **Kurven vergleichen:** Orte, Gruppen und Kraftwerke an- und abwählen und sehen, ob es reicht (`gruppenbild`), zum Beispiel ein Kraftwerk gegen drei Dörfer.
- **Vorsorge** bei Strom: Notstromgrenze und Reihenfolge zum Ziehen. Großbetriebe mit Abschaltvertrag.
- **Mangel und Alter** gehören in die Liste links: seit wann, was als Nächstes passiert, was die Modernisierung kostet und wann.
- Ökotarif zeigt neben dem Schalter, wie viel Ökostrom noch frei ist.

## 8. Durchspielen
Neues Spiel mit Einführung, danach bis Jahr 6 mit Maus und Fenstern. Dazu ein großes, dichtes Netz aus dem Spieler-Skript. Bilder bei 2560 × 1440 von: Karte vorher und nachher, Windpark, Staumauer, Hochtal, beide Leitungsansichten, alle Netzansichten, jeder Schritt mit Aiden. Kritisch ansehen, nachbessern.

Reihenfolge wie nummeriert. Bis die Regeln liefern, mit einer Übergangslösung arbeiten und `origin/agent/regeln` nach jedem Abschnitt neu mergen. Nach jedem Schritt starten, Bild ansehen, committen, pushen, Status aktualisieren.
