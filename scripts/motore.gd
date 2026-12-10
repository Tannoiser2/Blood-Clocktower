class_name Motore
extends RefCounted
## Le regole di Blood on the Clocktower con il Narratore automatico.
## Il motore gira come una coroutine (partita()): quando serve una scelta la chiede a un giocatore (segnale
## "domanda") e aspetta la risposta (rispondi()). I giocatori umani rispondono dal telefono, i giocatori
## finti subito (scripts/ia.gd). Di giorno il motore aspetta i "comandi" (accuse, abilità pubbliche, fine del
## giorno) che arrivano dai telefoni, dal tavolo e dai giocatori finti.
## Copioni: Trouble Brewing (tb), Bad Moon Rising (bmr), Sects & Violets (sv): tutti i 72 personaggi.

signal domanda(p: int, d: Dictionary)
signal risposta_data
signal evento(e: Dictionary)
signal cambiato
signal comando_dato

var S := {}
var rng := RandomNumberGenerator.new()
## funzione che fa passare il tempo (la TV la imposta con un timer; nei test non aspetta)
var attendi: Callable = func(_s: float) -> void: pass
var domande := {}       # p -> domanda in attesa di risposta
var _risposte := {}
var _seq := 0
var _comandi := []

# ======================================================================== preparazione
func _init() -> void:
	Dati.carica()
	rng.randomize()

## giocatori: [{n, bot, slot, uid}] in ordine di posto (senso orario)
func prepara(ed: String, giocatori: Array, seme := 0) -> void:
	if seme != 0:
		rng.seed = seme
	var n := giocatori.size()
	S = {"ed": ed, "n": n, "g": [], "giorno": 0, "fase": "prepara", "eff": [], "bluff": [], "aringa": -1,
		"log": [], "vince": "", "motivo": "", "morti_oggi": [], "morti_notte": [], "giustiziato": {}, "nominati": [],
		"hanno_nominato": [], "blocco": {"p": -1, "v": 0}, "demone_vota": false, "scagnozzo_accusa": false,
		"svegliati": [], "anomalie": 0, "ultimo": {}, "pukka": -1, "po_carica": false, "shab": [], "zombuul": false,
		"fang": false, "pazzi": {}, "dich": {}, "giocoliere": {}, "pettegolo": [], "mastermind": false, "luna": {},
		"barbiere": false, "padrino": false, "nipote": -1, "gemelli": [], "saggio": -1, "corvo": -1, "crea_demone": false,
		"voto": {}, "storia": [], "prossimo": 0}
	for i in n:
		var x: Dictionary = giocatori[i]
		S["g"].append({"n": str(x.get("n", "?")), "bot": bool(x.get("bot", false)), "slot": int(x.get("slot", -1)),
			"uid": str(x.get("uid", "")), "ruolo": "", "crede": "", "all": "bene", "vivo": true, "pm": false,
			"fantasma": true, "usato": {}, "note": [], "fatti": [], "extra": "", "orig": ""})
	_distribuisci()

func _distribuisci() -> void:
	var ed: String = S["ed"]
	var n: int = S["n"]
	var dist: Array = Dati.distribuzione(n).duplicate()
	var cit := int(dist[0]); var fore := int(dist[1]); var sca := int(dist[2])
	var demoni := Dati.del_tipo(ed, "demone")
	var demone: String = demoni[rng.randi() % demoni.size()]
	var scagnozzi := Dati.del_tipo(ed, "scagnozzo")
	scagnozzi.shuffle()
	var sc := []
	for k in sca:
		sc.append(scagnozzi[k])
	# modificatori di preparazione
	if "baron" in sc:
		cit -= 2; fore += 2
	if "godfather" in sc:
		if fore > 0 and rng.randf() < 0.5:
			fore -= 1; cit += 1
		else:
			fore += 1; cit -= 1
	if demone == "fang_gu":
		fore += 1; cit -= 1
	if demone == "vigormortis" and fore > 0:
		fore -= 1; cit += 1
	var cittadini := Dati.del_tipo(ed, "cittadino"); cittadini.shuffle()
	var forestieri := Dati.del_tipo(ed, "forestiero"); forestieri.shuffle()
	fore = clampi(fore, 0, forestieri.size())
	var ruoli := [demone]
	ruoli.append_array(sc)
	for k in cit:
		ruoli.append(cittadini[k])
	for k in fore:
		ruoli.append(forestieri[k])
	ruoli.shuffle()
	var in_gioco := ruoli.duplicate()
	for i in S["n"]:
		var r: String = ruoli[i]
		var g: Dictionary = S["g"][i]
		g["ruolo"] = r
		g["orig"] = r
		g["crede"] = r
		g["all"] = "bene" if Dati.buono(r) else "male"
	# Ubriacone: crede di essere un Cittadino che non è in gioco
	var liberi_cit := []
	for c in cittadini:
		if not c in in_gioco:
			liberi_cit.append(c)
	liberi_cit.shuffle()
	for g in S["g"]:
		if g["ruolo"] == "drunk":
			g["crede"] = liberi_cit.pop_back()
		if g["ruolo"] == "lunatic":
			g["crede"] = demoni[rng.randi() % demoni.size()]
	# bluff del Demone: 3 personaggi Buoni non in gioco
	var buoni_liberi := []
	for c in liberi_cit:
		buoni_liberi.append(c)
	for f in forestieri:
		if not f in in_gioco:
			buoni_liberi.append(f)
	buoni_liberi.shuffle()
	var cred := []
	for g in S["g"]:
		cred.append(g["crede"])
	for c in buoni_liberi:
		if S["bluff"].size() >= 3:
			break
		if not c in cred:
			S["bluff"].append(c)
	# falsa pista dell'Indovino: un giocatore Buono
	var buoni := []
	for i in S["n"]:
		if S["g"][i]["all"] == "bene" and S["g"][i]["ruolo"] != "fortune_teller":
			buoni.append(i)
	if not buoni.is_empty():
		S["aringa"] = buoni[rng.randi() % buoni.size()]
	_diario("Si gioca %s con %d giocatori." % [Dati.info_copione(ed)["en"], n])

# ======================================================================== aiuti
func G(i: int) -> Dictionary:
	return S["g"][i]

func vivo(i: int) -> bool:
	return bool(S["g"][i]["vivo"])

## vivo agli occhi di tutti (lo Zombuul "morto per finta" sembra morto)
func vivo_pubblico(i: int) -> bool:
	return bool(S["g"][i]["vivo"]) and not bool(S["g"][i]["pm"])

func vivi() -> Array:
	var l := []
	for i in S["n"]:
		if vivo(i):
			l.append(i)
	return l

func vivi_pubblici() -> Array:
	var l := []
	for i in S["n"]:
		if vivo_pubblico(i):
			l.append(i)
	return l

func ruolo(i: int) -> String:
	return str(S["g"][i]["ruolo"])

func tipo_di(i: int) -> String:
	return Dati.tipo(ruolo(i))

func male(i: int) -> bool:
	return S["g"][i]["all"] == "male"

func nome(i: int) -> String:
	return str(S["g"][i]["n"])

func trova(id: String, anche_morti := true) -> int:
	for i in S["n"]:
		if ruolo(i) == id and (anche_morti or vivo(i)):
			return i
	return -1

func in_gioco(id: String) -> bool:
	return trova(id) >= 0

func demone() -> int:
	for i in S["n"]:
		if tipo_di(i) == "demone" and vivo(i):
			return i
	for i in S["n"]:
		if tipo_di(i) == "demone":
			return i
	return -1

func scagnozzi() -> Array:
	var l := []
	for i in S["n"]:
		if tipo_di(i) == "scagnozzo":
			l.append(i)
	return l

## il giocatore ha l'abilità (anche l'Ubriacone, che crede di averla, e il Filosofo che l'ha presa)
func ha(i: int, id: String) -> bool:
	var g := G(i)
	return g["ruolo"] == id or (g["ruolo"] == "drunk" and g["crede"] == id) or g["extra"] == id

## vicini vivi più prossimi nei due versi
func vicini_vivi(i: int) -> Array:
	var n: int = S["n"]
	var l := []
	for verso in [-1, 1]:
		var j := i
		for k in n:
			j = (j + verso + n) % n
			if j == i:
				break
			if vivo(j):
				if not j in l:
					l.append(j)
				break
	return l

func _cittadini_vicini(i: int) -> Array:
	var n: int = S["n"]
	var l := []
	for verso in [-1, 1]:
		var j := i
		for k in n:
			j = (j + verso + n) % n
			if j == i:
				break
			if tipo_di(j) == "cittadino" and vivo(j):
				if not j in l:
					l.append(j)
				break
	return l

func _ha_eff(i: int, t: String) -> bool:
	for e in S["eff"]:
		if e["t"] == t and int(e["p"]) == i:
			return true
	return false

func _eff(t: String, i: int, fine: String, da := "") -> void:
	S["eff"].append({"t": t, "p": i, "fine": fine, "da": da})

func _togli_eff(da: String, t := "") -> void:
	var l := []
	for e in S["eff"]:
		if e["da"] == da and (t == "" or e["t"] == t):
			continue
		l.append(e)
	S["eff"] = l

## avvelenato (dall'Avvelenatore, dal Pukka, dal No Dashii...)
func avvelenato(i: int) -> bool:
	if _ha_eff(i, "veleno"):
		return true
	var nd := trova("no_dashii")
	if nd >= 0 and vivo(nd) and ruolo(nd) == "no_dashii" and i in _cittadini_vicini(nd) and not _sobrio_ignora(nd):
		return true
	return false

func _sobrio_ignora(_i: int) -> bool:
	return false

func ubriaco(i: int) -> bool:
	return ruolo(i) == "drunk" or _ha_eff(i, "ubriaco")

## l'abilità non funziona (ubriaco o avvelenato)
func guasto(i: int) -> bool:
	return ubriaco(i) or avvelenato(i)

## le informazioni che riceve sono false (guasto, oppure Cittadino con il Vortox in gioco)
func info_false(i: int) -> bool:
	if guasto(i):
		return true
	var v := trova("vortox")
	if v >= 0 and vivo(v) and Dati.tipo(ha_ruolo_info(i)) == "cittadino":
		return true
	return false

func ha_ruolo_info(i: int) -> String:
	var g := G(i)
	return g["crede"] if g["ruolo"] == "drunk" else g["ruolo"]

# --------------------------------------------------------------- registrazione (Spia, Recluso)
## allineamento visto dalle abilità degli altri
func reg_male(i: int) -> bool:
	var r := ruolo(i)
	if r == "recluse" and not guasto(i):
		return rng.randf() < 0.55
	if r == "spy" and not guasto(i):
		return rng.randf() < 0.4
	return male(i)

