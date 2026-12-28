# Runde 7: Modelle (Codex)

Branch `agent/modelle`. Lies zuerst `runde7-absprache.md`. Punkte 1 bis 3 werden gebraucht, der Rest ist Vorrat. Jeden Punkt einzeln pushen.

1. **Lager mit sichtbarem Füllstand**, je klein, mittel, groß. `Modelle.fuellstand(knoten, 0.0 bis 1.0)`:
   - `lager_k`: Halde mit Förderband, der Haufen wächst und schrumpft. Stein- und Braunkohle unterscheiden sich in der Farbe.
   - `lager_g`: Kugel- oder Glockenspeicher. Bei der Glocke hebt sich der Deckel, bei Kugeln zeigt ein Band den Stand.
   - `lager_o`: Tanks mit Schwimmdach, das steigt und sinkt.
   Aus der Ferne muss man voll und leer unterscheiden können.
2. **Symbole:** Vorrat, Lager Kohle, Gas, Öl, Lieferant, Liefervertrag, Tagespreis, Versorgung, Vorrat knapp, Lieferausfall. Bei 18 Pixeln erkennbar.
3. **Nordland:** Menübild der Karte mit zwölf Gebieten im Stil des Bilds von Buchtal. Rechenzentrum, Chemiepark, Hauptstadt und Seestadt auf der neuen Karte ansehen. Jede der beiden großen Städte bekommt ein eigenes Wahrzeichen.
4. **Versorgung in Bewegung:** Tankwagen, Kohlelaster, kurzer Kohlezug, Gastanker. Passend zu den vorhandenen Fahrzeugen.
5. **Aiden:** zwei weitere Mienen `nachdenklich` und `zeigt`, gleicher Ausschnitt und Stil wie die fünf vorhandenen.
6. **Ruhige Landschaft** für die größere Karte: einzelne Höfe, Felder, Waldstücke, Feldwege, Schafe. Gedämpfte Farben, gut für viele Kopien.

Nach jedem Punkt auf der Karte und als kleines Bild ansehen, committen, pushen, `docs/status/modelle.md` aktualisieren. Lieber wenige Punkte richtig gut als alle schnell.
