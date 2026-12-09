class_name Vista
extends Control
## Tutto quello che si vede sulla TV: sala d'attesa con QR code e piazza di Ravenswood Bluff.
## Lo sfondo (le scene illustrate: alba, giorno, notte, esecuzioni...) sfuma da una scena all'altra;
## sopra, la piazza con i gettoni dei giocatori in cerchio e il racconto del Narratore al centro.

const ORO := Color("d9ad55")
const ORO_SCURO := Color("8a6a2c")
const SANGUE := Color("c3332a")
const PERGAMENA := Color("efe2c4")
const TENUE := Color("b9a98a")
const FONDO := Color(0.07, 0.045, 0.06, 0.86)
const FONDO2 := Color(0.13, 0.08, 0.07, 0.92)
const F_TITOLO := "IMFeENsc28P"
const F_TESTO := "IMFeENrm28P"
const F_NOME := "MedievalSharp"

const FASI := [["notte", "Notte"], ["alba", "Alba"], ["giorno", "Giorno"], ["accuse", "Accuse"], ["crepuscolo", "Crepuscolo"]]

var main
var _font := {}
var _img := {}
var _qr_testo := ""
var _qr_tex: Texture2D = null
var fondo_a: TextureRect
var fondo_b: TextureRect
var velo: TextureRect
var strato: Control
var lampo_rect: ColorRect
var scena_ora := ""

func _ready() -> void:
	fondo_a = _fondo_rect()
	fondo_b = _fondo_rect()
	fondo_b.modulate.a = 0.0
	velo = TextureRect.new()
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.02, 0.01, 0.03, 0.35))
	gr.set_color(1, Color(0.02, 0.01, 0.03, 0.78))
	g.gradient = gr
	g.fill_from = Vector2(0.5, 0)
	g.fill_to = Vector2(0.5, 1)
	velo.texture = g
	velo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	velo.stretch_mode = TextureRect.STRETCH_SCALE
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strato = Control.new()
	strato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strato)
	strato.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lampo_rect = ColorRect.new()
	lampo_rect.color = Color(0.6, 0.02, 0.02, 0.0)
	lampo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lampo_rect)
	lampo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scena("taverna")
	resized.connect(ridisegna)

func _fondo_rect() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t

## cambia la scena illustrata di sfondo con una dissolvenza
func scena(n: String) -> void:
	if n == "" or n == scena_ora:
		return
	var tex := img_scena(n)
	if tex == null:
		return
	scena_ora = n
	fondo_b.texture = fondo_a.texture
	fondo_b.modulate.a = 1.0
	fondo_a.texture = tex
	var tw := create_tween()
	tw.tween_property(fondo_b, "modulate:a", 0.0, 1.6)

func lampo(_p: int) -> void:
	lampo_rect.color.a = 0.45
	var tw := create_tween()
	tw.tween_property(lampo_rect, "color:a", 0.0, 1.4)

func font(n: String) -> Font:
	if not _font.has(n):
		_font[n] = load("res://assets/font/%s.ttf" % n)
	return _font[n]

func img_scena(n: String) -> Texture2D:
	var k := "s_" + n
	if not _img.has(k):
		var p := "res://assets/scene/%s.webp" % n
		_img[k] = load(p) if ResourceLoader.exists(p) else null
	return _img[k]

func gettone(id: String) -> Texture2D:
	var k := "g_" + id
	if not _img.has(k):
		var p := "res://assets/gettoni/%s.webp" % id
		_img[k] = load(p) if ResourceLoader.exists(p) else load("res://assets/gettoni/_vuoto.webp")
	return _img[k]

func ritratto(id: String) -> Texture2D:
	var k := "r_" + id
	if not _img.has(k):
		var p := "res://assets/ritratti/%s.webp" % id
		_img[k] = load(p) if ResourceLoader.exists(p) else gettone(id)
	return _img[k]

## ritratto incorniciato (carta verticale con bordo dorato)
func carta_ritratto(id: String, w: float, bordo := ORO) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.03, 0.04, 1)
	st.border_color = bordo
	st.set_border_width_all(3)
	st.set_corner_radius_all(10)
	st.shadow_color = Color(0, 0, 0, 0.6)
	st.shadow_size = 10
	st.content_margin_left = 3
	st.content_margin_right = 3
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := figura(ritratto(id), w - 6, (w - 6) * 4.0 / 3.0)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p.add_child(t)
	return p

func immagine(n: String) -> Texture2D:
	var k := "i_" + n
	if not _img.has(k):
		_img[k] = load("res://assets/img/%s.webp" % n)
	return _img[k]

# ------------------------------------------------------------------ mattoni
func testo(t: String, dim: int, col: Color, f: String, larg := 0.0, allinea := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font(f))
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = allinea
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if larg > 0.0:
		# testo su più righe solo dentro una larghezza minima garantita (mai lettere in colonna)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = larg
	return l

