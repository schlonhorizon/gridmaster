# Stammdaten und Hilfsfunktionen fuer die Spielregeln.
# Reine Daten ohne Nodes und ohne Grafik.
class_name RegelnDaten
extends RefCounted

const MONATE: Array[String] = [
	"März", "April", "Mai", "Juni", "Juli", "August",
	"September", "Oktober", "November", "Dezember", "Januar", "Februar"
]

const JAHRESZEITEN: Array[String] = ["Frühling", "Sommer", "Herbst", "Winter"]

const WIND_MITTEL: Array[float] = [0.42, 0.31, 0.46, 0.52]

const QUELLEN: Dictionary = {
	"solar": "Sonne",
	"wind": "Wind",
	"wasser": "Wasser",
	"bio": "Biogas",
	"geo": "Geothermie",
	"atom": "Kernkraft",
	"braun": "Braunkohle",
	"kohle": "Steinkohle",
	"bat": "Speicher",
	"psw": "Pumpspeicher",
	"gas": "Gas",
	"oel": "Öl",
	"imp": "Import",
}

const PROFILE: Dictionary = {
	"hh": [0.34, 0.3, 0.28, 0.28, 0.3, 0.4, 0.64, 0.76, 0.6, 0.48, 0.46, 0.5, 0.58, 0.5, 0.45, 0.47, 0.6, 0.82, 0.98, 1.0, 0.92, 0.77, 0.58, 0.43],
	"stadt": [0.45, 0.41, 0.39, 0.38, 0.41, 0.5, 0.68, 0.82, 0.86, 0.86, 0.86, 0.88, 0.9, 0.86, 0.84, 0.84, 0.88, 0.96, 1.0, 0.98, 0.9, 0.78, 0.64, 0.52],
	"band": [0.9, 0.9, 0.9, 0.9, 0.9, 0.92, 0.95, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.97, 0.95, 0.95, 0.93, 0.92, 0.9, 0.9],
	"tag": [0.25, 0.25, 0.25, 0.25, 0.3, 0.5, 0.85, 1.0, 1.0, 1.0, 1.0, 1.0, 0.95, 1.0, 1.0, 1.0, 0.95, 0.8, 0.6, 0.45, 0.35, 0.3, 0.25, 0.25],
	"flug": [0.35, 0.3, 0.3, 0.35, 0.6, 0.85, 1.0, 1.0, 0.95, 0.9, 0.9, 0.9, 0.9, 0.9, 0.9, 0.95, 1.0, 1.0, 1.0, 0.95, 0.85, 0.7, 0.5, 0.4],
}

const SPANNUNGEN: Array = [
	{"n": "20 kV", "a": "Holzmasten", "cap": 8.0, "max": 20.5, "c": 6.0, "mon": 40.0, "loss": 0.0035},
	{"n": "110 kV", "a": "Stahlmasten", "cap": 40.0, "max": 64.0, "c": 12.0, "mon": 42.0, "loss": 0.0009},
	{"n": "380 kV", "a": "Höchstspannung", "cap": 160.0, "max": 150.0, "c": 36.0, "mon": 50.0, "loss": 0.00025, "skill": "hv"},
]

# Runde 6: Groessere Karte (R=50 statt 32, Faktor 1,5625) -> Reichweiten skaliert, Kosten/Verluste je km / 1,5625.
const SPANNUNGEN_R2: Array = [
	{"n": "20 kV", "a": "Holzmasten", "cap": 8.0, "max": 32.0, "c": 3.84, "mon": 62.5, "loss": 0.00224},
	{"n": "110 kV", "a": "Stahlmasten", "cap": 40.0, "max": 100.0, "c": 7.68, "mon": 65.625, "loss": 0.000576},
	{"n": "380 kV", "a": "Höchstspannung", "cap": 160.0, "max": 235.0, "c": 23.04, "mon": 78.125, "loss": 0.00016, "skill": "hv"},
]

