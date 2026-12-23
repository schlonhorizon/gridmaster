# Regelwerk 2 – Schnittstelle und Datenformat

Dieses Dokument beschreibt alle neuen Funktionen, Spielstandsfelder, Bauarten, Fähigkeiten, Finanzierungsarten und Rückgabewerte von **Regelwerk 2** (`s["regelwerk"] == 2`).  
Regelwerk 1 (`s["regelwerk"] == 1`, Standard bei `neues_spiel(seed)`) bleibt unverändert und 100 % kompatibel zu `docs/SCHNITTSTELLEN.md`.

---

## 1. Spielstart und Schwierigkeiten

```gdscript
Regeln.neues_spiel(seed_wert: int = 1, regelwerk: int = 1, schwierigkeit: String = "normal") -> Dictionary
```

Neue Felder im Spielstand `s`:
- `s["regelwerk"]`: `int` (`1` oder `2`)
- `s["schwierigkeit"]`: `String` (`"entspannt"`, `"normal"`, `"hart"`)
- `s["bereitschaft"]`: `int` (Anzahl Bautrupps in Sturmbereitschaft, `0..Regeln.bautrupps(s)`)
- `s["st"]["stuerme"]`: `int` (bisher erlebte Stürme – schaltet `sturm` frei)
- `s["st"]["ausgebaut"]`: `int` (abgeschlossene Kraftwerksausbauten)
- `s["st"]["modernisiert"]`: `int` (abgeschlossene Modernisierungen)
- `s["firmenname"]`: `String` (optional vom Hauptmenü gesetzt)

Eigenschaften der drei Schwierigkeiten (`RegelnR2.SCHWIERIGKEITEN`, keine versteckten Boni):
- `"entspannt"`: höheres Startkapital, faire Kundenpreise, niedrigere Zinsen, mildere Ausfallstrafe, längere Anfragefristen, langsamere Kostensteigerung und niedrigerer CO₂-Pfad.
- `"normal"`: fordernde Wirtschaft mit spürbarem Kostendruck, Inflation, CO₂-Preis und Alterung.
- `"hart"`: knappes Startkapital, höhere Zinsen, strenge Ausfallstrafen, kürzere Fristen, stärkere Inflation und höherer CO₂-Preis.

---

## 2. Kraftwerksgrößen und Ausbauen

Alle Einträge in `Regeln.arten()` tragen in Runde 2 zusätzlich:
- `modell`: `String` – Basis-Modellfamilie (`"wind"`, `"solar"`, `"wasser"`, `"off"`, `"bat"`, `"gas"`, `"kohle"`, `"braun"`, `"atom"` …)
- `stufe`: `int` – Größenstufe (`1` = klein, `2` = mittel/groß, `3` = groß)
- `naechste`: `String` (optional) – Schlüssel der nächstgrößeren Ausbaustufe
- `rw`: `int` – Mindest-Regelwerk (`1` oder `2`)
- `co2`: `float` – Tonnen CO₂ je MWh (`0.0` bei Erneuerbaren/Kernkraft)
- `leben`: `int` – Nennlebensdauer in Monaten (für Alterung)

### Neue Kraftwerks-Schlüssel (`rw == 2`)

