# Genera data/aiuto.json: tutorial (gioco e interfaccia), regolamento dettagliato, aiuto di gioco
# (descrizione di ogni personaggio, eventi, glossario). Lo leggono la TV (Godot) e i telefoni.
import json, os

TUTORIAL = [
 ("copertina", "Benvenuti a Ravenswood Bluff",
  "Blood on the Clocktower è un gioco di bluff e deduzione. In un villaggio si nasconde un Demone che uccide ogni notte, aiutato dai suoi Scagnozzi. "
  "Tutti gli altri sono Buoni: Cittadini con abilità utili e Forestieri un po' sfortunati. Il Bene vince se giustizia il Demone; il Male vince se restano vivi solo due giocatori. "
  "In questa versione il Narratore è il computer: dà i personaggi, sveglia i giocatori di notte, dà le informazioni e tiene il conto di tutto."),
 ("taverna", "La TV e i telefoni",
  "La TV (o l'iPad collegato alla TV) è la piazza del villaggio: mostra solo ciò che è pubblico. Ognuno gioca con il proprio telefono, che è il suo segreto: personaggio, scelte notturne, informazioni e voti. "
  "Per entrare: inquadrate il QR code sulla TV (o aprite la pagina del telefono e scrivete il codice di 4 lettere) e scrivete il vostro nome. "
  "Il primo che entra è il capotavola: dal suo telefono, o dalla TV, sceglie il copione, quanti giocatori finti aggiungere (servono da 5 a 15 giocatori), quanto dura la discussione e se il Narratore parla."),
 ("grimorio", "Il tuo personaggio",
  "All'inizio ogni telefono mostra il tuo gettone: nome del personaggio, tipo (Cittadino, Forestiero, Scagnozzo o Demone), squadra (Buono o Malvagio) e abilità. Guardalo coprendo lo schermo, poi tocca HO VISTO. "
  "Durante la partita la scheda IO lo tiene coperto: toccalo per rivederlo. Sotto trovi «Quello che sai»: tutte le informazioni che il Narratore ti ha dato, con le più recenti in rosso."),
 ("notte", "La notte",
  "Quando cala la notte la TV si oscura e suona la campana. Tutti guardano il proprio telefono, anche chi non ha nulla da fare: così nessuno capisce chi sta agendo. "
  "Il Narratore sveglia i personaggi nell'ordine della notte: quando tocca a te il telefono vibra e ti fa una domanda (scegli un giocatore, un personaggio, sì o no). Tocca le scelte e poi CONFERMA. "
  "Le risposte arrivano subito tra le tue informazioni. Se non hai nulla da fare puoi annotare i tuoi sospetti nella scheda SOSPETTI: restano solo sul tuo telefono."),
 ("alba", "L'alba",
  "Al mattino il Narratore annuncia chi è morto nella notte (o che non è morto nessuno). I morti restano in gioco: parlano, discutono e hanno ancora un solo voto per tutta la partita, segnato dal gettone bianco accanto al loro sudario sulla TV."),
 ("giorno", "Il giorno: discussione",
  "Di giorno si parla a voce, in piazza o in disparte. Sulla TV scorre il tempo della discussione. Dal telefono, nella scheda AZIONI, puoi: dichiarare un personaggio (compare sul tuo gettone in TV, e puoi mentire), "
  "usare le abilità pubbliche (Giustiziere, Pettegolo, Giocoliere: chiunque può bluffare di averle) e, se ce l'hai, l'abilità privata (Artista, Savant). Nella scheda PIAZZA vedi chi è vivo, chi è morto e il ritratto del personaggio che ciascuno ha dichiarato; nella scheda DIARIO trovi tutto quello che è successo in piazza (morti, accuse, chi ha votato SÌ, dichiarazioni)."),
 ("voto", "Accuse e votazioni",
  "Finita la discussione si aprono le accuse (il capotavola può aprirle prima, o chiudere il giorno). Ogni giocatore vivo può accusare una volta al giorno, e ognuno può essere accusato una volta al giorno: AZIONI, ACCUSA, scegli il nome. "
  "Subito tutti votano dal telefono, SÌ o NO. Servono almeno metà dei voti dei vivi, ma non basta: per andare sul patibolo bisogna anche prendere PIÙ voti di chi ci sta già. Se un altro ne ha di più, resta lui; a parità il patibolo si svuota. Il Narratore lo spiega a ogni votazione."),
 ("esecuzione", "Il crepuscolo e l'esecuzione",
  "Al tramonto chi è sul patibolo viene giustiziato. Si può anche non giustiziare nessuno. Poi torna la notte. "
  "Ogni morte avvicina la fine: con due soli giocatori vivi il Male vince. Usate le informazioni, scoprite chi mente e giustiziate il Demone."),
 ("bene", "Fine della partita",
  "Quando una squadra vince, la TV rivela tutti i personaggi e racconta cosa è successo davvero ogni notte. Il capotavola può iniziare una nuova partita con gli stessi giocatori. "
  "Se la TV si chiude per sbaglio, riaprendola si può riprendere la partita salvata: i telefoni rientrano con lo stesso nome."),
]