const ARTEN: Dictionary = {
	# Kunden
	"dorf": {"g": "Wohnen", "t": "c", "art": "Dorf", "modell": "dorf", "stufe": 1, "rw": 1, "p": "hh", "w": 1.35, "pr": 218.0, "lv": [0], "r": 5.0},
	"kstadt": {"g": "Wohnen", "t": "c", "art": "Kleinstadt", "modell": "kstadt", "stufe": 1, "rw": 1, "p": "hh", "w": 1.3, "pr": 202.0, "lv": [0, 1], "r": 7.5},
	"stadt": {"g": "Wohnen", "t": "c", "art": "Stadt", "modell": "stadt", "stufe": 1, "rw": 1, "p": "stadt", "w": 1.2, "pr": 158.0, "lv": [1], "r": 11.0},
	"gstadt": {"g": "Wohnen", "t": "c", "art": "Großstadt", "modell": "gstadt", "stufe": 1, "rw": 1, "p": "stadt", "w": 1.15, "pr": 142.0, "lv": [1, 2], "r": 15.0},
	"saege": {"g": "Gewerbe", "t": "c", "art": "Sägewerk", "modell": "saege", "stufe": 1, "rw": 1, "p": "tag", "w": 1.0, "pr": 188.0, "lv": [0], "r": 4.0},
	"fabrik": {"g": "Gewerbe", "t": "c", "art": "Fabrik", "modell": "fabrik", "stufe": 1, "rw": 1, "p": "tag", "w": 1.0, "pr": 158.0, "lv": [0, 1], "r": 5.0},
	"kuehl": {"g": "Gewerbe", "t": "c", "art": "Kühlhaus", "modell": "kuehl", "stufe": 1, "rw": 1, "p": "band", "w": 0.9, "pr": 166.0, "lv": [0], "r": 4.0},
	"hafen": {"g": "Gewerbe", "t": "c", "art": "Hafen", "modell": "hafen", "stufe": 1, "rw": 1, "p": "band", "w": 1.0, "pr": 138.0, "lv": [1], "r": 8.0},
	"flug": {"g": "Gewerbe", "t": "c", "art": "Flughafen", "modell": "flug", "stufe": 1, "rw": 1, "p": "flug", "w": 1.05, "pr": 175.0, "lv": [1], "r": 10.0},
	"rz": {"g": "Industrie", "t": "c", "art": "Rechenzentrum", "modell": "rz", "stufe": 1, "rw": 1, "p": "band", "w": 0.95, "pr": 128.0, "lv": [1], "r": 6.0},
	"stahl": {"g": "Industrie", "t": "c", "art": "Stahlwerk", "modell": "stahl", "stufe": 1, "rw": 1, "p": "band", "w": 1.0, "pr": 114.0, "lv": [1], "r": 9.0},
	"chemie": {"g": "Industrie", "t": "c", "art": "Chemiepark", "modell": "chemie", "stufe": 1, "rw": 1, "p": "band", "w": 1.0, "pr": 116.0, "lv": [1, 2], "r": 10.0},
	# Sonderorte & Netz
	"alt": {"t": "g", "src": "gas", "art": "altes Gaskraftwerk", "modell": "alt", "stufe": 1, "rw": 1, "mw": 3.0, "mc": 112.0, "up": 10.0, "lv": [0], "r": 4.0, "co2": 0.55, "leben": 72},
	"grenz": {"t": "n", "art": "Grenzkuppelstelle", "modell": "grenz", "stufe": 1, "rw": 1, "mw": 25.0, "exp_mw": 25.0, "lv": [1], "r": 5.0},
	"netz": {"t": "n", "art": "Netzanschluss", "modell": "netz", "stufe": 1, "naechste": "netz_m", "rw": 2, "mw": 4.0, "exp_mw": 5.0, "c": 900.0, "mon": 2, "up": 4.0, "lv": [0], "r": 2.5, "d": "Verbindet dein Netz mit dem Landesnetz und erlaubt bis zu 4 MW Import sowie 5 MW Export."},
	"netz_m": {"t": "n", "art": "Mittlerer Netzanschluss", "modell": "netz_m", "stufe": 2, "naechste": "netz_g", "rw": 2, "mw": 8.0, "exp_mw": 10.0, "c": 2200.0, "mon": 3, "up": 14.0, "lv": [0, 1], "r": 3.5, "skill": "boerse", "d": "Verbindet dein Netz über 20 oder 110 kV mit dem Landesnetz und erlaubt bis zu 8 MW Import sowie 10 MW Export."},
	"netz_g": {"t": "n", "art": "Großer Netzanschluss", "modell": "netz_g", "stufe": 3, "rw": 2, "mw": 14.0, "exp_mw": 18.0, "c": 4400.0, "mon": 4, "up": 28.0, "lv": [0, 1], "r": 4.6, "skill": "vertrag", "d": "Erweitert die Verbindung ins Landesnetz auf bis zu 14 MW Import und 18 MW Export."},
	"sp": {"b": "Netz", "t": "k", "art": "Schaltpunkt", "modell": "sp", "stufe": 1, "rw": 1, "c": 70.0, "mon": 1, "up": 1.0, "lv": [0], "r": 2.2, "d": "Verzweigt oder verlängert 20-kV-Leitungen im Verteilnetz."},
	"abzw": {"t": "k", "art": "Abzweig", "modell": "abzw", "stufe": 1, "rw": 2, "c": 50.0, "mon": 1, "up": 0.5, "lv": [0, 1, 2], "r": 1.2, "d": "Verzweigt eine bestehende Leitung auf derselben Spannungsebene."},
	"uw": {"b": "Netz", "t": "k", "art": "Umspannwerk", "modell": "uw", "stufe": 1, "rw": 1, "c": 450.0, "mon": 1, "up": 4.0, "lv": [0, 1], "tr": 25.0, "r": 4.0, "d": "Verbindet 20 kV mit 110 kV und überträgt bis zu 25 MW."},
	"uw3": {"b": "Netz", "t": "k", "art": "Großumspannwerk", "modell": "uw3", "stufe": 1, "rw": 1, "c": 2300.0, "mon": 3, "up": 22.0, "lv": [1, 2], "tr": 130.0, "r": 5.5, "skill": "hv", "d": "Verbindet 110 kV mit 380 kV und überträgt bis zu 130 MW."},
	# Erneuerbar (Flaechen-Parks R6 + Stufe 1 + R2-Groessen)
	"windpark": {"b": "Erneuerbar", "t": "g", "src": "wind", "art": "Windpark", "modell": "windpark", "flaeche": 1, "stufe": 1, "rw": 2, "mw": 0.0, "c": 220.0, "mon": 1, "up": 6.0, "lv": [0, 1], "r": 2.5, "mc": 0.0, "co2": 0.0, "leben": 240, "d": "Ein Windpark nutzt eine gemeinsame Anschlussstelle und lässt sich Anlage für Anlage ausbauen."},
	"solarpark": {"b": "Erneuerbar", "t": "g", "src": "solar", "art": "Solarpark", "modell": "solarpark", "flaeche": 1, "stufe": 1, "rw": 2, "mw": 0.0, "c": 160.0, "mon": 1, "up": 4.0, "lv": [0, 1], "r": 2.5, "mc": 0.0, "co2": 0.0, "leben": 240, "d": "Ein Solarpark nutzt eine gemeinsame Anschlussstelle und lässt sich Feld für Feld erweitern."},
	"seepark": {"b": "Erneuerbar", "t": "g", "src": "wind", "art": "Windpark auf See", "modell": "seepark", "flaeche": 1, "meer": 1, "stufe": 1, "rw": 2, "mw": 0.0, "c": 1400.0, "mon": 2, "up": 22.0, "lv": [1, 2], "r": 3.5, "mc": 0.0, "co2": 0.0, "leben": 240, "skill": "off", "d": "Ein Windpark im Meer speist über eine eigene Umspannplattform stetigen Seewind in 110 oder 380 kV ein."},
	"wind": {"b": "Erneuerbar", "t": "g", "src": "wind", "art": "Windpark", "modell": "wind", "stufe": 1, "naechste": "wind_m", "rw": 1, "mw": 6.0, "c": 1800.0, "mon": 2, "up": 32.0, "lv": [0], "r": 4.0, "mc": 0.0, "co2": 0.0, "leben": 240, "d": "Liefert Strom ohne Brennstoffkosten, solange ausreichend Wind weht."},
	"wind_m": {"b": "Erneuerbar", "t": "g", "src": "wind", "art": "Mittlerer Windpark", "modell": "wind", "stufe": 2, "naechste": "wind_g", "rw": 2, "mw": 16.0, "c": 4300.0, "mon": 3, "up": 74.0, "lv": [0, 1], "r": 5.2, "mc": 0.0, "co2": 0.0, "leben": 240, "skill": "wind_m", "d": "Erzeugt mehr Windstrom auf derselben Fläche und passt an 20 oder 110 kV."},
	"wind_g": {"b": "Erneuerbar", "t": "g", "src": "wind", "art": "Großer Windpark", "modell": "wind", "stufe": 3, "rw": 2, "mw": 36.0, "c": 8800.0, "mon": 4, "up": 148.0, "lv": [1], "r": 6.8, "mc": 0.0, "co2": 0.0, "leben": 240, "skill": "wind_g", "d": "Speist 36 MW Windstrom ins 110-kV-Netz ein und kostet je Megawatt weniger als kleinere Anlagen."},
	"solar": {"b": "Erneuerbar", "t": "g", "src": "solar", "art": "Solarpark", "modell": "solar", "stufe": 1, "naechste": "solar_m", "rw": 1, "mw": 5.0, "c": 950.0, "mon": 1, "up": 14.0, "lv": [0], "r": 4.0, "mc": 0.0, "co2": 0.0, "leben": 240, "d": "Ist günstig im Bau und braucht keinen Brennstoff, liefert aber nur tagsüber Strom."},
	"solar_m": {"b": "Erneuerbar", "t": "g", "src": "solar", "art": "Mittlerer Solarpark", "modell": "solar", "stufe": 2, "naechste": "solar_g", "rw": 2, "mw": 14.0, "c": 2350.0, "mon": 2, "up": 34.0, "lv": [0, 1], "r": 5.4, "mc": 0.0, "co2": 0.0, "leben": 240, "skill": "solar_m", "d": "Speist tagsüber bis zu 14 MW Solarstrom in das 20- oder 110-kV-Netz ein."},
	"solar_g": {"b": "Erneuerbar", "t": "g", "src": "solar", "art": "Großer Solarpark", "modell": "solar", "stufe": 3, "rw": 2, "mw": 30.0, "c": 4600.0, "mon": 3, "up": 66.0, "lv": [1], "r": 7.0, "mc": 0.0, "co2": 0.0, "leben": 240, "skill": "solar_g", "d": "Liefert tagsüber bis zu 30 MW günstigen Solarstrom ins 110-kV-Netz."},
	"wasser": {"b": "Erneuerbar", "t": "g", "src": "wasser", "art": "Wasserkraftwerk", "modell": "wasser", "stufe": 1, "naechste": "wasser_m", "rw": 1, "mw": 10.0, "c": 3200.0, "mon": 4, "up": 12.0, "lv": [0, 1], "r": 4.0, "mc": 0.0, "co2": 0.0, "leben": 360, "d": "Liefert das ganze Jahr über verlässlichen Strom ohne Brennstoffkosten, lässt sich aber nur am Fluss im Gebirge bauen."},
	"wasser_m": {"b": "Erneuerbar", "t": "g", "src": "wasser", "art": "Mittleres Wasserkraftwerk", "modell": "wasser", "stufe": 2, "naechste": "wasser_g", "rw": 2, "mw": 24.0, "c": 6900.0, "mon": 5, "up": 26.0, "lv": [1], "r": 5.2, "mc": 0.0, "co2": 0.0, "leben": 360, "skill": "wasser_m", "d": "Speist am Bergfluss dauerhaft 24 MW CO₂-freien Strom ins 110-kV-Netz ein."},
	"wasser_g": {"b": "Erneuerbar", "t": "g", "src": "wasser", "art": "Großes Wasserkraftwerk", "modell": "wasser", "stufe": 3, "rw": 2, "mw": 48.0, "c": 12600.0, "mon": 7, "up": 48.0, "lv": [1, 2], "r": 6.6, "mc": 0.0, "co2": 0.0, "leben": 360, "skill": "wasser_g", "d": "Deckt am Bergfluss mit 48 MW Grundlast den Bedarf ganzer Gebiete über 110 oder 380 kV."},
	"off": {"b": "Erneuerbar", "t": "g", "src": "wind", "art": "Windpark auf See", "modell": "off", "stufe": 1, "naechste": "off_g", "rw": 1, "mw": 40.0, "c": 11500.0, "mon": 6, "up": 60.0, "lv": [1], "r": 8.0, "mc": 0.0, "co2": 0.0, "leben": 240, "skill": "off", "d": "Nutzt den starken, stetigen Seewind weit draußen vor der Küste."},
	"off_g": {"b": "Erneuerbar", "t": "g", "src": "wind", "art": "Großer Seewindpark", "modell": "off", "stufe": 2, "rw": 2, "mw": 90.0, "c": 22800.0, "mon": 8, "up": 260.0, "lv": [1, 2], "r": 10.0, "mc": 0.0, "co2": 0.0, "leben": 240, "skill": "off_g", "d": "Liefert auf See bis zu 90 MW Windstrom für das 110- oder 380-kV-Netz."},
	"bat": {"b": "Erneuerbar", "t": "g", "src": "bat", "art": "Batteriespeicher", "modell": "bat", "stufe": 1, "naechste": "bat_m", "rw": 1, "mw": 6.0, "mwh": 24.0, "c": 1100.0, "mon": 1, "up": 6.0, "lv": [0, 1], "r": 3.4, "co2": 0.0, "leben": 180, "skill": "bat", "d": "Speichert Überschussstrom aus Wind und Sonne und gibt ihn in der Abendspitze wieder ab."},
	"bat_m": {"b": "Erneuerbar", "t": "g", "src": "bat", "art": "Mittlerer Speicher", "modell": "bat", "stufe": 2, "naechste": "bat_g", "rw": 2, "mw": 16.0, "mwh": 64.0, "c": 2600.0, "mon": 2, "up": 14.0, "lv": [1], "r": 4.4, "co2": 0.0, "leben": 180, "skill": "bat_m", "d": "Puffert im 110-kV-Netz genug Energie, um ganze Städte durch die Abendspitze zu bringen."},
	"bat_g": {"b": "Erneuerbar", "t": "g", "src": "bat", "art": "Großspeicher", "modell": "bat", "stufe": 3, "rw": 2, "mw": 40.0, "mwh": 160.0, "c": 5900.0, "mon": 3, "up": 32.0, "lv": [1, 2], "r": 5.6, "co2": 0.0, "leben": 180, "skill": "bat_g", "d": "Speichert im 110- oder 380-kV-Netz bis zu 160 MWh und gibt bis zu 40 MW Leistung ab."},
	# Runde 3: Neue Erneuerbare & Speicher (bio, geo, psw)
	"bio": {"b": "Erneuerbar", "t": "g", "src": "bio", "art": "Biogasanlage", "modell": "bio", "stufe": 1, "naechste": "bio_m", "rw": 2, "mw": 4.5, "c": 1350.0, "mon": 1, "up": 18.0, "lv": [0], "r": 3.4, "mc": 42.0, "co2": 0.0, "leben": 300, "skill": "bio_sk", "d": "Liefert unabhängig vom Wetter erneuerbaren Strom und erhält nahe Dörfern 15 % mehr Leistung."},
	"bio_m": {"b": "Erneuerbar", "t": "g", "src": "bio", "art": "Mittlere Biogasanlage", "modell": "bio", "stufe": 2, "rw": 2, "mw": 11.0, "c": 2950.0, "mon": 2, "up": 38.0, "lv": [0, 1], "r": 4.4, "mc": 40.0, "co2": 0.0, "leben": 300, "skill": "bio_m", "d": "Versorgt 20- oder 110-kV-Netze auch bei Flaute verlässlich mit 11 MW erneuerbarem Strom."},
	"geo": {"b": "Erneuerbar", "t": "g", "src": "geo", "art": "Geothermie", "modell": "geo", "stufe": 1, "naechste": "geo_g", "rw": 2, "mw": 18.0, "c": 6400.0, "mon": 5, "up": 32.0, "lv": [1], "r": 4.8, "mc": 0.0, "co2": 0.0, "leben": 360, "vork": "waerme", "skill": "geo_sk", "d": "Erzeugt rund um die Uhr erneuerbaren Strom ohne Brennstoff, lässt sich aber nur auf Wärmevorkommen bauen."},
	"geo_g": {"b": "Erneuerbar", "t": "g", "src": "geo", "art": "Große Geothermie", "modell": "geo", "stufe": 2, "rw": 2, "mw": 42.0, "c": 13200.0, "mon": 7, "up": 68.0, "lv": [1, 2], "r": 6.2, "mc": 0.0, "co2": 0.0, "leben": 360, "vork": "waerme", "skill": "geo_g", "d": "Liefert auf Wärmevorkommen dauerhaft 42 MW erneuerbaren Strom für 110 oder 380 kV."},
	"psw": {"b": "Erneuerbar", "t": "g", "src": "psw", "art": "Pumpspeicher", "modell": "psw", "stufe": 1, "rw": 2, "mw": 32.0, "mwh": 192.0, "c": 6200.0, "mon": 5, "up": 24.0, "lv": [1, 2], "r": 5.8, "co2": 0.0, "leben": 180, "feld": "G", "skill": "psw_sk", "d": "Speichert Überschussstrom im Gebirge und liefert bei Bedarf bis zu sechs Stunden lang 32 MW Reserve."},
	# Brennstoff (Stufe 1 + R2-Groessen + R3 oel)
	"oel": {"b": "Brennstoff", "t": "g", "src": "oel", "art": "Ölkraftwerk", "modell": "oel", "stufe": 1, "naechste": "oel_g", "rw": 2, "mw": 16.0, "c": 1150.0, "mon": 1, "up": 14.0, "lv": [0, 1], "r": 4.0, "co2": 0.72, "leben": 300, "skill": "oel_sk", "d": "Ist günstig und in einem Monat gebaut, aber teuer im Betrieb und deshalb vor allem für Spitzen und Notfälle gedacht."},
	"oel_g": {"b": "Brennstoff", "t": "g", "src": "oel", "art": "Großes Ölkraftwerk", "modell": "oel", "stufe": 2, "rw": 2, "mw": 38.0, "c": 2450.0, "mon": 2, "up": 30.0, "lv": [1], "r": 5.4, "co2": 0.68, "leben": 300, "skill": "oel_g", "d": "Stellt im 110-kV-Netz 38 MW Spitzenlast bereit, die bei Flauten und Engpässen einspringen."},
	"gas": {"b": "Brennstoff", "t": "g", "src": "gas", "art": "Gaskraftwerk", "modell": "gas", "stufe": 1, "naechste": "gas_m", "rw": 1, "mw": 12.0, "c": 1900.0, "mon": 3, "up": 26.0, "lv": [0, 1], "r": 4.4, "co2": 0.40, "leben": 300, "d": "Springt als regelbares Kraftwerk bei Bedarf sofort ein, allerdings schwankt der Gaspreis über das Jahr."},
	"gas_m": {"b": "Brennstoff", "t": "g", "src": "gas", "art": "Mittleres Gaskraftwerk", "modell": "gas", "stufe": 2, "naechste": "gas_g", "rw": 2, "mw": 28.0, "c": 3900.0, "mon": 4, "up": 54.0, "lv": [0, 1], "r": 5.4, "co2": 0.40, "leben": 300, "skill": "gas_m", "d": "Liefert bis zu 28 MW schnell regelbare Leistung für das 20- oder 110-kV-Netz."},
	"gas_g": {"b": "Brennstoff", "t": "g", "src": "gas", "art": "Großes Gaskraftwerk", "modell": "gas", "stufe": 3, "rw": 2, "mw": 60.0, "c": 7600.0, "mon": 5, "up": 105.0, "lv": [1, 2], "r": 6.6, "co2": 0.40, "leben": 300, "skill": "gas_g", "d": "Deckt mit 60 MW regelbarer Leistung hohe Lastspitzen im 110- oder 380-kV-Netz ab."},
	"kohle": {"b": "Brennstoff", "t": "g", "src": "kohle", "art": "Steinkohlekraftwerk", "modell": "kohle", "stufe": 1, "naechste": "kohle_g", "rw": 1, "mw": 30.0, "c": 4700.0, "mon": 5, "up": 78.0, "lv": [1], "r": 5.5, "ww": 1, "co2": 0.85, "leben": 300, "d": "Liefert 30 MW verlässliche Leistung, braucht aber Kühlwasser am Fluss oder an der Küste."},
	"kohle_g": {"b": "Brennstoff", "t": "g", "src": "kohle", "art": "Großes Steinkohlekraftwerk", "modell": "kohle", "stufe": 2, "rw": 2, "mw": 70.0, "c": 9800.0, "mon": 7, "up": 165.0, "lv": [1, 2], "r": 7.2, "ww": 1, "co2": 0.72, "leben": 300, "skill": "kohle_g", "d": "Erzeugt am Wasser 70 MW für 110 oder 380 kV und stößt je Megawattstunde weniger CO₂ aus als der kleinere Block."},
	"braun": {"b": "Brennstoff", "t": "g", "src": "braun", "art": "Braunkohlekraftwerk", "modell": "braun", "stufe": 1, "naechste": "braun_g", "rw": 1, "mw": 36.0, "c": 5200.0, "mon": 5, "up": 95.0, "lv": [1], "r": 6.5, "feld": "C", "co2": 1.05, "leben": 300, "d": "Nutzt sehr günstigen Brennstoff direkt im Kohlerevier, stößt aber viel CO₂ aus."},
	"braun_g": {"b": "Brennstoff", "t": "g", "src": "braun", "art": "Großes Braunkohlekraftwerk", "modell": "braun", "stufe": 2, "rw": 2, "mw": 80.0, "c": 10400.0, "mon": 7, "up": 190.0, "lv": [1, 2], "r": 8.2, "feld": "C", "co2": 0.89, "leben": 300, "skill": "kohle_g", "d": "Liefert im Kohlerevier bis zu 80 MW Dauerleistung für das 110- oder 380-kV-Netz."},
	"atom": {"b": "Brennstoff", "t": "g", "src": "atom", "art": "Kernkraftwerk", "modell": "atom", "stufe": 1, "naechste": "atom_g", "rw": 1, "mw": 90.0, "c": 21000.0, "mon": 12, "up": 260.0, "lv": [1, 2], "r": 8.0, "ww": 1, "co2": 0.0, "leben": 360, "skill": "atom", "d": "Ist teuer und zwölf Monate im Bau, liefert danach aber 90 MW CO₂-freien Strom und braucht Kühlwasser."},
	"atom_g": {"b": "Brennstoff", "t": "g", "src": "atom", "art": "Großes Kernkraftwerk", "modell": "atom", "stufe": 2, "rw": 2, "mw": 180.0, "c": 38000.0, "mon": 15, "up": 480.0, "lv": [2], "r": 10.0, "ww": 1, "co2": 0.0, "leben": 360, "skill": "atom_g", "d": "Speist mit zwei Reaktoren 180 MW CO₂-freien Strom ins 380-kV-Netz ein und braucht Kühlwasser."},
	# Fremde Parks
	"pw": {"t": "g", "src": "wind", "art": "fremder Windpark", "modell": "wind", "stufe": 1, "rw": 1, "mw": 8.0, "lv": [0], "r": 4.4, "mc": 58.0, "co2": 0.0, "priv": 1},
	"ps": {"t": "g", "src": "solar", "art": "fremder Solarpark", "modell": "solar", "stufe": 1, "rw": 1, "mw": 6.0, "lv": [0], "r": 4.4, "mc": 48.0, "co2": 0.0, "priv": 1},
	# Runde 3: Rohstoffe (Foerderung, Hafen, Lager)
	"tagebau": {"b": "Rohstoffe", "t": "r", "roh": "braunkohle", "art": "Tagebau", "modell": "tagebau", "flaeche": 1, "stufe": 1, "rw": 2, "foerd": 12000.0, "c": 900.0, "mon": 3, "up": 45.0, "lv": [], "r": 6.5, "vork": "braunkohle", "umwelt": 18.0, "unzufrieden": 1, "skill": "tagebau_sk", "d": "Fördert Braunkohle Zelle für Zelle für nahe Lager, belastet aber die Luft und verärgert Dörfer in der Nähe."},
	"bergwerk": {"b": "Rohstoffe", "t": "r", "roh": "steinkohle", "art": "Bergwerk", "modell": "bergwerk", "stufe": 1, "rw": 2, "foerd": 10000.0, "c": 3800.0, "mon": 4, "up": 120.0, "lv": [], "r": 5.5, "vork": "steinkohle", "umwelt": 12.0, "unzufrieden": 1, "skill": "bergwerk_sk", "d": "Fördert Steinkohle unter Tage und beliefert Lager im Umkreis."},
	"gasfeld": {"b": "Rohstoffe", "t": "r", "roh": "gas", "art": "Gasförderung", "modell": "gasfeld", "stufe": 1, "rw": 2, "foerd": 9000.0, "c": 3400.0, "mon": 3, "up": 110.0, "lv": [], "r": 4.8, "vork": "gas", "umwelt": 8.0, "unzufrieden": 1, "skill": "gasfeld_sk", "d": "Fördert eigenes Erdgas für nahe Gasspeicher und schützt vor Preissprüngen am Markt."},
	"bohrinsel": {"b": "Rohstoffe", "t": "r", "roh": "gas_oel", "art": "Bohrinsel", "modell": "bohrinsel", "stufe": 1, "rw": 2, "foerd": 11000.0, "c": 6200.0, "mon": 5, "up": 175.0, "lv": [], "r": 6.5, "meer": 1, "vork": "gas_oel", "umwelt": 14.0, "skill": "bohrinsel_sk", "d": "Fördert Gas oder Öl weit draußen im Meer für nahe Lager, ohne Dörfer zu belasten."},
	"kohlehafen": {"b": "Rohstoffe", "t": "r", "roh": "hafen", "art": "Kohlehafen", "modell": "kohlehafen", "stufe": 1, "rw": 2, "kap": 18000.0, "c": 3600.0, "mon": 4, "up": 65.0, "lv": [], "r": 5.8, "kueste": 1, "skill": "hafenhandel", "d": "Ermöglicht günstigen Steinkohleeinkauf über See und öffnet den Zugang zum Seehandel."},
	"lager_k": {"b": "Rohstoffe", "t": "r", "roh": "steinkohle", "lager": 1, "art": "Kohlelager", "modell": "lager_k", "stufe": 1, "naechste": "lager_k_m", "rw": 2, "kap": 22000.0, "c": 1100.0, "mon": 1, "up": 14.0, "lv": [], "r": 4.0, "d": "Speichert Stein- oder Braunkohle und versorgt Kohlekraftwerke im Umkreis."},
	"lager_k_m": {"b": "Rohstoffe", "t": "r", "roh": "steinkohle", "lager": 1, "art": "Mittleres Kohlelager", "modell": "lager_k", "stufe": 2, "naechste": "lager_k_g", "rw": 2, "kap": 50000.0, "c": 2300.0, "mon": 2, "up": 26.0, "lv": [], "r": 4.6, "skill": "lager_sk", "d": "Speichert größere Mengen Stein- oder Braunkohle und versorgt auch große Kohleblöcke zuverlässig."},
	"lager_k_g": {"b": "Rohstoffe", "t": "r", "roh": "steinkohle", "lager": 1, "art": "Großes Kohlelager", "modell": "lager_k", "stufe": 3, "rw": 2, "kap": 100000.0, "c": 4200.0, "mon": 3, "up": 44.0, "lv": [], "r": 5.6, "skill": "lager_sk", "d": "Hält auf einem großen Kohleplatz genügend Vorrat für mehrere Kraftwerke und lange Winter bereit."},
	"lager_g": {"b": "Rohstoffe", "t": "r", "roh": "gas", "lager": 1, "art": "Gasspeicher", "modell": "lager_g", "stufe": 1, "naechste": "lager_g_m", "rw": 2, "kap": 16000.0, "c": 1300.0, "mon": 1, "up": 16.0, "lv": [], "r": 4.2, "d": "Kauft im Sommer günstig Gas ein und sichert deine Gaskraftwerke im Winter ab."},
	"lager_g_m": {"b": "Rohstoffe", "t": "r", "roh": "gas", "lager": 1, "art": "Mittlerer Gasspeicher", "modell": "lager_g", "stufe": 2, "naechste": "lager_g_g", "rw": 2, "kap": 36000.0, "c": 2800.0, "mon": 2, "up": 30.0, "lv": [], "r": 4.6, "skill": "lager_sk", "d": "Speichert ausreichend Erdgas, um mehrere Gaskraftwerke durch den Winter und längere Krisen zu bringen."},
	"lager_g_g": {"b": "Rohstoffe", "t": "r", "roh": "gas", "lager": 1, "art": "Großer Gasspeicher", "modell": "lager_g", "stufe": 3, "rw": 2, "kap": 72000.0, "c": 5200.0, "mon": 3, "up": 52.0, "lv": [], "r": 5.8, "skill": "lager_sk", "d": "Versorgt ganze Gruppen großer Gaskraftwerke mit Vorrat für den gesamten Winter."},
	"lager_o": {"b": "Rohstoffe", "t": "r", "roh": "oel", "lager": 1, "art": "Öllager", "modell": "lager_o", "stufe": 1, "naechste": "lager_o_m", "rw": 2, "kap": 14000.0, "c": 1000.0, "mon": 1, "up": 12.0, "lv": [], "r": 3.4, "d": "Speichert Heizöl in der Nähe deiner Ölkraftwerke als Vorrat für Engpässe."},
	"lager_o_m": {"b": "Rohstoffe", "t": "r", "roh": "oel", "lager": 1, "art": "Mittleres Öllager", "modell": "lager_o", "stufe": 2, "naechste": "lager_o_g", "rw": 2, "kap": 32000.0, "c": 2100.0, "mon": 2, "up": 22.0, "lv": [], "r": 4.4, "skill": "lager_sk", "d": "Hält genügend Heizöl bereit, um Spitzenlast-Ölkraftwerke zuverlässig zu versorgen."},
	"lager_o_g": {"b": "Rohstoffe", "t": "r", "roh": "oel", "lager": 1, "art": "Großes Öllager", "modell": "lager_o", "stufe": 3, "rw": 2, "kap": 65000.0, "c": 3900.0, "mon": 3, "up": 38.0, "lv": [], "r": 5.4, "skill": "lager_sk", "d": "Speichert große Mengen Heizöl für lange Flauten und umfangreiche Notfallreserven."},
}

