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

### Baufirmen (Abschnitt 6 & Runde 4)
```gdscript
Regeln.baufirmen(s: Dictionary) -> Array
# je Angebot: {"id", "name", "firma", "wappen", "spezialgebiet", "staerken": [], "schwaechen": [], "ruf",
#              "auftraege", "rabatt", "preisfaktor", "tempo", "risiko", "laufzeit", "text", "aktiv", "rest_monate", "freigeschaltet"}

Regeln.schliesse_bauvertrag(s: Dictionary, id: String) -> bool
Regeln.kuendige_bauvertrag(s: Dictionary) -> bool
```
- Fünf Einträge (`eigen` + 4 erfundene Firmen `firma_1` **Kempfer & Söhne Netzbau** früh ohne Skill verfügbar, `firma_2`/`rundum` **Hagenberg Kraftwerksbau**, `firma_3`/`projekt` **Briesental Wind & Solar** lehnt Gas/Kohle/Öl ab, `firma_4`/`billig` **Billig-Bau Zwickler**). Ruf (`0–100`) steigt bei pünktlichen Baustellen und sinkt bei Verzug/Nachforderung; Stammkunden-Rabatt (−5 % ab 3, −10 % ab 8 Aufträgen).

---

## 12. Runde 4: Übersicht, Aufträge, Ökostrom, Abzweige & Projektkredit

### Geldlage, GuV, Vermögen & Spannweite (`finanzlage.gd`, `bilanz.gd`)
```gdscript
Regeln.geld_lage(s: Dictionary) -> Dictionary
# {"erwartet": float, "schnitt_12": float, "letzter": float, "gruende": [{"schluessel": String, "betrag": float}]}

Regeln.guv(s: Dictionary, monate: int = 1) -> Dictionary
# {"einnahmen": [{"schluessel": String, "betrag": float}], "ausgaben": [...], "ergebnis": float}

Regeln.vermoegen(s: Dictionary) -> Dictionary
# {"anlagen": float, "kasse": float, "schulden": float, "eigenkapital": float}

Regeln.spannweite(s: Dictionary) -> Dictionary
# {"erzeugung": {"sicher": float, "schnitt": float, "hoechst": float},
#  "verbrauch": {"mindest": float, "schnitt": float, "hoechst": float},
#  "orte": [{"id": String, "art": String, "mindest": float, "schnitt": float, "hoechst": float}]}
```
- Monatsrechnung in R2 nutzt `RegelnFinanzlage.monatsmix`: Mehr-Tages-Durchschnitt (Flau / Normal / Windig + gezeigter Tag) und weichen saisonalen Jahresverlauf; ein Sturm zählt exakt 1/30 Monat statt 30 Tage.

### Einheitliche Aufträge (`auftraege.gd`)
```gdscript
Regeln.auftraege(s: Dictionary) -> Array[Dictionary]
# je Auftrag: {"id", "art", "ort", "k", "name", "status", "fortschritt", "ziel", "bis", "belohnung", "folge"}
# art: "anschluss" | "bauplatz" | "wunsch" · status: "neu" | "laeuft" | "geschafft" | "verpasst"

Regeln.nimm_an(s: Dictionary, id: String) -> bool
Regeln.lehne_ab(s: Dictionary, id: String) -> bool
```

### Ökostrom über Herkunftsnachweise (`oekostrom.gd`)
```gdscript
Regeln.setze_tarif(s: Dictionary, ort_id: String, tarif: String) -> bool  # "normal" | "gruen", Feld o["tarif"]
Regeln.gruenstrom(s: Dictionary) -> Dictionary
# {"erzeugt": float, "vergeben": float, "uebrig": float, "orte": {id: {"anteil", "bekommt", "braucht", "tarif"}}}
```
- Jede erneuerbare MWh zählt nur einmal: `"gruen"`-Orte werden vorrangig bedient (+8 % Tarifaufschlag bei ≥ 95 % Deckung, bei Unterdeckung kein Aufschlag, −5 % Zufriedenheit und −2 Ansehen/Monat), der Rest geht anteilig an `"normal"`-Orte.

### Leitungen abzweigen, Knoten umwandeln & immer abreißen (`abzweig.gd`, `bauen.gd`)
```gdscript
Regeln.plane_abzweig(s: Dictionary, leitung_id: int, x: float, z: float, nach: String) -> Dictionary
Regeln.baue_abzweig(s: Dictionary, leitung_id: int, x: float, z: float, nach: String) -> Dictionary
Regeln.darf_umwandeln(s: Dictionary, ort_id: String, ziel: String) -> String
Regeln.wandle_um(s: Dictionary, ort_id: String, ziel: String) -> bool
```
- Teilt die bestehende Leitung an einem kompakten Knoten `abzw` (an die Leitungsspannung `o["v"]` gebunden); Umwandlung `abzw → sp/uw/uw3`, `sp → uw/uw3`, `uw → uw3` behält alle angeschlossenen Leitungen.
- Abreißen (`reisse_ab`, `nimm_zurueck`) geht in R2 immer: im selben Monat 100 % Erstattung, danach anteilig nach verbleibender Bauzeit.

