I={'RANDURI':'ROWS','idDeget':'idFinger','idSecv':'idSeq','idRedare':'idPlay','idJoc':'idGame','tClape':'tKeys','tSunet':'tSound','tSecv':'tSeq',
'inel':'ring','scris':'written','cuSunet':'withSound','avansMs':'aheadMs','oUnda':'oWave','oDez':'oDetune','fTip':'fType','dlyPas':'dlyStep','pisano':'pisano',
'vStare':'vState','vPas':'vStep','vFaza':'vPhase','oPas':'oStep','castig':'gain','atkPas':'atkStep','lfoFaza':'lfoPhase','nCastig':'nGain','nUd':'nWet','nUscat':'nDry','nLung':'nLen','tLung':'tLen',
'ecoW':'echoW','ecoFb':'echoFb','ecoUd':'echoWet','ecoUscat':'echoDry','eco':'echo','unda':'wave','undaW':'waveW','jocOff':'gameOff','doarSunet':'onlySound','nSuna':'nSounds',
'sMut':'sMute','secvMerge':'seqRuns','secvPoz':'seqPos','secvAcum':'seqNow','secvAles':'seqChosen','secvUrm':'seqNext','recStare':'recState','bucla':'loop',
'zStrat':'zLayer','tastaJos':'keyDown','prins':'held','samanta':'seed','apInainte':'apBefore','lovit':'hit','murdar':'dirty','backc':'bgc','panou':'panel','aur':'gold',
'alb':'white','gri':'grey','rosu':'red','verde':'green','negru':'black','iesire':'leave','pornit':'started','urm':'nextAsked','loc':'place','mesaj':'message',
'plLoc':'plPlace','plRand':'plInOrder','plUrm':'plNext','Gol':'Clr','AdNota':'AdNote','Scrie':'Write','ScrieC':'WriteC','HzBaza':'HzBase','Potriveste':'Adjust',
'NotaOn':'NoteOn','NotaOff':'NoteOff','Tine':'Hold','Stinge':'Fade','Taci':'Silence','Esantion':'Sample','SecvPas':'SeqStep','RedarePas':'PlayStep','Buton':'Button','ButonT':'ButtonT',
'Cursor':'Slider','Val':'Value','Clape':'Keys','TastaLa':'KeyAt','Margini':'Edges','Negru':'Black','NumeUnda':'WaveName','Sunete':'Sounds','Secventa':'Sequence','Inreg':'Record',
'OpresteRec':'StopRec','Salveaza':'Save','Incarca':'Load','Cale':'Path','FSir':'FStr','PuneEv':'PutEv','Citeste':'ReadFile','Urmatorul':'NextPlace','Pornire':'Starting',
'Porneste':'Start','Sunet':'Sound','Cadru':'Frame','Canta':'Playing','IntraPlayer':'EnterPlayer','Locul':'Place','CantaLoc':'PlayPlace','cantat':'played','incerc':'tryDir',
'aprins':'lit','luat':'taken','cifre':'digits','upRows':'top','nume':'name','pas':'step','cel':'cell','download':'download','inceput':'start0','apasat':'pressed','Rand':'Row'}
S={}
H='''SYNTH Z7 9b (27 Nov 2026, Pixipogo 53, file Synth9b.Mod): voices for the games. English names and comments since 15.12.2026.
     Pion: "did you use the synth for the sounds? it does not quite seem so". It was the synth, but NoteHz had one voice
     for all of Tor7: the bass of the second track silenced the melody in the same moment and took its pitch.
     NoteHzV(f, ms, voice) gives the games 4 voices of their own (each one with its own end), so a melody and a bass
     sound together, with the sound set at SOUND. LoadSound(n) takes only the sound (S and O) of the saved place n
     (SynthZ7-n.txt), without its notes, so a game can play with a sound you made.
   SYNTH Z7 9 (11 Nov 2026): NoteHz(f, ms) plays any frequency (for the Tor7 processor: NOTE and PLAYC).
   SYNTH Z7 8 (11 Nov 2026): Pion: "I want everything in English". All screen text is now English.
     New for the Cubicum N shell:
       Rescan; Slot(n) notes in slot n (-1 = empty); SlotMs(n); PlaySlot(n); Stop; SetLoop(b); Looping();
       SetInOrder(b); InOrder(); Note(x, y, z, ms) plays one node of the cube; Freq(x, y, z); Rate(); Latency()
   SYNTH Z7 7 (11 nov 2026): the synth plus the PLAYER for Cubicum N (piece 2).
       Synth9.EnterPlayer                 when you enter the player (reads the 7 places)
       Synth9.Player(pressed, x, y)       a frame of the player; TRUE = X (back into the cube)
       Synth9.Place()                     which place the player plays now (0 = none)
     You touch a place: it loads it (and its sound) and plays it. LOOP repeats it; IN ORDER goes to the next full place.
     The music goes on in the cube too.
   SYNTH Z7 6 (10 nov 2026), Pion: "when I open this window (SOUND) it makes a continuous noise".
     The cause: on the phone the screen is shorter than we thought, and the last rows of SOUND (GAPS and the text below it)
     were drawn over the rows where the sound lives. The crackle of the controls in Synth 2, 3 and 4 came from there too.
     Now the SOUND tab fits its rows to the height of the screen and nothing is drawn below H.
   SYNTH Z7 5 (10 nov 2026): the same synth, but as a MODULE for Cubicum N (Pion: "we make a new cubicum
     as a separate app ... in pieces"). It no longer has its own loop: Cubicum calls
       Synth9.Start                         once, after the window exists
       Synth9.Sound                         every frame, wherever you are (the sequence and the playback play in the cube too)
       Synth9.Frame(pressed, x, y)          when the synth has the screen; TRUE = X was pressed (back into the cube)
       Synth9.Playing()                     TRUE while the sequence or the playback runs
   SYNTH Z7 4 (10 nov 2026), Pion: "I want to move the html into oberon ... stand alone ... to compile it
     with byz7 ... let's make it with an organ sound". It is cubicum_keyboard_recorder.html (Cubicum Synth) written in Oberon (OLL):
     the program computes all the sound, sample by sample, and the window only plays it. A note lasts as long as your finger.
     It needs the window with flowing sound, ecran-sunet2.dex (with another one the program works, but is silent and tells you).
     Synth 2 against 1 (Pion: "it crackles badly and the sound has about half a second of delay"): it runs at the rate of the
     sound card (usually 48000) and by its clock, with a small lead you choose at SOUND (AHEAD, in ms): lower it until
     the gaps start (the number next to it grows = it crackles), then raise it a little.
       KEYS:  the Z7 grid (X = 0..6, Y = 2..0) for the chosen Z layer, the piano C3..C5, the wave on the screen.
       SOUND: 7 oscillators (on, wave form, detune in cents, volume), the filter (LP / HP / BP, cutoff, resonance),
              attack and release (FIB7: 8 13 21 34 55 89 144 ms), LFO (vibrato on OSC1), the echo (Pisano 7), the volume.
       SEQ:   64 steps, PLAY / ROW / FIB / RST, BPM, the chosen step: X Y Z and MUTE.
       REC:   you record what you play (and the sequence), listen, LOOP, delete.
     The frequency of a node, as in the HTML: 20 Hz * 1000^((x + 7y + 49z) / 342) * (1 + 0.05 (x + y + z)).
     Against the HTML: every oscillator enters the filter with its own volume; the presets and saving to a file are not there yet.
     Synth 3 against 2 (Pion: "it still crackles only when I go to the sound window"): what you change at SOUND no longer jumps
     at once, it glides in a few thousandths of a second (the volumes, the filter, the echo, the oscillators turned on and off).
     Synth 4 against 3 (Pion: "the recording is only decoration ... I would like it to save too"): at REC, SAVE and LOAD,
     7 places. The file is text, in Download (SynthZ7-1.txt .. SynthZ7-7.txt): the sound (the S and O rows) and the notes
     (N start x y z duration, in thousandths of a second). A player or a game can play it later, with the same synth.
     If the app may not write in Download, it puts it in its own folder and tells you.
       ollapk Synth4.Mod "Synth Z7 4"     (with the window ecran-gl3-sunet2.dex or ecran-sunet2.dex in the tools)
     Pion & Claude, 10.11.2026'''