const FIRMA: Dictionary = {
	"Bau": [
		{"id": "crew2", "n": "Zweiter Bautrupp", "c": 1, "d": "Zwei Baustellen gleichzeitig."},
		{"id": "fertig", "n": "Fertigteile", "c": 1, "d": "Lange Bauten sind einen Monat schneller."},
		{"id": "crew3", "n": "Dritter Bautrupp", "c": 2, "d": "Drei Baustellen gleichzeitig."},
		{"id": "crew4", "n": "Vierter Bautrupp", "c": 3, "d": "Vier Baustellen gleichzeitig."},
	],
	"Netz": [
		{"id": "sturm", "n": "Sturmfeste Masten", "c": 1, "d": "Stürme reißen nur noch halb so viele Leitungen um."},
		{"id": "hv", "n": "380 kV", "c": 2, "d": "Höchstspannung und Großumspannwerke."},
		{"id": "trafo", "n": "Starke Trafos", "c": 2, "d": "Umspannwerke schaffen die Hälfte mehr."},
		{"id": "auto", "n": "Störungsdienst", "c": 2, "d": "Umgestürzte Leitungen werden sofort und ohne Bautrupp repariert."},
	],
	"Erzeugung": [
		{"id": "bat", "n": "Batteriespeicher", "c": 1, "d": "Überschuss für den Abend aufheben."},
		{"id": "rotor", "n": "Größere Rotoren", "c": 2, "d": "Deine Windparks liefern ein Fünftel mehr."},
		{"id": "off", "n": "Wind auf See", "c": 2, "d": "Windparks im Meer bauen."},
		{"id": "atom", "n": "Kernkraft", "c": 3, "d": "Kernkraftwerke bauen."},
	],
	"Handel": [
		{"id": "boerse", "n": "Börsenzugang", "c": 1, "d": "Besserer Preis beim Kauf und Verkauf ins Ausland."},
		{"id": "vertrag", "n": "Brennstoffverträge", "c": 1, "d": "Preis für Gas oder Kohle ein Jahr lang festschreiben."},
		{"id": "bank", "n": "Gute Bonität", "c": 1, "d": "Doppelt so hoher Kredit, bis zu vier gleichzeitig."},
		{"id": "ruf", "n": "Guter Ruf", "c": 2, "d": "Doppelte Prämien bei Anschlüssen."},
	],
}

