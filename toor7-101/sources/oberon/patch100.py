# patch100.py DIR: the sources of Toor7-99 -> Toor7-100: films in Nora and Juno (H.264, AAC, MP4), more room for the net
import sys,os,shutil,re
D=sys.argv[1]+'/'; P='pixipogo/'; H=os.path.dirname(os.path.abspath(__file__))+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
r('kernel.S','"Toor7-99: no C','"Toor7-100: no C'); r('Kernel1.Mod','RS("Toor7-99 kernel - assembly','RS("Toor7-100 kernel - assembly')
NEW='AvcT1 AvcB1 AvcP1 Avc1 AacT1 Aac1 Reel1 Box1 Movie1 Film1'.split()
for m in NEW: shutil.copy(H+'100/'+m+'.Mod',D+P)
# ---- the order: what the net needs comes before the fairies, then the film, then the fairies
s=open(D+P+'link.txt').read().split(); net='Tcp3 Gz2 Cipher3 Aes1 Hash5 Big4 Roots2 Cert4 Tls8 Http11'.split()
i=s.index('Tcp3'); assert s[i:i+len(net)]==net; del s[i:i+len(net)]; j=s.index('Fairies6'); s[j:j]=net+NEW; open(D+P+'link.txt','w').write(' '.join(s)+'\n')
for f,e in (('llx/PLIST.TXT','.Mod'),('llx/PLL.TXT','.ll')):
    L=open(D+f).read().split('\n'); a=[x+e for x in net]; i=L.index(a[0]); assert L[i:i+len(a)]==a; del L[i:i+len(a)]; j=L.index('Fairies6'+e); L[j:j]=a+[x+e for x in NEW]; open(D+f,'w').write('\n'.join(L))
# ---- Mesh8: a file that can be read from any place (call 14: 6 open, 2 position, 3 size)
r(P+'Mesh8.Mod','END Mesh8.','''  (* Toor7-100: a big file (a film), read from any place *)
  PROCEDURE OpenBig*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END OpenBig;   (* a number, or below 0; Fetch and CloseFile as for the others *)
  PROCEDURE Jump*(h, at: INTEGER): INTEGER; BEGIN RETURN -1 END Jump;   (* the next Fetch begins here; the answer: where it is now *)
  PROCEDURE Size*(h: INTEGER): INTEGER; BEGIN RETURN -1 END Size;
  (* the fast parts of the films, for AvcP1 and Movie1 (film.s): nothing is checked there *)
  PROCEDURE Half*(VAR d: ARRAY OF CHAR; da: INTEGER; s: ARRAY OF CHAR; sa, ss, w, h, kind: INTEGER); BEGIN END Half;   (* the points between (0 across, 1 down, 2 the middle); d has 16 a line *)
  PROCEDURE Join*(VAR d: ARRAY OF CHAR; da, ds: INTEGER; s: ARRAY OF CHAR; sa, ss: INTEGER; t: ARRAY OF CHAR; ta, ts, w, h: INTEGER); BEGIN END Join;   (* d := the mean of s and t *)
  PROCEDURE Eighth*(VAR d: ARRAY OF CHAR; da: INTEGER; s: ARRAY OF CHAR; sa, ss, w, h, fx, fy: INTEGER); BEGIN END Eighth;   (* the colours, in eighths of a point *)
  PROCEDURE Soft*(VAR y: ARRAY OF CHAR; at, a, l, al, be, tc, n: INTEGER); BEGIN END Soft;   (* an edge between two blocks *)
  PROCEDURE Rows*(VAR d: ARRAY OF INTEGER; to: INTEGER; s: ARRAY OF CHAR; a, b, f, n: INTEGER); BEGIN END Rows;   (* a line between two lines, in words *)
  PROCEDURE Tint*(VAR p: ARRAY OF INTEGER; at: INTEGER; t: ARRAY OF INTEGER; n: INTEGER); BEGIN END Tint;   (* a line of the screen from light and colours *)
END Mesh8.''')
s=open(D+P+'mesh8.s').read(); a='/* ---- Toor7-99: the picture of the program'; assert s.count(a)==1
s=s.replace(a,'''/* ---- Toor7-100: a big file, read from any place ---- */
	.globl	"Mesh8.OpenBig", "Mesh8.Jump", "Mesh8.Size"
"Mesh8.OpenBig":                      /* (name ptr rdi, len esi) */
	movq	%rdi, %rsi
	xorl	%edx, %edx
	movl	$6, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.Jump":                         /* (h edi, at esi) */
	movslq	%esi, %rdx
	movslq	%edi, %rsi
	movl	$2, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.Size":                         /* (h edi) */
	movslq	%edi, %rsi
	movl	$3, %edi
	movl	$14, %eax
	syscall
	ret

'''+open(H+'100/film.s').read()+a); open(D+P+'mesh8.s','w').write(s)
# ---- Http11: the body of an answer into a procedure (the film), held back when enough is here
f=P+'Http11.Mod'
r(f,'MODULE Http11;  (* Toor7-98','''MODULE Http11;  (* Toor7-100 (25 Dec 2026): ToSink: the body of the next AskWeb goes, byte by byte, to a procedure (a film, Reel1); Allow says how many bytes may
     come (0: the connection waits); Sunk says how it goes. The clock is no longer asked for every byte.
   Toor7-98''')