func reg_tipo(i: int) -> String:
	var r := ruolo(i)
	if r == "recluse" and not guasto(i) and rng.randf() < 0.55:
		return "demone" if rng.randf() < 0.4 else "scagnozzo"
	if r == "spy" and not guasto(i) and rng.randf() < 0.6:
		return "cittadino" if rng.randf() < 0.7 else "forestiero"
	return tipo_di(i)

func reg_demone(i: int) -> bool:
	return reg_tipo(i) == "demone"

## personaggio con cui risulta (per Becchino, Ammaestratore di Corvi, Lavandaia...)
func reg_ruolo(i: int) -> String:
	var r := ruolo(i)
	var t := reg_tipo(i)
	if t == Dati.tipo(r):
		return r
	var l := Dati.del_tipo(S["ed"], t)
	return l[rng.randi() % l.size()]

# ======================================================================== domande e comandi
func _nuova_domanda(p: int, d: Dictionary) -> Dictionary:
	_seq += 1
	d["id"] = _seq
	d["p"] = p
	if not d.has("min"):
		d["min"] = 1
	if not d.has("max"):
		d["max"] = d["min"]
	return d

## chiede a un giocatore e aspetta la risposta (array di chiavi)
func chiedi(p: int, d: Dictionary) -> Array:
	d = _nuova_domanda(p, d)
	domande[p] = d
	cambiato.emit()
	domanda.emit(p, d)
	while not _risposte.has(d["id"]):
		await risposta_data
	var v: Array = _risposte[d["id"]]
	_risposte.erase(d["id"])
	if domande.get(p, {}).get("id", -1) == d["id"]:
		domande.erase(p)
	cambiato.emit()
	return v

## chiede a più giocatori insieme; restituisce {p: risposta}
func chiedi_tutti(lista: Array, crea: Callable) -> Dictionary:
	var ids := {}
	for p in lista:
		var d := _nuova_domanda(p, crea.call(p))
		domande[p] = d
		ids[p] = d["id"]
	cambiato.emit()
	for p in lista:
		domanda.emit(p, domande[p])
	var fatto := false
	while not fatto:
		fatto = true
		for p in lista:
			if not _risposte.has(ids[p]):
				fatto = false
		if not fatto:
			await risposta_data
	var out := {}
	for p in lista:
		out[p] = _risposte[ids[p]]
		_risposte.erase(ids[p])
		if domande.get(p, {}).get("id", -1) == ids[p]:
			domande.erase(p)
	cambiato.emit()
	return out

## risposta a una domanda (dal telefono o da un giocatore finto); false se non valida
func rispondi(p: int, id: int, v: Array) -> bool:
	var d: Dictionary = domande.get(p, {})
	if d.is_empty() or int(d["id"]) != id:
		return false
	var scelte := []
	for x in v:
		scelte.append(str(x))
	if d.get("tipo", "") != "testo":
		var valide := []
		for o in d.get("opz", []):
			valide.append(str(o["k"]))
		for x in scelte:
			if not x in valide:
				return false
		if scelte.size() < int(d["min"]) or scelte.size() > int(d["max"]):
			return false
	domande.erase(p)
	_risposte[id] = scelte
	risposta_data.emit()
	return true

## risposta di ripiego (giocatore che non risponde): la prima scelta valida a caso
func forza(p: int) -> void:
	var d: Dictionary = domande.get(p, {})
	if d.is_empty():
		return
	var opz: Array = d.get("opz", []).duplicate()
	if d.has("predef"):
		rispondi(p, d["id"], d["predef"])
		return
	opz.shuffle()
	var v := []
	for k in int(d["min"]):
		if k < opz.size():
			v.append(opz[k]["k"])
	rispondi(p, d["id"], v)

func comando(c: Dictionary) -> void:
	_comandi.append(c)
	comando_dato.emit()

func _prossimo_comando() -> Dictionary:
	while _comandi.is_empty():
		await comando_dato
	return _comandi.pop_front()

# --------------------------------------------------------------- costruzione delle domande
func opz_giocatori(filtro: Callable) -> Array:
	var l := []
	for i in S["n"]:
		if filtro.call(i):
			l.append({"k": str(i), "t": nome(i)})
	return l

func opz_personaggi(ids: Array) -> Array:
	var l := []
	for id in ids:
		l.append({"k": id, "t": Dati.nome(id), "img": id})
	return l

func _scegli_giocatori(p: int, titolo: String, testo: String, quanti: int, filtro: Callable, minimo := -1) -> Array:
	var opz := opz_giocatori(filtro)
	if opz.size() < max(quanti, 1) and minimo != 0:
		return []
	var mn := quanti if minimo < 0 else minimo
	var v := await chiedi(p, {"tipo": "giocatori", "titolo": titolo, "testo": testo, "opz": opz, "min": mn, "max": quanti,
		"ruolo": ha_ruolo_info(p)})
	var out := []
	for x in v:
		out.append(int(x))
	return out

func _scegli_personaggio(p: int, titolo: String, testo: String, ids: Array) -> String:
	var v := await chiedi(p, {"tipo": "personaggio", "titolo": titolo, "testo": testo, "opz": opz_personaggi(ids), "ruolo": ha_ruolo_info(p)})
	return str(v[0]) if v.size() > 0 else ""

func _si_no(p: int, titolo: String, testo: String) -> bool:
	var v := await chiedi(p, {"tipo": "sino", "titolo": titolo, "testo": testo, "opz": [{"k": "si", "t": "SÌ"}, {"k": "no", "t": "NO"}],
		"predef": ["no"], "ruolo": ha_ruolo_info(p)})
	return v.size() > 0 and v[0] == "si"

# --------------------------------------------------------------- informazioni
## un'informazione privata a un giocatore (testo per il telefono + dato per i giocatori finti)
func informa(i: int, testo: String, fatto := {}) -> void:
	var tag := ("Notte %d" if S["fase"] in ["notte", "prepara"] else "Giorno %d") % max(S["giorno"], 1)
	G(i)["note"].append(tag + ": " + testo)
	if not fatto.is_empty():
		fatto["g"] = S["giorno"]
		G(i)["fatti"].append(fatto)
	cambiato.emit()

func _diario(t: String) -> void:
	S["log"].append(t)
	if S["log"].size() > 80:
		S["log"] = S["log"].slice(-80)

func narra(testo: String, scena := "", titolo := "", secondi := 3.5) -> void:
	_diario(testo)
	evento.emit({"t": "narra", "testo": testo, "scena": scena, "titolo": titolo})
	cambiato.emit()
	await attendi.call(secondi)

func _storia(t: String) -> void:
	S["storia"].append(t)

func _altro(escludi: Array, filtro := func(_i): return true) -> int:
	var l := []
	for i in S["n"]:
		if not i in escludi and filtro.call(i):
			l.append(i)
	if l.is_empty():
		return -1
	return l[rng.randi() % l.size()]

func _anomalia(i: int) -> void:
	if guasto(i):
		S["anomalie"] = int(S["anomalie"]) + 1

func _scadenze(momento: String) -> void:
	var l := []
	for e in S["eff"]:
		if e["fine"] == momento:
			continue
		l.append(e)
	S["eff"] = l

# ======================================================================== partita
## tutti guardano in segreto il proprio personaggio prima della prima notte
func rivela() -> void:
	S["fase"] = "rivela"
	var umani := []
	for i in S["n"]:
		umani.append(i)
	await chiedi_tutti(umani, func(p): return {"tipo": "visto", "titolo": "Il tuo personaggio",
		"testo": "Guarda in segreto il tuo personaggio, poi tocca HO VISTO.", "opz": [{"k": "ok", "t": "HO VISTO"}], "predef": ["ok"]})

## inizio: "notte" o "giorno" (per riprendere una partita salvata)
func partita(inizio := "notte") -> void:
	if inizio == "rivela":
		await rivela()
		inizio = "notte"
	var prossimo := inizio
	while S["vince"] == "":
		S["prossimo"] = prossimo
		evento.emit({"t": "salva", "prossimo": prossimo})
		if prossimo == "notte":
			await notte()
			prossimo = "giorno"
		else:
			await giorno()
			prossimo = "notte"
	S["fase"] = "fine"
	_fine_partita()

func carica(stato: Dictionary) -> void:
	S = stato
	# i numeri di JSON tornano decimali: rimetto gli interi dove servono
	for k in ["n", "giorno", "aringa", "pukka", "nipote", "saggio", "corvo", "anomalie"]:
		if S.has(k):
			S[k] = int(S[k])
	for g in S["g"]:
		g["slot"] = int(g["slot"])
		if g.has("padrone"):
			g["padrone"] = int(g["padrone"])
	for e in S["eff"]:
		e["p"] = int(e["p"])
	for k in ["nominati", "hanno_nominato", "gemelli", "shab", "morti_oggi", "morti_notte"]:
		var l := []
		for x in S.get(k, []):
			l.append(int(x))
		S[k] = l
	S["blocco"] = {"p": int(S["blocco"]["p"]), "v": int(S["blocco"]["v"])}

func _fine_partita() -> void:
	var bene: bool = S["vince"] == "bene"
	evento.emit({"t": "fine", "vince": S["vince"], "motivo": S["motivo"]})
	_diario(("Vince il Bene: " if bene else "Vince il Male: ") + str(S["motivo"]))
	cambiato.emit()

func _vince(chi: String, motivo: String) -> void:
	if S["vince"] != "":
		return
	S["vince"] = chi
	S["motivo"] = motivo

## controlla la fine della partita dopo una morte o a fine giornata
func controlla_vittoria(esecuzione_demone := false) -> void:
	if S["vince"] != "":
		return
	var d_vivi := 0
	for i in S["n"]:
		if tipo_di(i) == "demone" and vivo(i):
			d_vivi += 1
	if d_vivi == 0:
		if S["mastermind"]:
			return
		var mm := trova("mastermind", false)
		if esecuzione_demone and mm >= 0 and not guasto(mm) and not S["mastermind"]:
			S["mastermind"] = true
			_storia("La Mente concede al Male un ultimo giorno.")
			return
		if not _gemelli_vivi():
			_vince("bene", "il Demone è morto.")
		return
	if vivi().size() <= 2:
		_vince("male", "restano solo due giocatori vivi.")

func _gemelli_vivi() -> bool:
	if S["gemelli"].size() < 2:
		return false
	var et: int = S["gemelli"][0]
	return vivo(et) and vivo(S["gemelli"][1]) and ruolo(et) == "evil_twin" and not guasto(et)