const MEILENSTEINE: Array = [
	{"id": "licht", "n": "Licht an", "d": "Altdorf versorgen"},
	{"id": "drei", "n": "Drei Kunden", "d": "3 Kunden am Netz"},
	{"id": "uw", "n": "Hochspannung", "d": "2 Umspannwerke mit 110 kV verbinden"},
	{"id": "f3", "n": "Expansion", "d": "3 Felder besitzen"},
	{"id": "mw10", "n": "10 Megawatt", "d": "10 MW Spitze versorgen"},
	{"id": "ruhe", "n": "Verlässlich", "d": "6 Monate ohne Ausfall"},
	{"id": "anf", "n": "Gute Nachbarn", "d": "2 Anfragen erfüllen"},
	{"id": "sturm", "n": "Sturmerprobt", "d": "Einen Sturm ohne Ausfall überstehen"},
	{"id": "mw25", "n": "25 Megawatt", "d": "25 MW Spitze versorgen"},
	{"id": "gruen", "n": "Grüner Monat", "d": "Einen Monat mit 70 % Erneuerbaren, ab 10 MW"},
	{"id": "f7", "n": "Regionalversorger", "d": "7 Felder besitzen"},
	{"id": "mw60", "n": "60 Megawatt", "d": "60 MW Spitze versorgen"},
	{"id": "jahr", "n": "Ein Jahr Licht", "d": "12 Monate ohne Ausfall"},
	{"id": "f12", "n": "Landesnetz", "d": "12 Felder besitzen"},
	{"id": "mw120", "n": "120 Megawatt", "d": "120 MW Spitze versorgen"},
	{"id": "alle", "n": "Ganz Nordland", "d": "Alle Felder besitzen"},
]