### Echter Projektkredit beim Kraftwerksbau (`finanz.gd`, `bauen.gd`)
```gdscript
Regeln.projektangebot(s: Dictionary, k: String, x: float, z: float) -> Dictionary
# {"moeglich", "grund", "eigenanteil", "betrag", "zins", "laufzeit", "rate", "ertrag", "deckung", "gebuehr"}

Regeln.baue(s: Dictionary, k: String, x: float, z: float, opt: Dictionary = {}) -> Dictionary
# opt: {"bezahlen": "kasse" | "projekt"}
```
- Eigenanteil 25–35 % zzgl. 2 % Abschlussgebühr, 60 Monate Laufzeit, +1 Monat Bauzeit, DSCR ≥ 1,30 (Wasser & Gas mit Vertrag erhalten höheren Beleihungsauslauf als Wind/Solar ohne Vertrag).
- Non-Recourse: Trägt sich das Kraftwerk 6 Monate lang nicht, verwertet die Bank die Anlage (`projekt_verwertet`) ohne Belastung der Firmenkasse. Alte Projektkredite ohne `projekt_neu` laufen nach alten Regeln weiter.

### Ruhigerer Anfang, Fähigkeits-Erklärungen & kartenabhängige Meilensteine
- Erstes Jahr (`m < 12`) in R2 auf dem Startfeld (`grund.feld_erstes_jahr|<monate>`), danach Feldkauf-Abstand (`grund.feld_abstand|<monate>`).
- Alle 58 Fähigkeiten in `Regeln.entwicklung()` enthalten ein zusätzliches Feld `wirkung` (zweiter einfacher Erklärsatz, auch in `TEXTSCHLUESSEL.md`).
- `Regeln.meilensteine(s)` filtert Meilensteine nach `min_felder <= feld_anzahl` (unerreichbare `f7`/`f12` erscheinen auf 5-Felder-Karten wie `buchtal` nicht).

---

## 13. Runde 5: Import von Anfang an, Stromdaten, Notfälle, Einführung & Ereignisinfo

### Netzanschluss, Importverträge & Abregelung (`handel.gd`)
```gdscript
Regeln.netzanschluss(s: Dictionary) -> Dictionary
# {"import_max", "export_max", "wege": [{"id", "name", "import", "export"}],
#  "ausbau": {"moeglich", "grund", "kosten", "import", "export", "ort_id", "ziel"}}

Regeln.importvertraege(s: Dictionary) -> Array[Dictionary]
# je Angebot: {"id", "name", "mw", "preis", "grundgebuehr", "laufzeit", "text", "aktiv", "rest_monate", "freigeschaltet"}

Regeln.schliesse_importvertrag(s: Dictionary, id: String) -> bool
Regeln.setze_abregelung(s: Dictionary, ort_id: String, rang: String) -> bool  # "zuerst" | "normal" | "zuletzt", Feld o["abregeln"]
```
- Jedes neue R2-Spiel und jeder geladene alte R2-Spielstand erhält automatisch am Rand des Startfelds einen kleinen Netzanschluss `netz_start` (`k: "netz"`, 4 MW Import / 5 MW Export, 20 kV) am Startkraftwerk (`spiel/daten/karten/` bleibt unverändert). Ausbaustufen: `netz` (4/5 MW) → `netz_m` (8/10 MW, 20/110 kV) → `netz_g` (14/18 MW, 20/110 kV); während eines Umbaus bleibt der bestehende Netzanschluss weiter betriebsbereit.
- R2-Handelspreise: Import (~190–280 €/MWh) liegt stets über eigenen Kraftwerken, Export (~38–70 €/MWh) stets deutlich unter dem Import- und Kundenpreis (kein Arbitrage). Drei zwölfmonatige Importverträge (`verbund_klein` 3 MW @ 165 €/MWh, `landesnetz_mittel` 6 MW @ 155 €/MWh ab `boerse`, `winter_reserve` 10 MW @ 175 €/MWh ab `vertrag`) mit monatlicher Grundgebühr in `fixkosten` und Ereignis `importvertrag_ende`.
- Merit-Order in R2: Wind/Solar → günstigstes eigenes Kraftwerk → Speicher → Import; Überschuss: Speicher laden → Export → Abregeln (steuerbar je Kraftwerk über `setze_abregelung`).

