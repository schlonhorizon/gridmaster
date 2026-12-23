# Runde 5: Welt und Oberfläche (Claude Code)

Branch `agent/welt`. **Öffne zuerst `docs/entwuerfe/K-strom/index.html` im Browser und klick alles durch.** Leon hat diesen Entwurf nach vielen Anläufen abgenommen. Aufbau, Verhalten und Worte so übernehmen, im Stil des Spiels. Namen in `docs/auftraege/runde5-absprache.md`, Bilder in `docs/bilder/feedback/runde5/`.

## 1. Fehler
- **Auftrag „Leitungen verstärken“:** Der Knopf springt nach jedem Klick zur nächstbilligsten Leitung (`auftragsblatt.gd` um Zeile 221), Leon hat sechsmal geklickt und war fertig. Der Auftrag nennt, welche Leitungen gemeint sind. Klick führt zur Leitung, verstärkt wird dort.
- **Leiste ändert ihre Breite** (`ecken.gd`, `get_combined_minimum_size` in jedem Bild, Balken 300 oder 420). Alle Bedienelemente haben feste Größen. Gilt überall.
- **Sprung um 0 Uhr:** Um Mitternacht wechselt schlagartig der Monat, Stromflüsse und Wetter springen. Die letzten und ersten beiden Stunden weich überblenden.
- **Einführung:** Links stand Sägewerk, auf der Karte blinkte Mühlbach. Immer genau ein Schritt, überall derselbe.

## 2. Leiste oben
Durchgehend über die ganze Breite, feste Felder: Geld | Quellen und Abnehmer | Import oder Export | Reserve | Speicher | Datum, Wetter, Tempo.
- Zwei Balken, immer gleich lang. Quellen nach Art, Abnehmer nach Städten, Industrie, Speicher, Export. Werte im Balken, wo Platz ist. Wetterabhängiges gestreift. „Fehlt“ rot.
- Import oder Export: was gerade fließt, darunter der Preis oder „MW abgeregelt“. Mengen, Kosten und Erlös des Jahres nur beim Überfahren.
- Reserve mit „8,0 MW eigen + 4 MW Import“ darunter.
- Speicher in einem Feld gesammelt, einzeln beim Überfahren (Batterien, Kohle, Gas, Öl).
- Überfahren zeigt alles aufgeschlüsselt nach Kraftwerk und Ort, Klick öffnet den Tagesverlauf.
- Sturm und Warnungen brauchen einen festen Platz unter der Leiste.

## 3. Ortsfenster
Größer als bisher, alle gleich aufgebaut: Name, Einwohner oder Beschäftigte, große Tageskurve mit Achsen und Strich für jetzt, darunter Zahlen.
- **Neuer Kunde:** Tafel mit sechs Tagen, Kurve mit bisherigem und neuem Verbrauch, zwei Linien („Eigener Strom, bei jedem Wetter“ und „Mit Import“), Reserve vorher und nachher. Öffnet sich beim schlimmsten Tag, wenn es dort nicht reicht. Dieselbe Auskunft beim Ziehen einer Leitung, kompakt.
- **Kunde:** Verbrauch, meiste Last mit Uhrzeit, Preis je MWh, zahlt im Monat, Tarif.
- **Kraftwerk:** Erzeugung, Kosten je MWh aufgeteilt, Vergleich mit Import, Rang beim Abregeln. **Keine Einnahmen beim Kraftwerk.**
- **Kraftwerk bauen:** dieselbe Tafel, was sich durch den Bau ändert.
- **Kurve überfahren:** senkrechter Strich und alle Werte dieser Stunde.

## 4. Erklärungen
Wie in Crusader Kings: Kurz warten (etwa 0,3 s), dann öffnet sich die Erklärung. Ein Ring füllt sich in einer Sekunde, danach bleibt sie stehen, und Begriffe darin lassen sich weiter überfahren. Ein Baustein für das ganze Spiel. Nur Begriffe, die wirklich eine Erklärung brauchen, gepunktet unterstrichen.

## 5. Leitwarte
- **Übersicht:** Karte raus, stattdessen der Tagesverlauf aus dem Entwurf mit den sechs Tagen und kleinen Kurven je Ort. Darunter, was ansteht.
- **Strom:** Außenhandel über alle Jahre, Mengen, Kosten, Erlös. Netzanschluss mit Ausbau und Verträgen. Reihenfolge beim Abregeln.
- **Aufträge:** Erledigte eingeklappt.
- Bei vielen Orten gruppieren wie auf der Netz-Seite. Prüfe mit 50 Orten. Gibt es getrennte Stromnetze, oben umschaltbar, sonst nicht sichtbar.

## 6. Entwicklung
Leon mag das Verschieben nicht, es fühlt sich träge an. **Alle fünf Bereiche auf eine Ansicht**, ohne Schieben. Der Platz ist da, weil Namen nicht mehr unter den Symbolen stehen: Name nur im Fenster, das beim Überfahren aufgeht. Das Symbol wird dabei etwas größer.

## 7. Einführung, die an die Hand nimmt
Leon: „Selbst ich muss an die Hand genommen werden.“ Ablauf steht im Regelauftrag, Abschnitt 4.
- Ein Schritt nach dem anderen. Was noch nicht dran ist, ist gesperrt oder ausgeblendet.
- **Alles in € je MWh**, nie zwischen Gesamtkosten und Kosten je MWh wechseln. „Altdorf, 740 Einwohner, zahlt 218 € je MWh. Dein Kraftwerk kostet 169 €.“
- Nach dem Windpark ein klarer Vergleich vorher und nachher.
- Erklären: Stromleitungen und ihre Spannungen, Abzweige, ein Anschluss je Gebäude, Umspannwerk, Import, Reserve.
- Später beim ersten Mal: Gaskrise, Sturm, Export, Abregeln, Notfall. Jeweils was es kostet und was man tun kann (`ereignisinfo`).

## 8. Notfall
Spiel hält an, ein Fenster: Ursache, wie viel fehlt, wie lange. Zwei Möglichkeiten mit Preis und Folge. Beim Abschalten Orte auf der Karte wählen, die werden dann wirklich dunkel. Danach steht der Grund in der Liste links, bis er behoben ist.

## 9. Worte
Leon stört sich an Sätzen wie „Passt, anschließen“ oder „Was hilft?“: Das sagt kein Mensch und kein Spiel. Beschriftungen beschreiben, was da ist oder was passiert: „Leitung bauen, 140 Tsd. €“. Geh alle Texte noch einmal durch.

## 10. Leben auf der Karte
Codex hat Lieferwagen, Lastwagen, Schiffe und Kohlezug gebaut. Lass sie fahren, ruhig und wenige, Schiffe auf dem Wasser.

## 11. Durchspielen
Neues Spiel mit Einführung bis zum ersten Winter, danach bis Jahr 4 mit einem Notfall und einer Gaskrise. Bilder bei 2560 × 1440 neben den Entwurf legen und vergleichen.

Reihenfolge wie nummeriert. Bis die Regeln liefern, mit einer Übergangslösung arbeiten. Nach jedem Schritt starten, Bild ansehen, committen, pushen, Status aktualisieren.