C={'"SUN2": semnul ferestrei cu sunet':'"SUN2": the sign of the window with sound','voci, oscilatori, lungimea ecoului':'voices, oscillators, the length of the echo','rata placii de sunet; cu cate ms merg inaintea ei':'the rate of the sound card; how many ms I run ahead of it',
'felul sunetului':'the kind of sound','vocile':'the voices','0 = libera, 1 = suna, 2 = se stinge':'0 = free, 1 = sounding, 2 = fading','2^(dezacord / 1200)':'2^(detune / 1200)','tintele: unde vrea sa ajunga sunetul':'the targets: where the sound wants to get',
'unde e acum: aluneca spre tinte':'where it is now: it glides towards the targets','volumul de acum al fiecarui oscilator (0 = oprit)':'the current volume of every oscillator (0 = off)','cat de repede aluneca: in 5, 20, 50 ms':'how fast it glides: in 5, 20, 50 ms',
'nota aratata':'the note shown','pianul':'the piano','secventa':'the sequence','inregistrarea: timpul in esantioane':'the recording: the time in samples','recStare: 0 nimic, 1 inregistrez, 2 redau':'recState: 0 nothing, 1 recording, 2 playing back',
'ecranul si degetul':'the screen and the finger','inaltimea unui rand cu cursor':'the height of a row with a slider','X: inapoi in cub':'X: back into the cube','Sunet a cerut locul urmator (il porneste Urmatorul)':'Sound asked for the next place (NextPlace starts it)',
'locul de salvare ales (1..7); ce s-a intamplat la ultima salvare / incarcare':'the chosen save place (1..7); what happened at the last save / load','numerele de pe un rand citit':'the numbers on a row read','playerul':'the player',
'locul care canta; pe rand; trebuie pornit urmatorul':'the place that plays; in order; the next one must be started','pentru fiecare loc: cate note (-1 = gol), cate ms':'for every place: how many notes (-1 = empty), how many ms',
'---------- text ----------':'---------- text ----------','440.0 HZ sau 4.40 KHZ':'440.0 HZ or 4.40 KHZ','numele notei celei mai apropiate: A4, C+3 (+ = diez)':'the name of the nearest note: A4, C+3 (+ = sharp)','textul strans in t, de la x':'the text gathered in t, from x',
'la mijloc pe cx':'centred on cx','---------- sunetul ----------':'---------- the sound ----------','dupa orice schimbare de la SUNET: filtrul, castigul, atacul, ecoul, dezacordurile':'after any change at SOUND: the filter, the gain, the attack, the echo, the detunes',
'BP: Q ca atare':'BP: Q as it is','LP, HP: Q in dB, ca in browser':'LP, HP: Q in dB, as in the browser','in inregistrare, daca inregistrez':'into the recording, if I record','vocea cu numele id se stinge; nu mai are nume':'the voice named id fades; it has no name any more',
'toate ocupate: o iau pe cea mai stinsa dintre cele care se sting, altfel pe prima':'all taken: I take the most faded of those fading, otherwise the first','toate vocile se sting repede':'all the voices fade quickly',
'netezeste saltul undei (polyBLEP), ca sa nu zbarnaie sus':'smooths the jump of the wave (polyBLEP), so it does not buzz up high','pasul urmator al secventei (cei muti sunt sariti)':'the next step of the sequence (the muted ones are skipped)',
'evenimentele inregistrarii ajunse la timp':'the events of the recording whose time has come','un esantion din tot synthul, -32000 .. 32000':'one sample of the whole synth, -32000 .. 32000','peste jumatate din 44100 nu se mai poate canta: tace, ca in browser':'above half of 44100 it cannot be played: silent, as in the browser',
'ecoul: citesc intre doua esantioane, ca lungimea sa poata aluneca':'the echo: I read between two samples, so that the length can glide','umplu inelul pana la avansMs inaintea a ce a cantat placa de sunet':'I fill the ring up to aheadMs before what the sound card has played',
'---------- butoane si cursoare ----------':'---------- buttons and sliders ----------','cu textul strans in t':'with the text gathered in t','tragi cu degetul':'you drag with the finger','nume, cursor, valoare':'name, slider, value','valoarea din t, in dreapta randului':'the value in t, at the right of the row',
'---------- CLAPE ----------':'---------- KEYS ----------','ce clapa e sub deget: 0..20 grila (x + 7 * (2 - rand)), 100 + midi pianul, -1 nimic':'which key is under the finger: 0..20 the grid (x + 7 * (2 - row)), 100 + midi the piano, -1 nothing','intai clapele negre':'the black keys first',
'nota care suna':'the note that sounds','unda':'the wave','straturile Z':'the Z layers','grila':'the grid','pianul: intai albele, apoi negrele':'the piano: the white keys first, then the black ones',
'degetul: tii = suna, aluneci = trece pe clapa de sub deget, ridici = se stinge':'the finger: hold = it sounds, slide = it goes to the key under the finger, lift = it fades','a alunecat in afara clapelor':'it slid outside the keys','---------- SUNET ----------':'---------- SOUND ----------',
'19 randuri, potrivite dupa inaltimea ecranului: nimic nu trece de H (dedesubt e sunetul)':'19 rows, fitted to the height of the screen: nothing goes past H (the sound is below)','---------- SECV ----------':'---------- SEQ ----------','nume - valoare +':'name - value +',
'---------- REC ----------':'---------- REC ----------','ce mai suna primeste un sfarsit':'what still sounds gets an end','---------- fisierul: sunetul si notele, ca text ----------':'---------- the file: the sound and the notes, as text ----------',
'esantioane -> miimi de secunda':'samples -> thousandths of a second','miimi de secunda -> esantioane':'thousandths of a second -> samples','un spatiu si numarul':'a space and the number','durata: pana la primul sfarsit cu acelasi nume':'the duration: until the first end with the same name',
'la locul lui dupa timp (sfarsiturile inaintea inceputurilor)':'in its place by time (the ends before the starts)','numerele de pe rand':'the numbers on the row','banda: fiecare nota un punct, la timpul ei si la inaltimea ei':'the tape: every note a dot, at its time and its pitch',
'---------- cadrul ----------':'---------- the frame ----------','pianul: fiecare clapa canta nodul cu frecventa de baza cea mai apropiata, ca in HTML':'the piano: every key plays the node with the nearest base frequency, as in the HTML','dupa ce exista fereastra':'after the window exists',
'---------- playerul ----------':'---------- the player ----------','cate note si cat dureaza locul n; -1 note = gol':'how many notes and how long place n lasts; -1 notes = empty','degetul care a deschis playerul nu apasa si un loc':'the finger that opened the player does not press a place too',
'PE RAND: primul loc plin dupa cel care s-a terminat':'IN ORDER: the first full place after the one that ended','TRUE = inapoi in cub':'TRUE = back into the cube','cat a cantat':'how long it has played','un cadru al synthului; TRUE = inapoi in cub':'one frame of the synth; TRUE = back into the cube'}