func stile(col: Color, bordo: Color, spess := 2, raggio := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = bordo
	s.set_border_width_all(spess)
	s.set_corner_radius_all(raggio)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 8
	return s

func pannello(col := FONDO, bordo := ORO_SCURO, spess := 2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stile(col, bordo, spess))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func bottone(t: String, dim: int, azione: Callable, acceso := true, larg := 0.0) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", font(F_TITOLO))
	b.add_theme_font_size_override("font_size", dim)
	b.add_theme_color_override("font_color", PERGAMENA)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", TENUE.darkened(0.4))
	b.add_theme_stylebox_override("normal", stile(Color(0.32, 0.06, 0.05, 0.92), ORO, 2, 10))
	b.add_theme_stylebox_override("hover", stile(Color(0.45, 0.09, 0.07, 0.95), ORO.lightened(0.3), 2, 10))
	b.add_theme_stylebox_override("pressed", stile(Color(0.55, 0.12, 0.08, 1), Color.WHITE, 2, 10))
	b.add_theme_stylebox_override("disabled", stile(Color(0.1, 0.07, 0.07, 0.85), TENUE.darkened(0.5), 2, 10))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.disabled = not acceso
	b.custom_minimum_size = Vector2(larg if larg > 0.0 else dim * 5.0, dim * 2.0)
	b.pressed.connect(azione)
	return b

func figura(tex: Texture2D, w: float, h: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(w, h)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func scatola(verticale: bool, spazio := 12) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if verticale else HBoxContainer.new()
	b.add_theme_constant_override("separation", spazio)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func metti(c: Control, pos: Vector2, dim := Vector2.ZERO) -> Control:
	strato.add_child(c)
	c.position = pos
	if dim != Vector2.ZERO:
		c.size = dim
	return c

func ridisegna() -> void:
	if strato == null:
		return
	for c in strato.get_children():
		strato.remove_child(c)
		c.queue_free()
	if not main.aiuto.is_empty():
		_aiuto()
	elif main.schermo == "sala":
		_sala()
	else:
		_tavolo()

# ------------------------------------------------------------------ QR
func _qr() -> Texture2D:
	var url: String = main.rete.url
	if url == "":
		return null
	if url == _qr_testo and _qr_tex != null:
		return _qr_tex
	var s: String = main.rete.qr(url)
	var n := int(round(sqrt(float(s.length()))))
	if n < 10:
		return null
	var q := 4
	var im := Image.create(n + q * 2, n + q * 2, false, Image.FORMAT_RGB8)
	im.fill(PERGAMENA)
	for y in n:
		for x in n:
			if s[y * n + x] == "1":
				im.set_pixel(x + q, y + q, Color("1a1010"))
	im.resize((n + q * 2) * 8, (n + q * 2) * 8, Image.INTERPOLATE_NEAREST)
	_qr_testo = url
	_qr_tex = ImageTexture.create_from_image(im)
	return _qr_tex

# ------------------------------------------------------------------ sala d'attesa
func _sala() -> void:
	scena("taverna")
	var W := size.x
	var H := size.y
	var tit := scatola(true, 0)
	tit.add_child(testo("Blood on the Clocktower", 92, ORO, F_TITOLO, 0, HORIZONTAL_ALIGNMENT_CENTER))
	tit.add_child(testo("Ravenswood Bluff vi aspetta: il Narratore è pronto", 34, PERGAMENA, F_TESTO, 0, HORIZONTAL_ALIGNMENT_CENTER))
	metti(tit, Vector2(0, 26), Vector2(W, 150))
	var opz: Dictionary = main.opz
	# ---------------- colonna QR
	var pq := pannello()
	var cq := scatola(true, 10)
	cq.add_child(testo("Entra dal telefono", 40, ORO, F_TITOLO, 0, HORIZONTAL_ALIGNMENT_CENTER))
	var qt := _qr()
	if qt != null:
		cq.add_child(figura(qt, 380, 380))
	else:
		cq.add_child(testo("Collegamento...", 30, TENUE, F_TESTO, 380, HORIZONTAL_ALIGNMENT_CENTER))
	cq.add_child(testo("Codice: " + str(main.rete.codice), 52, PERGAMENA, F_TITOLO, 0, HORIZONTAL_ALIGNMENT_CENTER))
	cq.add_child(testo("Inquadra il QR o apri la pagina del telefono e scrivi il codice.", 24, TENUE, F_TESTO, 380, HORIZONTAL_ALIGNMENT_CENTER))
	if main.errore != "":
		cq.add_child(testo(main.errore, 22, SANGUE, F_TESTO, 380))
	pq.add_child(cq)
	metti(pq, Vector2(60, 200), Vector2(460, 0))
	# ---------------- giocatori
	var pg := pannello()
	var cg := scatola(true, 10)
	var gl: Array = main.giocatori_sala()
	cg.add_child(testo("Giocatori: %d   (da 5 a 15)" % gl.size(), 40, ORO, F_TITOLO, 0, HORIZONTAL_ALIGNMENT_CENTER))
	var griglia := GridContainer.new()
	griglia.columns = 3
	griglia.add_theme_constant_override("h_separation", 14)
	griglia.add_theme_constant_override("v_separation", 10)
	for g in gl:
		var r := scatola(false, 8)
		r.add_child(figura(gettone("_vuoto"), 50, 50))
		r.add_child(testo(str(g["nome"]) + (" (finto)" if g["bot"] else ""), 26, TENUE if g["bot"] else PERGAMENA, F_NOME, 0))
		r.custom_minimum_size.x = 205
		griglia.add_child(r)
	cg.add_child(griglia)
	if gl.size() < 5:
		cg.add_child(testo("Servono almeno 5 giocatori: aggiungi giocatori finti se siete in pochi.", 26, TENUE, F_TESTO, 820, HORIZONTAL_ALIGNMENT_CENTER))
	pg.add_child(cg)
	metti(pg, Vector2(550, 200), Vector2(W - 550 - 640, 0))
	# ---------------- opzioni
	var po := pannello()
	var co := scatola(true, 12)
	co.add_child(testo("Copione", 40, ORO, F_TITOLO, 0, HORIZONTAL_ALIGNMENT_CENTER))
	var rc := scatola(false, 10)
	for ed in ["tb", "bmr", "sv"]:
		var info := Dati.info_copione(ed)
		var b := Button.new()
		b.add_theme_stylebox_override("normal", stile(Color(0, 0, 0, 0.3), ORO if opz["ed"] == ed else Color(0.3, 0.25, 0.2, 0.6), 4 if opz["ed"] == ed else 2, 8))
		b.add_theme_stylebox_override("hover", stile(Color(0.2, 0.1, 0.05, 0.4), ORO.lightened(0.3), 3, 8))
		b.add_theme_stylebox_override("pressed", stile(Color(0.2, 0.1, 0.05, 0.4), Color.WHITE, 3, 8))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.custom_minimum_size = Vector2(164, 160)
		var v := scatola(true, 2)
		v.add_child(figura(img_scena("cop_" + ed), 140, 80))
		v.add_child(testo(str(info["en"]), 19, ORO if opz["ed"] == ed else PERGAMENA, F_TITOLO, 140, HORIZONTAL_ALIGNMENT_CENTER))
		b.add_child(v)
		v.position = Vector2(12, 10)
		var e: String = ed
		b.pressed.connect(func(): main.cambia_copione(e))
		rc.add_child(b)
	co.add_child(rc)
	var info_ed := Dati.info_copione(opz["ed"])
	co.add_child(testo("%s - %s" % [info_ed["en"], info_ed["nome"]], 26, PERGAMENA, F_TITOLO, 520, HORIZONTAL_ALIGNMENT_CENTER))
	co.add_child(testo(str(info_ed["descr"]), 23, TENUE, F_TESTO, 520, HORIZONTAL_ALIGNMENT_CENTER))
	co.add_child(_riga_piu_meno("Giocatori finti: %d" % opz["finti"], func(): main.cambia_finti(-1), func(): main.cambia_finti(1)))
	co.add_child(_riga_piu_meno("Discussione: %d minuti" % opz["durata"], func(): main.cambia_durata(-1), func(): main.cambia_durata(1)))
	co.add_child(bottone("Voce del Narratore: " + ("sì" if opz["voce"] else "no"), 24, func():
		main.opz["voce"] = not main.opz["voce"]
		main._pubblica_sala(), true, 520))
	co.add_child(bottone("INIZIA LA PARTITA", 34, main.inizia, main.puo_iniziare(), 520))
	if not main.salvato.is_empty():
		co.add_child(bottone("RIPRENDI LA PARTITA SALVATA", 24, main.riprendi, true, 520))
	co.add_child(bottone("TUTORIAL, REGOLE E PERSONAGGI", 24, func(): main.apri_aiuto("tutorial", 0), true, 520))
	po.add_child(co)
	metti(po, Vector2(W - 620, 200), Vector2(590, 0))

func _riga_piu_meno(t: String, meno: Callable, piu: Callable) -> HBoxContainer:
	var r := scatola(false, 10)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	var bm := bottone("-", 28, meno, true, 70)
	r.add_child(bm)
	var l := testo(t, 28, PERGAMENA, F_TESTO, 0, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size.x = 330
	r.add_child(l)
	r.add_child(bottone("+", 28, piu, true, 70))
	return r

# ------------------------------------------------------------------ la piazza
func _tavolo() -> void:
	var m: Motore = main.motore
	if m == null:
		return
	var S: Dictionary = m.S
	var W := size.x
	var H := size.y
	var fine: bool = S["fase"] == "fine"
	_barra(m)
	# --- cerchio dei giocatori
	var n: int = S["n"]
	var destra := 560.0
	var dim := 150.0 if n <= 8 else (132.0 if n <= 11 else (114.0 if n <= 13 else 100.0))
	var cx := (W - destra) * 0.5
	var cy := H * 0.53
	var rx := (W - destra) * 0.5 - dim * 0.85
	var ry := H * 0.5 - 150.0 - dim * 0.35
	for i in n:
		var a := -PI / 2.0 + TAU * i / n
		var pos := Vector2(cx + rx * cos(a), cy + ry * sin(a))
		_posto(m, i, pos, dim, fine)
	# --- racconto del Narratore al centro
	_centro(m, Vector2(cx, cy), rx, ry)
	# --- colonna destra
	_colonna(m, W - destra + 10, 96, destra - 40, H - 120)
	# --- un giocatore ha appena dichiarato un personaggio: lo mostro in grande con l'abilità
	if not main.annuncio.is_empty():
		_annuncio(m, Vector2(cx, cy))

func _barra(m: Motore) -> void:
	var S: Dictionary = m.S
	var W := size.x
	var p := pannello(Color(0.05, 0.03, 0.04, 0.82), ORO_SCURO, 2)
	var r := scatola(false, 18)
	var info := Dati.info_copione(S["ed"])
	r.add_child(testo(str(info["en"]), 30, ORO, F_TITOLO))
	var g := int(S["giorno"])
	r.add_child(testo("Giorno %d" % maxi(g, 1), 30, PERGAMENA, F_TITOLO))
	for f in FASI:
		var ora: bool = S["fase"] == f[0] or (S["fase"] == "voto" and f[0] == "accuse")
		var l := testo(f[1], 26, ORO if ora else TENUE.darkened(0.25), F_TITOLO)
		if ora:
			var pp := PanelContainer.new()
			var st := stile(Color(0.45, 0.08, 0.06, 0.9), ORO, 2, 18)
			st.content_margin_top = 2
			st.content_margin_bottom = 2
			st.content_margin_left = 14
			st.content_margin_right = 14
			pp.add_theme_stylebox_override("panel", st)
			pp.add_child(l)
			r.add_child(pp)
		else:
			r.add_child(l)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(sp)
	var vivi := m.vivi_pubblici().size()
	r.add_child(testo("Vivi: %d su %d" % [vivi, S["n"]], 28, PERGAMENA, F_TITOLO))
	if S["fase"] in ["giorno", "accuse", "voto"]:
		r.add_child(testo("Per giustiziare: %d voti" % m.voti_necessari(), 28, ORO, F_TITOLO))
	p.add_child(r)
	metti(p, Vector2(16, 12), Vector2(W - 32, 70))

func _posto(m: Motore, i: int, pos: Vector2, dim: float, fine: bool) -> void:
	var S: Dictionary = m.S
	var g: Dictionary = S["g"][i]
	var vivo := m.vivo_pubblico(i)
	var v: Dictionary = S["voto"]
	var accusato: bool = v.get("b", -1) == i and S["fase"] == "voto"
	var accusatore: bool = v.get("a", -1) == i and S["fase"] == "voto"
	var blocco: bool = int(S["blocco"]["p"]) == i and S["fase"] in ["accuse", "voto", "giorno"]
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metti(c, pos - Vector2(dim, dim) * 0.5, Vector2(dim, dim))
	# anello: accusato, accusatore, sul patibolo
	if accusato or accusatore or blocco:
		var anello := Panel.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0, 0, 0, 0)
		st.border_color = SANGUE if (accusato or blocco) else ORO
		st.set_border_width_all(7)
		st.set_corner_radius_all(int(dim))
		st.shadow_color = (SANGUE if (accusato or blocco) else ORO) * Color(1, 1, 1, 0.7)
		st.shadow_size = 16
		anello.add_theme_stylebox_override("panel", st)
		anello.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(anello)
		anello.position = Vector2(-8, -8)
		anello.size = Vector2(dim + 16, dim + 16)
	# gettone: a fine partita il personaggio vero, prima la pietra con l'eventuale dichiarazione
	var id := "_vuoto"
	if fine:
		id = m.ruolo(i)
	var t := figura(gettone(id), dim, dim)
	if not vivo and not fine:
		t.modulate = Color(0.55, 0.55, 0.6)
	c.add_child(t)
	var dich: String = S["dich"].get(str(i), "")
	var mostra := m.ruolo(i) if fine else dich
	if mostra != "":
		# il ritratto del personaggio dichiarato (a fine partita quello vero), al posto della pietra
		t.visible = false
		var cr := carta_ritratto(mostra, dim * 0.92, (SANGUE if m.male(i) else Color("6fa8dc")) if fine else ORO)
		cr.position = Vector2(dim * 0.04, -dim * 0.36)
		if not vivo:
			cr.modulate = Color(0.55, 0.55, 0.6)
		c.add_child(cr)
	else:
		var ini := testo(str(g["n"]).substr(0, 1).to_upper(), int(dim * 0.42), Color("3a3030"), F_NOME, 0, HORIZONTAL_ALIGNMENT_CENTER)
		ini.add_theme_constant_override("shadow_offset_x", 0)
		ini.add_theme_constant_override("shadow_offset_y", 0)
		ini.position = Vector2(0, dim * 0.22)
		ini.size = Vector2(dim, dim * 0.5)
		c.add_child(ini)
	if not vivo:
		var sud := figura(immagine("sudario"), dim * 0.34, dim * 0.95)
		sud.position = Vector2(dim * 0.33, -dim * 0.42 if mostra != "" else -dim * 0.18)
		c.add_child(sud)
		if bool(g["fantasma"]) and not fine:
			var fv := figura(immagine("voto_fantasma"), dim * 0.34, dim * 0.34)
			fv.position = Vector2(dim * 0.72, dim * 0.66)
			c.add_child(fv)
	# esito del voto su ogni giocatore
	if S["fase"] in ["voto", "accuse"] and v.has("voti") and not v.get("aperto", true):
		var vv: Dictionary = v["voti"]
		if vv.has(str(i)):
			var si: bool = vv[str(i)]
			var mano := testo("SÌ" if si else "no", int(dim * 0.26), Color("7fe08a") if si else TENUE, F_TITOLO, 0, HORIZONTAL_ALIGNMENT_CENTER)
			mano.position = Vector2(-dim * 0.15, -dim * 0.16)
			mano.size = Vector2(dim * 0.5, dim * 0.3)
			c.add_child(mano)
	elif S["fase"] == "voto" and v.get("aperto", false):
		if m.domande.has(i):
			var att := testo("...", int(dim * 0.3), ORO, F_TITOLO, 0, HORIZONTAL_ALIGNMENT_CENTER)
			att.position = Vector2(-dim * 0.12, -dim * 0.2)
			att.size = Vector2(dim * 0.4, dim * 0.3)
			c.add_child(att)
	# nome sotto
	var pn := PanelContainer.new()
	var st2 := stile(Color(0.05, 0.03, 0.04, 0.85), ORO_SCURO if vivo else Color(0.25, 0.25, 0.28), 1, 8)
	st2.content_margin_top = 2
	st2.content_margin_bottom = 2
	st2.content_margin_left = 10
	st2.content_margin_right = 10
	st2.shadow_size = 0
	pn.add_theme_stylebox_override("panel", st2)
	pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nome_txt := str(g["n"])
	if fine:
		nome_txt += " - " + Dati.nome(m.ruolo(i))
	elif dich != "":
		nome_txt += " (" + Dati.nome(dich) + ")"
	var ln := testo(nome_txt, 24 if (not fine and dich == "") else 20, PERGAMENA if vivo else TENUE, F_NOME, 0, HORIZONTAL_ALIGNMENT_CENTER)
	if fine:
		ln.add_theme_color_override("font_color", SANGUE.lightened(0.25) if m.male(i) else Color("9fd0ff"))
	pn.add_child(ln)
	c.add_child(pn)
	var largo := maxf(dim * 1.5, 160.0 if (not fine and dich == "") else 250.0)
	pn.custom_minimum_size = Vector2(largo, 0)
	pn.position = Vector2(dim * 0.5 - largo * 0.5, dim + 2)

func _centro(m: Motore, centro: Vector2, rx: float, ry: float) -> void:
	var S: Dictionary = m.S
	var nar: Dictionary = main.narrazione
	var w := minf(rx * 1.1, 660.0)
	var p := pannello(Color(0.06, 0.035, 0.05, 0.8), ORO_SCURO, 2)
	var c := scatola(true, 10)
	var tit := str(nar.get("titolo", ""))
	if tit != "":
		c.add_child(testo(tit, 48, ORO, F_TITOLO, w - 40, HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(testo(str(nar.get("testo", "")), 31, PERGAMENA, F_TESTO, w - 40, HORIZONTAL_ALIGNMENT_CENTER))
	var f: String = S["fase"]
	if f in ["giorno", "accuse"]:
		var t := int(maxf(main.tempo, 0.0))
		var s := "%d:%02d" % [t / 60, t % 60]
		var cosa := "alle accuse" if f == "giorno" else "al tramonto"
		c.add_child(testo(("Mancano %s %s" % [s, cosa]) + ("  (in pausa)" if main.pausa else ""), 36, ORO, F_TITOLO, w - 40, HORIZONTAL_ALIGNMENT_CENTER))
	elif f == "voto":
		var v: Dictionary = S["voto"]
		if v.get("aperto", false):
			var mancano := m.domande.size()
			c.add_child(testo("Votate sul telefono: %s va giustiziato?  (mancano %d)" % [m.nome(int(v["b"])), mancano], 32, ORO, F_TITOLO, w - 40, HORIZONTAL_ALIGNMENT_CENTER))
	elif f == "rivela":
		var mancano := m.domande.size()
		c.add_child(testo("Giocatori che devono ancora guardare: %d" % mancano, 30, ORO, F_TITOLO, w - 40, HORIZONTAL_ALIGNMENT_CENTER))
	elif f == "fine":
		var r := scatola(false, 12)
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		r.add_child(bottone("NUOVA PARTITA", 28, main.nuova_partita, true, 320))
		c.add_child(r)
	p.add_child(c)
	p.custom_minimum_size = Vector2(w, 0)
	metti(p, Vector2(centro.x - w * 0.5, centro.y - 150), Vector2(w, 0))
	# riposiziona dopo il calcolo dell'altezza
	p.resized.connect(func(): p.position.y = centro.y + 50.0 - p.size.y * 0.5)

func _colonna(m: Motore, x: float, y: float, w: float, h: float) -> void:
	var S: Dictionary = m.S
	var col := scatola(true, 14)
	var f: String = S["fase"]
	# comandi del tavolo
	if f in ["giorno", "accuse"]:
		var pc := pannello()
		var cc := scatola(true, 10)
		cc.add_child(testo("Comandi del giorno", 30, ORO, F_TITOLO, w - 40, HORIZONTAL_ALIGNMENT_CENTER))
		var r1 := scatola(false, 10)
		if f == "giorno":
			r1.add_child(bottone("APRI LE ACCUSE", 24, func(): main.comando_tavolo("accuse"), true, (w - 50) * 0.5))
		r1.add_child(bottone("CHIUDI IL GIORNO", 24, func(): main.comando_tavolo("fine"), true, (w - 50) * (0.5 if f == "giorno" else 1.0)))
		cc.add_child(r1)
		var r2 := scatola(false, 10)
		r2.add_child(bottone("+1 MINUTO", 22, func(): main.comando_tavolo("piu"), true, (w - 50) * 0.5))
		r2.add_child(bottone("RIPRENDI" if main.pausa else "PAUSA", 22, func(): main.comando_tavolo("pausa"), true, (w - 50) * 0.5))
		cc.add_child(r2)
		pc.add_child(cc)
		col.add_child(pc)
	# accuse di oggi
	if f in ["giorno", "accuse", "voto", "crepuscolo"]:
		var pa := pannello()
		var ca := scatola(true, 6)
		ca.add_child(testo("Accuse di oggi", 30, ORO, F_TITOLO, w - 40, HORIZONTAL_ALIGNMENT_CENTER))
		var bl: Dictionary = S["blocco"]
		if int(bl["p"]) >= 0:
			ca.add_child(testo("Sul patibolo: %s (%d voti)" % [m.nome(int(bl["p"])), int(bl["v"])], 27, SANGUE.lightened(0.3), F_TITOLO, w - 40))
		elif int(bl["v"]) > 0:
			ca.add_child(testo("Pareggio a %d voti: patibolo vuoto" % int(bl["v"]), 26, TENUE, F_TESTO, w - 40))
		if S["nominati"].is_empty():
			ca.add_child(testo("Nessuna accusa." if f != "giorno" else "Le accuse si aprono dopo la discussione.", 25, TENUE, F_TESTO, w - 40))
		else:
			ca.add_child(testo("Già accusati: " + m._nomi(S["nominati"]), 25, PERGAMENA, F_TESTO, w - 40))
		pa.add_child(ca)
		col.add_child(pa)
	# cronaca
	var pl := pannello()
	var cl := scatola(true, 6)
	cl.add_child(testo("Cronaca" if f != "fine" else "Cosa è successo davvero", 30, ORO, F_TITOLO, w - 40, HORIZONTAL_ALIGNMENT_CENTER))
	var righe: Array = S["log"].slice(-9) if f != "fine" else S["storia"].slice(-14)
	for t in righe:
		cl.add_child(testo(str(t), 22 if f != "fine" else 20, PERGAMENA, F_TESTO, w - 40))
	pl.add_child(cl)
	col.add_child(pl)
	metti(col, Vector2(x, y), Vector2(w, 0))
	# voce sì/no in basso
	var bv := bottone("Voce: " + ("sì" if main.opz["voce"] else "no"), 20, func():
		main.opz["voce"] = not main.opz["voce"]
		if not main.opz["voce"]:
			main.rete.parla("", false)
		ridisegna(), true, 160)
	metti(bv, Vector2(size.x - 190, size.y - 80))
	metti(bottone("AIUTO E REGOLE", 20, func(): main.apri_aiuto("personaggi", 0), true, 230), Vector2(size.x - 440, size.y - 80))

# ------------------------------------------------------------------ aiuto: tutorial, regole, personaggi, notte, eventi
const SEZIONI_AIUTO := [["tutorial", "Tutorial"], ["regole", "Regole"], ["personaggi", "Personaggi"], ["notte", "Ordine della notte"], ["eventi", "Eventi"], ["glossario", "Glossario"]]
var _aiuto_dati := {}

func aiuto_dati() -> Dictionary:
	if _aiuto_dati.is_empty():
		var f := FileAccess.open("res://data/aiuto.json", FileAccess.READ)
		_aiuto_dati = JSON.parse_string(f.get_as_text())
	return _aiuto_dati

func _aiuto() -> void:
	var A: Dictionary = main.aiuto
	var D := aiuto_dati()
	var W := size.x
	var H := size.y
	# velo scuro sopra tutto
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.015, 0.025, 0.72)
	metti(fondo, Vector2.ZERO, Vector2(W, H))
	# schede in alto
	var r := scatola(false, 10)
	for s in SEZIONI_AIUTO:
		var sez: String = s[0]
		var b := bottone(s[1], 24, func(): main.apri_aiuto(sez, 0), true, 0)
		b.custom_minimum_size = Vector2(0, 54)
		if A["sez"] == sez:
			b.add_theme_stylebox_override("normal", stile(Color(0.55, 0.12, 0.08, 1), Color.WHITE, 3, 10))
		r.add_child(b)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(sp)
	r.add_child(bottone("CHIUDI", 24, func(): main.chiudi_aiuto(), true, 170))
	metti(r, Vector2(30, 20), Vector2(W - 60, 56))
	var area := Rect2(30, 100, W - 60, H - 200)
	var pagine := 1
	match str(A["sez"]):
		"tutorial":
			var l: Array = D["tutorial"]
			pagine = l.size()
			var p: Dictionary = l[clampi(int(A["pag"]), 0, pagine - 1)]
			_pagina_illustrata(area, str(p["img"]), str(p["titolo"]), str(p["testo"]), "Passo %d di %d" % [int(A["pag"]) + 1, pagine])
		"eventi":
			var l: Array = D["eventi"]
			pagine = int(ceil(l.size() / 2.0))
			var k := clampi(int(A["pag"]), 0, pagine - 1)
			for j in 2:
				if k * 2 + j < l.size():
					var e: Dictionary = l[k * 2 + j]
					var mezza := Rect2(area.position + Vector2(0, j * area.size.y * 0.5), Vector2(area.size.x, area.size.y * 0.5 - 10))
					_pagina_illustrata(mezza, str(e["img"]), str(e["titolo"]), str(e["testo"]), "")
		"regole":
			var l: Array = D["regole"]
			var per := 3
			pagine = int(ceil(l.size() / float(per)))
			var k := clampi(int(A["pag"]), 0, pagine - 1)
			var col := scatola(false, 20)
			for j in per:
				if k * per + j >= l.size():
					break
				var sez: Dictionary = l[k * per + j]
				var p := pannello()
				var v := scatola(true, 10)
				var w := (area.size.x - 40) / per - 40
				v.add_child(testo(str(sez["titolo"]), 38, ORO, F_TITOLO, w, HORIZONTAL_ALIGNMENT_CENTER))
				for punto in sez["punti"]:
					v.add_child(testo("- " + str(punto), 25, PERGAMENA, F_TESTO, w))
				p.add_child(v)
				p.custom_minimum_size = Vector2(w + 40, area.size.y - 20)
				col.add_child(p)
			metti(col, area.position)
		"personaggi":
			pagine = 1
			_aiuto_personaggi(area, A)
		"notte":
			pagine = 1
			_aiuto_notte(area)
		"glossario":
			var p := pannello()
			var v := scatola(true, 12)
			for g in D["glossario"]:
				var riga := scatola(false, 16)
				var t := testo(str(g["t"]), 30, ORO, F_TITOLO)
				t.custom_minimum_size.x = 300
				riga.add_child(t)
				riga.add_child(testo(str(g["x"]), 27, PERGAMENA, F_TESTO, area.size.x - 420))
				v.add_child(riga)
			p.add_child(v)
			metti(p, area.position, Vector2(area.size.x, 0))
	main.aiuto["pagine"] = pagine
	if pagine > 1:
		var nav := scatola(false, 20)
		nav.alignment = BoxContainer.ALIGNMENT_CENTER
		nav.add_child(bottone("INDIETRO", 26, func(): main.apri_aiuto(str(A["sez"]), int(A["pag"]) - 1), int(A["pag"]) > 0, 220))
		nav.add_child(testo("%d / %d" % [int(A["pag"]) + 1, pagine], 30, PERGAMENA, F_TITOLO, 120, HORIZONTAL_ALIGNMENT_CENTER))
		nav.add_child(bottone("AVANTI", 26, func(): main.apri_aiuto(str(A["sez"]), int(A["pag"]) + 1), int(A["pag"]) < pagine - 1, 220))
		metti(nav, Vector2(0, H - 86), Vector2(W, 64))

func _pagina_illustrata(area: Rect2, img: String, titolo: String, corpo: String, nota: String) -> void:
	var r := scatola(false, 30)
	var lw := area.size.x * 0.52
	var ih := minf(area.size.y, lw * 9.0 / 16.0)
	var fig := figura(img_scena(img), lw, ih)
	fig.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.add_child(fig)
	var p := pannello()
	var v := scatola(true, 14)
	var tw := area.size.x - lw - 80
	if nota != "":
		v.add_child(testo(nota, 24, TENUE, F_TITOLO, tw))
	v.add_child(testo(titolo, 44, ORO, F_TITOLO, tw))
	v.add_child(testo(corpo, 28 if corpo.length() < 520 else 25, PERGAMENA, F_TESTO, tw))
	p.add_child(v)
	p.custom_minimum_size = Vector2(tw + 40, ih)
	r.add_child(p)
	metti(r, area.position, Vector2(area.size.x, ih))

func _aiuto_personaggi(area: Rect2, A: Dictionary) -> void:
	var ed: String = A.get("ed", main.opz["ed"] if main.motore == null else main.motore.S["ed"])
	var D := aiuto_dati()
	# scelta del copione
	var rc := scatola(false, 10)
	for e in ["tb", "bmr", "sv"]:
		var ee: String = e
		var b := bottone(str(Dati.info_copione(e)["en"]), 22, func(): main.aiuto_imposta(ee, ""), true, 260)
		if e == ed:
			b.add_theme_stylebox_override("normal", stile(Color(0.55, 0.12, 0.08, 1), Color.WHITE, 3, 10))
		rc.add_child(b)
	metti(rc, area.position)
	var ids := Dati.copione(ed)
	var sel := str(A.get("sel", ""))
	if sel == "" or not sel in ids:
		sel = ids[0]
	# griglia dei gettoni a sinistra
	var gw := area.size.x * 0.56
	var cols := 7
	var dim := minf(gw / cols - 10, (area.size.y - 90) / 4.0 - 42)
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 4)
	for id in ids:
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size = Vector2(dim, dim + 34)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		if id == sel:
			b.add_theme_stylebox_override("normal", stile(Color(0.45, 0.1, 0.06, 0.8), ORO, 2, 10))
		var v := scatola(true, 0)
		v.add_child(figura(gettone(id), dim, dim))
		var t := testo(Dati.nome(id), 14, PERGAMENA, F_NOME, dim, HORIZONTAL_ALIGNMENT_CENTER)
		t.custom_minimum_size.y = 34
		v.add_child(t)
		b.add_child(v)
		var idd: String = id
		b.pressed.connect(func(): main.aiuto_imposta(ed, idd))
		g.add_child(b)
	metti(g, area.position + Vector2(0, 70))
	# scheda del personaggio scelto a destra
	var p := pannello()
	var v := scatola(true, 12)
	var w := area.size.x - gw - 70
	var info := Dati.p(sel)
	var rr := scatola(false, 18)
	rr.add_child(figura(gettone(sel), 230, 230))
	var tt := scatola(true, 6)
	tt.add_child(testo(Dati.nome(sel), 46, ORO, F_TITOLO, w - 270))
	tt.add_child(testo("%s (%s) - %s" % [Dati.NOMI_TIPO[Dati.tipo(sel)], "Buono" if Dati.buono(sel) else "Malvagio", info["en"]], 25, TENUE, F_TITOLO, w - 270))
	var quando := []
	if info["prima"]:
		quando.append("prima notte")
	if info["altre"]:
		quando.append("altre notti")
	tt.add_child(testo("Si sveglia: " + (", ".join(quando) if quando.size() > 0 else "mai di notte"), 24, TENUE, F_TESTO, w - 270))
	rr.add_child(tt)
	v.add_child(rr)
	v.add_child(testo(str(D["descr"].get(sel, info["abilita"])), 29, PERGAMENA, F_TESTO, w))
	v.add_child(testo("Se qualcuno lo dichiara: " + str(D.get("se_dich", {}).get(sel, "")), 24, Color("e6d3a8"), F_TESTO, w))
	if info["promemoria"].size() > 0:
		v.add_child(testo("Segnalini del Narratore: " + ", ".join(info["promemoria"]), 22, TENUE, F_TESTO, w))
	p.add_child(v)
	metti(p, area.position + Vector2(gw + 30, 70), Vector2(w + 40, 0))

func _aiuto_notte(area: Rect2) -> void:
	var ed: String = main.aiuto.get("ed", main.opz["ed"] if main.motore == null else main.motore.S["ed"])
	var rc := scatola(false, 10)
	for e in ["tb", "bmr", "sv"]:
		var ee: String = e
		var b := bottone(str(Dati.info_copione(e)["en"]), 22, func(): main.aiuto_imposta(ee, ""), true, 260)
		if e == ed:
			b.add_theme_stylebox_override("normal", stile(Color(0.55, 0.12, 0.08, 1), Color.WHITE, 3, 10))
		rc.add_child(b)
	metti(rc, area.position)
	var x := area.position.x
	for quale in [["prima", "Prima notte"], ["altre", "Le altre notti"]]:
		var p := pannello()
		var v := scatola(true, 6)
		var w := area.size.x * 0.5 - 50
		v.add_child(testo(quale[1], 36, ORO, F_TITOLO, w, HORIZONTAL_ALIGNMENT_CENTER))
		var l: Array = Dati.ordine(ed, quale[0])
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 20)
		g.add_theme_constant_override("v_separation", 2)
		var k := 0
		for id in l:
			k += 1
			var riga := scatola(false, 8)
			var nome_r := ""
			if id == "minion_info":
				nome_r = "Gli Scagnozzi si riconoscono (7+ giocatori)"
				riga.add_child(figura(gettone("_vuoto"), 40, 40))
			elif id == "demon_info":
				nome_r = "Il Demone conosce Scagnozzi e bluff"
				riga.add_child(figura(gettone("_vuoto"), 40, 40))
			else:
				nome_r = Dati.nome(id)
				riga.add_child(figura(gettone(id), 40, 40))
			riga.add_child(testo("%d. %s" % [k, nome_r], 21, PERGAMENA, F_TESTO, w * 0.5 - 70))
			g.add_child(riga)
		v.add_child(g)
		p.add_child(v)
		metti(p, Vector2(x, area.position.y + 70), Vector2(w + 40, 0))
		x += w + 60


func _annuncio(m: Motore, centro: Vector2) -> void:
	var a: Dictionary = main.annuncio
	var id := str(a["r"])
	var p := pannello(Color(0.07, 0.04, 0.05, 0.96), ORO, 3)
	var r := scatola(false, 24)
	r.add_child(carta_ritratto(id, 300))
	var v := scatola(true, 10)
	var w := 520.0
	v.add_child(testo(str(a["testo"]), 30, TENUE, F_TITOLO, w))
	v.add_child(testo(Dati.nome(id), 56, ORO, F_TITOLO, w))
	v.add_child(testo("%s - %s" % [Dati.NOMI_TIPO[Dati.tipo(id)], "Buono" if Dati.buono(id) else "Malvagio"], 26, TENUE, F_TITOLO, w))
	v.add_child(testo(str(aiuto_dati()["descr"].get(id, Dati.p(id).get("abilita", ""))), 30, PERGAMENA, F_TESTO, w))
	v.add_child(testo(str(aiuto_dati().get("se_dich", {}).get(id, "")), 24, Color("e6d3a8"), F_TESTO, w))
	r.add_child(v)
	p.add_child(r)
	metti(p, Vector2(centro.x - 450, centro.y - 260), Vector2(900, 0))
