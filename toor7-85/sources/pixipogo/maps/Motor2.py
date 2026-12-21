I={'Atinge':'Touch','Ridica':'Lift','Trage':'Drag','Apasa':'Tap','Lung':'Long','Fundal':'Background','Scena':'Scene','Primul':'First','Toate':'All',
'Char':'Actor','Letters':'Actors','Asculta':'Listen','Ignora':'Ignore','Treziri':'Wakeups','Nume':'Name','Spre':'To','Pierdute':'Lost','Jurnal':'Log',
'SchimbaScena':'SetScene','ScenaAcum':'CurrentScene','Pauza':'Pause','InPauza':'Paused','AutoPauza':'AutoPause','Ritm':'Rhythm','Dupa':'After','Anuleaza':'Cancel',
'Zona':'Zone','MutaZona':'MoveZone','ZonaVie':'ZoneOn','ZonaLa':'ZoneAt','ZonaAtinsa':'ZoneTapped','Calibreaza':'Calibrate','XJos':'XDown','YJos':'YDown','Jos':'Down',
'Ridicat':'Raised','Latime':'Width','Inaltime':'Height','Pas':'Step','Timp':'Time','TimpReal':'RealTime','Cadru':'Frame','Arat':'Shown','Opreste':'Stop','Ruleaza':'Run',
'MaxLivrari':'MaxDeliveries','nume':'names','asc':'listens','sce':'scenes','trez':'wakes','pierdute':'lost','acand':'awhen','aviu':'alive','zviu':'zon','zonaAtinsa':'zoneTapped',
'tJos':'tDown','atingeri':'touches','prag':'threshold','lowRows':'down','josInainte':'downBefore','mutat':'moved','lungDat':'longGiven','tUltim':'tLast','tJoc':'tGame',
'scena':'scene','fundal':'inBack','pas':'step','pauza':'paused','autoPauza':'autoPause','arat':'shown','jurnal':'logOn','pornitM':'started','Pune0':'Put0','Scrie':'LogEvent',
'Da':'Give','Livreaza':'Deliver','Ceasuri':'Clocks','Intrare':'Input','nou':'isNew','zl':'zw0','zi':'zh0','perioada':'period','da':'on','scene':'zscenes'}
H='''MOTOR 2 (9 nov 2026), Pion: "make the engine universal". For OLL v9.1 (Byz7 4); English edition 15.12.2026.
     Everything Motor1 knows (actors, events, rhythms, the frame loop), plus what all the games so far needed
     (Tube, Shooter, Crystal, Labyrinth), so that no game has to write it again from the start:
       SCENES     every actor lives in some scenes (title, game, end, ...); Motor2.SetScene(s).
       THE FINGER Touch, Lift, Drag, Tap (a short touch, in place), Long (held in place 0.6 s); DX/DY = how much it was dragged.
       ZONES      rectangles (buttons) that, touched, put their event: Motor2.Zone(x, y, w, h, ev, val, scenes).
       THE TILT   Calibrate = the position now is zero; Ix/Iy against it; Raised = how much the phone is raised from horizontal.
       PAUSE      Motor2.Pause(TRUE): the game time, the rhythms and the alarms stand still; AutoPause: by itself, when you go to the background.
       ALARMS     Motor2.After(ms, ev, val): only once, after ms (game time); Cancel.
       FPS        frames per second, to see how heavy the frame is.
     What a game writes: its actors (one procedure (ev, val) each), registers them, then Motor2.Run.
     The first frame sends Scene (val = the starting scene): then the game has its window and can ask Width/Height.

   Events 0..7 belong to the engine, 8..31 to the game (First = 8), as in Motor1.'''