# ======================================================================== morti
## un giocatore muore. causa: demone, esecuzione, abilita, assassino, narratore. Restituisce se è morto davvero.
func uccidi(i: int, causa: String, da := -1) -> bool:
	if i < 0 or not vivo(i) or S["vince"] != "":
		return false
	var forte := causa == "assassino"
	var di_notte: bool = S["fase"] == "notte"
	if not forte:
		if causa == "demone" and ha(i, "soldier") and ruolo(i) != "drunk" and not guasto(i):
			_storia("%s (Soldato) resiste al Demone." % nome(i))
			return false
		if causa == "demone" and _ha_eff(i, "protetto_monaco"):
			_storia("Il Monaco protegge %s." % nome(i))
			return false
		if di_notte and _ha_eff(i, "protetto_oste"):
			_storia("L'Oste protegge %s." % nome(i))
			return false
		if ruolo(i) == "sailor" and not guasto(i):
			_storia("%s (Marinaio) non può morire." % nome(i))
			return false
		var tl := trova("tea_lady", false)
		if tl >= 0 and not guasto(tl) and i in vicini_vivi(tl):
			var vv := vicini_vivi(tl)
			var tutti_buoni := true
			for j in vv:
				if male(j):
					tutti_buoni = false
			if tutti_buoni and vv.size() == 2:
				_storia("La Donna del Tè protegge %s." % nome(i))
				return false
		if ha(i, "fool") and ruolo(i) != "drunk" and not guasto(i) and not G(i)["usato"].get("fool", false):
			G(i)["usato"]["fool"] = true
			_storia("%s (Matto) scampa alla morte." % nome(i))
			return false
		if causa == "esecuzione":
			var da_i := _da_eff(i, "avvocato")
			if da_i >= 0 and not guasto(da_i):
				_storia("L'Avvocato del Diavolo salva %s dall'esecuzione." % nome(i))
				return false
			var pac := trova("pacifist", false)
			if pac >= 0 and not guasto(pac) and not male(i) and rng.randf() < 0.4:
				_storia("Il Pacifista: %s sopravvive all'esecuzione." % nome(i))
				return false
		if causa == "demone" and di_notte and ruolo(i) == "mayor" and not guasto(i) and rng.randf() < 0.5:
			var altro := _altro([i, demone()], func(j): return vivo(j) and not male(j))
			if altro >= 0:
				_storia("Il Demone attacca il Sindaco, ma muore %s al suo posto." % nome(altro))
				var ok: bool = await uccidi(altro, "narratore")
				return ok
	if ruolo(i) == "zombuul" and not S["zombuul"] and causa != "assassino":
		S["zombuul"] = true
		G(i)["pm"] = true
		_storia("%s (Zombuul) sembra morto, ma non lo è." % nome(i))
		_morte_pubblica(i, causa)
		return true
	await _muore(i, causa, da)
	return true

func _da_eff(i: int, t: String) -> int:
	for e in S["eff"]:
		if e["t"] == t and int(e["p"]) == i:
			return trova(str(e["da"]), false)
	return -1

func _morte_pubblica(i: int, causa: String) -> void:
	if S["fase"] == "notte":
		S["morti_notte"].append(i)
	else:
		S["morti_oggi"].append(i)
		evento.emit({"t": "morte", "p": i, "causa": causa})
		_diario("%s è morto." % nome(i) if causa != "esecuzione" else "%s è stato giustiziato." % nome(i))
	cambiato.emit()

func _muore(i: int, causa: String, da: int) -> void:
	var g := G(i)
	g["vivo"] = false
	g["pm"] = false
	_morte_pubblica(i, causa)
	var r := ruolo(i)
	_storia("Muore %s (%s): %s." % [nome(i), Dati.nome(r), causa])
	# Nonna
	var nonna := trova("grandmother", false)
	if nonna >= 0 and i == S["nipote"] and causa == "demone" and not guasto(nonna):
		await uccidi(nonna, "abilita")
	# Saggio, Ammaestratore di Corvi
	if ha(i, "sage") and causa == "demone":
		S["saggio"] = i
	if ha(i, "ravenkeeper") and S["fase"] == "notte":
		S["corvo"] = i
	# Innocente
	if r == "sweetheart" and not guasto(i):
		var b := _altro([i], func(j): return vivo(j) and not male(j))
		if b >= 0:
			_eff("ubriaco", b, "", "sweetheart")
	# Figlia della Luna, Imbranato: scelgono quando scoprono di essere morti
	if r in ["moonchild", "klutz"]:
		S["luna"][str(i)] = r
	if r == "barber":
		S["barbiere"] = true
	# Menestrello
	if causa == "esecuzione" and Dati.tipo(r) == "scagnozzo":
		var mi := trova("minstrel", false)
		if mi >= 0 and not guasto(mi):
			for j in S["n"]:
				if j != mi:
					_eff("ubriaco", j, "c%d" % (int(S["giorno"]) + 1), "minstrel")
			_storia("Il Menestrello fa ubriacare tutti.")
	# Padrino: un Forestiero morto oggi
	if Dati.tipo(r) == "forestiero" and S["fase"] != "notte":
		S["padrino"] = true
	# Santo, gemello buono
	if causa == "esecuzione":
		if r == "saint" and not guasto(i):
			_vince("male", "è stato giustiziato il Santo.")
			return
		if S["gemelli"].size() == 2 and i == S["gemelli"][1] and _gemelli_attivi():
			_vince("male", "è stato giustiziato il gemello Buono.")
			return
	# morte del Demone: la Donna Scarlatta prende il suo posto
	if Dati.tipo(r) == "demone":
		var sw := trova("scarlet_woman", false)
		if sw >= 0 and not guasto(sw) and vivi().size() + 1 >= 5:
			_cambia_ruolo(sw, r)
			informa(sw, "Il Demone è morto: ora sei tu il %s." % Dati.nome(r), {"t": "sei", "r": r})
			_storia("La Donna Scarlatta diventa il Demone.")
			return
	controlla_vittoria(causa == "esecuzione" and Dati.tipo(r) == "demone")

func _gemelli_attivi() -> bool:
	var et: int = S["gemelli"][0]
	return ruolo(et) == "evil_twin" and not guasto(et)

func _cambia_ruolo(i: int, r: String, allineamento := "") -> void:
	var g := G(i)
	g["ruolo"] = r
	g["crede"] = r
	if allineamento != "":
		g["all"] = allineamento
	elif Dati.tipo(r) == "demone":
		g["all"] = "male"
	cambiato.emit()

func resuscita(i: int) -> void:
	G(i)["vivo"] = true
	G(i)["pm"] = false
	G(i)["fantasma"] = true
	evento.emit({"t": "vita", "p": i})
	cambiato.emit()

# ======================================================================== notte
func notte() -> void:
	S["giorno"] = int(S["giorno"]) + 1
	S["fase"] = "notte"
	S["morti_notte"] = []
	S["svegliati"] = []
	S["corvo"] = -1
	S["saggio"] = -1
	S["salta_demone"] = false
	S["crea_demone"] = false
	var prima: bool = S["giorno"] == 1
	evento.emit({"t": "scena", "scena": "notte", "giorno": S["giorno"]})
	if prima:
		await narra("Cala la prima notte su Ravenswood Bluff. Chiudete gli occhi e guardate solo il vostro telefono.", "notte", "Prima notte", 5.0)
	else:
		await narra("Cala la notte. Chiudete gli occhi: il Narratore sveglierà chi deve agire, sul suo telefono.", "notte", "Notte %d" % S["giorno"], 4.0)
	for passo in Dati.ordine(S["ed"], "prima" if prima else "altre"):
		if S["vince"] != "":
			return
		await _passo(passo, prima)
	# morti arbitrarie (la Megera ha creato un Demone)
	if S["crea_demone"] and rng.randf() < 0.5:
		var v := _altro([], func(j): return vivo(j) and not male(j))
		if v >= 0:
			await uccidi(v, "narratore")
	# Aggiustatutto: può morire in qualunque momento
	var tk := trova("tinker", false)
	if tk >= 0 and not guasto(tk) and S["giorno"] >= 3 and rng.randf() < 0.18:
		await uccidi(tk, "narratore")
	_scadenze("a%d" % S["giorno"])
	if S["vince"] == "":
		await _alba()

func _passo(id: String, prima: bool) -> void:
	if id == "minion_info":
		await _info_scagnozzi()
		return
	if id == "demon_info":
		await _info_demone()
		return
	var chi := []
	for i in S["n"]:
		if ha(i, id):
			chi.append(i)
	# il Lunatico si sveglia come se fosse il Demone
	for i in chi:
		await _agisci(i, id, prima)

## i morti non si svegliano (salvo eccezioni)
func _sveglio(i: int, id: String) -> bool:
	if vivo(i):
		return true
	if id == "ravenkeeper" and S["corvo"] == i:
		return true
	if id == "sage" and S["saggio"] == i:
		return true
	if id in ["moonchild", "barber", "assassin", "godfather", "devils_advocate", "poisoner", "spy", "witch", "cerenovus", "pit_hag"] and _vigor_tiene(i):
		return true
	return false

func _vigor_tiene(i: int) -> bool:
	return _ha_eff(i, "vigor")

func _sveglia(i: int) -> void:
	if not i in S["svegliati"]:
		S["svegliati"].append(i)

