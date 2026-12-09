class_name Dati
extends RefCounted
## Dati dei personaggi (data/personaggi.json, generato da tools/personaggi.py) e piccoli aiuti comuni.

static var _d := {}
static var _per := {}

static func carica() -> void:
	if not _d.is_empty():
		return
	var f := FileAccess.open("res://data/personaggi.json", FileAccess.READ)
	_d = JSON.parse_string(f.get_as_text())
	for p in _d["personaggi"]:
		_per[p["id"]] = p

static func p(id: String) -> Dictionary:
	carica()
	return _per.get(id, {})

static func nome(id: String) -> String:
	return str(p(id).get("nome", id))

static func tipo(id: String) -> String:
	return str(p(id).get("tipo", ""))

static func buono(id: String) -> bool:
	return tipo(id) in ["cittadino", "forestiero"]

static func copione(ed: String) -> Array:
	carica()
	var l := []
	for x in _d["personaggi"]:
		if x["ed"] == ed:
			l.append(x["id"])
	return l

static func del_tipo(ed: String, t: String) -> Array:
	var l := []
	for id in copione(ed):
		if tipo(id) == t:
			l.append(id)
	return l

static func ordine(ed: String, quale: String) -> Array:
	carica()
	return _d["ordine"][ed][quale]

static func info_copione(ed: String) -> Dictionary:
	carica()
	return _d["copioni"][ed]

static func distribuzione(n: int) -> Array:
	carica()
	return _d["distribuzione"][str(clampi(n, 5, 15))]

const NOMI_TIPO := {"cittadino": "Cittadino", "forestiero": "Forestiero", "scagnozzo": "Scagnozzo", "demone": "Demone"}
const PLURALE_TIPO := {"cittadino": "Cittadini", "forestiero": "Forestieri", "scagnozzo": "Scagnozzi", "demone": "Demoni"}

## offusca un testo con una chiave (uid + codice stanza): non è crittografia, serve a non lasciare i segreti in chiaro
static func vela(testo: String, chiave: String) -> String:
	var b := testo.to_utf8_buffer()
	var k := chiave.to_utf8_buffer()
	if k.is_empty():
		k = "x".to_utf8_buffer()
	for i in b.size():
		b[i] = b[i] ^ k[i % k.size()] ^ ((i * 7 + 13) & 0xFF)
	return Marshalls.raw_to_base64(b)

static func svela(velato: String, chiave: String) -> String:
	var b := Marshalls.base64_to_raw(velato)
	var k := chiave.to_utf8_buffer()
	if k.is_empty():
		k = "x".to_utf8_buffer()
	for i in b.size():
		b[i] = b[i] ^ k[i % k.size()] ^ ((i * 7 + 13) & 0xFF)
	return b.get_string_from_utf8()
