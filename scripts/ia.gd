class_name Ia
extends RefCounted
## I giocatori finti: rispondono alle domande del Narratore, dichiarano un personaggio, accusano e votano.
## Ragionano solo con quello che sanno davvero (il proprio personaggio, le informazioni ricevute, le dichiarazioni
## pubbliche e i morti), non con lo stato segreto del motore. Il Male conosce la propria squadra (dalla prima notte)
## e bluffa con i personaggi che il Demone ha ricevuto.
## Consigli delle guide dei giocatori esperti usati qui:
##  - il Bene dichiara presto il proprio personaggio (le informazioni condivise battono il Demone);
##  - il Demone uccide di notte chi ha dichiarato un personaggio informativo forte;
##  - il Male accusa e vota i Buoni "confermati", ma senza votare in blocco per non farsi notare;
##  - un Buono vota sì quando i sospetti sono alti o quando restano pochi giorni (meglio un'esecuzione che nessuna).

const INFO_FORTI := ["fortune_teller", "empath", "undertaker", "ravenkeeper", "investigator", "washerwoman", "librarian", "chef",
	"dreamer", "clockmaker", "seamstress", "oracle", "flowergirl", "town_crier", "savant", "juggler", "chambermaid", "grandmother", "slayer", "virgin"]

static func _rng(m: Motore) -> RandomNumberGenerator:
	return m.rng

## cosa crede di essere il giocatore e da che parte crede di stare
static func io(m: Motore, p: int) -> Dictionary:
	return m.segreto(p)

static func squadra_nota(m: Motore, p: int) -> Array:
	var l := []
	for f in m.G(p)["fatti"]:
		if f.get("t") == "squadra":
			l.append(int(f["demone"]))
			for x in f["scagnozzi"]:
				l.append(int(x))
		if f.get("t") == "lunatico":
			pass
	return l

static func malvagio_vero(m: Motore, p: int) -> bool:
	return io(m, p)["all"] == "male"

## quanto il giocatore p sospetta j (Buono che ragiona)
static func sospetto(m: Motore, p: int, j: int, con_annunci := true) -> float:
	if j == p:
		return -99.0
	var s := float(((p * 31 + j * 17 + int(m.S["n"])) % 13)) / 13.0      # un'impressione personale, fissa
	for f in m.G(p)["fatti"]:
		match str(f.get("t", "")):
			"tra":
				if j in f["l"]:
					s += 2.2 if Dati.tipo(f["r"]) in ["scagnozzo", "demone"] else -1.0
			"vicini":
				if j in f["l"] and f["l"].size() > 0:
					s += 2.0 * float(f["n"]) / f["l"].size()
			"demone_fra":
				if j in f["l"]:
					s += 2.6 if f["si"] else -1.4
			"ruolo":
				if int(f["p"]) == j:
					s += 7.0 if Dati.tipo(f["r"]) in ["scagnozzo", "demone"] else -5.0
			"sogno":
				if int(f["p"]) == j:
					for r in f["l"]:
						if Dati.tipo(r) == "demone":
							s += 1.5
			"sarta", "svegli":
				pass
			"gemello":
				if int(f["p"]) == j and f.get("male", false):
					s += 9.0
			"esorcista":
				pass
	# quello che gli altri hanno raccontato in piazza (può essere falso: vale meno)
	for a in (m.S.get("annunci", []) if con_annunci else []):
		var chi := int(a["p"])
		if chi == p or chi == j:
			continue
		var f: Dictionary = a["f"]
		# fiducia: chi è morto di notte quasi sempre era Buono; chi è vivo vale meno, e ancora meno
		# se il personaggio che dichiara è conteso
		var peso := _fiducia(m, chi)
		match str(f.get("t", "")):
			"tra":
				if j in f["l"]:
					s += peso * (2.2 if Dati.tipo(f["r"]) in ["scagnozzo", "demone"] else -1.0)
			"vicini":
				if j in f["l"] and f["l"].size() > 0:
					s += peso * 2.0 * float(f["n"]) / f["l"].size()
			"demone_fra":
				if j in f["l"]:
					s += peso * (2.6 if f["si"] else -1.4)
			"ruolo":
				if int(f["p"]) == j:
					s += peso * (7.0 if Dati.tipo(f["r"]) in ["scagnozzo", "demone"] else -5.0)
	# dichiarazioni pubbliche: doppioni sospetti, nessuna dichiarazione un po' sospetta
	var d: Dictionary = m.S["dich"]
	var mia := str(d.get(str(j), ""))
	if mia == "":
		s += 0.6 if int(m.S["giorno"]) >= 2 else 0.1
	else:
		for k in d:
			if int(k) != j and str(d[k]) == mia:
				s += 1.6
		if mia == io(m, p)["r"]:
			s += 4.0          # dichiara il mio personaggio: mente
	# chi accusa giocatori di cui mi fido, o li ha accusati in passato, è un po' sospetto
	for acc in m.S.get("accuse_storia", []):
		if int(acc[0]) == j and int(acc[1]) != p:
			var b := int(acc[1])
			if not m.vivo_pubblico(b) and not _giustiziato(m, b):
				s += 1.2       # ha accusato chi poi il Demone ha ucciso: quasi certamente un Buono
	# chi muore di notte di solito è Buono; ma un giustiziato «morto» dopo cui la partita continua
	# può essere lo Zombuul
	if not m.vivo_pubblico(j):
		if _giustiziato(m, j) and "zombuul" in Dati.copione(m.S["ed"]):
			s += 1.0
		else:
			s -= 3.0
	return s

