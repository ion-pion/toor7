# desk100.py (called by patch100.py): Juno in the row of fairies, her sheet as wide as the screen; the folder FILMS for what comes from the phone
f=P+'Desk6.Mod'
r(f,'    NTASK = 12;','    NTASK = 13;')
r(f,'    ELSIF k = 6 THEN a := 14 ELSIF k = 7 THEN a := 17 ELSIF k = 8 THEN a := 19 ELSIF k = 9 THEN a := 22 ELSIF k = 10 THEN a := 7 ELSE a := 4 END','    ELSIF k = 6 THEN a := 14 ELSIF k = 7 THEN a := 18 ELSIF k = 8 THEN a := 17 ELSIF k = 9 THEN a := 19 ELSIF k = 10 THEN a := 22 ELSIF k = 11 THEN a := 7 ELSE a := 4 END')
r(f,'    ELSIF k = 6 THEN g := 16 ELSIF k = 7 THEN g := 19 ELSIF k = 8 THEN g := 21 ELSIF k = 9 THEN g := 24 ELSIF k = 10 THEN g := 10 ELSE g := 3 END','    ELSIF k = 6 THEN g := 16 ELSIF k = 7 THEN g := 20 ELSIF k = 8 THEN g := 19 ELSIF k = 9 THEN g := 21 ELSIF k = 10 THEN g := 24 ELSIF k = 11 THEN g := 10 ELSE g := 3 END')
r(f,'Copy("IMAGES", t) ELSIF k = 7 THEN Copy("BLOSSOM", s); Copy("BOOKS", t) ELSIF k = 8 THEN Copy("QUINCE", s); Copy("NOTES", t)\n    ELSIF k = 9 THEN Copy("HERNE", s); Copy("HUNT", t) ELSIF k = 10 THEN','Copy("IMAGES", t) ELSIF k = 7 THEN Copy("JUNO", s); Copy("FILMS", t) ELSIF k = 8 THEN Copy("BLOSSOM", s); Copy("BOOKS", t) ELSIF k = 9 THEN Copy("QUINCE", s); Copy("NOTES", t)\n    ELSIF k = 10 THEN Copy("HERNE", s); Copy("HUNT", t) ELSIF k = 11 THEN')
r(f,'''Mid(DockX(k) + 36, dy + 78, s, 11, text); Mid(DockX(k) + 36, dy + 98, t, 8, muted)''','''IF DockX(1) - DockX(0) < 92 THEN Mid(DockX(k) + 36, dy + 78, s, 8, text); Mid(DockX(k) + 36, dy + 98, t, 6, muted) ELSE Mid(DockX(k) + 36, dy + 78, s, 11, text); Mid(DockX(k) + 36, dy + 98, t, 8, muted) END''')
r(P+'CubN58.Mod','(cur = NOTES) OR (cur = RECORDER) OR (cur = VIDEO) THEN w := 900','(cur = NOTES) OR (cur = RECORDER) OR (cur = VIDEO) & (Fairy(VIDEO) < 0) THEN w := 900')
f=P+'Fairies5.Mod'
r(f,'''    RbC("BOOKS     .TXT             PEASEBLOSSOM");''','''    RbC("FILMS     .MP4 .M4V .MOV   JUNO");
    RbC("BOOKS     .TXT             PEASEBLOSSOM");''')
r(f,'''    RbT("IRIS: ENTER FILLS THE SCREEN.");''','''    RbT("IRIS: ENTER FILLS THE SCREEN.");
    RbT("JUNO, AND NORA'S FILMS: SPACE PAUSES,");
    RbT("LEFT RIGHT 10 S, UP DOWN THE VOLUME,");
    RbT("M SILENCE, ESC CLOSES. THEY KNOW MP4");
    RbT("WITH H.264 PICTURES, AAC OR MP3 SOUND.");''')
# the kernel: a folder for films, in the page toor7.local/files too
f='Share1.Mod'; s=open(D+f).read(); assert s.count('NF* = 4;')==1; open(D+f,'w').write(s.replace('NF* = 4;','NF* = 5;'))
r(f,'''    ELSIF Ends(s, ".txt") OR''','''    ELSIF Ends(s, ".mp4") OR Ends(s, ".m4v") OR Ends(s, ".mov") THEN r := 4
    ELSIF Ends(s, ".txt") OR''')
r(f,'dir[3] := "SHARED";','dir[3] := "SHARED"; dir[4] := "FILMS";')
r(f,'BOOKS (PEASEBLOSSOM)','BOOKS (PEASEBLOSSOM)   FILMS (JUNO)')
r('files1.html',"PICTURES:'IRIS shows them',","PICTURES:'IRIS shows them',FILMS:'JUNO plays them (.mp4)',")
r(P+'Fairies5.Mod','RbNL = 220;','RbNL = 260;')
r(P+'Letters1.Mod','keep := "FPS LFO OLLX OLL OK PI PDF URL NEP APK SEQ "','keep := "FPS LFO OLLX OLL OK PI PDF URL NEP APK SEQ AAC AVI HLS OGG WEBM "')