### Zahlen für die Anzeige & Ertrags-Doppelzählung (`stromdaten.gd`, `r2.gd`, `finanzlage.gd`)
```gdscript
Regeln.netze(s: Dictionary) -> Array[Dictionary]
# [{"id": int, "orte": Array[String], "kunden": int, "spitze_mw": float}]

Regeln.strom_jetzt(s: Dictionary, h: float, netz_id: int = -1) -> Dictionary
# {"quellen": [{"art", "mw", "orte": [{"id", "mw", "hoechst"}]}], "abnehmer": [{"gruppe", "mw", "orte"}],
#  "import", "export", "laden", "fehlt", "abgeregelt", "preis_import", "preis_export"}

Regeln.typtage(s: Dictionary, mit: Dictionary = {}, netz_id: int = -1) -> Dictionary
# {"soa"|"sow"|"soh"|"wia"|"wiw"|"wic": {"status", "last", "quellen", "import", "export", "laden", "abgeregelt", "fehlt"}}

Regeln.reserve(s: Dictionary, mit: Dictionary = {}, netz_id: int = -1) -> Dictionary
# {"eigen", "import_max", "import_ankommend", "export_max", "verbrauch_max", "reserve"}

Regeln.anschlussvorschau(s: Dictionary, ort_id: String, netz_id: int = -1) -> Dictionary
# {"reserve": [vorher, nachher], "import_mwh": [v, n], "ohne_strom": [stunden], "ergebnis": [v, n], "kosten"}

Regeln.aussenhandel(s: Dictionary, netz_id: int = -1) -> Array[Dictionary]
# je Jahr: {"jahr", "import_mwh", "export_mwh", "kosten", "erloes"}

Regeln.ortsdaten(s: Dictionary, ort_id: String, h: float = 12.0) -> Dictionary
# einheitlich {"groesse", "groesse_art", "kurve", "jetzt", "spitze", "spitze_stunde", "mwh_monat"},
# Kunden zusaetzlich {"preis", "zahlt"}, Kraftwerke {"hoechst", "kosten_mwh": {"brennstoff", "co2", "betrieb", "summe"}}
```
- Alle Anzeige-Funktionen rechnen getrennte Stromnetze auf Wunsch einzeln (`netz_id`), berücksichtigen echte Leitungs- und Trafo-Engpässe und werten Speicher bei „bei jedem Wetter“ (`reserve`) nur mit der über den 5-stündigen Winterabend haltbaren Leistung.
- `Regeln.strom_jetzt` hält zu jeder Stunde exakt `Summe(quellen) + fehlt == Summe(abnehmer)`.
- **Keine Doppelzählung in `Regeln.ertrag(s, o)`:** Kraftwerke weisen 0 € Einnahmen aus (`netto = -ausgaben`), Kunden tragen ihre echten Einnahmen, Grenzpunkte teilen den Außenhandel. Über das gesamte Netz gilt `Summe(ertrag aller Orte) + firmenkosten_netto == Monatsergebnis`.

### Stromausfall ist ein Notfall (`notfall.gd`)
```gdscript
Regeln.notfall_pruefen(s: Dictionary) -> Variant   # null oder s["notfall"] = {ursache, fehlt_mw, fehlt_mwh, von, bis, orte, ...}
Regeln.notfall_optionen(s: Dictionary) -> Dictionary
# {"aktiv", "notfall", "notstrom": {"moeglich", "grund", "max_mw", "kosten", "preis_mwh"},
#  "abschalten": {"benoetigt_mw", "orte": [{"id", "name", "mw", "entschaedigung", "ausfaelle_bisher", "kuendigt_bei"}]}}

Regeln.notfall_entscheide(s: Dictionary, wahl: String, orte: Array = []) -> bool  # wahl: "notstrom" | "abschalten"
```
- Löst in R2 erst bei `≥ max(0,2 MW, 3 % Netzspitze)` für mindestens 1 volle Stunde aus (nie während aktiver Einführung `tut > 0`), einmal je Notfall/Monat.
- `"notstrom"` ist sofort verfügbar, sehr teuer und auf `5–28 MW` (Hart `0,8×`) begrenzt. `"abschalten"` verlangt Kundenauswahl in Höhe von `benoetigt_mw`, kostet 2,5× Strompreis Entschädigung und Ansehen; wiederholte Ausfälle führen zur Kündigung (`Entspannt: 4`, `Normal: 3`, `Hart: 2`; nach 12 ausfallfreien Monaten erholt sich `ausfaelle` um 1). Auf **Hart** warnt der 3. Ausfall-Notfall (`lizenz_warnung`) und der 5. führt zum **Lizenzverlust** (`over = 1`, `over_grund = "lizenz_verlust"`).

### Geskripteter Anfang, ruhigeres Tempo, Ereignisinfo & P90-Projektkredit
- **Anfang in Jahr 1:** Altdorf → Mühlbach + Sägewerk (Import springt ein) → erster Windpark (Import sinkt) → einmalige Einführungs-Flaute in Monat 8–10 (Import steigt wieder; kleiner Speicher `bat` in R2 ohne Skill sofort baubar als echte Wahl neben `gas`) → frühes Umspannwerk (`uw`) gegen 20-kV-Engpass → erster Winter & genau 1 Anfrage (`nq = 11`). Keine zufälligen Defekte, Stürme oder Hitzewellen in Jahr 1.
- **Weniger auf einmal:** Höchstens 1 offene Bauplatz-Anfrage gleichzeitig, mindestens 8–9 Monate Abstand; `ANFRAGEN_VORLAGEN_R2` liefert ≥ 12 erfundene Namen je Art ohne „Name 2“-Kopien sowie ein eigenes `modell`-Feld (`molkerei`, `baeckerei`, `tischlerei`, `papier`, `moebel`, `fahrrad` …); höchstens 1 Altersdefekt je Monat und keiner im Sturmschadensmonat.
- **`Regeln.ereignisinfo(s: Dictionary, id: String) -> Dictionary`:** Liefert für `"krise"`, `"hitze"`, `"kaelte"`, `"sturm"` und `"flaute"` die echte monatliche Auswirkung auf das Netz dieses Spielers (`{wirkung_monat, dauer, ursachen, massnahmen}`).
- **P90-Projektkredit (`projektkredit_p90` in `spiel/daten/ideen.json`, abschaltbar):** Bemisst Wind- und Solar-Projektkredite über den P90-Ertrag (`ertrag_schwach`) und gibt zusätzlich `ertrag_normal`, `ertrag_schwach` und `p90_aktiv` zurück.

---