REGOLE = [
 ("Lo scopo", [
  "Il Bene (Cittadini e Forestieri) vince quando il Demone muore.",
  "Il Male (Demone e Scagnozzi) vince quando restano vivi solo 2 giocatori, oppure per un'abilità particolare (Santo giustiziato, gemello Buono giustiziato, Vortox, Imbranato...).",
  "Chi muore non è eliminato: continua a giocare, a parlare e vince o perde con la sua squadra."]),
 ("I personaggi", [
  "Cittadini (Buoni): abilità che aiutano il villaggio, quasi sempre informazioni.",
  "Forestieri (Buoni): abilità che ostacolano il Bene; vanno gestiti con astuzia.",
  "Scagnozzi (Malvagi): aiutano il Demone, avvelenano, proteggono, confondono.",
  "Demone (Malvagio): uccide di notte. Se muore, di solito vince il Bene.",
  "Quanti per tipo dipende dal numero di giocatori (vedi la tabella). Alcuni personaggi la cambiano: il Barone aggiunge 2 Forestieri, il Padrino ne toglie o aggiunge 1, il Fang Gu ne aggiunge 1, il Vigormortis ne toglie 1."]),
 ("Distribuzione", [
  "5 giocatori: 3 Cittadini, 0 Forestieri, 1 Scagnozzo, 1 Demone.",
  "6: 3, 1, 1, 1.   7: 5, 0, 1, 1.   8: 5, 1, 1, 1.   9: 5, 2, 1, 1.",
  "10: 7, 0, 2, 1.   11: 7, 1, 2, 1.   12: 7, 2, 2, 1.",
  "13: 9, 0, 3, 1.   14: 9, 1, 3, 1.   15: 9, 2, 3, 1."]),
 ("La prima notte", [
  "Con 7 o più giocatori, il Male si conosce: gli Scagnozzi scoprono chi è il Demone, il Demone scopre i suoi Scagnozzi.",
  "Il Demone riceve 3 bluff: tre personaggi Buoni che non sono in gioco, perfetti per mentire.",
  "Poi si svegliano i personaggi della prima notte (vedi l'ordine della notte). Il Demone di solito non uccide la prima notte."]),
 ("Le altre notti", [
  "Il Narratore sveglia uno alla volta i personaggi indicati con «Ogni notte» o «Ogni notte*» (l'asterisco vuol dire: non la prima).",
  "Chi muore di notte lo scopre all'alba, insieme a tutti. Alcuni personaggi agiscono anche da morti (Ammaestratore di Corvi, Saggio...).",
  "Le scelte si fanno sul telefono: nessuno deve vedere lo schermo degli altri."]),
 ("Il giorno", [
  "Si discute liberamente. Si può dire la verità, mentire, tacere, mostrare o non mostrare il telefono (ma sul telefono non c'è nulla da mostrare che provi qualcosa: si può sempre mentire).",
  "Dichiarare un personaggio dal telefono lo rende pubblico sulla TV: serve anche alla follia (Ipnotista, Mutante).",
  "Le abilità pubbliche (Giustiziere, Pettegolo, Giocoliere) si annunciano a tutti: chiunque può fingere di averle, il Narratore sa chi le ha davvero."]),
 ("Accuse", [
  "Si aprono dopo la discussione. Ogni giocatore vivo può accusare una sola volta al giorno; ogni giocatore può essere accusato una sola volta al giorno.",
  "I morti non possono accusare. La Vergine e la Strega reagiscono alle accuse."]),
 ("Votazioni", [
  "Dopo ogni accusa votano tutti insieme dal telefono. I vivi votano sempre; i morti hanno un solo voto per tutta la partita, che si consuma quando votano SÌ.",
  "Servono almeno metà dei voti dei vivi (arrotondata per eccesso). Se l'accusato ne prende di più di chi è già sul patibolo, lo sostituisce; a parità il patibolo si svuota.",
  "Il Maggiordomo può votare solo se vota anche il suo padrone: altrimenti il suo SÌ non conta."]),
 ("Esecuzione", [
  "Al crepuscolo chi è sul patibolo viene giustiziato. Al massimo un'esecuzione al giorno.",
  "Il giustiziato muore, a meno di protezioni (Avvocato del Diavolo, Pacifista, Matto, Zombuul, Donna del Tè, Marinaio...).",
  "Con il Vortox in gioco, un giorno senza esecuzioni fa vincere il Male. Con il Sindaco vivo, 3 giocatori in vita e nessuna esecuzione vince il Bene."]),
 ("Ubriachi e avvelenati", [
  "Un personaggio ubriaco o avvelenato non ha abilità, ma non lo sa: il Narratore lo sveglia normalmente e può dargli informazioni false.",
  "L'Ubriacone crede di essere un Cittadino che non è in gioco: è ubriaco per tutta la partita.",
  "L'Avvelenatore avvelena per una notte e il giorno dopo; altri personaggi (Pukka, No Dashii, Vigormortis, Ammaliatore) avvelenano più a lungo."]),
 ("Registrarsi come", [
  "Alcuni personaggi possono risultare diversi alle abilità degli altri: il Recluso può risultare Malvagio, Scagnozzo o Demone; la Spia può risultare Buona, Cittadino o Forestiero.",
  "Il Narratore decide caso per caso: nessuna informazione è sicura al cento per cento."]),
 ("Follia", [
  "Essere «Ossessionato» di essere un personaggio vuol dire cercare di convincere tutti di esserlo.",
  "Qui la follia si mostra dichiarando quel personaggio dal telefono. Chi viene reso folle dall'Ipnotista e non lo dichiara rischia l'esecuzione al tramonto; il Mutante che si dichiara Forestiero pure."]),
 ("Il Narratore", [
  "Il Narratore è imparziale ma cerca una partita equilibrata e divertente: quando un'informazione può essere falsa (ubriachi, avvelenati, Vortox) sceglie risposte credibili.",
  "Se un giocatore non risponde per molto tempo, il Narratore sceglie al suo posto (al voto: NO)."]),
 ("Giocatori finti", [
  "Si possono aggiungere giocatori finti per arrivare a 5 o per provare il gioco. Ragionano con le loro informazioni, dichiarano un personaggio, raccontano ciò che sanno (il Male inventa), accusano e votano.",
  "Sono utili, ma il cuore del gioco è la discussione fra persone vere."]),
]

