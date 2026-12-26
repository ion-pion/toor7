s=open('/home/claude/k104/pixipogo/Synth9.Mod').read()
def rep(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:100]); s=s.replace(a,b)
rep('MODULE Synth9;  (* SYNTH Z7 9f','''MODULE Synth9;  (* SYNTH Z7 9g (26 Dec 2026, Toor7-105): for the synth written as text (SynthT1): every number of the sound can be given as it is, in ms and Hz (Get, Set,
     GetO, SetO), an oscillator can sound at a multiple of the note, a wave of noise, the fade of a held note, the vibrato over all of them; notes of any
     frequency that last as long as their key (Press, Let); a song given note by note (EvClear, EvAdd, EvDone, PlayEv). The screens below stay as they were.
   SYNTH Z7 9f''')
rep('    evT, evX, evY, evZ, evId: ARRAY MaxEv OF INTEGER; evOn: ARRAY MaxEv OF BOOLEAN;','''    evT, evX, evY, evZ, evId: ARRAY MaxEv OF INTEGER; evOn: ARRAY MaxEv OF BOOLEAN; evF: ARRAY MaxEv OF REAL;   (* evF: any frequency; 0 = the node evX evY evZ *)
    xAtk, xRel, xCut, xDly, xDeep, xFade: INTEGER; xStay, kFade: REAL; oMul: ARRAY NO OF REAL; vTop: ARRAY NV OF BOOLEAN; exact: BOOLEAN; rnd: INTEGER;   (* Toor7-105: ms, ms, Hz, ms, cents, ms (-1 = the old steps); what stays of a held note; the loop has no gap *)''')
rep('''      oStep[i] := Math.exp(FLT(oDetune[i]) / 1200.0 * Math.ln(2.0))
''','''      oStep[i] := Math.exp(FLT(oDetune[i]) / 1200.0 * Math.ln(2.0)) * oMul[i]
''')
rep('''    q := FLT(cutHz[cutI]); IF''','''    q := FLT(cutHz[cutI]); IF xCut > 0 THEN q := FLT(xCut) END; IF''')
rep('''IF dt > 0.02 THEN dt := 0.02 END;
''','''IF dt > 0.02 THEN dt := 0.02 END; IF xAtk > 0 THEN dt := FLT(xAtk) / 1000.0 END;
    IF xFade > 0 THEN kFade := 1.0 - Math.exp(-3.0 / (FLT(xFade) / 1000.0 * srR)) ELSE kFade := 0.0 END;
''')
rep('''    tLen := dt * srR; IF tLen''','''    IF xDly > 0 THEN dt := FLT(xDly) / 1000.0 END;
    tLen := dt * srR; IF tLen''')
rep('''IF dt > 0.3 THEN dt := 0.3 END
        END;''','''IF dt > 0.3 THEN dt := 0.3 END; IF xRel > 0 THEN dt := FLT(xRel) / 1000.0 END
        END;''')
rep('evZ[nEv] := z; evId[nEv] := id; INC(nEv)\n','evZ[nEv] := z; evId[nEv] := id; evF[nEv] := 0.0; INC(nEv)\n')
rep('vZ2[k] := 0.0; vLev[k] := level;','vZ2[k] := 0.0; vLev[k] := level; vTop[k] := FALSE;')
rep('''  PROCEDURE PlayStep;''','''  PROCEDURE NoteF(f: REAL; id: INTEGER);   (* any frequency, until NoteOff(id) *)
    VAR v: INTEGER;
  BEGIN
    IF (f > 10.0) & (f < 20000.0) THEN NoteOn(0, 0, 0, id); FOR v := 0 TO NV - 1 DO IF (vState[v] = 1) & (vId[v] = id) THEN vF[v] := f; vLev[v] := 0.62 END END; nf := f END   (* many at once: a little softer each *)
  END NoteF;

  PROCEDURE PlayOff;   (* the notes of the song that still sound end *)
    VAR v: INTEGER;
  BEGIN FOR v := 0 TO NV - 1 DO IF (vState[v] = 1) & (vId[v] >= idPlay) & (vId[v] < idKeys) THEN Fade(vId[v], FALSE) END END
  END PlayOff;

  PROCEDURE PlayStep;''')