## 14. Runde 6: Größere Karte, Flächenparks, Vorsorge, Laufzeiten, Netzansichten, Planung & Gruppen

### Größere Karte (`buchtal2.json`, `nordland.json`) & Wasserstellen
- Neue Standardkarte für Regelwerk 2 ist `spiel/daten/karten/buchtal2.json` (im Spiel „Buchtal“, `R = 50`, Faktor `1,5625` auf Orte, Fluss und `spiel/regeln/vorkommen_buchtal2.json`). `nordland.json` ist analog auf `R = 50` angepasst; `buchtal.json` bleibt unverändert für Regelwerk 1.
- R2-Spannungen (`Regeln.spannungen(s)`): Reichweiten **32 / 100 / 235 km**, Baukosten, Verluste und Leitungsunterhalt je km durch `1,5625` geteilt; Bauzeit-Nenner mit `1,5625` skaliert.
- Spielstand-Version in `spiel/menue/spielstaende.gd` ist **`VERSION = 3`** (ältere Stände zeigen „Aus einer älteren Version“ und lassen sich nur löschen).
- Feste Wasserstellen im Bergfluss (`"wasserstellen": [{id, x, z, winkel, groesse}]`):
```gdscript
Regeln.wasserstellen(s: Dictionary) -> Array
# [{id, x, z, winkel, groesse, frei, hoechst_mw, kosten}]
```
  Wasserkraft ist nur an diesen Stellen baubar (sonst überall einheitlich `grund.nur_wasserstelle`), `baue(s, "wasser", x, z)` rastet ein und übernimmt die `groesse` der Stelle (`wasser` / `wasser_m` / `wasser_g`).

### Flächenparks & Tagebau als Fläche (`parks.gd`)
Ersetzen `wind`, `solar`, `off` (und ihre `_m`/`_g`-Stufen) im R2-Baumenü (`Regeln.bauarten(s)`). Park-Orte tragen `k = "windpark" | "solarpark" | "seepark" | "tagebau"` und `{zellen: [{id, x, z, st, alter, guete}], anschluss: {x, z}}` mit `st = "frei" | "bau" | "ok" | "leer"`.
```gdscript
Regeln.parkzellen(s: Dictionary, k: String, x: float, z: float, umkreis: float) -> Array
# Sechseck-Raster (Radius 2,5 km): [{id, x, z, frei, grund, guete}]

Regeln.park_vorschau(s: Dictionary, k: String, ids: Array) -> Dictionary
# {grund, pacht_monat, hoechst_mw, anlagen_max, mwh_jahr, kosten_je_anlage}

Regeln.lege_park_an(s: Dictionary, k: String, ids: Array) -> Dictionary
Regeln.erweitere_park(s: Dictionary, ort_id: String, ids: Array) -> String
Regeln.baue_anlagen(s: Dictionary, ort_id: String, anzahl: int) -> String
```
- Zellen müssen zusammenhängen; fremde Leitungen dürfen über Parkflächen laufen.
- Entwicklungsstufen `_m`/`_g` steigern Anlagenleistung und maximale Zellenzahl; Modernisieren erneuert den Park als Ganzes inkl. Repowering auf aktuelle Anlagenleistung.
- `tagebau` gräbt Zelle für Zelle ab; erschöpfte Zellen bleiben als `"leer"` (Loch) zurück und der Bagger rückt automatisch weiter.

### Vorsorge, dauerhafter Mangel, Abschaltvertrag & seltenere Stürme (`notfall.gd`, `ablauf.gd`)
```gdscript
Regeln.setze_vorsorge(s: Dictionary, werte: Dictionary) -> Dictionary
# s["vorsorge"] = {"notstrom": bool, "grenze": float, "reihenfolge": Array[String]}

Regeln.mangel(s: Dictionary) -> Array
# [{ort, seit, ursache, leitung, folge, naechste_folge, in_monaten}]

Regeln.abschaltvertrag(s: Dictionary, ort_id: String, an: bool) -> bool   # Feld o["abschaltbar"]
```
- Nach hinterlegter Vorsorge (abschaltbar über `ideen.json` `vorsorge`) wird ohne Rückfrage gehandelt; das Notfallfenster erscheint nur beim ersten Mal, wenn die Grenze nicht reicht oder ein Kunde sonst kündigt, und für dieselbe Ursache höchstens einmal im Jahr.
- Dauerhafter Mangel eskaliert nach zentralen Schwellen je Schwierigkeit (`MANGEL_SCHWELLEN`): Preisrabatt → keine neuen Anfragen → Vorwarnung (`mangel_warnung`) → Kündigung (`kunde_kuendigt`).
- `abschaltvertrag` (abschaltbar über `abschaltvertrag`): Betriebe ≥ 4 MW zahlen 12 % weniger Strompreis und dürfen bis zu 4× im Jahr straffrei und ohne Ausfallzähler abgeschaltet werden.
- Stürme in R2 frühestens ab Jahr 3, im Schnitt alle 2–3 Jahre, höchstens 3 Leitungen (2 mit `sturm`), gewichten Alter und chronische Überlast stark; höchstens 1 großes Ereignis je Quartal.