EVENTI = [
 ("morte", "Morte nella notte", "Il Demone (o un'altra abilità) ha ucciso qualcuno. All'alba la TV mostra la scena e il nome; sul gettone compare il sudario nero."),
 ("salvi", "Nessun morto", "Nessuno è morto: forse il Monaco ha protetto la vittima, il Soldato ha resistito, il Demone era bloccato dall'Esorcista... o il Po sta caricando."),
 ("esecuzione", "Esecuzione", "Al crepuscolo chi è sul patibolo viene giustiziato. A volte non muore: c'è una protezione."),
 ("voto", "Accusa e votazione", "Un giocatore ne accusa un altro e tutti votano dal telefono. Sulla TV compaiono i SÌ e i no sopra i gettoni."),
 ("giustiziere", "Il Giustiziere", "Un giocatore scocca pubblicamente un dardo: se è il vero Giustiziere e colpisce il Demone, il Demone muore. Altrimenti non succede nulla."),
 ("veleno", "Maledizione e veleno", "La Strega maledice: se il maledetto accusa qualcuno, muore subito. Veleno e ubriachezza non si vedono: si scoprono dalle informazioni sbagliate."),
 ("fantasma", "I morti", "Chi è morto resta in gioco: parla e ha un solo voto per tutta la partita (il gettone bianco). Figlia della Luna e Imbranato scelgono qualcuno appena scoprono di essere morti."),
 ("alba", "Resurrezione", "Il Professore può riportare in vita un Cittadino morto; lo Shabaloth può «rigurgitare» una sua vittima."),
 ("bene", "Vittoria del Bene", "Il Demone è morto (e nessuno ha preso il suo posto), oppure il Sindaco è sopravvissuto con 3 vivi senza esecuzioni."),
 ("male", "Vittoria del Male", "Restano due giocatori vivi, oppure un'abilità malvagia ha avuto successo (Santo o gemello Buono giustiziati, Vortox, Imbranato, La Mente)."),
]