func _agisci(i: int, id: String, prima: bool) -> void:
	if not _sveglio(i, id):
		return
	var falsa := info_false(i)
	var rotto := guasto(i)
	match id:
		# ------------------------------------------------------------ Trouble Brewing
		"poisoner":
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Avvelenatore", "Scegli un giocatore: sarà avvelenato stanotte e domani.", 1, func(j): return vivo(j))
			if t.size() > 0 and not rotto:
				_eff("veleno", t[0], "c%d" % S["giorno"], "poisoner")
				_storia("L'Avvelenatore avvelena %s." % nome(t[0]))
			_anomalia(i)
		"spy":
			_sveglia(i)
			informa(i, "Guardi il Grimorio:\n" + grimorio_testo(), {"t": "grimorio"})
		"washerwoman", "librarian", "investigator":
			_sveglia(i)
			var tipo: String = {"washerwoman": "cittadino", "librarian": "forestiero", "investigator": "scagnozzo"}[id]
			_info_coppia(i, tipo, falsa)
			_anomalia(i)
		"chef":
			_sveglia(i)
			var c := _conta_coppie()
			if falsa:
				c = _numero_falso(c, 0, 3)
			informa(i, "Coppie di giocatori Malvagi seduti vicini: %d." % c, {"t": "cuoco", "n": c})
			_anomalia(i)
		"empath":
			_sveglia(i)
			if vivo(i):
				var vv := vicini_vivi(i)
				var c := 0
				for j in vv:
					if reg_male(j):
						c += 1
				if falsa:
					c = _numero_falso(c, 0, 2)
				informa(i, "Dei tuoi vicini vivi (%s), %d %s Malvagi." % [_nomi(vv), c, "è" if c == 1 else "sono"], {"t": "vicini", "l": vv, "n": c})
				_anomalia(i)
		"fortune_teller":
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Indovino", "Scegli 2 giocatori: scoprirai se uno dei due è il Demone.", 2, func(_j): return true)
			if t.size() == 2:
				var si := false
				for j in t:
					if reg_demone(j) or j == S["aringa"]:
						si = true
				if falsa:
					si = not si if rng.randf() < 0.8 else si
				informa(i, "%s e %s: %s" % [nome(t[0]), nome(t[1]), "SÌ, uno dei due è il Demone." if si else "NO, nessuno dei due è il Demone."],
					{"t": "demone_fra", "l": t, "si": si})
				_anomalia(i)
		"butler":
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Maggiordomo", "Scegli il tuo padrone (non te stesso): domani potrai votare solo se vota anche lui.", 1, func(j): return j != i)
			if t.size() > 0:
				G(i)["padrone"] = t[0]
				informa(i, "Il tuo padrone è %s." % nome(t[0]))
		"monk":
			if prima:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Monaco", "Scegli un giocatore (non te stesso): stanotte sarà al sicuro dal Demone.", 1, func(j): return j != i and vivo(j))
			if t.size() > 0 and not rotto:
				_eff("protetto_monaco", t[0], "a%d" % S["giorno"], "monk")
			_anomalia(i)
		"scarlet_woman":
			pass
		"imp":
			if prima or ruolo(i) != "imp" or S["salta_demone"]:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Diavolo", "Scegli un giocatore: morirà. Se scegli te stesso, uno Scagnozzo diventa il Diavolo.", 1, func(j): return vivo(j))
			if t.size() > 0 and not rotto:
				if t[0] == i:
					var sc := []
					for j in scagnozzi():
						if vivo(j):
							sc.append(j)
					if not sc.is_empty():
						var nuovo: int = sc[rng.randi() % sc.size()]
						var sw := trova("scarlet_woman", false)
						if sw >= 0 and vivo(sw):
							nuovo = sw
						_cambia_ruolo(nuovo, "imp")
						informa(nuovo, "Il Diavolo si è ucciso: ora sei tu il Diavolo.", {"t": "sei", "r": "imp"})
						_storia("Il Diavolo passa il testimone a %s." % nome(nuovo))
						G(i)["vivo"] = false
						S["morti_notte"].append(i)
					else:
						await uccidi(i, "demone", i)
				else:
					await uccidi(t[0], "demone", i)
			_lunatico_svela(t)
		"ravenkeeper":
			if S["corvo"] != i:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Ammaestratore di Corvi", "Sei morto stanotte. Scegli un giocatore: scoprirai il suo personaggio.", 1, func(j): return j != i)
			if t.size() > 0:
				var r := reg_ruolo(t[0])
				if falsa:
					r = _ruolo_falso(r)
				informa(i, "%s è: %s." % [nome(t[0]), Dati.nome(r)], {"t": "ruolo", "p": t[0], "r": r})
				_anomalia(i)
		"undertaker":
			if prima:
				return
			var gi := str(int(S["giorno"]) - 1)
			if not S["giustiziato"].has(gi):
				return
			_sveglia(i)
			var p := int(S["giustiziato"][gi])
			var r := reg_ruolo(p)
			if falsa:
				r = _ruolo_falso(r)
			informa(i, "Il giustiziato di oggi, %s, era: %s." % [nome(p), Dati.nome(r)], {"t": "ruolo", "p": p, "r": r})
			_anomalia(i)
		# ------------------------------------------------------------ Bad Moon Rising
		"sailor":
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Marinaio", "Scegli un giocatore vivo: uno di voi due sarà ubriaco fino al crepuscolo.", 1, func(j): return vivo(j))
			if t.size() > 0 and not rotto:
				var ub: int = t[0]
				if t[0] != i and male(t[0]) == false and rng.randf() < 0.3:
					ub = i
				_eff("ubriaco", ub, "c%d" % S["giorno"], "sailor")
				_goon(t[0], i)
			_anomalia(i)
		"courtier":
			if G(i)["usato"].get("courtier", false):
				return
			_sveglia(i)
			if await _si_no(i, "Cortigiano", "Vuoi usare la tua abilità stanotte? (una volta per partita)"):
				G(i)["usato"]["courtier"] = true
				var r := await _scegli_personaggio(i, "Cortigiano", "Scegli un personaggio: sarà ubriaco per 3 notti e 3 giorni.", Dati.copione(S["ed"]))
				var t := trova(r)
				if t >= 0 and not rotto:
					_eff("ubriaco", t, "c%d" % (int(S["giorno"]) + 2), "courtier")
					_storia("Il Cortigiano fa ubriacare %s." % nome(t))
				_anomalia(i)
		"innkeeper":
			if prima:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Oste", "Scegli 2 giocatori: stanotte non possono morire, ma uno dei due sarà ubriaco fino al crepuscolo.", 2, func(j): return vivo(j))
			if t.size() == 2 and not rotto:
				for j in t:
					_eff("protetto_oste", j, "a%d" % S["giorno"], "innkeeper")
				_eff("ubriaco", t[rng.randi() % 2], "c%d" % S["giorno"], "innkeeper")
				_goon(t[0], i)
			_anomalia(i)
		"gambler":
			if prima:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Scommettitore", "Scegli un giocatore e poi indovina il suo personaggio: se sbagli, muori.", 1, func(j): return vivo(j) and j != i)
			if t.size() > 0:
				var r := await _scegli_personaggio(i, "Scommettitore", "Che personaggio è %s?" % nome(t[0]), Dati.copione(S["ed"]))
				if r != ruolo(t[0]) and not rotto:
					await uccidi(i, "abilita")
				_goon(t[0], i)
		"devils_advocate":
			_sveglia(i)
			var ult := int(S["ultimo"].get("da", -1))
			var t := await _scegli_giocatori(i, "Avvocato del Diavolo", "Scegli un giocatore vivo (non lo stesso della notte scorsa): se domani viene giustiziato, non muore.", 1, func(j): return vivo(j) and j != ult)
			if t.size() > 0:
				S["ultimo"]["da"] = t[0]
				if not rotto:
					_eff("avvocato", t[0], "c%d" % S["giorno"], "devils_advocate")
				_goon(t[0], i)
			_anomalia(i)
		"exorcist":
			if prima:
				return
			_sveglia(i)
			var ult := int(S["ultimo"].get("ex", -1))
			var t := await _scegli_giocatori(i, "Esorcista", "Scegli un giocatore (diverso dalla notte scorsa): se è il Demone, stanotte non si sveglia.", 1, func(j): return j != ult and vivo(j))
			if t.size() > 0:
				S["ultimo"]["ex"] = t[0]
				if tipo_di(t[0]) == "demone" and not rotto:
					S["salta_demone"] = true
					informa(t[0], "L'Esorcista ti ha scelto: è %s. Stanotte non ti svegli." % nome(i), {"t": "esorcista", "p": i})
					_storia("L'Esorcista blocca il Demone.")
				_goon(t[0], i)
			_anomalia(i)
		"lunatic":
			if ruolo(i) != "lunatic":
				return
			_sveglia(i)
			if prima:
				return
			var dem: String = G(i)["crede"]
			var quanti := 2 if dem == "shabaloth" else 1
			var t := await _scegli_giocatori(i, Dati.nome(dem), "Scegli chi attaccare stanotte.", quanti, func(j): return vivo(j))
			S["lunatico_scelte"] = t
			var d := demone()
			if d >= 0 and t.size() > 0:
				informa(d, "Il Lunatico (%s) stanotte ha scelto: %s." % [nome(i), _nomi(t)], {"t": "lunatico", "p": i, "l": t})
		"zombuul":
			if prima or ruolo(i) != "zombuul" or S["salta_demone"]:
				return
			if S.get("morti_ieri", []).size() > 0:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Zombuul", "Oggi non è morto nessuno: scegli un giocatore, morirà.", 1, func(j): return vivo(j) and j != i)
			if t.size() > 0 and not rotto:
				await uccidi(t[0], "demone", i)
		"pukka":
			if ruolo(i) != "pukka" or S["salta_demone"]:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Pukka", "Scegli un giocatore: sarà avvelenato. Chi avevi scelto prima muore.", 1, func(j): return vivo(j))
			var prec := int(S["pukka"])
			_togli_eff("pukka")
			if prec >= 0 and not rotto:
				await uccidi(prec, "demone", i)
			if t.size() > 0:
				S["pukka"] = t[0]
				if not rotto:
					_eff("veleno", t[0], "", "pukka")
		"shabaloth":
			if prima or ruolo(i) != "shabaloth" or S["salta_demone"]:
				return
			_sveglia(i)
			# può rigurgitare un morto della notte scorsa
			for j in S["shab"]:
				if not vivo(j) and rng.randf() < 0.2:
					resuscita(j)
					_storia("Lo Shabaloth rigurgita %s." % nome(j))
					break
			var t := await _scegli_giocatori(i, "Shabaloth", "Scegli 2 giocatori: moriranno.", 2, func(j): return vivo(j))
			S["shab"] = t
			if not rotto:
				for j in t:
					await uccidi(j, "demone", i)
		"po":
			if prima or ruolo(i) != "po" or S["salta_demone"]:
				return
			_sveglia(i)
			var carica: bool = S["po_carica"]
			var quanti := 3 if carica else 1
			var t := await _scegli_giocatori(i, "Po", ("Hai caricato: scegli 3 giocatori, moriranno." if carica else "Scegli un giocatore (o nessuno, per caricare: la prossima volta ne sceglierai 3)."), quanti, func(j): return vivo(j), 0 if not carica else -1)
			S["po_carica"] = t.is_empty() and not carica
			if not rotto:
				for j in t:
					await uccidi(j, "demone", i)
		"assassin":
			if prima or G(i)["usato"].get("assassin", false):
				return
			_sveglia(i)
			if await _si_no(i, "Assassino", "Vuoi uccidere qualcuno stanotte? (una volta per partita)"):
				G(i)["usato"]["assassin"] = true
				var t := await _scegli_giocatori(i, "Assassino", "Scegli un giocatore: morirà, qualunque cosa accada.", 1, func(j): return vivo(j))
				if t.size() > 0 and not rotto:
					await uccidi(t[0], "assassino", i)
				_anomalia(i)
		"godfather":
			if prima:
				_sveglia(i)
				var l := []
				for j in S["n"]:
					if tipo_di(j) == "forestiero":
						l.append(Dati.nome(ruolo(j)))
				informa(i, "Forestieri in gioco: %s." % (", ".join(l) if l.size() > 0 else "nessuno"), {"t": "forestieri"})
				return
			if not S["padrino"]:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Padrino", "Oggi è morto un Forestiero: scegli un giocatore, morirà.", 1, func(j): return vivo(j))
			if t.size() > 0 and not rotto:
				await uccidi(t[0], "abilita", i)
			_anomalia(i)
		"professor":
			if prima or G(i)["usato"].get("professor", false):
				return
			var morti := []
			for j in S["n"]:
				if not vivo(j):
					morti.append(j)
			if morti.is_empty():
				return
			_sveglia(i)
			if await _si_no(i, "Professore", "Vuoi provare a riportare in vita un morto? (una volta per partita)"):
				G(i)["usato"]["professor"] = true
				var t := await _scegli_giocatori(i, "Professore", "Scegli un giocatore morto: se è un Cittadino, torna in vita.", 1, func(j): return not vivo(j))
				if t.size() > 0 and reg_tipo(t[0]) == "cittadino" and not rotto:
					resuscita(t[0])
					S["resuscitati"] = S.get("resuscitati", []) + [t[0]]
				_anomalia(i)
		"gossip":
			if prima:
				return
			if S["pettegolo"].size() > 0 and bool(S["pettegolo"][0]) and not rotto:
				var v := _altro([], func(j): return vivo(j))
				if v >= 0:
					await uccidi(v, "abilita")
			_anomalia(i)
		"tinker":
			pass
		"moonchild":
			var bersaglio := int(S.get("luna_bersaglio", -1))
			if bersaglio >= 0:
				S["luna_bersaglio"] = -1
				if not male(bersaglio) and not guasto(i):
					await uccidi(bersaglio, "abilita")
		"chambermaid":
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Governante", "Scegli 2 giocatori vivi (non te stesso): scoprirai quanti si sono svegliati stanotte per la loro abilità.", 2, func(j): return vivo(j) and j != i)
			if t.size() == 2:
				var c := 0
				for j in t:
					if j in S["svegliati"]:
						c += 1
				if falsa:
					c = _numero_falso(c, 0, 2)
				informa(i, "Di %s e %s, %d si sono svegliati stanotte." % [nome(t[0]), nome(t[1]), c], {"t": "svegli", "l": t, "n": c})
				_goon(t[0], i)
			_anomalia(i)
		"grandmother":
			_sveglia(i)
			var b := _altro([i], func(j): return not male(j))
			if b >= 0:
				S["nipote"] = b
				var r := ruolo(b)
				if falsa:
					r = _ruolo_falso(r)
				informa(i, "Tuo nipote è %s: %s." % [nome(b), Dati.nome(r)], {"t": "ruolo", "p": b, "r": r})
				_anomalia(i)
		# ------------------------------------------------------------ Sects & Violets
		"philosopher":
			if G(i)["usato"].get("philosopher", false):
				return
			_sveglia(i)
			if await _si_no(i, "Filosofo", "Vuoi prendere l'abilità di un personaggio Buono? (una volta per partita)"):
				G(i)["usato"]["philosopher"] = true
				var buoni := []
				for c in Dati.copione(S["ed"]):
					if Dati.buono(c) and c != "philosopher":
						buoni.append(c)
				var r := await _scegli_personaggio(i, "Filosofo", "Scegli un personaggio Buono: ottieni la sua abilità.", buoni)
				if r != "" and not rotto:
					G(i)["extra"] = r
					var t := trova(r)
					if t >= 0:
						_eff("ubriaco", t, "", "philosopher")
					informa(i, "Ora hai l'abilità: %s." % Dati.nome(r), {"t": "filosofo", "r": r})
					# se è un'abilità della prima notte la usa subito
					if r in ["washerwoman", "librarian", "investigator", "chef", "clockmaker", "grandmother"]:
						await _agisci(i, r, true)
				_anomalia(i)
		"snake_charmer":
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Ammaliatore di Serpenti", "Scegli un giocatore vivo: se è il Demone, vi scambiate personaggio e allineamento.", 1, func(j): return vivo(j) and j != i)
			if t.size() > 0 and tipo_di(t[0]) == "demone" and not rotto:
				var d: int = t[0]
				var rd := ruolo(d)
				_cambia_ruolo(i, rd, "male")
				_cambia_ruolo(d, "snake_charmer", "bene")
				_eff("veleno", d, "", "snake_charmer")
				informa(i, "Hai ammaliato il Demone: ora sei tu il %s (Malvagio)." % Dati.nome(rd), {"t": "sei", "r": rd})
				informa(d, "L'Ammaliatore ti ha preso il posto: ora sei l'Ammaliatore di Serpenti (Buono), ma avvelenato.", {"t": "sei", "r": "snake_charmer"})
				_storia("L'Ammaliatore di Serpenti scambia il posto con il Demone.")
			_anomalia(i)
		"evil_twin":
			if not prima:
				return
			_sveglia(i)
			var b := _altro([i], func(j): return not male(j))
			if b >= 0:
				S["gemelli"] = [i, b]
				informa(i, "Il tuo gemello Buono è %s (%s)." % [nome(b), Dati.nome(ruolo(b))], {"t": "gemello", "p": b})
				informa(b, "Hai un gemello Malvagio: %s (%s). Il Bene non può vincere finché siete vivi entrambi." % [nome(i), Dati.nome(ruolo(i))], {"t": "gemello", "p": i, "male": true})
		"witch":
			if vivi().size() <= 3:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Strega", "Scegli un giocatore: se domani accusa qualcuno, muore.", 1, func(j): return vivo(j))
			if t.size() > 0 and not rotto:
				_eff("maledetto", t[0], "c%d" % S["giorno"], "witch")
			_anomalia(i)
		"cerenovus":
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Ipnotista", "Scegli un giocatore: domani dovrà sostenere di essere il personaggio che sceglierai.", 1, func(j): return vivo(j))
			if t.size() > 0:
				var buoni := []
				for c in Dati.copione(S["ed"]):
					if Dati.buono(c):
						buoni.append(c)
				var r := await _scegli_personaggio(i, "Ipnotista", "Di quale personaggio Buono deve essere «Ossessionato» %s?" % nome(t[0]), buoni)
				if r != "" and not rotto:
					S["pazzi"][str(t[0])] = r
					informa(t[0], "L'Ipnotista ti ha scelto: oggi devi sostenere di essere %s (dichiaralo dal telefono), o potresti essere giustiziato." % Dati.nome(r), {"t": "pazzo", "r": r})
				_anomalia(i)
		"pit_hag":
			if prima:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Megera", "Scegli un giocatore: diventerà un personaggio che non è in gioco.", 1, func(j): return vivo(j))
			if t.size() > 0:
				var liberi := []
				for c in Dati.copione(S["ed"]):
					if not in_gioco(c):
						liberi.append(c)
				var r := await _scegli_personaggio(i, "Megera", "Quale personaggio (non in gioco) diventa %s?" % nome(t[0]), liberi)
				if r != "" and not rotto:
					var vecchio := ruolo(t[0])
					_cambia_ruolo(t[0], r, "male" if Dati.tipo(r) == "demone" else G(t[0])["all"])
					informa(t[0], "La Megera ti ha trasformato: ora sei %s." % Dati.nome(r), {"t": "sei", "r": r})
					if Dati.tipo(r) == "demone":
						S["crea_demone"] = true
						# il vecchio Demone resta tale: due Demoni in gioco
					_storia("La Megera trasforma %s da %s in %s." % [nome(t[0]), Dati.nome(vecchio), Dati.nome(r)])
				_anomalia(i)
		"fang_gu", "vigormortis", "no_dashii", "vortox":
			if prima or ruolo(i) != id or S["salta_demone"]:
				return
			_sveglia(i)
			var t := await _scegli_giocatori(i, Dati.nome(id), "Scegli un giocatore: morirà.", 1, func(j): return vivo(j))
			if t.size() > 0 and not rotto:
				var b: int = t[0]
				if id == "fang_gu" and tipo_di(b) == "forestiero" and not S["fang"]:
					S["fang"] = true
					_cambia_ruolo(b, "fang_gu", "male")
					informa(b, "Il Fang Gu ti ha scelto: ora sei tu il Fang Gu (Malvagio).", {"t": "sei", "r": "fang_gu"})
					_storia("Il Fang Gu salta su %s." % nome(b))
					await uccidi(i, "abilita")
				else:
					var era_scagnozzo := tipo_di(b) == "scagnozzo"
					var morto: bool = await uccidi(b, "demone", i)
					if id == "vigormortis" and morto and era_scagnozzo:
						_eff("vigor", b, "", "vigormortis")
						var cv := _cittadini_vicini(b)
						if cv.size() > 0:
							_eff("veleno", cv[rng.randi() % cv.size()], "", "vigormortis")
			_lunatico_svela(t)
		"barber":
			if not S["barbiere"]:
				return
			S["barbiere"] = false
			var d := demone()
			if d < 0 or not vivo(d):
				return
			if await _si_no(d, "Barbiere", "Il Barbiere è morto: vuoi scambiare i personaggi di 2 giocatori (non Demoni)?"):
				var t := await _scegli_giocatori(d, "Barbiere", "Scegli 2 giocatori: si scambiano il personaggio.", 2, func(j): return tipo_di(j) != "demone")
				if t.size() == 2:
					var r0 := ruolo(t[0]); var r1 := ruolo(t[1])
					var a0: String = G(t[0])["all"]; var a1: String = G(t[1])["all"]
					_cambia_ruolo(t[0], r1, a0)
					_cambia_ruolo(t[1], r0, a1)
					informa(t[0], "Il Barbiere ti ha cambiato personaggio: ora sei %s." % Dati.nome(r1), {"t": "sei", "r": r1})
					informa(t[1], "Il Barbiere ti ha cambiato personaggio: ora sei %s." % Dati.nome(r0), {"t": "sei", "r": r0})
		"sage":
			if S["saggio"] != i:
				return
			_sveglia(i)
			var d := demone()
			var altro := _altro([d, i])
			var coppia := [d, altro]
			if falsa:
				coppia = [_altro([d, i]), _altro([d, i])]
			coppia.shuffle()
			informa(i, "Il Demone ti ha ucciso: è %s oppure %s." % [nome(coppia[0]), nome(coppia[1])], {"t": "demone_fra", "l": coppia, "si": not falsa})
		"clockmaker":
			_sveglia(i)
			var c := _passi_orologiaio()
			if falsa:
				c = _numero_falso(c, 1, max(1, S["n"] / 2))
			informa(i, ("Dal Demone allo Scagnozzo più vicino c'è %d passo." if c == 1 else "Dal Demone allo Scagnozzo più vicino ci sono %d passi.") % c, {"t": "orologio", "n": c})
			_anomalia(i)
		"dreamer":
			_sveglia(i)
			var t := await _scegli_giocatori(i, "Sognatore", "Scegli un giocatore (non te stesso): scoprirai 2 personaggi, uno è il suo.", 1, func(j): return j != i)
			if t.size() > 0:
				var vero := reg_ruolo(t[0])
				var altro := ""
				var opp_buono := not Dati.buono(vero)
				var pool := []
				for c in Dati.copione(S["ed"]):
					if Dati.buono(c) == opp_buono and c != vero:
						pool.append(c)
				altro = pool[rng.randi() % pool.size()]
				var due := [vero, altro]
				if falsa:
					var pool2 := []
					for c in Dati.copione(S["ed"]):
						if c != vero:
							pool2.append(c)
					pool2.shuffle()
					var b := ""; var m := ""
					for c in pool2:
						if Dati.buono(c) and b == "":
							b = c
						elif not Dati.buono(c) and m == "":
							m = c
					due = [b, m]
				due.shuffle()
				informa(i, "%s è %s oppure %s." % [nome(t[0]), Dati.nome(due[0]), Dati.nome(due[1])], {"t": "sogno", "p": t[0], "l": due})
				_anomalia(i)
		"mathematician":
			_sveglia(i)
			var c := int(S["anomalie"])
			if falsa:
				c = _numero_falso(c, 0, 3)
			informa(i, "Abilità che hanno funzionato in modo anomalo: %d." % c, {"t": "anomalie", "n": c})
			S["anomalie"] = 0
		"flowergirl":
			if prima:
				return
			_sveglia(i)
			var si: bool = S["demone_vota"]
			if falsa:
				si = not si
			informa(i, "Oggi il Demone %s." % ("ha votato" if si else "non ha votato"), {"t": "fioraia", "si": si})
			_anomalia(i)
		"town_crier":
			if prima:
				return
			_sveglia(i)
			var si: bool = S["scagnozzo_accusa"]
			if falsa:
				si = not si
			informa(i, "Oggi %s." % ("uno Scagnozzo ha accusato qualcuno" if si else "nessuno Scagnozzo ha accusato"), {"t": "banditore", "si": si})
			_anomalia(i)
		"oracle":
			if prima:
				return
			_sveglia(i)
			var c := 0
			for j in S["n"]:
				if not vivo(j) and reg_male(j):
					c += 1
			if falsa:
				c = _numero_falso(c, 0, 4)
			informa(i, "Giocatori morti Malvagi: %d." % c, {"t": "oracolo", "n": c})
			_anomalia(i)
		"seamstress":
			if G(i)["usato"].get("seamstress", false):
				return
			_sveglia(i)
			if await _si_no(i, "Sarta", "Vuoi usare la tua abilità stanotte? (una volta per partita)"):
				G(i)["usato"]["seamstress"] = true
				var t := await _scegli_giocatori(i, "Sarta", "Scegli 2 giocatori (non te stesso): scoprirai se hanno lo stesso allineamento.", 2, func(j): return j != i)
				if t.size() == 2:
					var uguale := reg_male(t[0]) == reg_male(t[1])
					if falsa:
						uguale = not uguale
					informa(i, "%s e %s %s." % [nome(t[0]), nome(t[1]), "hanno lo stesso allineamento" if uguale else "hanno allineamenti diversi"], {"t": "sarta", "l": t, "si": uguale})
				_anomalia(i)
		"juggler":
			if prima or int(S["giorno"]) != 2:
				return
			var dati: Dictionary = S["giocoliere"].get(str(i), {})
			if dati.is_empty():
				return
			_sveglia(i)
			var c := 0
			for k in dati:
				if reg_ruolo(int(k)) == str(dati[k]):
					c += 1
			if falsa:
				c = _numero_falso(c, 0, dati.size())
			informa(i, "Ieri hai indovinato %d personaggi." % c, {"t": "giocoliere", "n": c})
			_anomalia(i)
		_:
			pass

