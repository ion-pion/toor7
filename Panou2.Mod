MODULE Panou2;  (* PANOU 2 (11 dec 2026): Panou1 + Fel (cat din panou are o zana), ca o zana actualizata sa revina in aceeasi celula.
     PANOU 1 (10 dec 2026): panourile zanelor, in Oberon (pana acum: metal23, C).
     Panoul 0 e al nucleului (Tor7) sau al lui Pixipogo; zanele stau pe panourile 1..7, fiecare intr-o celula:
     tot panoul, o jumatate (coloana) sau un sfert. Treci de la unul la altul cu F1..F8 sau cu swipe
     (butonul drept tinut + tras stanga/dreapta). Aici e tot ce se hotaraste: unde sta o zana noua, ce panou
     se vede, ce zana a desenat un cadru nou, cine primeste mouse-ul si tastele, punctele de jos.
     Pixelii (copierea celulelor pe ecran, sageata, punctele) ii pune Nucleu37 (C): ecranul poate fi peste 4 GB.
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Plan3, Nucleu37;

  CONST P = 8; Z = 64;

  VAR
    panou, cerere, puncteT: INTEGER;
    celule: ARRAY P * 4 OF INTEGER;                 (* id-ul zanei din fiecare sfert (0 = liber) *)
    gx, gy, gw, gh, ultim: ARRAY Z OF INTEGER;      (* celula fiecarei zane; ultimul cadru desenat *)
    rkPoz, rkE0, rmPoz, pn, drept, suma: INTEGER;
    pachet: ARRAY 3 OF INTEGER;

  PROCEDURE Vazut*(): INTEGER; BEGIN RETURN panou END Vazut;

  PROCEDURE Fel*(id: INTEGER): INTEGER;   (* 0 tot panoul, 1 jumatate, 2 sfert, -1 nu stiu *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF (id >= 0) & (id < Z) & (gw[id] > 0) THEN
      IF gw[id] >= Nucleu37.Latime() THEN r := 0
      ELSIF gh[id] >= Nucleu37.Inaltime() - 8 THEN r := 1
      ELSE r := 2
      END
    END
    RETURN r
  END Fel;

  PROCEDURE Celula*(p, q: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF (p >= 0) & (p < P) & (q >= 0) & (q < 4) THEN r := celule[p * 4 + q] ELSE r := 0 END; RETURN r
  END Celula;

  PROCEDURE Vie(id: INTEGER): BOOLEAN;
  BEGIN RETURN (id >= 2) & (id < Z) & Plan3.Traieste(id)
  END Vie;

  PROCEDURE Ocupat(p: INTEGER): BOOLEAN;
    VAR q: INTEGER; r: BOOLEAN;
  BEGIN r := FALSE; FOR q := 0 TO 3 DO IF celule[p * 4 + q] # 0 THEN r := TRUE END END; RETURN r
  END Ocupat;

  PROCEDURE Ultimul*(): INTEGER;   (* ultimul panou folosit (0 = doar al nucleului) *)
    VAR p, u: INTEGER;
  BEGIN u := 0; FOR p := 1 TO P - 1 DO IF Ocupat(p) THEN u := p END END; RETURN u
  END Ultimul;

  PROCEDURE Cere*(p: INTEGER);   (* panoul p se va vedea la urmatorul pas *)
  BEGIN cerere := p
  END Cere;

  PROCEDURE Puncte;
    VAR n: INTEGER;
  BEGIN n := Ultimul() + 1; IF n < 2 THEN n := 2 END; Nucleu37.Puncte(n, panou)
  END Puncte;

  PROCEDURE Tot;
  BEGIN Nucleu37.Zona(0, 0, Nucleu37.Latime(), Nucleu37.Inaltime())
  END Tot;

  (* ---------- trecerea pe alt panou ---------- *)
  PROCEDURE Schimba*(p: INTEGER);
  BEGIN
    IF p < 0 THEN p := 0 END;
    IF p >= P THEN p := P - 1 END;
    IF (p > Ultimul()) & (p # 0) THEN p := Ultimul() END;
    IF p = panou THEN
      IF (Ultimul() > 0) & Nucleu37.Ecran() THEN puncteT := Plan3.Batai() + 800; Puncte END
    ELSE
      Plan3.Lacat;
      IF panou = 0 THEN Nucleu37.Inghata END;   (* panoul 0 nu mai vede intrarea, ramane cum era *)
      panou := p; Nucleu37.PunePanou(p);
      Plan3.Deschide;
      IF Nucleu37.Ecran() THEN
        IF p = 0 THEN Nucleu37.ArataPanoul0 ELSE Tot END;
        puncteT := Plan3.Batai() + 800; Puncte
      END
    END
  END Schimba;

  (* ---------- loc pentru o zana noua ----------
     fel 0 = tot (4 sferturi), 1 = jumatate (coloana), 2 = sfert. Scrie [panou, x, y, lat, ina] la adr.
     Intoarce panoul, sau -1 daca nu mai e loc. *)
  PROCEDURE Loc*(id, fel, adr: INTEGER): INTEGER;
    VAR p, q, k, r, W, H, g, x, y, w, h: INTEGER;
  BEGIN
    Plan3.Lacat;
    FOR k := 4 TO P * 4 - 1 DO IF (celule[k] # 0) & ~Vie(celule[k]) THEN celule[k] := 0 END END;   (* zanele terminate *)
    r := -1; q := 0; p := 1;
    WHILE (r < 0) & (p < P) DO
      k := p * 4;
      IF fel = 0 THEN IF ~Ocupat(p) THEN r := p; q := 0 END
      ELSIF fel = 1 THEN
        IF (celule[k] = 0) & (celule[k + 2] = 0) THEN r := p; q := 0
        ELSIF (celule[k + 1] = 0) & (celule[k + 3] = 0) THEN r := p; q := 1
        END
      ELSE q := 0; WHILE (r < 0) & (q < 4) DO IF celule[k + q] = 0 THEN r := p ELSE INC(q) END END
      END;
      INC(p)
    END;
    IF (r >= 0) & (id >= 0) & (id < Z) THEN
      p := r; k := p * 4;
      W := Nucleu37.Latime() DIV 2; H := Nucleu37.Inaltime() DIV 2; g := 3;   (* g: spatiul dintre celule *)
      x := q MOD 2 * W; y := q DIV 2 * H; w := W; h := H;
      IF fel = 0 THEN x := 0; y := 0; w := 2 * W; h := 2 * H;
        w := Nucleu37.Latime(); h := Nucleu37.Inaltime();
        celule[k] := id; celule[k + 1] := id; celule[k + 2] := id; celule[k + 3] := id
      ELSIF fel = 1 THEN y := 0; h := Nucleu37.Inaltime(); celule[k + q] := id; celule[k + q + 2] := id
      ELSE celule[k + q] := id
      END;
      IF fel # 0 THEN x := x + g; y := y + g; w := w - 2 * g; h := h - 2 * g END;
      gx[id] := x; gy[id] := y; gw[id] := w; gh[id] := h; ultim[id] := -1;
      SYSTEM.PUT32(adr, p); SYSTEM.PUT32(adr + 4, x); SYSTEM.PUT32(adr + 8, y);
      SYSTEM.PUT32(adr + 12, w); SYSTEM.PUT32(adr + 16, h);
      cerere := p   (* o zana noua se arata: mergem pe panoul ei *)
    ELSE r := -1
    END;
    Plan3.Deschide
    RETURN r
  END Loc;

  (* zana de sub mouse, pe panoul care se vede (0 = niciuna) *)
  PROCEDURE Tinta*(x, y: INTEGER): INTEGER;
    VAR q, id, r: INTEGER;
  BEGIN r := 0;
    IF panou # 0 THEN
      q := 0;
      WHILE (r = 0) & (q < 4) DO
        id := celule[panou * 4 + q];
        IF Vie(id) & Nucleu37.AreIntrare(id) & (x >= gx[id]) & (x < gx[id] + gw[id]) & (y >= gy[id]) & (y < gy[id] + gh[id]) THEN r := id END;
        INC(q)
      END
    END
    RETURN r
  END Tinta;

  (* ---------- tastele F1..F8 si swipe-ul, din cozile tastaturii si mouse-ului ---------- *)
  PROCEDURE Cozi;
    VAR c, w, dx: INTEGER;
  BEGIN
    w := SYSTEM.GET8(Nucleu37.AdrRkw());
    WHILE rkPoz # w DO
      c := SYSTEM.GET8(Nucleu37.AdrRk() + rkPoz); rkPoz := (rkPoz + 1) MOD 256;
      IF c = 0E0H THEN rkE0 := 1
      ELSE
        IF (rkE0 = 0) & (c >= 3BH) & (c <= 42H) THEN cerere := c - 3BH END;   (* F1..F8: panoul 0..7 *)
        rkE0 := 0
      END
    END;
    w := SYSTEM.GET8(Nucleu37.AdrRmw());
    WHILE rmPoz # w DO
      c := SYSTEM.GET8(Nucleu37.AdrRm() + rmPoz); rmPoz := (rmPoz + 1) MOD 256;
      IF (pn # 0) OR ODD(c DIV 8) THEN   (* primul octet al pachetului are bitul 3 *)
        pachet[pn] := c; INC(pn);
        IF pn = 3 THEN
          pn := 0;
          dx := pachet[1]; IF ODD(pachet[0] DIV 16) THEN dx := dx - 256 END;
          IF ODD(pachet[0] DIV 2) THEN IF drept = 0 THEN drept := 1; suma := 0 END; suma := suma + dx
          ELSIF drept # 0 THEN
            drept := 0;
            IF suma < -150 THEN cerere := panou + 1      (* tras spre stanga: panoul urmator *)
            ELSIF suma > 150 THEN cerere := panou - 1    (* tras spre dreapta: cel dinainte *)
            END
          END
        END
      END
    END
  END Cozi;

  (* ---------- un pas al sarcinii "panouri" (de ~60 de ori pe secunda) ---------- *)
  PROCEDURE Pas*;
    VAR c, q, id, cadru: INTEGER; moarta, gata: BOOLEAN;
  BEGIN
    Cozi; gata := FALSE;
    IF cerere >= 0 THEN c := cerere; cerere := -1; Schimba(c); gata := TRUE END;
    IF ~gata & ((panou = 0) OR ~Nucleu37.Ecran()) THEN gata := TRUE END;
    IF ~gata & ~Ocupat(panou) THEN Schimba(Ultimul()); gata := TRUE END;
    IF ~gata THEN
      moarta := FALSE;
      FOR q := 0 TO 3 DO
        id := celule[panou * 4 + q];
        IF (id # 0) & ~Vie(id) THEN celule[panou * 4 + q] := 0; moarta := TRUE END
      END;
      IF moarta THEN Tot; gata := TRUE END
    END;
    IF ~gata THEN
      FOR q := 0 TO 3 DO
        id := celule[panou * 4 + q];
        IF (id # 0) & ~((q > 0) & (celule[panou * 4 + q - 1] = id)) & ~((q >= 2) & (celule[panou * 4 + q - 2] = id)) THEN
          Plan3.Lacat;
          IF Vie(id) THEN
            cadru := Nucleu37.Cadru(id);   (* zana numara cadrele in antetul ecranului ei *)
            IF (cadru # -1) & (cadru # ultim[id]) THEN
              ultim[id] := cadru;
              Nucleu37.Zona(gx[id], gy[id], gx[id] + gw[id], gy[id] + gh[id])
            END
          END;
          Plan3.Deschide
        END
      END;
      Nucleu37.Sageata;   (* sageata mouse-ului, daca s-a miscat *)
      IF puncteT # 0 THEN
        IF Plan3.Batai() - puncteT < 0 THEN Puncte
        ELSE puncteT := 0; Nucleu37.Zona(0, Nucleu37.Inaltime() - 24, Nucleu37.Latime(), Nucleu37.Inaltime())
        END
      END
    END
  END Pas;

BEGIN
  panou := 0; cerere := -1; puncteT := 0
END Panou2.