### Laufzeiten & geplante Modernisierung (`daten.gd`, `r2.gd`, `ablauf.gd`)
- Nennlaufzeiten: Speicher 15 Jahre (180 Mon.), Wind/Solar 20 Jahre (240 Mon.), Gas/Öl/Biogas/Kohle 25 Jahre (300 Mon.), Wasser/Geothermie/Kernkraft 30 Jahre (360 Mon.); nur `alt` bleibt bei 6 Jahren (72 Mon.).
- Kein altersbedingter Ausfall vor der 24-Monats-Vorwarnung (`alter_hinweis`) und vor Ablauf der Nennlaufzeit.
```gdscript
Regeln.altern(s: Dictionary) -> Array                           # [{id, monate_rest, kosten, geplant}]
Regeln.plane_modernisierung(s: Dictionary, ort_id: String, monat: int) -> String
```

### Doppel-Stromkreis, Erdkabel, Entlastung, 7 Netzansichten, Planungsmodus & `strom_jetzt.moeglich` (`netzwerk.gd`)
```gdscript
Regeln.plane_leitung(s, a, b, wunsch := -1, opt := {}) -> Dictionary  # opt: {"sys": 1|2, "kabel": 0|1}
Regeln.baue_leitung(s, a, b, wunsch := -1, opt := {}) -> Dictionary
Regeln.zweites_system(s: Dictionary, l: Dictionary) -> String
Regeln.entlastung(s: Dictionary, l: Dictionary) -> Array              # max. 3: [{art, text, kosten, nachher, a, b}]
Regeln.netzansicht(s: Dictionary, art: String) -> Dictionary          # {linien, orte, felder}
Regeln.plan_vorschau(s: Dictionary) -> Dictionary                     # {kosten, monate, reserve: [v, n], grund}
Regeln.plan_starte(s: Dictionary) -> String
Regeln.plan_verwirf(s: Dictionary) -> void
```
- `l["sys"] = 2` (abschaltbar über `doppel_stromkreis`): 1,65× Baukosten, 1,55× Unterhalt, 2× Kapazität; bei Sturm fällt höchstens ein Stromkreis aus (der zweite läuft weiter).
- `l["kabel"] = 1` (abschaltbar über `erdkabel`): nur 20 kV, bis 15 km, 3× Baukosten, 0,70× Unterhalt, sturmsicher.
- `entlastung(s, l)` rechnet bis zu 3 reale Alternativen durch (u. a. `zweites_system`, `hochspannung_anbinden` für 110-kV-fähige Betriebe am überlasteten 20-kV-Ring neben 110 kV, `umspannwerk_bauen`, `parallel_leitung`, `speicher_vor_ort`).
- `netzansicht(s, art)` unterstützt alle 7 Modi `auslastung`, `winter`, `ausfall`, `fluss` (mit Vorzeichen), `bilanz`, `risiko` und `spannung`.
- Planungsmodus (`s["plan"] = {bau, abriss}`, abschaltbar über `planungsmodus`): baut mit vorhandenen Trupps; markierte alte Leitungen bleiben in Betrieb, bis alle Neubauten fertig sind, und verschwinden erst dann automatisch (`plan_abriss`).
- `Regeln.strom_jetzt(s, h, netz_id)` enthält zusätzlich `moeglich` (maximal mögliche MW aller angeschlossenen Quellen samt Import in Stunde `h`).

### Ökostrom-Grenzen, Punktetakt, Reserve-Gewinnbremse & Gruppen
```gdscript
Regeln.darf_tarif(s: Dictionary, ort_id: String, tarif: String) -> String
Regeln.setze_gruppen(s: Dictionary, liste: Array) -> Array
Regeln.gruppenbild(s: Dictionary, ids: Array, tag: String = "wib") -> Dictionary  # {last, quellen, fehlt} (je 24 Werte)
```
- `Regeln.gruenstrom(s)` liefert zusätzlich die Jahresbilanz (`erzeugt_jahr`, `vergeben_jahr`, `frei_jahr`, `frei`, `ueberbucht_jahr`); `setze_tarif` blockt Ökostrom-Zuteilung oberhalb des freien Jahres-Ökostroms (`grund.oekostrom_nicht_genug`). Nachträgliche Unterdeckung kostet Vertrauen (`st.ansehen −4..−6`) und sendet `oekostrom_knapp`.
- Entwicklungspunkte aus Meilensteinen werden in R2 über ein rollierendes 6-Monats-Fenster verteilt (**höchstens 3 Punkte in 6 Monaten**).
- Dauerhaft negative Reserve (ab Monat 12, nach 2 Übergangsmonaten, Defizit > 2,5 MW) löst eine steigende Regelenergie-Umlage (`guv.reserve`, `reserve_knapp`) aus, halbiert während aktivem Neubau regelbarer Leistung/Speicher — chronischer Reservemangel wirft keine Rekordgewinne mehr ab.
- `s["gruppen"] = [{id, name, orte: [ort_id]}]` und `gruppenbild(s, ids, tag)` rechnen einen 24-Stunden-Typtag (`soa..wic`) isoliert für die gewählte Auswahl aus Kunden, Kraftwerken, Speichern und Netzanschlüssen.

---

## 15. Runde 7: Karte Nordland (12 Gebiete), Brennstoff & Lager, R6-Restpunkte, Protokoll & Balancing

