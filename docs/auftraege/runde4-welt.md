# Runde 4: Welt und Oberfläche (Claude Code)

Branch `agent/welt`. Leon ist mit Baurad, Netzplan, Karten, Baumenü und Entwicklung zufrieden. Sein großes Thema ist jetzt **Übersicht**. Namen stehen in `docs/auftraege/runde4-absprache.md`, seine Bilder in `docs/bilder/feedback/runde4/`, der Entwurf für die Übersicht in `docs/entwuerfe/J-uebersicht.jpg`.

Miss dich an einer Frage: Versteht jemand, der eine Woche nicht gespielt hat, in zehn Sekunden, was los ist?

## 1. Fehler zuerst
- **Klick auf die Wunsch-Meldung** führt nur zum Ort, dort steht nichts vom Wunsch. Er war nur beim Überfahren des Sterns oben zu lesen.
- **Abreißen im Bau** fehlt (`ortskarte.gd`, `radtaten.gd` zeigen dann nur „Zurücknehmen“ und auch das nicht, sobald eine Leitung dranhängt). Alles muss jederzeit abreißbar sein, im Rad und auf der Karte gleich.
- **Der Hafen steht falsch herum**, das Schiff liegt auf der Wiese. Alle Bauwerke am Wasser zum Wasser drehen.
- **Entwicklung:** Die Äste verschwinden unten hinter der Linie. Sauber zusammenlaufen lassen, zum Beispiel in den gelben Knopf.

## 2. Leitungen entwirren
Das wichtigste Bild dieser Runde.
- **Ein Anschluss je Bauwerk.** Alle Leitungen eines Orts enden an einem Anschlussmast, die einzelnen Portale fallen weg. Wähle den Platz, der für alle Leitungen zusammen am kürzesten ist, und wechsle ihn nur, wenn es nicht anders geht.
- **Umspannwerke:** Seile enden an den Feldern im Werk selbst. Felder nach Richtung verteilen, damit sich nichts kreuzt. Das Werk darf sich dafür drehen.
- **Bündeln:** Leitungen, die ein Stück weit nah nebeneinander in dieselbe Richtung laufen, teilen sich Masten (`mast_doppel_*`, `mast_misch`) und trennen sich erst, wo sie auseinandergehen. Rechnerisch bleiben es eigene Leitungen.
- **Kreuzungen:** Höhere Spannung sichtbar oben drüber, kein Mast im Kreuzungspunkt.
- **Abzweigen:** Leitung auf eine bestehende ziehen oder aus ihr herausziehen, mit klarer Vorschau.
- **Lesbarkeit:** Beim Überfahren eines Orts oder einer Leitung leuchten die verbundenen Leitungen bis zum nächsten Knoten, der Rest tritt zurück. Weit herausgezoomt werden Leitungen einfacher und kräftiger gezeichnet.
- Bis Codex liefert, mit einfachen Übergangsmasten arbeiten. Prüfe mit einem Stand wie auf Leons Bild: fünf Umspannwerke und zwölf Leitungen auf engem Raum.

## 3. Die Liste links: Schritte und Aufträge
**Leon:** „Die Meldungen unten rechts übersieht man sehr gerne. Es sollte etwas Festes geben.“
- Links oben unter der Leiste eine ruhige, feste Liste, einklappbar. Oben der **nächste Schritt** der Einführung, darunter **angenommene Aufträge** mit Fortschritt und Restzeit, darunter **Probleme**, die gerade bestehen. Höchstens sechs Zeilen, der Rest hinter „Alle“.
- Klick öffnet die Einzelheiten direkt daneben: Was wird verlangt, wie weit bin ich, was bekomme ich, was hilft. Bei Problemen steht die Lösung als Knopf dabei.
- **Neue Seite „Aufträge“ in der Leitwarte** mit allem: neu, läuft, geschafft. Neue Anfragen von Fabriken landen hier, nicht mehr als Uhren oben in der Mitte. Oben in der Mitte bleiben nur Sturm und andere Warnungen.
- Unten rechts erscheinen nur noch kurze Nachrichten. Alles, worauf man reagieren muss, steht danach auch links.