const ANFRAGEN_VORLAGEN: Array = [
	{"k": "saege", "n": ["Sägewerk Holzer", "Tischlerei Brandt"], "mw": [1.0, 2.0], "ab": 4.0},
	{"k": "kuehl", "n": ["Kühlhaus Frost", "Molkerei Alpina", "Großbäckerei Korn"], "mw": [1.5, 3.0], "ab": 4.0},
	{"k": "fabrik", "n": ["Fahrradwerk", "Papierfabrik", "Möbelfabrik", "Batteriefabrik"], "mw": [2.5, 6.0], "ab": 9.0},
	{"k": "rz", "n": ["Serverfarm", "Rechenzentrum Nordlicht"], "mw": [8.0, 14.0], "ab": 24.0},
	{"k": "pw", "n": ["Bürgerwindpark", "Windpark Investor AG"], "ab": 6.0},
	{"k": "ps", "n": ["Solarpark Genossenschaft", "Solarpark Investor AG"], "ab": 6.0},
]

# Runde 5 Abschnitt 5: Regelwerk-2-Vorlagen mit mindestens 12 erfundenen Namen je Art und eigenem modell-Feld
const ANFRAGEN_VORLAGEN_R2: Array = [
	{"k": "saege", "modell": "saege", "n": [
		"Sägewerk Holzer", "Holzwerk Kieferntal", "Sägewerk Tannengrund", "Brettmühle Steinhagen",
		"Sägewerk Wiesenbach", "Holzhandlung Birkfeld", "Sägewerk Fichtenhorst", "Holzwerk Gründorf",
		"Sägewerk Waldeck", "Sägewerk Ahornweg", "Sägewerk Erlenbach", "Sägewerk Köhler",
	], "mw": [1.5, 3.0], "ab": 0.0},
	{"k": "saege", "modell": "tischlerei", "n": [
		"Tischlerei Hobelspan", "Schreinerei Lindenhof", "Tischlerei Eichenast", "Tischlerei Weidenbach",
		"Schreinerei Bergmann", "Tischlerei Kronfeld", "Tischlerei Meisterhand", "Schreinerei Rotbuche",
		"Tischlerei Klamm", "Tischlerei Buchenhain", "Schreinerei Altmühl", "Tischlerei Talblick",
	], "mw": [1.4, 2.8], "ab": 0.0},
	{"k": "kuehl", "modell": "molkerei", "n": [
		"Molkerei Wiesengold", "Käserei Almblick", "Molkerei Kleetal", "Hofmolkerei Buchenau",
		"Molkerei Grünland", "Sennerei Bergwiese", "Molkerei Nordfeld", "Milchhof Bachgrund",
		"Molkerei Lindenau", "Molkerei Sonnenhang", "Käserei Waldwiese", "Molkerei Tannenbach",
	], "mw": [1.8, 3.6], "ab": 0.0},
	{"k": "kuehl", "modell": "kuehl", "n": [
		"Kühlhaus Nordpol", "Kühllager Eisbach", "Frischlager Kältewerk", "Kühlhaus Frosttal",
		"Lagerhaus Winterau", "Kühlhaus Reifberg", "Kühllager Schneewind", "Frischhalle Quellbach",
		"Kühlhaus Kaltgrund", "Kühllager Nordhang", "Kühlhaus Klarbach", "Kühllager Eiswind",
	], "mw": [1.8, 3.8], "ab": 0.0},
	{"k": "kuehl", "modell": "baeckerei", "n": [
		"Großbäckerei Kornfeld", "Backhaus Mehlstaub", "Bäckerei Goldkruste", "Brotwerk Ährenland",
		"Backhaus Mühlrad", "Großbäckerei Sauerteig", "Bäckerei Sonnenkorn", "Brotwerk Roggenau",
		"Backhaus Ofenglanz", "Großbäckerei Weizenbach", "Bäckerei Krumenwerk", "Brotwerk Talmühle",
	], "mw": [1.6, 3.2], "ab": 0.0},
	{"k": "dorf", "modell": "dorf", "n": [
		"Neubaugebiet Sonnenhang", "Siedlung Am Waldrand", "Wohnpark Wiesengrund", "Neubaugebiet Birkenweg",
		"Siedlung Lindenhöhe", "Wohnpark Bachschleife", "Neubaugebiet Obstgarten", "Siedlung Ahornblick",
		"Wohnpark Feldflur", "Neubaugebiet Kleeberg", "Siedlung Tannenhof", "Wohnpark Mühlfeld",
	], "mw": [2.2, 4.5], "ab": 3.0},
	{"k": "fabrik", "modell": "moebel", "n": [
		"Möbelwerk Eichenruh", "Möbelfabrik Holzform", "Wohnwerk Birkenhain", "Möbelbau Raumklang",
		"Möbelwerk Waldkante", "Möbelfabrik Stubenwerk", "Möbelwerk Tischkante", "Möbelbau Lindenform",
		"Möbelwerk Kernholz", "Möbelfabrik Ahornhof", "Möbelwerk Buchenform", "Möbelbau Talwerk",
	], "mw": [4.0, 8.0], "ab": 8.0},
	{"k": "fabrik", "modell": "papier", "n": [
		"Papierfabrik Weißblatt", "Papiermühle Fließbach", "Zellstoffwerk Faserfeld", "Papierwerk Mühlwasser",
		"Papierfabrik Bogenhain", "Papiermühle Klingenau", "Papierwerk Rollenbach", "Papierfabrik Glattfeld",
		"Papiermühle Steinwehr", "Papierwerk Schilfgrund", "Papierfabrik Uferhang", "Papiermühle Klarwasser",
	], "mw": [4.5, 9.0], "ab": 10.0},
	{"k": "fabrik", "modell": "fahrrad", "n": [
		"Fahrradwerk Speiche", "Radbau Kettenlauf", "Fahrradfabrik Gegenwind", "Zweiradwerk Bergauf",
		"Radbau Felgenkraft", "Fahrradwerk Rückenwind", "Radfabrik Pedalwerk", "Zweiradbau Talfahrt",
		"Fahrradwerk Lenkerhof", "Radbau Stahlrahmen", "Fahrradwerk Rundlauf", "Zweiradwerk Allee",
	], "mw": [3.5, 7.5], "ab": 8.0},
	{"k": "rz", "modell": "rz", "n": [
		"Rechenzentrum Nordlicht", "Serverfarm Bitstrom", "Datenwerk Kältekern", "Rechenzentrum Glasfaser",
		"Serverpark Wolkenbau", "Datenwerk Knotenpunkt", "Rechenzentrum Lichtwelle", "Serverfarm Taktgeber",
		"Datenwerk Bergkühle", "Rechenzentrum Stromfluss", "Serverpark Nordkern", "Datenwerk Netzmitte",
	], "mw": [8.0, 14.0], "ab": 24.0},
	{"k": "pw", "modell": "pw", "n": [
		"Bürgerwindpark Westwind", "Windpark Höhenkamm", "Bürgerwind Klingenberg", "Windpark Steife Brise",
		"Windgenossenschaft Flur", "Windpark Nordkamm", "Bürgerwind Wiesenrücken", "Windpark Böenfeld",
		"Windgenossenschaft Kuppe", "Windpark Talwind", "Bürgerwind Heidekamm", "Windpark Windmühle",
	], "ab": 6.0},
	{"k": "ps", "modell": "ps", "n": [
		"Solarpark Sonnenflur", "Bürgersolar Südhang", "Solarpark Glanzwiese", "Solargenossenschaft Feld",
		"Solarpark Lichtacker", "Bürgersolar Mittagsberg", "Solarpark Sommerau", "Solargenossenschaft Heide",
		"Solarpark Strahlfeld", "Bürgersolar Südkuppe", "Solarpark Klarhimmel", "Solargenossenschaft Tal",
	], "ab": 6.0},
]