r(f,'''  VAR
    st, id, conn,''','''    SINK = 1000000;   (* in fh: the body goes to "sink" *)

  TYPE Sink* = PROCEDURE(b: INTEGER);

  VAR
    sink, sinkNext: Sink; sunk, sunkNext: BOOLEAN; sSt, allow, rFrom, rAll: INTEGER;   (* Toor7-100; sSt: 0 no, 1 asked, 2 it comes, 3 all came, 4 no *)
    st, id, conn,''')
r(f,'''  BEGIN
    IF web THEN h := File.Create("web-ok.txt")''','''  BEGIN
    IF sunk THEN IF (s[0] = "1") & (fCode >= 200) & (fCode < 300) THEN sSt := 3 ELSE sSt := 4 END; h := -1
    ELSIF web THEN h := File.Create("web-ok.txt")''')
r(f,'''  BEGIN s := "0 "; AddInt(s, id); Add(s, " "); Add(s, w); Answer(s); st := idle''','''  BEGIN IF sunk THEN Copy(w, why) END; s := "0 "; AddInt(s, id); Add(s, " "); Add(s, w); Answer(s); st := idle''')
r(f,'''  BEGIN IF fh >= 0 THEN File.Close(fh); fh := -1; File.Delete(toFile) END''','''  BEGIN IF fh = SINK THEN fh := -1 ELSIF fh >= 0 THEN File.Close(fh); fh := -1; File.Delete(toFile) END''')
r(f,'''  PROCEDURE Body(b: INTEGER);''','''  PROCEDURE Out(b: INTEGER);
  BEGIN IF fh = SINK THEN sink(b); DEC(allow) ELSE File.Write(fh, b) END
  END Out;

  PROCEDURE Body(b: INTEGER);''')
r(f,'File.Write(fh, b); INC(got)','Out(b); INC(got)',2)
r(f,'''      IF big THEN Shut; Fail("the file is bigger than 2 GB")''','''      IF sunk THEN   (* "Content-Range: bytes FROM-TO/ALL" *)
        rFrom := -1; rAll := size; sSt := 2;
        IF Header("Content-Range", n, v) THEN
          i := 0; WHILE (v[i] # 0X) & ((v[i] < "0") OR (v[i] > "9")) DO INC(i) END; rFrom := 0;
          WHILE (v[i] >= "0") & (v[i] <= "9") DO IF rFrom < 200000000 THEN rFrom := rFrom * 10 + ORD(v[i]) - ORD("0") END; INC(i) END;
          WHILE (v[i] # 0X) & (v[i] # "/") DO INC(i) END; IF v[i] = "/" THEN INC(i) END; rAll := 0;
          WHILE (v[i] >= "0") & (v[i] <= "9") DO IF rAll > 200000000 THEN big := TRUE ELSE rAll := rAll * 10 + ORD(v[i]) - ORD("0") END; INC(i) END; IF rAll = 0 THEN rAll := -1 END
        END
      END;
      IF big THEN Shut; Fail("the file is bigger than 2 GB")
      ELSIF sunk THEN fh := SINK''')
r(f,'''  BEGIN
    tLast := Clock.Ms();
    IF fh >= 0 THEN''','''  BEGIN
    IF fh >= 0 THEN''')
r(f,'''  BEGIN
    IF fin OR gone & (cst = 0) & (size < 0) THEN
      checked := tls & Tls8.Checked(conn); Shut; File.Close(fh); fh := -1;''','''  BEGIN
    IF (fh = SINK) & (allow <= 0) THEN tLast := Clock.Ms() END;
    IF fin OR gone & (cst = 0) & (size < 0) THEN
      checked := tls & Tls8.Checked(conn); Shut; IF fh # SINK THEN File.Close(fh) END; fh := -1;''')
