# Runde 7: Welt und Oberfläche (Claude Code)

Branch `agent/welt`. Lies zuerst `runde7-absprache.md`, `docs/TEXTE.md` und `docs/texte/LIESMICH.md`. Leon fand Runde 6 insgesamt gut, Aufbau und Aussehen bleiben.

## 1. Aiden im richtigen Moment
Das Wichtigste in dieser Runde.
- **Neue Datei übernehmen**, Texte unverändert. `einfuehrung` bleibt eine Folge, `themen` laufen unabhängig davon.
- **Klick geht vor:** Öffnet jemand etwas zum ersten Mal, kommt das Thema dazu sofort, auch mitten in der Einführung. Danach geht sie an derselben Stelle weiter.
- **Ereignisse** kommen im selben Monat. Stehen mehrere an, entscheidet `prio`. Zwischen zwei Themen, die niemand angeklickt hat, liegen mindestens 20 Sekunden. Was nicht mehr stimmt, verfällt und kommt beim nächsten Mal.
- **Überspringen, was schon getan ist.** Wer Mühlbach allein angeschlossen hat, bekommt den Schritt nicht mehr.
- **Weniger sperren:** Sobald Altdorf Strom hat, ist alles benutzbar.
- Neue Bedingungen und Ziele aus der Anleitung ergänzen: `schritt`, `gewaehlt:leitung110`, die `offen:`-Fenster, `ui:lager_stand`, `ui:lager_ziele`, `ui:lager_bezug`, `{lager}`, `{fuellstand}`, `{monat_leer}`.
- Das Fenster darf für die längeren Texte höher werden, bleibt aber immer gleich groß. Prüfen mit 230 Zeichen.
- „Schon erklärt“: In der Leitwarte unter Aufträge lassen sich alle gezeigten Themen noch einmal lesen.
- **Prüfung:** Eine Partie mit Maus, die sich nicht an die Einführung hält. Aufschreiben, in welchem Monat jedes Thema ausgelöst und gezeigt wurde. Ziel: Entwicklung vor dem zweiten Punkt, Anfrage bei der ersten Anfrage, kein Thema später als einen Monat.

## 2. Brennstoff und Lager
- **Beim Bauen** eines Lagers zeigt die Karte die Reichweite und welche Kraftwerke es übernehmen würde, mit dünnen Bögen. Keine Straßen oder Rohre.
- **Fenster des Lagers:** Füllstand mit Kurve (letzte und nächste zwölf Monate, mit Strich „reicht bis“), Kraftwerke zum Hinzufügen, Entfernen und Sortieren, Bezug und Füllziel. Kraftwerke lassen sich auch auf der Karte anklicken.
- **Fenster des Kraftwerks:** woher es beliefert wird und wie lange es reicht.
- **Kartenansicht „Versorgung“:** Lager, Kraftwerke, Förderung und Hafen, Bögen dazwischen, Dicke nach Menge, Farbe nach Brennstoff.
- **Leitwarte, Seite Rohstoffe:** je Brennstoff Vorrat im ganzen Land, „reicht bis“, Preis übers Jahr, alle Lager, Lieferanten mit Verträgen. Aufbau wie die Seite Strom.
- Knapper Vorrat und Kraftwerke ohne Brennstoff in die Liste links. Die Leiste oben bleibt, wie sie ist.
- Lastwagen, Güterzug und Schiffe fahren dort, wo sie passen. Das ist nur Zierde.

## 3. Große Karte
Nordland mit zwölf Gebieten: Kamera, Netzplan, Listen und Namen darauf prüfen. Mindestens 60 Bilder je Sekunde bei 2560 × 1440 mit 80 Orten, sonst nachbessern und den gemessenen Wert aufschreiben.

## 4. Noch nie mit der Maus geprüft
Seewind und Tagebau aufziehen, Park nachbauen und erweitern, Vorschlag aus `entlastung` ausführen, Abriss am Ende eines Plans, Doppelleitung mit einem ausgefallenen Stromkreis, Aiden in den Optionen aus und wieder an. Jeden Punkt wirklich ausführen und Fehler beheben.

## 5. Texte
Alle sichtbaren Texte in `texte.json` nach `docs/TEXTE.md` durchgehen. Anzeigetexte kurz, Tooltips und Beschreibungen in vollständigen Sätzen.

## 6. Als Fremder spielen
Ein neues Spiel auf Nordland, bis Jahr 8, nur mit dem, was auf dem Bildschirm steht. Alles aufschreiben, was unklar ist, und beheben. Bilder bei 2560 × 1440 von jedem Schritt der Einführung, zehn Themen, Lager, Versorgung, Rohstoffe und der ganzen Karte.

Reihenfolge wie nummeriert. Bis die Regeln liefern, mit einer Übergangslösung arbeiten und `origin/agent/regeln` nach jedem Abschnitt neu mergen. Nach jedem Schritt starten, Bild ansehen, committen, pushen, Status aktualisieren.
