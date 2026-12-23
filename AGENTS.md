# Gridmaster: Regeln für alle Agenten

Aufbau- und Managementspiel über Energie-Infrastruktur in Godot. Auftraggeber ist Leon. Diese Datei gilt für Claude Code, Codex, Antigravity und jeden anderen Agenten. Sie ist die einzige Regelquelle.

## Zuerst lesen
1. Diese Datei
2. `docs/KONZEPT.md`: was das Spiel sein soll, Leons Entscheidungen
3. `docs/SCHNITTSTELLEN.md`: wie die Teile zusammenpassen
4. `docs/DESIGN.md`: Design-System, gilt für jede Oberfläche
5. `docs/FEATURES.md`: alle Wünsche mit Stand
6. Deinen aktuellen Auftrag in `docs/auftraege/` (die höchste Runde gilt)

Vorbild für Verhalten und Aussehen ist der spielbare Web-Prototyp in `referenz/web-prototyp/` (nur lesen) mit Bildern in `docs/bilder/`.

## Wem was gehört
Schreib nur in deinem Bereich. So können alle gleichzeitig arbeiten.

| Bereich | Branch | Ordner |
|---|---|---|
| Regeln und Menü | `agent/regeln` | `spiel/regeln/`, `spiel/menue/`, `spiel/tests/`, `tools/`, `.github/`, `spiel/export_presets.cfg`, `docs/status/regeln.md`, `docs/status/balancing.md` |
| Welt und Oberfläche | `agent/welt` | `spiel/welt/`, `spiel/ui/`, `spiel/daten/texte.json`, `spiel/project.godot`, `docs/bilder/godot/`, `docs/status/welt.md` |
| Modelle | `agent/modelle` | `spiel/modelle/`, `docs/bilder/modelle/`, `docs/status/modelle.md` |

`docs/KONZEPT.md`, `docs/SCHNITTSTELLEN.md`, `spiel/daten/karten/`, `referenz/` und diese Datei ändert nur Leon oder ein Agent mit seinem ausdrücklichen Auftrag. Brauchst du dort eine Änderung, schreib sie unter „Wünsche an andere“ in deine Statusdatei und arbeite mit einer Übergangslösung in deinem Bereich weiter.

## Git
- Eigener Klon oder eigener Worktree je Agent. Nie zwei Agenten im selben Ordner.
- Nur auf deinem Branch arbeiten. Nicht auf `main` pushen, `main` führt Leon zusammen.
- Kleine Commits, nach jedem Schritt pushen. Format: `<bereich>: <was>`.
- Kein Force-Push, keine fremden Branches ändern.
- **Ausnahme zum Zusammenführen:** Jeder Agent darf `origin/main` in seinen Branch mergen. `agent/welt` darf `origin/agent/regeln` und `origin/agent/modelle` mergen, sobald deren Statusdatei einen Stand als „bereit“ meldet. `agent/regeln` darf `origin/agent/welt` mergen, um das Design-System zu benutzen.
- Das Repo ist öffentlich: keine Zugangsdaten, keine privaten Angaben, keine Assets mit unklarer oder gekaufter Lizenz. Fremde Assets nur mit CC0 oder MIT, Quelle und Lizenz in eine `LIZENZEN.md` im selben Ordner.

## Technik
- Godot **4.8 stable**, Standardversion ohne .NET. Sprache **GDScript**, überall mit Typangaben.
- Das Godot-Projekt liegt in `spiel/`. `tools/godot-holen.sh` (Linux) und `tools/godot-holen.ps1` (Windows) laden Godot nach `.werkzeuge/`.
- Prüfen, ob das Projekt lädt: `godot --headless --path spiel --import`, danach `godot --headless --path spiel --quit-after 5`. Beides ohne Fehlermeldung.
- Regeln kennen keine Nodes und keine Grafik. Welt und Oberfläche rechnen keine Regeln nach, sie fragen `Regeln`.
- In den Regeln mit `float` rechnen, nicht mit `Vector2`/`Vector3`: Die speichern nur 32 Bit, dann weichen die Ergebnisse ab.
- Namen und Kommentare auf Deutsch, ohne Umlaute in Bezeichnern (`hoehe`, nicht `höhe`).
- Keine Addons ohne Leons Zustimmung.

## Texte im Spiel
Alle sichtbaren Texte stehen in `spiel/daten/texte.json`, nie im Code. Kurz und so, wie ein Mensch redet. Nicht erklären, was man ohnehin sieht. Kein „Absagen, kostet nichts“, sondern „Absagen“.

## Eigene Ideen
Gute eigene Ideen sind erwünscht. Erst die Aufträge, dann höchstens zwei bis drei Ideen, die das Spiel spürbar besser machen. Jede ist abschaltbar (`spiel/daten/ideen.json`, ein Schalter je Idee) und steht in deiner Statusdatei unter „💡 Eigene Ideen“ mit Grund. Leon entscheidet, was bleibt.

## Arbeiten ohne Rückfragen
Leon ist oft nicht da. Entscheide Kleinigkeiten selbst und notiere sie. Kommst du an einer Stelle nicht weiter, schreib sie in die Statusdatei und nimm den nächsten Punkt. Erfinde keine Prüfergebnisse: Was du nicht getestet hast, steht als „nicht getestet“ da.

Halte deine Statusdatei nach jedem Schritt aktuell: **Fertig**, **Bereit zum Einbauen** (ja/nein, welcher Commit), **Offen**, **Selbst entschieden**, **Wünsche an andere**, **Nicht getestet**.
