# Genera data/personaggi.json: tutti i personaggi dei tre copioni base, con nomi e abilità in italiano
# (terminologia della traduzione BoTC_ITA_V2: Cittadini, Forestieri, Scagnozzi, Demone, accusare, Ossessionato).
import json, os
T, F, S, D = 'cittadino', 'forestiero', 'scagnozzo', 'demone'
P = []
def p(id, en, it, tipo, ed, abilita, promemoria=(), prima=False, altre=False, setup=False):
    P.append(dict(id=id, en=en, nome=it, tipo=tipo, ed=ed, abilita=abilita, promemoria=list(promemoria),
                  prima=prima, altre=altre, setup=setup))
# ------------------------------------------------------------------ Trouble Brewing
e = 'tb'
p('washerwoman', 'Washerwoman', 'Lavandaia', T, e, 'Inizi sapendo che 1 di 2 giocatori è un determinato Cittadino.', ['Cittadino', 'Sbagliato'], prima=True)
p('librarian', 'Librarian', 'Bibliotecario', T, e, 'Inizi sapendo che 1 di 2 giocatori è un determinato Forestiero (oppure che non ce ne sono).', ['Forestiero', 'Sbagliato'], prima=True)
p('investigator', 'Investigator', 'Investigatore', T, e, 'Inizi sapendo che 1 di 2 giocatori è un determinato Scagnozzo.', ['Scagnozzo', 'Sbagliato'], prima=True)
p('chef', 'Chef', 'Cuoco', T, e, 'Inizi sapendo quante coppie di giocatori Malvagi siedono vicini.', prima=True)
p('empath', 'Empath', 'Empatico', T, e, 'Ogni notte, scopri quanti dei tuoi 2 vicini vivi sono Malvagi.', prima=True, altre=True)
p('fortune_teller', 'Fortune Teller', 'Indovino', T, e, "Ogni notte, scegli 2 giocatori: scopri se almeno uno dei due è il Demone. C'è un giocatore Buono che per te risulta Demone.", ['Falsa pista'], prima=True, altre=True)
p('undertaker', 'Undertaker', 'Becchino', T, e, 'Ogni notte*, scopri quale personaggio è morto giustiziato oggi.', ['Giustiziato'], altre=True)
p('monk', 'Monk', 'Monaco', T, e, 'Ogni notte*, scegli un giocatore (non te stesso): stanotte è al sicuro dal Demone.', ['Protetto'], altre=True)
p('ravenkeeper', 'Ravenkeeper', 'Ammaestratore di Corvi', T, e, 'Se muori di notte, vieni svegliato e scegli un giocatore: ne scopri il personaggio.', altre=True)
p('virgin', 'Virgin', 'Vergine', T, e, 'La prima volta che vieni accusato, se chi ti accusa è un Cittadino, viene giustiziato immediatamente.', ['Nessuna abilità'])
p('slayer', 'Slayer', 'Giustiziere', T, e, 'Una volta per partita, durante il giorno, scegli pubblicamente un giocatore: se è il Demone, muore.', ['Nessuna abilità'])
p('soldier', 'Soldier', 'Soldato', T, e, 'Sei al sicuro dal Demone.')
p('mayor', 'Mayor', 'Sindaco', T, e, 'Se restano solo 3 giocatori vivi e non avviene nessuna esecuzione, la tua squadra vince. Se muori di notte, potrebbe morire un altro giocatore al posto tuo.')
p('butler', 'Butler', 'Maggiordomo', F, e, 'Ogni notte, scegli un giocatore (non te stesso): domani puoi votare solo se vota anche lui.', ['Padrone'], prima=True, altre=True)
p('drunk', 'Drunk', 'Ubriacone', F, e, 'Non sai di essere l\'Ubriacone. Pensi di essere un Cittadino, ma non lo sei.', ['Ubriaco'], setup=True)
p('recluse', 'Recluse', 'Recluso', F, e, 'Potresti risultare Malvagio, Scagnozzo o Demone, anche da morto.')
p('saint', 'Saint', 'Santo', F, e, 'Se muori giustiziato, la tua squadra perde.')
p('poisoner', 'Poisoner', 'Avvelenatore', S, e, 'Ogni notte, scegli un giocatore: è avvelenato stanotte e domani.', ['Avvelenato'], prima=True, altre=True)
p('spy', 'Spy', 'Spia', S, e, 'Ogni notte vedi il Grimorio. Potresti risultare Buono, Cittadino o Forestiero, anche da morto.', prima=True, altre=True)
p('scarlet_woman', 'Scarlet Woman', 'Donna Scarlatta', S, e, 'Se ci sono 5 o più giocatori vivi e il Demone muore, diventi tu il Demone. (I Viaggiatori non contano.)', ['Demone'])
p('baron', 'Baron', 'Barone', S, e, 'Ci sono Forestieri in più in gioco. [+2 Forestieri]', setup=True)
p('imp', 'Imp', 'Diavolo', D, e, 'Ogni notte*, scegli un giocatore: muore. Se ti uccidi così, uno Scagnozzo diventa il Diavolo.', ['Morto'], altre=True)
# ------------------------------------------------------------------ Bad Moon Rising
e = 'bmr'
p('grandmother', 'Grandmother', 'Nonna', T, e, 'Inizi sapendo un giocatore Buono e il suo personaggio. Se il Demone lo uccide, muori anche tu.', ['Nipote'], prima=True)
p('sailor', 'Sailor', 'Marinaio', T, e, 'Ogni notte, scegli un giocatore vivo: uno di voi due è ubriaco fino al crepuscolo. Non puoi morire.', ['Ubriaco'], prima=True, altre=True)
p('chambermaid', 'Chambermaid', 'Governante', T, e, 'Ogni notte, scegli 2 giocatori vivi (non te stesso): scopri quanti di loro si sono svegliati stanotte per la propria abilità.', prima=True, altre=True)
p('exorcist', 'Exorcist', 'Esorcista', T, e, 'Ogni notte*, scegli un giocatore (diverso dalla notte precedente): se è il Demone, scopre chi sei e stanotte non si sveglia.', ['Scelto'], altre=True)
p('innkeeper', 'Innkeeper', 'Oste', T, e, 'Ogni notte*, scegli 2 giocatori: stanotte non possono morire, ma uno dei due è ubriaco fino al crepuscolo.', ['Protetto', 'Protetto', 'Ubriaco'], altre=True)
p('gambler', 'Gambler', 'Scommettitore', T, e, 'Ogni notte*, scegli un giocatore e indovina il suo personaggio: se sbagli, muori.', ['Morto'], altre=True)
p('gossip', 'Gossip', 'Pettegolo', T, e, 'Ogni giorno puoi fare un\'affermazione pubblica. Stanotte, se era vera, muore un giocatore.', ['Morto'], altre=True)
p('courtier', 'Courtier', 'Cortigiano', T, e, 'Una volta per partita, di notte, scegli un personaggio: è ubriaco per 3 notti e 3 giorni.', ['Ubriaco 3', 'Ubriaco 2', 'Ubriaco 1', 'Nessuna abilità'], prima=True, altre=True)
p('professor', 'Professor', 'Professore', T, e, 'Una volta per partita, di notte*, scegli un giocatore morto: se è un Cittadino, torna in vita.', ['Resuscitato', 'Nessuna abilità'], altre=True)
p('minstrel', 'Minstrel', 'Menestrello', T, e, 'Quando uno Scagnozzo muore giustiziato, tutti gli altri giocatori (tranne i Viaggiatori) sono ubriachi fino al crepuscolo di domani.', ['Tutti ubriachi'])
p('tea_lady', 'Tea Lady', 'Donna del Tè', T, e, 'Se entrambi i tuoi vicini vivi sono Buoni, non possono morire.', ['Non può morire', 'Non può morire'])
p('pacifist', 'Pacifist', 'Pacifista', T, e, 'I giocatori Buoni giustiziati potrebbero non morire.')
p('fool', 'Fool', 'Matto', T, e, 'La prima volta che stai per morire, non muori.', ['Nessuna abilità'])
p('tinker', 'Tinker', 'Aggiustatutto', F, e, 'Potresti morire in qualunque momento.', ['Morto'])
p('moonchild', 'Moonchild', 'Figlia della Luna', F, e, 'Quando scopri di essere morta, scegli pubblicamente 1 giocatore vivo. Stanotte, se è Buono, muore.', ['Morto'])
p('goon', 'Goon', 'Sgherro', F, e, 'Ogni notte, il primo giocatore che ti sceglie con la sua abilità è ubriaco fino al crepuscolo. Diventi del suo allineamento.', ['Ubriaco'])
p('lunatic', 'Lunatic', 'Lunatico', F, e, 'Pensi di essere un Demone, ma non lo sei. Il Demone sa chi sei e chi scegli di notte.', ['Attacco 1', 'Attacco 2', 'Attacco 3'], prima=True, altre=True, setup=True)
p('godfather', 'Godfather', 'Padrino', S, e, 'Inizi sapendo quali Forestieri sono in gioco. Se uno di loro è morto oggi, stanotte scegli un giocatore: muore. [-1 o +1 Forestiero]', ['Morto oggi', 'Morto'], prima=True, altre=True, setup=True)
p('devils_advocate', "Devil's Advocate", 'Avvocato del Diavolo', S, e, 'Ogni notte, scegli un giocatore vivo (diverso dalla notte precedente): se domani viene giustiziato, non muore.', ['Sopravvive'], prima=True, altre=True)
p('assassin', 'Assassin', 'Assassino', S, e, 'Una volta per partita, di notte*, scegli un giocatore: muore, anche se per qualche motivo non potrebbe.', ['Morto', 'Nessuna abilità'], altre=True)
p('mastermind', 'Mastermind', 'La Mente', S, e, 'Se il Demone muore giustiziato (finendo la partita), si gioca un giorno in più. Se in quel giorno viene giustiziato un giocatore, la sua squadra perde.')
p('zombuul', 'Zombuul', 'Zombuul', D, e, 'Ogni notte*, se oggi non è morto nessuno, scegli un giocatore: muore. La prima volta che muori, sembri morto ma resti vivo.', ['Morto', 'Morto finto'], altre=True)
p('pukka', 'Pukka', 'Pukka', D, e, 'Ogni notte, scegli un giocatore: è avvelenato. Il giocatore avvelenato in precedenza muore e torna sano.', ['Avvelenato', 'Morto'], prima=True, altre=True)
p('shabaloth', 'Shabaloth', 'Shabaloth', D, e, 'Ogni notte*, scegli 2 giocatori: muoiono. Un giocatore morto che hai scelto la notte precedente potrebbe essere rigurgitato.', ['Morto', 'Morto', 'Vivo'], altre=True)
p('po', 'Po', 'Po', D, e, 'Ogni notte*, puoi scegliere un giocatore: muore. Se l\'ultima volta non hai scelto nessuno, scegli 3 giocatori stanotte.', ['Morto', 'Morto', 'Morto', '3 attacchi'], altre=True)
# ------------------------------------------------------------------ Sects & Violets
e = 'sv'
p('clockmaker', 'Clockmaker', 'Orologiaio', T, e, 'Inizi sapendo quanti passi separano il Demone dal suo Scagnozzo più vicino.', prima=True)
p('dreamer', 'Dreamer', 'Sognatore', T, e, 'Ogni notte, scegli un giocatore (non te stesso né un Viaggiatore): scopri 1 personaggio Buono e 1 Malvagio, uno dei quali è il suo.', prima=True, altre=True)
p('snake_charmer', 'Snake Charmer', 'Ammaliatore di Serpenti', T, e, 'Ogni notte, scegli un giocatore vivo: se è il Demone, vi scambiate personaggio e allineamento; poi il nuovo Ammaliatore è avvelenato.', ['Avvelenato'], prima=True, altre=True)
p('mathematician', 'Mathematician', 'Matematico', T, e, 'Ogni notte, scopri quante abilità dei giocatori hanno funzionato in modo anomalo (da ieri all\'alba) a causa dell\'abilità di un altro personaggio.', ['Anomalo'], prima=True, altre=True)
p('flowergirl', 'Flowergirl', 'Fioraia', T, e, 'Ogni notte*, scopri se oggi il Demone ha votato.', ['Il Demone ha votato', 'Il Demone non ha votato'], altre=True)
p('town_crier', 'Town Crier', 'Banditore', T, e, 'Ogni notte*, scopri se oggi uno Scagnozzo ha accusato qualcuno.', ['Uno Scagnozzo ha accusato', 'Nessuno Scagnozzo ha accusato'], altre=True)
p('oracle', 'Oracle', 'Oracolo', T, e, 'Ogni notte*, scopri quanti giocatori morti sono Malvagi.', altre=True)
p('savant', 'Savant', 'Savant', T, e, 'Ogni giorno puoi far visita al Narratore per scoprire 2 cose: una è vera e una è falsa.')
p('seamstress', 'Seamstress', 'Sarta', T, e, 'Una volta per partita, di notte, scegli 2 giocatori (non te stesso): scopri se hanno lo stesso allineamento.', ['Nessuna abilità'], prima=True, altre=True)
p('philosopher', 'Philosopher', 'Filosofo', T, e, 'Una volta per partita, di notte, scegli un personaggio Buono: ottieni la sua abilità. Se quel personaggio è in gioco, è ubriaco.', ['Ubriaco', 'Usata'], prima=True, altre=True)
p('artist', 'Artist', 'Artista', T, e, 'Una volta per partita, durante il giorno, fai in privato al Narratore una domanda a cui si risponde sì o no.', ['Nessuna abilità'])
p('juggler', 'Juggler', 'Giocoliere', T, e, 'Durante il tuo primo giorno, indovina pubblicamente il personaggio di un massimo di 5 giocatori. Stanotte scopri quanti hai indovinato.', ['Giusto'], altre=True)
p('sage', 'Sage', 'Saggio', T, e, 'Se il Demone ti uccide, scopri 2 giocatori: uno dei due è il Demone.', altre=True)
p('mutant', 'Mutant', 'Mutante', F, e, 'Se sei «Ossessionato» di essere un Forestiero, potresti essere giustiziato.')
p('sweetheart', 'Sweetheart', 'Innocente', F, e, 'Quando muori, 1 giocatore è ubriaco da quel momento in poi.', ['Ubriaco'])
p('barber', 'Barber', 'Barbiere', F, e, 'Se sei morto oggi o stanotte, il Demone può scegliere 2 giocatori (non un altro Demone) che si scambiano il personaggio.', ['Capelli tagliati'], altre=True)
p('klutz', 'Klutz', 'Imbranato', F, e, 'Quando scopri di essere morto, scegli pubblicamente 1 giocatore vivo: se è Malvagio, la tua squadra perde.')
p('evil_twin', 'Evil Twin', 'Gemello Cattivo', S, e, 'Tu e un giocatore dell\'allineamento opposto sapete chi siete. Se il gemello Buono viene giustiziato, vince il Male. Il Bene non può vincere finché siete vivi entrambi.', ['Gemello'], prima=True)
p('witch', 'Witch', 'Strega', S, e, 'Ogni notte, scegli un giocatore: se domani accusa qualcuno, muore. Se restano solo 3 giocatori vivi, perdi questa abilità.', ['Maledetto'], prima=True, altre=True)
p('cerenovus', 'Cerenovus', 'Ipnotista', S, e, 'Ogni notte, scegli un giocatore e un personaggio Buono: domani deve essere «Ossessionato» di essere quel personaggio, o potrebbe essere giustiziato.', ['Ossessionato'], prima=True, altre=True)
p('pit_hag', 'Pit-Hag', 'Megera', S, e, 'Ogni notte*, scegli un giocatore e un personaggio che non è in gioco: diventa quel personaggio. Se crei un Demone, stanotte le morti sono arbitrarie.', altre=True)
p('fang_gu', 'Fang Gu', 'Fang Gu', D, e, 'Ogni notte*, scegli un giocatore: muore. Il primo Forestiero che scegli così diventa un Fang Gu Malvagio e muori tu al suo posto. [+1 Forestiero]', ['Morto', 'Una volta'], altre=True, setup=True)
p('vigormortis', 'Vigormortis', 'Vigormortis', D, e, 'Ogni notte*, scegli un giocatore: muore. Gli Scagnozzi che uccidi tengono la loro abilità e avvelenano 1 Cittadino loro vicino. [-1 Forestiero]', ['Morto', 'Ha l\'abilità', 'Avvelenato'], altre=True, setup=True)
p('no_dashii', 'No Dashii', 'No Dashii', D, e, 'Ogni notte*, scegli un giocatore: muore. I tuoi 2 Cittadini vicini sono avvelenati.', ['Morto', 'Avvelenato', 'Avvelenato'], altre=True)
p('vortox', 'Vortox', 'Vortox', D, e, 'Ogni notte*, scegli un giocatore: muore. Le abilità dei Cittadini danno informazioni false. Ogni giorno, se nessuno viene giustiziato, vince il Male.', ['Morto'], altre=True)