r(f,'''  PROCEDURE Got*(VAR now''','''  PROCEDURE ToSink*(p: Sink);   (* Toor7-100: the body of the next AskWeb goes to p *)
  BEGIN sinkNext := p; sunkNext := TRUE
  END ToSink;

  PROCEDURE Allow*(n: INTEGER); BEGIN allow := n END Allow;   (* so many bytes of it may come now *)

  PROCEDURE Sunk*(VAR state, code, from, all: INTEGER);   (* 0 no, 1 asked, 2 it comes, 3 all came, 4 it failed (Why); the code of the answer; where it begins and how long the whole is (-1: not said) *)
  BEGIN state := sSt; code := fCode; from := rFrom; all := rAll
  END Sunk;

  PROCEDURE Got*(VAR now''')
r(f,'''    File.Delete("net-ok.txt"); web := FALSE; post := FALSE;''','''    sunk := FALSE; sSt := 0; File.Delete("net-ok.txt"); web := FALSE; post := FALSE;''')
r(f,'''    File.Delete("web-ok.txt"); web := TRUE;''','''    sunk := sunkNext; sunkNext := FALSE; sSt := 0; IF sunk THEN sink := sinkNext; sSt := 1; fCode := 0; rFrom := -1; rAll := -1; allow := 65536; toFile[0] := "*"; toFile[1] := 0X ELSE File.Delete("web-ok.txt") END; web := TRUE;''')
r(f,'IF st = waiting THEN Shut END; LeaveFile; st := idle END\n  END Stop;','IF st = waiting THEN Shut END; LeaveFile; st := idle END; IF sunk THEN sSt := 0; sunk := FALSE END\n  END Stop;')
r(f,'''        b := Tls8.Get(conn); WHILE (b >= 0) & (n < MAX) & (st = waiting) DO Take(b); b := Tls8.Get(conn) END;''','''        b := -1; IF (fh # SINK) OR (allow > 0) THEN b := Tls8.Get(conn) END; IF b >= 0 THEN tLast := Clock.Ms() END;
        WHILE (b >= 0) & (n < MAX) & (st = waiting) DO Take(b); IF (fh # SINK) OR (allow > 0) THEN b := Tls8.Get(conn) ELSE b := -1 END END;''')
r(f,'''        b := Tcp3.Get(conn); WHILE (b >= 0) & (n < MAX) & (st = waiting) DO Take(b); b := Tcp3.Get(conn) END;''','''        b := -1; IF (fh # SINK) OR (allow > 0) THEN b := Tcp3.Get(conn) END; IF b >= 0 THEN tLast := Clock.Ms() END;
        WHILE (b >= 0) & (n < MAX) & (st = waiting) DO Take(b); IF (fh # SINK) OR (allow > 0) THEN b := Tcp3.Get(conn) ELSE b := -1 END END;''')
r(f,'''BEGIN
  toFile[0] := 0X;''','''BEGIN
  sunk := FALSE; sunkNext := FALSE; sSt := 0; allow := 0; rFrom := -1; rAll := -1; fCode := 0; toFile[0] := 0X;''')
# ---- Synth9: where the ring is, for the film's clock
f=P+'Synth9.Mod'
r(f,'  PROCEDURE Both(): INTEGER;','''  PROCEDURE At*(): INTEGER; BEGIN RETURN written END At;   (* Toor7-100: the number of the sample that is made now *)
  PROCEDURE Played*(): INTEGER; BEGIN RETURN Screen.Read(22) END Played;   (* how many the card has played *)
  PROCEDURE Live*(): BOOLEAN; BEGIN RETURN started & withSound END Live;

  PROCEDURE Both(): INTEGER;''')
# ---- the film among the things of a frame
f=P+'Gl1.Mod'
r(f,'''  VAR
    sc: ARRAY MAXPX OF INTEGER;''','''  TYPE Film* = PROCEDURE(VAR p: ARRAY OF INTEGER; W, H, x, y, w, h: INTEGER);   (* Toor7-100: draws its picture into p (W x H points), in the rectangle *)

  VAR
    film: Film; hasFilm: BOOLEAN;
    sc: ARRAY MAXPX OF INTEGER;''')
