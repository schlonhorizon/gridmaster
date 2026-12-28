# Regelwerk 2 (Runde 3): Verzweigter Entwicklungsbaum mit spuerbarem Tempo und Erfahrungsbedingungen.
# Ziel auf Normal: nach Jahr 2 ca. 5-6 Punkte, danach ca. 3/Jahr; kein Zweig vor Jahr 6 fertig.
class_name RegelnEntwicklung
extends RefCounted

const BAUM: Array = [
	# --- Bau (8) ---
	{"id": "crew2", "n": "Zweiter Bautrupp", "d": "Zwei Baustellen gleichzeitig.", "wirkung": "Du kannst ein Kraftwerk und eine Leitung parallel bauen, statt auf eins warten zu müssen.", "abt": "Bau", "zweig": "Bau", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "bautrupp", "x": 1.0, "y": 0.0},
	{"id": "fertig", "n": "Fertigteile", "d": "Bauten ab 2 Monaten sind einen Monat schneller.", "wirkung": "Jedes neue Kraftwerk und jede lange Leitung geht einen Monat früher ans Netz.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["crew2"], "bedingung": {"art": "monat", "v": 12}, "symbol": "fertig", "x": 0.0, "y": 1.0},
	{"id": "bauplanung", "n": "Bauplanung", "d": "Alle Baukosten sinken dauerhaft um 10 %.", "wirkung": "Neue Kraftwerke, Umspannwerke und Leitungen kosten dich von nun an ein Zehntel weniger.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["crew2"], "bedingung": {"art": "monat", "v": 12}, "symbol": "klemmbrett", "x": 2.0, "y": 1.0},
	{"id": "crew3", "n": "Dritter Bautrupp", "d": "Drei Baustellen gleichzeitig.", "wirkung": "Drei Baustellen laufen parallel — wichtig, wenn du ein neues Gebiet schnell anschließen willst.", "abt": "Bau", "zweig": "Bau", "c": 3, "kosten": 3, "eltern": ["fertig"], "bedingung": {"art": "monat", "v": 24}, "symbol": "bautrupp", "x": 0.0, "y": 2.0},
	{"id": "umbau", "n": "Schnellausbau", "d": "Ausbau und Modernisieren 1 Monat schneller und 15 % günstiger.", "wirkung": "Bestehende Anlagen stehen kürzer still, wenn du sie vergrößerst oder überholst.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["bauplanung"], "bedingung": {"art": "monat", "v": 18}, "symbol": "baustelle", "x": 2.0, "y": 2.0},
	{"id": "crew4", "n": "Vierter Bautrupp", "d": "Vier Baustellen gleichzeitig.", "wirkung": "Vier Baustellen gleichzeitig halten auch ein großes Landesnetz ohne Stau am Laufen.", "abt": "Bau", "zweig": "Bau", "c": 4, "kosten": 4, "eltern": ["crew3"], "bedingung": {"art": "monat", "v": 60}, "symbol": "bautrupp", "x": 0.0, "y": 3.0},
	{"id": "wartung", "n": "Vorbeugende Wartung", "d": "Alle Kraftwerke altern 30 % langsamer.", "wirkung": "Deine Kraftwerke behalten länger ihre volle Leistung und müssen seltener modernisiert werden.", "abt": "Bau", "zweig": "Bau", "c": 3, "kosten": 3, "eltern": ["umbau"], "bedingung": {"art": "alter_ort"}, "symbol": "fertig", "x": 2.0, "y": 3.0},
	{"id": "baufirmen_sk", "n": "Baufirmen", "d": "Verträge mit externen Baufirmen abschließen.", "wirkung": "Schaltet Großanlagenbauer, Erneuerbaren-Spezialisten und Billig-Bau für Engpässe frei.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["bauplanung"], "bedingung": {"art": "monat", "v": 18}, "symbol": "baustelle", "x": 3.2, "y": 2.0},

	# --- Netz (8) ---
	{"id": "trafo", "n": "Starke Trafos", "d": "Umspannwerke schaffen die Hälfte mehr.", "wirkung": "Jedes 110-kV-Umspannwerk überträgt 37,5 MW statt 25 MW — du sparst dir zusätzliche Umspannwerke.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": [], "bedingung": {}, "symbol": "uw", "x": 1.2, "y": 0.0},
	{"id": "hv", "n": "380 kV", "d": "Höchstspannung und Großumspannwerke.", "wirkung": "Trägt bis zu 160 MW über weite Strecken mit kaum Verlusten — nötig für Großkraftwerke.", "abt": "Netz", "zweig": "Netz", "c": 3, "kosten": 3, "eltern": ["trafo"], "bedingung": {"art": "mw", "v": 25}, "symbol": "uw3", "x": 0.0, "y": 1.0},
	{"id": "verlust", "n": "Verlustarme Seile", "d": "Leitungsverluste sinken um 30 %.", "wirkung": "Weniger Strom geht auf langen Leitungen als Wärme verloren, du bezahlst jeden Monat weniger Verlustkosten.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["trafo"], "bedingung": {"art": "monat", "v": 12}, "symbol": "leitung", "x": 1.2, "y": 1.0},
	{"id": "sturm", "n": "Sturmfeste Masten", "d": "Stürme reißen nur noch halb so viele Leitungen um.", "wirkung": "Bei jedem Herbststurm fallen halb so viele Leitungen aus, und du kannst kritische Trassen einzeln verstärken.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["trafo"], "bedingung": {"art": "sturm_schaden", "v": 2}, "symbol": "sturm", "x": 2.8, "y": 1.0},
	{"id": "leittechnik", "n": "Digitale Leittechnik", "d": "110- und 380-kV-Leitungen tragen 15 % mehr Leistung.", "wirkung": "Bestehende Hochspannungsleitungen transportieren sofort mehr Strom ohne Neubau.", "abt": "Netz", "zweig": "Netz", "c": 3, "kosten": 3, "eltern": ["hv", "verlust"], "bedingung": {"art": "monat", "v": 36}, "symbol": "netzplan", "x": 0.6, "y": 2.0},
	{"id": "verstaerkung", "n": "Hochlast-Verstärkung", "d": "Verstärkte Leitungen tragen 15 % mehr Leistung.", "wirkung": "Leitungen, die du gegen Sturm verstärkst, schaffen zusätzlich 15 % mehr Megawatt.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["sturm"], "bedingung": {}, "symbol": "leitung", "x": 2.2, "y": 2.0},
	{"id": "auto", "n": "Störungsdienst", "d": "Umgestürzte Leitungen werden sofort ohne Bautrupp repariert.", "wirkung": "Nach einem Sturm richten Bereitschaftstrupps kaputte Leitungen automatisch auf, du zahlst nur die Reparatur.", "abt": "Netz", "zweig": "Netz", "c": 3, "kosten": 3, "eltern": ["sturm"], "bedingung": {"art": "sturm_schaden", "v": 3}, "symbol": "sturm", "x": 3.4, "y": 2.0},
	{"id": "smartgrid", "n": "Laststeuerung", "d": "Abendspitzen der Kunden sinken um 6 %.", "wirkung": "Abends zwischen 17 und 21 Uhr verbrauchen Kunden 6 % weniger Spitzenstrom — du brauchst weniger Reservekraftwerke.", "abt": "Netz", "zweig": "Netz", "c": 4, "kosten": 4, "eltern": ["leittechnik"], "bedingung": {"art": "monat", "v": 60}, "symbol": "netzplan", "x": 0.6, "y": 3.0},

	# --- Erzeugung: Erneuerbar (19) ---
	{"id": "rotor1", "n": "Rotoren I", "d": "Deine Windparks liefern 15 % mehr Strom.", "wirkung": "Alle eigenen Windparks holen aus demselben Wind spürbar mehr Megawatt heraus.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "wind", "x": 0.0, "y": 0.0},
	{"id": "solar_m", "n": "Mittlere Solarparks", "d": "Stärkere Solarfelder (2,6 MW je Zelle) und größere Flächen bis 16 Zellen.", "wirkung": "Jede neue Solarzelle leistet deutlich mehr, und deine Solarparks dürfen doppelt so groß werden.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": [], "bedingung": {"art": "solar_monate", "v": 12}, "symbol": "solar", "x": 2.0, "y": 0.0},
	{"id": "bat", "n": "Batteriespeicher", "d": "Kleine Speicher (6 MW / 24 MWh) für den Abend.", "wirkung": "Nimmt mittags überschüssigen Wind- und Solarstrom auf und gibt ihn abends wieder ins Netz ab.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "bat", "x": 4.0, "y": 0.0},
	{"id": "wind_m", "n": "Mittlere Windparks", "d": "Stärkere Windräder (3,2 MW je Zelle) und größere Flächen bis 16 Zellen.", "wirkung": "Nutzt gute Windflächen mit stärkeren Anlagen und erlaubt doppelt so große Windparks.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["rotor1"], "bedingung": {"art": "wind_monate", "v": 12}, "symbol": "wind", "x": 0.0, "y": 1.0},
	{"id": "solar_g", "n": "Große Solarparks", "d": "Hochleistungs-Solarfelder (3,8 MW je Zelle), Flächen bis 28 Zellen und +12 % Ertrag.", "wirkung": "Große Solarflächen bis 28 Zellen plus 12 % mehr Strom bei allen eigenen Solaranlagen.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["solar_m"], "bedingung": {"art": "solar_monate", "v": 36}, "symbol": "solar", "x": 2.0, "y": 1.0},
	{"id": "wasser_m", "n": "Mittlere Wasserkraft", "d": "Erhöht Effizienz mittlerer Staustufen am Bergfluss.", "wirkung": "Verlässliche, CO₂-freie Dauerleistung am Bergfluss ohne Brennstoffkosten.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["solar_m"], "bedingung": {"art": "feld_typ", "v": "G"}, "symbol": "wasser", "x": 3.0, "y": 1.0},
	{"id": "bat_m", "n": "Mittlere Speicher", "d": "110-kV-Speicher mit 16 MW / 64 MWh.", "wirkung": "Speichert genug Strom, um eine ganze Stadt sicher durch die abendliche Spitze zu bringen.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["bat"], "bedingung": {"art": "bat_monate", "v": 12}, "symbol": "bat", "x": 4.0, "y": 1.0},
	{"id": "rotor2", "n": "Rotoren II", "d": "Weitere +15 % Windleistung auf allen eigenen Parks.", "wirkung": "Steigert den Ertrag jedes eigenen Windparks noch einmal, ohne neuen Platz zu brauchen.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["wind_m"], "bedingung": {"art": "wind_monate", "v": 24}, "symbol": "wind", "x": 0.0, "y": 2.0},
	{"id": "off", "n": "Wind auf See", "d": "Seewindflächen im Meer (6 MW je Zelle, bis 12 Zellen).", "wirkung": "Auf dem Meer weht der Wind stetiger als an Land — ideal für große Erneuerbare-Anteile.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["wind_m"], "bedingung": {"art": "wind_monate", "v": 24}, "symbol": "off", "x": 1.0, "y": 2.0},
	{"id": "wasser_g", "n": "Große Wasserkraft", "d": "Speicherkraftwerke an großen Staustufen im Bergfluss.", "wirkung": "Sichert den Grundbedarf eines ganzen Gebiets sauber und dauerhaft ab.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["wasser_m"], "bedingung": {"art": "monat", "v": 42}, "symbol": "wasser", "x": 3.0, "y": 2.0},
	{"id": "bat_g", "n": "Großspeicher", "d": "40 MW / 160 MWh und 94 % Ladewirkungsgrad für alle Speicher.", "wirkung": "Großspeicher für 110/380 kV und weniger Ladeverlust bei jedem einzelnen deiner Speicher.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["bat_m"], "bedingung": {"art": "bat_monate", "v": 36}, "symbol": "bat", "x": 4.0, "y": 2.0},
	{"id": "wind_g", "n": "Große Windparks", "d": "Großanlagen (4,8 MW je Zelle) und Windflächen bis 28 Zellen.", "wirkung": "Viel Windleistung auf einer einzigen Fläche mit einem gemeinsamen Anschluss.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["rotor2"], "bedingung": {"art": "wind_monate", "v": 42}, "symbol": "wind", "x": 0.0, "y": 3.0},
	{"id": "rotor3", "n": "Rotoren III", "d": "Nochmals +15 % Windleistung durch Hochleistungstürme.", "wirkung": "Schöpft den Höhenwind voll aus und macht bestehende Windparks deutlich stärker.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 4, "kosten": 4, "eltern": ["wind_g"], "bedingung": {"art": "wind_monate", "v": 60}, "symbol": "wind", "x": 0.0, "y": 4.0},
	{"id": "off_g", "n": "Große Seewindparks", "d": "Starke Seeanlagen (9 MW je Zelle) und Seeflächen bis 24 Zellen.", "wirkung": "Versorgt ganze Industrieregionen mit grünem Strom vom Meer.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 4, "kosten": 4, "eltern": ["off", "wind_g"], "bedingung": {"art": "wind_monate", "v": 60}, "symbol": "off", "x": 1.0, "y": 4.0},
	{"id": "bio_sk", "n": "Biogas", "d": "Kleine, grundlastfähige Biogasanlagen (4,5 MW).", "wirkung": "Läuft auch bei Flaute und Dunkelheit, zählt als Ökostrom und leistet nahe Dörfern mehr.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "bio", "x": 5.2, "y": 0.0},
	{"id": "bio_m", "n": "Mittleres Biogas", "d": "11-MW-Biogasanlagen und Ausbau.", "wirkung": "Verlässliche erneuerbare Reserve ohne CO₂ für mittlere Orte und 110-kV-Netze.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["bio_sk"], "bedingung": {"art": "monat", "v": 12}, "symbol": "bio", "x": 5.2, "y": 1.0},
	{"id": "geo_sk", "n": "Geothermie", "d": "18-MW-Erdwärmekraftwerke auf Wärmevorkommen.", "wirkung": "Erzeugt Tag und Nacht sauberen Strom ohne Wind, Sonne oder Brennstoff — nur im Hochtal.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["bio_m"], "bedingung": {"art": "feld_typ", "v": "G"}, "symbol": "geo", "x": 5.2, "y": 2.0},
	{"id": "geo_g", "n": "Große Geothermie", "d": "42-MW-Tiefengeothermie für 110 oder 380 kV.", "wirkung": "Ersetzt ein ganzes Kohlekraftwerk mit 100 % Ökostrom rund um die Uhr.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["geo_sk"], "bedingung": {"art": "monat", "v": 48}, "symbol": "geo", "x": 5.2, "y": 3.0},
	{"id": "psw_sk", "n": "Pumpspeicher", "d": "32 MW / 192 MWh Großspeicher im Hochtal.", "wirkung": "Pumpt günstigen Überschussstrom den Berg hoch und liefert 6 Stunden lang starke Reserve.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["bat_m"], "bedingung": {"art": "feld_typ", "v": "G"}, "symbol": "psw", "x": 4.0, "y": 3.0},

	# --- Erzeugung: Klassisch (15) ---
	{"id": "gasturbine1", "n": "Gasturbinen I", "d": "Gaskraftwerke liefern 12 % mehr Leistung bei gleichem Brennstoff.", "wirkung": "Jedes eigene Gaskraftwerk gibt mehr Strom ab und senkt deine Kosten je MWh.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "gas", "x": 1.0, "y": 0.0},
	{"id": "gas_m", "n": "Mittlere Gaskraftwerke", "d": "28-MW-Gaskraftwerke für 20 oder 110 kV und Ausbau.", "wirkung": "Schnelle Reserve für ganze Städte, auch direkt aus kleinen Gaskraftwerken ausbaubar.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["gasturbine1"], "bedingung": {"art": "gas_monate", "v": 12}, "symbol": "gas", "x": 1.0, "y": 1.0},
	{"id": "gasturbine2", "n": "GuD-Turbinen", "d": "18 % weniger Gasverbrauch und CO₂ bei allen Gaskraftwerken.", "wirkung": "Spart jeden Monat bares Geld beim Gas-Einkauf und schützt vor steigenden CO₂-Abgaben.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gas_m"], "bedingung": {"art": "gas_monate", "v": 24}, "symbol": "gas", "x": 0.0, "y": 2.0},
	{"id": "kohle_g", "n": "Große Kohlekraft", "d": "Schaltet große Stein- (70 MW) und Braunkohleblöcke (80 MW) frei.", "wirkung": "Liefert riesige Dauerleistung bei wenig Platzbedarf, verursacht aber hohe CO₂-Werte.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gas_m"], "bedingung": {"art": "monat", "v": 24}, "symbol": "kohle", "x": 1.2, "y": 2.0},
	{"id": "atom", "n": "Kernkraft", "d": "90-MW-Kernkraftwerke bauen.", "wirkung": "Teuer und lang im Bau, liefert danach aber 90 MW CO₂-freien Strom rund um die Uhr.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 4, "kosten": 4, "eltern": ["gas_m"], "bedingung": {"art": "mw", "v": 45}, "symbol": "atom", "x": 2.5, "y": 2.0},
	{"id": "gas_g", "n": "Große Gaskraftwerke", "d": "60-MW-GuD-Anlagen für 110 oder 380 kV.", "wirkung": "Große, schnell regelbare Kraftwerke als Rückgrat für ein starkes Wind- und Solarnetz.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gasturbine2"], "bedingung": {"art": "gas_monate", "v": 42}, "symbol": "gas", "x": 0.0, "y": 3.0},
	{"id": "abscheidung", "n": "CO₂-Abscheidung", "d": "Senkt CO₂-Kosten aller fossilen Kraftwerke um 40 %.", "wirkung": "Hält Gas- und Kohlekraftwerke trotz strengerer Umwelt-Grenzwerte und hoher CO₂-Preise rentabel.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 4, "kosten": 4, "eltern": ["gasturbine2", "kohle_g"], "bedingung": {"art": "co2_hoch", "v": 45}, "symbol": "braun", "x": 1.2, "y": 3.0},
	{"id": "atom_g", "n": "Doppelreaktor", "d": "180-MW-Kernkraftwerke für 380 kV.", "wirkung": "Deckt den gesamten Grundbedarf großer Karten aus einem einzigen CO₂-freien Standort.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 4, "kosten": 4, "eltern": ["atom"], "bedingung": {"art": "monat", "v": 60}, "symbol": "atom", "x": 2.5, "y": 3.0},
	{"id": "oel_sk", "n": "Ölkraftwerke", "d": "Günstige Spitzenlast-Ölkraftwerke (16 MW) für Notfälle.", "wirkung": "In einem Monat gebaut und billig in der Anschaffung — springt nur an, wenn sonst Strom fehlen würde.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "oel", "x": 3.6, "y": 0.0},
	{"id": "oel_g", "n": "Große Ölkraftwerke", "d": "38-MW-Ölkraftwerke für 110 kV.", "wirkung": "Große Notfallreserve für Flauten, solange sie nur wenige Stunden im Monat läuft.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["oel_sk"], "bedingung": {"art": "monat", "v": 18}, "symbol": "oel", "x": 3.6, "y": 1.0},
	{"id": "lager_sk", "n": "Große Brennstofflager", "d": "Schaltet mittlere und große Lager für Kohle, Gas und Öl frei.", "wirkung": "Mittlere und große Lager speichern deutlich mehr Vorrat für große Kraftwerke und lange Winter.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["gasturbine1"], "bedingung": {"art": "monat", "v": 12}, "symbol": "lager_g", "x": 2.4, "y": 1.0},
	{"id": "gasfeld_sk", "n": "Gasförderung", "d": "Eigenes Erdgas auf Gasvorkommen fördern.", "wirkung": "Macht deine Gaskraftwerke unabhängig vom Weltmarktpreis, senkt aber die Zufriedenheit naher Dörfer.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["lager_sk"], "bedingung": {"art": "gas_monate", "v": 6}, "symbol": "gasfeld", "x": 3.6, "y": 2.0},
	{"id": "tagebau_sk", "n": "Tagebau", "d": "Braunkohle im Revier selbst fördern.", "wirkung": "Versorgt Braunkohlekraftwerke direkt vor Ort, belastet aber Luftqualität und Nachbardörfer.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["lager_sk"], "bedingung": {"art": "feld_typ", "v": "C"}, "symbol": "tagebau", "x": 4.8, "y": 2.0},
	{"id": "bergwerk_sk", "n": "Bergwerk", "d": "Steinkohle auf Vorkommen unter Tage fördern.", "wirkung": "Fördert eigene Steinkohle mit weniger Umweltbelastung als ein Tagebau.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["lager_sk"], "bedingung": {"art": "monat", "v": 18}, "symbol": "bergwerk", "x": 6.0, "y": 2.0},
	{"id": "bohrinsel_sk", "n": "Bohrinsel", "d": "Gas oder Öl auf See fördern.", "wirkung": "Fördert große Mengen Gas oder Öl weit draußen im Meer, ohne Dörfer zu verärgern.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gasfeld_sk"], "bedingung": {"art": "monat", "v": 36}, "symbol": "bohrinsel", "x": 3.6, "y": 3.0},

	# --- Handel (8) ---
	{"id": "boerse", "n": "Börsenzugang", "d": "14 €/MWh besserer Preis bei Import und Export.", "wirkung": "An der Grenzleitung zahlst du weniger für zugekauften Strom und bekommst mehr für Überschüsse.", "abt": "Handel", "zweig": "Handel", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "geld", "x": 0.5, "y": 0.0},
	{"id": "bank", "n": "Gute Bonität", "d": "Doppelter Bankkredit, bis zu 4 Kredite, niedrigere Zinsen.", "wirkung": "Verbessert deine Bewertung bei der Bank und verschafft dir schneller Liquidität für große Ausbauten.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": [], "bedingung": {}, "symbol": "firma", "x": 2.5, "y": 0.0},
	{"id": "vertrag", "n": "Brennstoffverträge", "d": "Gas- oder Kohlepreis ein Jahr festschreiben.", "wirkung": "Schützt dich 12 Monate lang vor Preissprüngen und bringt höhere Projektkredite für Gaskraftwerke.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": ["boerse"], "bedingung": {"art": "monat", "v": 12}, "symbol": "klemmbrett", "x": 0.0, "y": 1.0},
	{"id": "investoren", "n": "Private Investoren", "d": "Schaltet fremde Wind- und Solarparks als Anfragen frei.", "wirkung": "Fremde Betreiber bauen Parks auf eigene Kosten — du schließt sie an und kaufst ihren günstigen Strom.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": ["boerse"], "bedingung": {"art": "monat", "v": 18}, "symbol": "anfrage", "x": 1.2, "y": 1.0},
	{"id": "anleihe_sk", "n": "Anleihen", "d": "Große, endfällige Unternehmensanleihen ausgeben.", "wirkung": "Du bekommst 6 Mio. € sofort und zahlst 5 Jahre lang nur Zinsen — am Laufzeitende wird alles auf einmal fällig.", "abt": "Handel", "zweig": "Handel", "c": 3, "kosten": 3, "eltern": ["bank"], "bedingung": {"art": "mw", "v": 25}, "symbol": "geld", "x": 2.0, "y": 1.0},
	{"id": "foerderung_sk", "n": "Förderprogramme", "d": "15 % Baurabatt auf Erneuerbare und günstige Förderkredite.", "wirkung": "Wind, Solar, Wasser, Biogas, Geothermie und Speicher werden dauerhaft billiger und staatlich bezuschusst.", "abt": "Handel", "zweig": "Handel", "c": 3, "kosten": 3, "eltern": ["bank"], "bedingung": {"art": "monat", "v": 18}, "symbol": "geld", "x": 3.2, "y": 1.0},
	{"id": "ruf", "n": "Guter Ruf", "d": "Doppelte Anschlussprämien bei neuen Kunden.", "wirkung": "Jeder neu angeschlossene Ort und jede erfüllte Anfrage bringt dir doppelt so viel Startprämie in die Kasse.", "abt": "Handel", "zweig": "Handel", "c": 3, "kosten": 3, "eltern": ["investoren"], "bedingung": {"art": "monat", "v": 36}, "symbol": "fertig", "x": 1.2, "y": 2.0},
	{"id": "hafenhandel", "n": "Hafenhandel", "d": "Kohlehafen an der Küste für günstigen Einkauf und Export.", "wirkung": "Senkt Steinkohle-Einkaufspreise um 15 % und erlaubt den Verkauf überschüssiger Kohle über See.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": ["vertrag"], "bedingung": {"art": "feld_typ", "v": "K"}, "symbol": "kohlehafen", "x": 0.0, "y": 2.0},
]

const MEILENSTEINE_R2: Array = [
	{"id": "licht", "n": "Licht an", "d": "Altdorf versorgen", "pt": 0},
	{"id": "drei", "n": "Vier Kunden", "d": "4 Kunden am Netz", "pt": 0},
	{"id": "f2", "n": "Erste Erweiterung", "d": "2 Felder besitzen", "pt": 1, "min_felder": 2},
	{"id": "mw8", "n": "8 Megawatt", "d": "8 MW Spitze versorgen", "pt": 1},
	{"id": "uw", "n": "Hochspannung", "d": "2 Umspannwerke mit 110 kV verbinden", "pt": 1},
	{"id": "f3", "n": "Expansion", "d": "3 Felder besitzen", "pt": 1, "min_felder": 3},
	{"id": "anf", "n": "Gute Nachbarn", "d": "2 Anfragen erfüllen", "pt": 1},
	{"id": "mw15", "n": "15 Megawatt", "d": "15 MW Spitze versorgen", "pt": 1},
	{"id": "ruhe", "n": "Verlässlich", "d": "6 Monate ohne Ausfall", "pt": 1},
	{"id": "mod1", "n": "Generalüberholt", "d": "Ein gealtertes Kraftwerk modernisieren", "pt": 1},
	{"id": "ausbau1", "n": "Wachstum vor Ort", "d": "Ein Kraftwerk am Standort ausbauen", "pt": 2},
	{"id": "bat1", "n": "Strom auf Vorrat", "d": "Einen Speicher ans Netz bringen", "pt": 1},
	{"id": "mw30", "n": "30 Megawatt", "d": "30 MW Spitze versorgen", "pt": 2},
	{"id": "sturm", "n": "Sturmerprobt", "d": "Einen Sturm ohne Ausfall überstehen", "pt": 1},
	{"id": "gruen50", "n": "Halb grün", "d": "Einen Monat mit 50 % Erneuerbaren, ab 15 MW", "pt": 1},
	{"id": "roh1", "n": "Eigene Förderung", "d": "Eine Rohstoff-Anlage in Betrieb nehmen", "pt": 1},
	{"id": "mw50", "n": "50 Megawatt", "d": "50 MW Spitze versorgen", "pt": 2},
	{"id": "anf5", "n": "Gefragter Partner", "d": "6 Anfragen erfüllen", "pt": 1},
	{"id": "gruen", "n": "Grüner Monat", "d": "Einen Monat mit 70 % Erneuerbaren, ab 20 MW", "pt": 2},
	{"id": "jahr12", "n": "Ein Jahr Licht", "d": "12 Monate ohne Ausfall", "pt": 1},
	{"id": "off1", "n": "Auf hoher See", "d": "Einen Windpark auf See betreiben", "pt": 2},
	{"id": "hv_leitung", "n": "Höchstspannung", "d": "Eine 380-kV-Leitung in Betrieb nehmen", "pt": 2},
	{"id": "mw80", "n": "80 Megawatt", "d": "80 MW Spitze versorgen", "pt": 2},
	{"id": "jahr", "n": "Zwei Jahre Licht", "d": "24 Monate ohne Ausfall", "pt": 2},
	{"id": "mw120", "n": "120 Megawatt", "d": "120 MW Spitze versorgen", "pt": 2},
	{"id": "alle", "n": "Ganzes Land", "d": "Alle Felder besitzen", "pt": 2},
	{"id": "f7", "n": "Regionalversorger", "d": "7 Felder besitzen", "pt": 2, "min_felder": 7},
	{"id": "f12", "n": "Landesnetz", "d": "12 Felder besitzen", "pt": 2, "min_felder": 12},
]


static func meilensteine_fuer_karte(feld_anzahl: int) -> Array:
	var erg: Array = []
	for g: Dictionary in MEILENSTEINE_R2:
		var min_f: int = int(g.get("min_felder", 0))
		if min_f > 0 and feld_anzahl < min_f:
			continue
		erg.append(g)
	return erg


static func knoten(k: String) -> Dictionary:
	for x: Dictionary in BAUM:
		if String(x["id"]) == k:
			return x
	return {}


static func gruppiert() -> Dictionary:
	var erg: Dictionary = {"Bau": [], "Netz": [], "Erzeugung": [], "Handel": []}
	for x: Dictionary in BAUM:
		var abt: String = String(x["abt"])
		(erg[abt] as Array).append(x)
	return erg


static func bedingung_erfuellt(s: Dictionary, bed: Dictionary) -> bool:
	if bed.is_empty():
		return true
	var art: String = String(bed.get("art", ""))
	var st: Dictionary = s.get("st", {})
	match art:
		"sturm_erlebt":
			return int(st.get("stuerme", 0)) >= int(bed.get("v", 1))
		"sturm_schaden":
			return int(st.get("sturm_schaden", 0)) >= int(bed.get("v", 2))
		"monat":
			return int(s.get("m", 0)) >= int(bed.get("v", 12))
		"wind_monate":
			return int(st.get("wind_monate", 0)) >= int(bed.get("v", 12))
		"solar_monate":
			return int(st.get("solar_monate", 0)) >= int(bed.get("v", 12))
		"gas_monate":
			return int(st.get("gas_monate", 0)) >= int(bed.get("v", 12))
		"kohle_monate":
			return int(st.get("kohle_monate", 0)) >= int(bed.get("v", 12))
		"bat_monate":
			return int(st.get("bat_monate", 0)) >= int(bed.get("v", 12))
		"alter_ort":
			var sites: Dictionary = s["sites"]
			for id: String in sites:
				var o: Dictionary = sites[id]
				var t: Dictionary = RegelnDaten.ARTEN[o["k"]]
				if String(t["t"]) == "g" and not bool(t.get("priv", 0)):
					if float(RegelnR2.zustand(s, o)["wert"]) < 0.75:
						return true
			return false
		"co2_hoch":
			return RegelnR2.co2_preis(s) >= float(bed.get("v", 45.0))
		"mw":
			return float(st.get("mw", 0.0)) >= float(bed.get("v", 20.0))
		"feld_typ":
			var felder: Dictionary = RegelnLand.karte()["felder"]
			var gesucht: String = String(bed.get("v", ""))
			for fid: String in s["own"]:
				if String(felder[fid]["t"]) == gesucht:
					return true
			return false
		_:
			return true


static func darf_lernen_r2(s: Dictionary, k: String) -> String:
	var x: Dictionary = knoten(k)
	if x.is_empty():
		return "grund.unbekannte_faehigkeit"
	if RegelnDaten.hat_faehigkeit(s, k):
		return "grund.schon_gelernt"
	for elter_id: String in x["eltern"]:
		if not RegelnDaten.hat_faehigkeit(s, elter_id):
			var elter: Dictionary = knoten(elter_id)
			return "grund.erst_faehigkeit|%s" % String(elter.get("n", elter_id))
	var bed: Dictionary = x["bedingung"]
	if not bedingung_erfuellt(s, bed):
		var art: String = String(bed.get("art", ""))
		if bed.has("v"):
			return "grund.bedingung_skill|%s|%s" % [art, str(bed["v"])]
		return "grund.bedingung_skill|%s" % art
	var kosten: int = int(x["c"])
	if int(s["pt"]) < kosten:
		return "grund.punkte_noetig|%d" % kosten
	return ""


static func lerne_r2(s: Dictionary, k: String) -> bool:
	if not darf_lernen_r2(s, k).is_empty():
		return false
	var x: Dictionary = knoten(k)
	s["pt"] = int(s["pt"]) - int(x["c"])
	(s["sk"] as Dictionary)[k] = 1
	return true


static func ziel_erfuellt_r2(s: Dictionary, id: String, feld_anzahl: int) -> bool:
	var st: Dictionary = s["st"]
	match id:
		"drei":
			return int(st["orte"]) >= 4
		"f2":
			return (s["own"] as Array).size() >= 2
		"mw8":
			return float(st["mw"]) >= 8.0
		"mw15":
			return float(st["mw"]) >= 15.0
		"anf":
			return int(st["anf"]) >= 2
		"ruhe":
			return int(st["ruhe"]) >= 6
		"ausbau1":
			return int(st.get("ausgebaut", 0)) >= 1
		"mod1":
			return int(st.get("modernisiert", 0)) >= 1
		"bat1":
			for o: Dictionary in RegelnDaten.alle_orte(s, "g"):
				var src_b: String = String(RegelnDaten.ARTEN[o["k"]].get("src", ""))
				if (src_b == "bat" or src_b == "psw") and not RegelnDaten.leitungen_von(s, String(o["id"])).is_empty():
					return true
			return false
		"mw30":
			return float(st["mw"]) >= 30.0
		"sturm":
			return int(st["sturm"]) >= 1
		"gruen50":
			return float(st["gruen"]) >= 0.5 and float(st["mw"]) >= 15.0
		"roh1":
			for id_r: String in s["sites"]:
				var or_o: Dictionary = s["sites"][id_r]
				if String(or_o["st"]) == "ok" and String(RegelnDaten.ARTEN[or_o["k"]].get("b", "")) == "Rohstoffe":
					return true
			return false
		"mw50":
			return float(st["mw"]) >= 50.0
		"anf5":
			return int(st["anf"]) >= 6
		"gruen":
			return float(st["gruen"]) >= 0.7 and float(st["mw"]) >= 20.0
		"jahr12":
			return int(st["ruhe"]) >= 12
		"off1":
			for o: Dictionary in RegelnDaten.alle_orte(s, "g"):
				var mod_off: String = String(RegelnDaten.ARTEN[o["k"]].get("modell", ""))
				if (mod_off == "off" or mod_off == "seepark") and float(o.get("mw", RegelnDaten.ARTEN[o["k"]].get("mw", 0.0))) > 0.0 and not RegelnDaten.leitungen_von(s, String(o["id"])).is_empty():
					return true
			return false
		"hv_leitung":
			for l: Dictionary in s["lines"]:
				if int(l["v"]) == 2 and String(l["st"]) == "ok":
					return true
			return false
		"mw80":
			return float(st["mw"]) >= 80.0
		"jahr":
			return int(st["ruhe"]) >= 24
		"mw120":
			return float(st["mw"]) >= 120.0
		_:
			return RegelnDaten.ziel_erfuellt(s, id, feld_anzahl)