func _goon(b: int, chi: int) -> void:
	if ruolo(b) != "goon" or guasto(b) or G(b)["usato"].get("goon%d" % S["giorno"], false):
		return
	G(b)["usato"]["goon%d" % S["giorno"]] = true
	_eff("ubriaco", chi, "c%d" % S["giorno"], "goon")
	G(b)["all"] = G(chi)["all"]
	informa(b, "Lo Sgherro ha cambiato squadra: ora sei %s." % ("Buono" if G(b)["all"] == "bene" else "Malvagio"), {"t": "allineamento", "a": G(b)["all"]})

func _lunatico_svela(_t: Array) -> void:
	pass

func _info_scagnozzi() -> void:
	if S["n"] < 7:
		return
	var d := demone()
	var sc := scagnozzi()
	for i in sc:
		_sveglia(i)
		var altri := []
		for j in sc:
			if j != i:
				altri.append(nome(j))
		informa(i, "Il Demone è %s.%s" % [nome(d), (" Gli altri Scagnozzi: %s." % ", ".join(altri)) if altri.size() > 0 else ""],
			{"t": "squadra", "demone": d, "scagnozzi": sc})

func _info_demone() -> void:
	var d := demone()
	var sc := scagnozzi()
	var lun := trova("lunatic")
	if S["n"] >= 7:
		informa(d, "I tuoi Scagnozzi: %s. Personaggi Buoni non in gioco (bluff): %s." % [_nomi(sc), _nomi_ruoli(S["bluff"])],
			{"t": "squadra", "demone": d, "scagnozzi": sc, "bluff": S["bluff"]})
	else:
		informa(d, "Personaggi Buoni non in gioco (bluff): %s." % _nomi_ruoli(S["bluff"]), {"t": "bluff", "bluff": S["bluff"]})
	_sveglia(d)
	if lun >= 0:
		informa(d, "C'è un Lunatico che crede di essere il Demone: è %s." % nome(lun), {"t": "lunatico", "p": lun})
		var finti := []
		for k in sc.size():
			var f := _altro([lun] + finti)
			if f >= 0:
				finti.append(f)
		var bl := []
		for c in Dati.copione(S["ed"]):
			if Dati.buono(c) and bl.size() < 3 and rng.randf() < 0.3:
				bl.append(c)
		if S["n"] >= 7:
			informa(lun, "I tuoi Scagnozzi: %s. Bluff: %s." % [_nomi(finti), _nomi_ruoli(bl)], {"t": "squadra", "demone": lun, "scagnozzi": finti, "bluff": bl})
		else:
			informa(lun, "Bluff: %s." % _nomi_ruoli(bl), {"t": "bluff", "bluff": bl})