const WASSER_FAKTOR: Array[float] = [1.0, 0.72, 0.8, 0.9]
const LEITUNG_UNTERHALT: Array[float] = [0.05, 0.09, 0.16]
const LEITUNG_UNTERHALT_R2: Array[float] = [0.032, 0.0576, 0.1024]
const STURM_GEWICHT: Array[float] = [1.0, 0.45, 0.12]


static func spannungen_fuer(s: Dictionary = {}) -> Array:
	if not s.is_empty():
		return SPANNUNGEN_R2 if RegelnR2.ist_r2(s) else SPANNUNGEN
	return SPANNUNGEN_R2 if RegelnLand.karten_faktor() > 1.2 else SPANNUNGEN


static func leitung_unterhalt_fuer(s: Dictionary, v: int) -> float:
	return LEITUNG_UNTERHALT_R2[v] if RegelnR2.ist_r2(s) else LEITUNG_UNTERHALT[v]


static func leitung_unterhalt_wert(s: Dictionary, l: Dictionary, up_fak: float) -> float:
	var w: float = float(l["d"]) * leitung_unterhalt_fuer(s, int(l["v"])) * up_fak
	if RegelnR2.ist_r2(s):
		if bool(l.get("kabel", 0)):
			w *= 0.70
		elif int(l.get("sys", 1)) >= 2:
			w *= 1.55
	return w