rep('''      IF evOn[pbI] THEN NoteOn(''','''      IF evOn[pbI] & (evF[pbI] > 0.0) THEN NoteF(evF[pbI], evId[pbI] + idPlay) ELSIF evOn[pbI] THEN NoteOn(''')
rep('''    IF written - pbStart > recDur + SR DIV 10 THEN''','''    IF exact & loop & (recDur > 0) & (written - pbStart >= recDur) THEN PlayOff; pbStart := pbStart + recDur; pbI := 0
    ELSIF written - pbStart > recDur + SR DIV 10 THEN''')
rep('''lf := 0.02 * Math.sin(6.283185307179586 * lfoPhase)''','''lf := 0.02 * Math.sin(6.283185307179586 * lfoPhase); IF xDeep >= 0 THEN lf := lf * FLT(xDeep) * 0.0289 END''')
rep('''IF i = 0 THEN f := f * (1.0 + lf) END;''','''IF (i = 0) OR (xDeep >= 0) THEN f := f * (1.0 + lf) END;''')
rep('''            ELSE x := 4.0 * ABS(p - 0.5) - 1.0
''','''            ELSIF oWave[i] = 4 THEN rnd := (rnd * 5 + 12347) MOD 32749; x := FLT(rnd) / 16374.0 - 1.0   (* noise *)
            ELSE x := 4.0 * ABS(p - 0.5) - 1.0
''')
rep('''IF vEnv[v] > 1.0 THEN vEnv[v] := 1.0 END END
''','''IF vEnv[v] > 1.0 THEN vEnv[v] := 1.0 END; IF vTop[v] THEN vEnv[v] := vEnv[v] - atkStep END END;
          IF vEnv[v] >= 1.0 THEN vTop[v] := TRUE END; IF vTop[v] & (kFade > 0.0) THEN vEnv[v] := vEnv[v] + (xStay - vEnv[v]) * kFade END
''')
rep('''    IF s > 1.0 THEN s := 1.0 ELSIF s < -1.0 THEN s := -1.0 END;
''','''    IF s > 0.7 THEN s := (s - 0.7) / 0.3; s := 0.7 + 0.3 * s / (1.0 + s) ELSIF s < -0.7 THEN s := (-0.7 - s) / 0.3; s := -0.7 - 0.3 * s / (1.0 + s) END;   (* a chord bends softly instead of being cut *)
''')
rep('''ELSE Ad("TRI") END
  END WaveName;''','''ELSIF k = 3 THEN Ad("TRI") ELSE Ad("NOISE") END
  END WaveName;''')
rep('oWave[i] := (oWave[i] + 1) MOD 4 END;','oWave[i] := (oWave[i] + 1) MOD 5 END;')
for a in ('xCut','xAtk','xRel','xDly'): pass
rep('''    Row(30, y + p, "CUTOFF", cutI, 0, 6, 1, cyan); Clr; AdN(cutHz[cutI]);''','''    IF held = 30 THEN xCut := -1 ELSIF held = 32 THEN xAtk := -1 ELSIF held = 33 THEN xRel := -1 ELSIF held = 35 THEN xDly := -1 END;   (* the old sliders give the old steps again *)
    Row(30, y + p, "CUTOFF", cutI, 0, 6, 1, cyan); Clr; IF xCut > 0 THEN AdN(xCut) ELSE AdN(cutHz[cutI]) END;''')