| Schlüssel | Name | `modell` | `stufe` | MW (MWh) | Spannung `lv` | Radius `r` | Skill | `naechste` |
|---|---|---|---:|---:|---|---:|---|---|
| `wind_m` | Mittlerer Windpark | `wind` | 2 | 16 | `[0, 1]` | 5.2 | `wind_m` | `wind_g` |
| `wind_g` | Großer Windpark | `wind` | 3 | 36 | `[1]` | 6.8 | `wind_g` | – |
| `solar_m` | Mittlerer Solarpark | `solar` | 2 | 14 | `[0, 1]` | 5.4 | `solar_m` | `solar_g` |
| `solar_g` | Großer Solarpark | `solar` | 3 | 30 | `[1]` | 7.0 | `solar_g` | – |
| `wasser_m` | Mittleres Wasserkraftwerk | `wasser` | 2 | 24 | `[1]` | 5.2 | `wasser_m` | `wasser_g` |
| `wasser_g` | Großes Wasserkraftwerk | `wasser` | 3 | 48 | `[1, 2]` | 6.6 | `wasser_g` | – |
| `off_g` | Großer Seewindpark | `off` | 2 | 90 | `[1, 2]` | 10.0 | `off_g` | – |
| `bat_m` | Mittlerer Speicher | `bat` | 2 | 16 (64) | `[1]` | 4.4 | `bat_m` | `bat_g` |
| `bat_g` | Großspeicher | `bat` | 3 | 40 (160) | `[1, 2]` | 5.6 | `bat_g` | – |
| `gas_m` | Mittleres Gaskraftwerk | `gas` | 2 | 28 | `[0, 1]` | 5.4 | `gas_m` | `gas_g` |
| `gas_g` | Großes Gaskraftwerk | `gas` | 3 | 60 | `[1, 2]` | 6.6 | `gas_g` | – |
| `kohle_g` | Großes Steinkohlekraftwerk | `kohle` | 2 | 70 | `[1, 2]` | 7.2 | `kohle_g` | – |
| `braun_g` | Großes Braunkohlekraftwerk | `braun` | 2 | 80 | `[1, 2]` | 8.2 | `kohle_g` | – |
| `atom_g` | Großes Kernkraftwerk | `atom` | 2 | 180 | `[2]` | 10.0 | `atom_g` | – |

### Funktionen

```gdscript
Regeln.bauarten(s: Dictionary) -> Array[String]
```
Liefert alle baubaren Schlüssel aus `Regeln.arten()`, die für `s["regelwerk"]` erlaubt sind (R1: nur `rw == 1`, R2: `rw <= 2`).

```gdscript
Regeln.groessen_fuer(basis: String) -> Array[String]
```
Liefert alle Schlüssel einer Modellfamilie sortiert nach `stufe`, z. B. `groessen_fuer("wind") -> ["wind", "wind_m", "wind_g"]`.

```gdscript
Regeln.ausbaukosten(s: Dictionary, o: Dictionary) -> float
Regeln.darf_ausbauen(s: Dictionary, o: Dictionary) -> String
Regeln.baue_aus(s: Dictionary, o: Dictionary) -> bool
```
- `darf_ausbauen` prüft Regelwerk 2, Zustand `"ok"`, Vorhandensein von `naechste`, Skill-Freischaltung, Platz (größerer Radius `r`, ignoriert den Ort selbst), Kompatibilität aller angeschlossenen Leitungen mit dem neuen `lv` sowie Geld. Liefert `""` oder einen Textschlüssel (`TEXTSCHLUESSEL.md`).
- `baue_aus` setzt `o["st"] = "umbau"` (während des Umbaus liefert die Anlage keinen Strom) und legt ein Projekt `{"t": "ausbau", "id": o["id"], "ziel": ziel_k, "left": ..., "of": ..., "c": ..., "m": ...}` an. Nach Fertigstellung wechselt `o["k"] = ziel_k`, `o["alter"] = 0.0`, `o["mod"] = 0`, `o["st"] = "ok"`.

---

## 3. Zeit, Inflation und CO₂

```gdscript
Regeln.co2_preis(s: Dictionary) -> float
Regeln.baukosten_fuer(s: Dictionary, k: String) -> float
```
- In Regelwerk 2 steigen Baukosten (`baukosten_fuer`, Leitungsbau, Feldpreise, Reparatur, Modernisierung) und Unterhalt jährlich mit der Inflation; Kundenpreise steigen langsamer.
- `co2_preis(s)` steigt jährlich (€/t CO₂). Die CO₂-Kosten je MWh (`co2 * co2_preis`) fließen in `Regeln.kosten_je_mwh(s, o)` und die Merit-Order ein und werden im Tagesergebnis separat unter `d["co2c"]` (in Tsd. €) ausgewiesen (`d["fuels"]` enthält reine Brennstoffkosten).

