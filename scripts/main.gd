extends Control
## Il tavolo (TV o iPad collegato alla TV): sala d'attesa con QR code, poi la piazza di Ravenswood Bluff.
## Qui gira il Narratore (Motore) e da qui parte lo stato per i telefoni. Ogni giocatore vede in segreto sul
## proprio telefono il personaggio, le informazioni notturne e le scelte; la TV mostra solo ciò che è pubblico.

const NOMI_FINTI := ["Agnese", "Bartolo", "Celeste", "Duilio", "Ermelinda", "Fosco", "Gemma", "Ilario", "Liduina", "Marzio",
	"Nerina", "Osvaldo", "Pia", "Rodolfo", "Severa"]
const MAX_POSTI := 15

var rete: Rete
var vista: Vista
var motore: Motore = null
var schermo := "sala"
var posti := {}          # slot -> {uid, nome}
var opz := {"ed": "tb", "finti": 0, "durata": 5, "voce": true}
var salvato := {}
var errore := ""
var veloce := false
var par := {}
var versione := 0
var sporco := false
var narrazione := {"titolo": "", "testo": "", "scena": "taverna"}
var tempo := 0.0          # secondi rimasti della fase del giorno
var pausa := false
var _tick_bot := 0.0
var _attese := {}         # domanda id -> secondi passati (per chi non risponde)
var _bot_coda := []       # [tempo, p, d]
var ultimo_evento := {}
var checkpoint := {}
var aiuto := {}           # finestra di aiuto aperta sulla TV: {sez, pag, ed, sel}
var annuncio := {}        # dichiarazione appena fatta, mostrata in grande per qualche secondo
var _annuncio_t := 0.0

func apri_aiuto(sez: String, pag: int) -> void:
	var ed: String = aiuto.get("ed", opz["ed"] if motore == null else motore.S["ed"])
	aiuto = {"sez": sez, "pag": maxi(pag, 0), "ed": ed, "sel": aiuto.get("sel", "")}
	vista.ridisegna()

func aiuto_imposta(ed: String, sel: String) -> void:
	aiuto["ed"] = ed
	aiuto["sel"] = sel
	vista.ridisegna()

func chiudi_aiuto() -> void:
	aiuto = {}
	vista.ridisegna()

func _ready() -> void:
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento_rete)
	vista = Vista.new()
	vista.main = self
	add_child(vista)
	vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	par = rete.parametri()
	veloce = par.has("veloce")
	opz["finti"] = int(par.get("finti", 0))
	if par.has("ed") and str(par["ed"]) in ["tb", "bmr", "sv"]:
		opz["ed"] = str(par["ed"])
	if par.has("muto"):
		opz["voce"] = false
	rete.inizia()
	rete.avvia("")
	if par.has("aiuto"):
		apri_aiuto(str(par["aiuto"]), int(par.get("pag", 0)))
	vista.ridisegna()

# ------------------------------------------------------------------ sala d'attesa
func giocatori_sala() -> Array:
	var l := []
	var chiavi := posti.keys()
	chiavi.sort()
	for s in chiavi:
		l.append({"nome": posti[s]["nome"], "slot": s, "bot": false, "uid": posti[s]["uid"]})
	for k in opz["finti"]:
		l.append({"nome": NOMI_FINTI[k], "slot": -1, "bot": true, "uid": ""})
	return l

func puo_iniziare() -> bool:
	var n := giocatori_sala().size()
	return n >= 5 and n <= MAX_POSTI

func capotavola() -> int:
	var k := posti.keys()
	k.sort()
	return k[0] if k.size() > 0 else -1

func cambia_finti(d: int) -> void:
	opz["finti"] = clampi(int(opz["finti"]) + d, 0, mini(NOMI_FINTI.size(), MAX_POSTI - posti.size()))
	_pubblica_sala()

func cambia_copione(ed: String) -> void:
	if ed in ["tb", "bmr", "sv"]:
		opz["ed"] = ed
		_pubblica_sala()

func cambia_durata(d: int) -> void:
	opz["durata"] = clampi(int(opz["durata"]) + d, 2, 12)
	_pubblica_sala()

func _pubblica_sala() -> void:
	versione += 1
	var l := []
	for g in giocatori_sala():
		l.append({"n": g["nome"], "s": g["slot"], "b": g["bot"]})
	rete.stato({"v": versione, "fase": "sala", "opz": opz, "g": l, "capo": capotavola(), "ok": puo_iniziare()})
	vista.ridisegna()

