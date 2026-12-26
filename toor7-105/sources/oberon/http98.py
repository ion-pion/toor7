# http98.py DIR: Http11 brings a file of any size straight to the disk (ToFile, Got); plain words when it cannot
import sys
D=sys.argv[1]+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
H='Http11.Mod'
r(H,'MODULE Http11;  (* HTTP 11 (2 Dec 2026, Ozana Solo 24)','''MODULE Http11;  (* Toor7-98 (24 Dec 2026): ToFile: the body of the next AskWeb goes straight into a file, of any size (a song, a book), as it comes;
     Got says how much is here. The words for what went wrong no longer speak of the phone.
   HTTP 11 (2 Dec 2026, Ozana Solo 24)''')
r(H,'    checked: BOOLEAN;   (* -1 = not yet;','''    toFile, nextFile: ARRAY 160 OF CHAR;   (* where the body goes ("": into web.dat or net.html, through ans) *)
    fh, got, size, left, cst, line, fCode, tLast: INTEGER; fin, rest, seen: BOOLEAN;   (* the file open (-1: not yet); its bytes so far; of how many (-1: not said); see Body *)
    checked: BOOLEAN;   (* -1 = not yet;''')
r(H,'''    ELSE Copy("Solo: ", w); Add(w, why)
    END;''','''    ELSE Copy(why, w)
    END;''')
r(H,'  PROCEDURE Start;   (* the request for url *)','''  PROCEDURE Shut;   (* the connection *)
  BEGIN IF conn >= 0 THEN IF tls THEN Tls8.Close(conn) ELSE Tcp3.Close(conn) END END; kept := FALSE
  END Shut;

  PROCEDURE LeaveFile;   (* a file that did not come to its end is not kept *)
  BEGIN IF fh >= 0 THEN File.Close(fh); fh := -1; File.Delete(toFile) END
  END LeaveFile;

  PROCEDURE Body(b: INTEGER);   (* a byte of the body, into the file. cst: 0 as it is, 1 the length of a chunk, 2 its bytes, 3 the end of its line, 4 the lines after the last *)
    VAR d: INTEGER; c: CHAR;
  BEGIN
    IF cst = 0 THEN
      File.Write(fh, b); INC(got); IF left > 0 THEN DEC(left); IF left = 0 THEN fin := TRUE END END
    ELSIF cst = 1 THEN
      c := Low(CHR(b)); d := -1; IF (c >= "0") & (c <= "9") THEN d := ORD(c) - ORD("0") ELSIF (c >= "a") & (c <= "f") THEN d := ORD(c) - ORD("a") + 10 END;
      IF b = 10 THEN rest := FALSE; line := 0; IF left = 0 THEN cst := 4 ELSE cst := 2 END
      ELSIF rest OR (d < 0) OR (left >= 134217728) THEN rest := TRUE   (* ";...": the end of the line does not count *)
      ELSE left := left * 16 + d
      END
    ELSIF cst = 2 THEN File.Write(fh, b); INC(got); DEC(left); IF left = 0 THEN cst := 3 END
    ELSIF cst = 3 THEN IF b = 10 THEN cst := 1; left := 0 END
    ELSIF b = 10 THEN IF line = 0 THEN fin := TRUE END; line := 0
    ELSIF b # 13 THEN INC(line)
    END
  END Body;

  PROCEDURE HeadCame;   (* the head of an answer that goes into a file: if it is the file itself, open it *)
    VAR v: ARRAY 64 OF CHAR; i: INTEGER; big: BOOLEAN;
  BEGIN
    seen := TRUE; headB := n; fCode := 0; i := 0; WHILE (i < n) & (ans[i] # " ") DO INC(i) END; INC(i);
    WHILE (i < n) & (ans[i] >= "0") & (ans[i] <= "9") DO fCode := fCode * 10 + ORD(ans[i]) - ORD("0"); INC(i) END;
    IF (fCode >= 200) & (fCode < 300) & (fCode # 204) THEN
      KeepCookies(n); got := 0; left := 0; size := -1; cst := 0; line := 0; rest := FALSE; fin := FALSE; big := FALSE;
      IF Header("Transfer-Encoding", n, v) & Has(v, "chunked") THEN cst := 1; bodyLen := -2
      ELSIF Header("Content-Length", n, v) THEN
        i := 0; WHILE (v[i] >= "0") & (v[i] <= "9") DO IF left > 200000000 THEN big := TRUE ELSE left := left * 10 + ORD(v[i]) - ORD("0") END; INC(i) END;
        size := left; bodyLen := 0; fin := left = 0
      ELSE bodyLen := -1
      END;
      IF big THEN Shut; Fail("the file is bigger than 2 GB")
      ELSE fh := File.Create(toFile); IF fh < 0 THEN Shut; Fail("the file could not be written on the disk") END
      END
    ELSE headB := -1   (* another answer (a redirect, "not found"): the old way, through ans *)
    END
  END HeadCame;

  PROCEDURE Take(b: INTEGER);   (* a byte of the answer *)
  BEGIN
    tLast := Clock.Ms();
    IF fh >= 0 THEN IF ~fin THEN Body(b) END
    ELSE
      ans[n] := CHR(b); INC(n);
      IF (toFile[0] # 0X) & ~seen & (b = 10) & (n >= 4) & (ans[n - 2] = 0DX) & (ans[n - 3] = 0AX) & (ans[n - 4] = 0DX) THEN HeadCame END
    END
  END Take;

  PROCEDURE FileEnd(gone: BOOLEAN);   (* in every frame while the file comes; gone: the connection is closed and nothing waits in it *)
    VAR s: ARRAY 80 OF CHAR;
  BEGIN
    IF fin OR gone & (cst = 0) & (size < 0) THEN
      checked := tls & Tls8.Checked(conn); Shut; File.Close(fh); fh := -1;
      s := "1 "; AddInt(s, id); Add(s, " "); AddInt(s, fCode); Add(s, " "); AddInt(s, got); Answer(s); st := idle
    ELSIF gone THEN Shut; LeaveFile; Fail("the connection broke before the end of the file")
    ELSIF Clock.Ms() - tLast > 30000 THEN Shut; LeaveFile; Fail("nothing came for 30 s")
    END
  END FileEnd;

  PROCEDURE Start;   (* the request for url *)''')