---

## 4. Alterung und Modernisieren

Ortsfelder in `s["sites"][id]` (eigene Kraftwerke und Speicher):
- `o["alter"]`: `float` (effektives Alter in Monaten; startet beim alten Start-Gaskraftwerk `akw` bei `58.0`, bei Neubauten bei `0.0`)
- `o["mod"]`: `int` (Anzahl abgeschlossener Modernisierungen: `0`, `1` oder `2`)
- `o["st"]`: neben `"ok"` und `"bau"` in R2 auch `"umbau"` (Ausbau oder Modernisierung) und `"defekt"` (Altersausfall für 1 Monat, wird danach automatisch repariert mit Notfallkosten)

```gdscript
Regeln.zustand(s: Dictionary, o: Dictionary) -> Dictionary
```
Liefert:
```gdscript
{
    "alter": float,          # aktuelles Alter in Monaten
    "leben": float,          # Nennlebensdauer in Monaten
    "wert": float,           # Zustand 0.15 .. 1.00 (1.00 = neuwertig)
    "max_wert": float,       # 1.00 (0x mod), 0.92 (1x mod), 0.84 (2x mod)
    "leistung_fak": float,   # Leistungsfaktor 0.62 .. 1.00 (sinkt ab wert < 0.65)
    "unterhalt_fak": float,  # Unterhaltsfaktor 1.00 .. 2.20 (steigt ab wert < 0.70)
    "ausfall_risiko": float, # monatliche Ausfallwahrscheinlichkeit 0.0 .. 0.45 (ab wert < 0.45)
    "mod": int,              # bisherige Modernisierungen (0..2)
}
```

```gdscript
Regeln.modernisierungskosten(s: Dictionary, o: Dictionary) -> float
Regeln.darf_modernisieren(s: Dictionary, o: Dictionary) -> String
Regeln.modernisiere(s: Dictionary, o: Dictionary) -> bool
```
- Maximal 2 Modernisierungen je Anlage (`max_wert` fällt dauerhaft auf `0.92` bzw. `0.84`).
- `modernisiere` setzt `o["st"] = "umbau"` und legt ein Projekt `{"t": "mod", ...}` an. Nach Abschluss: `o["mod"] += 1`, `o["alter"] = 0.0`, `o["st"] = "ok"`.

---

## 5. Entwicklung (Skilltree)

```gdscript
Regeln.entwicklung() -> Array
Regeln.firma(s: Dictionary = {}) -> Dictionary
Regeln.meilensteine(s: Dictionary = {}) -> Array
```
- `Regeln.entwicklung()` liefert alle **58 Fähigkeiten** als Array von Dictionaries:
  ```gdscript
  {
      "id": String,
      "n": String,          # Name
      "d": String,          # Kurzbeschreibung
      "abt": String,        # "Bau" | "Netz" | "Erzeugung" | "Handel"
      "zweig": String,      # "Bau" | "Netz" | "Erneuerbar" | "Klassisch" | "Handel"
      "c": int,             # Kosten in Punkten (Kompatibilität)
      "kosten": int,        # Kosten in Punkten
      "eltern": Array,      # vorausgesetzte Skill-IDs (alle müssen gelernt sein)
      "bedingung": Dictionary, # {} oder {"art": "sturm_erlebt"|"alter_ort"|"co2_hoch"|"mw"|"feld_typ", "v": ...}
      "symbol": String,     # Symbolschlüssel
      "x": float,           # Spaltenposition im Zweig
      "y": float,           # Tiefenstufe im Zweig (0 = Wurzel)
  }
  ```