func _info_coppia(i: int, tipo: String, falsa: bool) -> void:
	var nomi_t := {"cittadino": "Cittadino", "forestiero": "Forestiero", "scagnozzo": "Scagnozzo"}
	var cand := []
	for j in S["n"]:
		if j != i and reg_tipo(j) == tipo:
			cand.append(j)
	if falsa:
		# informazione falsa ma credibile
		var l := Dati.del_tipo(S["ed"], tipo)
		var r: String = l[rng.randi() % l.size()]
		var a := _altro([i]); var b := _altro([i, a])
		informa(i, "Uno tra %s e %s è: %s." % [nome(a), nome(b), Dati.nome(r)], {"t": "tra", "l": [a, b], "r": r})
		return
	if cand.is_empty():
		if tipo == "forestiero":
			informa(i, "Non ci sono Forestieri in gioco.", {"t": "nessuno", "tipo": tipo})
			return
		var a := _altro([i]); var b := _altro([i, a])
		var l := Dati.del_tipo(S["ed"], tipo)
		informa(i, "Uno tra %s e %s è: %s." % [nome(a), nome(b), Dati.nome(l[0])], {"t": "tra", "l": [a, b], "r": l[0]})
		return
	var v: int = cand[rng.randi() % cand.size()]
	var r := reg_ruolo(v) if reg_tipo(v) == tipo else ruolo(v)
	if Dati.tipo(r) != tipo:
		var l := Dati.del_tipo(S["ed"], tipo)
		r = l[rng.randi() % l.size()]
	var altro := _altro([i, v])
	var coppia := [v, altro]
	coppia.shuffle()
	informa(i, "Uno tra %s e %s è: %s." % [nome(coppia[0]), nome(coppia[1]), Dati.nome(r)], {"t": "tra", "l": coppia, "r": r})

func _conta_coppie() -> int:
	var c := 0
	var n: int = S["n"]
	for i in n:
		if reg_male(i) and reg_male((i + 1) % n):
			c += 1
	return c

func _passi_orologiaio() -> int:
	var d := demone()
	var n: int = S["n"]
	var best := n
	for j in scagnozzi():
		var k := absi(j - d)
		best = mini(best, mini(k, n - k))
	return best

func _numero_falso(vero: int, lo: int, hi: int) -> int:
	var l := []
	for k in range(lo, hi + 1):
		if k != vero:
			l.append(k)
	if l.is_empty():
		return vero
	return l[rng.randi() % l.size()]

func _ruolo_falso(r: String) -> String:
	var l := Dati.copione(S["ed"])
	l.erase(r)
	return l[rng.randi() % l.size()]

func _nomi(l: Array) -> String:
	var s := []
	for i in l:
		s.append(nome(int(i)))
	return ", ".join(s) if s.size() > 0 else "nessuno"

func _nomi_ruoli(l: Array) -> String:
	var s := []
	for r in l:
		s.append(Dati.nome(str(r)))
	return ", ".join(s)

func grimorio_testo() -> String:
	var r := []
	for i in S["n"]:
		var st := []
		if not vivo(i):
			st.append("morto")
		if avvelenato(i):
			st.append("avvelenato")
		if ubriaco(i) and ruolo(i) != "drunk":
			st.append("ubriaco")
		if ruolo(i) == "drunk":
			st.append("crede di essere %s" % Dati.nome(G(i)["crede"]))
		r.append("%s: %s%s" % [nome(i), Dati.nome(ruolo(i)), (" (" + ", ".join(st) + ")") if st.size() > 0 else ""])
	return "\n".join(r)

