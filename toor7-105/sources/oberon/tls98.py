# tls98.py DIR: HelloRetryRequest in Tls8 (the site asks for a key on P-256 or P-384), Public in Big4
import sys
D=sys.argv[1]+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
B='Big4.Mod'; T='Tls8.Mod'
r(B,'  PROCEDURE Ecdh256*(','''  PROCEDURE Public*(bits: INTEGER; priv: ARRAY OF CHAR; VAR pub: ARRAY OF CHAR): BOOLEAN;   (* pub := 04 X Y of priv * G, before the other side has said anything (Toor7-98) *)
    VAR k: ARRAY NL OF INTEGER; i: INTEGER; ok: BOOLEAN;
  BEGIN
    SetCurve(bits); FromBytes(priv, 0, bits DIV 8, k, cl); Reduce(sN, k); ok := ~IsZero(k, cl);
    IF ok THEN
      FOR i := 0 TO cl - 1 DO qz[i] := One[sP * NL + i] END; Copy(qx, gx, cl); Copy(qy, gy, cl); Copy(qz, gz, cl);
      Times(k); pub[0] := 4X; Affine(pub, 1, TRUE)
    END
    RETURN ok
  END Public;

  PROCEDURE Ecdh256*(''')
r(T,'MODULE Tls8;  (* TLS 8 (1 Dec 2026, Ozana Solo 7)','''MODULE Tls8;  (* Toor7-98 (24 Dec 2026): in TLS 1.3 too the server may want a key on P-256 or P-384: it says so with a HelloRetryRequest
     (RFC 8446, 4.1.4) and the hello goes once more, with that key and with its cookie.
   TLS 8 (1 Dec 2026, Ozana Solo 7)''')
r(T,'    stir: INTEGER;\n    hm: ARRAY 600 OF CHAR;','''    stir: INTEGER;
    gSid: ARRAY 32 OF CHAR;   (* the session id of the hello: the same in the second one *)
    gGroup: INTEGER;   (* the key we give: 001DH x25519, 0017H P-256, 0018H P-384 *)
    gAgain: BOOLEAN;   (* the server asked for the hello once more *)
    gCookie: ARRAY 700 OF CHAR; gCookieN: INTEGER;   (* what it wants back with it *)
    gPubEc: ARRAY 97 OF CHAR;   (* the key on P-256 or P-384 *)
    hm: ARRAY 1600 OF CHAR;''')