static func jahreszeit(m: int) -> int:
	return int((m % 12) / 3)


static func hat_faehigkeit(s: Dictionary, k: String) -> bool:
	var sk: Dictionary = s.get("sk", {})
	return bool(sk.get(k, 0))


static func faehigkeit(k: String) -> Dictionary:
	for abt: String in FIRMA:
		var liste: Array = FIRMA[abt]
		for i: int in range(liste.size()):
			var eintrag: Dictionary = liste[i]
			if eintrag["id"] == k:
				var erg: Dictionary = eintrag.duplicate()
				erg["a"] = abt
				erg["i"] = i
				erg["prev"] = liste[i - 1]["id"] if i > 0 else ""
				return erg
	return {}


static func bautrupps(s: Dictionary) -> int:
	return 1 + (1 if hat_faehigkeit(s, "crew2") else 0) + (1 if hat_faehigkeit(s, "crew3") else 0) + (1 if hat_faehigkeit(s, "crew4") else 0)


static func spitze(o: Dictionary) -> float:
	var t: Dictionary = ARTEN[o["k"]]
	return float(o["mw"]) * maxf(1.0, float(t["w"]))


static func brennstoff_preis(s: Dictionary, src: String) -> float:
	var vt: Dictionary = s.get("vt", {})
	var px: Dictionary = s.get("px", {})
	match src:
		"gas":
			return float(vt["gas"]["p"]) if vt.has("gas") else float(px["gas"])
		"kohle":
			return float(vt["kohle"]["p"]) if vt.has("kohle") else float(px["kohle"])
		"braun":
			return 46.0
		"oel":
			return float(px.get("oel", 132))
		"atom":
			return 14.0
		_:
			return 0.0


static func brennstoff_kosten_je_mwh(s: Dictionary, o: Dictionary) -> float:
	var t: Dictionary = ARTEN[o["k"]]
	var r2: bool = RegelnR2.ist_r2(s)
	var src: String = String(t.get("src", ""))
	var basis: float
	if t.has("mc"):
		basis = float(t["mc"])
		if r2 and String(o["k"]) == "alt" and int(s.get("kris", 0)) > 0:
			basis += maxf(0.0, float((s.get("px", {}) as Dictionary).get("gas", 98)) - 98.0)
	else:
		basis = brennstoff_preis(s, src)
		if r2 and RegelnRohstoffe.QUELLE_ZU_ROH.has(src):
			var roh_k: String = String(RegelnRohstoffe.QUELLE_ZU_ROH[src])
			basis = RegelnRohstoffe.tagespreis(s, roh_k, int(s.get("m", 0)), false)
			if src == "gas" and (s.get("vt", {}) as Dictionary).has("gas"):
				basis = float(s["vt"]["gas"]["p"])
			elif src == "kohle" and (s.get("vt", {}) as Dictionary).has("kohle"):
				basis = float(s["vt"]["kohle"]["p"])
	if r2 and src == "gas" and not t.has("mc") and hat_faehigkeit(s, "gasturbine2"):
		basis *= 0.82
	return basis


static func kosten_je_mwh(s: Dictionary, o: Dictionary) -> float:
	var basis: float = brennstoff_kosten_je_mwh(s, o)
	if RegelnR2.ist_r2(s):
		basis += RegelnR2.co2_kosten_je_mwh(s, o)
	return basis


static func sonne_um(h: float, q: int) -> float:
	const DATEN: Array = [
		[6.0, 19.5, 0.74],
		[5.0, 21.0, 0.9],
		[7.0, 18.0, 0.54],
		[8.3, 16.4, 0.26],
	]
	var d: Array = DATEN[q]
	var a: float = float(d[0])
	var b: float = float(d[1])
	var k: float = float(d[2])
	if h > a and h < b:
		return pow(sin((h - a) / (b - a) * PI), 1.2) * k
	return 0.0


static func wind_faktor(w: float, q: float) -> float:
	var v: float = w * q
	if v < 0.05:
		return 0.0
	return minf(1.0, 1.1 * pow(v, 1.25))


static func _saison_faktor_r2(m: int, w: float, kaelte: float) -> float:
	# Sanfter Jahresverlauf (kein harter Quartalssprung): Winter hoch (w * kaelte), Sommer niedriger.
	var winkel: float = (float(m % 12) - 10.5) * PI / 6.0
	var t: float = 0.5 + 0.5 * cos(winkel) # 1.0 im Winter (m=10/11), 0.0 im Sommer (m=4/5)
	var k_sommer: float = 1.0 - (w - 1.0) * 0.35
	var k_winter: float = w * kaelte
	return k_sommer + (k_winter - k_sommer) * t