C={'in fiecare cadru; val = numarul cadrului':'every frame; val = the frame number','degetul a atins ecranul: X(), Y()':'the finger touched the screen: X(), Y()','degetul s-a ridicat; val = cat a stat jos (ms)':'the finger was lifted; val = how long it was down (ms)',
'degetul s-a miscat; DX(), DY() = cu cat, de la cadrul trecut':'the finger moved; DX(), DY() = by how much, since the last frame','atingere scurta, aproape pe loc; val = zona atinsa sau -1':'a short touch, almost in place; val = the zone touched or -1',
'tinut pe loc 0,6 s (o data pe atingere)':'held in place 0.6 s (once per touch)','val 1: aplicatia a trecut in spate; 0: a revenit':'val 1: the app went to the background; 0: it came back','val = scena noua':'val = the new scene','toate scenele':'all the scenes',
'literele':'the actors','cutia':'the box (the event queue)','ritmuri si alarme, in timp de joc':'rhythms and alarms, in game time','zone':'zones','degetul':'the finger','inclinarea':'the tilt','timpul':'the time',
'---------- literele ----------':'---------- the actors ----------','traieste in toate scenele; -1 = prea multe':'lives in all the scenes; -1 = too many','litera l primeste evenimente doar in scenele s (Scena o primeste mereu)':'actor l gets events only in the scenes s (it always gets Scene)',
'---------- cutia ----------':'---------- the box ----------','literelor care asculta ev si traiesc in scena de acum':'to the actors that listen to ev and live in the current scene','doar literei l, oricare ar fi scena':'only to actor l, whatever the scene',
'---------- scene, pauza ----------':'---------- scenes, pause ----------','timpul jocului, ritmurile si alarmele stau; Tick vine mai departe (ca sa desenezi pauza)':'the game time, the rhythms and the alarms stand still; Tick goes on (so that you can draw the pause)',
'pauza singura cand aplicatia trece in spate':'pause by itself when the app goes to the background','---------- ritmuri si alarme (timp de joc) ----------':'---------- rhythms and alarms (game time) ----------','ev la fiecare perioada ms; val = a cata oara':'ev every period ms; val = which time it is',
'ev o singura data, peste ms; intoarce alarma (-1 = prea multe)':'ev only once, after ms; returns the alarm (-1 = too many)','---------- zone (butoane) ----------':'---------- zones (buttons) ----------','-1 = prea multe':'-1 = too many',
'o zona oprita nu raspunde':'a zone turned off does not answer','zona vie, din scena de acum, de sub punctul (px, py); -1 = niciuna':'the live zone of the current scene under the point (px, py); -1 = none','zona apasata in cadrul acesta; -1 = niciuna':'the zone tapped in this frame; -1 = none',
'---------- intrarea ----------':'---------- the input ----------','inclinarea de acum devine zero':'the tilt now becomes zero','---------- ce afla literele ----------':'---------- what the actors can ask ----------','unde a atins degetul la inceput':'where the finger touched at the start',
'gravitatia, in miimi de m/s2':'the gravity, in thousandths of m/s2','fata de Calibreaza':'against Calibrate','sinusul unghiului telefonului fata de orizontala: 0 culcat, 1 in picioare':'the sine of the angle of the phone against the horizontal: 0 lying, 1 standing',
'1.0 = un cadru de 16 ms (si in pauza)':'1.0 = a frame of 16 ms (in the pause too)','ms de joc: fara pauze':'game ms: without the pauses','ms de la pornire, cu tot cu pauze':'ms since the start, pauses included',
'cadrul a fost deja trimis (placa grafica): motorul nu mai cheama Ecran.Arata':'the frame was already sent (graphics card): the engine does not call Screen.Show','---------- bucla ----------':'---------- the loop ----------',
'pornirea: acum e fereastra':'the start: now there is a window','dupa o oprire lunga, jocul nu sare':'after a long stop, the game does not jump'}
S={'Motor2: prea multe evenimente intr-un cadru (bucla intre litere?)':'Motor2: too many events in one frame (a loop between actors?)','Motor2: fereastra nu s-a deschis (merge in Byz7 2 sau mai nou)':'Motor2: the window did not open (it works in Byz7 2 or newer)',
' litere, fereastra ':' actors, window ','Motor2: oprit dupa ':'Motor2: stopped after ',' cadre; mesaje pierdute: ':' frames; lost messages: ',' trezita de ':' woken ',' ori':' times'}
