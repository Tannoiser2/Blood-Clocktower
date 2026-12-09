extends SceneTree
## Partite automatiche con soli giocatori finti, per controllare le regole.
## godot --headless --path . --script tests/sim.gd   (PARTITE=300, ED=tb|bmr|sv|tutti)

var stat := {}
var errori := 0

func _initialize() -> void:
	var partite := int(OS.get_environment("PARTITE")) if OS.get_environment("PARTITE") != "" else 150
	var eds := ["tb", "bmr", "sv"]
	if OS.get_environment("ED") in eds:
		eds = [OS.get_environment("ED")]
	var t0 := Time.get_ticks_msec()
	for ed in eds:
		stat[ed] = {"bene": 0, "male": 0, "nulla": 0, "giorni": 0, "motivi": {}}
		for k in partite:
			_gioca(ed, 5 + (k % 11), k + 1)
	for ed in stat:
		var s: Dictionary = stat[ed]
		var tot: int = s["bene"] + s["male"] + s["nulla"]
		print("%s: %d partite, Bene %d, Male %d, bloccate %d, giorni medi %.1f" % [ed, tot, s["bene"], s["male"], s["nulla"], float(s["giorni"]) / max(tot, 1)])
		var mm: Array = s["motivi"].keys()
		mm.sort_custom(func(a, b): return s["motivi"][a] > s["motivi"][b])
		for k in mm.slice(0, 8):
			print("    ", s["motivi"][k], "  ", k)
	print("tempo: %d ms, errori: %d" % [Time.get_ticks_msec() - t0, errori])
	quit(1 if errori > 0 else 0)

func _gioca(ed: String, n: int, seme: int) -> void:
	var m := Motore.new()
	var gl := []
	for i in n:
		gl.append({"n": "G%d" % i, "bot": true})
	m.prepara(ed, gl, seme)
	m.domanda.connect(func(p, d):
		var v := Ia.rispondi(m, p, d)
		if not m.rispondi(p, d["id"], v):
			errori += 1
			printerr("risposta non valida ", ed, " ", d.get("titolo", ""), " ", v, " ", d.get("min"), "-", d.get("max"), " opz ", d.get("opz", []).size())
			m.forza(p))
	m.partita("rivela")
	var passi := 0
	while m.S["vince"] == "" and passi < 4000:
		passi += 1
		var f: String = m.S["fase"]
		if f in ["giorno", "accuse"]:
			var fatto := false
			for p in m.S["n"]:
				for c in Ia.turno_giorno(m, p):
					m.comando(c)
					fatto = true
			if f == "giorno" and passi % 6 == 0:
				m.comando({"k": "accuse"})
			elif f == "accuse" and passi % 9 == 0:
				m.comando({"k": "fine"})
		elif f == "voto":
			pass
		else:
			# il motore è fermo fuori dal giorno: non dovrebbe succedere
			if passi > 3:
				errori += 1
				printerr("motore fermo in fase ", f)
				break
	var s: Dictionary = stat[ed]
	if m.S["vince"] == "":
		s["nulla"] += 1
	else:
		s[m.S["vince"]] += 1
		var mot := str(m.S["motivo"])
		s["motivi"][mot] = s["motivi"].get(mot, 0) + 1
	s["giorni"] += int(m.S["giorno"])
	if OS.get_environment("STORIA") != "":
		for g in m.S["g"]:
			if Dati.tipo(g["orig"]) == "demone":
				print("ESITO ", g["orig"], " ", m.S["vince"], " ", n)
		for x in m.S["storia"]:
			var k := str(x).split(" ")
			print("STORIA ", " ".join(k.slice(0, 3)) if not str(x).begins_with("Muore") else "Muore " + str(x).get_slice("(", 1).get_slice(")", 0) + str(x).get_slice(":", 1))
