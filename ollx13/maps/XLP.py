H='''OLL v7 - one-pass Oberon-07 parser, after Wirth's ORP.
  Subset: INTEGER (32 bits, like OBNC and Project Oberon), REAL (double), CHAR, BOOLEAN, ARRAY n OF T, RECORD,
  procedures and functions (value and VAR parameters, recursion, nested),
  IF/ELSIF/ELSE, WHILE (with ELSIF), REPEAT, FOR ... BY, ABS ODD ORD CHR FLT FLOOR
  LSL ASR LEN INC DEC ASSERT, the modules Out, Math, Clock (Ms, Wait) and File (New, Byte, Close).
  v4: POINTER TO RECORD, NEW, NIL, p^ / p.field, open arrays (ARRAY OF T as parameters), CASE.
  v5: procedure variables, imported modules (.smb).
  v6: SET ({a, b..c}, + - * /, IN, INCL, EXCL), record extension RECORD (Base), IS and the guard p(T) on pointers.
  v8: the module Net (TCP on 127.0.0.1: Listen, Accept, Read, Write, Send, Close), the bridge to Eula.
  v9: the module Screen (Byz7 2): the screen, the touches, the sensors and the notes, through a window of the app.
  The Romanian module and member names (Ceas, Fisier, Ecran, Retea ...) are still accepted next to the English ones.'''
C={'POINTER TO Nume declarat mai jos: se rezolva la sfarsitul sectiunii TYPE':'POINTER TO Name declared further down: resolved at the end of the TYPE section','Oberon-07 nu are FORWARD: folosim variabile procedura, ca Wirth in ORP':'Oberon-07 has no FORWARD: we use procedure variables, like Wirth in ORP',
'"*" dupa nume = exportat':'"*" after the name = exported','---------- designatori ----------':'---------- designators ----------','Ceas':'Clock','Fisier':'File','cu manere: mai multe fisiere deodata':'with handles: several files at once','Ecran, v9: fereastra nativa din Byz7':'Screen, v9: the native window of Byz7',
'SYSTEM, OLLX 11: memoria si porturile, pentru drivere pe metal (x86_64)':'SYSTEM, OLLX 11: the memory and the ports, for bare-metal drivers (x86_64)','Retea, v8: TCP doar pe 127.0.0.1, puntea spre aplicatiile Eula':'Net, v8: TCP only on 127.0.0.1, the bridge to the Eula apps',
'Modul.nume, dupa ce am citit Modul':'Module.name, after reading Module','un nume de tip (si Modul.Tip)':'a type name (and Module.Type)','garda de tip: p(T)':'the type guard: p(T)','---------- apeluri ----------':'---------- calls ----------','---------- expresii ----------':'---------- expressions ----------',
'---------- instructiuni ----------':'---------- statements ----------','---------- declaratii ----------':'---------- declarations ----------','RECORD (Baza): campurile bazei vin intai':'RECORD (Base): the fields of the base come first','tip procedura':'procedure type','POINTER TO Modul.Tip':'POINTER TO Module.Type',
'declarat mai jos':'declared further down','tablou deschis: ARRAY OF T':'open array: ARRAY OF T',
'compileaza src in out (.ll) si scrie alaturi .smb (ce exporta modulul); principal = modulul cu main; intoarce numarul de erori (-1 = nu pot deschide fisierele)':'compiles src into out (.ll) and writes the .smb next to it (what the module exports); isMain = the module with main; returns the number of errors (-1 = cannot open the files)'}