# ======================================================================== alba e giorno
func _alba() -> void:
	S["fase"] = "alba"
	S["morti_ieri"] = []
	var morti: Array = S["morti_notte"]
	evento.emit({"t": "scena", "scena": "alba", "giorno": S["giorno"]})
	await narra("Il sole sorge su Ravenswood Bluff.", "alba", "Giorno %d" % S["giorno"], 3.5)
	if morti.is_empty():
		await narra("Questa notte non è morto nessuno.", "salvi", "Nessun morto", 4.0)
	else:
		for i in morti:
			evento.emit({"t": "morte", "p": i, "causa": "notte"})
			await narra("Stanotte è morto %s." % nome(i), "morte", "Una vittima", 4.5)
	for k in S.get("resuscitati", []):
		await narra("Un miracolo: %s è tornato in vita!" % nome(int(k)), "alba", "Resurrezione", 4.0)
	S["resuscitati"] = []
	controlla_vittoria()

func giorno() -> void:
	S["fase"] = "giorno"
	S["morti_oggi"] = []
	S["nominati"] = []
	S["hanno_nominato"] = []
	S["blocco"] = {"p": -1, "v": 0}
	S["demone_vota"] = false
	S["scagnozzo_accusa"] = false
	S["padrino"] = false
	S["pettegolo"] = []
	S["dich_oggi"] = {}
	S["voto"] = {}
	S["savant_oggi"] = []
	_comandi.clear()
	evento.emit({"t": "scena", "scena": "giorno", "giorno": S["giorno"]})
	await _scopri_morte()
	if S["vince"] != "":
		return
	await narra("È giorno. Discutete in piazza: chi è il Demone? Dal telefono potete dichiarare un personaggio o usare le abilità pubbliche.", "giorno", "Giorno %d" % S["giorno"], 3.0)
	var finito := false
	while not finito and S["vince"] == "":
		var c := await _prossimo_comando()
		match str(c.get("k", "")):
			"accuse":
				if S["fase"] == "giorno":
					S["fase"] = "accuse"
					await narra("Si aprono le accuse: chi è vivo può accusare un giocatore dal telefono (una volta al giorno).", "voto", "Accuse", 2.5)
			"nomina":
				if S["fase"] == "accuse":
					finito = await _nomina(int(c.get("a", -1)), int(c.get("b", -1)))
			"azione":
				await _azione_giorno(int(c.get("p", -1)), str(c.get("a", "")), c.get("v", []))
			"fine":
				finito = true
	if S["vince"] == "":
		await _crepuscolo()

## Figlia della Luna e Imbranato scelgono appena scoprono di essere morti
func _scopri_morte() -> void:
	for k in S["luna"].keys():
		var i := int(k)
		var r: String = S["luna"][k]
		S["luna"].erase(k)
		if r == "moonchild":
			var t := await _scegli_giocatori(i, "Figlia della Luna", "Sei morta: scegli pubblicamente un giocatore vivo. Se è Buono, stanotte muore.", 1, func(j): return vivo(j))
			if t.size() > 0:
				await narra("La Figlia della Luna, morendo, indica %s." % nome(t[0]), "fantasma", "Figlia della Luna", 3.0)
				if not guasto(i):
					S["luna_bersaglio"] = t[0]
		elif r == "klutz":
			var t := await _scegli_giocatori(i, "Imbranato", "Sei morto: scegli pubblicamente un giocatore vivo. Se è Malvagio, la tua squadra perde!", 1, func(j): return vivo(j))
			if t.size() > 0:
				await narra("L'Imbranato, morendo, indica %s." % nome(t[0]), "fantasma", "Imbranato", 3.0)
				if male(t[0]) and not guasto(i):
					_vince("male", "l'Imbranato ha indicato un giocatore Malvagio.")