### Karte Nordland (`nordland12.json`)
- Neue große Karte `spiel/daten/karten/nordland12.json` (`R = 50`, im Menü freigeschaltet als „Nordland“): 12 zusammenhängende Gebiete (`alt`, `aue`, `marsch`, `west`, `huegel`, `hafen`, `see`, `kohle`, `stadt`, `becken`, `hoch`, `bucht`), Start identisch zu Buchtal (`alt`, `akw`, `muehl`, `saege`, `netz_start`), 4 feste Wasserstellen im Bergfluss (`hoch`).
- Vorkommen in `spiel/regeln/vorkommen_nordland12.json`: Braun- und Steinkohle im `kohle`-Revier, Gas in `marsch` und `hafen`, Öl und Gas in `bucht`, Erdwärme in `hoch`.
- Bedingungen und Preise sind so gestaffelt, dass ab Jahr 2 jederzeit mindestens zwei Nachbargebiete wählbar bleiben (`aue`/`marsch` → `huegel`/`west`/`see` → `hafen`/`kohle` → `hoch`/`bucht`/`stadt`/`becken`).

### Brennstoff & Lager (`rohstoffe.gd`, `daten.gd`)
Ersetzt den bisherigen unbegrenzten Zukauf und die landesweite Sofort-Förderung:
- **9 Lagergrößen** (3 je Brennstoff, kleine Lager `lager_g`, `lager_k`, `lager_o` ohne Fähigkeit baubar; `_m` ab `lager_sk`; `_g` ab `vertrag`/`hafenhandel`, direkt vor Ort ausbaubar):
  - Gas: `lager_g` (8.000 MWh), `lager_g_m` (24.000 MWh), `lager_g_g` (60.000 MWh)
  - Kohle (Stein- oder Braunkohle wählbar über `roh`): `lager_k` (14.000 MWh), `lager_k_m` (42.000 MWh), `lager_k_g` (100.000 MWh)
  - Öl: `lager_o` (10.000 MWh), `lager_o_m` (30.000 MWh), `lager_o_g` (75.000 MWh)
- **Reichweite & Transport:** Lager und Förderung wirken bis **60 km** (`REICHWEITE`); die Entfernung verursacht Transportkosten (`min(12, dist * 0,14)` €/MWh) statt Leitungen auf der Karte.
- **Voreinstellungen:** Ein neu gebautes Lager übernimmt automatisch freie passende Kraftwerke im 60-km-Umkreis, nutzt den Tagespreis und füllt günstig im Sommer (`ab = 4`, `bis = 9`, `ziel = 0,85`, gestreckt über die Restmonate des Fensters).
- **Saisonpreise, Direktkauf-Grenze & Lieferanten:** Gas ist im Sommer deutlich günstiger (Faktor 0,78–0,88) als im Winter (bis 1,28). Ohne Lager gilt ein begrenzter Direktkauf mit +15 % Aufschlag (`DIREKT_GRENZE_NORMAL` / `DIREKT_GRENZE_KRISE`; Altdorfs Startkraftwerk `akw` bleibt davon auch in Gaskrisen unberührt). Feste Lieferanten bieten 12-Monats-Verträge mit Preis, Mindestmenge und Zuverlässigkeit (inkl. möglichem Lieferausfall `lieferausfall` und 15 % Bereitschaftsgebühr für nicht abgerufene Vertragsmengen).
- **Knappheit & Reserve:** Bei knappem Vorrat bedient ein Lager seine Kraftwerke in der Reihenfolge von `ziele`; ein Kraftwerk ohne Brennstoff liefert 0 MW (`kraftwerk_ohne_brennstoff`). `Regeln.reserve()` zählt fossile Kraftwerke mit zugewiesenem Lager nur entsprechend dem tatsächlich vorhandenen Wintervorrat.
```gdscript
Regeln.lager(s: Dictionary, ort_id: String) -> Dictionary
Regeln.setze_lager(s: Dictionary, ort_id: String, werte: Dictionary) -> String
Regeln.lager_vorschau(s: Dictionary, k: String, x: float, z: float) -> Dictionary
Regeln.versorgung(s: Dictionary, ort_id: String) -> Dictionary
Regeln.vorrat_verlauf(s: Dictionary, ort_id: String = "", roh: String = "") -> Dictionary
Regeln.lieferanten(s: Dictionary, roh: String) -> Array
Regeln.schliesse_liefervertrag(s: Dictionary, lieferant_id: String, roh: String, menge: float) -> String
Regeln.kuendige_liefervertrag(s: Dictionary, vertrag_id: String) -> bool
```

### Offene Punkte aus Runde 6
- **Windpark-Abstand (`parks.gd`):** Windräder (`windpark`) halten mindestens eine Zelle Abstand zu Wohnorten (`grund.zu_nah_haus`).
- **Spannungstrennung in `netze()` (`stromdaten.gd`):** Orte ohne Umspannwerk zwischen 20 kV, 110 kV und 380 kV werden wie in der Netzrechnung als getrennte Teilnetze geführt.
- **Abschaltvertrag & Entlastung (`notfall.gd`, `netzwerk.gd`):** Neue Vorabprüfung `Regeln.darf_abschaltvertrag(s, ort_id) -> String`; `entlastung(s, l)` gibt bei mehreren betroffenen Betrieben alle benötigten Leitungen als `leitungen: Array` zurück.
- **Tagebau-Radius (`daten.gd`):** Kollisionsradius `r = 6,5` passend zum 3D-Modell (`pruefe_modelle.gd`: 0 Fehler).
- **Leitungs-Warnung (`ablauf.gd`):** Ereignis `leitung_knapp` ab 80 % Auslastung im Monatsschnitt der Spitzenstunde.