s=open(D+T).read()
a=s.index('  PROCEDURE Hello(t: INTEGER);'); b=s.index('  (* ---------- the handshake from the server ---------- *)')
s=s[:a]+'''  PROCEDURE Build;   (* the ClientHello, in hm: the first one, and the one asked for again (another key, the cookie; all the rest the same) *)
    VAR i, hl, e, kl: INTEGER;
  BEGIN
    hn := 0;
    P(1); P(0); P2(0);   (* ClientHello, length later *)
    P2(0303H); FOR i := 0 TO 31 DO P(ORD(gCRnd[i])) END;
    P(32); FOR i := 0 TO 31 DO P(ORD(gSid[i])) END;   (* a session id: looks like 1.2 to the boxes on the way *)
    P2(12); P2(1303H); P2(1301H);   (* TLS 1.3: TLS_CHACHA20_POLY1305_SHA256, TLS_AES_128_GCM_SHA256 *)
    P2(0CCA9H); P2(0CCA8H); P2(0C02BH); P2(0C02FH);   (* TLS 1.2: ECDHE, ChaCha20-Poly1305 or AES-128-GCM *)
    P(1); P(0);   (* no compression *)
    e := hn; P2(0);   (* extensions, length later *)
    hl := Len(gHost);
    P2(0); P2(hl + 5); P2(hl + 3); P(0); P2(hl); FOR i := 0 TO hl - 1 DO P(ORD(gHost[i])) END;   (* server_name *)
    P2(000AH); P2(8); P2(6); P2(001DH); P2(0017H); P2(0018H);   (* supported_groups: x25519 first; P-256 and P-384 if the server wants them *)
    P2(000BH); P2(2); P(1); P(0);   (* ec_point_formats: uncompressed (TLS 1.2) *)
    P2(0017H); P2(0);   (* extended_master_secret (TLS 1.2) *)
    P2(0FF01H); P2(1); P(0);   (* renegotiation_info: none (TLS 1.2) *)
    P2(000DH); P2(18); P2(16);   (* signature_algorithms: what Cert4 can check *)
    P2(0403H); P2(0804H); P2(0401H); P2(0503H); P2(0805H); P2(0501H); P2(0806H); P2(0601H);
    P2(0010H); P2(11); P2(9); P(8);   (* ALPN: http/1.1 *)
    P(ORD("h")); P(ORD("t")); P(ORD("t")); P(ORD("p")); P(ORD("/")); P(ORD("1")); P(ORD(".")); P(ORD("1"));
    P2(002BH); P2(5); P(4); P2(0304H); P2(0303H);   (* supported_versions: TLS 1.3, 1.2 *)
    P2(002DH); P2(2); P(1); P(1);   (* psk_key_exchange_modes (some servers want it) *)
    IF gCookieN > 0 THEN P2(002CH); P2(gCookieN); FOR i := 0 TO gCookieN - 1 DO P(ORD(gCookie[i])) END END;   (* the cookie, as it came *)
    IF gGroup = 001DH THEN kl := 32 ELSIF gGroup = 0017H THEN kl := 65 ELSE kl := 97 END;
    P2(0033H); P2(kl + 6); P2(kl + 4); P2(gGroup); P2(kl);   (* key_share *)
    IF gGroup = 001DH THEN FOR i := 0 TO 31 DO P(ORD(gPub[i])) END ELSE FOR i := 0 TO kl - 1 DO P(ORD(gPubEc[i])) END END;
    Fix2(e, hn - e - 2);
    hm[1] := CHR((hn - 4) DIV 65536); Fix2(2, (hn - 4) MOD 65536)
  END Build;

  PROCEDURE Hello(t: INTEGER);   (* the ClientHello *)
    VAR i, x: INTEGER; dice: ARRAY 64 OF CHAR; seed: ARRAY 96 OF CHAR; q48: ARRAY 32 OF CHAR;
  BEGIN
    IF ~Tcp3.Dice(gTc, dice) THEN Fail(t, "the host gave no random bytes")
    ELSE
      (* the dice: the host's 64 random bytes, stirred with the clock, through SHA-256 *)
      FOR i := 0 TO 63 DO seed[i] := dice[i] END;
      INC(stir); x := Clock.Ms(); IF x < 0 THEN x := -(x + 1) END; FOR i := 64 TO 71 DO seed[i] := CHR(x MOD 256); x := x DIV 256 + stir END;
      seed[72] := "k"; Cipher3.Hash(seed, 0, 73, gPriv, 0);
      seed[72] := "r"; Cipher3.Hash(seed, 0, 73, gCRnd, 0);
      seed[72] := "s"; Cipher3.Hash(seed, 0, 73, gSid, 0);   (* the session id *)
      seed[72] := "p"; Cipher3.Hash(seed, 0, 73, gPriv256, 0);   (* for P-256, if the server wants it *)
      seed[72] := "q"; Cipher3.Hash(seed, 0, 73, q48, 0); FOR i := 0 TO 31 DO gPriv384[i] := q48[i] END;   (* for P-384: 48 bytes *)
      seed[72] := "Q"; Cipher3.Hash(seed, 0, 73, q48, 0); FOR i := 0 TO 15 DO gPriv384[32 + i] := q48[i] END;
      Cipher3.X25519Base(gPriv, gPub);
      gGroup := 001DH; gAgain := FALSE; gCookieN := 0; Build;
      Cipher3.ShaInit(TR); Cipher3.ShaData(TR, hm, 0, hn);
      SendPlain(t, 22, hm, 0, hn); gSentHello := TRUE; gWait := wSH
    END
  END Hello;

'''+s[b:]
a=s.index('  PROCEDURE ServerHello(t: INTEGER; VAR h: ARRAY OF CHAR; n: INTEGER);'); b=s.index('      FOR i := 0 TO 31 DO gSRnd[i] := h[p + i] END;',a)
s=s[:a]+'''  PROCEDURE Retry(t: INTEGER; VAR h: ARRAY OF CHAR; n: INTEGER);   (* HelloRetryRequest: h[0 .. n - 1] is the whole message (RFC 8446, 4.1.4) *)
    VAR p, end, et, el, ver, grp, i: INTEGER; th: ARRAY 32 OF CHAR; m: ARRAY 36 OF CHAR; ok: BOOLEAN;
  BEGIN
    p := 4 + 2 + 32; p := p + 1 + B(h, p); ver := 0; grp := 0; gCookieN := 0; ok := p + 5 <= n;
    IF ok THEN
      gSuite := B(h, p) * 256 + B(h, p + 1); p := p + 3; end := p + 2 + B(h, p) * 256 + B(h, p + 1); p := p + 2; IF end > n THEN end := n END;
      WHILE p + 4 <= end DO
        et := B(h, p) * 256 + B(h, p + 1); el := B(h, p + 2) * 256 + B(h, p + 3); p := p + 4;
        IF p + el > end THEN ok := FALSE
        ELSIF (et = 002BH) & (el = 2) THEN ver := B(h, p) * 256 + B(h, p + 1)
        ELSIF (et = 0033H) & (el = 2) THEN grp := B(h, p) * 256 + B(h, p + 1)
        ELSIF et = 002CH THEN
          IF el <= LEN(gCookie) THEN gCookieN := el; FOR i := 0 TO el - 1 DO gCookie[i] := h[p + i] END ELSE ok := FALSE END
        END;
        p := p + el
      END
    END;
    IF gAgain THEN Fail(t, "the server asked twice for another hello")
    ELSIF ~ok OR (ver # 0304H) OR (gSuite # 1303H) & (gSuite # 1301H) THEN Fail(t, "the server asked for another hello in a way not understood")
    ELSIF (grp # 0) & (grp # 0017H) & (grp # 0018H) OR (grp = 0) & (gCookieN = 0) THEN Fail(t, "the server wants another key (not x25519, P-256 or P-384), not known yet")
    ELSE
      gAgain := TRUE; ok := TRUE;
      IF grp = 0017H THEN gGroup := grp; ok := Big4.Public(256, gPriv256, gPubEc) ELSIF grp = 0018H THEN gGroup := grp; ok := Big4.Public(384, gPriv384, gPubEc) END;
      IF ~ok THEN Fail(t, "no key could be made on that curve")
      ELSE
        Cipher3.ShaDone(TR, th, 0);   (* in the transcript the first hello is only its hash *)
        m[0] := CHR(254); m[1] := 0X; m[2] := 0X; m[3] := CHR(32); FOR i := 0 TO 31 DO m[4 + i] := th[i] END;
        Cipher3.ShaInit(TR); Cipher3.ShaData(TR, m, 0, 36); Cipher3.ShaData(TR, h, 0, n);
        Build; Cipher3.ShaData(TR, hm, 0, hn); SendPlain(t, 22, hm, 0, hn)   (* and the wait for the ServerHello goes on *)
      END
    END
  END Retry;

  PROCEDURE ServerHello(t: INTEGER; VAR h: ARRAY OF CHAR; n: INTEGER);   (* h[0 .. n - 1]: the whole message *)
    VAR p, sidN, end, et, el, i, ver, grp, nz, legacy, kp, kl, sl: INTEGER; key, tmp, th: ARRAY 32 OF CHAR; shared: ARRAY 48 OF CHAR; pub: ARRAY 97 OF CHAR; down, ok: BOOLEAN;
  BEGIN
    p := 4 + 2;   (* after the legacy version: the random *)
    legacy := B(h, 4) * 256 + B(h, 5);
    IF (B(h, p) = 0CFH) & (B(h, p + 1) = 21H) & (B(h, p + 2) = 0ADH) & (B(h, p + 3) = 74H) & (B(h, p + 31) = 9CH) THEN Retry(t, h, n)
    ELSE
'''+s[b:]
def q(a,b,n=1):
    global s
    assert s.count(a)==n,(a[:90],s.count(a)); s=s.replace(a,b)