static func sospettati(m: Motore, p: int, solo_vivi := true) -> Array:
	var l := []
	var zomb := "zombuul" in Dati.copione(m.S["ed"])
	for j in m.S["n"]:
		if j != p and (not solo_vivi or m.vivo_pubblico(j) or (zomb and m.vivo(j) == m.vivo(j) and _giustiziato(m, j) and not m.vivo_pubblico(j))):
			l.append(j)
	var mio := malvagio_vero(m, p)
	var sq := squadra_nota(m, p)
	l.sort_custom(func(a, b):
		if mio:
			return _valore_male(m, p, a, sq) > _valore_male(m, p, b, sq)
		return sospetto(m, p, a) > sospetto(m, p, b))
	return l

## per il Male: quanto conviene colpire j (Buoni con dichiarazioni informative in testa)
static func _valore_male(m: Motore, p: int, j: int, sq: Array) -> float:
	if j in sq or j == p:
		return -50.0
	var s := float((p * 7 + j * 13) % 11) / 11.0
	var d := str(m.S["dich"].get(str(j), ""))
	if d in INFO_FORTI:
		s += 3.0
	if d in ["soldier", "monk", "tea_lady", "fool", "sailor", "mayor"]:
		s -= 1.0
	return s

# ======================================================================== risposte alle domande
static func rispondi(m: Motore, p: int, d: Dictionary) -> Array:
	var r := _rng(m)
	var opz: Array = d.get("opz", [])
	if opz.is_empty():
		return []
	match str(d.get("tipo", "")):
		"voto":
			return ["si" if vota(m, p, int(d.get("accusato", -1))) else "no"]
		"sino":
			var gn := int(m.S["giorno"])
			return ["si" if r.randf() < (0.25 + 0.2 * gn) else "no"]
		"personaggio":
			return [_scegli_personaggio(m, p, d)]
		"giocatori":
			return _scegli_giocatori(m, p, d)
	return [opz[r.randi() % opz.size()]["k"]]

static func _chiavi(opz: Array) -> Array:
	var l := []
	for o in opz:
		l.append(int(o["k"]))
	return l

static func _scegli_giocatori(m: Motore, p: int, d: Dictionary) -> Array:
	var r := _rng(m)
	var validi := _chiavi(d["opz"])
	var quanti := int(d["max"])
	var mn := int(d["min"])
	if mn == 0 and r.randf() < 0.3:
		return []
	quanti = maxi(quanti, mn)
	var titolo := str(d.get("titolo", ""))
	var mio := io(m, p)
	var sq := squadra_nota(m, p)
	var ordine := sospettati(m, p, false)
	var scelte := []
	var malvagio: bool = mio["all"] == "male"
	if titolo in ["Diavolo", "Zombuul", "Pukka", "Shabaloth", "Po", "Fang Gu", "Vigormortis", "No Dashii", "Vortox", "Padrino", "Assassino"]:
		# il Demone evita chi è sopravvissuto a un suo attacco (Soldato, Marinaio, protetti...)
		var tentati: Array = m.G(p).get("tentati", [])
		var meglio := []
		for j in ordine:
			if not (j in tentati and m.vivo(j)):
				meglio.append(j)
		for j in ordine:
			if not j in meglio:
				meglio.append(j)
		ordine = meglio
	elif titolo in ["Monaco", "Oste", "Avvocato del Diavolo"]:
		# proteggere: un Buono protegge chi ha dichiarato un personaggio forte; il Male protegge i suoi
		ordine.reverse()
		if malvagio:
			ordine = sq.duplicate() + ordine
	elif titolo in ["Marinaio", "Governante", "Sognatore", "Ammaestratore di Corvi", "Sarta"]:
		ordine.shuffle()
		if not malvagio:
			ordine = sospettati(m, p, false)
	elif titolo in ["Figlia della Luna"]:
		pass
	elif titolo == "Imbranato":
		ordine.reverse()
	elif titolo == "Il tuo padrone" or titolo == "Maggiordomo":
		ordine.reverse()
	for j in ordine:
		if j in validi and not j in scelte:
			scelte.append(j)
		if scelte.size() >= quanti:
			break
	for j in validi:
		if scelte.size() >= quanti:
			break
		if not j in scelte:
			scelte.append(j)
	# un po' di imprevedibilità
	if scelte.size() == 1 and validi.size() > 2 and r.randf() < 0.2:
		scelte = [validi[r.randi() % validi.size()]]
	var out := []
	for x in scelte.slice(0, quanti):
		out.append(str(x))
	if titolo in ["Diavolo", "Zombuul", "Pukka", "Shabaloth", "Po", "Fang Gu", "Vigormortis", "No Dashii", "Vortox"]:
		var t: Array = m.G(p).get("tentati", [])
		for x in scelte.slice(0, quanti):
			t.append(int(x))
		m.G(p)["tentati"] = t
	return out