rep('Clr; AdN(fib7[atkI]); Ad(" MS")','Clr; IF xAtk > 0 THEN AdN(xAtk) ELSE AdN(fib7[atkI]) END; Ad(" MS")'); rep('Clr; AdN(fib7[relI]); Ad(" MS")','Clr; IF xRel > 0 THEN AdN(xRel) ELSE AdN(fib7[relI]) END; Ad(" MS")')
rep('Clr; IF pv = 0 THEN AdN(250)','Clr; IF xDly > 0 THEN AdN(xDly) ELSIF pv = 0 THEN AdN(250)')
rep('''        FNr(h, oWave[i]); FNr(h, oDetune[i]); FNr(h, oVol[i]); File.Write(h, 10)
      END;
''','''        FNr(h, oWave[i]); FNr(h, oDetune[i]); FNr(h, oVol[i]); File.Write(h, 10)
      END;
      IF (xAtk > 0) OR (xRel > 0) OR (xCut > 0) OR (xDly > 0) OR (xDeep >= 0) OR (xFade > 0) THEN   (* Toor7-105: the numbers as they are; the older ones do not read these rows *)
        FStr(h, "T"); FNr(h, xAtk); FNr(h, xRel); FNr(h, xCut); FNr(h, xDly); FNr(h, xDeep); FNr(h, xFade); FNr(h, FLOOR(xStay * 100.0 + 0.5)); File.Write(h, 10)
      END;
      IF beats > 0 THEN FStr(h, "B"); FNr(h, beats); File.Write(h, 10) END;
      FStr(h, "M"); FOR i := 0 TO NO - 1 DO FNr(h, FLOOR(oMul[i] * 100.0 + 0.5)) END; File.Write(h, 10);
''')
rep('''          FStr(h, "N"); FNr(h, Ms(evT[i])); FNr''','''          IF evF[i] > 0.0 THEN FStr(h, "F"); FNr(h, Ms(evT[i])); FNr(h, FLOOR(evF[i] * 100.0 + 0.5)); FNr(h, Ms(d)); File.Write(h, 10) ELSE
          FStr(h, "N"); FNr(h, Ms(evT[i])); FNr''')
rep('''FNr(h, evZ[i]); FNr(h, Ms(d)); File.Write(h, 10)
        END''','''FNr(h, evZ[i]); FNr(h, Ms(d)); File.Write(h, 10) END
        END''')
rep('''  PROCEDURE PutEv(tt: INTEGER; on: BOOLEAN; x, y, z, id: INTEGER);''','''  PROCEDURE PutEv(tt: INTEGER; on: BOOLEAN; x, y, z, id: INTEGER; f: REAL);''')
rep('''        evId[i] := evId[i - 1]; DEC(i)''','''        evId[i] := evId[i - 1]; evF[i] := evF[i - 1]; DEC(i)''')
rep('evZ[i] := z; evId[i] := id; INC(nEv)','evZ[i] := z; evId[i] := id; evF[i] := f; INC(nEv)')
rep('''PutEv(Es(nr[0]), TRUE, nr[1], nr[2], nr[3], 10 + note);''','''PutEv(Es(nr[0]), TRUE, nr[1], nr[2], nr[3], 10 + note, 0.0);''')
rep('''            PutEv(Es(nr[0] + nr[4]), FALSE, 0, 0, 0, 10 + note);''','''            PutEv(Es(nr[0] + nr[4]), FALSE, 0, 0, 0, 10 + note, 0.0);''')
rep('''          ELSIF onlySound THEN   (* LoadSound''','''          ELSIF (tag = "B") & (k >= 1) THEN IF ~onlySound THEN beats := nr[0] END
          ELSIF (tag = "T") & (k >= 7) THEN xAtk := nr[0]; xRel := nr[1]; xCut := nr[2]; xDly := nr[3]; xDeep := nr[4]; xFade := nr[5]; xStay := FLT(nr[6]) / 100.0
          ELSIF (tag = "M") & (k >= NO) THEN FOR i := 0 TO NO - 1 DO IF (nr[i] > 0) & (nr[i] < 6400) THEN oMul[i] := FLT(nr[i]) / 100.0 END END
          ELSIF ~onlySound & (tag = "F") & (k >= 3) & (nr[0] >= 0) & (nr[2] > 0) THEN
            PutEv(Es(nr[0]), TRUE, 0, 0, 0, 10 + note, FLT(nr[1]) / 100.0); PutEv(Es(nr[0] + nr[2]), FALSE, 0, 0, 0, 10 + note, 0.0);
            IF Es(nr[0] + nr[2]) > recDur THEN recDur := Es(nr[0] + nr[2]) END; INC(note)
          ELSIF onlySound THEN   (* LoadSound''')