## 4. Strom und Geld verstehen
**Leon:** „Was produzieren wir, was verbrauchen wir, wo, und wie groß ist der Schwankungsbereich? Das sind die relevanten Zahlen.“
- **Leiste oben** etwas breiter: Erzeugung und Verbrauch als zwei Balken auf derselben Skala. Bei der Erzeugung von sicher bis höchstens, beim Verbrauch von mindestens bis höchstens, je mit einem Strich für jetzt. Man sieht sofort, ob der sichere Teil den höchsten Verbrauch deckt. Siehe Entwurf. Zahlen ruhig halten, nicht jede Stunde springen lassen.
- **Seite Strom** oben neu: links wo erzeugt wird, rechts wo verbraucht wird, je Ort ein Balken mit Schwankungsbereich, gleiche Skala, Klick zeigt den Ort auf der Karte.
- **Wetterbericht** aus den Regeln: die nächsten drei Monate mit Folge, etwa „Januar: wenig Wind, 3 MW knapp“.
- **Geld oben** zeigt den normalen Monat (`erwartet`), nicht den Zufall des Tages. Weicht der letzte Monat ab, steht der Grund dabei: „−230 Tsd. Entschädigung, Leitung umgestürzt“.
- **Seite Geld:** Das Flussdiagramm fliegt raus. Stattdessen eine Gewinn- und Verlustrechnung, Monat oder Jahr, mit Vergleich zum Vorjahr, darunter eine kleine Bilanz (Anlagen, Kasse, Schulden, Eigenkapital). Jede Zeile lässt sich aufklappen: welche Kraftwerke, welche Kunden.

## 5. Einführung, die das Spiel erklärt
**Leon:** „Dass man versteht, wie verdient man hier eigentlich Geld.“ Kurze Kapitel, immer an der echten Stelle auf der Karte, höchstens zwei Sätze je Schritt. An- und abschaltbar, später weiterführbar.
1. **Das alte Kraftwerk:** Was eine Megawattstunde kostet, und warum: Gas, Betrieb, Alter.
2. **Altdorf:** Was es verbraucht und bezahlt. Verbrauch steigt abends und im Winter. Erlös minus Kosten ist dein Gewinn.
3. **Mühlbach anschließen**, dann das **Sägewerk:** neue Kunden, neue Last.
4. **Erster Windpark:** billiger Strom, aber nicht immer. Der erste Strommix.
5. **Der erste Winter:** warum man eine Reserve braucht.
6. **Leitung voll:** verstärken, zweite Leitung oder abzweigen.
7. **Die erste Anfrage** und die Auftragsliste.
8. **Das zweite Feld.**
Später, wenn es das erste Mal vorkommt: Sturm, Ökostrom, Import, Projektkredit, Rohstoffe.

## 6. Neue Regeln zeigen
- **Ökostrom:** Tarif beim Ort umschalten. Auf der Seite Umwelt der Topf: wie viel erzeugt, wer bekommt was, was bleibt übrig.
- **Projektkredit** beim Bauen: „Aus der Kasse“ oder „Als Projekt“, daneben Eigenanteil, Rate und ob der Ertrag reicht.
- **Baufirmen** als richtige Firmen mit Wappen, Stärken, Schwächen und Ruf. Ist eine unter Vertrag, zeigt die Leiste oben ihr Wappen und freie Plätze statt der Bautrupps.

## 7. Feinschliff
- **Entwicklung:** Erneuerbar und Klassisch entzerren, Namen überlappen dort. Waagerecht verschiebbar ist besser als gequetscht. Beim Überfahren steht zuerst, was es bringt, dann wie es wirkt („Laststeuerung“ hat Leon nicht verstanden).
- **Baumenü:** Symbol für Rohstoffe, die Spitzhacke ist nur ein Strich.
- **Leitwarte** soll weniger nach Web-Dashboard aussehen: Bilder der Bauwerke statt Symbolpunkte, weniger Tabellen, mehr Bezug zur Karte. Fang mit Übersicht und Strom an.
- **Wolken** verdecken beim Herauszoomen ganze Orte: durchsichtiger und kleiner oder über Orten ausblenden.

## 8. Durchspielen
Neues Spiel auf Normal mit echten Klicks und Einführung bis Jahr 3. Bilder bei 2560 × 1440 ansehen.

Reihenfolge wie nummeriert. Nach jedem Schritt starten, Bild ansehen, committen, pushen, Status aktualisieren.