r(H,'      Add(req, "Accept-Encoding: gzip, deflate"); Add(req, crlf);','      IF toFile[0] = 0X THEN Add(req, "Accept-Encoding: gzip, deflate") ELSE Add(req, "Accept-Encoding: identity") END; Add(req, crlf);')
r(H,'n := 0; tStart := Clock.Ms(); tFirst := -1;','n := 0; seen := FALSE; tLast := Clock.Ms(); tStart := Clock.Ms(); tFirst := -1;')
r(H,'Add(why, " went wrong on this phone"); ToPhone','Add(why, " went wrong on this machine"); ToPhone')
r(H,'''          why := "no free connection (tls "; AddInt(why, Tls8.State(0)); Add(why, ", tcp");
          FOR port := 0 TO Tcp3.NC - 1 DO Add(why, " "); AddInt(why, Tcp3.State(port)) END; Add(why, ")");
''','''          i := 0; FOR port := 0 TO Tcp3.NC - 1 DO IF Tcp3.State(port) # Tcp3.Free THEN INC(i) END END;
          IF i = 0 THEN why := "there is no way to the net: no network card that is known here"
          ELSE
            why := "no free connection (tls "; AddInt(why, Tls8.State(0)); Add(why, ", tcp");
            FOR port := 0 TO Tcp3.NC - 1 DO Add(why, " "); AddInt(why, Tcp3.State(port)) END; Add(why, ")")
          END;
''')
r(H,'''    IF st = waiting THEN IF tls THEN Tls8.Close(conn) ELSE Tcp3.Close(conn) END; kept := FALSE END;
    Copy(extra, reqExtra); extra[0] := 0X;
    File.Delete("net-ok.txt");''','''    IF st = waiting THEN Shut END; LeaveFile; toFile[0] := 0X; nextFile[0] := 0X;
    Copy(extra, reqExtra); extra[0] := 0X;
    File.Delete("net-ok.txt");''')