q('ver := 0; grp := 0; gEms := FALSE;\n','ver := 0; grp := 0; kp := 0; kl := 0; gEms := FALSE;\n')
q('''            grp := B(h, p) * 256 + B(h, p + 1);
            IF B(h, p + 2) * 256 + B(h, p + 3) = 32 THEN FOR i := 0 TO 31 DO key[i] := h[p + 4 + i] END ELSE grp := 0 END
''','''            grp := B(h, p) * 256 + B(h, p + 1); kl := B(h, p + 2) * 256 + B(h, p + 3); kp := p + 4; IF kp + kl > n THEN grp := 0 END
''')
q('      ELSIF grp # 001DH THEN Fail(t, "the server gave no x25519 key")\n','      ELSIF (grp # gGroup) OR (grp = 001DH) & (kl # 32) THEN Fail(t, "the server gave a key of another kind than ours")\n')
q('''        Cipher3.X25519(gPriv, key, shared);
        nz := 0; FOR i := 0 TO 31 DO nz := nz + B(shared, i) END;
        IF nz = 0 THEN Fail(''','''        sl := 32;   (* the length of the shared secret *)
        IF grp = 001DH THEN
          FOR i := 0 TO 31 DO key[i] := h[kp + i] END; Cipher3.X25519(gPriv, key, shared);
          nz := 0; FOR i := 0 TO 31 DO nz := nz + B(shared, i) END; ok := nz # 0
        ELSIF grp = 0017H THEN ok := Big4.Ecdh256(gPriv256, h, kp, kl, pub, shared)
        ELSE sl := 48; ok := Big4.Ecdh384(gPriv384, h, kp, kl, pub, shared)
        END;
        IF ~ok THEN Fail(''')
q('Cipher3.HkdfExtract(tmp, 0, 32, shared, 0, 32, gHsSec);','Cipher3.HkdfExtract(tmp, 0, 32, shared, 0, sl, gHsSec);')
open(D+T,'w').write(s)