func _nomina(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= S["n"] or b >= S["n"]:
		return false
	if not vivo_pubblico(a) or a in S["hanno_nominato"] or b in S["nominati"]:
		return false
	S["hanno_nominato"].append(a)
	S["nominati"].append(b)
	if not S.has("accuse_storia"):
		S["accuse_storia"] = []
	S["accuse_storia"].append([a, b])
	if tipo_di(a) == "scagnozzo":
		S["scagnozzo_accusa"] = true
	evento.emit({"t": "accusa", "a": a, "b": b})
	await narra("%s accusa %s!" % [nome(a), nome(b)], "voto", "Accusa", 3.0)
	# Vergine
	if ha(b, "virgin") and ruolo(b) != "drunk" and not G(b)["usato"].get("virgin", false):
		G(b)["usato"]["virgin"] = true
		if not guasto(b) and reg_tipo(a) == "cittadino":
			await narra("%s ha accusato la Vergine ed è giustiziato all'istante!" % nome(a), "esecuzione", "La Vergine", 4.0)
			S["giustiziato"][str(S["giorno"])] = a
			await uccidi(a, "esecuzione")
			return true
	# Strega
	if _ha_eff(a, "maledetto") and vivi().size() > 3:
		var w := trova("witch", false)
		if w >= 0 and not guasto(w):
			await narra("%s cade a terra: era maledetto dalla Strega!" % nome(a), "veleno", "Maledizione", 3.5)
			await uccidi(a, "abilita")
			if S["vince"] != "":
				return true
	await _votazione(a, b)
	return false

func voti_necessari() -> int:
	return int(ceil(vivi_pubblici().size() / 2.0))

func _votazione(a: int, b: int) -> void:
	S["fase"] = "voto"
	var votanti := []
	for i in S["n"]:
		if vivo_pubblico(i) or bool(G(i)["fantasma"]):
			votanti.append(i)
	S["voto"] = {"a": a, "b": b, "voti": {}, "aperto": true, "serve": voti_necessari()}
	cambiato.emit()
	var r := await chiedi_tutti(votanti, func(p):
		var morto := not vivo_pubblico(p)
		return {"tipo": "voto", "titolo": "Votazione", "testo": "%s è accusato da %s. Vuoi giustiziarlo?%s" % [nome(b), nome(a), " (Sei morto: hai un solo voto per tutta la partita.)" if morto else ""],
			"opz": [{"k": "si", "t": "SÌ"}, {"k": "no", "t": "NO"}], "predef": ["no"], "accusato": b})
	var conta := 0
	var esiti := {}
	# il Maggiordomo vota solo se vota il suo padrone
	for i in votanti:
		var si: bool = r[i].size() > 0 and r[i][0] == "si"
		if si and ha(i, "butler") and not guasto(i) and ruolo(i) != "drunk":
			var pad := int(G(i).get("padrone", -1))
			if pad >= 0 and not (r.get(pad, []).size() > 0 and r[pad][0] == "si"):
				si = false
		if si and not vivo_pubblico(i):
			G(i)["fantasma"] = false
		if si:
			conta += 1
			if tipo_di(i) == "demone":
				S["demone_vota"] = true
		esiti[str(i)] = si
	S["voto"]["voti"] = esiti
	S["voto"]["aperto"] = false
	S["voto"]["conta"] = conta
	var serve := int(S["voto"]["serve"])
	var bl: Dictionary = S["blocco"]
	var prima := int(bl["v"])
	var chi_prima := int(bl["p"])
	var si_nomi := []
	for k in esiti:
		if esiti[k]:
			si_nomi.append(nome(int(k)))
	var esito := ""
	if conta < serve:
		esito = "%s riceve %s, ma ne servivano almeno %d (la metà dei vivi): non va sul patibolo." % [nome(b), _voti(conta), serve]
	elif conta > prima:
		S["blocco"] = {"p": b, "v": conta}
		if chi_prima >= 0:
			esito = "%s riceve %s, più dei %d di %s: ora è %s ad andare sul patibolo." % [nome(b), _voti(conta), prima, nome(chi_prima), nome(b)]
		else:
			esito = "%s riceve %s (ne servivano %d): va sul patibolo. Al tramonto sarà giustiziato, se nessuno prende più voti." % [nome(b), _voti(conta), serve]
	elif conta == prima:
		S["blocco"] = {"p": -1, "v": conta}
		if chi_prima >= 0:
			esito = "%s riceve %s, tanti quanti %s: pareggio, il patibolo resta vuoto." % [nome(b), _voti(conta), nome(chi_prima)]
		else:
			esito = "%s riceve %s: pareggio con l'accusa precedente, il patibolo resta vuoto." % [nome(b), _voti(conta)]
	else:
		esito = "%s riceve %s: bastano, ma %s ne ha già %d. Sul patibolo resta %s." % [nome(b), _voti(conta), nome(chi_prima) if chi_prima >= 0 else "un'accusa precedente", prima, nome(chi_prima) if chi_prima >= 0 else "nessuno"]
	_diario("Hanno votato SÌ per %s: %s." % [nome(b), ", ".join(si_nomi) if si_nomi.size() > 0 else "nessuno"])
	evento.emit({"t": "esito_voto", "b": b, "conta": conta, "voti": esiti})
	await narra(esito, "voto", "Esito del voto", 4.0)
	S["fase"] = "accuse"
	cambiato.emit()

func _azione_giorno(p: int, a: String, v) -> void:
	if p < 0 or p >= S["n"]:
		return
	var vals: Array = v if v is Array else [v]
	match a:
		"dichiara":
			var r := str(vals[0]) if vals.size() > 0 else ""
			if r == "" or Dati.p(r).is_empty():
				return
			S["dich"][str(p)] = r
			S["dich_oggi"][str(p)] = r
			_diario("%s dichiara di essere %s." % [nome(p), Dati.nome(r)])
			evento.emit({"t": "dichiara", "p": p, "r": r})
			cambiato.emit()
		"giustiziere":
			if not vivo_pubblico(p) or vals.is_empty():
				return
			var t := int(vals[0])
			await narra("%s si dichiara Giustiziere e scaglia un dardo contro %s..." % [nome(p), nome(t)], "giustiziere", "Il Giustiziere", 3.5)
			var ok := false
			if ha(p, "slayer") and ruolo(p) != "drunk" and not G(p)["usato"].get("slayer", false):
				G(p)["usato"]["slayer"] = true
				if not guasto(p) and reg_demone(t):
					ok = true
			if ha(p, "slayer"):
				G(p)["usato"]["slayer"] = true
			if ok:
				await narra("%s cade a terra, colpito a morte!" % nome(t), "giustiziere", "Colpito!", 3.5)
				await uccidi(t, "abilita")
			else:
				await narra("Non succede nulla.", "giorno", "Il Giustiziere", 2.5)
		"pettegolo":
			# vals: [tipo, giocatore/personaggio]
			if not vivo_pubblico(p) or vals.size() < 2:
				return
			var frase := _frase(str(vals[0]), str(vals[1]))
			await narra("%s afferma: «%s»." % [nome(p), frase["testo"]], "giorno", "Pettegolezzo", 3.0)
			if ha(p, "gossip") and ruolo(p) != "drunk":
				S["pettegolo"] = [frase["vero"]]
		"giocoliere":
			if int(S["giorno"]) != 1 or not vivo_pubblico(p):
				return
			var d := {}
			var k := 0
			while k + 1 < vals.size() and d.size() < 5:
				d[str(vals[k])] = str(vals[k + 1])
				k += 2
			var l := []
			for x in d:
				l.append("%s è %s" % [nome(int(x)), Dati.nome(d[x])])
			await narra("%s fa il giocoliere: %s." % [nome(p), "; ".join(l)], "giorno", "Giocoliere", 3.5)
			if ha(p, "juggler"):
				S["giocoliere"][str(p)] = d
		"artista":
			if not ha(p, "artist") or G(p)["usato"].get("artist", false) or vals.size() < 2:
				return
			G(p)["usato"]["artist"] = true
			var frase := _frase(str(vals[0]), str(vals[1]))
			var vero: bool = frase["vero"]
			if guasto(p) or ruolo(p) == "drunk":
				vero = rng.randf() < 0.5
			informa(p, "Hai chiesto «%s»: il Narratore risponde %s." % [frase["testo"], "SÌ" if vero else "NO"], {"t": "artista", "si": vero})
		"savant":
			if not ha(p, "savant") or p in S["savant_oggi"]:
				return
			S["savant_oggi"].append(p)
			var vera := _frase_casuale(true)
			var falsa := _frase_casuale(false)
			if info_false(p):
				vera = _frase_casuale(false)
			var due := [vera, falsa]
			due.shuffle()
			informa(p, "Il Narratore ti dice: «%s» e «%s». Una è vera, l'altra no." % due, {"t": "savant"})
		"annuncia":
			# un giocatore racconta in piazza un'informazione (i giocatori finti la usano per ragionare)
			if vals.size() < 1:
				return
			var testo := str(vals[0]).substr(0, 160)
			var f = JSON.parse_string(str(vals[1])) if vals.size() > 1 else null
			if not S.has("annunci"):
				S["annunci"] = []
			if f is Dictionary:
				if f.has("l"):
					var l := []
					for x in f["l"]:
						l.append(int(x))
					f["l"] = l
				if f.has("p"):
					f["p"] = int(f["p"])
				S["annunci"].append({"p": p, "f": f})
			var dich := str(S["dich"].get(str(p), ""))
			_diario("%s%s: «%s»" % [nome(p), (" (" + Dati.nome(dich) + ")") if dich != "" else "", testo])
			evento.emit({"t": "annuncio", "p": p, "testo": testo})
			cambiato.emit()

## affermazioni per Pettegolo e Artista: tipo + soggetto
func _frase(tipo: String, sogg: String) -> Dictionary:
	var i := int(sogg) if sogg.is_valid_int() else -1
	match tipo:
		"demone":
			return {"testo": "%s è il Demone" % nome(i), "vero": i >= 0 and tipo_di(i) == "demone"}
		"scagnozzo":
			return {"testo": "%s è uno Scagnozzo" % nome(i), "vero": i >= 0 and tipo_di(i) == "scagnozzo"}
		"male":
			return {"testo": "%s è Malvagio" % nome(i), "vero": i >= 0 and male(i)}
		"forestiero":
			return {"testo": "%s è un Forestiero" % nome(i), "vero": i >= 0 and tipo_di(i) == "forestiero"}
		"in_gioco":
			return {"testo": "%s è in gioco" % Dati.nome(sogg), "vero": in_gioco(sogg)}
	return {"testo": "?", "vero": false}

func _frase_casuale(vera: bool) -> String:
	for k in 30:
		var tipi := ["demone", "scagnozzo", "male", "forestiero", "in_gioco"]
		var t: String = tipi[rng.randi() % tipi.size()]
		var s := ""
		if t == "in_gioco":
			var l := Dati.copione(S["ed"])
			s = l[rng.randi() % l.size()]
		else:
			s = str(rng.randi() % S["n"])
		var f := _frase(t, s)
		if f["vero"] == vera:
			return f["testo"]
	return "Il Narratore è stanco"

func _crepuscolo() -> void:
	S["fase"] = "crepuscolo"
	var bl: Dictionary = S["blocco"]
	var giustiziato := false
	# follia (Ipnotista, Mutante): il Narratore può giustiziare chi non la rispetta
	var pazzo_giustiziato := -1
	if int(bl["p"]) < 0:
		for k in S["pazzi"]:
			var i := int(k)
			if vivo(i) and S["dich_oggi"].get(k, "") != S["pazzi"][k] and rng.randf() < 0.6:
				pazzo_giustiziato = i
				break
		var mu := trova("mutant", false)
		if pazzo_giustiziato < 0 and mu >= 0 and not guasto(mu):
			var d: String = S["dich_oggi"].get(str(mu), "")
			if d != "" and Dati.tipo(d) == "forestiero" and rng.randf() < 0.7:
				pazzo_giustiziato = mu
	S["pazzi"] = {}
	evento.emit({"t": "scena", "scena": "crepuscolo", "giorno": S["giorno"]})
	if int(bl["p"]) >= 0 or pazzo_giustiziato >= 0:
		var p := int(bl["p"]) if int(bl["p"]) >= 0 else pazzo_giustiziato
		if pazzo_giustiziato >= 0 and int(bl["p"]) < 0:
			await narra("Il Narratore ha notato la follia di %s..." % nome(p), "crepuscolo", "Follia", 3.0)
		await narra("Il sole tramonta. %s viene giustiziato." % nome(p), "esecuzione", "Esecuzione", 4.5)
		S["giustiziato"][str(S["giorno"])] = p
		giustiziato = true
		var morto: bool = await uccidi(p, "esecuzione")
		if not morto and S["vince"] == "":
			await narra("...ma %s non muore!" % nome(p), "esecuzione", "Esecuzione", 3.0)
		if S["mastermind"] and S.get("mastermind_giorno", -1) == S["giorno"] and S["vince"] == "":
			_vince("bene" if male(p) else "male", "La Mente: è stato giustiziato un giocatore %s." % ("Malvagio" if male(p) else "Buono"))
	else:
		await narra("Il sole tramonta. Oggi nessuno viene giustiziato.", "crepuscolo", "Crepuscolo", 3.5)
		if S["mastermind"] and S.get("mastermind_giorno", -1) == S["giorno"]:
			_vince("male", "La Mente: nessuno è stato giustiziato nel giorno in più.")
	if S["mastermind"] and not S.has("mastermind_giorno") and S["vince"] == "":
		S["mastermind_giorno"] = int(S["giorno"]) + 1
	if S["vince"] == "" and not giustiziato:
		# Vortox: ogni giorno senza esecuzione vince il Male
		var vx := trova("vortox", false)
		if vx >= 0 and vivo(vx):
			_vince("male", "nessuna esecuzione con il Vortox in gioco.")
		# Sindaco
		var sindaco := trova("mayor", false)
		if S["vince"] == "" and sindaco >= 0 and not guasto(sindaco) and vivi().size() == 3:
			_vince("bene", "il Sindaco è sopravvissuto con 3 giocatori in vita, senza esecuzioni.")
	S["morti_ieri"] = S["morti_oggi"].duplicate()
	_scadenze("c%d" % S["giorno"])
	controlla_vittoria()

# ======================================================================== stato per TV e telefoni
func pubblico() -> Dictionary:
	var gl := []
	for i in S["n"]:
		var g := G(i)
		gl.append({"n": g["n"], "s": g["slot"], "b": g["bot"], "v": vivo_pubblico(i), "f": bool(g["fantasma"]),
			"d": S["dich"].get(str(i), ""), "a": domande.has(i) and S["fase"] != "notte"})
	var d := {"fase": S["fase"], "giorno": S["giorno"], "ed": S["ed"], "g": gl, "log": S["log"].slice(-40),
		"nominati": S["nominati"], "hanno": S["hanno_nominato"], "blocco": S["blocco"], "voto": S["voto"], "serve": voti_necessari(),
		"copione": Dati.copione(S["ed"])}
	if S["fase"] == "fine":
		var rr := []
		for i in S["n"]:
			rr.append({"r": ruolo(i), "o": G(i)["orig"], "m": male(i)})
		d["ruoli"] = rr
		d["vince"] = S["vince"]
		d["motivo"] = S["motivo"]
		d["storia"] = S["storia"].slice(-24)
	return d

## i segreti di un giocatore (vanno velati al suo telefono)
func segreto(i: int) -> Dictionary:
	var g := G(i)
	var r: String = g["crede"]
	var all: String = g["all"]
	if g["ruolo"] in ["drunk", "lunatic"]:
		all = "bene" if Dati.buono(r) else "male"
		if g["ruolo"] == "lunatic":
			all = "male"
	var dom: Dictionary = domande.get(i, {}).duplicate(true)
	if dom.get("tipo", "") == "personaggio":
		# i nomi dei personaggi il telefono li ha già: mando solo le chiavi
		var l := []
		for o in dom["opz"]:
			l.append({"k": o["k"]})
		dom["opz"] = l
	var d := {"r": r, "nome": Dati.nome(r), "tipo": Dati.tipo(r), "all": all, "abil": Dati.p(r).get("abilita", ""),
		"note": g["note"].slice(-30), "d": dom}
	if g["extra"] != "":
		d["extra"] = g["extra"]
	if g.has("padrone"):
		d["padrone"] = g["padrone"]
	# abilità del giorno disponibili
	var az := []
	if ha(i, "artist") and not g["usato"].get("artist", false):
		az.append("artista")
	if ha(i, "savant") and not i in S.get("savant_oggi", []):
		az.append("savant")
	d["az"] = az
	# chi conosci per certo (squadra del Male) e i bluff ricevuti: servono ai consigli sul telefono
	var soci := []
	var bluff := []
	for f in g["fatti"]:
		if f.get("t", "") == "squadra":
			for j in [f["demone"]] + Array(f["scagnozzi"]):
				if int(j) != i and not int(j) in soci:
					soci.append(int(j))
		if f.has("bluff"):
			bluff = f["bluff"]
	if not soci.is_empty():
		d["soci"] = soci
	if not bluff.is_empty():
		d["bluff"] = bluff
	return d

## «1 voto», «3 voti»
func _voti(k: int) -> String:
	return "1 voto" if k == 1 else "%d voti" % k