static func bedarf(s: Dictionary, o: Dictionary, m: int, h: int, kaelte: float = 1.0) -> float:
	var c: Dictionary = ARTEN[o["k"]]
	var w: float = float(c["w"])
	var k: float
	if RegelnR2.ist_r2(s):
		k = _saison_faktor_r2(m, w, kaelte)
	else:
		var q: int = jahreszeit(m)
		if q == 3:
			k = w * kaelte
		elif q == 1:
			k = 1.0 - (w - 1.0) * 0.35
		else:
			k = 1.0 + (w - 1.0) * 0.35
	var prof: Array = PROFILE[c["p"]]
	return float(o["mw"]) * float(prof[h]) * k


static func leistung(s: Dictionary, o: Dictionary, h: int, m: int, wx: Dictionary) -> float:
	var t: Dictionary = ARTEN[o["k"]]
	var mw: float = float(o["mw"]) if o.has("mw") and float(o["mw"]) != 0.0 else float(t["mw"])
	var q: int = jahreszeit(m)
	var src: String = String(t.get("src", ""))
	var r2: bool = RegelnR2.ist_r2(s)
	var z_fak: float = float(RegelnR2.zustand(s, o)["leistung_fak"]) if r2 else 1.0
	if src == "wind":
		var w_arr: Array = wx["wind"]
		var oq: float = float(o["q"]) if o.has("q") and float(o["q"]) != 0.0 else 1.0
		var rotor_fak: float = 1.0
		if not t.has("priv"):
			if r2:
				if hat_faehigkeit(s, "rotor1"):
					rotor_fak *= 1.15
				if hat_faehigkeit(s, "rotor2"):
					rotor_fak *= 1.15
				if hat_faehigkeit(s, "rotor3"):
					rotor_fak *= 1.15
			elif hat_faehigkeit(s, "rotor"):
				rotor_fak = 1.2
		return mw * wind_faktor(float(w_arr[h]), oq) * rotor_fak * z_fak
	if src == "solar":
		var oq: float = float(o["q"]) if o.has("q") and float(o["q"]) != 0.0 else 1.0
		var solar_fak: float = 1.12 if (r2 and not t.has("priv") and hat_faehigkeit(s, "solar_g")) else 1.0
		return mw * sonne_um(float(h) + 0.5, q) * float(wx["sun"]) * oq * solar_fak * z_fak
	if src == "wasser":
		var hitze_fak: float = 0.6 if bool(wx.get("hitze", 0)) else 1.0
		return mw * WASSER_FAKTOR[q] * hitze_fak * z_fak
	if src == "geo":
		var oq_g: float = float(o["q"]) if (o.has("q") and float(o["q"]) > 0.0) else 0.75
		return mw * (0.6 + 0.5 * oq_g) * z_fak
	if src == "bio":
		var dorf_fak: float = 1.15 if bool(o.get("dorf_nah", 0)) else 1.0
		return mw * dorf_fak * z_fak
	var hitze_ww: float = 0.7 if (bool(wx.get("hitze", 0)) and bool(t.get("ww", 0))) else 1.0
	var gas_fak: float = 1.12 if (r2 and src == "gas" and String(o["k"]) != "alt" and hat_faehigkeit(s, "gasturbine1")) else 1.0
	return mw * hitze_ww * gas_fak * z_fak


static func alle_orte(s: Dictionary, typ_zeichen: String) -> Array:
	var erg: Array = []
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(ARTEN[o["k"]]["t"]) == typ_zeichen and String(o["st"]) == "ok":
			erg.append(o)
	return erg


static func kunden(s: Dictionary) -> Array:
	var erg: Array = []
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(ARTEN[o["k"]]["t"]) == "c" and String(o["st"]) == "ok" and bool(o.get("on", 0)):
			erg.append(o)
	return erg


static func leitungen_von(s: Dictionary, id: String) -> Array:
	var erg: Array = []
	for l: Dictionary in s["lines"]:
		if String(l["a"]) == id or String(l["b"]) == id:
			erg.append(l)
	return erg


static func ziel_erfuellt(s: Dictionary, id: String, feld_anzahl: int) -> bool:
	var st: Dictionary = s["st"]
	match id:
		"licht":
			return int(st["orte"]) >= 1
		"drei":
			return int(st["orte"]) >= 3
		"uw":
			var sites: Dictionary = s["sites"]
			for l: Dictionary in s["lines"]:
				if int(l["v"]) == 1 and String(l["st"]) == "ok":
					if String(sites[l["a"]]["k"]) == "uw" and String(sites[l["b"]]["k"]) == "uw":
						return true
			return false
		"f3":
			return (s["own"] as Array).size() >= 3
		"mw10":
			return float(st["mw"]) >= 10.0
		"ruhe":
			return int(st["ruhe"]) >= 6
		"anf":
			return int(st["anf"]) >= 2
		"sturm":
			return int(st["sturm"]) > 0
		"mw25":
			return float(st["mw"]) >= 25.0
		"gruen":
			return float(st["gruen"]) >= 0.7 and float(st["mw"]) >= 10.0
		"f7":
			return (s["own"] as Array).size() >= 7
		"mw60":
			return float(st["mw"]) >= 60.0
		"jahr":
			return int(st["ruhe"]) >= 12
		"f12":
			return (s["own"] as Array).size() >= 12
		"mw120":
			return float(st["mw"]) >= 120.0
		"alle":
			return (s["own"] as Array).size() >= feld_anzahl
		_:
			return false


static func fixkosten(s: Dictionary) -> float:
	var r2: bool = RegelnR2.ist_r2(s)
	var up_fak: float = RegelnR2.unterhalt_faktor(s) if r2 else 1.0
	var sd: Dictionary = RegelnR2.schwierigkeit_daten(s) if r2 else {}
	var netz_mw: float = float(sd.get("netz_mw_kosten", 4.0)) if r2 else 4.0
	var kw_up_fak: float = float(sd.get("kw_up_fak", 1.0)) if r2 else 1.0
	var f: float = (34.0 + float((s["own"] as Array).size()) * 8.0) * up_fak
	for o: Dictionary in kunden(s):
		f += float(o["mw"]) * netz_mw * up_fak
	if r2:
		f += RegelnFinanz.monatsrate_summe(s)
	else:
		for x: Dictionary in s["loans"]:
			f += float(x["c"])
	var sites: Dictionary = s["sites"]
	for id: String in sites:
		var o: Dictionary = sites[id]
		if String(o["st"]) == "ok":
			var t: Dictionary = ARTEN[o["k"]]
			var basis_up: float = RegelnParks.unterhalt_basis(s, o) if (r2 and RegelnParks.ist_park(o)) else float(t.get("up", 0.0))
			var up_val: float = basis_up * up_fak
			if r2 and up_val > 0.0:
				if String(t["t"]) == "g":
					up_val *= kw_up_fak
					if String(t.get("modell", "")) == "off" and int(t.get("stufe", 1)) == 1:
						up_val *= 2.0
				up_val *= float(RegelnR2.zustand(s, o)["unterhalt_fak"])
			f += up_val
	for l: Dictionary in s["lines"]:
		if String(l["st"]) == "ok":
			f += leitung_unterhalt_wert(s, l, up_fak)
	if r2:
		f += RegelnHandel.vertrag_grundgebuehr(s)
	return f
