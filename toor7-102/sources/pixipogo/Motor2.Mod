MODULE Motor2;  (* MOTOR 2 (9 nov 2026), Pion: "make the engine universal". For OLL v9.1 (Byz7 4); English edition 15.12.2026.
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

   Events 0..7 belong to the engine, 8..31 to the game (First = 8), as in Motor1. *)

  IMPORT Out, Clock, Math, Screen;

  CONST
    ML = 32; MQ = 512; MR = 16; MZ = 32; MA = 32;
    MaxDeliveries = 4000;
    Tick* = 0;     (* every frame; val = the frame number *)
    Touch* = 1;   (* the finger touched the screen: X(), Y() *)
    Lift* = 2;   (* the finger was lifted; val = how long it was down (ms) *)
    Drag* = 3;    (* the finger moved; DX(), DY() = by how much, since the last frame *)
    Tap* = 4;    (* a short touch, almost in place; val = the zone touched or -1 *)
    Long* = 5;     (* held in place 0.6 s (once per touch) *)
    Background* = 6;   (* val 1: the app went to the background; 0: it came back *)
    Scene* = 7;    (* val = the new scene *)
    First* = 8;
    All* = {0 .. 31};   (* all the scenes *)

  TYPE Handler* = PROCEDURE (ev, val: INTEGER);

  VAR
    (* the actors *)
    nl: INTEGER; names: ARRAY ML, 16 OF CHAR; listens, scenes: ARRAY ML OF SET; hp: ARRAY ML OF Handler; wakes: ARRAY ML OF INTEGER;
    (* the box (the event queue) *)
    qe, qv, qd: ARRAY MQ OF INTEGER; qa, qn, lost: INTEGER;
    (* rhythms and alarms, in game time *)
    rev, rper, rurm: ARRAY MR OF INTEGER; nr: INTEGER;
    aev, aval, awhen: ARRAY MA OF INTEGER; alive: ARRAY MA OF BOOLEAN;
    (* zones *)
    zx, zy, zw, zh, zev, zval: ARRAY MZ OF INTEGER; zsc: ARRAY MZ OF SET; zon: ARRAY MZ OF BOOLEAN; nz, zoneTapped: INTEGER;
    (* the finger *)
    x, y, xj, yj, dx, dy, tDown, touches, threshold: INTEGER; down, downBefore, moved, longGiven: BOOLEAN;
    (* Toor7-90: a finger moved by the keys: Press, Swipe *)
    gk, gi, gEnd, gsx, gsy, gdx, gdy: INTEGER;
    (* the tilt *)
    gx, gy, gz, gx0, gy0, gz0: INTEGER;
    (* the time *)
    w, h, tStart, tLast, tReal, tGame, frame, scene, inBack, fps, nf, tFps: INTEGER; step: REAL;
    paused, autoPause, stop, shown, logOn, started: BOOLEAN;

  (* ---------- the actors ---------- *)

  PROCEDURE Actor*(n: ARRAY OF CHAR; p: Handler; ev: SET): INTEGER;   (* lives in all the scenes; -1 = too many *)
    VAR i, l: INTEGER;
  BEGIN
    l := -1;
    IF nl < ML THEN
      l := nl; INC(nl);
      i := 0; WHILE (i < 15) & (n[i] # 0X) DO names[l, i] := n[i]; INC(i) END; names[l, i] := 0X;
      hp[l] := p; listens[l] := ev; scenes[l] := All; wakes[l] := 0
    END;
    RETURN l
  END Actor;

  PROCEDURE InScene*(l: INTEGER; s: SET);   (* actor l gets events only in the scenes s (it always gets Scene) *)
  BEGIN IF (l >= 0) & (l < nl) THEN scenes[l] := s END
  END InScene;

  PROCEDURE Listen*(l, ev: INTEGER);
  BEGIN IF (l >= 0) & (l < nl) THEN INCL(listens[l], ev) END
  END Listen;

  PROCEDURE Ignore*(l, ev: INTEGER);
  BEGIN IF (l >= 0) & (l < nl) THEN EXCL(listens[l], ev) END
  END Ignore;

  PROCEDURE Actors*(): INTEGER;
  BEGIN RETURN nl
  END Actors;

  PROCEDURE Wakeups*(l: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := 0; IF (l >= 0) & (l < nl) THEN r := wakes[l] END; RETURN r
  END Wakeups;

  PROCEDURE Name*(l: INTEGER; VAR s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0;
    IF (l >= 0) & (l < nl) THEN WHILE (i < LEN(s) - 1) & (names[l, i] # 0X) DO s[i] := names[l, i]; INC(i) END END;
    s[i] := 0X
  END Name;

  (* ---------- the box ---------- *)

  PROCEDURE Put0(ev, val, d: INTEGER);
    VAR k: INTEGER;
  BEGIN
    IF (ev < 0) OR (ev > 31) OR (qn = MQ) THEN INC(lost)
    ELSE k := (qa + qn) MOD MQ; qe[k] := ev; qv[k] := val; qd[k] := d; INC(qn)
    END
  END Put0;

  PROCEDURE Put*(ev, val: INTEGER);   (* to the actors that listen to ev and live in the current scene *)
  BEGIN Put0(ev, val, -1)
  END Put;

  PROCEDURE To*(l, ev, val: INTEGER);   (* only to actor l, whatever the scene *)
  BEGIN IF (l >= 0) & (l < nl) THEN Put0(ev, val, l) ELSE INC(lost) END
  END To;

  PROCEDURE Lost*(): INTEGER;
  BEGIN RETURN lost
  END Lost;

  PROCEDURE Log*(on: BOOLEAN);
  BEGIN logOn := on
  END Log;

  PROCEDURE LogEvent(ev, val, l: INTEGER);
  BEGIN
    Out.Int(frame, 6); Out.String("  ev "); Out.Int(ev, 2); Out.String(" val "); Out.Int(val, 1);
    Out.String(" -> "); Out.String(names[l]); Out.Ln
  END LogEvent;

  PROCEDURE Give(l, e, v: INTEGER);
  BEGIN INC(wakes[l]); IF logOn & (e # Tick) THEN LogEvent(e, v, l) END; hp[l](e, v)
  END Give;

  PROCEDURE Deliver;
    VAR n, e, v, d, l: INTEGER;
  BEGIN
    n := 0;
    WHILE (qn > 0) & (n < MaxDeliveries) DO
      e := qe[qa]; v := qv[qa]; d := qd[qa]; qa := (qa + 1) MOD MQ; DEC(qn); INC(n);
      IF d >= 0 THEN Give(d, e, v)
      ELSE
        FOR l := 0 TO nl - 1 DO
          IF (e IN listens[l]) & ((e = Scene) OR (scene IN scenes[l])) THEN Give(l, e, v) END
        END
      END
    END;
    IF qn > 0 THEN
      lost := lost + qn; qn := 0;
      Out.String("Motor2: too many events in one frame (a loop between actors?)"); Out.Ln
    END
  END Deliver;

  (* ---------- scenes, pause ---------- *)

  PROCEDURE SetScene*(s: INTEGER);
  BEGIN IF (s >= 0) & (s <= 31) THEN scene := s; Put(Scene, s) END
  END SetScene;

  PROCEDURE CurrentScene*(): INTEGER;
  BEGIN RETURN scene
  END CurrentScene;

  PROCEDURE Pause*(on: BOOLEAN);   (* the game time, the rhythms and the alarms stand still; Tick goes on (so that you can draw the pause) *)
  BEGIN paused := on
  END Pause;

  PROCEDURE Paused*(): BOOLEAN;
  BEGIN RETURN paused
  END Paused;

  PROCEDURE AutoPause*(on: BOOLEAN);   (* pause by itself when the app goes to the background *)
  BEGIN autoPause := on
  END AutoPause;

  (* ---------- rhythms and alarms (game time) ---------- *)

  PROCEDURE Rhythm*(ev, period: INTEGER);   (* ev every period ms; val = which time it is *)
  BEGIN
    IF (nr < MR) & (period > 0) THEN rev[nr] := ev; rper[nr] := period; rurm[nr] := tGame + period; INC(nr) END
  END Rhythm;

  PROCEDURE After*(ms, ev, val: INTEGER): INTEGER;   (* ev only once, after ms; returns the alarm (-1 = too many) *)
    VAR i, r: INTEGER;
  BEGIN
    r := -1; i := 0;
    WHILE (r < 0) & (i < MA) DO
      IF ~alive[i] THEN r := i; alive[i] := TRUE; aev[i] := ev; aval[i] := val; awhen[i] := tGame + ms END;
      INC(i)
    END;
    RETURN r
  END After;

  PROCEDURE Cancel*(a: INTEGER);
  BEGIN IF (a >= 0) & (a < MA) THEN alive[a] := FALSE END
  END Cancel;

  PROCEDURE Clocks;
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO nr - 1 DO
      IF tGame >= rurm[i] THEN
        Put(rev[i], rurm[i] DIV rper[i]); rurm[i] := rurm[i] + rper[i];
        IF rurm[i] <= tGame THEN rurm[i] := tGame + rper[i] END
      END
    END;
    FOR i := 0 TO MA - 1 DO
      IF alive[i] & (tGame >= awhen[i]) THEN alive[i] := FALSE; Put(aev[i], aval[i]) END
    END
  END Clocks;

  (* ---------- zones (buttons) ---------- *)

  PROCEDURE Zone*(zx0, zy0, zw0, zh0, ev, val: INTEGER; zscenes: SET): INTEGER;   (* -1 = too many *)
    VAR z: INTEGER;
  BEGIN
    z := -1;
    IF nz < MZ THEN
      z := nz; INC(nz);
      zx[z] := zx0; zy[z] := zy0; zw[z] := zw0; zh[z] := zh0; zev[z] := ev; zval[z] := val; zsc[z] := zscenes; zon[z] := TRUE
    END;
    RETURN z
  END Zone;

  PROCEDURE MoveZone*(z, zx0, zy0, zw0, zh0: INTEGER);
  BEGIN IF (z >= 0) & (z < nz) THEN zx[z] := zx0; zy[z] := zy0; zw[z] := zw0; zh[z] := zh0 END
  END MoveZone;

  PROCEDURE ZoneOn*(z: INTEGER; on: BOOLEAN);   (* a zone turned off does not answer *)
  BEGIN IF (z >= 0) & (z < nz) THEN zon[z] := on END
  END ZoneOn;

  PROCEDURE ZoneAt*(px, py: INTEGER): INTEGER;   (* the live zone of the current scene under the point (px, py); -1 = none *)
    VAR z, r: INTEGER;
  BEGIN
    r := -1; z := nz - 1;
    WHILE (r < 0) & (z >= 0) DO
      IF zon[z] & (scene IN zsc[z]) & (px >= zx[z]) & (px < zx[z] + zw[z]) & (py >= zy[z]) & (py < zy[z] + zh[z]) THEN r := z END;
      DEC(z)
    END;
    RETURN r
  END ZoneAt;

  PROCEDURE ZoneTapped*(): INTEGER;   (* the zone tapped in this frame; -1 = none *)
  BEGIN RETURN zoneTapped
  END ZoneTapped;

  (* ---------- the input ---------- *)

  PROCEDURE Calibrate*;   (* the tilt now becomes zero *)
  BEGIN gx0 := Screen.Read(7); gy0 := Screen.Read(8); gz0 := Screen.Read(9)
  END Calibrate;

  PROCEDURE Press*(px, py, ms: INTEGER);   (* as a finger that stays at (px, py) for so long; a new one in the same place stays longer *)
  BEGIN IF (gk = 1) & (gsx = px) & (gsy = py) THEN gEnd := tReal + ms ELSE gk := 1; gi := 0; gsx := px; gsy := py; gEnd := tReal + ms END
  END Press;

  PROCEDURE Swipe*(px, py, ddx, ddy: INTEGER);   (* as a finger that drags from (px, py) *)
  BEGIN gk := 2; gi := 0; gsx := px; gsy := py; gdx := ddx; gdy := ddy
  END Swipe;

  PROCEDURE Input;
    VAR c, f, xa, ya, z: INTEGER; isNew: BOOLEAN;
  BEGIN
    gx := Screen.Read(7); gy := Screen.Read(8); gz := Screen.Read(9);
    down := Screen.Read(0) # 0; dx := 0; dy := 0; zoneTapped := -1;
    c := Screen.Read(3); isNew := c # touches; touches := c;
    IF isNew THEN down := TRUE END;   (* Toor7-98: pressed and let go between two frames: it is down for this one *)
    xa := x; ya := y;
    IF down OR isNew THEN x := Screen.Read(1); y := Screen.Read(2); gk := 0
    ELSIF gk # 0 THEN
      INC(gi); isNew := gi = 1; down := TRUE;
      IF gk = 1 THEN x := gsx; y := gsy; IF (gi > 2) & (tReal - gEnd >= 0) THEN gk := 0; down := FALSE END
      ELSE c := gi - 1; IF c > 4 THEN c := 4 END; x := gsx + gdx * c DIV 4; y := gsy + gdy * c DIV 4; IF gi > 6 THEN gk := 0; down := FALSE END
      END
    END;
    IF isNew THEN
      Put(Touch, 0); xj := x; yj := y; tDown := tReal; moved := FALSE; longGiven := FALSE
    ELSIF down & downBefore THEN
      dx := x - xa; dy := y - ya;
      IF (dx # 0) OR (dy # 0) THEN Put(Drag, 0) END;
      IF ABS(x - xj) + ABS(y - yj) > threshold THEN moved := TRUE END;
      IF ~moved & ~longGiven & (tReal - tDown >= 600) THEN longGiven := TRUE; Put(Long, 0) END
    END;
    IF ~down & (downBefore OR isNew) THEN
      Put(Lift, tReal - tDown);
      IF ~moved & ~longGiven & (tReal - tDown < 450) THEN
        z := ZoneAt(x, y); zoneTapped := z;
        Put(Tap, z);
        IF z >= 0 THEN Put(zev[z], zval[z]) END
      END
    END;
    downBefore := down;
    f := Screen.Read(17); IF f # 0 THEN f := 1 END;
    IF f # inBack THEN
      inBack := f; Put(Background, f);
      IF (f = 1) & autoPause THEN paused := TRUE END
    END
  END Input;

  (* ---------- what the actors can ask ---------- *)

  PROCEDURE X*(): INTEGER;  BEGIN RETURN x END X;
  PROCEDURE Y*(): INTEGER;  BEGIN RETURN y END Y;
  PROCEDURE DX*(): INTEGER;  BEGIN RETURN dx END DX;
  PROCEDURE DY*(): INTEGER;  BEGIN RETURN dy END DY;
  PROCEDURE XDown*(): INTEGER;  BEGIN RETURN xj END XDown;   (* where the finger touched at the start *)
  PROCEDURE YDown*(): INTEGER;  BEGIN RETURN yj END YDown;
  PROCEDURE Down*(): BOOLEAN;  BEGIN RETURN down END Down;
  PROCEDURE Gx*(): INTEGER;  BEGIN RETURN gx END Gx;   (* the gravity, in thousandths of m/s2 *)
  PROCEDURE Gy*(): INTEGER;  BEGIN RETURN gy END Gy;
  PROCEDURE Gz*(): INTEGER;  BEGIN RETURN gz END Gz;
  PROCEDURE Ix*(): INTEGER;  BEGIN RETURN gx - gx0 END Ix;   (* against Calibrate *)
  PROCEDURE Iy*(): INTEGER;  BEGIN RETURN gy - gy0 END Iy;
  PROCEDURE Iz*(): INTEGER;  BEGIN RETURN gz - gz0 END Iz;

  PROCEDURE Raised*(): REAL;   (* the sine of the angle of the phone against the horizontal: 0 lying, 1 standing *)
    VAR n, r: REAL;
  BEGIN
    n := Math.sqrt(FLT(gy) * FLT(gy) + FLT(gz) * FLT(gz));
    IF n > 1.0 THEN r := FLT(gy) / n ELSE r := 0.5 END;
    RETURN r
  END Raised;

  PROCEDURE Width*(): INTEGER;  BEGIN RETURN w END Width;
  PROCEDURE Height*(): INTEGER;  BEGIN RETURN h END Height;
  PROCEDURE Step*(): REAL;  BEGIN RETURN step END Step;   (* 1.0 = a frame of 16 ms (in the pause too) *)
  PROCEDURE Time*(): INTEGER;  BEGIN RETURN tGame END Time;   (* game ms: without the pauses *)
  PROCEDURE RealTime*(): INTEGER;  BEGIN RETURN tReal END RealTime;   (* ms since the start, pauses included *)
  PROCEDURE Frame*(): INTEGER;  BEGIN RETURN frame END Frame;
  PROCEDURE Fps*(): INTEGER;  BEGIN RETURN fps END Fps;

  PROCEDURE Shown*;   (* the frame was already sent (graphics card): the engine does not call Screen.Show *)
  BEGIN shown := TRUE
  END Shown;

  PROCEDURE Stop*;
  BEGIN stop := TRUE
  END Stop;

  (* ---------- the loop ---------- *)

  PROCEDURE Run*;
    VAR f0, k, dt: INTEGER;
  BEGIN
    IF ~Screen.Open() THEN Out.String("Motor2: the window did not open (it works in Byz7 2 or newer)"); Out.Ln
    ELSE
      w := Screen.Width(); h := Screen.Height(); threshold := w DIV 40; IF threshold < 8 THEN threshold := 8 END;
      touches := Screen.Read(3); downBefore := FALSE; inBack := 0; Calibrate;
      tStart := Clock.Ms(); tLast := tStart; tReal := 0; tGame := 0; frame := 0; stop := FALSE; tFps := 0; nf := 0; fps := 0;
      Out.String("Motor2: "); Out.Int(nl, 0); Out.String(" actors, window "); Out.Int(w, 0); Out.String(" x ");
      Out.Int(h, 0); Out.Ln; Out.Flush;
      Put(Scene, scene);   (* the start: now there is a window *)
      WHILE ~stop & Screen.IsOpen() DO
        f0 := Clock.Ms(); dt := f0 - tLast; tLast := f0; tReal := f0 - tStart;
        IF dt > 100 THEN dt := 100 END;   (* after a long stop, the game does not jump *)
        IF ~paused THEN tGame := tGame + dt END;
        step := FLT(dt) / 16.0; IF step > 3.0 THEN step := 3.0 END; IF step < 0.2 THEN step := 0.2 END;
        shown := FALSE;
        Input;
        IF ~paused THEN Clocks END;
        Put(Tick, frame); Deliver;
        IF ~shown THEN Screen.Show END;
        INC(frame); INC(nf);
        IF tReal - tFps >= 1000 THEN fps := nf; nf := 0; tFps := tReal END;
        k := 16 - (Clock.Ms() - f0); IF k > 0 THEN Clock.Wait(k) END
      END;
      Out.String("Motor2: stopped after "); Out.Int(frame, 0); Out.String(" frames; lost messages: "); Out.Int(lost, 0); Out.Ln;
      FOR k := 0 TO nl - 1 DO
        Out.String("  "); Out.String(names[k]); Out.String(" woken "); Out.Int(wakes[k], 0); Out.String(" times"); Out.Ln
      END
    END
  END Run;

  PROCEDURE Init;
    VAR i: INTEGER;
  BEGIN
    gk := 0; nl := 0; qa := 0; qn := 0; lost := 0; nr := 0; nz := 0; scene := 0; zoneTapped := -1;
    FOR i := 0 TO MA - 1 DO alive[i] := FALSE END;
    logOn := FALSE; shown := FALSE; stop := FALSE; paused := FALSE; autoPause := TRUE; started := TRUE;
    step := 1.0; down := FALSE; downBefore := FALSE; moved := FALSE; longGiven := FALSE;
    x := 0; y := 0; xj := 0; yj := 0; dx := 0; dy := 0; tDown := 0; threshold := 12;
    gx0 := 0; gy0 := 0; gz0 := 0; frame := 0; tGame := 0; tReal := 0; fps := 0
  END Init;

BEGIN
  Init
END Motor2.
