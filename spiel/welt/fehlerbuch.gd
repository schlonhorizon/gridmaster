class_name Fehlerbuch
extends Logger
## Fehler des Spiels landen im Spielprotokoll, jeder nur einmal. Verschickt wird nichts.

static var _da: Fehlerbuch
var _schon: Dictionary = {}
var _schloss := Mutex.new()


static func richte_ein() -> void:
	if _da == null and RegelnProtokoll.aktiv():
		_da = Fehlerbuch.new()
		OS.add_logger(_da)


## Kommt auch aus Nebenrechnungen, darum schreibt erst der Hauptthread.
func _log_error(_funktion: String, datei: String, zeile: int, code: String, grund: String, _notiz: bool, art: int, _spuren: Array[ScriptBacktrace]) -> void:
	if art == ERROR_TYPE_WARNING:
		return
	var wo := "%s:%d" % [datei.get_file(), zeile]
	_schloss.lock()
	var neu := not _schon.has(wo)
	_schon[wo] = true
	_schloss.unlock()
	if neu:
		_schreibe.call_deferred(wo, grund if grund else code)


func _schreibe(wo: String, was: String) -> void:
	Regeln.protokoll_fehler(wo, was, int(Spiel.s.get("m", -1)))