- `Regeln.firma(s)` liefert bei `s["regelwerk"] == 2` den 44er-Baum gruppiert nach `abt` (ohne `s` oder bei R1 den 16er-Katalog).
- `Regeln.meilensteine(s)` liefert bei R2 die **27 Meilensteine** (u. a. `ausbau1`, `mod1`, `bat1`, `mw40`, `gruen50`, `off1`, `hv_leitung`, `mw90`, `ruhe24`, `mw180`).
- `Regeln.darf_lernen(s, k)` und `Regeln.lerne(s, k)` prüfen automatisch `eltern`, `bedingung` und Punkte.
- Die Fähigkeit `investoren` schaltet in R2 Anfragen privater Wind- und Solarparks (`pw`, `ps`) frei.

---

## 6. Finanzierung, Bonität und Sondertilgung

```gdscript
Regeln.finanzierungsarten() -> Array
```
Liefert die 4 Finanzierungsarten (`"bank"`, `"projekt"`, `"anleihe"`, `"foerderung"`) mit `id`, `n`, `d`, `laufzeit`, `basis_zins`, `endfaellig`, `braucht_ziel`.

```gdscript
Regeln.bonitaet(s: Dictionary) -> Dictionary
```
Liefert:
```gdscript
{
    "note": String,         # "A" | "B" | "C" | "D" | "E"
    "punkte": int,          # 0 .. 100
    "zins_aufschlag": float,# -0.015 (A) bis +0.080 (E)
    "schulden": float,      # aktuelle Restschuld in Tsd. €
    "quote": float,         # Verschuldungsgrad (schulden / eigen_basis)
}
```

```gdscript
Regeln.kredit_angebot(s: Dictionary, art: String, ziel_id: String = "") -> Dictionary
Regeln.darf_kredit(s: Dictionary, art: String, ziel_id: String = "") -> String
Regeln.kredit_aufnehmen(s: Dictionary, art: String, ziel_id: String = "") -> bool
Regeln.darf_sondertilgung(s: Dictionary, idx: int, betrag: float = -1.0) -> String
Regeln.sondertilgung(s: Dictionary, idx: int, betrag: float = -1.0) -> bool
```
- `kredit_angebot` liefert `{"art", "betrag", "rest", "zuschuss", "zins", "laufzeit", "rate", "endfaellig", "ziel"}`.
- Bei `"projekt"` und `"foerderung"` haftet das verpfändete Kraftwerk (`ziel_id`): Wird es abgerissen (`reisse_ab`), wird die offene Restschuld sofort aus der Kasse abgelöst.
- Bei `"anleihe"` werden laufend nur Zinsen gezahlt, im letzten Monat wird der Nennbetrag fällig; Sondertilgung kostet 2 % Vorfälligkeitsgebühr.
- `sondertilgung(s, idx, betrag)`: `betrag <= 0.0` (Standard `-1.0`) tilgt die gesamte Restschuld.
- Einträge in `s["loans"]` tragen in R2: `{"id", "art", "c", "n", "rest", "zins", "endfaellig", "ziel", "start", "zuschuss"}`.

---

## 7. Preise, Verlauf und Ertrag

### Erweiterter Monatsverlauf `s["hist"]`

Jeder Monatseintrag in `s["hist"]` enthält in R2 zusätzlich zu den R1-Feldern (`m`, `cash`, `pf`, `mw`, `U`, `g`):
```gdscript
{
    "einnahmen": {"strom": float, "export": float},
    "ausgaben": {
        "brennstoff": float, "co2": float, "import": float, "ppa": float,
        "ausfall": float, "verlust": float, "unterhalt": float,
        "zinsen": float, "tilgung": float, "steuer": float,
    },
    "preise": {
        "kunde_avg": float,   # €/MWh
        "einkauf_avg": float, # €/MWh
        "verkauf_avg": float, # €/MWh
        "eigen_avg": float,   # €/MWh
        "gas": int,           # €/MWh
        "kohle": int,         # €/MWh
        "co2": float,         # €/t
    },
    "bedarf_max": float,      # MW
    "reserve": float,         # MW (sicher - bedarf_max)
}
```