### Spielprotokoll, Menü & Balancing-Anpassungen
- **Lokales Spielprotokoll (`spiel/regeln/protokoll.gd`, abschaltbar über `ideen.json` `spielprotokoll`):** Schreibt nur lokal im Spielstände-Ordner (`user://spielstaende/protokolle/`) eine JSON-Datei mit Version, Karte, Schwierigkeit, Einführung An/Aus, Jahresständen, Aiden-Einblendungen und Fehlern — keine Rechnernamen, kein Netzverkehr.
- **Menü (`spiel/menue/`):** Versionsnummer `Demo 0.7` im Hauptmenü, Einführung An/Aus in „Neues Spiel“, feste Aiden-Zeilen in den Optionen (Haupt- und Pausemenü) sowie Schaltfläche zum Öffnen des Protokollordners.
- **Insolvenzgrenze, Sturmreparatur & gestaffelte Reserve-Umlage (`r2.gd`, `bauen.gd`, `ablauf.gd`):**
  - `RegelnR2.pleite_grenze(s)` skaliert den Dispo-Rahmen in R2 sanft mit dem Anlagenwert (Hart bleibt fest bei −1.500 Tsd. €; Normal −2.600 bis −7.000 Tsd. € bei 14 %; Entspannt −3.000 bis −9.000 Tsd. € bei 16 %).
  - Sturmreparaturen (`darf_reparieren`) bleiben in R2 aus dem Dispo-Rahmen bezahlbar, damit eine einzelne kaputte Leitung im Minus keine unauflösbare Abwärtsspirale auslöst.
  - Die Reserve-Umlage (`reserve_abgabe`) ist auf Normal zweistufig gestaffelt (6–16 MW mild, > 16 MW steil, Deckel 340 Tsd. €/Mon., 50 %-Baurabatt gilt auch für Brennstofflager) und auf Entspannt mild (ab 12 MW, Deckel 120 Tsd. €/Mon.).
  - Ab Jahr 13 flacht die Inflation (`_inflation_jahr`, `co2_preis`) sanft ab, damit 20-Jahres-Partien auf Nordland spielbar bleiben.

---

## 16. Runde 9: Schaden vs. Mangel, Lager & Lieferverträge, Quellen & Batterie, Kohlehafen, Abriss & Umhängen

### Schaden und Erzeugungsmangel trennen (`stromdaten.gd`)
- `Regeln.typtage(s, mit, netz_id)` und `Regeln.reserve(s, mit, netz_id)` rechnen auf dem heilen Netz (`st == "aus"` und `s.hit` gelten als repariert): eine umgestürzte Leitung lässt die Reserve nicht mehr abstürzen und färbt die sechs Typtag-Felder nicht rot. Dauerhafte Engpässe (zu kleine Leitung, voller Trafo, nie angeschlossener Kunde) zählen unverändert weiter.
- Geld, Ausfallstrafen und Notfälle bleiben unverändert auf dem echten Zustand.
```gdscript
Regeln.schaden(s: Dictionary, netz_id: int = -1) -> Dictionary
# {"mw": float, "leitungen": [{"id", "a", "b", "fertig_im"}], "orte": [ort_id], "erzeugung_mw": float}
```
- `Regeln.strom_jetzt(s, h, netz_id)` trennt `kommt_nicht_an` (Leitungsschaden) sauber von `fehlt` (echter Erzeugungsmangel) bei exakter Summen-Invariante `sum(quellen) + fehlt + kommt_nicht_an == sum(abnehmer)`.

### Brennstofflager, Notvorrat & Krisenreserve (`rohstoffe.gd`, `stromdaten.gd`, `netz.gd`)
- `reserve_faktoren(s)` und normale `typtage()`/`reserve()` rechnen immer mit Lagerbestand plus normalem Direktkauf (`DIREKT_GRENZE_NORMAL`) für alle fossilen Kraftwerke (mit und ohne Lager): ein leeres Lager verschlechtert die Reserve nie unter den Stand ohne Lager; „Vorrat fehlt“ entfällt im Normalbetrieb.
- **Krisenreserve getrennt:**
```gdscript
Regeln.krisenreserve(s: Dictionary, netz_id: int = -1) -> Dictionary
# {"reserve": float, "fehlt_mwh": float, "lager_reicht_monate": float}
```
  Rechnet den Winterabend mit `DIREKT_GRENZE_KRISE`, vorhandenem Lagerbestand (inkl. Notvorrat) und aktiven Lieferverträgen.
- **Sommerfüllung:** Ein leeres Lager füllt sich bei genug Geld in einem Sommer auf `>= 85 %` (Ziel `90 %`), auch bei großem Kraftwerk (`gas_g`) und wenn Tagespreis die einzige aktive Quelle ist (`anteil < 1.0` bremst nicht mehr).
- **Notvorrat (`fuellen.not`, Standard `0.25`, bis `0.0` einstellbar):** Bleibt im normalen Winter geschützt (Restbedarf über Direktkauf/Vertrag) und wird nur in einer Gaskrise oder bei Lieferausfall freigegeben.
- `lager()` ergänzt `direkt_aufschlag_tsd`; `lager_vorschau()` ergänzt realistisches `spart_jahr` und meldet `reicht_monate = 0.0` / `spart_jahr = 0.0`, wenn kein passendes Kraftwerk in Reichweite liegt.