static func _scegli_personaggio(m: Motore, p: int, d: Dictionary) -> String:
	var r := _rng(m)
	var opz: Array = d["opz"]
	var ids := []
	for o in opz:
		ids.append(str(o["k"]))
	var titolo := str(d.get("titolo", ""))
	if titolo == "Scommettitore":
		# indovina con la dichiarazione del bersaglio, se c'è
		var testo := str(d.get("testo", ""))
		for k in m.S["dich"]:
			if testo.contains(m.nome(int(k))) and str(m.S["dich"][k]) in ids:
				return str(m.S["dich"][k])
	if titolo == "Cortigiano":
		var l := []
		for id in ids:
			if Dati.tipo(id) in ["scagnozzo", "demone"]:
				l.append(id)
		if l.size() > 0:
			return l[r.randi() % l.size()]
	if titolo == "Filosofo":
		for id in ["fortune_teller", "dreamer", "oracle", "seamstress", "clockmaker", "empath"]:
			if id in ids:
				return id
	if titolo == "Megera":
		var l := []
		for id in ids:
			if Dati.tipo(id) != "demone":
				l.append(id)
		if l.size() > 0:
			return l[r.randi() % l.size()]
	return ids[r.randi() % ids.size()]

## voto su un'accusa
static func vota(m: Motore, p: int, b: int) -> bool:
	var r := _rng(m)
	if b == p:
		return false
	var morto := not m.vivo_pubblico(p)
	var mio := io(m, p)
	var vivi := m.vivi_pubblici().size()
	if mio["all"] == "male":
		var sq := squadra_nota(m, p)
		if b in sq or (mio["tipo"] == "demone" and false):
			return false
		if morto:
			return r.randf() < 0.25
		return r.randf() < 0.65
	var s := sospetto(m, p, b)
	var migliore := -99.0
	for j in m.vivi_pubblici():
		if j != p:
			migliore = maxf(migliore, sospetto(m, p, j))
	var soglia := migliore - 0.5
	if vivi <= 4:
		soglia -= 0.6
	# meglio un'esecuzione che nessuna, ma solo quando i giorni stringono
	if int(m.S["blocco"]["p"]) < 0 and vivi <= 6:
		soglia -= 0.4
	if morto:
		# il voto da morto vale oro: solo quando conta davvero
		return s >= migliore - 0.2 and (vivi <= 5 or r.randf() < 0.3)
	return s >= soglia or (r.randf() < 0.12)

# ======================================================================== il giorno dei giocatori finti
## comandi spontanei di un giocatore finto in questo momento del giorno (dichiarazioni, accuse, Giustiziere)
static func turno_giorno(m: Motore, p: int) -> Array:
	var r := _rng(m)
	var out := []
	var g := m.G(p)
	var mio := io(m, p)
	var fase := str(m.S["fase"])
	if not m.vivo_pubblico(p):
		return out
	# follia dell'Ipnotista
	var pazzo := str(m.S["pazzi"].get(str(p), ""))
	if pazzo != "" and str(m.S["dich"].get(str(p), "")) != pazzo:
		out.append({"k": "azione", "p": p, "a": "dichiara", "v": [pazzo]})
		return out
	# dichiarazione
	if not m.S["dich"].has(str(p)) and r.randf() < 0.22:
		var claim := _dichiarazione(m, p)
		if claim != "":
			out.append({"k": "azione", "p": p, "a": "dichiara", "v": [claim]})
			return out
	# racconta in piazza quello che ha scoperto (il Male inventa)
	if m.S["dich"].has(str(p)) and r.randf() < (0.3 if mio["all"] == "bene" else 0.12):
		var an := _annuncio(m, p)
		if not an.is_empty():
			out.append({"k": "azione", "p": p, "a": "annuncia", "v": [an["testo"], JSON.stringify(an["f"])]})
			return out
	# Giustiziere
	if mio["r"] == "slayer" and not g["usato"].get("slayer", false) and r.randf() < 0.15 and int(m.S["giorno"]) >= 2:
		var l := sospettati(m, p)
		if l.size() > 0:
			out.append({"k": "azione", "p": p, "a": "giustiziere", "v": [l[0]]})
			return out
	# accuse
	if fase == "accuse" and not p in m.S["hanno_nominato"] and r.randf() < 0.25:
		var l := sospettati(m, p)
		for j in l:
			if not j in m.S["nominati"]:
				if mio["all"] == "bene" and sospetto(m, p, j) < 1.2 and r.randf() < 0.6:
					break
				out.append({"k": "nomina", "a": p, "b": j})
				break
	return out