### Ertrag je Ort oder Kraftwerk

```gdscript
Regeln.ertrag(s: Dictionary, o: Dictionary, d: Dictionary = {}) -> Dictionary
```
Übergibt die Oberfläche ein bereits berechnetes Tagesergebnis `d = Regeln.heute(s)`, spart das eine doppelte Netzrechnung.
- **Kunde (`art == "kunde"`):** `id`, `art`, `einnahmen`, `ausgaben`, `unterhalt`, `ausfall`, `netto`, `mwh_monat`, `auslastung`.
- **Erzeuger (`art == "erzeuger"`):** `id`, `art`, `einnahmen`, `ausgaben`, `brennstoff`, `ppa`, `co2`, `unterhalt`, `netto`, `mwh_monat`, `kosten_je_mwh`, `auslastung`, `zustand`, `ersparnis_mod`, `empfehlung` (`"ok"` | `"modernisieren"` | `"ersetzen"`).
- **Grenzkuppelstelle (`art == "grenze"`):** `id`, `art`, `einnahmen`, `ausgaben`, `netto`, `mwh_monat`, `auslastung`.
- **Netz/Knoten (`art == "netz"`):** `id`, `art`, `einnahmen`, `ausgaben`, `unterhalt`, `netto`, `auslastung`.

---

## 8. Sturmvorsorge

```gdscript
Regeln.sturm_vorlauf(s: Dictionary) -> Dictionary
```
Liefert `{"aktiv": bool, "monate": int, "sturm_jetzt": bool, "bereitschaft": int, "kosten_je_trupp": float}`. `aktiv` ist ab 2 Monaten vor dem Herbststurm (`monate <= 2`) wahr, sobald mindestens 2 Leitungen stehen. In `monat_weiter` erscheint bei `m % 12 == 5` das Ereignis `{"t": "warn"}` und bei `m % 12 == 6` zusätzlich `{"t": "warn_nah"}`.

```gdscript
Regeln.gefaehrdet(s: Dictionary) -> Array
```
Liefert alle betriebsbereiten Leitungen sortiert nach absteigendem Risiko:
```gdscript
{"id": int, "a": String, "b": String, "v": int, "d": float, "risiko": float, "verstaerkt": bool, "kosten_verstaerken": float}
```

```gdscript
Regeln.verstaerken_kosten(s: Dictionary, l: Dictionary) -> float
Regeln.darf_verstaerken(s: Dictionary, l: Dictionary) -> String
Regeln.verstaerke_leitung(s: Dictionary, l: Dictionary) -> bool
Regeln.sturm_bereitschaft(s: Dictionary, anzahl: int) -> bool
```
- `verstaerke_leitung` setzt dauerhaft `l["verstaerkt"] = 1` (−75 % Sturmrisiko; mit Skill `verstaerkung` zusätzlich +15 % Leitungskapazität).
- `sturm_bereitschaft` reserviert `0..bautrupps(s)` Trupps für den kommenden Sturm (`40 Tsd. €/Monat` je Trupp beim Auslösen des Sturms). Jeder reservierte Trupp fängt im Sturm einen Treffer sofort ab (nur 1 Stunde Ausfall statt 8, Leitung bleibt `"ok"`; in `s["hit"]` stehen `"ids"` für umgestürzte und `"sofort"` für abgefangene Leitungen).

---

## 9. Eigene Ideen (einzeln schaltbar in `spiel/daten/ideen.json`)

