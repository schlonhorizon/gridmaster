# Spielkonzept

Stand: 2026-12-23, nach drei Web-Prototypen. „Entschieden“ stammt von Leon. „Vorschlag“ stammt von Claude und darf sich ändern.

## Worum es geht
Du übernimmst eine winzige Stromfirma mit einem alten Kraftwerk und baust daraus ein Landesnetz. Die Kunst ist nicht, möglichst viel zu bauen, sondern Strom dorthin zu bekommen, wo er gebraucht wird, auch wenn kein Wind weht oder eine Leitung umfällt.

## Entschieden
- **Kein Finanzmodell.** Verständlich ohne Vorwissen, aber mit Tiefe. Realitätsnah, vereinfacht.
- **Low-Poly-Welt, Kamera schräg von oben.** Gemütlicher, weicher Look. Tag und Nacht, Jahreszeiten, Wetter. Die Welt zeigt selbst, wie es ihr geht: Fenster ohne Strom sind dunkel, Windräder drehen nach Wind.
- **Karte aus großen Sechseck-Feldern**, die man für Geld und eine Bedingung freischaltet. Erfundene Länder, Karten sind reine Daten.
- **Freies Platzieren** von Kraftwerken, Umspannwerken, Speichern und Leitungen auf einem feinen Raster. Leitungen zieht man von Ort zu Ort. Das ist bisher Leons Lieblingsteil.
- **Städte und Fabriken baut man nicht selbst.** Sie fragen an: fester Ort, freie Platzwahl oder fremdes Kraftwerk.
- **Spannungsebenen** 20, 110 und 380 kV mit Umspannwerken dazwischen.
- **Alle Erzeugungsarten** sind möglich, von Braunkohle über Kernkraft bis Wind auf See. Merit Order und schwankende Brennstoffpreise.
- **Firma mit Abteilungen** als Skilltree, Punkte aus Meilensteinen. Start mit einem Bautrupp.
- **Netzplan** in der Draufsicht: gerade Linien, Dicke nach Spannung, Farbe nach Auslastung. Ein eigener Modus zum Umschalten, in dem man genauso frei zoomt wie in der Welt.
- **Regeln statt Handsteuerung:** Man legt fest, wie Speicher und Import arbeiten, statt jede Stunde zu regeln.
- **Flächen statt Einzelklötze:** Wind, Solar, Wind auf See und Tagebau sind markierte Flächen mit einem gemeinsamen Anschluss, die nach und nach gefüllt werden.
- **Leerer Raum ist erwünscht.** Die Karte soll nicht vollgebaut werden müssen.
- **Alte Spielstände sind bis zu einer Veröffentlichung egal.** Alles darf umgeworfen werden.
- **Brennstoff:** Es geht darum, ob genug da ist und woher es kommt. Lager sind Bauwerke, denen man Kraftwerke zuordnet. Niemand baut Straßen, Schienen oder Rohre.
- **Texte** folgen `docs/TEXTE.md`.
- **Aiden**, ein Assistent, führt durch die Einführung und meldet sich später bei allem Neuen. Jederzeit abschaltbar.
- **Karten wachsen:** zuerst `buchtal` mit 5 Feldern als Tutorial und Testkarte, dann etwa 15, später bis zu 50.

## Erste Godot-Version
Das Spiel aus dem Web-Prototyp auf der Karte `buchtal`, dazu vier Neuerungen:

1. **Bilanz: Was habe ich, was brauche ich?** Oben immer sichtbar: sicher verfügbar, mit Wind und Sonne meistens, höchster Bedarf im Jahr. Fährt man über eine Anfrage, einen wartenden Kunden oder ein Bauwerk im Baumenü, zeigt die Anzeige sofort den Stand danach.
2. **Drei Arten von Nachrichten.**
   - *Entscheidung* (Anfrage): groß in der Mitte, das Spiel hält an. Weggeklickt bleibt sie oben als Symbol mit Restzeit und lässt sich wieder öffnen. Mögliche Standorte bekommen gut sichtbare Fahnen in der Welt und im Netzplan. Vorbild: Crusader Kings.
   - *Problem* (Strom fehlt, Leitung umgestürzt, voll): rechts, bleibt bis es gelöst ist, Klick fliegt hin.
   - *Meldung* (fertig gebaut, angeschlossen): unten rechts, verschwindet von selbst.
3. **Auswahlrad.** Klick auf freie Fläche oder Loslassen einer Leitung im Leeren öffnet ein Rad um die Maus: Umspannwerk, Schaltpunkt, Windpark und so weiter, nur was dort möglich ist. Beim Leitungsziehen wird das neue Bauwerk gleich verbunden. Ist die Strecke zu lang, schlägt das Rad eine Zwischenstation vor.
4. **Netzplan als Modus** mit Taste `N`. Die Kamera hebt sich und kippt nach oben, die Welt wird zum Plan. Die gewählte Stelle und Zoomstufe bleiben erhalten.

## Danach (noch nicht bauen, aber nicht verbauen)
- Skilltree deutlich größer: Erzeugung in erneuerbarem und klassischem Pfad, mehrstufige Verbesserungen (Rotoren, Gasturbinen). Fähigkeiten erst, wenn sie spürbar sind: „Sturmfeste Masten“ erst nach dem ersten Sturm.
- Kartenansichten für Wind, Sonne und Rohstoffe wie in City Skylines.
- Langfristiges Wachstum: Bedarf, Preise und Baukosten steigen, Kraftwerke altern und müssen erneuert werden. Im Web-Prototyp hatte man spät zu viel Geld und zu wenig zu tun.
- Brennstoff mit Lager und Transport. Netzfrequenz.
- Szenarien, zum Beispiel „nur Erneuerbare“.
- Klemmbrett neu gestalten. Leon fand keinen der Reiter gut.

## Feedback aus dem letzten Prototyp
- Stark: freies Platzieren, Windflächen beim Bauen, Felder freischalten, Skilltree, Netzplan mit Liniendicken und Überfahren.
- Schwach: kein schneller Blick auf „habe ich“ gegen „brauche ich“, Nachrichten links unübersichtlich, Standorte von Anfragen schwer zu finden, kleine Tagesgrafik half nicht, Texte klangen nach KI, Ruckeln, Bauraster überlappte sich.
- Kein stark abgerundeter Standard-Look. Klare Leisten und Flächen, kleine Rundungen.