rep('''Edges(oWave[i], 0, 3)''','''Edges(oWave[i], 0, 4)''')
rep('''      IF ~onlySound THEN Silence; recState := 0; nEv := 0; recDur := 0 END; note := 0;''','''      IF ~onlySound THEN Silence; recState := 0; nEv := 0; recDur := 0; exact := FALSE; beats := 0 END; note := 0; Plain;''')
rep('''  PROCEDURE Edges(''','''  PROCEDURE Plain;   (* the old steps, every oscillator at the note itself *)
    VAR i: INTEGER;
  BEGIN xAtk := -1; xRel := -1; xCut := -1; xDly := -1; xDeep := -1; xFade := -1; xStay := 0.0; FOR i := 0 TO NO - 1 DO oMul[i] := 1.0 END
  END Plain;

  PROCEDURE Edges(''')
rep('''evZ[nEv] := 0; evId[nEv] := vId[i]; INC(nEv)''','''evZ[nEv] := 0; evId[nEv] := vId[i]; evF[nEv] := 0.0; INC(nEv)''')
rep('''          IF b = ORD("N") THEN INC(note) END;''','''          IF (b = ORD("N")) OR (b = ORD("F")) THEN INC(note) END;''')
rep('''  BEGIN
    fib7[0] := 8;''','''  BEGIN
    Plain; exact := FALSE; beats := 0; kFade := 0.0; rnd := 7;
    fib7[0] := 8;''')