```gdscript
Regeln.idee_aktiv(name: String) -> bool
Regeln.wetterbericht(s: Dictionary) -> Array
Regeln.grosskunden_angebote(s: Dictionary) -> Array
Regeln.darf_grosskunden_vertrag(s: Dictionary, id: String) -> String
Regeln.schliesse_grosskunden_vertrag(s: Dictionary, id: String) -> bool
Regeln.buergermeister_wunsch(s: Dictionary) -> Dictionary
```
- **`wetterbericht`:** 3-Monats-Vorhersage (`m`, `monat`, `jahreszeit`, `wind_mittel`, `wind_tendenz`, `sonne`, `sonne_tendenz`, `hinweis`: `""|"sturm"|"flaute"|"hitze"`, `sicherheit`: `0.90/0.72/0.55`). Verändert `s["rs"]` nicht.
- **`grosskunden_vertraege`:** 12-Monats-Lieferverträge für angeschlossene Kunden ab 4 MW (`+12 %` Kundenpreis, dafür `2×` Ausfallstrafe bei Unterversorgung). Gespeichert unter `s["gvertraege"][id]`.
- **`buergermeister_wuensche`:** Jährliche Stadtwünsche (`ohne_ausfall`, `gruen_anteil`, `leitung_sturm`) mit Prämie (450–600 Tsd. €) bei Erfüllung und ohne Strafe bei Ignorieren. Ereignisse `{"t": "wunsch_neu", ...}` und `{"t": "wunsch_erfuellt", ...}`.

---

## 10. Runde 3: Leitungsführung, Sofort-Reparatur & Anzeige-Daten

### Leitungsführung und Sturm-Reparatur (Abschnitt 1)
- `Regeln.darf_reparieren(s, l) -> String` & `Regeln.repariere(s, l) -> bool`: gelten jetzt auch sofort im Sturmmonat für Leitungen in `s["hit"]["ids"]` (Reparatur startet sofort und stellt die Leitung zum nächsten Monatswechsel wieder her).
- `Regeln.darf_leitung(s, a, b, wunsch := -1) -> String`: meldet `"grund.leitung_umgestuerzt"` (und `plane_leitung` liefert `"umgestuerzt_id"`), wenn zwischen `a` und `b` eine umgestürzte Leitung liegt.
- `plane_leitung` / `baue_leitung` (nur R2): berechnet bei Hindernissen Knickpunkte `l["weg"] = [[x, z], ...]` (höchstens 3 Knicke) und zählt die echte Streckenlänge mit. Alte Leitungen ohne `weg` bleiben gerade.
- `darf_bauen` (nur R2): blockiert eigene Bauten und neue Anfragen auf/unter bestehenden Leitungen mit `"grund.auf_leitung"`.

### Anzeige-Daten (Abschnitt 7)
```gdscript
Regeln.lage_jetzt(s: Dictionary, h: float) -> Dictionary
# {"bedarf": float, "geliefert": float, "fehlt": float, "quellen": Dictionary}

Regeln.lage_schlimmste(s: Dictionary) -> Dictionary
# {"monat": int, "stunde": int, "gesichert": float, "bedarf": float, "uebrig": float, "quellen": Dictionary}

Regeln.stromhandel(s: Dictionary) -> Dictionary
# {"angeschlossen": bool, "grenze_mw": float, "import_mwh": float, "export_mwh": float, "kosten": float, "erloes": float}

Regeln.rohstoffe(s: Dictionary) -> Dictionary
# je Rohstoff ("braunkohle", "steinkohle", "gas", "oel"):
# {"foerderung", "verbrauch", "vorrat", "reicht_monate", "preis", "einkauf", "verkauf", "verkaufspreis", "regel"}

Regeln.setze_rohstoffhandel(s: Dictionary, rohstoff: String, regel: String) -> bool
# regel: "nichts" | "ueberschuss" | "alles"
```
`lage_jetzt` und `lage_schlimmste` nutzen einen Zustands-Zwischenspeicher (< 0,1 ms je Aufruf bei unverändertem Stand).

---

## 11. Runde 3: Rohstoffe, Umwelt & Baufirmen

