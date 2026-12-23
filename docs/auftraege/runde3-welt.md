# Runde 3: Welt und Oberfläche (Claude Code)

Branch `agent/welt`. Leon: „Wir sind auf einem sehr guten Weg, es läuft fantastisch flüssig.“ Leiste, Entwicklung, Netzplan, Karten und Animationen gefallen ihm. Jetzt kommen Fehler, Übersicht und Feinschliff. Lies zuerst `docs/DESIGN.md` (geändert: Farbe, Umriss, Stromanzeige, Texte), `docs/auftraege/runde3-absprache.md` und sieh dir `docs/bilder/feedback/runde3/` an.

## 1. Fehler zuerst
Ursachen sind schon nachgesehen:
- **Umgestürzte Leitungen sind auf der Karte unsichtbar.** `welt/leitungen.gd` blendet das Seil aus (`visible = not bau and not liegt`) und kippt nur die Masten zwischen den Portalen. Kurze Leitungen haben keine, dann bleibt nichts übrig. Künftig: Seil hängt oder liegt am Boden, Masten liegen, Funken oder Rauch, dazu ein klares Zeichen über der Stelle, das auch von weit weg zu sehen ist. Klick auf das Zeichen repariert.
- **Reparieren fehlt im Sturmmonat.** Die Karte zeigt „umgestürzt“ schon, solange die Leitung in `s.hit` steht, der Knopf kommt aber erst bei `st == "aus"` (`ortskarte.gd`, `spiel.gd repariere`, `meldungen.gd`). Reparieren muss sofort gehen: auf der Karte, im Netzplan, in der Meldung und in der Leitwarte. Kann man nicht reparieren, steht der Grund daneben.
- **Doppelte Leitungen.** Leon hat neu gebaut, weil er die kaputte nicht sah. Zieht man zwischen zwei Orten mit umgestürzter Leitung, bietet das Spiel das Reparieren an.
- **Masten stehen in Häusern, Leitungen laufen durch Gebäude.** Portale müssen außerhalb der wirklichen Grundfläche stehen, auch wenn ein Dorf wächst (jetzt fest bei `r * 0.86` in `enden()`). Mehrere Leitungen an einem Ort verteilen sich um ihn herum. Zeichne `l.weg`, sobald die Regeln ihn liefern.

## 2. Bedienung
- **Auswahlrad auf die rechte Maustaste.** Links wählt aus, zieht Leitungen und schiebt die Karte. Rechtsklick auf freie Fläche öffnet das Rad, Rechtsklick auf einen Ort die passenden Aktionen. Ist etwas in der Hand oder offen, bricht Rechtsklick wie bisher ab.
- **Kamera drehen:** Mausrad gedrückt halten und ziehen, dazu `Q` und `E`, der Winkel bleibt gleich. Spannung wechseln bekommt eine andere Taste. Prüfe alles, was von einer festen Blickrichtung ausgeht: Treffen mit der Maus, Schilder, Tag und Nacht, Netzplan (dreht sich nicht mit). Ein Kompass erscheint nur, wenn gedreht ist, Klick stellt zurück.
- **Pausemenü:** Klick neben das Fenster schließt es. Gilt für alle Fenster ohne Pflichtentscheidung.
- **Meldungen:** alle gleich groß, etwas größer, alle anklickbar mit mehr Informationen.

## 3. Aussehen
- Neues Grau, Umriss auf der Kante, siehe `docs/entwuerfe/I-*.jpg`. Nur an einer Stelle ändern.
- **Stromanzeige oben links** neu: jetzt und schlimmster Fall getrennt, siehe DESIGN.md.
- **Bauen-Knopf:** Das Werkzeug ist nicht zu erkennen. Eine klare, einfache Schaufel.
- **Größenwahl mit Bildern:** Klein, Mittel, Groß als Modellbild nebeneinander, darunter MW und Preis. Leitungen ebenfalls als Bild statt als Strich. Bis die Modelle da sind, vorhandene nehmen.
- **Markierung für neue Bauplätze** (rote Fahne mit Blitz) ist zu aggressiv. Freundlicher: gelb oder weiß, ruhig, zeigt das Gebäude, das kommen soll. Rot bleibt für Probleme.

## 4. Leitwarte
Die Übersicht ist besser geworden, vieles wirkt noch lieblos.
- **Reiter unten mit Namen beim Symbol**, die Leiste nicht so leer.
- **Strom:** Das Bild rechts ist riesig und zeigt drei Balken. Kompakter und auf einen Blick lesbar. Lücken im Tagesbild deutlich markieren (Fläche „fehlt“), statt nur einer Linie.
- **Netz:** völlig unübersichtlich, sobald es wächst. Oben eine kurze Zusammenfassung (Leitungen, voll, umgestürzt, ohne zweiten Weg), darunter umschaltbar gruppiert: nach Feld, nach Spannung, nach Problem. Gruppen klappen zu und zeigen eine Summe, Probleme stehen oben, Suche und Sortierung.
- **Kunden** gefällt. Gleiche Gruppierung wie im Netz.
- **Geld und Finanzierung:** in Ruhe neu gestalten. Geld: Monat und Jahr, Einnahmen und Ausgaben als Bild. Finanzierung: Die Bewertung oben gefällt, darunter Angebote vergleichbar nebeneinander, laufende Kredite mit Restlaufzeit.
- **Neue Seiten:** Umwelt (Strommix, CO₂, Grenzwert) und Rohstoffe, sobald die Regeln liefern. Baufirmen auf der Seite Baustellen.

## 5. Texte
Alle rund 890 Texte in `daten/texte.json` nach den Regeln in `docs/DESIGN.md` durchgehen. Lies sie dir laut vor: Würde das in Anno oder Cities: Skylines so stehen? Die Tabelle dort zeigt die Richtung. Liste die 30 wichtigsten Änderungen in deiner Statusdatei.

## 6. Mehr Spiel
- **Neue Bauwerke** aus der Absprache ins Baumenü, neue Kategorie Rohstoffe. Der Entwurf muss mit 25 Bauwerken übersichtlich bleiben.
- **Kartenansichten** für Kohle, Gas, Öl und Erdwärme.
- **Import und Export verständlich:** Leon wusste nicht, wie das geht. Die Grenzleitung liegt im Kesselrevier und braucht 110 kV. Zeig das beim Überfahren des gesperrten Feldes, an der Grenzleitung selbst und auf der Seite Strom, solange sie nicht angeschlossen ist.
- **Handel sichtbar:** Seite Rohstoffe zeigt je Rohstoff Förderung, Verbrauch, Vorrat, Einkauf und Verkauf, dazu die Verkaufsregel zum Umschalten. Auf der Seite Strom steht, wie viel über die Grenzleitung gekauft und verkauft wurde und was das gebracht hat. Beides auch als eigene Posten auf der Seite Geld.
- **Entwicklung:** neuen Baum einbauen. Meilensteine zeigen Belohnung und Fortschritt.
- Die drei Ideen von Antigravity (Wetterbericht, Verträge, Wünsche) sichtbar machen, falls Leon sie nicht abwählt.

## 7. Durchspielen
Neues Spiel auf Normal mit echten Mausklicks bis Jahr 4: Sturm, Reparatur im selben Monat, Dorf mit fünf Leitungen, Kamera gedreht. Bilder bei 2560 × 1440 ansehen.

Reihenfolge wie nummeriert. Nach jedem Schritt starten, Bild ansehen, committen, pushen, Status aktualisieren.
