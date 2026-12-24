MODULE Tls8;  (* Toor7-98 (24 Dec 2026): in TLS 1.3 too the server may want a key on P-256 or P-384: it says so with a HelloRetryRequest
     (RFC 8446, 4.1.4) and the hello goes once more, with that key and with its cookie.
   TLS 8 (1 Dec 2026, Ozana Solo 7): in TLS 1.2 the server's key may also be on P-384 (Mare3.Ecdh384:
     Pion's sepiasearch.org). When the key is of another kind still, the message says its number.
   TLS 7: TLS 7 (1 Dec 2026, Ozana Solo 3): in TLS 1.2 the server may give its key on P-256 (secp256r1) instead
     of x25519 (Pion's sepiasearch.org did): Mare3.Ecdh256, the server's point checked on the curve. On Cert 3.
   TLS 6: TLS 6 (1 Dec 2026, Ozana Solo 2): TLS 1.2 too, and quicker. Pion: "yes, and try to make it faster".
     - TLS 1.2 (RFC 5246) when the server knows no 1.3: ECDHE with x25519, and TLS_ECDHE_{ECDSA,RSA}_WITH_
       CHACHA20_POLY1305_SHA256 (CCA9, CCA8) or _AES_128_GCM_SHA256 (C02B, C02F). The server's key is signed by its
       certificate (Cert4.Signed12), extended master secret when the server wants it (RFC 7627), the downgrade sentinel
       of RFC 8446 is checked. No renegotiation (the server's HelloRequest is not answered).
     - The ClientHello leaves as soon as the window has given the random bytes, while TCP is still connecting: it waits
       in the window and goes out with the connection (one round trip less of waiting for the window).
     - Version() says 12 or 13.
   TLS 5: TLS 5 (1 Dec 2026): two ciphers now. Pion: "1 2 3 in order" -> 1. Ozana offers
     TLS_CHACHA20_POLY1305_SHA256 first and TLS_AES_128_GCM_SHA256 second (Aes1), so the sites that know only AES come
     over her own HTTPS too. Suite() says which one the server took.
   TLS 4 (1 Dec 2026): Tls 3 on Tcp 3 (the slots come free again).
   TLS 3 (1 Dec 2026): the server must prove who it is (step 4). Before the handshake ends, Cert4 checks the
     server's certificates up to a root Ozana trusts, the name, the dates, and its CertificateVerify; if anything is not
     right the connection fails with "certificate: WHY", and no byte of the page is read. Checked(t) is now TRUE once it
     is through. Ed25519 is no longer offered (Mare1 does not know it).
   TLS 2 (1 Dec 2026): Tls 1 without RECORDs, for OLL on the phone (see Cifru 2): one connection, kept in
     plain variables; the transcript is Cifru 2's SHA-256 context 9.
   TLS 1 (1 Dec 2026): HTTPS done by Ozana herself. Step 3 of the plan: TLS 1.3 (RFC 8446) over Tcp3.
     Pion: "can we make the browser Ozana a real browser? that is, able to reach https by itself".
     The window only carries bytes (Tcp3); the keys, the handshake and the encryption are here, in Oberon (Cifru1):
     TLS 1.3 with TLS_CHACHA20_POLY1305_SHA256 and the key exchange x25519.

   THE CERTIFICATE IS NOT CHECKED YET (that is step 4): the bytes are encrypted, but Ozana cannot yet be sure who is
   at the other end. Certs(t) keeps the server's certificates and CertificateVerify for step 4; Checked(t) is FALSE.

   Use (like Tcp3; Poll in every frame):
     t := Open("lite.cnn.com", 443); ... State(t) = Ready -> Send(t, request, n); Get(t) / Avail(t); Close(t).
     Data given to Send before Ready waits and goes out as soon as the handshake ends.
   Pion & Claude, 1.12.2026 *)

  IMPORT Tcp3, Cipher3, Clock, Cert4, Aes1, Big4;

  CONST
    NT* = 1;   (* TLS connections at once *)
    TR = 9;   (* the SHA-256 context of the transcript (Cifru2) *)
    Free* = 0; Handshake* = 1; Ready* = 2; Closed* = 3; Failed* = 4;
    RMAX = 16384 + 256 + 5;   (* the biggest record *)
    HMAX = 65536;   (* handshake messages waiting to be read (the certificates are the big ones) *)
    OMAX = 131072;   (* bytes of the page decrypted and not yet read *)
    QMAX = 16384;   (* bytes to send, waiting for the end of the handshake *)
    CMAX = 32768;   (* the certificates kept for step 4 *)

    (* what the client waits for *)
    wSH = 1; wEE = 2; wCert = 3; wCV = 4; wFin = 5; wApp = 6;
    w2Cert = 11; w2Ske = 12; w2Done = 13; w2Ccs = 14; w2Fin = 15;   (* TLS 1.2 *)


  VAR
    (* the one connection (Tls 2 keeps one; Http2 needs no more): plain variables, no RECORD *)
    gSt, gTc, gWait, gSuite: INTEGER;
    gHost: ARRAY 256 OF CHAR;
    gErr: ARRAY 120 OF CHAR;
    gPriv, gPub, gPriv256: ARRAY 32 OF CHAR;   (* x25519; the secret for P-256 (TLS 1.2) *)
    gPriv384: ARRAY 48 OF CHAR;   (* for P-384 (TLS 1.2) *)
    gHsSec, gCHs, gSHs, gCAp, gSAp: ARRAY 32 OF CHAR;
    gRKey, gWKey: ARRAY 32 OF CHAR; gRIv, gWIv: ARRAY 12 OF CHAR; gRSeq, gWSeq: INTEGER;
    gREnc, gSentHello, gCertReq: BOOLEAN;
    gRec: ARRAY RMAX OF CHAR; gRecN: INTEGER;   (* the record coming *)
    gHs: ARRAY HMAX OF CHAR; gHsN: INTEGER;   (* handshake bytes not yet made into messages *)
    gOut: ARRAY OMAX OF CHAR; gOHead, gOCnt: INTEGER;
    gQ: ARRAY QMAX OF CHAR; gQN: INTEGER;
    gCert: ARRAY CMAX OF CHAR; gCertN: INTEGER;   (* the Certificate message, whole *)
    gCv: ARRAY 1024 OF CHAR; gCvN: INTEGER;   (* the CertificateVerify message, whole *)
    gCvHash: ARRAY 32 OF CHAR;   (* the transcript hash the CertificateVerify signs *)
    gPeerClosed, gChecked: BOOLEAN;
    g12, gEms: BOOLEAN;   (* TLS 1.2; extended master secret *)
    gCRnd, gSRnd: ARRAY 32 OF CHAR;   (* the two randoms *)
    gMaster: ARRAY 48 OF CHAR;
    gSke: ARRAY 1100 OF CHAR; gSkeN: INTEGER;   (* the ServerKeyExchange, whole *)
    buf: ARRAY RMAX + 64 OF CHAR;   (* a record being made *)
    zeros, emptyHash: ARRAY 32 OF CHAR;
    stir: INTEGER;
    gSid: ARRAY 32 OF CHAR;   (* the session id of the hello: the same in the second one *)
    gGroup: INTEGER;   (* the key we give: 001DH x25519, 0017H P-256, 0018H P-384 *)
    gAgain: BOOLEAN;   (* the server asked for the hello once more *)
    gCookie: ARRAY 700 OF CHAR; gCookieN: INTEGER;   (* what it wants back with it *)
    gPubEc: ARRAY 97 OF CHAR;   (* the key on P-256 or P-384 *)
    hm: ARRAY 1600 OF CHAR; hn: INTEGER;   (* the ClientHello being made *)
    msg: ARRAY HMAX OF CHAR;   (* one handshake message *)

  (* ---------- little helpers ---------- *)

  PROCEDURE Copy(VAR d: ARRAY OF CHAR; src: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(d) - 1) & (i < LEN(src)) & (src[i] # 0X) DO d[i] := src[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Len(VAR a: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (a[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE B(VAR a: ARRAY OF CHAR; i: INTEGER): INTEGER;
  BEGIN RETURN ORD(a[i]) MOD 256
  END B;

  PROCEDURE Fail(t: INTEGER; msg: ARRAY OF CHAR);
  BEGIN
    IF gSt # Failed THEN Copy(gErr, msg); gSt := Failed; Tcp3.Close(gTc) END
  END Fail;

  PROCEDURE Label(secret: ARRAY OF CHAR; label: ARRAY OF CHAR; ctx: ARRAY OF CHAR; ctxN, n: INTEGER; VAR out: ARRAY OF CHAR);
    VAR info: ARRAY 120 OF CHAR; i, k, ln: INTEGER;   (* HKDF-Expand-Label (RFC 8446, 7.1) *)
  BEGIN
    ln := 0; WHILE (ln < LEN(label)) & (label[ln] # 0X) DO INC(ln) END;
    info[0] := CHR(n DIV 256); info[1] := CHR(n MOD 256); info[2] := CHR(6 + ln);
    info[3] := "t"; info[4] := "l"; info[5] := "s"; info[6] := "1"; info[7] := "3"; info[8] := " ";
    k := 9; FOR i := 0 TO ln - 1 DO info[k] := label[i]; INC(k) END;
    info[k] := CHR(ctxN); INC(k); FOR i := 0 TO ctxN - 1 DO info[k] := ctx[i]; INC(k) END;
    Cipher3.HkdfExpand(secret, info, 0, k, out, n)
  END Label;

  PROCEDURE Keys(secret: ARRAY OF CHAR; VAR key: ARRAY OF CHAR; VAR iv: ARRAY OF CHAR);
  BEGIN
    IF gSuite = 1301H THEN Label(secret, "key", zeros, 0, 16, key) ELSE Label(secret, "key", zeros, 0, 32, key) END;
    Label(secret, "iv", zeros, 0, 12, iv)
  END Keys;

  PROCEDURE Nonce(iv: ARRAY OF CHAR; seq: INTEGER; VAR n: ARRAY OF CHAR);   (* iv XOR the sequence number *)
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO 11 DO n[i] := iv[i] END;
    i := 11; WHILE seq > 0 DO n[i] := CHR(Cipher3.X8(ORD(n[i]) MOD 256, seq MOD 256)); seq := seq DIV 256; DEC(i) END
  END Nonce;

  (* ---------- sending ---------- *)

  PROCEDURE SendPlain(t, type: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER);   (* a record not encrypted *)
    VAR i: INTEGER;
  BEGIN
    buf[0] := CHR(type); buf[1] := 3X; IF (type = 22) & ~gSentHello THEN buf[2] := 1X ELSE buf[2] := 3X END;   (* 3.1 only for the ClientHello *)
    buf[3] := CHR(n DIV 256); buf[4] := CHR(n MOD 256);
    FOR i := 0 TO n - 1 DO buf[5 + i] := d[off + i] END;
    Tcp3.Send(gTc, buf, 5 + n)
  END SendPlain;

  PROCEDURE SendSealed12(t, type: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER);   (* TLS 1.2, n <= 16384 *)
    VAR i, m, x: INTEGER; nonce: ARRAY 12 OF CHAR; aad: ARRAY 13 OF CHAR;
  BEGIN
    FOR i := 0 TO 7 DO aad[i] := 0X END; x := gWSeq; i := 7; WHILE x > 0 DO aad[i] := CHR(x MOD 256); x := x DIV 256; DEC(i) END;
    aad[8] := CHR(type); aad[9] := 3X; aad[10] := 3X; aad[11] := CHR(n DIV 256); aad[12] := CHR(n MOD 256);
    IF (gSuite = 0C02BH) OR (gSuite = 0C02FH) THEN   (* AES-GCM: 4 bytes of the key block, 8 sent (the sequence) *)
      FOR i := 0 TO 3 DO nonce[i] := gWIv[i] END; FOR i := 0 TO 7 DO nonce[4 + i] := aad[i]; buf[5 + i] := aad[i] END;
      FOR i := 0 TO n - 1 DO buf[13 + i] := d[off + i] END;
      Aes1.Seal(gWKey, nonce, aad, 0, 13, buf, 13, n); m := 8 + n + 16
    ELSE
      Nonce(gWIv, gWSeq, nonce);
      FOR i := 0 TO n - 1 DO buf[5 + i] := d[off + i] END;
      Cipher3.Seal(gWKey, nonce, aad, 0, 13, buf, 5, n); m := n + 16
    END;
    INC(gWSeq);
    buf[0] := CHR(type); buf[1] := 3X; buf[2] := 3X; buf[3] := CHR(m DIV 256); buf[4] := CHR(m MOD 256);
    Tcp3.Send(gTc, buf, 5 + m)
  END SendSealed12;

  PROCEDURE SendSealed(t, type: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER);   (* n <= 16384 *)
    VAR i, m: INTEGER; nonce: ARRAY 12 OF CHAR; hdr: ARRAY 5 OF CHAR;
  BEGIN
    IF g12 THEN SendSealed12(t, type, d, off, n) ELSE
    m := n + 1 + 16;
    hdr[0] := 17X; hdr[1] := 3X; hdr[2] := 3X; hdr[3] := CHR(m DIV 256); hdr[4] := CHR(m MOD 256);
    FOR i := 0 TO 4 DO buf[i] := hdr[i] END;
    FOR i := 0 TO n - 1 DO buf[5 + i] := d[off + i] END; buf[5 + n] := CHR(type);
    Nonce(gWIv, gWSeq, nonce); INC(gWSeq);
    IF gSuite = 1301H THEN Aes1.Seal(gWKey, nonce, hdr, 0, 5, buf, 5, n + 1) ELSE Cipher3.Seal(gWKey, nonce, hdr, 0, 5, buf, 5, n + 1) END;
    Tcp3.Send(gTc, buf, 5 + m)
    END
  END SendSealed;

  PROCEDURE SendData(t: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER);
    VAR k: INTEGER;
  BEGIN
    WHILE n > 0 DO IF n > 16384 THEN k := 16384 ELSE k := n END; SendSealed(t, 23, d, off, k); off := off + k; n := n - k END
  END SendData;

  PROCEDURE P(v: INTEGER); BEGIN hm[hn] := CHR(v MOD 256); INC(hn) END P;
  PROCEDURE P2(v: INTEGER); BEGIN P(v DIV 256); P(v) END P2;
  PROCEDURE Fix2(at, v: INTEGER); BEGIN hm[at] := CHR(v DIV 256 MOD 256); hm[at + 1] := CHR(v MOD 256) END Fix2;

  PROCEDURE Build;   (* the ClientHello, in hm: the first one, and the one asked for again (another key, the cookie; all the rest the same) *)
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

  (* ---------- the handshake from the server ---------- *)

  PROCEDURE Aes(): BOOLEAN;   (* the cipher is AES-128-GCM (TLS 1.3 or 1.2) *)
  BEGIN RETURN (gSuite = 1301H) OR (gSuite = 0C02BH) OR (gSuite = 0C02FH)
  END Aes;

  PROCEDURE Prf(secret: ARRAY OF CHAR; sn: INTEGER; label: ARRAY OF CHAR; seed: ARRAY OF CHAR; seedN: INTEGER;
      VAR out: ARRAY OF CHAR; outN: INTEGER);   (* the PRF of TLS 1.2 with SHA-256 (RFC 5246, 5) *)
    VAR ls: ARRAY 200 OF CHAR; a, blk: ARRAY 32 OF CHAR; tmp: ARRAY 240 OF CHAR; ln, i, k, done: INTEGER;
  BEGIN
    ln := 0; WHILE (ln < LEN(label)) & (label[ln] # 0X) DO ls[ln] := label[ln]; INC(ln) END;
    FOR i := 0 TO seedN - 1 DO ls[ln + i] := seed[i] END; ln := ln + seedN;
    Cipher3.Hmac(secret, 0, sn, ls, 0, ln, a, 0);   (* A(1) *)
    done := 0;
    WHILE done < outN DO
      FOR i := 0 TO 31 DO tmp[i] := a[i] END; FOR i := 0 TO ln - 1 DO tmp[32 + i] := ls[i] END;
      Cipher3.Hmac(secret, 0, sn, tmp, 0, 32 + ln, blk, 0);
      k := 0; WHILE (k < 32) & (done < outN) DO out[done] := blk[k]; INC(done); INC(k) END;
      FOR i := 0 TO 31 DO tmp[i] := a[i] END;
      Cipher3.Hmac(secret, 0, sn, tmp, 0, 32, a, 0)   (* A(i + 1) *)
    END
  END Prf;

  PROCEDURE Retry(t: INTEGER; VAR h: ARRAY OF CHAR; n: INTEGER);   (* HelloRetryRequest: h[0 .. n - 1] is the whole message (RFC 8446, 4.1.4) *)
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
      FOR i := 0 TO 31 DO gSRnd[i] := h[p + i] END;
      down := (B(h, p + 24) = 44H) & (B(h, p + 25) = 4FH) & (B(h, p + 26) = 57H) & (B(h, p + 27) = 4EH)
        & (B(h, p + 28) = 47H) & (B(h, p + 29) = 52H) & (B(h, p + 30) = 44H) & (B(h, p + 31) <= 1);
      p := p + 32; sidN := B(h, p); p := p + 1 + sidN;
      gSuite := B(h, p) * 256 + B(h, p + 1);
      p := p + 3;   (* suite, compression *)
      ver := 0; grp := 0; kp := 0; kl := 0; gEms := FALSE;
      IF p + 2 <= n THEN
        end := p + 2 + B(h, p) * 256 + B(h, p + 1); p := p + 2;
        WHILE p + 4 <= end DO
          et := B(h, p) * 256 + B(h, p + 1); el := B(h, p + 2) * 256 + B(h, p + 3); p := p + 4;
          IF et = 002BH THEN ver := B(h, p) * 256 + B(h, p + 1)
          ELSIF et = 0017H THEN gEms := TRUE
          ELSIF (et = 0033H) & (el >= 36) THEN
            grp := B(h, p) * 256 + B(h, p + 1); kl := B(h, p + 2) * 256 + B(h, p + 3); kp := p + 4; IF kp + kl > n THEN grp := 0 END
          END;
          p := p + el
        END
      END;
      IF (ver = 0) & (legacy = 0303H) THEN   (* TLS 1.2 *)
        IF (gSuite # 0CCA9H) & (gSuite # 0CCA8H) & (gSuite # 0C02BH) & (gSuite # 0C02FH) THEN Fail(t, "the server chose another cipher")
        ELSIF down THEN Fail(t, "someone on the way pushed the talk down to TLS 1.2 (downgrade)")
        ELSE g12 := TRUE; Cipher3.ShaData(TR, h, 0, n); gWait := w2Cert
        END
      ELSIF ver # 0304H THEN Fail(t, "the server speaks neither TLS 1.3 nor 1.2")
      ELSIF (gSuite # 1303H) & (gSuite # 1301H) THEN Fail(t, "the server chose another cipher")
      ELSIF (grp # gGroup) OR (grp = 001DH) & (kl # 32) THEN Fail(t, "the server gave a key of another kind than ours")
      ELSE
        sl := 32;   (* the length of the shared secret *)
        IF grp = 001DH THEN
          FOR i := 0 TO 31 DO key[i] := h[kp + i] END; Cipher3.X25519(gPriv, key, shared);
          nz := 0; FOR i := 0 TO 31 DO nz := nz + B(shared, i) END; ok := nz # 0
        ELSIF grp = 0017H THEN ok := Big4.Ecdh256(gPriv256, h, kp, kl, pub, shared)
        ELSE sl := 48; ok := Big4.Ecdh384(gPriv384, h, kp, kl, pub, shared)
        END;
        IF ~ok THEN Fail(t, "the server's key is not a real key")
        ELSE
          Cipher3.ShaData(TR, h, 0, n);
          (* the key schedule (RFC 8446, 7.1) *)
          Cipher3.HkdfExtract(zeros, 0, 32, zeros, 0, 32, tmp);   (* early secret *)
          Label(tmp, "derived", emptyHash, 32, 32, tmp);
          Cipher3.HkdfExtract(tmp, 0, 32, shared, 0, sl, gHsSec);
          Cipher3.ShaDone(TR, th, 0);
          Label(gHsSec, "c hs traffic", th, 32, 32, gCHs);
          Label(gHsSec, "s hs traffic", th, 32, 32, gSHs);
          Keys(gSHs, gRKey, gRIv); gRSeq := 0; gREnc := TRUE;
          Keys(gCHs, gWKey, gWIv); gWSeq := 0;
          gWait := wEE
        END
      END
    END
  END ServerHello;

  PROCEDURE Done12(t: INTEGER);   (* TLS 1.2: ServerHelloDone came: check, then our key, ChangeCipherSpec, Finished *)
    VAR why: ARRAY 120 OF CHAR; e: ARRAY 140 OF CHAR; data: ARRAY 180 OF CHAR; key, th: ARRAY 32 OF CHAR; shared: ARRAY 48 OF CHAR;
      m: ARRAY 120 OF CHAR; seed: ARRAY 64 OF CHAR; kb: ARRAY 88 OF CHAR; vd: ARRAY 12 OF CHAR; pub: ARRAY 97 OF CHAR; sl2: INTEGER;
      i, p, scheme, sl, nz, curve, kl, pl, ml: INTEGER; ccs: ARRAY 1 OF CHAR; ok: BOOLEAN;
  BEGIN
    p := 4; curve := 0; kl := 0;
    IF (gSkeN >= 8) & (B(gSke, p) = 3) THEN curve := B(gSke, p + 1) * 256 + B(gSke, p + 2); kl := B(gSke, p + 3) END;
    IF ~((curve = 001DH) & (kl = 32) OR (curve = 0017H) & (kl = 65) OR (curve = 0018H) & (kl = 97)) OR (gSkeN < 8 + kl + 4) THEN
      e := "the server wants another key (not x25519, P-256 or P-384), not known yet: 0000";
      i := 0; WHILE e[i] # 0X DO INC(i) END; sl2 := curve;
      WHILE sl2 > 0 DO DEC(i); nz := sl2 MOD 16; IF nz < 10 THEN e[i] := CHR(ORD("0") + nz) ELSE e[i] := CHR(ORD("A") + nz - 10) END; sl2 := sl2 DIV 16 END;
      Fail(t, e)
    ELSE
      pl := 4 + kl;   (* the server's ECDH params *)
      FOR i := 0 TO 31 DO data[i] := gCRnd[i]; data[32 + i] := gSRnd[i] END;
      FOR i := 0 TO pl - 1 DO data[64 + i] := gSke[p + i] END;
      p := p + pl; scheme := B(gSke, p) * 256 + B(gSke, p + 1); sl := B(gSke, p + 2) * 256 + B(gSke, p + 3);
      IF ~Cert4.Chain12(gHost, gCert, gCertN, why) THEN
        e := "certificate: "; i := 0; WHILE e[i] # 0X DO INC(i) END;
        nz := 0; WHILE (why[nz] # 0X) & (i < LEN(e) - 1) DO e[i] := why[nz]; INC(i); INC(nz) END; e[i] := 0X;
        Fail(t, e)
      ELSIF (p + 4 + sl > gSkeN) OR ~Cert4.Signed12(scheme, data, 64 + pl, gSke, p + 4, sl) THEN
        Fail(t, "certificate: the server could not prove it owns the key")
      ELSE
        gChecked := TRUE;
        IF curve = 001DH THEN
          FOR i := 0 TO 31 DO key[i] := gSke[8 + i] END;
          Cipher3.X25519(gPriv, key, shared);
          nz := 0; FOR i := 0 TO 31 DO nz := nz + B(shared, i) END; ok := nz # 0
        ELSIF curve = 0017H THEN ok := Big4.Ecdh256(gPriv256, gSke, 8, 65, pub, shared)
        ELSE ok := Big4.Ecdh384(gPriv384, gSke, 8, 97, pub, shared)
        END;
        IF ~ok THEN Fail(t, "the server's key is not a real key")
        ELSE
          IF gCertReq THEN   (* asked for a certificate: an empty one *)
            m[0] := 0BX; m[1] := 0X; m[2] := 0X; m[3] := 3X; m[4] := 0X; m[5] := 0X; m[6] := 0X;
            Cipher3.ShaData(TR, m, 0, 7); SendPlain(t, 22, m, 0, 7)
          END;
          IF curve = 001DH THEN m[3] := CHR(33); m[4] := CHR(32); FOR i := 0 TO 31 DO m[5 + i] := gPub[i] END; ml := 37
          ELSIF curve = 0017H THEN m[3] := CHR(66); m[4] := CHR(65); FOR i := 0 TO 64 DO m[5 + i] := pub[i] END; ml := 70
          ELSE m[3] := CHR(98); m[4] := CHR(97); FOR i := 0 TO 96 DO m[5 + i] := pub[i] END; ml := 102
          END;
          m[0] := 10X; m[1] := 0X; m[2] := 0X;
          Cipher3.ShaData(TR, m, 0, ml); SendPlain(t, 22, m, 0, ml);   (* ClientKeyExchange *)
          IF curve = 0018H THEN kl := 48 ELSE kl := 32 END;   (* the length of the shared secret *)
          IF gEms THEN Cipher3.ShaDone(TR, th, 0); Prf(shared, kl, "extended master secret", th, 32, gMaster, 48)
          ELSE FOR i := 0 TO 31 DO seed[i] := gCRnd[i]; seed[32 + i] := gSRnd[i] END; Prf(shared, kl, "master secret", seed, 64, gMaster, 48)
          END;
          FOR i := 0 TO 31 DO seed[i] := gSRnd[i]; seed[32 + i] := gCRnd[i] END;
          IF Aes() THEN
            Prf(gMaster, 48, "key expansion", seed, 64, kb, 40);
            FOR i := 0 TO 15 DO gWKey[i] := kb[i]; gRKey[i] := kb[16 + i] END;
            FOR i := 0 TO 3 DO gWIv[i] := kb[32 + i]; gRIv[i] := kb[36 + i] END
          ELSE
            Prf(gMaster, 48, "key expansion", seed, 64, kb, 88);
            FOR i := 0 TO 31 DO gWKey[i] := kb[i]; gRKey[i] := kb[32 + i] END;
            FOR i := 0 TO 11 DO gWIv[i] := kb[64 + i]; gRIv[i] := kb[76 + i] END
          END;
          ccs[0] := 1X; SendPlain(t, 20, ccs, 0, 1); gWSeq := 0;
          Cipher3.ShaDone(TR, th, 0); Prf(gMaster, 48, "client finished", th, 32, vd, 12);
          m[0] := 14X; m[1] := 0X; m[2] := 0X; m[3] := CHR(12); FOR i := 0 TO 11 DO m[4 + i] := vd[i] END;
          Cipher3.ShaData(TR, m, 0, 16); SendSealed(t, 22, m, 0, 16);
          gWait := w2Ccs
        END
      END
    END
  END Done12;

  PROCEDURE Finished12(t: INTEGER; VAR h: ARRAY OF CHAR; n: INTEGER);
    VAR th: ARRAY 32 OF CHAR; vd: ARRAY 12 OF CHAR; i, diff: INTEGER;
  BEGIN
    Cipher3.ShaDone(TR, th, 0); Prf(gMaster, 48, "server finished", th, 32, vd, 12);
    diff := 0; IF n # 16 THEN diff := 1 END;
    FOR i := 0 TO 11 DO IF B(h, 4 + i) # B(vd, i) THEN diff := 1 END END;
    IF diff # 0 THEN Fail(t, "the server's Finished is wrong")
    ELSE
      gWait := wApp; gSt := Ready;
      IF gQN > 0 THEN SendData(t, gQ, 0, gQN); gQN := 0 END
    END
  END Finished12;

  PROCEDURE Finished(t: INTEGER; VAR h: ARRAY OF CHAR; n: INTEGER);
    VAR fk, want, th, tmp, master: ARRAY 32 OF CHAR; m: ARRAY 40 OF CHAR; i, diff: INTEGER; ccs: ARRAY 1 OF CHAR;
      why: ARRAY 120 OF CHAR; e: ARRAY 140 OF CHAR;
  BEGIN
    Cipher3.ShaDone(TR, th, 0);
    Label(gSHs, "finished", zeros, 0, 32, fk); Cipher3.Hmac(fk, 0, 32, th, 0, 32, want, 0);
    diff := 0; IF n # 36 THEN diff := 1 END;
    FOR i := 0 TO 31 DO IF B(h, 4 + i) # B(want, i) THEN diff := 1 END END;
    IF diff # 0 THEN Fail(t, "the server's Finished is wrong")
    ELSIF ~Cert4.Check(gHost, gCert, gCertN, gCv, gCvN, gCvHash, why) THEN
      e := "certificate: "; i := 0; WHILE (e[i] # 0X) DO INC(i) END;
      diff := 0; WHILE (why[diff] # 0X) & (i < LEN(e) - 1) DO e[i] := why[diff]; INC(i); INC(diff) END; e[i] := 0X;
      Fail(t, e)
    ELSE
      gChecked := TRUE;
    Cipher3.ShaData(TR, h, 0, n); Cipher3.ShaDone(TR, th, 0);   (* up to the server's Finished *)
    Label(gHsSec, "derived", emptyHash, 32, 32, tmp);
    Cipher3.HkdfExtract(tmp, 0, 32, zeros, 0, 32, master);
    Label(master, "c ap traffic", th, 32, 32, gCAp);
    Label(master, "s ap traffic", th, 32, 32, gSAp);
    ccs[0] := 1X; SendPlain(t, 20, ccs, 0, 1);   (* ChangeCipherSpec, for the boxes on the way *)
    IF gCertReq THEN   (* asked for a certificate: an empty one *)
      m[0] := 0BX; m[1] := 0X; m[2] := 0X; m[3] := 4X; m[4] := 0X; m[5] := 0X; m[6] := 0X; m[7] := 0X;
      Cipher3.ShaData(TR, m, 0, 8); SendSealed(t, 22, m, 0, 8)
    END;
    Cipher3.ShaDone(TR, th, 0);
    Label(gCHs, "finished", zeros, 0, 32, fk);
    m[0] := 14X; m[1] := 0X; m[2] := 0X; m[3] := 20X; Cipher3.Hmac(fk, 0, 32, th, 0, 32, m, 4);
    SendSealed(t, 22, m, 0, 36);
    Keys(gCAp, gWKey, gWIv); gWSeq := 0;
    Keys(gSAp, gRKey, gRIv); gRSeq := 0;
    gWait := wApp; gSt := Ready;
    IF gQN > 0 THEN SendData(t, gQ, 0, gQN); gQN := 0 END
    END
  END Finished;

  PROCEDURE Message(t, type: INTEGER; VAR h: ARRAY OF CHAR; n: INTEGER);   (* one handshake message, header included *)
    VAR i: INTEGER; ku: ARRAY 5 OF CHAR;
  BEGIN
    IF (gWait = wSH) & (type = 2) THEN ServerHello(t, h, n)
    ELSIF (gWait = w2Cert) & (type = 11) THEN
      Cipher3.ShaData(TR, h, 0, n);
      IF n <= CMAX THEN FOR i := 0 TO n - 1 DO gCert[i] := h[i] END; gCertN := n ELSE gCertN := 0 END;
      gWait := w2Ske
    ELSIF (gWait = w2Ske) & (type = 12) THEN
      Cipher3.ShaData(TR, h, 0, n);
      IF n <= LEN(gSke) THEN FOR i := 0 TO n - 1 DO gSke[i] := h[i] END; gSkeN := n ELSE gSkeN := 0 END;
      gWait := w2Done
    ELSIF (gWait = w2Done) & (type = 13) THEN Cipher3.ShaData(TR, h, 0, n); gCertReq := TRUE
    ELSIF (gWait = w2Done) & (type = 14) THEN Cipher3.ShaData(TR, h, 0, n); Done12(t)
    ELSIF (gWait = w2Fin) & (type = 20) THEN Finished12(t, h, n)
    ELSIF (gWait = wApp) & g12 & (type = 0) THEN   (* HelloRequest: no renegotiation, it is let pass *)
    ELSIF (gWait = wEE) & (type = 8) THEN Cipher3.ShaData(TR, h, 0, n); gWait := wCert
    ELSIF (gWait = wCert) & (type = 13) THEN Cipher3.ShaData(TR, h, 0, n); gCertReq := TRUE
    ELSIF (gWait = wCert) & (type = 11) THEN
      Cipher3.ShaData(TR, h, 0, n);
      IF n <= CMAX THEN FOR i := 0 TO n - 1 DO gCert[i] := h[i] END; gCertN := n ELSE gCertN := 0 END;
      gWait := wCV
    ELSIF (gWait = wCV) & (type = 15) THEN
      Cipher3.ShaDone(TR, gCvHash, 0);
      IF n <= LEN(gCv) THEN FOR i := 0 TO n - 1 DO gCv[i] := h[i] END; gCvN := n END;
      Cipher3.ShaData(TR, h, 0, n); gWait := wFin
    ELSIF (gWait = wFin) & (type = 20) THEN Finished(t, h, n)
    ELSIF (gWait = wApp) & (type = 4) THEN   (* NewSessionTicket: not used *)
    ELSIF (gWait = wApp) & (type = 24) THEN   (* KeyUpdate: the server's next key *)
      Label(gSAp, "traffic upd", zeros, 0, 32, gSAp); Keys(gSAp, gRKey, gRIv); gRSeq := 0;
      IF B(h, 4) = 1 THEN   (* it wants ours changed too *)
        ku[0] := 18X; ku[1] := 0X; ku[2] := 0X; ku[3] := 1X; ku[4] := 0X; SendSealed(t, 22, ku, 0, 5);
        Label(gCAp, "traffic upd", zeros, 0, 32, gCAp); Keys(gCAp, gWKey, gWIv); gWSeq := 0
      END
    ELSE Fail(t, "a handshake message not expected")
    END
  END Message;

  PROCEDURE Handshakes(t: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER);   (* bytes of type 22 *)
    VAR i, ml, k: INTEGER; more: BOOLEAN;
  BEGIN
    IF gHsN + n > HMAX THEN Fail(t, "a handshake message too big")
    ELSE
      FOR i := 0 TO n - 1 DO gHs[gHsN + i] := d[off + i] END; gHsN := gHsN + n;
      more := TRUE;
      WHILE more & ((gSt = Handshake) OR (gSt = Ready)) & (gHsN >= 4) DO
        ml := 4 + B(gHs, 1) * 65536 + B(gHs, 2) * 256 + B(gHs, 3);
        IF ml > HMAX THEN Fail(t, "a handshake message too big")
        ELSIF gHsN < ml THEN more := FALSE
        ELSE
          FOR i := 0 TO ml - 1 DO msg[i] := gHs[i] END;
          k := gHsN - ml; FOR i := 0 TO k - 1 DO gHs[i] := gHs[ml + i] END; gHsN := k;
          Message(t, B(msg, 0), msg, ml)
        END
      END
    END
  END Handshakes;

  PROCEDURE Alert(t: INTEGER; desc: INTEGER);
    VAR e: ARRAY 60 OF CHAR;
  BEGIN
    IF desc = 0 THEN gPeerClosed := TRUE   (* close_notify *)
    ELSE
      e := "the server stopped the talk: alert 000";
      e[35] := CHR(ORD("0") + desc DIV 100); e[36] := CHR(ORD("0") + desc DIV 10 MOD 10); e[37] := CHR(ORD("0") + desc MOD 10);
      Fail(t, e)
    END
  END Alert;

  PROCEDURE Record12(t: INTEGER);   (* TLS 1.2: an encrypted record in gRec *)
    VAR type, n, pl, i, k, x: INTEGER; nonce: ARRAY 12 OF CHAR; aad: ARRAY 13 OF CHAR; ok: BOOLEAN;
  BEGIN
    type := B(gRec, 0); n := gRecN - 5;
    IF (gSuite = 0C02BH) OR (gSuite = 0C02FH) THEN pl := n - 24 ELSE pl := n - 16 END;
    IF pl < 0 THEN Fail(t, "a record too short")
    ELSE
      FOR i := 0 TO 7 DO aad[i] := 0X END; x := gRSeq; i := 7; WHILE x > 0 DO aad[i] := CHR(x MOD 256); x := x DIV 256; DEC(i) END;
      aad[8] := CHR(type); aad[9] := 3X; aad[10] := 3X; aad[11] := CHR(pl DIV 256); aad[12] := CHR(pl MOD 256);
      INC(gRSeq);
      IF (gSuite = 0C02BH) OR (gSuite = 0C02FH) THEN
        FOR i := 0 TO 3 DO nonce[i] := gRIv[i] END; FOR i := 0 TO 7 DO nonce[4 + i] := gRec[5 + i] END;
        ok := Aes1.Open(gRKey, nonce, aad, 0, 13, gRec, 13, pl);
        IF ok THEN FOR i := 0 TO pl - 1 DO gRec[5 + i] := gRec[13 + i] END END
      ELSE
        Nonce(gRIv, gRSeq - 1, nonce);
        ok := Cipher3.Open(gRKey, nonce, aad, 0, 13, gRec, 5, pl)
      END;
      IF ~ok THEN Fail(t, "a record did not decrypt (changed on the way?)")
      ELSIF type = 22 THEN Handshakes(t, gRec, 5, pl)
      ELSIF type = 21 THEN Alert(t, B(gRec, 6))
      ELSIF (type = 23) & (gSt = Ready) THEN
        IF gOCnt + pl > OMAX THEN Fail(t, "the page came faster than it was read")
        ELSE
          k := (gOHead + gOCnt) MOD OMAX;
          FOR i := 0 TO pl - 1 DO gOut[k] := gRec[5 + i]; k := (k + 1) MOD OMAX END;
          gOCnt := gOCnt + pl
        END
      ELSE Fail(t, "a record of a kind not expected")
      END
    END
  END Record12;

  PROCEDURE Record(t: INTEGER);   (* a whole record is in gRec[0 .. recN - 1] *)
    VAR type, n, i, k: INTEGER; nonce: ARRAY 12 OF CHAR; hdr: ARRAY 5 OF CHAR;
  BEGIN
    type := B(gRec, 0); n := gRecN - 5;
    IF type = 20 THEN   (* ChangeCipherSpec: in TLS 1.3 nothing; in 1.2 the server's records are encrypted from now *)
      IF g12 & (gWait = w2Ccs) THEN gREnc := TRUE; gRSeq := 0; gWait := w2Fin END
    ELSIF g12 & gREnc THEN Record12(t)
    ELSIF ~gREnc THEN
      IF type = 22 THEN Handshakes(t, gRec, 5, n)
      ELSIF type = 21 THEN Alert(t, B(gRec, 6))
      ELSE Fail(t, "a record not expected before the keys")
      END
    ELSIF type = 23 THEN
      FOR i := 0 TO 4 DO hdr[i] := gRec[i] END;
      Nonce(gRIv, gRSeq, nonce); INC(gRSeq);
      k := 0; type := -1;
      IF n < 17 THEN Fail(t, "a record too short")
      ELSIF ~((gSuite = 1301H) & Aes1.Open(gRKey, nonce, hdr, 0, 5, gRec, 5, n - 16)
             OR (gSuite # 1301H) & Cipher3.Open(gRKey, nonce, hdr, 0, 5, gRec, 5, n - 16)) THEN Fail(t, "a record did not decrypt (changed on the way?)")
      ELSE
        k := 5 + n - 16 - 1; WHILE (k >= 5) & (gRec[k] = 0X) DO DEC(k) END;   (* padding *)
        IF k < 5 THEN Fail(t, "a record with no type") ELSE type := B(gRec, k); n := k - 5 END
      END;
      IF type = -1 THEN   (* failed above *)
      ELSIF type = 22 THEN Handshakes(t, gRec, 5, n)
      ELSIF type = 21 THEN Alert(t, B(gRec, 6))
      ELSIF (type = 23) & (gSt = Ready) THEN
        IF gOCnt + n > OMAX THEN Fail(t, "the page came faster than it was read")
        ELSE
          k := (gOHead + gOCnt) MOD OMAX;
          FOR i := 0 TO n - 1 DO gOut[k] := gRec[5 + i]; k := (k + 1) MOD OMAX END;
          gOCnt := gOCnt + n
        END
      ELSE Fail(t, "a record of a kind not expected")
      END
    ELSE Fail(t, "a record not encrypted after the keys")
    END
  END Record;

  (* ---------- what the program uses ---------- *)

  PROCEDURE Open*(host: ARRAY OF CHAR; port: INTEGER): INTEGER;   (* a TLS connection, or -1 *)
    VAR t: INTEGER;
  BEGIN
    t := 0; WHILE (t < NT) & (gSt # Free) DO INC(t) END;
    IF t < NT THEN
      gTc := Tcp3.Open(host, port);
      IF gTc < 0 THEN t := -1
      ELSE
        gSt := Handshake; Copy(gHost, host); gErr := ""; gRecN := 0; gHsN := 0;
        gOHead := 0; gOCnt := 0; gQN := 0; gCertN := 0; gCvN := 0;
        gREnc := FALSE; gSentHello := FALSE; gCertReq := FALSE; gSuite := 0; gPeerClosed := FALSE; gChecked := FALSE; gWait := 0;
        g12 := FALSE; gEms := FALSE; gSkeN := 0
      END
    ELSE t := -1
    END
    RETURN t
  END Open;

  PROCEDURE State*(t: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF (t >= 0) & (t < NT) THEN r := gSt ELSE r := Free END
    RETURN r
  END State;

  PROCEDURE Error*(t: INTEGER; VAR e: ARRAY OF CHAR);
  BEGIN Copy(e, gErr)
  END Error;

  PROCEDURE Suite*(t: INTEGER): INTEGER;   (* 1303H ChaCha20-Poly1305, 1301H AES-128-GCM, 0 not yet *)
  BEGIN RETURN gSuite
  END Suite;

  PROCEDURE Version*(t: INTEGER): INTEGER;   (* 12 or 13 *)
    VAR v: INTEGER;
  BEGIN IF g12 THEN v := 12 ELSE v := 13 END
    RETURN v
  END Version;

  PROCEDURE Checked*(t: INTEGER): BOOLEAN;   (* the server proved who it is (Cert4) *)
  BEGIN RETURN gChecked
  END Checked;

  PROCEDURE Send*(t: INTEGER; d: ARRAY OF CHAR; n: INTEGER);
    VAR i: INTEGER; tmp: ARRAY QMAX OF CHAR;
  BEGIN
    IF (t >= 0) & (t < NT) THEN
      IF gSt = Ready THEN FOR i := 0 TO n - 1 DO tmp[i MOD QMAX] := d[i]; IF (i + 1) MOD QMAX = 0 THEN SendData(t, tmp, 0, QMAX) END END;
        IF n MOD QMAX # 0 THEN SendData(t, tmp, 0, n MOD QMAX) END
      ELSIF (gSt = Handshake) & (gQN + n <= QMAX) THEN
        FOR i := 0 TO n - 1 DO gQ[gQN + i] := d[i] END; gQN := gQN + n
      END
    END
  END Send;

  PROCEDURE Avail*(t: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF (t >= 0) & (t < NT) THEN r := gOCnt ELSE r := 0 END
    RETURN r
  END Avail;

  PROCEDURE Get*(t: INTEGER): INTEGER;   (* the next byte of the page, or -1 *)
    VAR r: INTEGER;
  BEGIN
    IF (t >= 0) & (t < NT) & (gOCnt > 0) THEN
      r := ORD(gOut[gOHead]) MOD 256; gOHead := (gOHead + 1) MOD OMAX; DEC(gOCnt)
    ELSE r := -1
    END
    RETURN r
  END Get;

  PROCEDURE Close*(t: INTEGER);
    VAR a: ARRAY 2 OF CHAR;
  BEGIN
    IF (t >= 0) & (t < NT) & (gSt # Free) THEN
      IF gSt = Ready THEN a[0] := 1X; a[1] := 0X; SendSealed(t, 21, a, 0, 2) END;   (* close_notify *)
      Tcp3.Close(gTc); gSt := Free
    END
  END Close;

  PROCEDURE Certs*(t: INTEGER; VAR cert: ARRAY OF CHAR; VAR certN: INTEGER; VAR cv: ARRAY OF CHAR; VAR cvN: INTEGER;
      VAR signedHash: ARRAY OF CHAR);   (* for step 4: the Certificate and CertificateVerify messages *)
    VAR i: INTEGER;
  BEGIN
    certN := gCertN; FOR i := 0 TO certN - 1 DO cert[i] := gCert[i] END;
    cvN := gCvN; FOR i := 0 TO cvN - 1 DO cv[i] := gCv[i] END;
    FOR i := 0 TO 31 DO signedHash[i] := gCvHash[i] END
  END Certs;

  PROCEDURE Poll*;   (* in every frame *)
    VAR t, b, ts, need: INTEGER; dice: ARRAY 64 OF CHAR;
  BEGIN
    Tcp3.Poll;
    FOR t := 0 TO NT - 1 DO
      IF (gSt = Handshake) OR (gSt = Ready) THEN
        ts := Tcp3.State(gTc);
        IF ts = Tcp3.Failed THEN Tcp3.Error(gTc, gErr); gSt := Failed
        ELSE
          IF ~gSentHello & ((ts = Tcp3.Opened) OR (ts = Tcp3.Connecting) & Tcp3.Dice(gTc, dice)) THEN Hello(t) END;   (* early (Tls 6) *)
          b := 0;
          WHILE ((gSt = Handshake) OR (gSt = Ready)) & (b >= 0) & (gOCnt < OMAX - RMAX) DO
            b := Tcp3.Get(gTc);
            IF b >= 0 THEN
              gRec[gRecN] := CHR(b); INC(gRecN);
              IF gRecN >= 5 THEN
                need := 5 + B(gRec, 3) * 256 + B(gRec, 4);
                IF need > RMAX THEN Fail(t, "a record too big")
                ELSIF gRecN = need THEN Record(t); gRecN := 0
                END
              END
            END
          END;
          IF (gSt = Handshake) & (ts = Tcp3.Closed) & (Tcp3.Avail(gTc) = 0) THEN Fail(t, "the server closed during the handshake")
          ELSIF (gSt = Ready) & (ts = Tcp3.Closed) & (Tcp3.Avail(gTc) = 0) OR gPeerClosed THEN gSt := Closed
          END
        END
      END
    END
  END Poll;

  PROCEDURE Init;
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO 31 DO zeros[i] := 0X END;
    Cipher3.Hash(zeros, 0, 0, emptyHash, 0);
    gSt := Free;
    stir := 0
  END Init;

BEGIN
  Init
END Tls8.