# Ordine della notte (dal Night Helper del modulo TTS e dai fogli ufficiali). Le voci speciali:
# 'minion_info' (gli Scagnozzi si conoscono), 'demon_info' (il Demone conosce Scagnozzi e 3 bluff).
ORDINE = {
  'tb': {'prima': ['minion_info', 'demon_info', 'poisoner', 'spy', 'washerwoman', 'librarian', 'investigator', 'chef', 'empath', 'fortune_teller', 'butler'],
         'altre': ['poisoner', 'monk', 'spy', 'scarlet_woman', 'imp', 'ravenkeeper', 'undertaker', 'empath', 'fortune_teller', 'butler']},
  'bmr': {'prima': ['lunatic', 'minion_info', 'demon_info', 'sailor', 'courtier', 'godfather', 'devils_advocate', 'pukka', 'grandmother', 'chambermaid'],
          'altre': ['sailor', 'innkeeper', 'courtier', 'gambler', 'devils_advocate', 'exorcist', 'lunatic', 'zombuul', 'pukka', 'shabaloth', 'po', 'assassin', 'godfather', 'professor', 'gossip', 'tinker', 'moonchild', 'chambermaid']},
  'sv': {'prima': ['philosopher', 'minion_info', 'demon_info', 'snake_charmer', 'evil_twin', 'witch', 'cerenovus', 'clockmaker', 'dreamer', 'seamstress', 'mathematician'],
         'altre': ['philosopher', 'snake_charmer', 'witch', 'cerenovus', 'pit_hag', 'fang_gu', 'vigormortis', 'no_dashii', 'vortox', 'barber', 'sage', 'dreamer', 'flowergirl', 'town_crier', 'oracle', 'seamstress', 'juggler', 'mathematician']},
}
COPIONI = {
  'tb': {'nome': 'Guai in Pentola', 'en': 'Trouble Brewing', 'descr': 'Il copione per iniziare: informazioni chiare, un solo Demone, bluff e veleno.'},
  'bmr': {'nome': 'Luna Insanguinata', 'en': 'Bad Moon Rising', 'descr': 'Tante morti, protezioni e resurrezioni: si gioca sulla sopravvivenza.'},
  'sv': {'nome': 'Sette e Violette', 'en': 'Sects & Violets', 'descr': 'Follia, scambi di personaggio e il Vortox: il copione più intricato.'},
}
# Distribuzione per numero di giocatori: Cittadini, Forestieri, Scagnozzi, Demoni
DISTRIBUZIONE = {5: [3, 0, 1, 1], 6: [3, 1, 1, 1], 7: [5, 0, 1, 1], 8: [5, 1, 1, 1], 9: [5, 2, 1, 1], 10: [7, 0, 2, 1], 11: [7, 1, 2, 1],
                 12: [7, 2, 2, 1], 13: [9, 0, 3, 1], 14: [9, 1, 3, 1], 15: [9, 2, 3, 1]}
qui = os.path.dirname(os.path.abspath(__file__))
json.dump({'personaggi': P, 'ordine': ORDINE, 'copioni': COPIONI, 'distribuzione': {str(k): v for k, v in DISTRIBUZIONE.items()}},
          open(os.path.join(qui, '..', 'data', 'personaggi.json'), 'w'), ensure_ascii=False, indent=1)
from collections import Counter
print(len(P), Counter((x['ed'], x['tipo']) for x in P))