func inizia() -> void:
	if not puo_iniziare():
		return
	var l := giocatori_sala()
	l.shuffle()
	var gl := []
	for g in l:
		gl.append({"n": g["nome"], "bot": g["bot"], "slot": g["slot"], "uid": g["uid"]})
	_nuovo_motore()
	motore.prepara(opz["ed"], gl)
	schermo = "tavolo"
	narrazione = {"titolo": "Benvenuti a Ravenswood Bluff", "testo": "Ognuno guardi in segreto il proprio personaggio sul telefono.", "scena": "copertina"}
	vista.scena(str("cop_" + opz["ed"]))
	_parla("Benvenuti a Ravenswood Bluff. In questo villaggio si nasconde un Demone. Ognuno guardi in segreto il proprio personaggio sul telefono.")
	_cambiato()
	motore.partita("rivela")

func _nuovo_motore() -> void:
	motore = Motore.new()
	motore.attendi = _attendi
	motore.domanda.connect(_domanda)
	motore.evento.connect(_evento_motore)
	motore.cambiato.connect(func(): sporco = true)

func _attendi(s: float) -> void:
	if veloce:
		s = 0.25
	await get_tree().create_timer(s).timeout
	# lascia finire la voce del Narratore (al massimo qualche secondo in più)
	var extra := 0.0
	while opz["voce"] and rete.parla_occupato() and extra < 6.0 and not veloce:
		await get_tree().create_timer(0.25).timeout
		extra += 0.25

func riprendi() -> void:
	if salvato.is_empty():
		return
	_nuovo_motore()
	motore.carica(salvato["S"])
	opz = salvato.get("opz", opz)
	schermo = "tavolo"
	var prossimo := str(salvato.get("prossimo", "notte"))
	salvato = {}
	narrazione = {"titolo": "Partita ripresa", "testo": "I telefoni rientrano con lo stesso codice.", "scena": "grimorio"}
	_cambiato()
	motore.partita(prossimo)

func nuova_partita() -> void:
	motore = null
	schermo = "sala"
	rete.salva_remoto("")
	narrazione = {"titolo": "", "testo": "", "scena": "taverna"}
	vista.scena("taverna")
	_pubblica_sala()

# ------------------------------------------------------------------ motore -> TV e telefoni
func _domanda(p: int, d: Dictionary) -> void:
	_attese[int(d["id"])] = 0.0
	if motore.G(p)["bot"]:
		var notte: bool = motore.S["fase"] == "notte"
		var ritardo := randf_range(1.8, 4.5) if notte else randf_range(0.8, 3.0)
		if str(d.get("tipo", "")) == "visto":
			ritardo = randf_range(1.0, 3.0)
		if veloce:
			ritardo = 0.05
		_bot_coda.append([ritardo, p, d])
	else:
		rete.suono("turno")

func _evento_motore(e: Dictionary) -> void:
	ultimo_evento = e
	match str(e.get("t", "")):
		"narra":
			narrazione = {"titolo": str(e.get("titolo", "")), "testo": str(e["testo"]), "scena": str(e.get("scena", ""))}
			if str(e.get("scena", "")) != "":
				vista.scena(str(e["scena"]))
			_parla(str(e["testo"]))
		"scena":
			vista.scena(str(e["scena"]))
			match str(e["scena"]):
				"giorno":
					tempo = float(opz["durata"]) * 60.0 * (1.0 if int(motore.S["giorno"]) <= 1 else 0.8)
					if veloce:
						tempo = 3.0
				"notte":
					rete.suono("notte")
		"morte":
			rete.suono("morte")
			vista.lampo(int(e["p"]))
		"accusa":
			rete.suono("voto")
		"esito_voto":
			rete.suono("si" if int(e["conta"]) >= motore.voti_necessari() else "no")
		"dichiara":
			annuncio = {"r": str(e["r"]), "testo": "%s dichiara di essere:" % motore.nome(int(e["p"]))}
			_annuncio_t = 7.0 if not veloce else 3.0
			_parla("%s dichiara di essere %s." % [motore.nome(int(e["p"])), Dati.nome(str(e["r"]))])
		"salva":
			checkpoint = {"S": motore.S.duplicate(true), "prossimo": str(e["prossimo"]), "opz": opz.duplicate()}
			rete.salva_remoto(JSON.stringify({"codice": rete.codice, "S": checkpoint["S"], "prossimo": checkpoint["prossimo"], "opz": checkpoint["opz"]}))
		"fine":
			rete.suono("fine")
			rete.salva_remoto("")
			vista.scena("bene" if str(e["vince"]) == "bene" else "male")
			var t := "Vince il Bene! " if str(e["vince"]) == "bene" else "Vince il Male! "
			narrazione = {"titolo": "Vince il " + ("Bene" if str(e["vince"]) == "bene" else "Male"), "testo": str(e["motivo"]), "scena": ""}
			_parla(t + str(e["motivo"]))
	sporco = true

