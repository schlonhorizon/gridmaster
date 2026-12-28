class_name Leitungsart
extends RefCounted
## Eine Leitung hat einen Stromkreis, zwei auf denselben Masten oder liegt als Kabel in der Erde.

const EINFACH := 1
const DOPPELT := 2
const KABEL := 3


## l: Leitung oder Eintrag im Plan
static func von(l: Dictionary) -> int:
	return KABEL if l.get("kabel", 0) else DOPPELT if int(l.get("sys", 1)) == 2 else EINFACH


static func werte(wie: int) -> Dictionary:
	return {sys = 2 if wie == DOPPELT else 1, kabel = 1 if wie == KABEL else 0}


## Was man bei dieser Spannung waehlen kann. v = -1: Spannung noch offen
static func moeglich(v: int) -> Array[int]:
	var aus: Array[int] = [EINFACH]
	if Spiel.r2():
		if Ideen.an("doppel_stromkreis"):
			aus.append(DOPPELT)
		if Ideen.an("erdkabel") and v <= 0:
			aus.append(KABEL)
	return aus