rep('''  PROCEDURE Rate*(): INTEGER;''','''  (* ---------- for the synth written as text (SynthT1), Toor7-105 ---------- *)

  PROCEDURE Close2(VAR tb: ARRAY OF INTEGER; n, v: INTEGER): INTEGER;   (* the old step nearest to v *)
    VAR i, r: INTEGER;
  BEGIN r := 0; FOR i := 1 TO n DO IF ABS(tb[i] - v) < ABS(tb[r] - v) THEN r := i END END
    RETURN r
  END Close2;

  PROCEDURE Get*(k: INTEGER): INTEGER;   (* 0 the filter (0 low 1 high 2 band) 1 its Hz 2 how sharp 3 attack ms 4 release ms 5 vibrato Hz 6 how deep, cents 7 echo ms 8 again % 9 its part % 10 volume 11 fade ms (0 = none) 12 what stays % *)
    VAR v: INTEGER;
  BEGIN v := 0;
    IF k = 0 THEN v := fType ELSIF k = 1 THEN IF xCut > 0 THEN v := xCut ELSE v := cutHz[cutI] END ELSIF k = 2 THEN v := res
    ELSIF k = 3 THEN IF xAtk > 0 THEN v := xAtk ELSE v := fib7[atkI]; IF v > 20 THEN v := 20 END END ELSIF k = 4 THEN IF xRel > 0 THEN v := xRel ELSE v := fib7[relI] END
    ELSIF k = 5 THEN v := lfo ELSIF k = 6 THEN IF xDeep >= 0 THEN v := xDeep ELSE v := 34 END
    ELSIF k = 7 THEN IF xDly > 0 THEN v := xDly ELSIF pisano[dlyStep] = 0 THEN v := 250 ELSE v := pisano[dlyStep] * 500 DIV 6 END
    ELSIF k = 8 THEN v := fbk ELSIF k = 9 THEN v := mix ELSIF k = 10 THEN v := vol ELSIF k = 11 THEN IF xFade > 0 THEN v := xFade END ELSIF k = 12 THEN v := FLOOR(xStay * 100.0 + 0.5) END
    RETURN v
  END Get;

  PROCEDURE Set*(k, v: INTEGER);   (* then Done *)
  BEGIN
    IF k = 0 THEN Edges(v, 0, 2); fType := v ELSIF k = 1 THEN Edges(v, 40, 16000); xCut := v; cutI := Close2(cutHz, 6, v) ELSIF k = 2 THEN Edges(v, 1, 20); res := v
    ELSIF k = 3 THEN Edges(v, 1, 5000); xAtk := v; atkI := Close2(fib7, 6, v) ELSIF k = 4 THEN Edges(v, 1, 8000); xRel := v; relI := Close2(fib7, 6, v)
    ELSIF k = 5 THEN Edges(v, 0, 60); lfo := v ELSIF k = 6 THEN Edges(v, 0, 1200); xDeep := v ELSIF k = 7 THEN Edges(v, 1, 650); xDly := v
    ELSIF k = 8 THEN Edges(v, 0, 95); fbk := v ELSIF k = 9 THEN Edges(v, 0, 100); mix := v ELSIF k = 10 THEN Edges(v, 0, 100); vol := v
    ELSIF k = 11 THEN Edges(v, 0, 20000); xFade := v ELSIF k = 12 THEN Edges(v, 0, 100); xStay := FLT(v) / 100.0 END
  END Set;

  PROCEDURE GetO*(i, k: INTEGER): INTEGER;   (* oscillator i (0 .. 6): 0 on 1 its wave (sine saw square triangle noise) 2 how many times the note, in hundredths 3 cents 4 how loud *)
    VAR v: INTEGER;
  BEGIN v := 0; IF k = 0 THEN IF oOn[i] THEN v := 1 END ELSIF k = 1 THEN v := oWave[i] ELSIF k = 2 THEN v := FLOOR(oMul[i] * 100.0 + 0.5) ELSIF k = 3 THEN v := oDetune[i] ELSE v := oVol[i] END
    RETURN v
  END GetO;

  PROCEDURE SetO*(i, k, v: INTEGER);
  BEGIN IF (i >= 0) & (i < NO) THEN
      IF k = 0 THEN oOn[i] := v # 0 ELSIF k = 1 THEN Edges(v, 0, 4); oWave[i] := v ELSIF k = 2 THEN Edges(v, 5, 3200); oMul[i] := FLT(v) / 100.0 ELSIF k = 3 THEN Edges(v, -100, 100); oDetune[i] := v ELSE Edges(v, 0, 100); oVol[i] := v END
    END
  END SetO;

  PROCEDURE Done*; BEGIN Adjust END Done;

  PROCEDURE Press*(f: REAL; id: INTEGER); BEGIN NoteF(f, idKeys + id) END Press;   (* id 0 .. 999, until Let(id) *)
  PROCEDURE Let*(id: INTEGER); BEGIN NoteOff(idKeys + id) END Let;
  PROCEDURE Hush*; BEGIN Silence END Hush;

  PROCEDURE Voice*(v: INTEGER): REAL;   (* the frequency that voice v holds now; 0 = none *)
    VAR f: REAL;
  BEGIN f := 0.0; IF (v < NV) & (vState[v] = 1) THEN f := vF[v] END
    RETURN f
  END Voice;

  PROCEDURE Wave*(i: INTEGER): INTEGER; BEGIN RETURN wave[(waveW + i) MOD 512] END Wave;   (* the last 512 samples *)

  PROCEDURE EvClear*; BEGIN nEv := 0; recDur := 0 END EvClear;

  PROCEDURE EvAdd*(a, b: INTEGER; f: REAL; id: INTEGER);   (* a note from a to b (samples); id 0 .. 3999, the same for the same note *)
  BEGIN IF (nEv < MaxEv - 1) & (b > a) THEN PutEv(a, TRUE, 0, 0, 0, id, f); PutEv(b, FALSE, 0, 0, 0, id, 0.0) END
  END EvAdd;

  PROCEDURE EvDone*(dur: INTEGER);   (* all are in; the song may be playing: what is no longer in it fades *)
    VAR i, v: INTEGER; there: BOOLEAN;
  BEGIN recDur := dur; exact := TRUE;
    IF recState = 2 THEN pbI := 0; WHILE (pbI < nEv) & (evT[pbI] <= written - pbStart) DO INC(pbI) END;
      FOR v := 0 TO NV - 1 DO IF (vState[v] = 1) & (vId[v] >= idPlay) & (vId[v] < idKeys) THEN there := FALSE; FOR i := pbI TO nEv - 1 DO IF ~evOn[i] & (evId[i] + idPlay = vId[v]) THEN there := TRUE END END; IF ~there THEN Fade(vId[v], FALSE) END END END
    END
  END EvDone;

  PROCEDURE PlayEv*(on: BOOLEAN);
  BEGIN IF on THEN PlayOff; recState := 2; pbStart := written; pbI := 0; plPlace := 0; seqRuns := FALSE ELSE IF recState = 2 THEN recState := 0; Silence END END
  END PlayEv;

  PROCEDURE Pos*(): INTEGER;   (* where the song is, as it is heard, in samples; -1 = it does not play *)
    VAR p: INTEGER;
  BEGIN p := -1; IF recState = 2 THEN p := Screen.Read(22) - pbStart; IF p < 0 THEN IF exact & loop & (recDur > 0) THEN p := p + recDur ELSE p := 0 END END END
    RETURN p
  END Pos;

  PROCEDURE EvN*(): INTEGER; BEGIN RETURN nEv END EvN;
  PROCEDURE EvMs*(i: INTEGER): INTEGER; BEGIN RETURN Ms(evT[i]) END EvMs;
  PROCEDURE EvEnd*(i: INTEGER): INTEGER;   (* when note i ends, in ms; -1 = event i is not the beginning of one *)
    VAR j, r: INTEGER;
  BEGIN r := -1; IF evOn[i] THEN j := i + 1; r := recDur; WHILE j < nEv DO IF ~evOn[j] & (evId[j] = evId[i]) THEN r := evT[j]; j := nEv ELSE INC(j) END END; r := Ms(r) END
    RETURN r
  END EvEnd;
  PROCEDURE EvHz*(i: INTEGER): REAL; BEGIN RETURN evF[i] END EvHz;   (* 0 = a node of the cube: *)
  PROCEDURE EvNode*(i: INTEGER): INTEGER; BEGIN RETURN evX[i] + 7 * evY[i] + 49 * evZ[i] END EvNode;

  PROCEDURE SavePlace*(n: INTEGER): BOOLEAN; BEGIN Save(n); RETURN message < 3 END SavePlace;
  PROCEDURE LoadPlace*(n: INTEGER): BOOLEAN; BEGIN Load(n); plPlace := 0; RETURN message = 5 END LoadPlace;

  PROCEDURE Rate*(): INTEGER;''')
rep('  TYPE Source* = PROCEDURE (): INTEGER;\n\n  VAR','  TYPE Source* = PROCEDURE (): INTEGER;\n\n  VAR beats*: INTEGER;   (* Toor7-105: the tempo of the song in a place (SynthT1); 0 = it has none *)\n   ')
rep('  PROCEDURE SavePlace*(n: INTEGER)','  PROCEDURE Beats*(t: INTEGER); BEGIN beats := t END Beats;\n\n  PROCEDURE SavePlace*(n: INTEGER)')
rep('idPlay = 1000; idGame = 9000;','idPlay = 1000; idKeys = 7000; idGame = 9000;')
open('/home/claude/w5/pix/Synth9.Mod','w').write(s)
