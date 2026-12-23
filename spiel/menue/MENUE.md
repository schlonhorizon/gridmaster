# Menü-Schnittstelle (`spiel/menue/`)

Dokumentation für den Bereich **Welt** zum Einbinden von Hauptmenü, Pausemenü, Spielständen und Optionen.

## Startszene & Autoloads (in `spiel/project.godot` durch Bereich Welt)
- Startszene: `run/main_scene="res://menue/hauptmenue.tscn"`
- Keine Autoloads zwingend nötig (`MenueUebergabe`, `Spielstaende`, `Optionen` und `MenueTexte` arbeiten rein statisch).
- Beim Spielstart einmalig `Optionen.lade()` und `Optionen.wende_an(get_window())` aufrufen (macht `hauptmenue.tscn` bereits automatisch).

## Start einer Partie aus dem Hauptmenü
Wenn der Spieler im Hauptmenü **Fortsetzen**, **Neues Spiel** oder **Laden** wählt, schreibt das Menü den Auftrag in `MenueUebergabe` und wechselt zu `res://welt/start.tscn`:

```gdscript
if MenueUebergabe.hat_auftrag():
    var auftrag: Dictionary = MenueUebergabe.hole_auftrag(true)
    if auftrag["art"] == "neu":
        Regeln.lade_karte(auftrag["karte"])
        var s: Dictionary = Regeln.neues_spiel(
            Time.get_unix_time_from_system(),
            int(auftrag["regelwerk"]),
            String(auftrag["schwierigkeit"])
        )
        s["firmenname"] = String(auftrag["firmenname"])
    elif auftrag["art"] == "laden":
        Regeln.lade_karte(auftrag["karte"])
        var s: Dictionary = auftrag["s"]
```

## Pausemenü im laufenden Spiel
Beim Laden einer Partie registriert die Welt ihre Callbacks bei `MenueUebergabe`:

```gdscript
MenueUebergabe.registriere_spiel(
    func() -> Dictionary:
        return {
            "karte": karte_id,
            "firmenname": s.get("firmenname", ""),
            "regelwerk": s.get("regelwerk", 2),
            "schwierigkeit": s.get("schwierigkeit", "normal"),
            "s": s,
        },
    func() -> Image:
        return get_viewport().get_texture().get_image(),
    func() -> void:
        pause_beenden()
)
```

Zum Öffnen des Pausemenüs instanziiert die Welt `res://menue/pausemenue.tscn` als Kind des UI-`CanvasLayer` (oder blendet es ein). Das Pausemenü emittiert `fortgesetzt` beim Schließen, `gespeichert(slot_id)` beim Speichern, `spielstand_geladen` nach Laden und `hauptmenue_gewaehlt` beim Wechsel zurück zu `res://menue/hauptmenue.tscn`.

## Spielstände & Autosave
- `Spielstaende.schnellspeichern(daten, bild)` – legt/aktualisiert Slot `"schnell"`.
- `Spielstaende.autosave(daten, bild)` – rotiert über 3 Autosave-Plätze (`auto_1` bis `auto_3`). Abstand aus `int(Optionen.hole()["spiel"]["autosave_abstand"])` Monaten (0 = aus).
- `Spielstaende.uebernehme_altstand()` – übernimmt alte Spielstände aus `user://spielstand.json` automatisch in `user://spielstaende/alt_import.json`.

## Optionen aus der Welt lesen
- `Optionen.hole()["oberflaeche"]["animationen"]` (bool)
- `Optionen.hole()["oberflaeche"]["kamera_tempo"]` (float 0.5..2.0)
- `Optionen.hole()["oberflaeche"]["rand_scrollen"]` (bool)
- `Optionen.hole()["spiel"]["pause_bei_ereignis"]` (bool)
- `Optionen.hole()["bild"]["ssao"]` (bool) / `["qualitaet"]` (`"niedrig"`..`"ultra"`)

## Design-System & Texte
- Alle Szenen unter `spiel/menue/` verzichten vollständig auf eigene Farbwerte, Schriftgrößen und `StyleBoxFlat.new()` und nutzen `theme_type_variation` (`KnopfHaupt`, `KnopfLeise`, `Zahl`, `Beschriftung`, `Fenster`, `Zeile`). Sobald `res://ui/stil/stil.gd` vorliegt, bindet `MenueTexte.wende_stil_an()` das zentrale `Theme` automatisch ein.
- Alle sichtbaren Schlüssel liegen in `spiel/menue/menue_texte_standard.json` (`menue.*`, `opt.*`) und werden vorrangig aus `spiel/daten/texte.json` gelesen.