r(H,'''    IF st = waiting THEN IF tls THEN Tls8.Close(conn) ELSE Tcp3.Close(conn) END; kept := FALSE END;
    Copy(extra, reqExtra); extra[0] := 0X;
    File.Delete("web-ok.txt");''','''    IF st = waiting THEN Shut END; LeaveFile; Copy(nextFile, toFile); nextFile[0] := 0X; got := 0; size := -1;
    Copy(extra, reqExtra); extra[0] := 0X;
    File.Delete("web-ok.txt");''')
r(H,'  PROCEDURE SetSolo*(on: BOOLEAN);','''  PROCEDURE ToFile*(name: ARRAY OF CHAR);   (* the body of the next AskWeb goes into this file, whatever its size; "1 ID CODE SIZE" comes when it is all there *)
  BEGIN Copy(name, nextFile)
  END ToFile;

  PROCEDURE Got*(VAR now, all: INTEGER);   (* the file that comes: how many bytes are here, of how many (-1: the site did not say) *)
  BEGIN now := got; IF cst = 0 THEN all := size ELSE all := -1 END
  END Got;

  PROCEDURE Stop*;   (* what was coming is no longer wanted *)
  BEGIN IF (st = waiting) OR (st = waiting + 10) THEN IF st = waiting THEN Shut END; LeaveFile; st := idle END
  END Stop;

  PROCEDURE SetSolo*(on: BOOLEAN);''')
r(H,'b := Tls8.Get(conn); WHILE (b >= 0) & (n < MAX) DO ans[n] := CHR(b); INC(n); b := Tls8.Get(conn) END;','b := Tls8.Get(conn); WHILE (b >= 0) & (n < MAX) & (st = waiting) DO Take(b); b := Tls8.Get(conn) END;')
r(H,'b := Tcp3.Get(conn); WHILE (b >= 0) & (n < MAX) DO ans[n] := CHR(b); INC(n); b := Tcp3.Get(conn) END;','b := Tcp3.Get(conn); WHILE (b >= 0) & (n < MAX) & (st = waiting) DO Take(b); b := Tcp3.Get(conn) END;')
r(H,'        IF (n > 0) & Whole() THEN checked := Tls8.Checked(conn); Keep; Done','''        IF st # waiting THEN   (* the file could not be opened: said *)
        ELSIF fh >= 0 THEN FileEnd(((ts = Tls8.Failed) OR (ts = Tls8.Closed)) & (Tls8.Avail(conn) = 0))
        ELSIF (n > 0) & Whole() THEN checked := Tls8.Checked(conn); Keep; Done''')
r(H,'        IF (n > 0) & Whole() THEN Keep; Done','''        IF st # waiting THEN   (* said *)
        ELSIF fh >= 0 THEN FileEnd(((ts = Tcp3.Failed) OR (ts = Tcp3.Closed)) & (Tcp3.Avail(conn) = 0))
        ELSIF (n > 0) & Whole() THEN Keep; Done''')
r(H,'BEGIN\n  st := idle; via := 0;','BEGIN\n  toFile[0] := 0X; nextFile[0] := 0X; fh := -1; got := 0; size := -1; cst := 0; conn := -1;\n  st := idle; via := 0;')
# ---- folders, for the files that come
r('Mesh8.Mod','  PROCEDURE CloseFile*(h: INTEGER); BEGIN END CloseFile;','''  PROCEDURE CloseFile*(h: INTEGER); BEGIN END CloseFile;
  PROCEDURE MakeDir*(name: ARRAY OF CHAR); BEGIN END MakeDir;   (* Toor7-98: a folder, if it is not there yet *)''')
s=open(D+'mesh8.s').read(); assert 'Mesh8.MakeDir' not in s
open(D+'mesh8.s','w').write(s.rstrip('\n')+'''

/* ---- Toor7-98 ---- */
	.globl	"Mesh8.MakeDir"
"Mesh8.MakeDir":                      /* (name ptr rdi, len esi) */
	movq	%rdi, %rsi
	movl	$4, %edi
	movl	$14, %eax
	syscall
	ret
''')
r(H,'plain := Starts(ct, "text/plain");','plain := ~html & (Starts(ct, "text/") OR Has(ct, "json") OR Has(ct, "javascript"));   (* Toor7-98: any text is read as it is *)')