static func _dichiarazione(m: Motore, p: int) -> String:
	var r := _rng(m)
	var mio := io(m, p)
	if mio["all"] == "bene" and m.ruolo(p) != "lunatic":
		return mio["r"]
	# il Male bluffa: il Demone con i bluff ricevuti, gli Scagnozzi con un Cittadino non ancora dichiarato
	var giaDette := []
	for k in m.S["dich"]:
		giaDette.append(str(m.S["dich"][k]))
	var bluff := []
	for f in m.G(p)["fatti"]:
		if f.has("bluff"):
			bluff = f["bluff"]
	for b in bluff:
		if not b in giaDette:
			return b
	var l := Dati.del_tipo(m.S["ed"], "cittadino")
	l.shuffle()
	for c in l:
		if not c in giaDette and c != "virgin":
			return c
	return l[0]

## un'informazione da raccontare in piazza: la più recente non ancora detta (il Male se la inventa)
static func _annuncio(m: Motore, p: int) -> Dictionary:
	var r := _rng(m)
	var g := m.G(p)
	var detti: int = int(g.get("annunciati", 0))
	var mio := io(m, p)
	if mio["all"] == "male":
		if detti >= int(m.S["giorno"]):
			return {}
		g["annunciati"] = detti + 1
		var buoni := []
		var sq := squadra_nota(m, p)
		for j in m.vivi_pubblici():
			if j != p and not j in sq:
				buoni.append(j)
		if buoni.size() < 2:
			return {}
		var a: int = buoni[r.randi() % buoni.size()]
		var b: int = buoni[r.randi() % buoni.size()]
		if a == b:
			return {}
		var l := Dati.del_tipo(m.S["ed"], "scagnozzo")
		var rr: String = l[r.randi() % l.size()]
		return {"testo": "Uno tra %s e %s è %s." % [m.nome(a), m.nome(b), Dati.nome(rr)], "f": {"t": "tra", "l": [a, b], "r": rr}}
	var fatti: Array = g["fatti"]
	var utili := []
	for f in fatti:
		if str(f.get("t", "")) in ["tra", "vicini", "demone_fra", "ruolo"]:
			utili.append(f)
	if detti >= utili.size():
		return {}
	var f: Dictionary = utili[detti]
	g["annunciati"] = detti + 1
	var testo := ""
	match str(f["t"]):
		"tra":
			testo = "Uno tra %s e %s è %s." % [m.nome(int(f["l"][0])), m.nome(int(f["l"][1])), Dati.nome(f["r"])]
		"vicini":
			testo = "Dei miei vicini vivi, %d sono Malvagi." % int(f["n"])
		"demone_fra":
			testo = "%s e %s: %s." % [m.nome(int(f["l"][0])), m.nome(int(f["l"][1])), "uno dei due è il Demone" if f["si"] else "nessuno è il Demone"]
		"ruolo":
			testo = "%s è %s." % [m.nome(int(f["p"])), Dati.nome(f["r"])]
	return {"testo": testo, "f": f}

static func _fiducia(m: Motore, chi: int) -> float:
	var giustiziati := []
	for k in m.S["giustiziato"]:
		giustiziati.append(int(m.S["giustiziato"][k]))
	if not m.vivo_pubblico(chi) and not chi in giustiziati:
		return 1.0
	var d := str(m.S["dich"].get(str(chi), ""))
	if d == "":
		return 0.15
	for k in m.S["dich"]:
		if int(k) != chi and str(m.S["dich"][k]) == d:
			return 0.1
	return 0.3

static func _giustiziato(m: Motore, b: int) -> bool:
	for k in m.S["giustiziato"]:
		if int(m.S["giustiziato"][k]) == b:
			return true
	return false
