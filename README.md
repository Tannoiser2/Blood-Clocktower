# Blood on the Clocktower

Versione digitale del party game di bluff e deduzione, con il **Narratore gestito dal computer**.
Da 5 a 15 giocatori (si possono aggiungere giocatori finti). Tutto in italiano.

- **La TV fa da piazza** (Godot 4.7, versione web): sala d'attesa con QR code, cerchio dei giocatori con i gettoni,
  scene illustrate che cambiano con l'alba, il giorno, le accuse, le esecuzioni, le morti e la notte, e la voce del
  Narratore (sintesi vocale italiana del browser).
- **Ogni giocatore usa il telefono** (`telefono.html`, pagina leggera HTML/JS): personaggio segreto, domande notturne del
  Narratore, informazioni ricevute, dichiarazioni, accuse, voti, abilità pubbliche e appunti dei sospetti.
- **Online** con Firebase (radice `clocktower`, regola comune della ludoteca). I segreti di ogni giocatore viaggiano
  velati in `labels/<posto>`, lo stato pubblico in `game`. La partita si salva all'inizio di ogni notte e di ogni
  giorno e il tavolo può riprenderla.
- **Tutorial, regole e aiuto di gioco** sulla TV (pulsante nella sala e durante la partita) e sul telefono (scheda AIUTO):
  tutorial passo passo dell'interfaccia, regolamento dettagliato, scheda di ogni personaggio, ordine della notte, eventi,
  glossario.

## Cosa c'è

- I tre copioni base: **Trouble Brewing**, **Bad Moon Rising**, **Sects & Violets**: tutti i 72 personaggi con le loro
  regole (veleno, ubriachezza, Spia e Recluso che si registrano diversi, follia, Vortox, La Mente, Zombuul, Fang Gu, Megera,
  Barbiere, gemelli...).
- Distribuzione ufficiale per numero di giocatori con i modificatori (Barone, Padrino, Fang Gu, Vigormortis), Ubriacone,
  Lunatico, bluff del Demone, falsa pista dell'Indovino, informazioni della prima notte con 7+ giocatori.
- Giorno con discussione a tempo, accuse, votazioni dal telefono (anche il voto unico dei morti), patibolo, Vergine, Strega,
  Maggiordomo, Giustiziere, Pettegolo, Giocoliere, Artista, Savant, Figlia della Luna, Imbranato.
- Gettoni originali del modulo di Tabletop Simulator ricomposti in italiano (`tools/prepara_gettoni.py`), con i nomi della
  traduzione italiana (BoTC_ITA_V2).
- Scene illustrate generate con Kling AI (`assets/scene/`).
- Giocatori finti: ragionano con le loro informazioni, dichiarano, raccontano ciò che sanno (il Male inventa), accusano e votano.

## Sviluppo

- `scripts/motore.gd` regole e Narratore, `scripts/ia.gd` giocatori finti, `scripts/main.gd` tavolo e rete,
  `scripts/vista.gd` schermate della TV, `web/` telefoni e ponte con Firebase.
- `data/personaggi.json` (da `tools/personaggi.py`) e `data/aiuto.json` (da `tools/aiuto.py`).
- `godot --headless --path . --script tests/sim.gd` gioca partite automatiche (`PARTITE=300`, `ED=tb|bmr|sv`).
- `tools/costruisci_web.sh` costruisce `build/web`; `node tests/browser.mjs build/web /tmp/prova tb 5 2` prova tavolo e
  telefoni nel browser; `node tests/foto_aiuto.mjs` fotografa le schermate di aiuto; `python3 tools/controlla_glifi.py`
  controlla i caratteri nei font.
- Si pubblica a mano (Actions, Pubblica) o con un commit che contiene `[pubblica]`.