r(f,'''    ELSIF k = 68 THEN Wedge(''','''    ELSIF k = 69 THEN IF hasFilm THEN film(px, W, H, f[b + 2], f[b + 3], f[b + 4], f[b + 5]) END
    ELSIF k = 68 THEN Wedge(''')
r(f,'''  PROCEDURE Shape(VAR f''','''  PROCEDURE SetFilm*(p: Film); BEGIN film := p; hasFilm := TRUE END SetFilm;

  PROCEDURE Shape(VAR f''')
r(f,'BEGIN Forget; W := 1;','BEGIN hasFilm := FALSE; Forget; W := 1;')
r(f,"      Mesh8.Wash(px, W * H, c);\n","""      i := 64 + n3 * 10 + n2 * 7;
      IF (n3 = 0) & (m > 0) & (c = 0) & (f[i] = 0) & (f[i + 1] = 69) & (f[i + 2] >= 0) & (f[i + 3] >= 0) & (f[i + 2] + f[i + 4] <= W) & (f[i + 3] + f[i + 5] <= H) THEN   (* Toor7-100: a film: only what is round it *)
        k := f[i + 3] * W; IF k > 0 THEN Mesh8.Clean(px, 0, k) END; k := (f[i + 3] + f[i + 5]) * W; IF k < W * H THEN Mesh8.Clean(px, k, W * H - k) END;
        IF f[i + 4] < W THEN FOR k := f[i + 3] TO f[i + 3] + f[i + 5] - 1 DO IF f[i + 2] > 0 THEN Mesh8.Clean(px, k * W, f[i + 2]) END; b2 := f[i + 2] + f[i + 4]; IF b2 < W THEN Mesh8.Clean(px, k * W + b2, W - b2) END END END
      ELSE Mesh8.Wash(px, W * H, c)
      END;
""")
r(P+'OllGL7.Mod','''  PROCEDURE Nice*(on: BOOLEAN);''','''  PROCEDURE Film2D*(x, y, wd, hgt: INTEGER); BEGIN Thing(69, x, y, wd, hgt, 0, 0, 0) END Film2D;   (* Toor7-100: the picture of the film (Movie1) *)

  PROCEDURE Nice*(on: BOOLEAN);''')
r(P+'OllGL6.Mod','''  PROCEDURE Text2D*''','''  PROCEDURE Film2D*(x, y, wd, hgt: INTEGER);
  BEGIN OllGL7.Film2D(x, y, wd, hgt)
  END Film2D;

  PROCEDURE Text2D*''')
exec(open(H+'nora100.py').read())
exec(open(H+'juno100.py').read())
# ---- the kernel: more room for what comes from the net (a film): 36 KB a connection instead of 16 (25 packets: they fit in the card's ring of 32)
f='Net2.Mod'
r(f,'    BUF = 16384;      (* input / output per connection *)','    BUF = 16384;      (* output per connection *)\n    IB = 36864;       (* Toor7-100: input per connection; at most 25 packets on the way, the ring of the card has 32 *)')
r(f,'lb: ARRAY LINKS * 8192 OF INTEGER;','lb: ARRAY LINKS * 13312 OF INTEGER;')
r(f,'BEGIN RETURN SYSTEM.ADR(lb[0]) + L * 2 * BUF END LIN;','BEGIN RETURN SYSTEM.ADR(lb[0]) + L * (IB + BUF) END LIN;')
r(f,'BEGIN RETURN SYSTEM.ADR(lb[0]) + L * 2 * BUF + BUF END LOUT;','BEGIN RETURN SYSTEM.ADR(lb[0]) + L * (IB + BUF) + IB END LOUT;')
r(f,'IF L >= CL0 THEN w := BUF - nin[L]; cfer[L] := w ELSE','IF L >= CL0 THEN w := IB - nin[L]; cfer[L] := w ELSE')
r(f,'k := nd; IF k > BUF - nin[L] THEN k := BUF - nin[L] END;\n          IF k > 0 THEN Copy(LIN(L) + nin[L], data, k); nin[L]','k := nd; IF k > IB - nin[L] THEN k := IB - nin[L] END;\n          IF k > 0 THEN Copy(LIN(L) + nin[L], data, k); nin[L]')
r(f,'(cfer[L] < BUF DIV 2) & (BUF - nin[L] >= BUF DIV 2)','(cfer[L] < IB DIV 2) & (IB - nin[L] >= IB DIV 2)')
r(f,'c0[L] := Ms(); cfer[L] := BUF;','c0[L] := Ms(); cfer[L] := IB;')
exec(open(H+'desk100.py').read())
