# Regelwerk 2 (Runde 3): Verzweigter Entwicklungsbaum mit spuerbarem Tempo und Erfahrungsbedingungen.
# Ziel auf Normal: nach Jahr 2 ca. 5-6 Punkte, danach ca. 3/Jahr; kein Zweig vor Jahr 6 fertig.
class_name RegelnEntwicklung
extends RefCounted

const BAUM: Array = [
	# --- Bau (8) ---
	{"id": "crew2", "n": "Zweiter Bautrupp", "d": "Du kannst zwei Baustellen gleichzeitig betreiben.", "wirkung": "Ein Kraftwerk und eine Leitung lassen sich parallel bauen, sodass kein Auftrag auf den anderen warten muss.", "abt": "Bau", "zweig": "Bau", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "bautrupp", "x": 1.0, "y": 0.0},
	{"id": "fertig", "n": "Fertigteile", "d": "Alle Bauten ab zwei Monaten Bauzeit werden einen Monat schneller fertig.", "wirkung": "Jedes neue Kraftwerk und jede längere Leitung geht einen Monat früher ans Netz.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["crew2"], "bedingung": {"art": "monat", "v": 12}, "symbol": "fertig", "x": 0.0, "y": 1.0},
	{"id": "bauplanung", "n": "Bauplanung", "d": "Alle Baukosten sinken dauerhaft um 10 %.", "wirkung": "Neue Kraftwerke, Umspannwerke, Lager und Leitungen kosten ab sofort ein Zehntel weniger.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["crew2"], "bedingung": {"art": "monat", "v": 12}, "symbol": "klemmbrett", "x": 2.0, "y": 1.0},
	{"id": "crew3", "n": "Dritter Bautrupp", "d": "Du kannst drei Baustellen gleichzeitig betreiben.", "wirkung": "Drei Baustellen laufen parallel, was besonders hilft, wenn ein neues Gebiet schnell angeschlossen werden soll.", "abt": "Bau", "zweig": "Bau", "c": 3, "kosten": 3, "eltern": ["fertig"], "bedingung": {"art": "monat", "v": 24}, "symbol": "bautrupp", "x": 0.0, "y": 2.0},
	{"id": "umbau", "n": "Schnellausbau", "d": "Ausbau und Modernisieren kosten 15 % weniger und gehen ab zwei Monaten einen Monat schneller.", "wirkung": "Bestehende Kraftwerke stehen kürzer still, wenn du sie ausbaust oder modernisierst, und der Umbau belastet die Kasse weniger.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["bauplanung"], "bedingung": {"art": "monat", "v": 18}, "symbol": "baustelle", "x": 2.0, "y": 2.0},
	{"id": "crew4", "n": "Vierter Bautrupp", "d": "Du kannst vier Baustellen gleichzeitig betreiben.", "wirkung": "Mit vier parallelen Baustellen bleibt auch ein großes Landesnetz ohne Bau-Stau ausbaubar.", "abt": "Bau", "zweig": "Bau", "c": 4, "kosten": 4, "eltern": ["crew3"], "bedingung": {"art": "monat", "v": 60}, "symbol": "bautrupp", "x": 0.0, "y": 3.0},
	{"id": "wartung", "n": "Vorbeugende Wartung", "d": "Alle eigenen Kraftwerke altern 30 % langsamer.", "wirkung": "Deine Anlagen behalten länger ihre volle Leistung und müssen deutlich seltener modernisiert werden.", "abt": "Bau", "zweig": "Bau", "c": 3, "kosten": 3, "eltern": ["umbau"], "bedingung": {"art": "alter_ort"}, "symbol": "fertig", "x": 2.0, "y": 3.0},
	{"id": "baufirmen_sk", "n": "Baufirmen", "d": "Du kannst externe Baufirmen für Großprojekte oder Engpässe beauftragen.", "wirkung": "Schaltet zusätzliche Baufirmen für Großkraftwerke, Wind und Sonne sowie günstigen Bau frei.", "abt": "Bau", "zweig": "Bau", "c": 2, "kosten": 2, "eltern": ["bauplanung"], "bedingung": {"art": "monat", "v": 18}, "symbol": "baustelle", "x": 3.2, "y": 2.0},

	# --- Netz (8) ---
	{"id": "trafo", "n": "Starke Trafos", "d": "Alle Umspannwerke übertragen die Hälfte mehr Leistung.", "wirkung": "Jedes 110-kV-Umspannwerk schafft 37,5 MW statt 25 MW und jedes Großumspannwerk 195 MW statt 130 MW, sodass du seltener ein zweites bauen musst.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": [], "bedingung": {}, "symbol": "uw", "x": 1.2, "y": 0.0},
	{"id": "hv", "n": "380 kV", "d": "Schaltet 380-kV-Leitungen und Großumspannwerke frei.", "wirkung": "Eine 380-kV-Leitung trägt bis zu 160 MW über weite Strecken mit sehr geringen Verlusten, was für Großkraftwerke und große Städte nötig ist.", "abt": "Netz", "zweig": "Netz", "c": 3, "kosten": 3, "eltern": ["trafo"], "bedingung": {"art": "mw", "v": 25}, "symbol": "uw3", "x": 0.0, "y": 1.0},
	{"id": "verlust", "n": "Verlustarme Seile", "d": "Die Leitungsverluste im gesamten Netz sinken um 30 %.", "wirkung": "Auf langen Leitungen geht weniger Strom als Wärme verloren, weshalb jeden Monat weniger Verlustkosten anfallen.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["trafo"], "bedingung": {"art": "monat", "v": 12}, "symbol": "leitung", "x": 1.2, "y": 1.0},
	{"id": "sturm", "n": "Sturmfeste Masten", "d": "Stürme werfen nur noch halb so viele Leitungen um.", "wirkung": "Bei einem Herbststurm fallen deutlich weniger Leitungen aus, und kritische Trassen lassen sich gezielt verstärken.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["trafo"], "bedingung": {"art": "sturm_schaden", "v": 2}, "symbol": "sturm", "x": 2.8, "y": 1.0},
	{"id": "leittechnik", "n": "Digitale Leittechnik", "d": "Alle 110- und 380-kV-Leitungen tragen 15 % mehr Leistung.", "wirkung": "Bestehende Hoch- und Höchstspannungsleitungen nehmen sofort mehr Strom auf, ohne dass du neue Trassen bauen musst.", "abt": "Netz", "zweig": "Netz", "c": 3, "kosten": 3, "eltern": ["hv", "verlust"], "bedingung": {"art": "monat", "v": 36}, "symbol": "netzplan", "x": 0.6, "y": 2.0},
	{"id": "verstaerkung", "n": "Hochlast-Verstärkung", "d": "Gegen Sturm verstärkte Leitungen tragen zusätzlich 15 % mehr Leistung.", "wirkung": "Wenn du eine wichtige Leitung gegen Sturm verstärkst, steigt gleichzeitig ihre maximale Übertragungsleistung um 15 %.", "abt": "Netz", "zweig": "Netz", "c": 2, "kosten": 2, "eltern": ["sturm"], "bedingung": {}, "symbol": "leitung", "x": 2.2, "y": 2.0},
	{"id": "auto", "n": "Störungsdienst", "d": "Umgestürzte Leitungen werden sofort und ohne eigenen Bautrupp repariert.", "wirkung": "Nach einem Sturm richten Bereitschaftstrupps beschädigte Leitungen automatisch wieder auf, sodass nur noch die Reparaturkosten anfallen.", "abt": "Netz", "zweig": "Netz", "c": 3, "kosten": 3, "eltern": ["sturm"], "bedingung": {"art": "sturm_schaden", "v": 3}, "symbol": "sturm", "x": 3.4, "y": 2.0},
	{"id": "smartgrid", "n": "Laststeuerung", "d": "Die Abendspitzen aller Kunden sinken um 6 %.", "wirkung": "Zwischen 17 und 21 Uhr verbrauchen deine Kunden 6 % weniger Spitzenstrom, sodass du weniger Reserveleistung vorhalten musst.", "abt": "Netz", "zweig": "Netz", "c": 4, "kosten": 4, "eltern": ["leittechnik"], "bedingung": {"art": "monat", "v": 60}, "symbol": "netzplan", "x": 0.6, "y": 3.0},

	# --- Erzeugung: Erneuerbar (19) ---
	{"id": "rotor1", "n": "Rotoren I", "d": "Alle eigenen Windparks liefern 15 % mehr Strom.", "wirkung": "Jeder eigene Windpark holt aus demselben Wind 15 % mehr Leistung heraus.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "wind", "x": 0.0, "y": 0.0},
	{"id": "solar_m", "n": "Mittlere Solarparks", "d": "Solarpark-Zellen leisten 2,6 MW statt 1,6 MW und dürfen bis zu 16 Zellen groß werden.", "wirkung": "Jede neue Solarzelle erzeugt deutlich mehr Strom, und deine Solarparks lassen sich doppelt so weit ausbauen.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": [], "bedingung": {"art": "solar_monate", "v": 12}, "symbol": "solar", "x": 2.0, "y": 0.0},
	{"id": "bat", "n": "Batteriespeicher", "d": "Schaltet kleine Batteriespeicher mit 6 MW und 24 MWh frei.", "wirkung": "Ein Batteriespeicher lädt mittags überschüssigen Wind- und Solarstrom und gibt ihn abends in der Spitze wieder ins Netz ab.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "bat", "x": 4.0, "y": 0.0},
	{"id": "wind_m", "n": "Mittlere Windparks", "d": "Windpark-Zellen leisten 3,2 MW statt 2 MW und dürfen bis zu 16 Zellen groß werden.", "wirkung": "Gute Windflächen bringen mit stärkeren Anlagen mehr Strom, und jeder Windpark kann doppelt so viele Zellen umfassen.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["rotor1"], "bedingung": {"art": "wind_monate", "v": 12}, "symbol": "wind", "x": 0.0, "y": 1.0},
	{"id": "solar_g", "n": "Große Solarparks", "d": "Solarpark-Zellen leisten 3,8 MW, Flächen reichen bis 28 Zellen und alle eigenen Solaranlagen liefern 12 % mehr Strom.", "wirkung": "Du kannst sehr große Solarparks bis 28 Zellen bauen, und gleichzeitig steigt der Ertrag aller eigenen Solaranlagen um 12 %.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["solar_m"], "bedingung": {"art": "solar_monate", "v": 36}, "symbol": "solar", "x": 2.0, "y": 1.0},
	{"id": "wasser_m", "n": "Mittlere Wasserkraft", "d": "Schaltet mittlere Wasserkraftwerke mit 24 MW am Bergfluss frei.", "wirkung": "Ermöglicht stärkere Wasserkraftwerke und den Ausbau bestehender Anlagen am Bergfluss für verlässlichen Strom ohne Brennstoffkosten.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["solar_m"], "bedingung": {"art": "feld_typ", "v": "G"}, "symbol": "wasser", "x": 3.0, "y": 1.0},
	{"id": "bat_m", "n": "Mittlere Speicher", "d": "Schaltet 110-kV-Batteriespeicher mit 16 MW und 64 MWh frei.", "wirkung": "Ein mittlerer Speicher puffert genug Strom, um eine ganze Stadt durch die abendliche Verbrauchsspitze zu bringen.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["bat"], "bedingung": {"art": "bat_monate", "v": 12}, "symbol": "bat", "x": 4.0, "y": 1.0},
	{"id": "rotor2", "n": "Rotoren II", "d": "Alle eigenen Windparks liefern weitere 15 % mehr Strom.", "wirkung": "Der Ertrag jedes eigenen Windparks steigt noch einmal deutlich, ohne dass du zusätzliche Flächen brauchst.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["wind_m"], "bedingung": {"art": "wind_monate", "v": 24}, "symbol": "wind", "x": 0.0, "y": 2.0},
	{"id": "off", "n": "Wind auf See", "d": "Schaltet Windparks im Meer mit 6 MW je Zelle und bis zu 12 Zellen frei.", "wirkung": "Auf dem Meer weht der Wind stetiger als an Land, deshalb tragen Seewindparks auch bei großem Bedarf einen hohen Anteil erneuerbaren Stroms.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["wind_m"], "bedingung": {"art": "wind_monate", "v": 24}, "symbol": "off", "x": 1.0, "y": 2.0},
	{"id": "wasser_g", "n": "Große Wasserkraft", "d": "Schaltet große Wasserkraftwerke mit 48 MW für 110 oder 380 kV frei.", "wirkung": "Große Anlagen am Bergfluss decken den Grundbedarf ganzer Gebiete dauerhaft und ohne CO₂-Ausstoß.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["wasser_m"], "bedingung": {"art": "monat", "v": 42}, "symbol": "wasser", "x": 3.0, "y": 2.0},
	{"id": "bat_g", "n": "Großspeicher", "d": "Schaltet Speicher mit 40 MW und 160 MWh frei und hebt den Ladewirkungsgrad aller Speicher auf 94 %.", "wirkung": "Großspeicher lassen sich an 110 oder 380 kV anschließen, und alle eigenen Speicher verlieren beim Laden weniger Strom.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["bat_m"], "bedingung": {"art": "bat_monate", "v": 36}, "symbol": "bat", "x": 4.0, "y": 2.0},
	{"id": "wind_g", "n": "Große Windparks", "d": "Windpark-Zellen leisten 4,8 MW und dürfen bis zu 28 Zellen groß werden.", "wirkung": "Du bündelst viel Windleistung auf einer einzigen Fläche mit einem gemeinsamen Anschluss, der auch an 380 kV passt.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["rotor2"], "bedingung": {"art": "wind_monate", "v": 42}, "symbol": "wind", "x": 0.0, "y": 3.0},
	{"id": "rotor3", "n": "Rotoren III", "d": "Alle eigenen Windparks liefern noch einmal 15 % mehr Strom.", "wirkung": "Höhere Türme nutzen den gleichmäßigeren Wind in größerer Höhe und steigern die Leistung aller eigenen Windparks.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 4, "kosten": 4, "eltern": ["wind_g"], "bedingung": {"art": "wind_monate", "v": 60}, "symbol": "wind", "x": 0.0, "y": 4.0},
	{"id": "off_g", "n": "Große Seewindparks", "d": "Seewind-Zellen leisten 9 MW und dürfen bis zu 24 Zellen groß werden.", "wirkung": "Mit größeren Anlagen auf See versorgst du ganze Industrieregionen mit Windstrom über 110 oder 380 kV.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 4, "kosten": 4, "eltern": ["off", "wind_g"], "bedingung": {"art": "wind_monate", "v": 60}, "symbol": "off", "x": 1.0, "y": 4.0},
	{"id": "bio_sk", "n": "Biogas", "d": "Schaltet kleine, grundlastfähige Biogasanlagen mit 4,5 MW frei.", "wirkung": "Biogas läuft auch bei Flaute und Dunkelheit, zählt zu den Erneuerbaren und liefert nahe Dörfern 15 % mehr Leistung.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "bio", "x": 5.2, "y": 0.0},
	{"id": "bio_m", "n": "Mittleres Biogas", "d": "Schaltet Biogasanlagen mit 11 MW und den Ausbau kleiner Anlagen frei.", "wirkung": "Liefert verlässliche erneuerbare Reserve ohne CO₂ für größere Orte und 110-kV-Netze.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["bio_sk"], "bedingung": {"art": "monat", "v": 12}, "symbol": "bio", "x": 5.2, "y": 1.0},
	{"id": "geo_sk", "n": "Geothermie", "d": "Schaltet 18-MW-Erdwärmekraftwerke auf Wärmevorkommen im Gebirge frei.", "wirkung": "Geothermie erzeugt Tag und Nacht CO₂-freien Strom ohne Wind, Sonne oder Brennstoff, funktioniert aber nur auf Wärmevorkommen im Gebirge.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 2, "kosten": 2, "eltern": ["bio_m"], "bedingung": {"art": "feld_typ", "v": "G"}, "symbol": "geo", "x": 5.2, "y": 2.0},
	{"id": "geo_g", "n": "Große Geothermie", "d": "Schaltet 42-MW-Tiefengeothermie für 110 oder 380 kV frei.", "wirkung": "Eine große Geothermieanlage liefert rund um die Uhr erneuerbare Grundlast in der Größenordnung eines Kohleblocks.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["geo_sk"], "bedingung": {"art": "monat", "v": 48}, "symbol": "geo", "x": 5.2, "y": 3.0},
	{"id": "psw_sk", "n": "Pumpspeicher", "d": "Schaltet 32-MW-Pumpspeicher mit 192 MWh im Gebirge frei.", "wirkung": "Ein Pumpspeicher nimmt günstigen Überschussstrom auf und liefert bei Bedarf sechs Stunden lang starke Reserve ins 110- oder 380-kV-Netz.", "abt": "Erzeugung", "zweig": "Erneuerbar", "c": 3, "kosten": 3, "eltern": ["bat_m"], "bedingung": {"art": "feld_typ", "v": "G"}, "symbol": "psw", "x": 4.0, "y": 3.0},

	# --- Erzeugung: Klassisch (15) ---
	{"id": "gasturbine1", "n": "Gasturbinen I", "d": "Eigene Gaskraftwerke liefern 12 % mehr Leistung bei gleichem Brennstoff.", "wirkung": "Jedes neue Gaskraftwerk gibt mehr Strom ab, sodass deine Kosten je Megawattstunde sinken.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "gas", "x": 1.0, "y": 0.0},
	{"id": "gas_m", "n": "Mittlere Gaskraftwerke", "d": "Schaltet 28-MW-Gaskraftwerke für 20 oder 110 kV und den Ausbau kleiner Anlagen frei.", "wirkung": "Bietet schnelle Reserve für ganze Städte und lässt sich direkt aus einem kleinen Gaskraftwerk ausbauen.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["gasturbine1"], "bedingung": {"art": "gas_monate", "v": 12}, "symbol": "gas", "x": 1.0, "y": 1.0},
	{"id": "gasturbine2", "n": "GuD-Turbinen", "d": "Alle eigenen Gaskraftwerke verbrauchen 18 % weniger Gas und stoßen 18 % weniger CO₂ aus.", "wirkung": "Du sparst jeden Monat beim Gaseinkauf und hältst die CO₂-Kosten auch bei steigenden Preisen niedriger.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gas_m"], "bedingung": {"art": "gas_monate", "v": 24}, "symbol": "gas", "x": 0.0, "y": 2.0},
	{"id": "kohle_g", "n": "Große Kohlekraft", "d": "Schaltet große Steinkohleblöcke mit 70 MW und Braunkohleblöcke mit 80 MW frei.", "wirkung": "Große Kohlekraftwerke liefern hohe Dauerleistung auf engem Raum, verursachen aber hohe CO₂-Werte.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gas_m"], "bedingung": {"art": "monat", "v": 24}, "symbol": "kohle", "x": 1.2, "y": 2.0},
	{"id": "atom", "n": "Kernkraft", "d": "Schaltet 90-MW-Kernkraftwerke für 110 oder 380 kV frei.", "wirkung": "Ein Kernkraftwerk ist teuer und lange im Bau, liefert danach aber 90 MW CO₂-freien Strom rund um die Uhr.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 4, "kosten": 4, "eltern": ["gas_m"], "bedingung": {"art": "mw", "v": 45}, "symbol": "atom", "x": 2.5, "y": 2.0},
	{"id": "gas_g", "n": "Große Gaskraftwerke", "d": "Schaltet 60-MW-Gaskraftwerke für 110 oder 380 kV frei.", "wirkung": "Große, schnell regelbare Kraftwerke sichern auch ein weit ausgebautes Wind- und Solarnetz bei Flaute ab.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gasturbine2"], "bedingung": {"art": "gas_monate", "v": 42}, "symbol": "gas", "x": 0.0, "y": 3.0},
	{"id": "abscheidung", "n": "CO₂-Abscheidung", "d": "Senkt den CO₂-Ausstoß und die CO₂-Kosten aller fossilen Kraftwerke um 40 %.", "wirkung": "Gas- und Kohlekraftwerke bleiben auch bei strengeren Grenzwerten und höheren CO₂-Preisen wirtschaftlich betreibbar.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 4, "kosten": 4, "eltern": ["gasturbine2", "kohle_g"], "bedingung": {"art": "co2_hoch", "v": 45}, "symbol": "braun", "x": 1.2, "y": 3.0},
	{"id": "atom_g", "n": "Doppelreaktor", "d": "Schaltet 180-MW-Kernkraftwerke für 380 kV frei.", "wirkung": "Deckt den Grundbedarf großer Karten aus einem einzigen Standort ohne CO₂-Ausstoß.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 4, "kosten": 4, "eltern": ["atom"], "bedingung": {"art": "monat", "v": 60}, "symbol": "atom", "x": 2.5, "y": 3.0},
	{"id": "oel_sk", "n": "Ölkraftwerke", "d": "Schaltet günstige 16-MW-Ölkraftwerke für Spitzen und Notfälle frei.", "wirkung": "Ein Ölkraftwerk ist in einem Monat gebaut und günstig in der Anschaffung, läuft aber wegen der hohen Brennstoffkosten nur, wenn sonst Strom fehlen würde.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "oel", "x": 3.6, "y": 0.0},
	{"id": "oel_g", "n": "Große Ölkraftwerke", "d": "Schaltet 38-MW-Ölkraftwerke für 110 kV frei.", "wirkung": "Liefert eine große Notfallreserve für Flauten, die sich rechnet, solange sie nur wenige Stunden im Monat anspringt.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["oel_sk"], "bedingung": {"art": "monat", "v": 18}, "symbol": "oel", "x": 3.6, "y": 1.0},
	{"id": "lager_sk", "n": "Große Brennstofflager", "d": "Schaltet mittlere und große Lager für Kohle, Gas und Öl frei.", "wirkung": "Mittlere und große Lager speichern deutlich mehr Vorrat für große Kraftwerke und lange Winter.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["gasturbine1"], "bedingung": {"art": "monat", "v": 12}, "symbol": "lager_g", "x": 2.4, "y": 1.0},
	{"id": "gasfeld_sk", "n": "Gasförderung", "d": "Du kannst eigenes Erdgas auf Gasvorkommen fördern.", "wirkung": "Die eigene Förderung füllt nahe Lager unabhängig vom Tagespreis, senkt aber die Zufriedenheit naher Dörfer.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["lager_sk"], "bedingung": {"art": "gas_monate", "v": 6}, "symbol": "gasfeld", "x": 3.6, "y": 2.0},
	{"id": "tagebau_sk", "n": "Tagebau", "d": "Du kannst Braunkohle im Revier selbst fördern.", "wirkung": "Versorgt nahe Lager für Braunkohlekraftwerke günstig vor Ort, belastet aber Luftqualität und Nachbardörfer.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["lager_sk"], "bedingung": {"art": "feld_typ", "v": "C"}, "symbol": "tagebau", "x": 4.8, "y": 2.0},
	{"id": "bergwerk_sk", "n": "Bergwerk", "d": "Du kannst Steinkohle auf Vorkommen unter Tage fördern.", "wirkung": "Fördert eigene Steinkohle für nahe Lager mit geringerer Umweltbelastung als ein Tagebau.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 2, "kosten": 2, "eltern": ["lager_sk"], "bedingung": {"art": "monat", "v": 18}, "symbol": "bergwerk", "x": 6.0, "y": 2.0},
	{"id": "bohrinsel_sk", "n": "Bohrinsel", "d": "Du kannst Gas oder Öl auf Vorkommen im Meer fördern.", "wirkung": "Fördert große Mengen Gas oder Öl weit draußen im Meer für nahe Lager, ohne Dörfer an Land zu verärgern.", "abt": "Erzeugung", "zweig": "Klassisch", "c": 3, "kosten": 3, "eltern": ["gasfeld_sk"], "bedingung": {"art": "monat", "v": 36}, "symbol": "bohrinsel", "x": 3.6, "y": 3.0},

	# --- Handel (8) ---
	{"id": "boerse", "n": "Börsenzugang", "d": "Senkt den Importpreis um 14 €/MWh, hebt den Exportpreis um 7 €/MWh und erweitert den Netzanschluss um 2 MW.", "wirkung": "Beim Stromhandel über den Netzanschluss zahlst du weniger für Import und bekommst mehr für Export, außerdem schaltest du den mittleren Netzanschluss und den 6-MW-Importvertrag frei.", "abt": "Handel", "zweig": "Handel", "c": 1, "kosten": 1, "eltern": [], "bedingung": {}, "symbol": "geld", "x": 0.5, "y": 0.0},
	{"id": "bank", "n": "Gute Bonität", "d": "Verdoppelt den Bankkredit auf 3.000 Tsd. €, erlaubt bis zu vier Bankkredite und verbessert die Bonität.", "wirkung": "Die Bank stuft deine Firma besser ein, wodurch Zinsen sinken und größere Ausbauten leichter finanzierbar sind.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": [], "bedingung": {}, "symbol": "firma", "x": 2.5, "y": 0.0},
	{"id": "vertrag", "n": "Brennstoffverträge", "d": "Senkt alle Lieferverträge um 8 % und erlaubt Festpreise für Gas oder Kohle über zwölf Monate.", "wirkung": "Schützt dich vor Preissprüngen am Markt, schaltet den großen Netzanschluss sowie den 10-MW-Reservevertrag frei und verbessert Projektkredite für Gaskraftwerke.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": ["boerse"], "bedingung": {"art": "monat", "v": 12}, "symbol": "klemmbrett", "x": 0.0, "y": 1.0},
	{"id": "investoren", "n": "Private Investoren", "d": "Fremde Wind- und Solarparks erscheinen als Anfragen auf deiner Karte.", "wirkung": "Andere Betreiber bauen die Parks auf eigene Kosten, und du schließt sie an dein Netz an und kaufst ihren Strom.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": ["boerse"], "bedingung": {"art": "monat", "v": 18}, "symbol": "anfrage", "x": 1.2, "y": 1.0},
	{"id": "anleihe_sk", "n": "Anleihen", "d": "Du kannst endfällige Unternehmensanleihen über 6.000 Tsd. € ausgeben.", "wirkung": "Du erhältst 6.000 Tsd. € sofort und zahlst fünf Jahre lang nur Zinsen, danach wird der gesamte Betrag auf einmal fällig.", "abt": "Handel", "zweig": "Handel", "c": 3, "kosten": 3, "eltern": ["bank"], "bedingung": {"art": "mw", "v": 25}, "symbol": "geld", "x": 2.0, "y": 1.0},
	{"id": "foerderung_sk", "n": "Förderprogramme", "d": "Senkt die Baukosten für Erneuerbare um 15 % und schaltet Förderkredite frei.", "wirkung": "Wind, Solar, Wasser, Biogas, Geothermie und Speicher werden dauerhaft günstiger und lassen sich mit zinsgünstigen Förderkrediten finanzieren.", "abt": "Handel", "zweig": "Handel", "c": 3, "kosten": 3, "eltern": ["bank"], "bedingung": {"art": "monat", "v": 18}, "symbol": "geld", "x": 3.2, "y": 1.0},
	{"id": "ruf", "n": "Guter Ruf", "d": "Alle Anschlussprämien bei neuen Kunden und Anfragen verdoppeln sich.", "wirkung": "Jeder neu angeschlossene Ort und jede erfüllte Anfrage bringt doppelt so viel Startprämie in die Kasse.", "abt": "Handel", "zweig": "Handel", "c": 3, "kosten": 3, "eltern": ["investoren"], "bedingung": {"art": "monat", "v": 36}, "symbol": "fertig", "x": 1.2, "y": 2.0},
	{"id": "hafenhandel", "n": "Hafenhandel", "d": "Schaltet den Kohlehafen an der Küste frei und erhöht Exportpreis und Kapazität beim Stromhandel.", "wirkung": "Ein Kohlehafen senkt die Steinkohlepreise und öffnet den Seehandel, außerdem bringt die Entwicklung 6 €/MWh mehr beim Stromexport und 2 MW mehr Kapazität am Netzanschluss.", "abt": "Handel", "zweig": "Handel", "c": 2, "kosten": 2, "eltern": ["vertrag"], "bedingung": {"art": "feld_typ", "v": "K"}, "symbol": "kohlehafen", "x": 0.0, "y": 2.0},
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
