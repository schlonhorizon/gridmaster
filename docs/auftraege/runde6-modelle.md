# Runde 6: Modelle (Codex)

Branch `agent/modelle`. Lies zuerst `runde6-absprache.md`. Bilder in `docs/bilder/feedback/runde6/`. Die Punkte 1 bis 4 werden in dieser Runde gebraucht, 5 bis 7 sind Vorrat. Jeden Punkt einzeln pushen und als bereit melden, Claude Code baut sofort ein.

1. **Aiden**, der Begleiter. Der Assistent, der durch die Einführung führt. Anfang 30, freundlich, etwas übernächtigt, aufgekrempeltes Hemd, Warnweste, Tablet unter dem Arm. Büste im Stil der Spielwelt: klare Flächen, wenige Farben, weiches Licht. Fünf Bilder nach Absprache in `spiel/modelle/begleiter/`, gleicher Ausschnitt, nur Gesicht und Haltung ändern sich. Leon ist hier skeptisch: Er muss sympathisch aussehen und nicht wie eine Schachfigur. Mach zwei bis drei Entwürfe, sieh sie dir bei 150 × 168 Pixeln an und nimm den besten. Keine Ähnlichkeit mit echten Personen oder bekannten Figuren.
2. **Parks.** Einzelne Bausteine ohne große Bodenplatte, passend zu Zellen mit 2,5 km Radius:
   - `windrad`, `windrad_m`, `windrad_g` (`Rotor*` wie bisher), kleines Fundament und Stichweg
   - `solarfeld_1` bis `_3`, dem Hang angepasst, dicht aneinander ohne Lücke
   - `seerad`, `seerad_g`
   - `parkanschluss` für Wind und Solar, `seeplattform` als Umspannplattform. Hier kommt die eine Leitung an.
3. **Masten.** Alle Masten und Portale schlanker und etwa 30 % kleiner. Dazu `mast_20_2`, `mast_110_2`, `mast_380_2` mit zwei klar getrennten Stromkreisen und eigenen Seilpunkten, `kabelende_20` für den Übergang ins Erdkabel. Auch bei vielen Masten nebeneinander muss die Karte ruhig wirken.
4. **Staumauern** `wasser`, `wasser_m`, `wasser_g`: quer über den Fluss, Anschluss an beide Ufer, oben Stausee, unten Auslauf, Krafthaus am Rand. Heute steht das Kraftwerk auf einem Klotz neben dem Wasser. Maße für Flussbreite und Uferhöhe in die `README.md`.
5. **Stützmauern und Terrassen** als Bausteine: gerade, Ecke, Ende, in zwei Höhen. Sie ersetzen die hohen Sockel am Hang.
6. **Tagebau als Fläche:** Zellen unberührt, im Abbau, leer, begrünt, dazu ein Bagger, der mitwandert.
7. **Mehr Abwechslung** bei den Betrieben, je eine zweite Form für `molkerei`, `baeckerei`, `papier`, `moebel`, `fahrrad`.

Nach jedem Punkt auf der Karte und als kleines Bild ansehen, committen, pushen, `docs/status/modelle.md` aktualisieren. Lieber wenige Punkte richtig gut als alle schnell.
