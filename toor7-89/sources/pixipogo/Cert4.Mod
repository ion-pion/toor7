MODULE Cert4;  (* CERT 4 (1 Dec 2026): Cert 3 on Mare 3.
   CERT 3: CERT 3 (1 Dec 2026): Cert 2 on Mare 2 (the same, one big-number module in the app).
   CERT 2: CERT 2 (1 Dec 2026, Ozana Solo 2): for TLS 1.2 too, and faster. Pion: "yes, and try to make it faster:
     if the pages do not load almost at once, nobody cares".
     - Chain12: the Certificate message of TLS 1.2 (no request context, no extensions per certificate).
     - Signed12: the ServerKeyExchange of TLS 1.2, signed by the server's key: RSA PKCS #1 v1.5 (0401 0501 0601),
       ECDSA (0403 P-256, 0503 P-384) or RSA-PSS (0804 0805 0806), over client random + server random + the key.
     - A chain once checked is remembered (8 of them: the SHA-256 of the certificates and the host): the next time only
       the name and the dates are looked at again, the signatures up to the root are not done again. The server must
       still prove it owns the key, in every handshake.
   CERT 1: CERT 1 (1 Dec 2026): who is at the other end? Step 4 of Ozana's own HTTPS. Pion: "desigur".
     Given the server's Certificate and CertificateVerify messages (TLS 1.3), it checks, as the big browsers do:
       1. the first certificate is for this host (subjectAltName: the name, or *.the rest);
       2. every certificate is valid today (when the clock is known: SetNow);
       3. each certificate is signed by the next one up (which must be a CA), up to one of the roots Ozana trusts
          (Radacini1: Mozilla's list); signatures RSA (PKCS #1 v1.5) or ECDSA (P-256, P-384), SHA-256/384/512 (Mare1);
       4. the server owns the key of its certificate: its CertificateVerify signs this very handshake
          (ECDSA P-256 / P-384, or RSA-PSS), so the certificate cannot be one copied from somewhere else.
     Not done (yet): revocation (OCSP / CRL), name constraints, the key-usage bits. Like many small browsers.
     The certificates are read in their DER bytes, by hand; no RECORD (see Cifru 2).  Pion & Claude, 1.12.2026 *)

  IMPORT Cipher3, Big4, Roots2;

  CONST
    MC = 8;   (* certificates kept from the server's list *)
    CB = 32768;
    rsa = 1; p256 = 2; p384 = 3;   (* kinds of key *)

  VAR
    cb: ARRAY CB OF CHAR;   (* the Certificate message *)
    nc: INTEGER;
    tbsO, tbsN, sigAlg, sigO, sigN, issO, issN, subO, subN, kind, kO, kN, eO, eN, sanO, sanN: ARRAY MC OF INTEGER;
    isCA: ARRAY MC OF BOOLEAN;
    nb, na: ARRAY MC OF ARRAY 16 OF CHAR;   (* not before, not after: YYYYMMDDHHMMSS *)
    now: ARRAY 16 OF CHAR;   (* "" = the clock is not known *)
    why: ARRAY 120 OF CHAR;
    rk: ARRAY 600 OF CHAR;   (* the key of a root *)
    hb: ARRAY 64 OF CHAR;
    vb: ARRAY 400 OF CHAR;
    ckHost: ARRAY 8 OF ARRAY 128 OF CHAR; ckHash: ARRAY 8 OF ARRAY 32 OF CHAR; ckN, ckNext: INTEGER;   (* chains already checked *)
    curHash: ARRAY 32 OF CHAR;
    hdrTag, hdrO, hdrN, hdrEnd, hxAt: INTEGER;   (* the last element read: tag, where its content starts, how long, where it ends *)

  PROCEDURE Say(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN IF why[0] = 0X THEN i := 0; WHILE (i < LEN(why) - 1) & (i < LEN(s)) & (s[i] # 0X) DO why[i] := s[i]; INC(i) END; why[i] := 0X END
  END Say;

  PROCEDURE Byte(i: INTEGER): INTEGER;
  BEGIN RETURN ORD(cb[i]) MOD 256
  END Byte;

  PROCEDURE Hdr(p: INTEGER): BOOLEAN;   (* the DER element at p *)
    VAR n, k, i: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := (p >= 0) & (p + 2 <= CB);
    IF ok THEN
      hdrTag := Byte(p); n := Byte(p + 1); hdrO := p + 2;
      IF n >= 128 THEN
        k := n - 128; n := 0; ok := (k >= 1) & (k <= 3);
        IF ok THEN FOR i := 0 TO k - 1 DO n := n * 256 + Byte(p + 2 + i) END; hdrO := p + 2 + k END
      END;
      hdrN := n; hdrEnd := hdrO + n; ok := ok & (hdrEnd <= CB)
    END
    RETURN ok
  END Hdr;

  PROCEDURE OidIs(o, n: INTEGER; hex: ARRAY OF CHAR): BOOLEAN;   (* the OID bytes cb[o .. o + n - 1] = hex? *)
    VAR i, d1, d2: INTEGER; same: BOOLEAN;
  BEGIN
    same := TRUE; i := 0;
    WHILE same & (hex[2 * i] # 0X) DO
      d1 := ORD(hex[2 * i]) - ORD("0"); IF hex[2 * i] > "9" THEN d1 := ORD(hex[2 * i]) - ORD("a") + 10 END;
      d2 := ORD(hex[2 * i + 1]) - ORD("0"); IF hex[2 * i + 1] > "9" THEN d2 := ORD(hex[2 * i + 1]) - ORD("a") + 10 END;
      IF (i >= n) OR (Byte(o + i) # d1 * 16 + d2) THEN same := FALSE END; INC(i)
    END
    RETURN same & (i = n)
  END OidIs;

  PROCEDURE Time(o, n, tag: INTEGER; VAR t: ARRAY OF CHAR);   (* UTCTime / GeneralizedTime -> YYYYMMDDHHMMSS *)
    VAR i, k: INTEGER;
  BEGIN
    k := 0;
    IF tag = 17H THEN   (* YYMMDDHHMMSSZ *)
      IF Byte(o) < ORD("5") THEN t[0] := "2"; t[1] := "0" ELSE t[0] := "1"; t[1] := "9" END; k := 2
    END;
    FOR i := 0 TO 13 - k DO IF i < n THEN t[k + i] := cb[o + i] ELSE t[k + i] := "0" END END;
    t[14] := 0X
  END Time;

  PROCEDURE ParseKey(i, p: INTEGER): BOOLEAN;   (* SubjectPublicKeyInfo at p *)
    VAR ok: BOOLEAN; e, a, bitO, bitN: INTEGER;
  BEGIN
    kind[i] := 0;
    ok := Hdr(p) & (hdrTag = 30H); e := hdrEnd;
    ok := ok & Hdr(hdrO) & (hdrTag = 30H); a := hdrEnd;   (* AlgorithmIdentifier *)
    ok := ok & Hdr(hdrO) & (hdrTag = 06H);
    IF ok THEN
      IF OidIs(hdrO, hdrN, "2a864886f70d010101") THEN kind[i] := rsa
      ELSIF OidIs(hdrO, hdrN, "2a8648ce3d0201") THEN
        IF Hdr(hdrEnd) & (hdrTag = 06H) THEN
          IF OidIs(hdrO, hdrN, "2a8648ce3d030107") THEN kind[i] := p256 ELSIF OidIs(hdrO, hdrN, "2b81040022") THEN kind[i] := p384 END
        END
      END;
      ok := Hdr(a) & (hdrTag = 03H); bitO := hdrO + 1; bitN := hdrN - 1;   (* BIT STRING, 0 unused bits *)
      IF ok & (kind[i] = rsa) THEN
        ok := Hdr(bitO) & (hdrTag = 30H) & Hdr(hdrO) & (hdrTag = 02H);
        kO[i] := hdrO; kN[i] := hdrN;
        ok := ok & Hdr(hdrEnd) & (hdrTag = 02H); eO[i] := hdrO; eN[i] := hdrN;
        WHILE (kN[i] > 0) & (cb[kO[i]] = 0X) DO INC(kO[i]); DEC(kN[i]) END
      ELSIF ok THEN kO[i] := bitO; kN[i] := bitN
      END
    END
    RETURN ok
  END ParseKey;

  PROCEDURE ParseExt(i, p, end: INTEGER);   (* the extensions: subjectAltName, basicConstraints *)
    VAR q, e, vO, vN: INTEGER;
  BEGIN
    q := p;
    WHILE (q < end) & Hdr(q) & (hdrTag = 30H) DO
      e := hdrEnd;
      IF Hdr(hdrO) & (hdrTag = 06H) THEN
        vO := hdrO; vN := hdrN;
        IF Hdr(hdrEnd) & (hdrTag = 01H) THEN IF Hdr(hdrEnd) THEN END END;   (* critical: skipped *)
        IF hdrTag = 04H THEN
          IF OidIs(vO, vN, "551d11") THEN sanO[i] := hdrO; sanN[i] := hdrN
          ELSIF OidIs(vO, vN, "551d13") THEN
            IF Hdr(hdrO) & (hdrTag = 30H) & (hdrN > 0) & Hdr(hdrO) & (hdrTag = 01H) & (Byte(hdrO) # 0) THEN isCA[i] := TRUE END
          END
        END
      END;
      q := e
    END
  END ParseExt;

  PROCEDURE Parse(i, p: INTEGER): BOOLEAN;   (* the certificate i, its DER starting at p *)
    VAR ok: BOOLEAN; q, tEnd, vEnd: INTEGER;
  BEGIN
    sanN[i] := 0; isCA[i] := FALSE; kind[i] := 0; sigAlg[i] := 0;
    ok := Hdr(p) & (hdrTag = 30H);   (* Certificate *)
    IF ok THEN
      tbsO[i] := hdrO; ok := Hdr(tbsO[i]) & (hdrTag = 30H);   (* tbsCertificate: its whole element is what is signed *)
      tbsN[i] := hdrEnd - tbsO[i]; q := hdrO; tEnd := hdrEnd
    END;
    IF ok THEN
      IF Byte(q) = 0A0H THEN ok := Hdr(q); q := hdrEnd END;   (* version *)
      ok := ok & Hdr(q) & (hdrTag = 02H); q := hdrEnd;   (* serial *)
      ok := ok & Hdr(q) & (hdrTag = 30H); q := hdrEnd;   (* signature algorithm (again below) *)
      ok := ok & Hdr(q) & (hdrTag = 30H); issO[i] := q; issN[i] := hdrEnd - q; q := hdrEnd;   (* issuer *)
      ok := ok & Hdr(q) & (hdrTag = 30H); vEnd := hdrEnd;   (* validity *)
      ok := ok & Hdr(hdrO); IF ok THEN Time(hdrO, hdrN, hdrTag, nb[i]) END;
      ok := ok & Hdr(hdrEnd); IF ok THEN Time(hdrO, hdrN, hdrTag, na[i]) END;
      q := vEnd;
      ok := ok & Hdr(q) & (hdrTag = 30H); subO[i] := q; subN[i] := hdrEnd - q; q := hdrEnd;   (* subject *)
      ok := ok & ParseKey(i, q) & Hdr(q); q := hdrEnd;
      WHILE ok & (q < tEnd) & Hdr(q) DO
        vEnd := hdrEnd;
        IF hdrTag = 0A3H THEN IF Hdr(hdrO) & (hdrTag = 30H) THEN ParseExt(i, hdrO, hdrEnd) END END;
        q := vEnd
      END;
      ok := ok & Hdr(tEnd) & (hdrTag = 30H) & Hdr(hdrO) & (hdrTag = 06H);   (* signatureAlgorithm *)
      IF ok THEN
        IF OidIs(hdrO, hdrN, "2a864886f70d01010b") THEN sigAlg[i] := 1
        ELSIF OidIs(hdrO, hdrN, "2a864886f70d01010c") THEN sigAlg[i] := 2
        ELSIF OidIs(hdrO, hdrN, "2a864886f70d01010d") THEN sigAlg[i] := 3
        ELSIF OidIs(hdrO, hdrN, "2a8648ce3d040302") THEN sigAlg[i] := 4
        ELSIF OidIs(hdrO, hdrN, "2a8648ce3d040303") THEN sigAlg[i] := 5
        ELSIF OidIs(hdrO, hdrN, "2a8648ce3d040304") THEN sigAlg[i] := 6
        END;
        ok := Hdr(tEnd) & Hdr(hdrEnd) & (hdrTag = 03H); sigO[i] := hdrO + 1; sigN[i] := hdrN - 1
      END
    END;
    IF ~ok THEN Say("a certificate Ozana cannot read") END
    RETURN ok
  END Parse;

  (* ---------- signatures ---------- *)

  PROCEDURE EcSig(o, n: INTEGER; VAR rO, rN, sO, sN: INTEGER): BOOLEAN;   (* SEQUENCE { r INTEGER, s INTEGER } *)
    VAR ok: BOOLEAN;
  BEGIN
    ok := Hdr(o) & (hdrTag = 30H) & Hdr(hdrO) & (hdrTag = 02H); rO := hdrO; rN := hdrN;
    ok := ok & Hdr(hdrEnd) & (hdrTag = 02H); sO := hdrO; sN := hdrN
    RETURN ok
  END EcSig;

  PROCEDURE CheckSig(alg: INTEGER; VAR key: ARRAY OF CHAR; kk, ko, kn, eo, en: INTEGER;
      VAR msg: ARRAY OF CHAR; mo, mn: INTEGER; so, sn: INTEGER): BOOLEAN;   (* signature cb[so ..] of msg, by the key *)
    VAR h, ok: BOOLEAN; hl, rO, rN, sO, sN, bits: INTEGER;
  BEGIN
    h := TRUE;
    IF (alg = 1) OR (alg = 4) THEN hl := 256 ELSIF (alg = 2) OR (alg = 5) THEN hl := 384 ELSIF (alg = 3) OR (alg = 6) THEN hl := 512 ELSE h := FALSE END;
    ok := FALSE;
    IF h THEN
      Big4.Hash(hl, msg, mo, mn, hb, 0);
      IF (alg <= 3) & (kk = rsa) THEN
        ok := Big4.RsaPkcs1(key, ko, kn, key, eo, en, cb, so, sn, hl, hb)
      ELSIF (alg >= 4) & ((kk = p256) OR (kk = p384)) & EcSig(so, sn, rO, rN, sO, sN) THEN
        IF kk = p256 THEN bits := 256 ELSE bits := 384 END;
        ok := Big4.Ecdsa(bits, key, ko, kn, hb, hl DIV 8, cb, rO, rN, cb, sO, sN)
      END
    ELSE Say("a signature of a kind Ozana does not know")
    END
    RETURN ok
  END CheckSig;

  PROCEDURE SignedBy(i, j: INTEGER): BOOLEAN;   (* certificate i signed by the key of certificate j *)
  BEGIN RETURN CheckSig(sigAlg[i], cb, kind[j], kO[j], kN[j], eO[j], eN[j], cb, tbsO[i], tbsN[i], sigO[i], sigN[i])
  END SignedBy;

  PROCEDURE SameName(o1, n1, o2, n2: INTEGER): BOOLEAN;
    VAR i: INTEGER; same: BOOLEAN;
  BEGIN
    same := n1 = n2; i := 0;
    WHILE same & (i < n1) DO IF cb[o1 + i] # cb[o2 + i] THEN same := FALSE END; INC(i) END
    RETURN same
  END SameName;

  PROCEDURE ByRoot(i: INTEGER): BOOLEAN;   (* certificate i signed by one of the roots (or it is one) *)
    VAR h: ARRAY 32 OF CHAR; p, r, k, kk, n, j, same, ko, kn, eo, en: INTEGER; ok: BOOLEAN;
  BEGIN
    Cipher3.Hash(cb, issO[i], issN[i], h, 0);
    ok := FALSE; p := 0; r := 0;
    WHILE ~ok & (r < Roots2.N) DO
      kk := Roots2.Get(p); same := 0;
      FOR j := 0 TO 31 DO IF Roots2.Get(p + 1 + j) # ORD(h[j]) MOD 256 THEN same := 1 END END;
      k := p + 33;
      IF kk = rsa THEN n := Roots2.Get(k) * 256 + Roots2.Get(k + 1); ko := 0; kn := n; eo := n; en := Roots2.Get(k + 2 + n);
        FOR j := 0 TO n - 1 DO rk[j] := CHR(Roots2.Get(k + 2 + j)) END;
        FOR j := 0 TO en - 1 DO rk[n + j] := CHR(Roots2.Get(k + 3 + n + j)) END;
        p := k + 3 + n + en
      ELSE IF kk = p256 THEN n := 65 ELSE n := 97 END; ko := 0; kn := n; eo := 0; en := 0;
        FOR j := 0 TO n - 1 DO rk[j] := CHR(Roots2.Get(k + j)) END;
        p := k + n
      END;
      IF same = 0 THEN ok := CheckSig(sigAlg[i], rk, kk, ko, kn, eo, en, cb, tbsO[i], tbsN[i], sigO[i], sigN[i]) END;
      INC(r)
    END
    RETURN ok
  END ByRoot;

  (* ---------- the name and the dates ---------- *)

  PROCEDURE Low(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END Low;

  PROCEDURE NameFits(host: ARRAY OF CHAR; o, n: INTEGER): BOOLEAN;   (* a dNSName cb[o .. o + n - 1], maybe *.x *)
    VAR i, hl, dot: INTEGER; fits: BOOLEAN;
  BEGIN
    hl := 0; WHILE (hl < LEN(host)) & (host[hl] # 0X) DO INC(hl) END;
    IF (n >= 3) & (cb[o] = "*") & (cb[o + 1] = ".") THEN
      dot := 0; WHILE (dot < hl) & (host[dot] # ".") DO INC(dot) END;   (* the host without its first label *)
      fits := (dot > 0) & (hl - dot = n - 1);
      i := 0; WHILE fits & (i < n - 1) DO IF Low(host[dot + i]) # Low(cb[o + 1 + i]) THEN fits := FALSE END; INC(i) END
    ELSE
      fits := hl = n;
      i := 0; WHILE fits & (i < n) DO IF Low(host[i]) # Low(cb[o + i]) THEN fits := FALSE END; INC(i) END
    END
    RETURN fits
  END NameFits;

  PROCEDURE ForHost(host: ARRAY OF CHAR): BOOLEAN;   (* the first certificate's subjectAltName names the host *)
    VAR q, e: INTEGER; fits: BOOLEAN;
  BEGIN
    fits := FALSE;
    IF (sanN[0] > 0) & Hdr(sanO[0]) & (hdrTag = 30H) THEN
      q := hdrO; e := hdrEnd;
      WHILE ~fits & (q < e) & Hdr(q) DO
        IF hdrTag = 82H THEN fits := NameFits(host, hdrO, hdrN) END;
        q := hdrEnd
      END
    END
    RETURN fits
  END ForHost;

  PROCEDURE Before(a, b: ARRAY OF CHAR): BOOLEAN;   (* the time a is before b (YYYYMMDDHHMMSS) *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < 13) & (a[i] = b[i]) DO INC(i) END
    RETURN a[i] < b[i]
  END Before;

  PROCEDURE Two(VAR s: ARRAY OF CHAR; at, v: INTEGER);
  BEGIN s[at] := CHR(ORD("0") + v DIV 10 MOD 10); s[at + 1] := CHR(ORD("0") + v MOD 10)
  END Two;

  PROCEDURE SetNow*(y, mo, d, h, mi: INTEGER);   (* the date now (UTC is best; a few hours off do not matter); y = 0: not known *)
  BEGIN
    IF y < 2000 THEN now[0] := 0X
    ELSE Two(now, 0, y DIV 100); Two(now, 2, y MOD 100); Two(now, 4, mo); Two(now, 6, d); Two(now, 8, h); Two(now, 10, mi); Two(now, 12, 0); now[14] := 0X
    END
  END SetNow;

  (* ---------- the whole check ---------- *)

  PROCEDURE ServerSigned(cv: ARRAY OF CHAR; cvN: INTEGER; signedHash: ARRAY OF CHAR): BOOLEAN;   (* CertificateVerify *)
    VAR scheme, sl, i, k, hl, rO, rN, sO, sN, so: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := cvN >= 8;
    IF ok THEN
      scheme := ORD(cv[4]) MOD 256 * 256 + ORD(cv[5]) MOD 256; sl := ORD(cv[6]) MOD 256 * 256 + ORD(cv[7]) MOD 256;
      ok := 8 + sl <= cvN;
      FOR i := 0 TO 63 DO vb[i] := " " END;
      hb := "TLS 1.3, server CertificateVerify"; k := 64;
      i := 0; WHILE hb[i] # 0X DO vb[k] := hb[i]; INC(k); INC(i) END; vb[k] := 0X; INC(k);
      FOR i := 0 TO 31 DO vb[k + i] := signedHash[i] END; k := k + 32;
      so := CB - 1024;   (* the signature is copied into cb, at the end, for Mare1 and EcSig *)
      FOR i := 0 TO sl - 1 DO cb[so + i] := cv[8 + i] END;
      IF ok & ((scheme = 0403H) & (kind[0] = p256) OR (scheme = 0503H) & (kind[0] = p384)) THEN
        IF scheme = 0403H THEN hl := 256 ELSE hl := 384 END;
        Big4.Hash(hl, vb, 0, k, hb, 0);
        ok := EcSig(so, sl, rO, rN, sO, sN) & Big4.Ecdsa(hl, cb, kO[0], kN[0], hb, hl DIV 8, cb, rO, rN, cb, sO, sN)
      ELSIF ok & (scheme >= 0804H) & (scheme <= 0806H) & (kind[0] = rsa) THEN
        hl := 256 + (scheme - 0804H) * 128;
        Big4.Hash(hl, vb, 0, k, hb, 0);
        ok := Big4.RsaPss(cb, kO[0], kN[0], cb, eO[0], eN[0], cb, so, sl, hl, hb)
      ELSE ok := FALSE
      END
    END
    RETURN ok
  END ServerSigned;

  PROCEDURE Known(host: ARRAY OF CHAR): BOOLEAN;   (* this chain, for this host, was checked before *)
    VAR k, i: INTEGER; same: BOOLEAN;
  BEGIN
    k := 0; same := FALSE;
    WHILE ~same & (k < ckN) DO
      same := TRUE; FOR i := 0 TO 31 DO IF ckHash[k][i] # curHash[i] THEN same := FALSE END END;
      i := 0; WHILE same & (i < LEN(host)) & (host[i] # 0X) DO IF ckHost[k][i] # host[i] THEN same := FALSE END; INC(i) END;
      IF same & (ckHost[k][i] # 0X) THEN same := FALSE END;
      INC(k)
    END
    RETURN same
  END Known;

  PROCEDURE Remember(host: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO 31 DO ckHash[ckNext][i] := curHash[i] END;
    i := 0; WHILE (i < 127) & (i < LEN(host)) & (host[i] # 0X) DO ckHost[ckNext][i] := host[i]; INC(i) END; ckHost[ckNext][i] := 0X;
    ckNext := (ckNext + 1) MOD 8; IF ckN < 8 THEN INC(ckN) END
  END Remember;

  PROCEDURE ChainX(host: ARRAY OF CHAR; cert: ARRAY OF CHAR; certN: INTEGER; v12: BOOLEAN; VAR w: ARRAY OF CHAR): BOOLEAN;
    VAR p, end, ln, i, j, cur, steps: INTEGER; ok, found: BOOLEAN;   (* all but the CertificateVerify *)
  BEGIN
    why[0] := 0X; nc := 0;
    ok := (certN > 8) & (certN <= CB - 1100);
    IF ok THEN
      FOR i := 0 TO certN - 1 DO cb[i] := cert[i] END;
      p := 4; IF ~v12 THEN p := p + 1 + Byte(p) END;   (* the request context (TLS 1.3) *)
      end := p + 3 + Byte(p) * 65536 + Byte(p + 1) * 256 + Byte(p + 2); p := p + 3;
      WHILE ok & (p + 3 <= end) & (nc < MC) DO
        ln := Byte(p) * 65536 + Byte(p + 1) * 256 + Byte(p + 2);
        ok := Parse(nc, p + 3); INC(nc);
        p := p + 3 + ln; IF ~v12 THEN p := p + 2 + Byte(p) * 256 + Byte(p + 1) END   (* the entry's extensions (TLS 1.3) *)
      END;
      ok := ok & (nc > 0);
      Cipher3.Hash(cert, 0, certN, curHash, 0)
    ELSE Say("no certificate, or one too big")
    END;
    IF ok & ~ForHost(host) THEN ok := FALSE; Say("the certificate is for another name") END;
    IF ok & (now[0] # 0X) THEN
      FOR i := 0 TO nc - 1 DO IF Before(now, nb[i]) OR Before(na[i], now) THEN ok := FALSE END END;
      IF ~ok THEN Say("a certificate is out of date") END
    END;
    IF ok & Known(host) THEN   (* checked before: the signatures up to the root are the same *)
    ELSIF ok THEN   (* up the chain, to a root *)
      cur := 0; steps := 0; found := FALSE;
      WHILE ok & ~found & (steps < MC) DO
        IF ByRoot(cur) THEN found := TRUE
        ELSE
          j := 0; WHILE (j < nc) & ~((j # cur) & isCA[j] & SameName(issO[cur], issN[cur], subO[j], subN[j]) & SignedBy(cur, j)) DO INC(j) END;
          IF j < nc THEN cur := j; INC(steps) ELSE ok := FALSE END
        END
      END;
      IF ~found THEN
        ok := FALSE;
        IF steps = 0 THEN Say("the chain does not reach a root Ozana trusts")
        ELSIF steps = 1 THEN Say("the chain does not reach a root Ozana trusts (1 step up)")
        ELSE Say("the chain does not reach a root Ozana trusts (2+ steps up)")
        END
      ELSE Remember(host)
      END
    END;
    i := 0; WHILE (i < LEN(w) - 1) & (why[i] # 0X) DO w[i] := why[i]; INC(i) END; w[i] := 0X
    RETURN ok
  END ChainX;

  PROCEDURE Chain*(host: ARRAY OF CHAR; cert: ARRAY OF CHAR; certN: INTEGER; VAR w: ARRAY OF CHAR): BOOLEAN;   (* TLS 1.3 *)
  BEGIN RETURN ChainX(host, cert, certN, FALSE, w)
  END Chain;

  PROCEDURE Chain12*(host: ARRAY OF CHAR; cert: ARRAY OF CHAR; certN: INTEGER; VAR w: ARRAY OF CHAR): BOOLEAN;   (* TLS 1.2 *)
  BEGIN RETURN ChainX(host, cert, certN, TRUE, w)
  END Chain12;

  PROCEDURE Signed12*(scheme: INTEGER; data: ARRAY OF CHAR; dn: INTEGER; sig: ARRAY OF CHAR; so, sl: INTEGER): BOOLEAN;
    VAR i, hl, rO, rN, sO, sN, at: INTEGER; ok: BOOLEAN;   (* after Chain12: data[0 .. dn - 1] signed by the first certificate's key *)
  BEGIN
    ok := (nc > 0) & (sl > 0) & (sl <= 1000) & (dn <= LEN(vb));
    IF ok THEN
      FOR i := 0 TO dn - 1 DO vb[i] := data[i] END;
      at := CB - 1024; FOR i := 0 TO sl - 1 DO cb[at + i] := sig[so + i] END;
      IF (scheme = 0401H) OR (scheme = 0501H) OR (scheme = 0601H) THEN
        hl := 256 + (scheme DIV 256 - 4) * 128;
        Big4.Hash(hl, vb, 0, dn, hb, 0);
        ok := (kind[0] = rsa) & Big4.RsaPkcs1(cb, kO[0], kN[0], cb, eO[0], eN[0], cb, at, sl, hl, hb)
      ELSIF (scheme = 0403H) & (kind[0] = p256) OR (scheme = 0503H) & (kind[0] = p384) THEN
        IF scheme = 0403H THEN hl := 256 ELSE hl := 384 END;
        Big4.Hash(hl, vb, 0, dn, hb, 0);
        ok := EcSig(at, sl, rO, rN, sO, sN) & Big4.Ecdsa(hl, cb, kO[0], kN[0], hb, hl DIV 8, cb, rO, rN, cb, sO, sN)
      ELSIF (scheme >= 0804H) & (scheme <= 0806H) & (kind[0] = rsa) THEN
        hl := 256 + (scheme - 0804H) * 128;
        Big4.Hash(hl, vb, 0, dn, hb, 0);
        ok := Big4.RsaPss(cb, kO[0], kN[0], cb, eO[0], eN[0], cb, at, sl, hl, hb)
      ELSE ok := FALSE
      END
    END
    RETURN ok
  END Signed12;

  PROCEDURE Check*(host: ARRAY OF CHAR; cert: ARRAY OF CHAR; certN: INTEGER; cv: ARRAY OF CHAR; cvN: INTEGER;
      signedHash: ARRAY OF CHAR; VAR w: ARRAY OF CHAR): BOOLEAN;
    VAR ok: BOOLEAN; i: INTEGER;
  BEGIN
    ok := Chain(host, cert, certN, w);
    IF ok & ~ServerSigned(cv, cvN, signedHash) THEN
      ok := FALSE; why := "the server could not prove it owns the key";
      i := 0; WHILE (i < LEN(w) - 1) & (why[i] # 0X) DO w[i] := why[i]; INC(i) END; w[i] := 0X
    END
    RETURN ok
  END Check;

  (* ---------- the self-test: on the phone, before trusting what it says ---------- *)

  PROCEDURE Hx(h: ARRAY OF CHAR; at: INTEGER);   (* hex into vb from at (or on, when at = -1) *)
    VAR i, d1, d2: INTEGER;
  BEGIN
    IF at >= 0 THEN hxAt := at END; i := 0;
    WHILE h[i] # 0X DO
      d1 := ORD(h[i]) - ORD("0"); IF h[i] > "9" THEN d1 := ORD(h[i]) - ORD("a") + 10 END;
      d2 := ORD(h[i + 1]) - ORD("0"); IF h[i + 1] > "9" THEN d2 := ORD(h[i + 1]) - ORD("a") + 10 END;
      cb[hxAt] := CHR(d1 * 16 + d2); INC(hxAt); i := i + 2
    END
  END Hx;

  PROCEDURE SelfTest*(): INTEGER;   (* 0 = SHA-384, RSA and ECDSA P-384 give the right answers on this machine *)
    VAR m: ARRAY 40 OF CHAR; h: ARRAY 64 OF CHAR; e: ARRAY 4 OF CHAR; r, i: INTEGER;
  BEGIN
    m := "Ozana, a fairy of her own"; r := 0;
    Big4.Hash(384, m, 0, 25, h, 0);
    Hx("ccc5dfed488b78439933b551ad861a4f04a68bf8600b8f5d5917d1019e4d75b78ef64a8bd399af79ad21bfb246e32d45", 0);
    FOR i := 0 TO 47 DO IF h[i] # cb[i] THEN r := 6 END END;
    IF r = 0 THEN
    Hx("d5239b6bbda082c155ed42ad95b750db135ff22a47dda986d6259ee096e1c621af15a29256c9c536dc11b4026a1eca1f", 0);
    Hx("c6283ed46e85583576244b65e899fd67019b2a531a70793f5b902b5134fe7a57dd6c7742cd906224464cbf0ae0df5044", -1);
    Hx("531936bba49734edd3b20c4ccb6601c625a90ff7088aa91df95c825e63ae23d7", -1);
    Hx("8dabbebee499faceb164c5a3ac223a3e5d1eeda7b06974c6f06dc7dbad480231ade38c095716aa1cc61e3c6b7ee067d7", 128);
    Hx("5ed701c246dc7a2ac633be33300cd8f9304845df2dccc30f45627336fa6176772818f4e3228beae65c05aa6abbe9ccaa", -1);
    Hx("f4a0ce5a53e06f402f73794e84a6691d1141eb9606a77d9fd5db1f9618436afe", -1);
      e[0] := 1X; e[1] := 0X; e[2] := 1X; Big4.Hash(256, m, 0, 25, h, 0);
      IF ~Big4.RsaPkcs1(cb, 0, 128, e, 0, 3, cb, 128, 128, 256, h) THEN r := 7 END
    END;
    IF r = 0 THEN
    Hx("042e4eba28d3da736e3c42cb970f496e182f05c047788bb7a06919f67ad9214cba89d51c80d58a21ef939dc6ad1bc322", 0);
    Hx("a4524a3be5339a8d04108af8f824c147724c51d699b471a5219d2b5b57b8c286bc178c4163607d6017687d7c1798008e", -1);
    Hx("87", -1);
    Hx("b0b5d2574bb495ed8909157fcc66fa870f90de364473d807278dce04c7323906829e76cec9310c24d5e984965160189a", 100);
    Hx("79c6983d3261158d5ae03ab0aaccae6dd88d80b12c5c7d28e50c89a415be871540d4f4aa25224544e257d0b9d3afe215", 150);
      Big4.Hash(384, m, 0, 25, h, 0);
      IF ~Big4.Ecdsa(384, cb, 0, 97, h, 48, cb, 100, 48, cb, 150, 48) THEN r := 8 END
    END
    RETURN r
  END SelfTest;

BEGIN
  now[0] := 0X; nc := 0; ckN := 0; ckNext := 0
END Cert4.