func _parla(t: String) -> void:
	if opz["voce"]:
		rete.parla(t, true)

func _process(dt: float) -> void:
	if motore != null and schermo == "tavolo":
		# risposte dei giocatori finti, con un ritardo umano
		var resta := []
		for x in _bot_coda:
			x[0] -= dt
			if x[0] <= 0.0:
				var p: int = x[1]
				var d: Dictionary = x[2]
				if motore.domande.get(p, {}).get("id", -1) == d["id"]:
					motore.rispondi(p, int(d["id"]), Ia.rispondi(motore, p, d))
			else:
				resta.append(x)
		_bot_coda = resta
		# chi non risponde: dopo un po' il Narratore sceglie al suo posto
		for p in motore.domande.keys():
			var d: Dictionary = motore.domande[p]
			var id := int(d["id"])
			_attese[id] = float(_attese.get(id, 0.0)) + dt
			var limite := 45.0 if str(d.get("tipo", "")) == "voto" else 150.0
			if str(d.get("tipo", "")) == "visto":
				limite = 240.0
			if _attese[id] > limite and not motore.G(p)["bot"]:
				motore.forza(p)
		_giorno(dt)
	if _annuncio_t > 0.0:
		_annuncio_t -= dt
		if _annuncio_t <= 0.0:
			annuncio = {}
			vista.ridisegna()
	if sporco:
		sporco = false
		_cambiato()

var _orologio := 0.0
var _orologio_tel := 0.0

func _giorno(dt: float) -> void:
	var f: String = motore.S["fase"]
	if not f in ["giorno", "accuse"]:
		return
	# il conto alla rovescia sulla TV ogni secondo, sui telefoni ogni 5 secondi
	_orologio += dt
	_orologio_tel += dt
	if _orologio >= 1.0:
		_orologio = 0.0
		vista.ridisegna()
	if _orologio_tel >= 5.0:
		_orologio_tel = 0.0
		sporco = true
	if not pausa:
		tempo -= dt
	if tempo <= 0.0:
		if f == "giorno":
			motore.comando({"k": "accuse"})
			tempo = 6.0 if veloce else 4.0 * 60.0
		elif f == "accuse":
			motore.comando({"k": "fine"})
			tempo = 9999.0
		return
	_tick_bot += dt
	if _tick_bot >= (0.4 if veloce else 2.6):
		_tick_bot = 0.0
		var bots := []
		for i in motore.S["n"]:
			if motore.G(i)["bot"]:
				bots.append(i)
		if bots.size() > 0:
			var p: int = bots[randi() % bots.size()]
			for c in Ia.turno_giorno(motore, p):
				motore.comando(c)

## comandi del tavolo (bottoni sulla TV o sul telefono del capotavola)
func comando_tavolo(k: String) -> void:
	if motore == null:
		return
	match k:
		"accuse":
			if motore.S["fase"] == "giorno":
				motore.comando({"k": "accuse"})
				tempo = 4.0 * 60.0
		"fine":
			if motore.S["fase"] in ["giorno", "accuse"]:
				motore.comando({"k": "fine"})
		"piu":
			tempo += 60.0
		"pausa":
			pausa = not pausa
	sporco = true

func _cambiato() -> void:
	if motore == null or schermo != "tavolo":
		vista.ridisegna()
		return
	versione += 1
	var d := motore.pubblico()
	d["v"] = versione
	d["capo"] = capotavola()
	d["tempo"] = int(maxf(tempo, 0.0)) if motore.S["fase"] in ["giorno", "accuse"] else -1
	d["pausa"] = pausa
	d["narra"] = narrazione
	var seg := {}
	for i in motore.S["n"]:
		var g: Dictionary = motore.G(i)
		if not g["bot"]:
			seg[str(i)] = Dati.vela(JSON.stringify(motore.segreto(i)), str(g["uid"]) + ":" + rete.codice)
	rete.segreti(seg)
	rete.stato(d)
	vista.ridisegna()

## il selfie del giocatore i (null se non c'è: la TV mostra l'iniziale)
func foto_di(i: int) -> Texture2D:
	if motore == null or i < 0 or i >= motore.S["n"]:
		return null
	var g: Dictionary = motore.G(i)
	if g["bot"]:
		return null
	return posti.get(int(g["slot"]), {}).get("tex")

## il selfie del posto in sala
func foto_posto(slot: int) -> Texture2D:
	return posti.get(slot, {}).get("tex")