### Rohstoffe & neue Bauwerke (Abschnitt 4)
```gdscript
RegelnLand.vorkommen(x: float, z: float) -> Dictionary
Regeln.vorkommen(x: float, z: float) -> Dictionary
# {"braunkohle": 0..1, "steinkohle": 0..1, "gas": 0..1, "oel": 0..1, "waerme": 0..1}
```
- Vorkommen liegen fest je Karte in `spiel/regeln/vorkommen_<id>.json` (für `buchtal`: Braunkohle im Kesselrevier, Steinkohle in Kesselrevier & Hochtal, Gas in Altdorf/Kesselrevier/Bucht, Öl an Küste/Bucht, Erdwärme im Hochtal).
- Neue Bauwerke (R2, Freischaltung über den 58-Knoten-Baum):
  - Kraftwerke: `bio` / `bio_m` (erneuerbar, sicher, +15 % Leistung nahe Dorf), `geo` / `geo_g` (auf `waerme`, sicher, erneuerbar), `oel` / `oel_g` (günstig im Bau, teuer & schmutzig im Betrieb).
  - Speicher: `psw` (Pumpspeicher, nur im Hochtal `t == "G"`, großer Speicher).
  - Rohstoffe: `tagebau` (`braunkohle`), `bergwerk` (`steinkohle`), `gasfeld` (`gas`), `bohrinsel` (Meer, `gas`/`oel`), `kohlehafen` (Küste: −15 % Einkauf, 0,78× Export bis 18.000 MWh/Monat), `lager_k` (Kohlelager), `lager_g` (Gasspeicher).
- Reihenfolge im Monat: eigene Förderung → Vorrat → Einkauf; Überschuss füllt erst Lager und wird nach Regel (`"nichts"`, `"ueberschuss"`, `"alles"`) verkauft. Verkaufspreis liegt immer strikt unter dem Einkaufspreis (kein Arbitrage-Gewinn).
- Entfernung zwischen Förderung/Hafen und Kraftwerk kostet Transport (`min(12, dist * 0,14)` €/MWh). Förderung im 20-km-Umkreis um Dörfer/Kleinstädte senkt deren Zufriedenheit (−5 %) und belastet Luftqualität.
- Monatsverlauf `s["hist"]` ergänzt `einnahmen.rohstoffe`, `ausgaben.transport` und `rohstoffe`.

### Umwelt & Szenarien (Abschnitt 5)
```gdscript
Regeln.umwelt(s: Dictionary) -> Dictionary
# {"co2_monat": float, "co2_je_mwh": float, "anteil_erneuerbar": float, "luft": float,
#  "grenzwert": float, "ziel": float, "strafe": float, "ansehen": float}

Regeln.szenarien() -> Array
# Daten aus spiel/regeln/szenarien.json (nur_erneuerbar, klimaziel_200, energieautark)
```
- CO₂-Grenzwerte (t/MWh): Entspannt `0,0` (kein Grenzwert), Normal `0,68 → 0,36` über 8 Jahre, Hart `0,48 → 0,22`.
- Überschreitung kostet eine monatliche Umweltabgabe (`ausgaben.umwelt`, Ereignis `umwelt_strafe`) und senkt `st.ansehen` (wirkt auf Bonität und Kunden-Anschlussprämien). Verlauf steht in `s["hist"][i]["umwelt"]`.

### Baufirmen (Abschnitt 6)
```gdscript
Regeln.baufirmen(s: Dictionary) -> Array
# je Angebot: {"id", "name", "preisfaktor", "tempo", "risiko", "laufzeit", "text", "aktiv", "rest_monate", "freigeschaltet"}

Regeln.schliesse_bauvertrag(s: Dictionary, id: String) -> bool
Regeln.kuendige_bauvertrag(s: Dictionary) -> bool
```
- Vier Vertragsarten (`eigen`, `rundum` 12 Mon. Festpreis ohne eigenen Trupp, `projekt` je Bauwerk 1 Monat schneller, `billig` 0,84× mit 30 % Risiko auf Verzug oder +15 % Nachforderung). Freischaltung über `baufirmen_sk` im Zweig Bau.