### Lieferverträge (`rohstoffe.gd`)
- Ein Liefervertrag ändert Kosten und Krisensicherheit (`krisenreserve`), nie die normale `reserve()`.
- **Laufzeiten:** 1, 3 oder 5 Jahre (`3 %` bzw. `5 %` Rabatt); `lieferanten(s, roh)` ergänzt `laufzeiten: [{jahre, preis}]` sowie im Vertrag `ende_monat`, `jahre`, `verlaengern`, `zu_viel_mwh`, `zu_viel_kosten`.
- **Verlängerung & Hinweis:** `verlaengern` ist standardmäßig an; 2 Monate vor Ablauf erscheint das Ereignis `liefervertrag_bald` (`preis_alt`, `preis_neu`, `verlaengern`, `ende_monat`), bei Ablauf verlängert sich der Vertrag automatisch zum dann gültigen Preis (`liefervertrag_verlaengert`) oder läuft sauber aus (`liefervertrag_ende`).
- **Kündigung & Direktbelieferung:** `kuendige_liefervertrag` bucht `kuendigungskosten` (= 3 Monatsgebühren) ab. Ohne Lager beliefert ein Vertrag passende Kraftwerke direkt und spart den +15-%-Direktaufschlag.
- **Mengenvorschlag & Vorschau:** `vertrag_vorschau()` schlägt über `menge_rat` den ruhigen Monat (25.-Perzentil der letzten 12 Monate aus `roh_verbrauch_hist`) vor und rechnet `{kosten_jahr, tagespreis_jahr, krise_jahr, gebuehr_monat, menge_rat}` über 12 Monate durch.
```gdscript
Regeln.schliesse_liefervertrag(s, lieferant, roh, menge, jahre = 1, verlaengern = true) -> String
Regeln.setze_vertrag(s, id, werte) -> String   # {"verlaengern": bool}
Regeln.vertrag_vorschau(s, lieferant, roh, menge, jahre = 1) -> Dictionary
Regeln.kuendigungskosten(s, id) -> float
```

### Quellen verständlich & sinnvoller Batterie-Einsatz (`stromdaten.gd`, `netz.gd`)
- `strom_jetzt()` liefert je Quelle und Quellengruppe `mw` („Jetzt“), `moeglich` („Gerade möglich“), `hoechst` („Installiert“), `abgeregelt` (nur bei echter Wind-/Solar-Abregelung > 0,05 MW) und `abregeln_grund` (`"leitung"` oder `"ueberschuss"`).
- Batterien und Pumpspeicher in R2 laden nur aus Wind-/Sonnen-Überschuss (nie aus Gas) und verteilen ihre Entladung proportional über die Stunden mit der höchsten Restlast (meist 17–21 Uhr) statt einer einzelnen 16-Uhr-Spitze.

### Kohlehafen, Abriss mit Schaltpunkt, Leitungen umhängen & Protokoll (`land.gd`, `bauen.gd`, `protokoll.gd`)
- **Kohlehafen:** `ist_kueste()` verlangt echtes Meer (`_meer_hoehe < -0,85`) an der gesamten Kaikante (`+4,0`, Ecken `±3,0`, Liegeplatz `+6,5`), trockenes Land dahinter (`-3,5` / `-6,0`) und `fluss_abstand >= 7,0` (Flussufer auf Buchtal ausgeschlossen). `Regeln.kohlehafen_platz(x, z, radius = 16.0)` rastet idempotent an der nächsten Küstenstelle samt `winkel` ein; `baue()` nutzt exakt diese Stelle ohne Raster-Drift.
- **Altes Kraftwerk abreißen & Leitungen behalten:**
```gdscript
Regeln.reisse_ab(s: Dictionary, o: Dictionary, behalten: bool = false) -> void
Regeln.abriss_vorschau(s: Dictionary, ort_id: String, behalten: bool = false) -> Dictionary
# {"reserve_vor", "reserve_nach", "import_vor", "import_nach", "ohne_strom": [id], "kosten", "kann_behalten"}
```
  Hängen an einem Kraftwerk mindestens zwei Leitungen derselben Spannung, ersetzt `behalten = true` das Kraftwerk zum Preis eines Schaltpunkts (`abzw`) an derselben Stelle und erhält alle Leitungen dieser Spannung inkl. Doppelleitungen (`sys = 2`).
- **Leitungen & Netzanschluss umhängen:**
```gdscript
Regeln.plane_umhaengen(s: Dictionary, leitung_id: int, von_ort: String, zu_ort: String) -> Dictionary
# {"e", "c", "km", "v", "monate"}
Regeln.haenge_um(s: Dictionary, leitung_id: int, von_ort: String, zu_ort: String) -> String
```
  Baut die neue Leitung (gleiche `sys`/`kabel`-Eigenschaften, auch bei Sturmschaden auf der alten Leitung); die alte Leitung bleibt aktiv, bis die neue fertig ist, und bleibt bei Bauabbruch unangetastet.
- **Protokoll & Version:** `RegelnProtokoll` dedupliziert Jahreseinträge in `jahre` (kein doppeltes Jahr 4 mehr); Versionsnummer auf **Demo 0.8**.