## il selfie arriva come data URL (JPEG quadrato): diventa una texture rotonda
func _foto(s: String) -> Texture2D:
	var k := s.find("base64,")
	if k < 0:
		return null
	var img := Image.new()
	if img.load_jpg_from_buffer(Marshalls.base64_to_raw(s.substr(k + 7))) != OK:
		return null
	var lato := mini(img.get_width(), img.get_height())
	if lato < 8:
		return null
	img = img.get_region(Rect2i((img.get_width() - lato) / 2, (img.get_height() - lato) / 2, lato, lato))
	img.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGBA8)
	for y in 192:
		for x in 192:
			var dd := Vector2(x - 95.5, y - 95.5).length()
			if dd > 94.0:
				var c := img.get_pixel(x, y)
				c.a = clampf(96.0 - dd, 0.0, 1.0)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _posto_di(slot: int) -> int:
	if motore == null:
		return -1
	for i in motore.S["n"]:
		if int(motore.G(i)["slot"]) == slot and not motore.G(i)["bot"]:
			return i
	return -1

# ------------------------------------------------------------------ eventi dalla rete (telefoni)
func _evento_rete(e: Dictionary) -> void:
	match e.get("e", ""):
		"pronto":
			var s := str(e.get("salvato", ""))
			if s != "":
				var d = JSON.parse_string(s)
				if d is Dictionary and d.has("S"):
					salvato = d
			vista.ridisegna()
		"errore":
			errore = str(e.get("msg", ""))
			vista.ridisegna()
		"stanza":
			if schermo == "sala":
				_pubblica_sala()
			vista.ridisegna()
		"posto":
			var s := int(e.get("s", -1))
			if s < 0 or s >= MAX_POSTI or str(e.get("uid", "")) == "":
				return
			var foto := str(e.get("foto", ""))
			var tex: Variant = posti.get(s, {}).get("tex")
			if foto != str(posti.get(s, {}).get("foto", "")):
				tex = _foto(foto)
			posti[s] = {"uid": str(e["uid"]), "nome": str(e.get("nome", "?")).substr(0, 14), "foto": foto, "tex": tex}
			vista.ridisegna()
			if schermo == "sala":
				opz["finti"] = mini(int(opz["finti"]), MAX_POSTI - posti.size())
				rete.suono("tocca")
				_pubblica_sala()
			elif motore != null:
				# un telefono che rientra (anche dopo una ripresa): ritrova il suo posto per nome
				for i in motore.S["n"]:
					var g: Dictionary = motore.G(i)
					if not g["bot"] and (int(g["slot"]) == s or (str(g["n"]) == posti[s]["nome"] and str(g["uid"]) != posti[s]["uid"])):
						g["slot"] = s
						g["uid"] = posti[s]["uid"]
				sporco = true
		"via":
			var s := int(e.get("s", -1))
			posti.erase(s)
			if schermo == "sala":
				_pubblica_sala()
		"atto":
			_atto(int(e.get("s", -1)), str(e.get("k", "")), str(e.get("v", "")))

func _atto(slot: int, k: String, v: String) -> void:
	if not posti.has(slot):
		return
	if schermo == "tavolo" and motore != null:
		var i := _posto_di(slot)
		if k == "r" or k == "a":
			if i < 0:
				return
			var testo := Dati.svela(v, str(posti[slot]["uid"]) + ":" + rete.codice)
			var d = JSON.parse_string(testo)
			if not (d is Dictionary):
				return
			if k == "r":
				# risposta a una domanda del Narratore
				if d.has("q") and d.get("c") is Array:
					if motore.rispondi(i, int(d["q"]), d["c"]):
						rete.suono("carta")
				return
			# azione spontanea: dichiarazione, accusa, abilità pubblica
			match str(d.get("a", "")):
				"nomina":
					motore.comando({"k": "nomina", "a": i, "b": int(d.get("b", -1))})
				"dichiara", "giustiziere", "pettegolo", "giocoliere", "artista", "savant":
					motore.comando({"k": "azione", "p": i, "a": str(d["a"]), "v": d.get("v", [])})
			return
	if slot != capotavola():
		return
	match k:
		"ed":
			if schermo == "sala":
				cambia_copione(v)
		"finti":
			if schermo == "sala":
				cambia_finti(1 if v == "+" else -1)
		"durata":
			if schermo == "sala":
				cambia_durata(1 if v == "+" else -1)
		"voce":
			opz["voce"] = not opz["voce"]
			if not opz["voce"]:
				rete.parla("", false)
			if schermo == "sala":
				_pubblica_sala()
			else:
				_cambiato()
		"via":
			if schermo == "sala":
				inizia()
		"riprendi":
			if schermo == "sala":
				riprendi()
		"tavolo":
			comando_tavolo(v)
		"ancora":
			if motore != null and motore.S["fase"] == "fine":
				nuova_partita()
