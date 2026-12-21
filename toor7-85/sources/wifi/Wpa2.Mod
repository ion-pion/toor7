MODULE Wpa2;  (* WPA 2 (15 dec 2026): the WPA2 cryptography for the Wi-Fi of Toor7 (the Atheros AR9565 card of the laptop),
     English edition of Wpa1 plus everything a WPA2-PSK (CCMP) connection needs:
       SHA-1 (FIPS 180-4), HMAC-SHA1 (RFC 2104), PBKDF2 (RFC 2898): the Wi-Fi passphrase -> PMK (32 bytes);
       PRF-512 (IEEE 802.11i) and Ptk: PMK + the two addresses + the two nonces -> PTK = KCK | KEK | TK (48 bytes);
       Mic: the MIC of an EAPOL-Key frame (HMAC-SHA1-128 with the KCK, key descriptor version 2);
       AES-128 (FIPS 197), encryption and decryption; Unwrap: AES key unwrap (RFC 3394) - the group key in message 3;
       CCMP (IEEE 802.11 CCM, MIC of 8 bytes): Seal / Open of a data frame, with the AAD and the nonce made from
       the 802.11 header and the packet number (PN).
     As in Hash5 and Wpa1: a 32-bit word = two 16-bit halves (high, low); XOR and AND through byte tables, no number
     above 2^31. SelfTest checks the published vectors and vectors made with Python (cryptography, hmac).
     Still to come (they need the card): the AR9565 driver, scanning, and the 4-way handshake frames themselves.
     History: Wpa1 15.12.2026. Pion & Claude, 15.12.2026 *)

  IMPORT Out;

  VAR
    xt, at: ARRAY 65536 OF CHAR;       (* XOR and AND of bytes: [a * 256 + b] *)
    P2: ARRAY 17 OF INTEGER;
    hs, hj: ARRAY 5 OF INTEGER;        (* the SHA-1 state: H0..H4, high / low *)
    ws, wj: ARRAY 80 OF INTEGER;
    blk: ARRAY 64 OF INTEGER; nb, tot: INTEGER;
    ipad, opad: ARRAY 64 OF INTEGER;
    tmp, tmp2, u, t: ARRAY 64 OF INTEGER;
    msg: ARRAY 256 OF INTEGER;
    sbox, ibox, m2, m9, m11, m13, m14: ARRAY 256 OF INTEGER;   (* AES: the S-box, its inverse, multiplication in GF(2^8) *)
    rk: ARRAY 176 OF INTEGER;          (* the AES round keys *)
    st: ARRAY 16 OF INTEGER;           (* the AES state *)

  (* ---------- 16 bits ---------- *)
  PROCEDURE X(a, b: INTEGER): INTEGER;
  BEGIN RETURN ORD(xt[(a DIV 256) * 256 + b DIV 256]) * 256 + ORD(xt[(a MOD 256) * 256 + b MOD 256])
  END X;

  PROCEDURE A(a, b: INTEGER): INTEGER;
  BEGIN RETURN ORD(at[(a DIV 256) * 256 + b DIV 256]) * 256 + ORD(at[(a MOD 256) * 256 + b MOD 256])
  END A;

  PROCEDURE O(a, b: INTEGER): INTEGER;   (* OR = a XOR b XOR (a AND b) *)
  BEGIN RETURN X(X(a, b), A(a, b))
  END O;

  (* ---------- SHA-1 ---------- *)
  PROCEDURE Rot(s, j, n: INTEGER; VAR rs, rj: INTEGER);   (* (s, j) rotated left by n bits *)
    VAR k: INTEGER;
  BEGIN
    IF n >= 16 THEN k := s; s := j; j := k; n := n - 16 END;
    IF n = 0 THEN rs := s; rj := j
    ELSE
      rs := (s * P2[n]) MOD 65536 + j DIV P2[16 - n];
      rj := (j * P2[n]) MOD 65536 + s DIV P2[16 - n]
    END
  END Rot;

  PROCEDURE Add(VAR s, j: INTEGER; bs, bj: INTEGER);   (* (s, j) := (s, j) + (bs, bj) mod 2^32 *)
  BEGIN j := j + bj; s := (s + bs + j DIV 65536) MOD 65536; j := j MOD 65536
  END Add;

  PROCEDURE Start;
  BEGIN
    hs[0] := 6745H; hj[0] := 2301H; hs[1] := 0EFCDH; hj[1] := 0AB89H; hs[2] := 98BAH; hj[2] := 0DCFEH;
    hs[3] := 1032H; hj[3] := 5476H; hs[4] := 0C3D2H; hj[4] := 0E1F0H;
    nb := 0; tot := 0
  END Start;

  PROCEDURE Block;
    VAR i, as, aj, bs, bj, cs, cj, ds, dj, es, ej, fs, fj, ks, kj, ts, tj, rs, rj: INTEGER;
  BEGIN
    FOR i := 0 TO 15 DO ws[i] := blk[4 * i] * 256 + blk[4 * i + 1]; wj[i] := blk[4 * i + 2] * 256 + blk[4 * i + 3] END;
    FOR i := 16 TO 79 DO
      ts := X(X(ws[i - 3], ws[i - 8]), X(ws[i - 14], ws[i - 16]));
      tj := X(X(wj[i - 3], wj[i - 8]), X(wj[i - 14], wj[i - 16]));
      Rot(ts, tj, 1, ws[i], wj[i])
    END;
    as := hs[0]; aj := hj[0]; bs := hs[1]; bj := hj[1]; cs := hs[2]; cj := hj[2]; ds := hs[3]; dj := hj[3]; es := hs[4]; ej := hj[4];
    FOR i := 0 TO 79 DO
      IF i < 20 THEN   (* (b AND c) OR (NOT b AND d) *)
        fs := O(A(bs, cs), A(65535 - bs, ds)); fj := O(A(bj, cj), A(65535 - bj, dj)); ks := 5A82H; kj := 7999H
      ELSIF i < 40 THEN fs := X(X(bs, cs), ds); fj := X(X(bj, cj), dj); ks := 6ED9H; kj := 0EBA1H
      ELSIF i < 60 THEN   (* the majority *)
        fs := O(O(A(bs, cs), A(bs, ds)), A(cs, ds)); fj := O(O(A(bj, cj), A(bj, dj)), A(cj, dj)); ks := 8F1BH; kj := 0BCDCH
      ELSE fs := X(X(bs, cs), ds); fj := X(X(bj, cj), dj); ks := 0CA62H; kj := 0C1D6H
      END;
      Rot(as, aj, 5, ts, tj); Add(ts, tj, fs, fj); Add(ts, tj, es, ej); Add(ts, tj, ks, kj); Add(ts, tj, ws[i], wj[i]);
      es := ds; ej := dj; ds := cs; dj := cj; Rot(bs, bj, 30, rs, rj); cs := rs; cj := rj; bs := as; bj := aj; as := ts; aj := tj
    END;
    Add(hs[0], hj[0], as, aj); Add(hs[1], hj[1], bs, bj); Add(hs[2], hj[2], cs, cj); Add(hs[3], hj[3], ds, dj); Add(hs[4], hj[4], es, ej)
  END Block;

  PROCEDURE Byte(b: INTEGER);
  BEGIN blk[nb] := b MOD 256; INC(nb); INC(tot); IF nb = 64 THEN Block; nb := 0 END
  END Byte;

  PROCEDURE Bytes(VAR d: ARRAY OF INTEGER; n: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO Byte(d[i]) END
  END Bytes;

  PROCEDURE Finish(VAR out: ARRAY OF INTEGER; oo: INTEGER);   (* 20 bytes at out[oo..] *)
    VAR bits, i: INTEGER;
  BEGIN
    bits := tot * 8;
    Byte(80H); WHILE nb # 56 DO Byte(0) END;
    Byte(0); Byte(0); Byte(0); Byte(0);
    Byte(bits DIV 1000000H MOD 256); Byte(bits DIV 10000H MOD 256); Byte(bits DIV 100H MOD 256); Byte(bits MOD 256);   (* the length in bits; the block is done *)
    FOR i := 0 TO 4 DO
      out[oo + 4 * i] := hs[i] DIV 256; out[oo + 4 * i + 1] := hs[i] MOD 256;
      out[oo + 4 * i + 2] := hj[i] DIV 256; out[oo + 4 * i + 3] := hj[i] MOD 256
    END
  END Finish;

  PROCEDURE Sha1*(VAR d: ARRAY OF INTEGER; n: INTEGER; VAR out: ARRAY OF INTEGER);   (* bytes (0..255) -> 20 bytes *)
  BEGIN Start; Bytes(d, n); Finish(out, 0)
  END Sha1;

  (* ---------- HMAC-SHA1 ---------- *)
  PROCEDURE Hmac*(VAR key: ARRAY OF INTEGER; kn: INTEGER; VAR d: ARRAY OF INTEGER; dn: INTEGER; VAR out: ARRAY OF INTEGER);
    VAR i: INTEGER;
  BEGIN
    IF kn > 64 THEN Sha1(key, kn, tmp2); kn := 20 ELSE FOR i := 0 TO kn - 1 DO tmp2[i] := key[i] END END;
    FOR i := 0 TO 63 DO
      IF i < kn THEN ipad[i] := X(tmp2[i], 36H); opad[i] := X(tmp2[i], 5CH) ELSE ipad[i] := 36H; opad[i] := 5CH END
    END;
    Start; Bytes(ipad, 64); Bytes(d, dn); Finish(tmp, 0);
    Start; Bytes(opad, 64); Bytes(tmp, 20); Finish(out, 0)
  END Hmac;

  (* ---------- PBKDF2: passphrase + SSID -> PMK (32 bytes), 4096 rounds ---------- *)
  PROCEDURE Pmk*(pass, ssid: ARRAY OF CHAR; VAR pmk: ARRAY OF INTEGER);
    VAR kp: ARRAY 64 OF INTEGER; kn, sn, nb2, i, k, it: INTEGER;
  BEGIN
    kn := 0; WHILE (kn < LEN(pass)) & (kn < 63) & (pass[kn] # 0X) DO kp[kn] := ORD(pass[kn]); INC(kn) END;
    sn := 0; WHILE (sn < LEN(ssid)) & (sn < 32) & (ssid[sn] # 0X) DO msg[sn] := ORD(ssid[sn]); INC(sn) END;
    FOR nb2 := 1 TO 2 DO
      msg[sn] := 0; msg[sn + 1] := 0; msg[sn + 2] := 0; msg[sn + 3] := nb2;
      Hmac(kp, kn, msg, sn + 4, u);
      FOR i := 0 TO 19 DO t[i] := u[i] END;
      FOR it := 2 TO 4096 DO
        Hmac(kp, kn, u, 20, tmp2);
        FOR i := 0 TO 19 DO u[i] := tmp2[i]; t[i] := X(t[i], u[i]) END
      END;
      FOR i := 0 TO 19 DO k := (nb2 - 1) * 20 + i; IF k < 32 THEN pmk[k] := t[i] END END
    END
  END Pmk;

  (* ---------- PRF (IEEE 802.11i): label + 0 + data + i -> n bytes ---------- *)
  PROCEDURE Prf*(VAR key: ARRAY OF INTEGER; kn: INTEGER; label: ARRAY OF CHAR; VAR d: ARRAY OF INTEGER; dn, n: INTEGER;
      VAR out: ARRAY OF INTEGER);
    VAR m, i, j, k: INTEGER;
  BEGIN
    m := 0; WHILE (m < LEN(label)) & (label[m] # 0X) DO msg[m] := ORD(label[m]); INC(m) END;
    msg[m] := 0; INC(m);
    FOR i := 0 TO dn - 1 DO msg[m + i] := d[i] END; m := m + dn;
    k := 0; i := 0;
    WHILE k < n DO
      msg[m] := i; Hmac(key, kn, msg, m + 1, tmp);
      j := 0; WHILE (j < 20) & (k < n) DO out[k] := tmp[j]; INC(k); INC(j) END;
      INC(i)
    END
  END Prf;

  PROCEDURE B8(a, b: INTEGER): INTEGER;   (* XOR of two bytes *)
  BEGIN RETURN ORD(xt[a * 256 + b])
  END B8;

  PROCEDURE N8(a, b: INTEGER): INTEGER;   (* AND of two bytes *)
  BEGIN RETURN ORD(at[a * 256 + b])
  END N8;

  (* ---------- PTK and the MIC of EAPOL-Key frames ---------- *)
  PROCEDURE Less(VAR a: ARRAY OF INTEGER; VAR b: ARRAY OF INTEGER; n: INTEGER): BOOLEAN;   (* a < b, as byte strings *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < n - 1) & (a[i] = b[i]) DO INC(i) END
    RETURN a[i] < b[i]
  END Less;

  PROCEDURE Ptk*(VAR pmk, aa, spa, anonce, snonce, ptk: ARRAY OF INTEGER);   (* 48 bytes: KCK 0..15, KEK 16..31, TK 32..47 *)
    VAR d: ARRAY 76 OF INTEGER; i: INTEGER;
  BEGIN
    FOR i := 0 TO 5 DO IF Less(aa, spa, 6) THEN d[i] := aa[i]; d[6 + i] := spa[i] ELSE d[i] := spa[i]; d[6 + i] := aa[i] END END;
    FOR i := 0 TO 31 DO
      IF Less(anonce, snonce, 32) THEN d[12 + i] := anonce[i]; d[44 + i] := snonce[i] ELSE d[12 + i] := snonce[i]; d[44 + i] := anonce[i] END
    END;
    Prf(pmk, 32, "Pairwise key expansion", d, 76, 48, ptk)
  END Ptk;

  PROCEDURE Mic*(VAR kck: ARRAY OF INTEGER; VAR frame: ARRAY OF INTEGER; n: INTEGER; VAR mic: ARRAY OF INTEGER);
    (* the EAPOL-Key MIC (key descriptor 2): HMAC-SHA1 of the frame (with the MIC field at 0), the first 16 bytes *)
    VAR o: ARRAY 20 OF INTEGER; i: INTEGER;
  BEGIN Hmac(kck, 16, frame, n, o); FOR i := 0 TO 15 DO mic[i] := o[i] END
  END Mic;

  (* ---------- AES-128 ---------- *)
  PROCEDURE Key*(VAR k: ARRAY OF INTEGER);   (* the round keys for the 16-byte key k *)
    VAR i, rc, t0, t1, t2, t3, x: INTEGER;
  BEGIN
    FOR i := 0 TO 15 DO rk[i] := k[i] END;
    rc := 1; i := 16;
    WHILE i < 176 DO
      t0 := rk[i - 4]; t1 := rk[i - 3]; t2 := rk[i - 2]; t3 := rk[i - 1];
      IF i MOD 16 = 0 THEN
        x := t0; t0 := B8(sbox[t1], rc); t1 := sbox[t2]; t2 := sbox[t3]; t3 := sbox[x];
        rc := m2[rc]
      END;
      rk[i] := B8(rk[i - 16], t0); rk[i + 1] := B8(rk[i - 15], t1); rk[i + 2] := B8(rk[i - 14], t2); rk[i + 3] := B8(rk[i - 13], t3);
      i := i + 4
    END;
  END Key;

  PROCEDURE AddKey(r: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 15 DO st[i] := B8(st[i], rk[16 * r + i]) END
  END AddKey;

  PROCEDURE Shift(dir: INTEGER);   (* ShiftRows: dir 1 forwards, 3 backwards (the column index moves by dir * row) *)
    VAR t: ARRAY 16 OF INTEGER; r, c: INTEGER;
  BEGIN FOR c := 0 TO 3 DO FOR r := 0 TO 3 DO t[4 * c + r] := st[4 * ((c + dir * r) MOD 4) + r] END END;
    FOR c := 0 TO 15 DO st[c] := t[c] END
  END Shift;

  PROCEDURE Encrypt*(VAR inp, out: ARRAY OF INTEGER);   (* one 16-byte block with the key from Key *)
    VAR r, c, a0, a1, a2, a3, i: INTEGER;
  BEGIN
    FOR i := 0 TO 15 DO st[i] := inp[i] END;
    AddKey(0);
    FOR r := 1 TO 10 DO
      FOR i := 0 TO 15 DO st[i] := sbox[st[i]] END;
      Shift(1);
      IF r < 10 THEN
        FOR c := 0 TO 3 DO
          a0 := st[4 * c]; a1 := st[4 * c + 1]; a2 := st[4 * c + 2]; a3 := st[4 * c + 3];
          st[4 * c] := B8(B8(m2[a0], B8(m2[a1], a1)), B8(a2, a3));
          st[4 * c + 1] := B8(B8(a0, m2[a1]), B8(B8(m2[a2], a2), a3));
          st[4 * c + 2] := B8(B8(a0, a1), B8(m2[a2], B8(m2[a3], a3)));
          st[4 * c + 3] := B8(B8(B8(m2[a0], a0), a1), B8(a2, m2[a3]))
        END
      END;
      AddKey(r)
    END;
    FOR i := 0 TO 15 DO out[i] := st[i] END
  END Encrypt;

  PROCEDURE Decrypt*(VAR inp, out: ARRAY OF INTEGER);
    VAR r, c, a0, a1, a2, a3, i: INTEGER;
  BEGIN
    FOR i := 0 TO 15 DO st[i] := inp[i] END;
    AddKey(10);
    FOR r := 9 TO 0 BY -1 DO
      Shift(3);
      FOR i := 0 TO 15 DO st[i] := ibox[st[i]] END;
      AddKey(r);
      IF r > 0 THEN
        FOR c := 0 TO 3 DO
          a0 := st[4 * c]; a1 := st[4 * c + 1]; a2 := st[4 * c + 2]; a3 := st[4 * c + 3];
          st[4 * c] := B8(B8(m14[a0], m11[a1]), B8(m13[a2], m9[a3]));
          st[4 * c + 1] := B8(B8(m9[a0], m14[a1]), B8(m11[a2], m13[a3]));
          st[4 * c + 2] := B8(B8(m13[a0], m9[a1]), B8(m14[a2], m11[a3]));
          st[4 * c + 3] := B8(B8(m11[a0], m13[a1]), B8(m9[a2], m14[a3]))
        END
      END
    END;
    FOR i := 0 TO 15 DO out[i] := st[i] END
  END Decrypt;

  (* ---------- AES key unwrap (RFC 3394): the group key (GTK) in message 3 of the handshake ---------- *)
  PROCEDURE Unwrap*(VAR kek, c: ARRAY OF INTEGER; cn: INTEGER; VAR p: ARRAY OF INTEGER): BOOLEAN;   (* cn bytes -> cn - 8 *)
    VAR a, b, o: ARRAY 16 OF INTEGER; n, i, j, k, tt: INTEGER; ok: BOOLEAN;
  BEGIN
    Key(kek); n := cn DIV 8 - 1;
    FOR k := 0 TO 7 DO a[k] := c[k] END;
    FOR k := 0 TO 8 * n - 1 DO p[k] := c[8 + k] END;
    FOR j := 5 TO 0 BY -1 DO
      FOR i := n TO 1 BY -1 DO
        tt := n * j + i;
        FOR k := 0 TO 7 DO b[k] := a[k] END;
        b[7] := B8(b[7], tt MOD 256); b[6] := B8(b[6], tt DIV 256 MOD 256);
        FOR k := 0 TO 7 DO b[8 + k] := p[8 * (i - 1) + k] END;
        Decrypt(b, o);
        FOR k := 0 TO 7 DO a[k] := o[k]; p[8 * (i - 1) + k] := o[8 + k] END
      END
    END;
    ok := TRUE; FOR k := 0 TO 7 DO IF a[k] # 0A6H THEN ok := FALSE END END
    RETURN ok
  END Unwrap;

  (* ---------- CCMP ---------- *)
  PROCEDURE Hdr(VAR h: ARRAY OF INTEGER; VAR aad: ARRAY OF INTEGER; VAR an, hn, prio: INTEGER);
    (* from the 802.11 header: the AAD (with its length in front) and the header length; prio = the TID of a QoS frame *)
    VAR i, qos: INTEGER;
  BEGIN
    qos := 0; IF (N8(h[0], 0CH) = 08H) & (N8(h[0], 80H) # 0) THEN qos := 1 END;   (* a QoS data frame *)
    hn := 24; IF N8(h[1], 3) = 3 THEN hn := 30 END; IF qos = 1 THEN hn := hn + 2 END;
    aad[2] := h[0]; IF N8(h[0], 0CH) = 08H THEN aad[2] := N8(h[0], 8FH) END;   (* data: subtype bits 4..6 to 0 *)
    aad[3] := N8(h[1], 0C7H); IF N8(aad[3], 40H) = 0 THEN aad[3] := aad[3] + 40H END;   (* no retry, power, more data; protected *)
    FOR i := 4 TO 21 DO aad[i] := h[i] END;   (* A1 A2 A3 *)
    aad[22] := N8(h[22], 0FH); aad[23] := 0;   (* the sequence control: only the fragment number *)
    an := 22;
    IF hn >= 30 THEN FOR i := 24 TO 29 DO aad[i] := h[i] END; an := 28 END;
    prio := 0;
    IF qos = 1 THEN prio := N8(h[hn - 2], 0FH); aad[an + 2] := prio; aad[an + 3] := 0; an := an + 2 END;
    aad[0] := 0; aad[1] := an
  END Hdr;

  PROCEDURE Mac(VAR nonce, aad: ARRAY OF INTEGER; an: INTEGER; VAR d: ARRAY OF INTEGER; d0, n: INTEGER; VAR tag: ARRAY OF INTEGER);
    (* CBC-MAC of B0 | AAD | data (CCM, M = 8, L = 2) *)
    VAR x, b: ARRAY 16 OF INTEGER; i, k: INTEGER;
  BEGIN
    b[0] := 59H; FOR i := 0 TO 12 DO b[1 + i] := nonce[i] END; b[14] := n DIV 256; b[15] := n MOD 256;
    Encrypt(b, x);
    k := 0;
    WHILE k < an + 2 DO
      FOR i := 0 TO 15 DO IF k + i < an + 2 THEN b[i] := B8(x[i], aad[k + i]) ELSE b[i] := x[i] END END;
      Encrypt(b, x); k := k + 16
    END;
    k := 0;
    WHILE k < n DO
      FOR i := 0 TO 15 DO IF k + i < n THEN b[i] := B8(x[i], d[d0 + k + i]) ELSE b[i] := x[i] END END;
      Encrypt(b, x); k := k + 16
    END;
    FOR i := 0 TO 7 DO tag[i] := x[i] END
  END Mac;

  PROCEDURE Ctr(VAR nonce: ARRAY OF INTEGER; VAR d: ARRAY OF INTEGER; d0, n: INTEGER; VAR tag: ARRAY OF INTEGER);
    (* counter mode over d[d0..d0+n) (counter 1, 2 ...), and the tag XOR the block of counter 0 *)
    VAR a, s: ARRAY 16 OF INTEGER; i, k, c: INTEGER;
  BEGIN
    a[0] := 1; FOR i := 0 TO 12 DO a[1 + i] := nonce[i] END;
    a[14] := 0; a[15] := 0; Encrypt(a, s);
    FOR i := 0 TO 7 DO tag[i] := B8(tag[i], s[i]) END;
    k := 0; c := 1;
    WHILE k < n DO
      a[14] := c DIV 256; a[15] := c MOD 256; Encrypt(a, s);
      FOR i := 0 TO 15 DO IF k + i < n THEN d[d0 + k + i] := B8(d[d0 + k + i], s[i]) END END;
      k := k + 16; INC(c)
    END
  END Ctr;

  PROCEDURE Seal*(VAR tk: ARRAY OF INTEGER; VAR frame: ARRAY OF INTEGER; VAR n: INTEGER; VAR pn: ARRAY OF INTEGER; keyid: INTEGER);
    (* frame[0..n): the 802.11 header (protected bit set or not) and the data. After: header | CCMP header | encrypted data | MIC.
       pn: the packet number, 6 bytes, PN0 (lowest) first. *)
    VAR aad: ARRAY 32 OF INTEGER; nonce: ARRAY 13 OF INTEGER; tag: ARRAY 8 OF INTEGER; an, hn, prio, dn, i: INTEGER;
  BEGIN
    Key(tk); Hdr(frame, aad, an, hn, prio);
    dn := n - hn;
    FOR i := n - 1 TO hn BY -1 DO frame[i + 8] := frame[i] END;   (* room for the CCMP header *)
    frame[hn] := pn[0]; frame[hn + 1] := pn[1]; frame[hn + 2] := 0; frame[hn + 3] := 20H + keyid * 64;
    frame[hn + 4] := pn[2]; frame[hn + 5] := pn[3]; frame[hn + 6] := pn[4]; frame[hn + 7] := pn[5];
    IF N8(frame[1], 40H) = 0 THEN frame[1] := frame[1] + 40H END;
    nonce[0] := prio; FOR i := 0 TO 5 DO nonce[1 + i] := frame[10 + i]; nonce[7 + i] := pn[5 - i] END;
    Mac(nonce, aad, an, frame, hn + 8, dn, tag);
    Ctr(nonce, frame, hn + 8, dn, tag);
    FOR i := 0 TO 7 DO frame[hn + 8 + dn + i] := tag[i] END;
    n := n + 16
  END Seal;

  PROCEDURE Open*(VAR tk: ARRAY OF INTEGER; VAR frame: ARRAY OF INTEGER; VAR n: INTEGER; VAR pn: ARRAY OF INTEGER): BOOLEAN;
    (* the opposite of Seal: checks the MIC; after: header | the plain data (n smaller by 16); pn = the received packet number *)
    VAR aad: ARRAY 32 OF INTEGER; nonce: ARRAY 13 OF INTEGER; tag, tag2: ARRAY 8 OF INTEGER; an, hn, prio, dn, i: INTEGER; ok: BOOLEAN;
  BEGIN
    Key(tk); Hdr(frame, aad, an, hn, prio);
    dn := n - hn - 16; ok := dn >= 0;
    IF ok THEN
      pn[0] := frame[hn]; pn[1] := frame[hn + 1]; pn[2] := frame[hn + 4]; pn[3] := frame[hn + 5]; pn[4] := frame[hn + 6]; pn[5] := frame[hn + 7];
      nonce[0] := prio; FOR i := 0 TO 5 DO nonce[1 + i] := frame[10 + i]; nonce[7 + i] := pn[5 - i] END;
      FOR i := 0 TO 7 DO tag[i] := frame[hn + 8 + dn + i] END;
      Ctr(nonce, frame, hn + 8, dn, tag);   (* decrypts the data; tag becomes the CBC-MAC that was sent *)
      Mac(nonce, aad, an, frame, hn + 8, dn, tag2);
      FOR i := 0 TO 7 DO IF tag[i] # tag2[i] THEN ok := FALSE END END;
      FOR i := 0 TO dn - 1 DO frame[hn + i] := frame[hn + 8 + i] END;
      n := hn + dn
    END
    RETURN ok
  END Open;

  (* ---------- the tests ---------- *)
  PROCEDURE Hex(VAR v: ARRAY OF INTEGER; n: INTEGER; want: ARRAY OF CHAR): BOOLEAN;
    VAR i, d: INTEGER; c: CHAR; ok: BOOLEAN;
  BEGIN ok := TRUE;
    FOR i := 0 TO 2 * n - 1 DO
      c := want[i]; IF c <= "9" THEN d := ORD(c) - ORD("0") ELSE d := ORD(c) - ORD("a") + 10 END;
      IF ODD(i) THEN IF v[i DIV 2] MOD 16 # d THEN ok := FALSE END ELSIF v[i DIV 2] DIV 16 # d THEN ok := FALSE END
    END
    RETURN ok
  END Hex;

  PROCEDURE Bytes16(VAR v: ARRAY OF INTEGER; s: ARRAY OF CHAR; VAR n: INTEGER);   (* hex text -> bytes *)
    VAR i, d, h: INTEGER; c: CHAR;
  BEGIN n := 0; i := 0; h := -1;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO
      c := s[i]; IF c <= "9" THEN d := ORD(c) - ORD("0") ELSE d := ORD(c) - ORD("a") + 10 END;
      IF h < 0 THEN h := d ELSE v[n] := h * 16 + d; INC(n); h := -1 END;
      INC(i)
    END
  END Bytes16;

  PROCEDURE Show*(VAR v: ARRAY OF INTEGER; n: INTEGER);
    VAR i: INTEGER; h: ARRAY 17 OF CHAR;
  BEGIN h := "0123456789abcdef";
    FOR i := 0 TO n - 1 DO Out.Char(h[v[i] DIV 16]); Out.Char(h[v[i] MOD 16]) END
  END Show;

  PROCEDURE SelfTest*(): INTEGER;
    (* 0 = all good; otherwise the first test that failed: 1 SHA-1, 2 HMAC, 3 and 4 PBKDF2, 5 PTK, 6 MIC, 7 AES encryption,
       8 AES decryption, 9 key unwrap, 10 CCMP seal, 11 CCMP open, 12 CCMP with one byte changed must fail,
       13 and 14 CCMP on a QoS frame *)
    VAR d, k, o: ARRAY 64 OF INTEGER; f: ARRAY 128 OF INTEGER; aa, spa: ARRAY 6 OF INTEGER; an, sn, pmk: ARRAY 32 OF INTEGER;
      ptk: ARRAY 48 OF INTEGER; pn: ARRAY 6 OF INTEGER; r, i, n, m: INTEGER;
  BEGIN
    r := 0;
    d[0] := ORD("a"); d[1] := ORD("b"); d[2] := ORD("c"); Sha1(d, 3, o);
    IF ~Hex(o, 20, "a9993e364706816aba3e25717850c26c9cd0d89d") THEN r := 1 END;
    FOR i := 0 TO 19 DO k[i] := 0BH END;   (* RFC 2202, test 1 *)
    d[0] := ORD("H"); d[1] := ORD("i"); d[2] := ORD(" "); d[3] := ORD("T"); d[4] := ORD("h"); d[5] := ORD("e"); d[6] := ORD("r"); d[7] := ORD("e");
    Hmac(k, 20, d, 8, o);
    IF (r = 0) & ~Hex(o, 20, "b617318655057264e28bc0b6fb378c8ef146be00") THEN r := 2 END;
    Pmk("password", "IEEE", o);
    IF (r = 0) & ~Hex(o, 32, "f42c6fc52df0ebef9ebb4b90b38a5f902e83fe1b135a70e23aed762e9710a12e") THEN r := 3 END;
    Pmk("ThisIsAPassword", "ThisIsASSID", pmk);
    IF (r = 0) & ~Hex(pmk, 32, "0dc0d6eb90555ed6419756b9a15ec3e3209b63df707dd508d14581f8982721af") THEN r := 4 END;
    (* the PTK and the MIC: vectors made with Python's hmac *)
    Bytes16(aa, "a0a1a2a3a4a5", n); Bytes16(spa, "b0b1b2b3b4b5", n);
    FOR i := 0 TO 31 DO an[i] := i; sn[i] := 32 + i END;
    Ptk(pmk, spa, aa, sn, an, ptk);   (* the order must not matter *)
    IF (r = 0) & ~Hex(ptk, 48, "8d59336efcfe0d51e428d3073415cf3b41d606188a68cfa3513f038d5ff30eae6119fadb3a99d8659ec1949941b7197b") THEN r := 5 END;
    FOR i := 0 TO 98 DO f[i] := i END;
    Mic(ptk, f, 99, o);
    IF (r = 0) & ~Hex(o, 16, "effcef1cf9c6b2ce64385dc688dbe17b") THEN r := 6 END;
    (* AES-128: FIPS 197, appendix C.1 *)
    FOR i := 0 TO 15 DO k[i] := i; d[i] := i * 17 END;
    Key(k); Encrypt(d, o);
    IF (r = 0) & ~Hex(o, 16, "69c4e0d86a7b0430d8cdb78070b4c55a") THEN r := 7 END;
    Decrypt(o, d);
    IF (r = 0) & ~Hex(d, 16, "00112233445566778899aabbccddeeff") THEN r := 8 END;
    (* key unwrap: RFC 3394, 4.1 *)
    Bytes16(d, "1fa68b0a8112b447aef34bd8fb5a7b829d3e862371d2cfe5", n);
    IF (r = 0) & (~Unwrap(k, d, n, o) OR ~Hex(o, 16, "00112233445566778899aabbccddeeff")) THEN r := 9 END;
    (* CCMP: the IEEE 802.11 test vector (TK c97c1f67..., PN B5039776E70C), checked with Python's cryptography *)
    Bytes16(k, "c97c1f67ce371185514a8a19f2bdd52f", n);
    Bytes16(f, "0848c32c0fd2e128a57c5030f1844408abaea5b8fcba8033f8ba1a55d02f85ae967bb62fb6cda8eb7e78a050", n);
    Bytes16(pn, "0ce7769703b5", m);
    Seal(k, f, n, pn, 0);
    IF (r = 0) & ~Hex(f, n, "0848c32c0fd2e128a57c5030f1844408abaea5b8fcba80330ce70020769703b5f3d0a2fe9a3dbf2342a643e43246e80c3c04d0197845ce0b16f97623") THEN r := 10 END;
    IF (r = 0) & (~Open(k, f, n, pn) OR (n # 44) OR ~Hex(f, 44, "0848c32c0fd2e128a57c5030f1844408abaea5b8fcba8033f8ba1a55d02f85ae967bb62fb6cda8eb7e78a050")) THEN r := 11 END;
    Seal(k, f, n, pn, 0); f[40] := B8(f[40], 1);
    IF (r = 0) & Open(k, f, n, pn) THEN r := 12 END;
    (* CCMP on a QoS data frame (TID 5, retry bit set), checked with Python's cryptography *)
    FOR i := 0 TO 15 DO k[i] := 16 + i END;
    Bytes16(f, "88493a0100112233445566778899aabbccddeeff001112340500546f6f72372057692d466920516f53206672616d6520746573742031323334353637", n);
    FOR i := 0 TO 5 DO pn[i] := i + 1 END;
    Seal(k, f, n, pn, 0);
    IF (r = 0) & ~Hex(f, n, "88493a0100112233445566778899aabbccddeeff001112340500010200200304050698348b85ea4e85bffb5b4e976255d0591365c40f12324426e78e0cd739692b7a9e2a09f776ac024c0961") THEN r := 13 END;
    IF (r = 0) & ~Open(k, f, n, pn) THEN r := 14 END
    RETURN r
  END SelfTest;

  PROCEDURE Init;
    VAR a, b, i, k, x, y, p, q: INTEGER;
  BEGIN
    P2[0] := 1; FOR i := 1 TO 16 DO P2[i] := P2[i - 1] * 2 END;
    FOR a := 0 TO 255 DO
      FOR b := 0 TO 255 DO
        x := 0; y := 0;
        FOR k := 0 TO 7 DO
          IF ODD(a DIV P2[k]) # ODD(b DIV P2[k]) THEN x := x + P2[k] END;
          IF ODD(a DIV P2[k]) & ODD(b DIV P2[k]) THEN y := y + P2[k] END
        END;
        xt[a * 256 + b] := CHR(x); at[a * 256 + b] := CHR(y)
      END
    END;
    (* multiplication by 2 in GF(2^8), then 9, 11, 13, 14 *)
    FOR a := 0 TO 255 DO x := a * 2; IF x >= 256 THEN x := B8(x - 256, 1BH) END; m2[a] := x END;
    FOR a := 0 TO 255 DO
      x := m2[m2[m2[a]]];   (* 8a *)
      m9[a] := B8(x, a); m11[a] := B8(B8(x, m2[a]), a); m13[a] := B8(B8(x, m2[m2[a]]), a); m14[a] := B8(B8(x, m2[m2[a]]), m2[a])
    END;
    (* the S-box: the inverse in GF(2^8) (through the generator 3), then the affine map *)
    p := 1; q := 1;
    REPEAT
      p := B8(p, m2[p]);   (* p := p * 3 *)
      q := B8(q, q * 2 MOD 256); q := B8(q, q * 4 MOD 256); q := B8(q, q * 16 MOD 256);   (* q := q / 3 *)
      IF N8(q, 80H) # 0 THEN q := B8(q, 09H) END;
      x := q; y := q;
      FOR i := 1 TO 4 DO y := (y * 2 + y DIV 128) MOD 256; x := B8(x, y) END;
      sbox[p] := B8(x, 63H)
    UNTIL p = 1;
    sbox[0] := 63H;
    FOR a := 0 TO 255 DO ibox[sbox[a]] := a END
  END Init;

BEGIN Init
END Wpa2.