GLOSSARIO = [
 ("Accusare", "Proporre un giocatore per l'esecuzione (nel regolamento inglese: nominate)."),
 ("Allineamento", "La squadra: Buono o Malvagio."),
 ("Bluff", "Personaggio Buono non in gioco che il Male può fingere di essere."),
 ("Grimorio", "Il libro del Narratore con tutti i personaggi e i segnalini: la Spia lo vede."),
 ("Ogni notte*", "Ogni notte tranne la prima."),
 ("Patibolo", "Chi ha preso più voti oggi: verrà giustiziato al tramonto."),
 ("Vicini", "I giocatori seduti accanto sul cerchio della TV (saltando i morti, quando l'abilità dice «vivi»)."),
 ("Passi", "Distanza sul cerchio, contando i posti (per l'Orologiaio)."),
 ("Registrarsi", "Risultare a un'abilità diversi da ciò che si è (Spia, Recluso)."),
 ("Ossessionato", "Folle: devi convincere tutti di essere un certo personaggio."),
]

# descrizione di ogni personaggio: come funziona davvero, cosa succede sul telefono, un consiglio
DESCR = {
 "washerwoman": "La prima notte il telefono ti mostra due giocatori e un Cittadino: uno dei due è quel Cittadino. Un'informazione solida per scagionare qualcuno.",
 "librarian": "La prima notte scopri due giocatori e un Forestiero: uno dei due è quel Forestiero. Se non ci sono Forestieri te lo dice. L'Ubriacone conta come Forestiero.",
 "investigator": "La prima notte scopri due giocatori e uno Scagnozzo: uno dei due è quello Scagnozzo. Attento al Recluso, che può sembrare uno Scagnozzo.",
 "chef": "La prima notte scopri quante coppie di Malvagi siedono vicini sul cerchio. Zero vuol dire che nessun Malvagio è accanto a un altro.",
 "empath": "Ogni notte scopri quanti dei tuoi due vicini vivi sono Malvagi. Se un vicino muore, il conteggio passa al successivo vivo.",
 "fortune_teller": "Ogni notte scegli due giocatori sul telefono: scopri se uno dei due è il Demone. Un giocatore Buono (la falsa pista) risulta sempre Demone per te.",
 "undertaker": "Ogni notte dopo un'esecuzione scopri il personaggio di chi è stato giustiziato. Se oggi non è stato giustiziato nessuno, non ti svegli.",
 "monk": "Dalla seconda notte scegli un giocatore (non te stesso): stanotte il Demone non può ucciderlo.",
 "ravenkeeper": "Se muori di notte, il Narratore ti sveglia comunque: scegli un giocatore e scopri il suo personaggio.",
 "virgin": "La prima volta che vieni accusato, se chi ti accusa è un Cittadino viene giustiziato all'istante e il giorno finisce. Un ottimo modo per confermare qualcuno.",
 "slayer": "Una volta per partita, di giorno, dalla scheda AZIONI scegli pubblicamente un giocatore: se è il Demone muore. Chiunque può fingere di farlo.",
 "soldier": "Il Demone non può ucciderti. Se il Demone ti attacca, non succede nulla.",
 "mayor": "Se restano 3 giocatori vivi e quel giorno non c'è esecuzione, vince il Bene. Se il Demone ti attacca di notte, può morire un altro al posto tuo.",
 "butler": "Ogni notte scegli il tuo padrone: il giorno dopo il tuo voto SÌ conta solo se vota SÌ anche lui.",
 "drunk": "Non sai di esserlo: il telefono ti mostra un Cittadino che non è in gioco. La tua «abilità» non funziona e le tue informazioni possono essere false.",
 "recluse": "Puoi risultare Malvagio, Scagnozzo o Demone alle abilità degli altri, anche da morto. Sei Buono, ma puoi sembrare il colpevole.",
 "saint": "Se vieni giustiziato, il Bene perde. Fatti conoscere al momento giusto per non finire sul patibolo.",
 "poisoner": "Ogni notte scegli un giocatore: è avvelenato stanotte e domani. La sua abilità non funziona e può ricevere informazioni false.",
 "spy": "Ogni notte vedi tutto il Grimorio (tra le tue informazioni). Puoi risultare Buono, Cittadino o Forestiero.",
 "scarlet_woman": "Se il Demone muore e ci sono almeno 5 giocatori vivi, diventi tu il Demone: il telefono te lo dice.",
 "baron": "Mette in gioco 2 Forestieri in più (al posto di 2 Cittadini). Non fa nulla durante la partita.",
 "imp": "Dalla seconda notte scegli chi uccidere. Se scegli te stesso muori e uno Scagnozzo diventa il nuovo Diavolo.",
 "grandmother": "La prima notte scopri un giocatore Buono e il suo personaggio: è tuo nipote. Se il Demone lo uccide, muori anche tu.",
 "sailor": "Ogni notte scegli un giocatore vivo: uno di voi due è ubriaco fino al crepuscolo. Tu non puoi morire, se non sei ubriaco.",
 "chambermaid": "Ogni notte scegli due giocatori vivi: scopri quanti si sono svegliati stanotte per la loro abilità.",
 "exorcist": "Dalla seconda notte scegli un giocatore diverso dalla volta prima: se è il Demone, scopre chi sei e stanotte non uccide.",
 "innkeeper": "Dalla seconda notte scegli due giocatori: stanotte non possono morire, ma uno dei due è ubriaco fino al crepuscolo.",
 "gambler": "Dalla seconda notte scegli un giocatore e indovina il suo personaggio: se sbagli, muori.",
 "gossip": "Di giorno fai un'affermazione pubblica dalla scheda AZIONI (PETTEGOLEZZO). Se è vera, stanotte muore qualcuno.",
 "courtier": "Una volta per partita, di notte, scegli un personaggio: se è in gioco, è ubriaco per 3 notti e 3 giorni.",
 "professor": "Una volta per partita, dalla seconda notte, scegli un morto: se è un Cittadino torna in vita.",
 "minstrel": "Se uno Scagnozzo muore giustiziato, tutti gli altri sono ubriachi fino al crepuscolo del giorno dopo: una giornata di sola discussione.",
 "tea_lady": "Se entrambi i tuoi vicini vivi sono Buoni, non possono morire in nessun modo.",
 "pacifist": "Un giocatore Buono giustiziato potrebbe non morire: decide il Narratore.",
 "fool": "La prima volta che stai per morire, non muori.",
 "tinker": "Puoi morire in qualunque momento, per decisione del Narratore.",
 "moonchild": "Quando scopri di essere morta, il telefono ti fa scegliere pubblicamente un vivo: se è Buono, morirà stanotte.",
 "goon": "Ogni notte il primo giocatore che ti sceglie con la sua abilità è ubriaco fino al crepuscolo, e tu passi alla sua squadra.",
 "lunatic": "Credi di essere il Demone: il telefono ti mostra un Demone e ti fa «uccidere», ma non succede nulla. Il vero Demone sa chi sei e chi scegli.",
 "godfather": "La prima notte scopri quali Forestieri sono in gioco. Se un Forestiero muore di giorno, la notte dopo scegli qualcuno da uccidere.",
 "devils_advocate": "Ogni notte scegli un vivo (non lo stesso della notte prima): se domani viene giustiziato, non muore.",
 "assassin": "Una volta per partita, dalla seconda notte, uccidi un giocatore: muore anche se è protetto.",
 "mastermind": "Se il Demone muore giustiziato, si gioca un giorno in più: se in quel giorno viene giustiziato un Buono vince il Male, se un Malvagio vince il Bene; senza esecuzioni vince il Male.",
 "zombuul": "Uccidi solo se il giorno prima non è morto nessuno. La prima volta che muori sembri morto ma resti vivo.",
 "pukka": "Ogni notte avveleni un giocatore; quello avvelenato la volta prima muore. Le tue vittime muoiono con una notte di ritardo.",
 "shabaloth": "Dalla seconda notte scegli 2 giocatori: muoiono. A volte una vittima della notte prima torna in vita.",
 "po": "Puoi non uccidere nessuno (scegli NESSUNO): la notte successiva scegli 3 vittime.",
 "clockmaker": "La prima notte scopri quanti passi separano il Demone dal suo Scagnozzo più vicino sul cerchio.",
 "dreamer": "Ogni notte scegli un giocatore: scopri due personaggi, uno Buono e uno Malvagio; uno dei due è il suo.",
 "snake_charmer": "Ogni notte scegli un vivo: se è il Demone vi scambiate personaggio e squadra, e il nuovo Ammaliatore resta avvelenato.",
 "mathematician": "Ogni notte scopri quante abilità hanno funzionato male da ieri per colpa di un'altra abilità (veleno, ubriachezza...).",
 "flowergirl": "Dalla seconda notte scopri se oggi il Demone ha votato.",
 "town_crier": "Dalla seconda notte scopri se oggi uno Scagnozzo ha accusato qualcuno.",
 "oracle": "Dalla seconda notte scopri quanti morti sono Malvagi.",
 "savant": "Ogni giorno, dalla scheda AZIONI, vai dal Narratore: ricevi due affermazioni, una vera e una falsa.",
 "seamstress": "Una volta per partita, di notte, scegli due giocatori: scopri se sono della stessa squadra.",
 "philosopher": "Una volta per partita, di notte, scegli un personaggio Buono: ottieni la sua abilità. Se quel personaggio è in gioco, diventa ubriaco.",
 "artist": "Una volta per partita, di giorno, fai al Narratore una domanda sì o no (scheda AZIONI).",
 "juggler": "Il primo giorno annuncia fino a 5 ipotesi (giocatore e personaggio) dalla scheda AZIONI: la notte dopo scopri quante erano giuste.",
 "sage": "Se il Demone ti uccide, ti svegli e scopri due giocatori: uno dei due è il Demone.",
 "mutant": "Se ti dichiari Forestiero (sei «Ossessionato» di esserlo), il Narratore può giustiziarti.",
 "sweetheart": "Quando muori, un giocatore diventa ubriaco per il resto della partita.",
 "barber": "Se muori, la notte dopo il Demone può scambiare i personaggi di due giocatori.",
 "klutz": "Quando scopri di essere morto, scegli pubblicamente un vivo: se è Malvagio, il Bene perde.",
 "evil_twin": "Tu e un giocatore Buono vi conoscete a vicenda. Se lui viene giustiziato vince il Male; il Bene non vince finché siete vivi tutti e due.",
 "witch": "Ogni notte maledici un giocatore: se domani accusa qualcuno, muore. Quando restano 3 vivi perdi l'abilità.",
 "cerenovus": "Ogni notte scegli un giocatore e un personaggio Buono: domani deve dichiararsi quel personaggio, o potrebbe essere giustiziato.",
 "pit_hag": "Dalla seconda notte trasformi un giocatore in un personaggio non in gioco. Se crei un Demone, quella notte le morti sono decise dal Narratore.",
 "fang_gu": "Dalla seconda notte uccidi. La prima volta che scegli un Forestiero, lui diventa il Fang Gu Malvagio e muori tu al suo posto.",
 "vigormortis": "Dalla seconda notte uccidi. Gli Scagnozzi che uccidi tengono la loro abilità e avvelenano un Cittadino vicino.",
 "no_dashii": "Dalla seconda notte uccidi. I due Cittadini più vicini a te sono sempre avvelenati.",
 "vortox": "Dalla seconda notte uccidi. Le informazioni dei Cittadini sono sempre false; ogni giorno senza esecuzione vince il Male.",
}

qui = os.path.dirname(os.path.abspath(__file__))
P = json.load(open(os.path.join(qui, '..', 'data', 'personaggi.json')))['personaggi']
manca = [p['id'] for p in P if p['id'] not in DESCR]
assert not manca, manca
json.dump({
    'tutorial': [{'img': i, 'titolo': t, 'testo': x} for i, t, x in TUTORIAL],
    'regole': [{'titolo': t, 'punti': l} for t, l in REGOLE],
    'eventi': [{'img': i, 'titolo': t, 'testo': x} for i, t, x in EVENTI],
    'glossario': [{'t': t, 'x': x} for t, x in GLOSSARIO],
    'descr': DESCR,
}, open(os.path.join(qui, '..', 'data', 'aiuto.json'), 'w'), ensure_ascii=False, indent=1)
print('aiuto pronto')
