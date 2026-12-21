MODULE ZyN7Dom12;  (* ZYN7 DOM 12 (2 Dec 2026): on ZyN7v7: the console is opened and written by the engine (OpenOut,
     OutByte, CloseOut): on the phone the handle of a file opened here did not work in the engine, so it stayed empty.
   ZYN7 DOM 11 (2 Dec 2026): the console is closed before the page is written: on the phone only
     one file is written at a time, so the console stayed empty.
   ZYN7 DOM 10 (2 Dec 2026): a tap or a fetch that came writes after what the page wrote in the
     console, no longer over it (Pion saw nora:jsconsole empty).
   ZYN7 DOM 9 (2 Dec 2026): await in a tap. A tap whose listener waits (await) for a fetch: when
     the answer came, the page runs again from the start with the answers ready, and the taps of the page again, in
     their order (kept as the way to the node from the document); so the listener goes on past its await. The run
     again keeps the scripts from elsewhere (it did not before).
   ZYN7 DOM 8 (2 Dec 2026): the CSS of files from elsewhere too (<link rel="stylesheet">, at most
     4, not those of fonts or for print): they are asked with the scripts (Needs, zsNN.js) and Full reads them before
     the scripts run. Only the selectors of the rules that hide or show are kept.
   ZYN7 DOM 7 (2 Dec 2026): CSS, the part that hides and shows. The rules of the page's <style>
     (also those in @media for a phone's screen) with display: none or visibility: hidden hide what they choose, and
     display: block (or another) shows it again; the stronger selector wins (#id over .class over a tag), then the
     later one; the element's own style is stronger still. The rules are judged when the page is written, so a class
     that JavaScript puts or takes away (classList.toggle) hides or shows at once. A page without scripts but with such
     CSS goes through ZyN7Dom too. Not yet: the CSS of files from elsewhere, :hover, :not, + and ~.
   ZYN7 DOM 6 (2 Dec 2026): JSON.parse, and fetch: a page's fetch(url) gives a promise; Nora fetches the
     address over her HTTPS (Fetches, FetchUrl), FetchCame settles the promise with a response (ok, status, text(),
     json()); the page's .then run, and the page is written again if they changed it.
   ZYN7 DOM 5 (2 Dec 2026): on ZyN7v5; Map and Set (NativeLib, 700 .. 717).
   ZYN7 DOM 4 (2 Dec 2026): on ZyN7v4.
   ZYN7 DOM 3 (1 Dec 2026): ZyN7Dom2 on ZyN7v3 (class, regular expressions, promises, async).
   ZYN7 DOM 2 (1 Dec 2026): step 3, the scripts a page loads from elsewhere. Pion: "go on to 3".
     Page runs what is written in the page and remembers the scripts from elsewhere (Needs, NeedUrl; ads and counters of
     visitors are left out, and at most 12); Nora fetches them into zs00.js, zs01.js ... over her own HTTPS while you
     already read the page; then Full runs the page again from the start, every script in its order, and Nora shows the
     page as they left it.
   ZYN7 DOM 1 (1 Dec 2026): the page as objects, for ZyN7v2, the JavaScript engine of Ozana (step 2).
     The page's HTML becomes a tree of nodes: objects of the kind oElem of ZyN7v2, whose tag, attributes, children,
     parent, style and event listeners are kept in properties whose names start with # (JavaScript cannot write them as
     a.b). ZyN7v2 asks this module for the properties and the methods of such objects (Hooks). The page's own scripts
     run, in order (those written in it; those it loads from elsewhere: step 3), then DOMContentLoaded and load, then the
     timers (setTimeout, setInterval, requestAnimationFrame) in the order they are due, on a clock of their own, up to
     5 seconds. The tree is written back as HTML for Nora: what JavaScript hid is left out, a script is left out, and
     an element that listens for a tap becomes a link nora:jsclick?PAGE.N: Click runs its listeners (bubbling up to the
     document and the window) and writes the page again; a real link tapped goes on as a link.
     document: getElementById, querySelector(All) (tag, #id, .class, [attr], [attr=v], ^= $= *= ~=, descendants, >,
       commas, :first-child, :last-child), getElementsByTagName/ClassName/Name, createElement, createTextNode,
       createDocumentFragment, body, head, documentElement, title, cookie, readyState, currentScript, write.
     an element: tagName, id, className, classList, textContent, innerText, innerHTML and outerHTML (read and written),
       style (display: none hides it), dataset, value, hidden, href, src ..., children, childNodes, parentNode, the
       siblings, appendChild, removeChild, insertBefore, replaceChild, append, prepend, before, after, replaceWith,
       remove, cloneNode, closest, matches, contains, get/set/remove/has/toggleAttribute, insertAdjacentHTML,
       addEventListener, click.
     the window: setTimeout, setInterval, requestAnimationFrame, location (href, host, pathname ...; written: the page
       goes there), navigator, localStorage, sessionStorage, alert (into the console), matchMedia, getComputedStyle,
       encodeURIComponent, performance.now.
     Use: Page(html, out, console, url): 0 nothing changed, 1 the page is in out, 2 go to Target;
          Click(page, n, out, console): the same after a tap.
   Pion & Claude, 1.12.2026 *)

  IMPORT File, ZyN7v7;

  CONST
    (* as in ZyN7v2 *)
    kU = 0; kNull = 1; kB = 2; kI = 3; kR = 4; kS = 5; kO = 6; kF = 7; kNaN = 8; kInf = 9;
    oPlain = 0; oArr = 1; oFun = 2; oScope = 3; oErr = 4; oElem = 5;
    cNone = 0; cThrow = 4;
    noStr = -1000000000;
    NNEED = 12;
    NFETCH = 16; FANS = 12000; NCSS = 600; CSSB = 400000; CSSSEL = 60000; NCSSF = 4;   (* fetch(...) of a page, at most *)   (* scripts from elsewhere, at most *)   (* "no string" (a string may be < 0: an atom) *)
    HB = 4000000; HOB = 3000000;   (* the page as it came (and what innerHTML added after it); the page written back *)
    (* the flags of tags (tagFlag): sums of these *)
    fVoid = 1; fRaw = 2; fClosesP = 4; fLi = 8; fUlOl = 16; fDtDd = 32; fDl = 64; fTr = 128; fTableBox = 256; fCell = 512;
    fOpt = 1024; fHide = 2048; fP = 4096; fButton = 8192; fRc = 16384;
    (* the DOM: properties (domId < 600) and methods (600 ..) *)
    dTagName = 1; dNodeName = 2; dNodeType = 3; dId = 4; dClassName = 5; dTextContent = 6; dInnerText = 7; dInnerHTML = 8;
    dOuterHTML = 9; dChildren = 10; dChildNodes = 11; dFirstChild = 12; dLastChild = 13; dFirstEl = 14; dLastEl = 15;
    dParentNode = 16; dParentEl = 17; dNextSib = 18; dPrevSib = 19; dNextEl = 20; dPrevEl = 21; dChildCount = 22;
    dStyle = 23; dClassList = 24; dValue = 25; dAttrStr = 26; dTitle = 28; dHidden = 33; dChecked = 34; dDisabled = 35;
    dNodeValue = 36; dBody = 38; dHead = 39; dDocEl = 40; dReadyState = 41; dCookie = 42; dURL = 43; dOwnerDoc = 44;
    dConnected = 45; dDataset = 46; dLocation = 48; dDefaultView = 49; dCurScript = 50; dSelected = 51; dTextLen = 52;
    xGetById = 600; xQuery = 601; xQueryAll = 602; xByTag = 603; xByClass = 604; xCreate = 605; xCreateText = 606;
    xAppend = 607; xRemoveChild = 608; xInsertBefore = 609; xReplaceChild = 610; xSetAttr = 611; xGetAttr = 612;
    xRemoveAttr = 613; xHasAttr = 614; xListen = 615; xUnlisten = 616; xRemove = 617; xAppendN = 618; xPrepend = 619;
    xClosest = 620; xMatches = 621; xContains = 622; xHasKids = 623; xClone = 624; xWrite = 625; xWriteln = 626;
    xFragment = 627; xClick = 628; xAdjacent = 630; xAfter = 631; xBefore = 632; xReplaceWith = 633; xNoop = 634;
    xRect = 636; xToggleAttr = 639; xGetByName = 640;
    xClsAdd = 650; xClsRemove = 651; xClsToggle = 652; xClsHas = 653;
    xPrevent = 660; xStop = 661; xStopNow = 662;
    xTimeout = 670; xInterval = 671; xClear = 672; xFrame = 674; xAlert = 675; xComputed = 676;
    xGetItem = 677; xSetItem = 678; xRemoveItem = 679; xClearItems = 680; xMicro = 681; xEncURI = 682; xDecURI = 683;
    xMedia = 684; xConfirm = 685; xPrompt = 686; xNow = 688; xAssign = 690;

  VAR
    hb: ARRAY HB OF CHAR; hn, hTop: INTEGER;   (* the page as it came; hTop: where innerHTML writes next *)
    hob: ARRAY HOB OF CHAR; hon: INTEGER;
    tagFlag, domId: ARRAY ZyN7v7.MA OF INTEGER;
    aTag, aKids, aAttrs, aParent, aText, aOn, aStyle, aDoc, aHText, aFrag, aEl, aValue, aClass, aId, aOnclick, aStop, aStopNow,
    aTimers, aCookie, aStyleA, aType, aTarget, aCurTarget, aPrevented, aHidden, aClick, aFn, aDue, aEvery, aTid, aDead,
    aDisplay, aNone, aHref, aRole, aButtonW, aLabel, aTitle, aSrc, aBody, aHead, aHtml, aScript, aLocation,
    aInput, aName2, aCurScript, aState, aUrl: INTEGER;
    document, zGen, vnow, timerSeq, runs, pageUrl, curScript, docState: INTEGER;
    dirty, anyDelegate: BOOLEAN;
    tb: ARRAY 20000 OF CHAR;   (* a line being made *)
    conH: INTEGER;   (* the console of the page *)
    fUrl: ARRAY NFETCH, 600 OF CHAR; fBody: ARRAY NFETCH, 2000 OF CHAR; fPost: ARRAY NFETCH OF BOOLEAN; fN: INTEGER;
    fAns: ARRAY NFETCH, FANS OF CHAR; fAnsN, fSt: ARRAY NFETCH OF INTEGER; fCame: INTEGER;   (* the answers that came: kept, so the page can run again *)
    cssB: ARRAY CSSB OF CHAR; cssSel: ARRAY CSSSEL OF CHAR; cssN, cssR, cssStr, aCss, cssF: INTEGER;   (* cssF: CSS files asked *)   (* the CSS of the page: its text; the rules that show or hide *)
    cFrom, cTo, cDisp, cSpec: ARRAY NCSS OF INTEGER;   (* a rule: its selector cssB[cFrom .. cTo), 1 hides, 2 shows; how strong *)
    tapP: ARRAY 64, 48 OF INTEGER; tapL: ARRAY 64 OF INTEGER; tapN: INTEGER;   (* the taps of this page (paths from the document) *)
    fullDone: BOOLEAN;   (* Full ran: when the page runs again, with the scripts from elsewhere *)
    fMiss: BOOLEAN; pUrl: ARRAY 600 OF CHAR;   (* an await of the page load found a fetch still waiting; the address of the page *)
    needUrl: ARRAY NNEED, 600 OF CHAR; needN: INTEGER; full, have: BOOLEAN;   (* the scripts from elsewhere (step 3) *)



  (* ---------- ZyN7 v2: the page as objects (the DOM) ---------- *)

  PROCEDURE Room;   (* before work that does not stop to collect: collect now if memory is low *)
  BEGIN
    IF ~ZyN7v7.noGc & (((ZyN7v7.oFreeL < 0) & (ZyN7v7.no > ZyN7v7.MO - 8000)) OR ((ZyN7v7.pFreeL < 0) & (ZyN7v7.np > ZyN7v7.MP - 40000)) OR (ZyN7v7.scTop > ZyN7v7.SA - 200000)
        OR ((ZyN7v7.sFree < 0) & (ZyN7v7.ns > ZyN7v7.MS - 4000))) THEN ZyN7v7.Gc
    END
  END Room;

  PROCEDURE Bit(f, b: INTEGER): BOOLEAN;   (* the flag b (1, 2, 4 ...) is in f *)
  BEGIN RETURN (f DIV b) MOD 2 = 1
  END Bit;

  PROCEDURE ObjOf(o, key: INTEGER): INTEGER;   (* the object in o's own property key; -1 *)
    VAR p, r: INTEGER;
  BEGIN
    r := -1; IF o >= 0 THEN p := ZyN7v7.FindOwn(o, key); IF (p >= 0) & (ZyN7v7.pK[p] = kO) THEN r := ZyN7v7.pI[p] END END
    RETURN r
  END ObjOf;

  PROCEDURE IsEl(k, i: INTEGER): BOOLEAN;   (* a node of the page (element, text, document, fragment) *)
  BEGIN RETURN (k = kO) & (i >= 0) & (i < ZyN7v7.no) & (ZyN7v7.oK[i] = oElem)
  END IsEl;

  PROCEDURE TagOf(e: INTEGER): INTEGER;   (* the atom of e's tag (small letters); #text, #document, #fragment *)
    VAR p, t: INTEGER;
  BEGIN
    t := 0; p := ZyN7v7.FindOwn(e, aTag); IF (p >= 0) & (ZyN7v7.pK[p] = kS) & (ZyN7v7.pI[p] < 0) THEN t := -ZyN7v7.pI[p] - 1 END
    RETURN t
  END TagOf;

  PROCEDURE IsElement(e: INTEGER): BOOLEAN;   (* an element: not text, not the document, not a fragment *)
    VAR t: INTEGER;
  BEGIN t := TagOf(e)
    RETURN (t # aHText) & (t # aDoc) & (t # aFrag) & (t # 0)
  END IsElement;

  PROCEDURE FlagOf(e: INTEGER): INTEGER;
    VAR t: INTEGER;
  BEGIN t := TagOf(e)
    RETURN tagFlag[t]
  END FlagOf;

  PROCEDURE ParentOf(e: INTEGER): INTEGER;
  BEGIN RETURN ObjOf(e, aParent)
  END ParentOf;

  PROCEDURE NewNode(tag: INTEGER): INTEGER;   (* a new node; the caller keeps it (noGc, or on the stack) *)
    VAR o: INTEGER;
  BEGIN o := ZyN7v7.NewObj(oElem, ZyN7v7.objectProto); ZyN7v7.PushO(o); ZyN7v7.SetOwn(o, aTag, kS, ZyN7v7.AtomStr(tag), 0.0); ZyN7v7.Drop(1)
    RETURN o
  END NewNode;

  PROCEDURE KidsOf(e: INTEGER): INTEGER;   (* the array of e's children, made when there is none *)
    VAR a: INTEGER;
  BEGIN
    a := ObjOf(e, aKids);
    IF a < 0 THEN a := ZyN7v7.NewObj(oArr, ZyN7v7.arrayProto); ZyN7v7.PushO(a); ZyN7v7.SetOwn(e, aKids, kO, a, 0.0); ZyN7v7.Drop(1) END
    RETURN a
  END KidsOf;

  PROCEDURE KidCount(e: INTEGER): INTEGER;
    VAR a, n: INTEGER;
  BEGIN a := ObjOf(e, aKids); IF a < 0 THEN n := 0 ELSE n := ZyN7v7.oLen[a] END
    RETURN n
  END KidCount;

  PROCEDURE Unlink(c: INTEGER);   (* c leaves its parent *)
    VAR par, a: INTEGER; gone: BOOLEAN;
  BEGIN
    par := ObjOf(c, aParent);
    IF par >= 0 THEN
      a := ObjOf(par, aKids); IF a >= 0 THEN gone := ZyN7v7.ArrRemove(a, kO, c) END;
      ZyN7v7.DelOwn(c, aParent); dirty := TRUE
    END
  END Unlink;

  PROCEDURE Inside(e, anc: INTEGER): BOOLEAN;   (* e is anc, or inside it *)
    VAR n: INTEGER;
  BEGIN
    n := 0; WHILE (e >= 0) & (e # anc) & (n < 2000) DO e := ObjOf(e, aParent); INC(n) END
    RETURN (e = anc) & (e >= 0)
  END Inside;

  PROCEDURE Attach(par, c, before: INTEGER);   (* c becomes a child of par, before the child before (-1: last) *)
    VAR a: INTEGER;
  BEGIN
    IF (c >= 0) & (par >= 0) & ~Inside(par, c) THEN
      Unlink(c); a := KidsOf(par);
      IF (before < 0) OR ~ZyN7v7.ArrInsert(a, kO, before, kO, c) THEN ZyN7v7.ArrPush(a, kO, c, 0.0) END;
      ZyN7v7.SetOwn(c, aParent, kO, par, 0.0); dirty := TRUE
    END
  END Attach;

  PROCEDURE ClearKids(e: INTEGER);
    VAR a, p: INTEGER;
  BEGIN
    a := ObjOf(e, aKids);
    IF a >= 0 THEN
      p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF ZyN7v7.pK[p] = kO THEN ZyN7v7.DelOwn(ZyN7v7.pI[p], aParent) END; p := ZyN7v7.pNext[p] END;
      ZyN7v7.SetLen(a, 0); dirty := TRUE
    END
  END ClearKids;

  PROCEDURE KidAt(e, k: INTEGER): INTEGER;   (* child k; k < 0 from the end; -1 *)
    VAR a, p, r: INTEGER;
  BEGIN
    r := -1; a := ObjOf(e, aKids);
    IF a >= 0 THEN
      IF k < 0 THEN k := ZyN7v7.oLen[a] + k END;
      IF (k >= 0) & (k < ZyN7v7.oLen[a]) THEN p := ZyN7v7.ArrGet(a, k); IF (p >= 0) & (ZyN7v7.pK[p] = kO) THEN r := ZyN7v7.pI[p] END END
    END
    RETURN r
  END KidAt;

  PROCEDURE Sibling(e, dir: INTEGER; elOnly: BOOLEAN): INTEGER;   (* the next (dir 1) or the one before (-1); -1 *)
    VAR par, a, p, prev, r: INTEGER; found: BOOLEAN;
  BEGIN
    r := -1; par := ObjOf(e, aParent); a := ObjOf(par, aKids);
    IF a >= 0 THEN
      p := ZyN7v7.oFirst[a]; prev := -1; found := FALSE;
      WHILE (p >= 0) & ~found DO
        IF (ZyN7v7.pK[p] = kO) & (ZyN7v7.pI[p] = e) THEN found := TRUE; IF dir < 0 THEN r := prev END
        ELSIF (ZyN7v7.pK[p] = kO) & (~elOnly OR IsElement(ZyN7v7.pI[p])) THEN prev := ZyN7v7.pI[p]
        END;
        p := ZyN7v7.pNext[p]
      END;
      IF found & (dir > 0) THEN
        WHILE (p >= 0) & (r < 0) DO IF (ZyN7v7.pK[p] = kO) & (~elOnly OR IsElement(ZyN7v7.pI[p])) THEN r := ZyN7v7.pI[p] END; p := ZyN7v7.pNext[p] END
      END
    END
    RETURN r
  END Sibling;

  PROCEDURE ElKid(e: INTEGER; last: BOOLEAN): INTEGER;   (* the first (last) child that is an element; -1 *)
    VAR a, p, r: INTEGER;
  BEGIN
    r := -1; a := ObjOf(e, aKids);
    IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF (ZyN7v7.pK[p] = kO) & IsElement(ZyN7v7.pI[p]) & ((r < 0) OR last) THEN r := ZyN7v7.pI[p] END; p := ZyN7v7.pNext[p] END END
    RETURN r
  END ElKid;

  (* ---------- attributes: in the object #attrs; a value is a piece of hb (kI: where, and its length as REAL) or a string ---------- *)

  PROCEDURE AttrP(e, name: INTEGER): INTEGER;   (* the property that holds attribute name of e; -1 *)
    VAR a, p: INTEGER;
  BEGIN p := -1; a := ObjOf(e, aAttrs); IF a >= 0 THEN p := ZyN7v7.FindOwn(a, name) END
    RETURN p
  END AttrP;

  PROCEDURE ALen(p: INTEGER): INTEGER;
    VAR n: INTEGER;
  BEGIN IF ZyN7v7.pK[p] = kI THEN n := FLOOR(ZyN7v7.pR[p]) ELSIF ZyN7v7.pK[p] = kS THEN n := ZyN7v7.SLen(ZyN7v7.pI[p]) ELSE n := 0 END
    RETURN n
  END ALen;

  PROCEDURE ACh(p, j: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN IF ZyN7v7.pK[p] = kI THEN c := hb[ZyN7v7.pI[p] + j] ELSE c := ZyN7v7.SCh(ZyN7v7.pI[p], j) END
    RETURN c
  END ACh;

  PROCEDURE AttrsObj(e: INTEGER): INTEGER;
    VAR a: INTEGER;
  BEGIN
    a := ObjOf(e, aAttrs);
    IF a < 0 THEN a := ZyN7v7.NewObj(oPlain, -1); ZyN7v7.PushO(a); ZyN7v7.SetOwn(e, aAttrs, kO, a, 0.0); ZyN7v7.Drop(1) END
    RETURN a
  END AttrsObj;

  PROCEDURE SetAttrRaw(e, name, from, len: INTEGER);
    VAR a: INTEGER;
  BEGIN a := AttrsObj(e); ZyN7v7.SetOwn(a, name, kI, from, FLT(len))
  END SetAttrRaw;

  PROCEDURE SetAttrS(e, name, s: INTEGER);   (* attribute name := the string s *)
    VAR a: INTEGER;
  BEGIN a := AttrsObj(e); ZyN7v7.SetOwn(a, name, kS, s, 0.0); dirty := TRUE
  END SetAttrS;

  PROCEDURE DelAttr(e, name: INTEGER);
    VAR a: INTEGER;
  BEGIN a := ObjOf(e, aAttrs); IF a >= 0 THEN ZyN7v7.DelOwn(a, name); dirty := TRUE END
  END DelAttr;

  PROCEDURE AttrIs(e, name: INTEGER; s: ARRAY OF CHAR): BOOLEAN;   (* attribute name is s (small and capital letters alike) *)
    VAR p, n, j: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    p := AttrP(e, name); ok := p >= 0;
    IF ok THEN
      n := ALen(p); j := 0;
      WHILE ok & (j < n) DO
        c := ACh(p, j); IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
        IF (j >= LEN(s)) OR (s[j] # c) THEN ok := FALSE END; INC(j)
      END;
      ok := ok & ((n >= LEN(s)) OR (s[n] = 0X))
    END
    RETURN ok
  END AttrIs;

  PROCEDURE AttrStarts(e, name: INTEGER; s: ARRAY OF CHAR): BOOLEAN;
    VAR p, n, j: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    p := AttrP(e, name); ok := p >= 0;
    IF ok THEN
      n := ALen(p); j := 0;
      WHILE ok & (j < LEN(s)) & (s[j] # 0X) DO
        IF j >= n THEN ok := FALSE ELSE c := ACh(p, j); IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; IF c # s[j] THEN ok := FALSE END END;
        INC(j)
      END
    END
    RETURN ok
  END AttrStarts;

  (* ---------- text: entities ---------- *)

  PROCEDURE HbIs(i: INTEGER; s: ARRAY OF CHAR): BOOLEAN;   (* hb[i ..] starts with s *)
    VAR j: INTEGER; ok: BOOLEAN;
  BEGIN
    j := 0; ok := TRUE;
    WHILE ok & (j < LEN(s)) & (s[j] # 0X) DO IF (i + j >= HB) OR (hb[i + j] # s[j]) THEN ok := FALSE END; INC(j) END
    RETURN ok
  END HbIs;

  PROCEDURE Entity(VAR i: INTEGER; to: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* hb[i] = "&" *)
    VAR v, j, d, u: INTEGER; c: CHAR; ok: BOOLEAN;
  BEGIN
    u := -1; j := i + 1;
    IF (j < to) & (hb[j] = "#") THEN
      INC(j); v := 0; ok := FALSE;
      IF (j < to) & ((hb[j] = "x") OR (hb[j] = "X")) THEN
        INC(j); WHILE (j < to) & (ZyN7v7.HexV(hb[j]) >= 0) & (v < 1114112) DO v := v * 16 + ZyN7v7.HexV(hb[j]); INC(j); ok := TRUE END
      ELSE WHILE (j < to) & ZyN7v7.IsDigit(hb[j]) & (v < 1114112) DO v := v * 10 + ORD(hb[j]) - ORD("0"); INC(j); ok := TRUE END
      END;
      IF ok THEN u := v; IF (j < to) & (hb[j] = ";") THEN INC(j) END END
    ELSIF HbIs(j, "amp;") THEN u := 38; j := j + 4
    ELSIF HbIs(j, "lt;") THEN u := 60; j := j + 3
    ELSIF HbIs(j, "gt;") THEN u := 62; j := j + 3
    ELSIF HbIs(j, "quot;") THEN u := 34; j := j + 5
    ELSIF HbIs(j, "apos;") THEN u := 39; j := j + 5
    ELSIF HbIs(j, "nbsp;") THEN u := 160; j := j + 5
    ELSIF HbIs(j, "copy;") THEN u := 169; j := j + 5
    ELSIF HbIs(j, "laquo;") THEN u := 171; j := j + 6
    ELSIF HbIs(j, "raquo;") THEN u := 187; j := j + 6
    ELSIF HbIs(j, "ndash;") THEN u := 8211; j := j + 6
    ELSIF HbIs(j, "mdash;") THEN u := 8212; j := j + 6
    ELSIF HbIs(j, "rsquo;") THEN u := 8217; j := j + 6
    ELSIF HbIs(j, "lsquo;") THEN u := 8216; j := j + 6
    ELSIF HbIs(j, "ldquo;") THEN u := 8220; j := j + 6
    ELSIF HbIs(j, "rdquo;") THEN u := 8221; j := j + 6
    ELSIF HbIs(j, "hellip;") THEN u := 8230; j := j + 7
    ELSIF HbIs(j, "amp") THEN u := 38; j := j + 3
    END;
    IF u > 0 THEN d := u; ZyN7v7.Utf8(b, n, d); i := j ELSE c := "&"; ZyN7v7.AddCh(b, n, c); INC(i) END
  END Entity;

  PROCEDURE Decode(from, len: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* hb[from ..] with its entities, onto b *)
    VAR i, to: INTEGER; c: CHAR;
  BEGIN
    i := from; to := from + len;
    WHILE i < to DO IF hb[i] = "&" THEN Entity(i, to, b, n) ELSE c := hb[i]; ZyN7v7.AddCh(b, n, c); INC(i) END END
  END Decode;

  PROCEDURE AddAttr(p: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* the value of the attribute property p *)
    VAR s, from, len: INTEGER;
  BEGIN
    IF ZyN7v7.pK[p] = kI THEN from := ZyN7v7.pI[p]; len := FLOOR(ZyN7v7.pR[p]); Decode(from, len, b, n) ELSIF ZyN7v7.pK[p] = kS THEN s := ZyN7v7.pI[p]; ZyN7v7.AddS(b, n, s, 0, -1) END
  END AddAttr;

  PROCEDURE AttrStr(e, name: INTEGER): INTEGER;   (* the string of attribute name; noStr when there is none *)
    VAR p, n, s: INTEGER;
  BEGIN
    p := AttrP(e, name); s := noStr;
    IF p >= 0 THEN
      IF ZyN7v7.pK[p] = kS THEN s := ZyN7v7.pI[p] ELSE n := 0; AddAttr(p, hob, n); s := ZyN7v7.NewStr(hob, n) END
    END
    RETURN s
  END AttrStr;

  PROCEDURE TextOf(e: INTEGER; inner: BOOLEAN; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* the letters of e and inside it *)
    VAR a, p, s, par: INTEGER;
  BEGIN
    IF TagOf(e) = aHText THEN
      p := ZyN7v7.FindOwn(e, aText);
      IF p >= 0 THEN
        IF ZyN7v7.pK[p] = kS THEN s := ZyN7v7.pI[p]; ZyN7v7.AddS(b, n, s, 0, -1)
        ELSIF ZyN7v7.pK[p] = kI THEN
          par := ObjOf(e, aParent);
          IF (par >= 0) & Bit(FlagOf(par), fRaw) & ~Bit(FlagOf(par), fRc) THEN
            s := ZyN7v7.pI[p]; WHILE s < ZyN7v7.pI[p] + FLOOR(ZyN7v7.pR[p]) DO ZyN7v7.AddCh(b, n, hb[s]); INC(s) END
          ELSE s := ZyN7v7.pI[p]; par := FLOOR(ZyN7v7.pR[p]); Decode(s, par, b, n)
          END
        END
      END
    ELSIF ~inner OR ~Bit(FlagOf(e), fHide) & (TagOf(e) # ZyN7v7.Atom("style")) THEN
      a := ObjOf(e, aKids);
      IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF ZyN7v7.pK[p] = kO THEN TextOf(ZyN7v7.pI[p], inner, b, n) END; p := ZyN7v7.pNext[p] END END
    END
  END TextOf;

  PROCEDURE SetText(e, s: INTEGER);   (* textContent := s *)
    VAR t: INTEGER;
  BEGIN
    IF TagOf(e) = aHText THEN ZyN7v7.SetOwn(e, aText, kS, s, 0.0); dirty := TRUE
    ELSE
      ClearKids(e);
      IF ZyN7v7.SLen(s) > 0 THEN t := NewNode(aHText); ZyN7v7.SetOwn(t, aText, kS, s, 0.0); Attach(e, t, -1) END
    END
  END SetText;

  (* ---------- reading HTML into nodes ---------- *)

  PROCEDURE HLetter(c: CHAR): BOOLEAN;
  BEGIN RETURN (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z")
  END HLetter;

  PROCEDURE HName(VAR p: INTEGER; to: INTEGER): INTEGER;   (* a name of a tag or an attribute, in small letters: its atom *)
    VAR b: ARRAY 64 OF CHAR; n: INTEGER; c: CHAR;
  BEGIN
    n := 0;
    WHILE (p < to) & ~ZyN7v7.IsSpace(hb[p]) & (hb[p] # ">") & (hb[p] # "/") & (hb[p] # "=") DO
      c := hb[p]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
      IF n < 63 THEN b[n] := c; INC(n) END; INC(p)
    END
    RETURN ZyN7v7.AtomOf(b, 0, n)
  END HName;

  PROCEDURE CloseAt(q, t: INTEGER): BOOLEAN;   (* hb[q ..] is </ and the tag t *)
    VAR k, n: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    ok := (hb[q] = "<") & (hb[q + 1] = "/");
    IF ok THEN
      n := ZyN7v7.atLen[t]; k := 0;
      WHILE ok & (k < n) DO
        c := hb[q + 2 + k]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
        IF c # ZyN7v7.atC[ZyN7v7.atOff[t] + k] THEN ok := FALSE END; INC(k)
      END;
      ok := ok & ~HLetter(hb[q + 2 + n])
    END
    RETURN ok
  END CloseAt;

  PROCEDURE NewText(par, from, len: INTEGER);
    VAR t: INTEGER;
  BEGIN
    IF len > 0 THEN t := NewNode(aHText); ZyN7v7.SetOwn(t, aText, kI, from, FLT(len)); Attach(par, t, -1) END
  END NewText;

  PROCEDURE ParseHtml(from, to, root: INTEGER);   (* hb[from .. to) -> nodes, children of root *)
    VAR p, q, t, e, d, k, an, vs, vl, f, p0: INTEGER; st, stT: ARRAY 512 OF INTEGER; qc: CHAR; old: BOOLEAN;
  BEGIN
    old := ZyN7v7.noGc; ZyN7v7.SetNoGc(TRUE);
    d := 1; st[0] := root; stT[0] := 0; p := from;
    WHILE (p < to) & ~ZyN7v7.err DO
      IF (hb[p] = "<") & (p + 1 < to) & ((hb[p + 1] = "!") OR (hb[p + 1] = "?")) THEN   (* a comment, <!DOCTYPE> *)
        IF (p + 3 < to) & (hb[p + 2] = "-") & (hb[p + 3] = "-") THEN
          p := p + 4; WHILE (p + 2 < to) & ~((hb[p] = "-") & (hb[p + 1] = "-") & (hb[p + 2] = ">")) DO INC(p) END; p := p + 3
        ELSE WHILE (p < to) & (hb[p] # ">") DO INC(p) END; INC(p)
        END
      ELSIF (hb[p] = "<") & (p + 2 < to) & (hb[p + 1] = "/") & HLetter(hb[p + 2]) THEN   (* </tag> *)
        p := p + 2; t := HName(p, to); WHILE (p < to) & (hb[p] # ">") DO INC(p) END; INC(p);
        k := d - 1; WHILE (k > 0) & (stT[k] # t) DO DEC(k) END;
        IF k > 0 THEN d := k END
      ELSIF (hb[p] = "<") & (p + 1 < to) & HLetter(hb[p + 1]) THEN   (* <tag ...> *)
        INC(p); t := HName(p, to); f := tagFlag[t];
        IF Bit(f, fClosesP) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fP) & ~Bit(tagFlag[stT[k]], fClosesP) & (d - 1 - k < 4) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fP) THEN d := k END
        END;
        IF Bit(f, fLi) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fLi) & ~Bit(tagFlag[stT[k]], fUlOl) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fLi) THEN d := k END
        ELSIF Bit(f, fDtDd) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fDtDd) & ~Bit(tagFlag[stT[k]], fDl) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fDtDd) THEN d := k END
        ELSIF Bit(f, fTr) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fTr) & ~Bit(tagFlag[stT[k]], fTableBox) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fTr) THEN d := k END
        ELSIF Bit(f, fCell) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fCell) & ~Bit(tagFlag[stT[k]], fTr) & ~Bit(tagFlag[stT[k]], fTableBox) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fCell) THEN d := k END
        ELSIF Bit(f, fOpt) THEN
          IF (d > 1) & Bit(tagFlag[stT[d - 1]], fOpt) THEN DEC(d) END
        END;
        e := NewNode(t); Attach(st[d - 1], e, -1);
        WHILE (p < to) & (hb[p] # ">") DO   (* the attributes *)
          IF ZyN7v7.IsSpace(hb[p]) OR (hb[p] = "/") OR (hb[p] = 22X) OR (hb[p] = "'") THEN INC(p)
          ELSE
            p0 := p; an := HName(p, to);
            WHILE (p < to) & ZyN7v7.IsSpace(hb[p]) DO INC(p) END;
            vs := p; vl := 0;
            IF (p < to) & (hb[p] = "=") THEN
              INC(p); WHILE (p < to) & ZyN7v7.IsSpace(hb[p]) DO INC(p) END;
              IF (p < to) & ((hb[p] = 22X) OR (hb[p] = "'")) THEN
                qc := hb[p]; INC(p); vs := p; WHILE (p < to) & (hb[p] # qc) DO INC(p) END; vl := p - vs; INC(p)
              ELSE vs := p; WHILE (p < to) & ~ZyN7v7.IsSpace(hb[p]) & (hb[p] # ">") DO INC(p) END; vl := p - vs
              END
            ELSIF p = p0 THEN INC(p)
            END;
            IF (an # 0) & (AttrP(e, an) < 0) THEN SetAttrRaw(e, an, vs, vl) END
          END
        END;
        INC(p);
        IF Bit(f, fRaw) THEN   (* script, style, textarea, title, noscript: their text up to </tag *)
          q := p; WHILE (q < to) & ~CloseAt(q, t) DO INC(q) END;
          NewText(e, p, q - p);
          p := q; WHILE (p < to) & (hb[p] # ">") DO INC(p) END; INC(p)
        ELSIF ~Bit(f, fVoid) & (hb[p - 2] # "/") & (d < 511) THEN st[d] := e; stT[d] := t; INC(d)
        END
      ELSE   (* text *)
        vs := p; INC(p);
        WHILE (p < to) & ~((hb[p] = "<") & (p + 1 < to) & (HLetter(hb[p + 1]) OR (hb[p + 1] = "/") OR (hb[p + 1] = "!") OR (hb[p + 1] = "?"))) DO INC(p) END;
        NewText(st[d - 1], vs, p - vs)
      END
    END;
    ZyN7v7.SetNoGc(old)
  END ParseHtml;

  (* ---------- writing nodes as HTML (into hob) ---------- *)

  PROCEDURE OCh(c: CHAR);
  BEGIN IF hon < HOB - 1 THEN hob[hon] := c; INC(hon) END
  END OCh;

  PROCEDURE OStr(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO OCh(s[i]); INC(i) END
  END OStr;

  PROCEDURE OAtom(a: INTEGER);
    VAR k: INTEGER; c: CHAR;
  BEGIN FOR k := 0 TO ZyN7v7.atLen[a] - 1 DO c := ZyN7v7.atC[ZyN7v7.atOff[a] + k]; OCh(c) END
  END OAtom;

  PROCEDURE OInt(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN
    IF v < 0 THEN OCh("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); OCh(t[k]) END
  END OInt;

  PROCEDURE OEsc(s: INTEGER; attr, esc: BOOLEAN);   (* the string s, with & < > (and " in attributes) as entities *)
    VAR k: INTEGER; c: CHAR;
  BEGIN
    FOR k := 0 TO ZyN7v7.SLen(s) - 1 DO
      c := ZyN7v7.SCh(s, k);
      IF ~esc THEN OCh(c)
      ELSIF c = "&" THEN OStr("&amp;") ELSIF c = "<" THEN OStr("&lt;") ELSIF c = ">" THEN OStr("&gt;")
      ELSIF (c = 22X) & attr THEN OStr("&quot;")
      ELSE OCh(c)
      END
    END
  END OEsc;

  PROCEDURE ORaw(from, len: INTEGER);
    VAR k: INTEGER;
  BEGIN FOR k := from TO from + len - 1 DO OCh(hb[k]) END
  END ORaw;

  PROCEDURE OVal(p: INTEGER; attr: BOOLEAN);   (* the value of property p *)
    VAR n, k: INTEGER; c: CHAR;
  BEGIN
    IF ZyN7v7.pK[p] = kI THEN ORaw(ZyN7v7.pI[p], FLOOR(ZyN7v7.pR[p]))
    ELSIF ZyN7v7.pK[p] = kS THEN OEsc(ZyN7v7.pI[p], attr, TRUE)
    ELSE n := 0; ZyN7v7.AddVal(tb, n, ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p], FALSE, FALSE, 0); FOR k := 0 TO n - 1 DO c := tb[k]; OCh(c) END
    END
  END OVal;

  PROCEDURE OCss(a: INTEGER);   (* a name of a style property: backgroundColor -> background-color *)
    VAR k: INTEGER; c: CHAR;
  BEGIN
    FOR k := 0 TO ZyN7v7.atLen[a] - 1 DO
      c := ZyN7v7.atC[ZyN7v7.atOff[a] + k]; IF (c >= "A") & (c <= "Z") THEN OCh("-"); OCh(CHR(ORD(c) + 32)) ELSE OCh(c) END
    END
  END OCss;

  PROCEDURE StyleNone(e: INTEGER): BOOLEAN;   (* e.style.display is none *)
    VAR st, p: INTEGER;
  BEGIN
    st := ObjOf(e, aStyle); p := -1; IF st >= 0 THEN p := ZyN7v7.FindOwn(st, aDisplay) END
    RETURN (p >= 0) & (ZyN7v7.pK[p] = kS) & ZyN7v7.SameStr(ZyN7v7.pI[p], ZyN7v7.AtomStr(aNone))
  END StyleNone;

  PROCEDURE Listens(o, type: INTEGER): BOOLEAN;   (* o has listeners for type, or an on... property or attribute *)
    VAR on, arr, p: INTEGER; r: BOOLEAN;
  BEGIN
    on := ObjOf(o, aOn); arr := ObjOf(on, type); r := (arr >= 0) & (ZyN7v7.oLen[arr] > 0);
    IF ~r & (type = aClick) THEN
      p := ZyN7v7.FindOwn(o, aOnclick); r := (p >= 0) & ((ZyN7v7.pK[p] = kO) & (ZyN7v7.oK[ZyN7v7.pI[p]] = oFun) OR (ZyN7v7.pK[p] = kF));
      IF ~r THEN r := AttrP(o, aOnclick) >= 0 END
    END
    RETURN r
  END Listens;

  PROCEDURE Buttonish(e: INTEGER; under: BOOLEAN): BOOLEAN;   (* tapped, it may do something for a listener above it *)
    VAR t: INTEGER;
  BEGIN
    t := TagOf(e)
    RETURN Bit(tagFlag[t], fButton) OR AttrIs(e, aRole, "button")
      OR (t = ZyN7v7.Atom("a")) & ((AttrP(e, aHref) < 0) OR AttrStarts(e, aHref, "#") OR AttrStarts(e, aHref, "javascript"))
      OR under & ((t = ZyN7v7.Atom("li")) OR (t = ZyN7v7.Atom("td")) OR (t = ZyN7v7.Atom("img")) OR (t = ZyN7v7.Atom("span")))
  END Buttonish;

  PROCEDURE ButtonKids(e: INTEGER): BOOLEAN;   (* a child of e can be tapped for a listener of e *)
    VAR a, p: INTEGER; r: BOOLEAN;
  BEGIN
    r := FALSE; a := ObjOf(e, aKids);
    IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE (p >= 0) & ~r DO IF (ZyN7v7.pK[p] = kO) & IsElement(ZyN7v7.pI[p]) & Buttonish(ZyN7v7.pI[p], TRUE) THEN r := TRUE END; p := ZyN7v7.pNext[p] END END
    RETURN r
  END ButtonKids;

  PROCEDURE HasWords(e: INTEGER): BOOLEAN;   (* some letter that is not a space inside e *)
    VAR n, k: INTEGER; r: BOOLEAN;
  BEGIN
    n := 0; TextOf(e, TRUE, tb, n); r := FALSE; k := 0;
    WHILE ~r & (k < n) DO IF ~ZyN7v7.IsSpace(tb[k]) THEN r := TRUE END; INC(k) END
    RETURN r
  END HasWords;

  PROCEDURE OLink(e: INTEGER);
  BEGIN OStr(" href="); OCh(22X); OStr("nora:jsclick?"); OInt(zGen); OCh("."); OInt(e); OCh(22X)
  END OLink;

  PROCEDURE Ser(e: INTEGER; page, under, inLink: BOOLEAN);   (* node e as HTML; page: for Nora (no scripts, taps as links) *)
    VAR t, f, a, p, st, n, vA: INTEGER; click, btn, isA, raw: BOOLEAN;
  BEGIN
    t := TagOf(e); f := tagFlag[t]; vA := ZyN7v7.Atom("value");
    IF t = aHText THEN
      p := ZyN7v7.FindOwn(e, aText); a := ObjOf(e, aParent);
      raw := (a >= 0) & Bit(FlagOf(a), fRaw) & ~Bit(FlagOf(a), fRc);
      IF p >= 0 THEN IF ZyN7v7.pK[p] = kI THEN ORaw(ZyN7v7.pI[p], FLOOR(ZyN7v7.pR[p])) ELSIF ZyN7v7.pK[p] = kS THEN OEsc(ZyN7v7.pI[p], FALSE, ~raw) END END
    ELSIF (t = aDoc) OR (t = aFrag) THEN
      a := ObjOf(e, aKids); IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF ZyN7v7.pK[p] = kO THEN Ser(ZyN7v7.pI[p], page, under, inLink) END; p := ZyN7v7.pNext[p] END END
    ELSIF page & (Bit(f, fHide) OR (AttrP(e, aHidden) >= 0) OR StyleNone(e) OR (ZyN7v7.FindOwn(e, aCss) >= 0)) THEN   (* not shown (CSS too) *)
    ELSE
      click := FALSE; btn := FALSE; isA := t = ZyN7v7.Atom("a");
      IF page THEN
        IF Listens(e, aClick) THEN under := TRUE; click := ~ButtonKids(e)   (* a list that listens: its items become the links *)
        ELSIF (under OR anyDelegate) & ~inLink & Buttonish(e, under) THEN click := TRUE
        END;
        btn := click & (Bit(f, fButton) OR (t = ZyN7v7.Atom("input")))
      END;
      IF btn THEN
        OStr("<a"); OLink(e); OStr(">[");
        IF ~HasWords(e) THEN
          p := AttrP(e, aLabel); IF p < 0 THEN p := AttrP(e, aTitle) END; IF p < 0 THEN p := AttrP(e, ZyN7v7.Atom("value")) END;
          IF p >= 0 THEN OVal(p, FALSE) ELSE OCh("*") END
        END
      ELSE
        OCh("<"); OAtom(t);
        a := ObjOf(e, aAttrs); st := ObjOf(e, aStyle);
        IF a >= 0 THEN
          p := ZyN7v7.oFirst[a];
          WHILE p >= 0 DO
            IF ~(click & isA & (ZyN7v7.pKey[p] = aHref)) & ~((st >= 0) & (ZyN7v7.pKey[p] = aStyleA)) & ~(ZyN7v7.pK[p] = kU) & ~((ZyN7v7.pKey[p] = vA) & (ZyN7v7.FindOwn(e, aValue) >= 0)) THEN
              OCh(" "); OAtom(ZyN7v7.pKey[p]); OStr("="); OCh(22X); OVal(p, TRUE); OCh(22X)
            END;
            p := ZyN7v7.pNext[p]
          END
        END;
        IF st >= 0 THEN
          OStr(" style="); OCh(22X); p := ZyN7v7.oFirst[st]; n := 0;
          WHILE p >= 0 DO
            IF (ZyN7v7.pKey[p] >= 0) & (ZyN7v7.pK[p] # kU) & ~((ZyN7v7.pK[p] = kS) & (ZyN7v7.SLen(ZyN7v7.pI[p]) = 0)) THEN
              IF n > 0 THEN OStr("; ") END; OCss(ZyN7v7.pKey[p]); OStr(": "); OVal(p, TRUE); INC(n)
            END;
            p := ZyN7v7.pNext[p]
          END;
          OCh(22X)
        END;
        p := ZyN7v7.FindOwn(e, aValue); IF p >= 0 THEN OStr(" value="); OCh(22X); OVal(p, TRUE); OCh(22X) END;
        IF click & isA THEN OLink(e) END;
        OCh(">");
        IF click & ~isA THEN OStr("<a"); OLink(e); OCh(">") END
      END;
      IF ~Bit(f, fVoid) OR btn THEN
        a := ObjOf(e, aKids);
        IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF ZyN7v7.pK[p] = kO THEN Ser(ZyN7v7.pI[p], page, under, inLink OR click) END; p := ZyN7v7.pNext[p] END END;
        IF btn THEN OStr("]</a> ")
        ELSE IF click & ~isA THEN OStr("</a>") END; OStr("</"); OAtom(t); OCh(">")
        END
      END
    END
  END Ser;

  (* ---------- the style of an element: an object of its own, from the attribute style ---------- *)

  PROCEDURE CssName(VAR p: INTEGER; to: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* background-color -> backgroundColor *)
    VAR up: BOOLEAN; c: CHAR;
  BEGIN
    up := FALSE;
    WHILE (p < to) & (hb[p] # ":") & (hb[p] # ";") DO
      c := hb[p];
      IF c = "-" THEN up := n > 0
      ELSIF ~ZyN7v7.IsSpace(c) THEN
        IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
        IF up & (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) END; up := FALSE; ZyN7v7.AddCh(b, n, c)
      END;
      INC(p)
    END
  END CssName;

  PROCEDURE ParseCss(st, from, to: INTEGER);   (* "a: b; c-d: e" (in hb) -> st.a = "b", st.cD = "e" *)
    VAR p, n, key, vs, ve, m, s: INTEGER; b: ARRAY 64 OF CHAR;
  BEGIN
    p := from;
    WHILE p < to DO
      n := 0; CssName(p, to, b, n);
      IF (p < to) & (hb[p] = ":") THEN
        INC(p); WHILE (p < to) & ZyN7v7.IsSpace(hb[p]) DO INC(p) END;
        vs := p; WHILE (p < to) & (hb[p] # ";") DO INC(p) END; ve := p; WHILE (ve > vs) & ZyN7v7.IsSpace(hb[ve - 1]) DO DEC(ve) END;
        IF n > 0 THEN key := ZyN7v7.AtomOf(b, 0, n); m := 0; Decode(vs, ve - vs, tb, m); s := ZyN7v7.NewStr(tb, m); ZyN7v7.SetOwn(st, key, kS, s, 0.0) END
      END;
      IF p < to THEN INC(p) END
    END
  END ParseCss;

  PROCEDURE StyleOf(e: INTEGER): INTEGER;   (* e.style (made from the attribute the first time); noGc *)
    VAR st, p, k, n: INTEGER;
  BEGIN
    st := ObjOf(e, aStyle);
    IF st < 0 THEN
      st := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.SetOwn(e, aStyle, kO, st, 0.0);
      p := AttrP(e, aStyleA);
      IF p >= 0 THEN
        IF ZyN7v7.pK[p] = kI THEN ParseCss(st, ZyN7v7.pI[p], ZyN7v7.pI[p] + FLOOR(ZyN7v7.pR[p]))
        ELSIF (ZyN7v7.pK[p] = kS) & (hTop + ZyN7v7.SLen(ZyN7v7.pI[p]) < HB) THEN
          n := ZyN7v7.SLen(ZyN7v7.pI[p]); FOR k := 0 TO n - 1 DO hb[hTop + k] := ZyN7v7.SCh(ZyN7v7.pI[p], k) END; ParseCss(st, hTop, hTop + n); hTop := hTop + n
        END
      END;
      dirty := TRUE
    END
    RETURN st
  END StyleOf;

  (* ---------- finding elements: selectors ---------- *)

  PROCEDURE SelLow(s, k: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN c := ZyN7v7.SCh(s, k); IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END SelLow;

  PROCEDURE NameCh(c: CHAR): BOOLEAN;   (* a letter of a name in a selector *)
  BEGIN RETURN HLetter(c) OR ZyN7v7.IsDigit(c) OR (c = "-") OR (c = "_") OR (ORD(c) >= 128)
  END NameCh;

  PROCEDURE AtomEqSel(a, s, from, to: INTEGER; low: BOOLEAN): BOOLEAN;   (* the atom a is s[from .. to) *)
    VAR k: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    ok := ZyN7v7.atLen[a] = to - from; k := 0;
    WHILE ok & (k < to - from) DO IF low THEN c := SelLow(s, from + k) ELSE c := ZyN7v7.SCh(s, from + k) END; IF ZyN7v7.atC[ZyN7v7.atOff[a] + k] # c THEN ok := FALSE END; INC(k) END
    RETURN ok
  END AtomEqSel;

  PROCEDURE AtomOfSel(s, from, to: INTEGER; low: BOOLEAN): INTEGER;
    VAR b: ARRAY 64 OF CHAR; n, k: INTEGER; c: CHAR;
  BEGIN
    n := 0; k := from; WHILE (k < to) & (n < 63) DO IF low THEN c := SelLow(s, k) ELSE c := ZyN7v7.SCh(s, k) END; b[n] := c; INC(n); INC(k) END
    RETURN ZyN7v7.AtomOf(b, 0, n)
  END AtomOfSel;

  PROCEDURE ValMatch(p, s, from, to, op: INTEGER): BOOLEAN;   (* attribute value of property p against s[from .. to); op: = ^ $ * ~ *)
    VAR n, m, k, j, st: INTEGER; ok: BOOLEAN;
  BEGIN
    n := ALen(p); m := to - from; ok := FALSE;
    IF op = ORD("=") THEN
      ok := n = m; k := 0; WHILE ok & (k < m) DO IF ACh(p, k) # ZyN7v7.SCh(s, from + k) THEN ok := FALSE END; INC(k) END
    ELSIF op = ORD("^") THEN
      ok := n >= m; k := 0; WHILE ok & (k < m) DO IF ACh(p, k) # ZyN7v7.SCh(s, from + k) THEN ok := FALSE END; INC(k) END
    ELSIF op = ORD("$") THEN
      ok := n >= m; k := 0; WHILE ok & (k < m) DO IF ACh(p, n - m + k) # ZyN7v7.SCh(s, from + k) THEN ok := FALSE END; INC(k) END
    ELSIF op = ORD("*") THEN
      j := 0; WHILE ~ok & (j + m <= n) DO ok := TRUE; k := 0; WHILE ok & (k < m) DO IF ACh(p, j + k) # ZyN7v7.SCh(s, from + k) THEN ok := FALSE END; INC(k) END; INC(j) END
    ELSE   (* ~ : one of the words *)
      j := 0;
      WHILE ~ok & (j < n) DO
        WHILE (j < n) & ZyN7v7.IsSpace(ACh(p, j)) DO INC(j) END; st := j;
        WHILE (j < n) & ~ZyN7v7.IsSpace(ACh(p, j)) DO INC(j) END;
        IF (j - st = m) & (m > 0) THEN ok := TRUE; k := 0; WHILE ok & (k < m) DO IF ACh(p, st + k) # ZyN7v7.SCh(s, from + k) THEN ok := FALSE END; INC(k) END END
      END
    END
    RETURN ok
  END ValMatch;

  PROCEDURE Compound(e, s, from, to: INTEGER): BOOLEAN;   (* e matches the simple selectors s[from .. to): tag#id.class[a=v]:first-child *)
    VAR k, st, en, p, op, vs, ve, nm: INTEGER; ok: BOOLEAN; q: CHAR;
  BEGIN
    ok := IsElement(e); k := from;
    WHILE ok & (k < to) DO
      q := ZyN7v7.SCh(s, k);
      IF q = "*" THEN INC(k)
      ELSIF (q = "#") OR (q = ".") THEN
        INC(k); st := k; WHILE (k < to) & NameCh(ZyN7v7.SCh(s, k)) DO INC(k) END;
        IF q = "#" THEN p := AttrP(e, aId); ok := (p >= 0) & ValMatch(p, s, st, k, ORD("="))
        ELSE p := AttrP(e, aClass); ok := (p >= 0) & ValMatch(p, s, st, k, ORD("~"))
        END
      ELSIF q = "[" THEN
        INC(k); WHILE (k < to) & ZyN7v7.IsSpace(ZyN7v7.SCh(s, k)) DO INC(k) END;
        st := k; WHILE (k < to) & NameCh(ZyN7v7.SCh(s, k)) DO INC(k) END; en := k;
        nm := AtomOfSel(s, st, en, TRUE); p := AttrP(e, nm);
        WHILE (k < to) & ZyN7v7.IsSpace(ZyN7v7.SCh(s, k)) DO INC(k) END;
        op := 0;
        IF (k < to) & (ZyN7v7.SCh(s, k) # "]") THEN
          IF ZyN7v7.SCh(s, k) = "=" THEN op := ORD("="); INC(k) ELSE op := ORD(ZyN7v7.SCh(s, k)); k := k + 2 END;
          WHILE (k < to) & ZyN7v7.IsSpace(ZyN7v7.SCh(s, k)) DO INC(k) END;
          IF (k < to) & ((ZyN7v7.SCh(s, k) = 22X) OR (ZyN7v7.SCh(s, k) = "'")) THEN
            q := ZyN7v7.SCh(s, k); INC(k); vs := k; WHILE (k < to) & (ZyN7v7.SCh(s, k) # q) DO INC(k) END; ve := k; INC(k)
          ELSE vs := k; WHILE (k < to) & (ZyN7v7.SCh(s, k) # "]") & ~ZyN7v7.IsSpace(ZyN7v7.SCh(s, k)) DO INC(k) END; ve := k
          END
        END;
        WHILE (k < to) & (ZyN7v7.SCh(s, k) # "]") DO INC(k) END; INC(k);
        ok := (p >= 0) & ((op = 0) OR ValMatch(p, s, vs, ve, op))
      ELSIF q = ":" THEN
        INC(k); IF (k < to) & (ZyN7v7.SCh(s, k) = ":") THEN INC(k) END;
        st := k; WHILE (k < to) & NameCh(ZyN7v7.SCh(s, k)) DO INC(k) END; en := k;
        IF (k < to) & (ZyN7v7.SCh(s, k) = "(") THEN WHILE (k < to) & (ZyN7v7.SCh(s, k) # ")") DO INC(k) END; INC(k) END;
        IF AtomEqSel(ZyN7v7.Atom("first-child"), s, st, en, TRUE) THEN ok := Sibling(e, -1, TRUE) < 0
        ELSIF AtomEqSel(ZyN7v7.Atom("last-child"), s, st, en, TRUE) THEN ok := Sibling(e, 1, TRUE) < 0
        ELSIF AtomEqSel(ZyN7v7.Atom("checked"), s, st, en, TRUE) THEN ok := AttrP(e, ZyN7v7.Atom("checked")) >= 0
        END
      ELSIF NameCh(q) THEN
        st := k; WHILE (k < to) & NameCh(ZyN7v7.SCh(s, k)) DO INC(k) END;
        ok := AtomEqSel(TagOf(e), s, st, k, TRUE)
      ELSE INC(k)
      END
    END
    RETURN ok
  END Compound;

  PROCEDURE Comb(c: CHAR): BOOLEAN;   (* a space or a combinator between compounds *)
  BEGIN RETURN ZyN7v7.IsSpace(c) OR (c = ">") OR (c = "+") OR (c = "~")
  END Comb;

  PROCEDURE MatchCx(e, s, from, to: INTEGER): BOOLEAN;   (* a selector without commas: compounds joined by spaces and > *)
    VAR k, cs, ce, depth: INTEGER; ok, child: BOOLEAN; c: CHAR; a: INTEGER;
  BEGIN
    ce := to; WHILE (ce > from) & ZyN7v7.IsSpace(ZyN7v7.SCh(s, ce - 1)) DO DEC(ce) END;
    k := ce; depth := 0;   (* back to the start of the last compound (not inside [ ] or ( )) *)
    WHILE (k > from) & ((depth > 0) OR ~Comb(ZyN7v7.SCh(s, k - 1))) DO
      c := ZyN7v7.SCh(s, k - 1); IF (c = "]") OR (c = ")") THEN INC(depth) ELSIF (c = "[") OR (c = "(") THEN DEC(depth) END; DEC(k)
    END;
    cs := k; ok := Compound(e, s, cs, ce);
    IF ok THEN
      WHILE (k > from) & ZyN7v7.IsSpace(ZyN7v7.SCh(s, k - 1)) DO DEC(k) END;
      child := FALSE;
      IF (k > from) & (ZyN7v7.SCh(s, k - 1) = ">") THEN child := TRUE; DEC(k) END;
      WHILE (k > from) & ZyN7v7.IsSpace(ZyN7v7.SCh(s, k - 1)) DO DEC(k) END;
      IF k > from THEN
        a := ObjOf(e, aParent);
        IF child THEN ok := (a >= 0) & MatchCx(a, s, from, k)
        ELSE ok := FALSE; WHILE ~ok & (a >= 0) DO IF MatchCx(a, s, from, k) THEN ok := TRUE ELSE a := ObjOf(a, aParent) END END
        END
      END
    END
    RETURN ok
  END MatchCx;

  PROCEDURE Matches(e, s: INTEGER): BOOLEAN;   (* e matches the selector s (with commas) *)
    VAR k, st, n, depth: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    n := ZyN7v7.SLen(s); k := 0; ok := FALSE;
    WHILE ~ok & (k < n) DO
      st := k; depth := 0;
      WHILE (k < n) & ((ZyN7v7.SCh(s, k) # ",") OR (depth > 0)) DO
        c := ZyN7v7.SCh(s, k); IF (c = "[") OR (c = "(") THEN INC(depth) ELSIF (c = "]") OR (c = ")") THEN DEC(depth) END; INC(k)
      END;
      WHILE (st < k) & ZyN7v7.IsSpace(ZyN7v7.SCh(s, st)) DO INC(st) END;
      IF st < k THEN ok := MatchCx(e, s, st, k) END;
      INC(k)
    END
    RETURN ok
  END Matches;

  PROCEDURE Hit(e, mode, s: INTEGER): BOOLEAN;   (* mode 1: #id = s, 2: tag s (or all, with a star), 3: the classes in s, 4: the selector s, 5: name = s *)
    VAR ok: BOOLEAN; p, k, st, n: INTEGER;
  BEGIN
    ok := FALSE;
    IF IsElement(e) THEN
      IF mode = 1 THEN p := AttrP(e, aId); ok := (p >= 0) & ValMatch(p, s, 0, ZyN7v7.SLen(s), ORD("="))
      ELSIF mode = 5 THEN p := AttrP(e, ZyN7v7.aName); ok := (p >= 0) & ValMatch(p, s, 0, ZyN7v7.SLen(s), ORD("="))
      ELSIF mode = 2 THEN ok := ((ZyN7v7.SLen(s) = 1) & (ZyN7v7.SCh(s, 0) = "*")) OR AtomEqSel(TagOf(e), s, 0, ZyN7v7.SLen(s), TRUE)
      ELSIF mode = 3 THEN
        p := AttrP(e, aClass); ok := p >= 0; n := ZyN7v7.SLen(s); k := 0;
        WHILE ok & (k < n) DO
          WHILE (k < n) & ZyN7v7.IsSpace(ZyN7v7.SCh(s, k)) DO INC(k) END; st := k; WHILE (k < n) & ~ZyN7v7.IsSpace(ZyN7v7.SCh(s, k)) DO INC(k) END;
          IF k > st THEN ok := ValMatch(p, s, st, k, ORD("~")) END
        END
      ELSE ok := Matches(e, s)
      END
    END
    RETURN ok
  END Hit;

  PROCEDURE Search(root, mode, s, res: INTEGER): INTEGER;   (* the elements inside root that Hit; res >= 0: all, into the array res; else the first (-1) *)
    VAR wp: ARRAY 1000 OF INTEGER; d, p, e, a, r: INTEGER;
  BEGIN
    r := -1; d := 0; a := ObjOf(root, aKids); IF a >= 0 THEN wp[0] := ZyN7v7.oFirst[a]; d := 1 END;
    WHILE (d > 0) & ((r < 0) OR (res >= 0)) DO
      p := wp[d - 1];
      IF p < 0 THEN DEC(d)
      ELSE
        wp[d - 1] := ZyN7v7.pNext[p];
        IF (ZyN7v7.pK[p] = kO) & (ZyN7v7.oK[ZyN7v7.pI[p]] = oElem) THEN
          e := ZyN7v7.pI[p];
          IF Hit(e, mode, s) THEN IF res >= 0 THEN ZyN7v7.ArrPush(res, kO, e, 0.0) ELSE r := e END END;
          a := ObjOf(e, aKids); IF (a >= 0) & (d < 1000) THEN wp[d] := ZyN7v7.oFirst[a]; INC(d) END
        END
      END
    END
    RETURN r
  END Search;

  PROCEDURE FindTag(t: INTEGER): INTEGER;   (* the first element with tag t in the document *)
    VAR s: INTEGER;
  BEGIN s := ZyN7v7.AtomStr(t)
    RETURN Search(document, 2, s, -1)
  END FindTag;

  PROCEDURE Clone(e: INTEGER; deep: BOOLEAN): INTEGER;   (* noGc *)
    VAR c, a, b, p: INTEGER;
  BEGIN
    c := NewNode(TagOf(e));
    p := ZyN7v7.FindOwn(e, aText); IF p >= 0 THEN ZyN7v7.SetOwn(c, aText, ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]) END;
    a := ObjOf(e, aAttrs); IF a >= 0 THEN b := AttrsObj(c); p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO ZyN7v7.SetOwn(b, ZyN7v7.pKey[p], ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]); p := ZyN7v7.pNext[p] END END;
    a := ObjOf(e, aStyle); IF a >= 0 THEN b := StyleOf(c); p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO ZyN7v7.SetOwn(b, ZyN7v7.pKey[p], ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]); p := ZyN7v7.pNext[p] END END;
    IF deep THEN a := ObjOf(e, aKids); IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF ZyN7v7.pK[p] = kO THEN b := Clone(ZyN7v7.pI[p], TRUE); Attach(c, b, -1) END; p := ZyN7v7.pNext[p] END END END
    RETURN c
  END Clone;

  PROCEDURE HtmlInto(e, s, before: INTEGER);   (* the HTML in string s, parsed, as children of e (before child before) *)
    VAR n, k, fr, a, p, c: INTEGER;
  BEGIN
    n := ZyN7v7.SLen(s);
    IF hTop + n < HB THEN
      FOR k := 0 TO n - 1 DO hb[hTop + k] := ZyN7v7.SCh(s, k) END;
      fr := NewNode(aFrag); ParseHtml(hTop, hTop + n, fr); hTop := hTop + n;
      a := ObjOf(fr, aKids);
      IF a >= 0 THEN
        WHILE ZyN7v7.oFirst[a] >= 0 DO p := ZyN7v7.oFirst[a]; c := ZyN7v7.pI[p]; Attach(e, c, before) END
      END;
      dirty := TRUE
    END
  END HtmlInto;

  PROCEDURE ClassToggle(e, cls, mode: INTEGER): BOOLEAN;   (* mode 1 add, 2 remove, 3 toggle, 4 has; TRUE: it is there after *)
    VAR p, n, k, st, m, j: INTEGER; there, same: BOOLEAN; c: CHAR;
  BEGIN
    p := AttrP(e, aClass); n := 0; there := FALSE; m := ZyN7v7.SLen(cls);
    IF p >= 0 THEN there := ValMatch(p, cls, 0, m, ORD("~")) END;
    IF (mode = 1) & ~there OR (mode = 3) & ~there THEN
      IF p >= 0 THEN AddAttr(p, hob, n) END;
      IF n > 0 THEN ZyN7v7.AddCh(hob, n, " ") END; ZyN7v7.AddS(hob, n, cls, 0, -1);
      k := ZyN7v7.NewStr(hob, n); SetAttrS(e, aClass, k); there := TRUE
    ELSIF ((mode = 2) OR (mode = 3)) & there THEN
      n := 0; k := 0; j := ALen(p);
      WHILE k < j DO
        WHILE (k < j) & ZyN7v7.IsSpace(ACh(p, k)) DO INC(k) END; st := k; WHILE (k < j) & ~ZyN7v7.IsSpace(ACh(p, k)) DO INC(k) END;
        same := k - st = m; IF same THEN m := 0; WHILE same & (m < k - st) DO IF ACh(p, st + m) # ZyN7v7.SCh(cls, m) THEN same := FALSE END; INC(m) END; m := ZyN7v7.SLen(cls) END;
        IF (k > st) & ~same THEN IF n > 0 THEN ZyN7v7.AddCh(hob, n, " ") END; WHILE st < k DO c := ACh(p, st); ZyN7v7.AddCh(hob, n, c); INC(st) END END
      END;
      k := ZyN7v7.NewStr(hob, n); SetAttrS(e, aClass, k); there := FALSE
    END
    RETURN there
  END ClassToggle;


  (* ---------- the properties of the page's nodes (ZyN7 v2) ---------- *)

  PROCEDURE PushNode(e: INTEGER);
  BEGIN IF e >= 0 THEN ZyN7v7.PushO(e) ELSE ZyN7v7.Push(kNull, 0, 0.0) END
  END PushNode;

  PROCEDURE AttrPush(e, name: INTEGER);   (* the attribute as a string; "" when there is none *)
    VAR s: INTEGER;
  BEGIN s := AttrStr(e, name); IF s = noStr THEN s := ZyN7v7.AtomStr(0) END; ZyN7v7.PushS(s)
  END AttrPush;

  PROCEDURE DataKey(a: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* data-user-id -> userId *)
    VAR k: INTEGER; up: BOOLEAN; c: CHAR;
  BEGIN
    up := FALSE;
    FOR k := 5 TO ZyN7v7.atLen[a] - 1 DO
      c := ZyN7v7.atC[ZyN7v7.atOff[a] + k];
      IF c = "-" THEN up := TRUE ELSE IF up & (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) END; up := FALSE; ZyN7v7.AddCh(b, n, c) END
    END
  END DataKey;

  PROCEDURE ElemGet(o, key: INTEGER): BOOLEAN;   (* a property of the page that is computed: pushed, TRUE *)
    VAR d, t, n, x, p, a, j, s: INTEGER; done, old: BOOLEAN; c: CHAR; b: ARRAY 64 OF CHAR;
  BEGIN
    d := 0; IF (key >= 0) & (key < ZyN7v7.MA) THEN d := domId[key] END;
    t := TagOf(o);
    done := (d > 0) & (d < 600) & ((t # aHText) OR (d = dTextContent) OR (d = dNodeValue) OR (d = dNodeType) OR (d = dNodeName)
      OR (d >= dParentNode) & (d <= dPrevEl) OR (d = dOwnerDoc) OR (d = dConnected));
    IF done THEN
      Room; old := ZyN7v7.noGc; ZyN7v7.SetNoGc(TRUE);
      IF (d = dTagName) OR (d = dNodeName) THEN
        n := 0;
        FOR j := 0 TO ZyN7v7.atLen[t] - 1 DO
          c := ZyN7v7.atC[ZyN7v7.atOff[t] + j]; IF (c >= "a") & (c <= "z") & (t # aHText) & (t # aDoc) & (t # aFrag) THEN c := CHR(ORD(c) - 32) END; ZyN7v7.AddCh(tb, n, c)
        END;
        s := ZyN7v7.NewStr(tb, n); ZyN7v7.PushS(s)
      ELSIF d = dNodeType THEN IF t = aHText THEN ZyN7v7.PushI(3) ELSIF t = aDoc THEN ZyN7v7.PushI(9) ELSIF t = aFrag THEN ZyN7v7.PushI(11) ELSE ZyN7v7.PushI(1) END
      ELSIF d = dId THEN AttrPush(o, aId)
      ELSIF d = dClassName THEN AttrPush(o, aClass)
      ELSIF d = dAttrStr THEN AttrPush(o, key)
      ELSIF (d = dTextContent) OR (d = dInnerText) OR (d = dNodeValue) THEN
        IF (t = aDoc) & (d # dInnerText) OR (d = dNodeValue) & (t # aHText) THEN ZyN7v7.Push(kNull, 0, 0.0)
        ELSE n := 0; TextOf(o, d = dInnerText, hob, n); s := ZyN7v7.NewStr(hob, n); ZyN7v7.PushS(s)
        END
      ELSIF (d = dInnerHTML) OR (d = dOuterHTML) THEN
        hon := 0;
        IF d = dOuterHTML THEN Ser(o, FALSE, FALSE, FALSE)
        ELSE a := ObjOf(o, aKids); IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF ZyN7v7.pK[p] = kO THEN Ser(ZyN7v7.pI[p], FALSE, FALSE, FALSE) END; p := ZyN7v7.pNext[p] END END
        END;
        s := ZyN7v7.NewStr(hob, hon); ZyN7v7.PushS(s)
      ELSIF (d = dChildren) OR (d = dChildNodes) THEN
        x := ZyN7v7.NewArr(); ZyN7v7.PushO(x); a := ObjOf(o, aKids);
        IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF (ZyN7v7.pK[p] = kO) & ((d = dChildNodes) OR IsElement(ZyN7v7.pI[p])) THEN ZyN7v7.ArrPush(x, kO, ZyN7v7.pI[p], 0.0) END; p := ZyN7v7.pNext[p] END END
      ELSIF d = dFirstChild THEN PushNode(KidAt(o, 0))
      ELSIF d = dLastChild THEN PushNode(KidAt(o, -1))
      ELSIF d = dFirstEl THEN PushNode(ElKid(o, FALSE))
      ELSIF d = dLastEl THEN PushNode(ElKid(o, TRUE))
      ELSIF d = dParentNode THEN PushNode(ParentOf(o))
      ELSIF d = dParentEl THEN x := ParentOf(o); IF (x >= 0) & ~IsElement(x) THEN x := -1 END; PushNode(x)
      ELSIF d = dNextSib THEN PushNode(Sibling(o, 1, FALSE))
      ELSIF d = dPrevSib THEN PushNode(Sibling(o, -1, FALSE))
      ELSIF d = dNextEl THEN PushNode(Sibling(o, 1, TRUE))
      ELSIF d = dPrevEl THEN PushNode(Sibling(o, -1, TRUE))
      ELSIF d = dChildCount THEN
        n := 0; a := ObjOf(o, aKids); IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF (ZyN7v7.pK[p] = kO) & IsElement(ZyN7v7.pI[p]) THEN INC(n) END; p := ZyN7v7.pNext[p] END END;
        ZyN7v7.PushI(n)
      ELSIF d = dStyle THEN x := StyleOf(o); ZyN7v7.PushO(x)
      ELSIF d = dClassList THEN
        x := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.PushO(x); ZyN7v7.SetOwn(x, aEl, kO, o, 0.0);
        ZyN7v7.SetOwn(x, ZyN7v7.Atom("add"), kF, xClsAdd, 0.0); ZyN7v7.SetOwn(x, ZyN7v7.Atom("remove"), kF, xClsRemove, 0.0);
        ZyN7v7.SetOwn(x, ZyN7v7.Atom("toggle"), kF, xClsToggle, 0.0); ZyN7v7.SetOwn(x, ZyN7v7.Atom("contains"), kF, xClsHas, 0.0)
      ELSIF d = dDataset THEN
        x := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.PushO(x); a := ObjOf(o, aAttrs);
        IF a >= 0 THEN
          p := ZyN7v7.oFirst[a];
          WHILE p >= 0 DO
            j := ZyN7v7.pKey[p];
            IF (ZyN7v7.atLen[j] > 5) & (ZyN7v7.atC[ZyN7v7.atOff[j]] = "d") & (ZyN7v7.atC[ZyN7v7.atOff[j] + 1] = "a") & (ZyN7v7.atC[ZyN7v7.atOff[j] + 2] = "t") & (ZyN7v7.atC[ZyN7v7.atOff[j] + 3] = "a") & (ZyN7v7.atC[ZyN7v7.atOff[j] + 4] = "-") THEN
              n := 0; DataKey(j, b, n); n := ZyN7v7.AtomOf(b, 0, n); j := 0; AddAttr(p, hob, j); s := ZyN7v7.NewStr(hob, j); ZyN7v7.SetOwn(x, n, kS, s, 0.0)
            END;
            p := ZyN7v7.pNext[p]
          END
        END
      ELSIF d = dValue THEN
        p := ZyN7v7.FindOwn(o, aValue);
        IF p >= 0 THEN ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p])
        ELSIF t = ZyN7v7.Atom("textarea") THEN n := 0; TextOf(o, FALSE, hob, n); s := ZyN7v7.NewStr(hob, n); ZyN7v7.PushS(s)
        ELSE AttrPush(o, key)
        END
      ELSIF d = dTitle THEN
        IF t = aDoc THEN x := FindTag(aTitle); n := 0; IF x >= 0 THEN TextOf(x, FALSE, hob, n) END; s := ZyN7v7.NewStr(hob, n); ZyN7v7.PushS(s)
        ELSE AttrPush(o, aTitle)
        END
      ELSIF (d = dHidden) OR (d = dChecked) OR (d = dDisabled) OR (d = dSelected) THEN ZyN7v7.PushB(AttrP(o, key) >= 0)
      ELSIF d = dBody THEN PushNode(FindTag(aBody))
      ELSIF d = dHead THEN PushNode(FindTag(aHead))
      ELSIF d = dDocEl THEN x := FindTag(aHtml); IF x < 0 THEN x := ElKid(document, FALSE) END; PushNode(x)
      ELSIF d = dReadyState THEN ZyN7v7.PushS(ZyN7v7.AtomStr(docState))
      ELSIF d = dCookie THEN p := ZyN7v7.FindOwn(document, aCookie); IF p >= 0 THEN ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]) ELSE ZyN7v7.PushS(ZyN7v7.AtomStr(0)) END
      ELSIF d = dURL THEN ZyN7v7.PushS(pageUrl)
      ELSIF d = dOwnerDoc THEN ZyN7v7.PushO(document)
      ELSIF d = dConnected THEN ZyN7v7.PushB(Inside(o, document))
      ELSIF d = dLocation THEN p := ZyN7v7.FindOwn(ZyN7v7.global, aLocation); IF p >= 0 THEN ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]) ELSE ZyN7v7.PushU END
      ELSIF d = dDefaultView THEN ZyN7v7.PushO(ZyN7v7.global)
      ELSIF d = dCurScript THEN PushNode(curScript)
      ELSE ZyN7v7.PushU
      END;
      ZyN7v7.SetNoGc(old)
    END
    RETURN done
  END ElemGet;

  PROCEDURE ElemSet(o, key, vat: INTEGER): BOOLEAN;   (* a property of the page that does something when written: TRUE *)
    VAR d, t, s, x: INTEGER; done, old: BOOLEAN;
  BEGIN
    d := 0; IF (key >= 0) & (key < ZyN7v7.MA) THEN d := domId[key] END;
    t := TagOf(o);
    done := (d = dId) OR (d = dClassName) OR (d = dAttrStr) OR (d = dTextContent) OR (d = dInnerText) OR (d = dNodeValue)
      OR (d = dInnerHTML) OR (d = dOuterHTML) OR (d = dValue) OR (d = dTitle) OR (d = dHidden) OR (d = dChecked) OR (d = dDisabled)
      OR (d = dSelected) OR (d = dCookie) OR (d = dStyle);
    IF done THEN
      Room; old := ZyN7v7.noGc; ZyN7v7.SetNoGc(TRUE);
      IF (d = dHidden) OR (d = dChecked) OR (d = dDisabled) OR (d = dSelected) THEN
        IF ZyN7v7.Truthy(ZyN7v7.sk[vat], ZyN7v7.si[vat], ZyN7v7.sr[vat]) THEN SetAttrS(o, key, ZyN7v7.AtomStr(0)) ELSE DelAttr(o, key) END
      ELSE
        s := ZyN7v7.ToStr(vat);
        IF d = dId THEN SetAttrS(o, aId, s)
        ELSIF d = dClassName THEN SetAttrS(o, aClass, s)
        ELSIF d = dAttrStr THEN SetAttrS(o, key, s)
        ELSIF (d = dTextContent) OR (d = dInnerText) THEN IF t # aDoc THEN SetText(o, s) END
        ELSIF d = dNodeValue THEN IF t = aHText THEN SetText(o, s) END
        ELSIF d = dInnerHTML THEN ClearKids(o); HtmlInto(o, s, -1)
        ELSIF d = dOuterHTML THEN x := ParentOf(o); IF x >= 0 THEN HtmlInto(x, s, o); Unlink(o) END
        ELSIF d = dValue THEN ZyN7v7.SetOwn(o, aValue, kS, s, 0.0); dirty := TRUE
        ELSIF d = dTitle THEN
          IF t = aDoc THEN x := FindTag(aTitle); IF x >= 0 THEN SetText(x, s) END ELSE SetAttrS(o, aTitle, s) END
        ELSIF d = dCookie THEN ZyN7v7.SetOwn(document, aCookie, kS, s, 0.0)
        ELSIF d = dStyle THEN SetAttrS(o, aStyleA, s); ZyN7v7.DelOwn(o, aStyle)
        END
      END;
      ZyN7v7.SetNoGc(old)
    END
    RETURN done
  END ElemSet;


  (* ---------- ZyN7 v2: the functions of the page, its events and its timers ---------- *)




  PROCEDURE B2I(b: BOOLEAN): INTEGER;
    VAR i: INTEGER;
  BEGIN IF b THEN i := 1 ELSE i := 0 END
    RETURN i
  END B2I;


  PROCEDURE OnAtom(type: INTEGER): INTEGER;   (* click -> onclick *)
    VAR b: ARRAY 64 OF CHAR; n, k: INTEGER;
  BEGIN
    b[0] := "o"; b[1] := "n"; n := 2; k := 0; WHILE (k < ZyN7v7.atLen[type]) & (n < 63) DO b[n] := ZyN7v7.atC[ZyN7v7.atOff[type] + k]; INC(n); INC(k) END
    RETURN ZyN7v7.AtomOf(b, 0, n)
  END OnAtom;


  PROCEDURE CallListener(fk, fi, this, evAt: INTEGER; handler: BOOLEAN);   (* fn.call(this, event); a handler that gives false: preventDefault *)
  BEGIN
    ZyN7v7.Push(fk, fi, 0.0); ZyN7v7.PushO(this); ZyN7v7.Dup(evAt); ZyN7v7.Call(1);
    IF handler & (ZyN7v7.sk[ZyN7v7.sp - 1] = kB) & (ZyN7v7.si[ZyN7v7.sp - 1] = 0) & (ZyN7v7.sk[evAt] = kO) THEN ZyN7v7.SetOwn(ZyN7v7.si[evAt], aPrevented, kB, 1, 0.0) END;
    ZyN7v7.Drop(1); ZyN7v7.Uncaught
  END CallListener;

  PROCEDURE Fire(o, type, evAt: INTEGER);   (* the listeners of o for type, and its on... handler *)
    VAR on, arr, n, j, p, hk: INTEGER;
  BEGIN
    on := ObjOf(o, aOn); arr := ObjOf(on, type);
    IF arr >= 0 THEN
      ZyN7v7.PushO(arr); n := ZyN7v7.oLen[arr]; j := 0;
      WHILE (j < n) & ~ZyN7v7.err & (ZyN7v7.FindOwn(ZyN7v7.si[evAt], aStopNow) < 0) DO
        p := ZyN7v7.ArrGet(arr, j);
        IF (p >= 0) & ((ZyN7v7.pK[p] = kO) & (ZyN7v7.oK[ZyN7v7.pI[p]] = oFun) OR (ZyN7v7.pK[p] = kF)) THEN CallListener(ZyN7v7.pK[p], ZyN7v7.pI[p], o, evAt, FALSE) END;
        INC(j)
      END;
      ZyN7v7.Drop(1)
    END;
    IF ~ZyN7v7.err & (ZyN7v7.FindOwn(ZyN7v7.si[evAt], aStopNow) < 0) THEN
      hk := OnAtom(type); p := ZyN7v7.FindOwn(o, hk);
      IF (p >= 0) & ((ZyN7v7.pK[p] = kO) & (ZyN7v7.oK[ZyN7v7.pI[p]] = oFun) OR (ZyN7v7.pK[p] = kF)) THEN CallListener(ZyN7v7.pK[p], ZyN7v7.pI[p], o, evAt, TRUE)
      ELSIF (ZyN7v7.oK[o] = oElem) THEN
        p := AttrP(o, hk);
        IF p >= 0 THEN
          n := 0; AddAttr(p, hob, n);
          IF ZyN7v7.CompileFn(hob, n) THEN CallListener(ZyN7v7.sk[ZyN7v7.sp - 1], ZyN7v7.si[ZyN7v7.sp - 1], o, evAt, TRUE) END;
          IF ~ZyN7v7.err THEN ZyN7v7.Drop(1) END;
          ZyN7v7.Uncaught
        END
      END
    END
  END Fire;

  PROCEDURE Dispatch(target, type: INTEGER; bubbles: BOOLEAN): BOOLEAN;   (* the event type, at target and up; TRUE: not prevented *)
    VAR ev, evAt, e, p, base: INTEGER; stop, old, ok: BOOLEAN;
  BEGIN
    old := ZyN7v7.noGc; ZyN7v7.SetNoGc(FALSE); base := ZyN7v7.sp;
    ZyN7v7.PushO(target); ev := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.PushO(ev); evAt := ZyN7v7.sp - 1;
    ZyN7v7.SetOwn(ev, aType, kS, ZyN7v7.AtomStr(type), 0.0); ZyN7v7.SetOwn(ev, aTarget, kO, target, 0.0); ZyN7v7.SetOwn(ev, aCurTarget, kO, target, 0.0);
    ZyN7v7.SetOwn(ev, aPrevented, kB, 0, 0.0); ZyN7v7.SetOwn(ev, ZyN7v7.Atom("bubbles"), kB, B2I(bubbles), 0.0);
    ZyN7v7.SetOwn(ev, ZyN7v7.Atom("preventDefault"), kF, xPrevent, 0.0); ZyN7v7.SetOwn(ev, ZyN7v7.Atom("stopPropagation"), kF, xStop, 0.0);
    ZyN7v7.SetOwn(ev, ZyN7v7.Atom("stopImmediatePropagation"), kF, xStopNow, 0.0); ZyN7v7.SetOwn(ev, ZyN7v7.Atom("timeStamp"), kI, vnow, 0.0);
    e := target; stop := FALSE;
    WHILE (e >= 0) & ~stop & ~ZyN7v7.err DO
      ZyN7v7.SetOwn(ev, aCurTarget, kO, e, 0.0);
      Fire(e, type, evAt);
      stop := (ZyN7v7.FindOwn(ev, aStop) >= 0) OR ~bubbles;
      IF e = document THEN e := ZyN7v7.global ELSIF e = ZyN7v7.global THEN e := -1 ELSE e := ObjOf(e, aParent) END
    END;
    p := ZyN7v7.FindOwn(ev, aPrevented); ok := ~((p >= 0) & (ZyN7v7.pK[p] = kB) & (ZyN7v7.pI[p] # 0));
    IF ~ZyN7v7.err THEN ZyN7v7.SetSp(base) END;
    ZyN7v7.SetNoGc(old)
    RETURN ok
  END Dispatch;

  PROCEDURE Listen(o, type, fnAt: INTEGER; add: BOOLEAN);   (* noGc *)
    VAR on, arr, j, p: INTEGER; there: BOOLEAN;
  BEGIN
    IF (ZyN7v7.sk[fnAt] = kO) & (ZyN7v7.oK[ZyN7v7.si[fnAt]] = oFun) OR (ZyN7v7.sk[fnAt] = kF) THEN
      on := ObjOf(o, aOn); IF on < 0 THEN on := ZyN7v7.NewObj(oPlain, -1); ZyN7v7.SetOwn(o, aOn, kO, on, 0.0) END;
      arr := ObjOf(on, type); IF arr < 0 THEN arr := ZyN7v7.NewArr(); ZyN7v7.SetOwn(on, type, kO, arr, 0.0) END;
      there := FALSE; j := 0;
      WHILE j < ZyN7v7.oLen[arr] DO
        p := ZyN7v7.ArrGet(arr, j);
        IF (p >= 0) & (ZyN7v7.pK[p] = ZyN7v7.sk[fnAt]) & (ZyN7v7.pI[p] = ZyN7v7.si[fnAt]) THEN there := TRUE; IF ~add THEN ZyN7v7.SetFn(arr, ZyN7v7.pKey[p], kU, 0) END END;
        INC(j)
      END;
      IF add & ~there THEN
        ZyN7v7.ArrPush(arr, ZyN7v7.sk[fnAt], ZyN7v7.si[fnAt], ZyN7v7.sr[fnAt]);
        IF type = aClick THEN
          dirty := TRUE;
          IF (o = document) OR (o = ZyN7v7.global) OR (ZyN7v7.oK[o] = oElem) & ((TagOf(o) = aBody) OR (TagOf(o) = aHtml)) THEN anyDelegate := TRUE END
        END
      END
    END
  END Listen;

  PROCEDURE AddTimer(base, argc: INTEGER; every, once: INTEGER): INTEGER;   (* setTimeout/setInterval: the id; noGc *)
    VAR arr, t, d: INTEGER;
  BEGIN
    INC(timerSeq);
    IF (argc > 0) & ((ZyN7v7.sk[base + 2] = kO) & (ZyN7v7.oK[ZyN7v7.si[base + 2]] = oFun) OR (ZyN7v7.sk[base + 2] = kF)) THEN
      arr := ObjOf(document, aTimers); IF arr < 0 THEN arr := ZyN7v7.NewArr(); ZyN7v7.SetOwn(document, aTimers, kO, arr, 0.0) END;
      IF once >= 0 THEN d := once ELSE d := ZyN7v7.ArgInt(base, argc, 1, 0); IF d < 0 THEN d := 0 END END;
      IF (every > 0) & (d < 1) THEN d := 1 END;
      t := ZyN7v7.NewObj(oPlain, -1); ZyN7v7.ArrPush(arr, kO, t, 0.0);
      ZyN7v7.SetOwn(t, aFn, ZyN7v7.sk[base + 2], ZyN7v7.si[base + 2], 0.0); ZyN7v7.SetOwn(t, aDue, kI, vnow + d, 0.0);
      ZyN7v7.SetOwn(t, aEvery, kI, every * d, 0.0); ZyN7v7.SetOwn(t, aTid, kI, timerSeq, 0.0)
    END
    RETURN timerSeq
  END AddTimer;

  PROCEDURE IntOf(o, key: INTEGER): INTEGER;
    VAR p, v: INTEGER;
  BEGIN p := ZyN7v7.FindOwn(o, key); v := 0; IF (p >= 0) & (ZyN7v7.pK[p] = kI) THEN v := ZyN7v7.pI[p] END
    RETURN v
  END IntOf;

  PROCEDURE RunTimers(horizon: INTEGER);   (* the timers, in the order of when they are due, up to horizon ms from now *)
    VAR arr, j, p, t, best, due, bd, ev: INTEGER; quit: BOOLEAN;
  BEGIN
    quit := FALSE; horizon := vnow + horizon;
    WHILE ~quit & (runs < 400) DO
      arr := ObjOf(document, aTimers); best := -1; bd := 0;
      IF arr >= 0 THEN
        FOR j := 0 TO ZyN7v7.oLen[arr] - 1 DO
          p := ZyN7v7.ArrGet(arr, j);
          IF (p >= 0) & (ZyN7v7.pK[p] = kO) THEN
            t := ZyN7v7.pI[p];
            IF ZyN7v7.FindOwn(t, aDead) < 0 THEN due := IntOf(t, aDue); IF (best < 0) OR (due < bd) THEN best := t; bd := due END END
          END
        END
      END;
      IF (best < 0) OR (bd > horizon) THEN quit := TRUE
      ELSE
        IF bd > vnow THEN vnow := bd END;
        ev := IntOf(best, aEvery);
        IF ev > 0 THEN ZyN7v7.SetOwn(best, aDue, kI, vnow + ev, 0.0) ELSE ZyN7v7.SetOwn(best, aDead, kB, 1, 0.0) END;
        p := ZyN7v7.FindOwn(best, aFn); ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], 0.0); ZyN7v7.PushU; ZyN7v7.Call(0); ZyN7v7.Drop(1);
        ZyN7v7.TopReset; INC(runs)
      END
    END
  END RunTimers;

  PROCEDURE NodeArg(base, argc, j: INTEGER): INTEGER;   (* argument j as a node; -1 *)
    VAR r: INTEGER;
  BEGIN r := -1; IF (j < argc) & IsEl(ZyN7v7.sk[base + 2 + j], ZyN7v7.si[base + 2 + j]) THEN r := ZyN7v7.si[base + 2 + j] END
    RETURN r
  END NodeArg;

  PROCEDURE NodeOrText(base, argc, j: INTEGER): INTEGER;   (* a node, or a string as a new text node; noGc *)
    VAR r, s: INTEGER;
  BEGIN
    r := NodeArg(base, argc, j);
    IF (r < 0) & (j < argc) THEN s := ZyN7v7.ToStr(base + 2 + j); r := NewNode(aHText); ZyN7v7.SetOwn(r, aText, kS, s, 0.0) END
    RETURN r
  END NodeOrText;

  PROCEDURE RetNode(base, e: INTEGER);
  BEGIN IF e >= 0 THEN ZyN7v7.Ret(base, kO, e, 0.0) ELSE ZyN7v7.Ret(base, kNull, 0, 0.0) END
  END RetNode;

  PROCEDURE AddNode(par, c, before: INTEGER);   (* c (a fragment: its children) into par *)
    VAR a, n: INTEGER;
  BEGIN
    IF (par >= 0) & (c >= 0) THEN
      IF TagOf(c) = aFrag THEN
        a := ObjOf(c, aKids); n := 0;
        IF a >= 0 THEN WHILE (ZyN7v7.oFirst[a] >= 0) & (n < 100000) DO Attach(par, ZyN7v7.pI[ZyN7v7.oFirst[a]], before); INC(n) END END
      ELSE Attach(par, c, before)
      END
    END
  END AddNode;

  PROCEDURE ArgAtom(base, argc, j: INTEGER; low: BOOLEAN): INTEGER;   (* argument j as an atom (a name) *)
    VAR s: INTEGER;
  BEGIN s := ZyN7v7.ArgStr(base, argc, j)
    RETURN AtomOfSel(s, 0, ZyN7v7.SLen(s), low)
  END ArgAtom;

  PROCEDURE UriEnc(s: INTEGER; all: BOOLEAN);   (* encodeURIComponent (all) / encodeURI into hob *)
    VAR k, c: INTEGER; ok: BOOLEAN; h: ARRAY 17 OF CHAR; ch: CHAR;
  BEGIN
    h := "0123456789ABCDEF"; hon := 0;
    FOR k := 0 TO ZyN7v7.SLen(s) - 1 DO
      c := ORD(ZyN7v7.SCh(s, k));
      ok := (c >= ORD("a")) & (c <= ORD("z")) OR (c >= ORD("A")) & (c <= ORD("Z")) OR (c >= ORD("0")) & (c <= ORD("9"))
        OR (c = ORD("-")) OR (c = ORD("_")) OR (c = ORD(".")) OR (c = ORD("!")) OR (c = ORD("~")) OR (c = ORD("*")) OR (c = ORD("'"))
        OR (c = ORD("(")) OR (c = ORD(")"));
      IF ~ok & ~all THEN
        ok := (c = ORD(";")) OR (c = ORD(",")) OR (c = ORD("/")) OR (c = ORD("?")) OR (c = ORD(":")) OR (c = ORD("@")) OR (c = ORD("&"))
          OR (c = ORD("=")) OR (c = ORD("+")) OR (c = ORD("$")) OR (c = ORD("#"))
      END;
      IF ok THEN ch := CHR(c); OCh(ch) ELSE OCh("%"); ch := h[c DIV 16]; OCh(ch); ch := h[c MOD 16]; OCh(ch) END
    END
  END UriEnc;

  PROCEDURE UriDec(s: INTEGER);
    VAR k, n: INTEGER; c: CHAR;
  BEGIN
    hon := 0; k := 0; n := ZyN7v7.SLen(s);
    WHILE k < n DO
      c := ZyN7v7.SCh(s, k);
      IF (c = "%") & (k + 2 < n) & (ZyN7v7.HexV(ZyN7v7.SCh(s, k + 1)) >= 0) & (ZyN7v7.HexV(ZyN7v7.SCh(s, k + 2)) >= 0) THEN
        c := CHR(ZyN7v7.HexV(ZyN7v7.SCh(s, k + 1)) * 16 + ZyN7v7.HexV(ZyN7v7.SCh(s, k + 2))); OCh(c); k := k + 3
      ELSE OCh(c); INC(k)
      END
    END
  END UriDec;

  PROCEDURE ValMatchS(s: INTEGER; t: ARRAY OF CHAR): BOOLEAN;   (* the string s is t (small and capital letters alike) *)
    VAR k, n: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    n := ZyN7v7.SLen(s); ok := TRUE; k := 0;
    WHILE ok & (k < n) DO c := SelLow(s, k); IF (k >= LEN(t)) OR (t[k] # c) THEN ok := FALSE END; INC(k) END
    RETURN ok & ((n >= LEN(t)) OR (t[n] = 0X))
  END ValMatchS;

  PROCEDURE NativeDom(id, base, argc: INTEGER);   (* document, elements, events, timers, storage *)
    VAR o, e, c, r, s, x, j, nm, par, before, p: INTEGER; old, b: BOOLEAN; ch: CHAR;
  BEGIN
    Room; old := ZyN7v7.noGc; ZyN7v7.SetNoGc(TRUE);
    IF ZyN7v7.sk[base + 1] = kO THEN o := ZyN7v7.si[base + 1] ELSE o := ZyN7v7.global END;
    IF (id >= xGetById) & (id < xClsAdd) & (ZyN7v7.oK[o] # oElem) & (id # xListen) & (id # xUnlisten) THEN
      IF (id = xGetById) OR (id = xQuery) OR (id = xQueryAll) OR (id = xByTag) OR (id = xByClass) OR (id = xCreate) THEN o := document
      ELSE id := xNoop
      END
    END;
    IF id = xGetById THEN s := ZyN7v7.ArgStr(base, argc, 0); RetNode(base, Search(document, 1, s, -1))
    ELSIF id = xGetByName THEN s := ZyN7v7.ArgStr(base, argc, 0); r := ZyN7v7.NewArr(); ZyN7v7.PushO(r); x := Search(document, 5, s, r); ZyN7v7.Ret(base, kO, r, 0.0)
    ELSIF id = xQuery THEN s := ZyN7v7.ArgStr(base, argc, 0); RetNode(base, Search(o, 4, s, -1))
    ELSIF (id = xQueryAll) OR (id = xByTag) OR (id = xByClass) THEN
      s := ZyN7v7.ArgStr(base, argc, 0); r := ZyN7v7.NewArr(); ZyN7v7.PushO(r);
      IF id = xQueryAll THEN x := Search(o, 4, s, r) ELSIF id = xByTag THEN x := Search(o, 2, s, r) ELSE x := Search(o, 3, s, r) END;
      ZyN7v7.Ret(base, kO, r, 0.0)
    ELSIF id = xCreate THEN nm := ArgAtom(base, argc, 0, TRUE); e := NewNode(nm); ZyN7v7.Ret(base, kO, e, 0.0)
    ELSIF id = xCreateText THEN s := ZyN7v7.ArgStr(base, argc, 0); e := NewNode(aHText); ZyN7v7.SetOwn(e, aText, kS, s, 0.0); ZyN7v7.Ret(base, kO, e, 0.0)
    ELSIF id = xFragment THEN e := NewNode(aFrag); ZyN7v7.Ret(base, kO, e, 0.0)
    ELSIF id = xAppend THEN c := NodeArg(base, argc, 0); AddNode(o, c, -1); RetNode(base, c)
    ELSIF id = xRemoveChild THEN c := NodeArg(base, argc, 0); IF (c >= 0) & (ParentOf(c) = o) THEN Unlink(c) END; RetNode(base, c)
    ELSIF id = xInsertBefore THEN c := NodeArg(base, argc, 0); r := NodeArg(base, argc, 1); AddNode(o, c, r); RetNode(base, c)
    ELSIF id = xReplaceChild THEN
      c := NodeArg(base, argc, 0); r := NodeArg(base, argc, 1);
      IF (c >= 0) & (r >= 0) & (ParentOf(r) = o) THEN AddNode(o, c, r); Unlink(r) END; RetNode(base, r)
    ELSIF id = xSetAttr THEN
      nm := ArgAtom(base, argc, 0, TRUE); s := ZyN7v7.ArgStr(base, argc, 1); SetAttrS(o, nm, s);
      IF nm = aStyleA THEN ZyN7v7.DelOwn(o, aStyle) END; ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xGetAttr THEN
      nm := ArgAtom(base, argc, 0, TRUE); s := AttrStr(o, nm); IF s = noStr THEN ZyN7v7.Ret(base, kNull, 0, 0.0) ELSE ZyN7v7.Ret(base, kS, s, 0.0) END
    ELSIF id = xRemoveAttr THEN nm := ArgAtom(base, argc, 0, TRUE); DelAttr(o, nm); IF nm = aStyleA THEN ZyN7v7.DelOwn(o, aStyle) END; ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xHasAttr THEN nm := ArgAtom(base, argc, 0, TRUE); ZyN7v7.Ret(base, kB, B2I(AttrP(o, nm) >= 0), 0.0)
    ELSIF id = xToggleAttr THEN
      nm := ArgAtom(base, argc, 0, TRUE);
      IF AttrP(o, nm) >= 0 THEN DelAttr(o, nm); ZyN7v7.Ret(base, kB, 0, 0.0) ELSE SetAttrS(o, nm, ZyN7v7.AtomStr(0)); ZyN7v7.Ret(base, kB, 1, 0.0) END
    ELSIF (id = xListen) OR (id = xUnlisten) THEN
      IF argc >= 2 THEN nm := ArgAtom(base, argc, 0, FALSE); Listen(o, nm, base + 3, id = xListen) END; ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xRemove THEN Unlink(o); ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF (id = xAppendN) OR (id = xPrepend) OR (id = xAfter) OR (id = xBefore) OR (id = xReplaceWith) THEN
      IF id = xAppendN THEN par := o; before := -1
      ELSIF id = xPrepend THEN par := o; before := KidAt(o, 0)
      ELSIF id = xAfter THEN par := ParentOf(o); before := Sibling(o, 1, FALSE)
      ELSE par := ParentOf(o); before := o
      END;
      IF par >= 0 THEN FOR j := 0 TO argc - 1 DO c := NodeOrText(base, argc, j); IF c # o THEN AddNode(par, c, before) END END END;
      IF (id = xReplaceWith) & (par >= 0) THEN Unlink(o) END;
      ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xClosest THEN
      s := ZyN7v7.ArgStr(base, argc, 0); e := o; WHILE (e >= 0) & ~Hit(e, 4, s) DO e := ParentOf(e) END; RetNode(base, e)
    ELSIF id = xMatches THEN s := ZyN7v7.ArgStr(base, argc, 0); ZyN7v7.Ret(base, kB, B2I(Hit(o, 4, s)), 0.0)
    ELSIF id = xContains THEN c := NodeArg(base, argc, 0); ZyN7v7.Ret(base, kB, B2I((c >= 0) & Inside(c, o)), 0.0)
    ELSIF id = xHasKids THEN ZyN7v7.Ret(base, kB, B2I(KidCount(o) > 0), 0.0)
    ELSIF id = xClone THEN
      b := (argc > 0) & ZyN7v7.Truthy(ZyN7v7.sk[base + 2], ZyN7v7.si[base + 2], ZyN7v7.sr[base + 2]); e := Clone(o, b); ZyN7v7.Ret(base, kO, e, 0.0)
    ELSIF (id = xWrite) OR (id = xWriteln) THEN
      hon := 0;
      FOR j := 0 TO argc - 1 DO s := ZyN7v7.ToStr(base + 2 + j); FOR x := 0 TO ZyN7v7.SLen(s) - 1 DO ch := ZyN7v7.SCh(s, x); OCh(ch) END END;
      IF id = xWriteln THEN OCh(0AX) END;
      s := ZyN7v7.NewStr(hob, hon);
      IF (curScript >= 0) & (ParentOf(curScript) >= 0) THEN par := ParentOf(curScript); before := Sibling(curScript, 1, FALSE)
      ELSE par := FindTag(aBody); IF par < 0 THEN par := document END; before := -1
      END;
      HtmlInto(par, s, before); ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xClick THEN ZyN7v7.SetNoGc(FALSE); b := Dispatch(o, aClick, TRUE); ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xAdjacent THEN
      s := ZyN7v7.ArgStr(base, argc, 0); x := ZyN7v7.ArgStr(base, argc, 1);
      IF ValMatchS(s, "beforebegin") THEN par := ParentOf(o); before := o
      ELSIF ValMatchS(s, "afterbegin") THEN par := o; before := KidAt(o, 0)
      ELSIF ValMatchS(s, "afterend") THEN par := ParentOf(o); before := Sibling(o, 1, FALSE)
      ELSE par := o; before := -1
      END;
      IF par >= 0 THEN HtmlInto(par, x, before) END; ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xRect THEN
      e := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.PushO(e);
      ZyN7v7.SetOwn(e, ZyN7v7.Atom("top"), kI, 0, 0.0); ZyN7v7.SetOwn(e, ZyN7v7.Atom("left"), kI, 0, 0.0); ZyN7v7.SetOwn(e, ZyN7v7.Atom("right"), kI, 0, 0.0);
      ZyN7v7.SetOwn(e, ZyN7v7.Atom("bottom"), kI, 0, 0.0); ZyN7v7.SetOwn(e, ZyN7v7.Atom("width"), kI, 0, 0.0); ZyN7v7.SetOwn(e, ZyN7v7.Atom("height"), kI, 0, 0.0);
      ZyN7v7.SetOwn(e, ZyN7v7.Atom("x"), kI, 0, 0.0); ZyN7v7.SetOwn(e, ZyN7v7.Atom("y"), kI, 0, 0.0); ZyN7v7.Ret(base, kO, e, 0.0)
    ELSIF (id >= xClsAdd) & (id <= xClsHas) THEN
      e := ObjOf(o, aEl); b := FALSE;
      IF e >= 0 THEN
        IF (id = xClsAdd) OR (id = xClsRemove) THEN
          FOR j := 0 TO argc - 1 DO s := ZyN7v7.ToStr(base + 2 + j); b := ClassToggle(e, s, id - xClsAdd + 1) END
        ELSIF id = xClsToggle THEN
          s := ZyN7v7.ArgStr(base, argc, 0);
          IF argc > 1 THEN
            IF ZyN7v7.Truthy(ZyN7v7.sk[base + 3], ZyN7v7.si[base + 3], ZyN7v7.sr[base + 3]) THEN b := ClassToggle(e, s, 1) ELSE b := ClassToggle(e, s, 2) END
          ELSE b := ClassToggle(e, s, 3)
          END
        ELSE s := ZyN7v7.ArgStr(base, argc, 0); b := ClassToggle(e, s, 4)
        END
      END;
      IF (id = xClsToggle) OR (id = xClsHas) THEN ZyN7v7.Ret(base, kB, B2I(b), 0.0) ELSE ZyN7v7.Ret(base, kU, 0, 0.0) END
    ELSIF id = xPrevent THEN ZyN7v7.SetOwn(o, aPrevented, kB, 1, 0.0); ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xStop THEN ZyN7v7.SetOwn(o, aStop, kB, 1, 0.0); ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xStopNow THEN ZyN7v7.SetOwn(o, aStop, kB, 1, 0.0); ZyN7v7.SetOwn(o, aStopNow, kB, 1, 0.0); ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xTimeout THEN x := AddTimer(base, argc, 0, -1); ZyN7v7.Ret(base, kI, x, 0.0)
    ELSIF id = xInterval THEN x := AddTimer(base, argc, 1, -1); ZyN7v7.Ret(base, kI, x, 0.0)
    ELSIF id = xFrame THEN x := AddTimer(base, argc, 0, 16); ZyN7v7.Ret(base, kI, x, 0.0)
    ELSIF id = xMicro THEN x := AddTimer(base, argc, 0, 0); ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xClear THEN
      x := ZyN7v7.ArgInt(base, argc, 0, -1); r := ObjOf(document, aTimers);
      IF r >= 0 THEN FOR j := 0 TO ZyN7v7.oLen[r] - 1 DO p := ZyN7v7.ArrGet(r, j); IF (p >= 0) & (ZyN7v7.pK[p] = kO) & (IntOf(ZyN7v7.pI[p], aTid) = x) THEN ZyN7v7.SetOwn(ZyN7v7.pI[p], aDead, kB, 1, 0.0) END END END;
      ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xAlert THEN
      x := 0; ZyN7v7.AddStr(tb, x, "[alert] "); IF argc > 0 THEN s := ZyN7v7.ToStr(base + 2); ZyN7v7.AddS(tb, x, s, 0, -1) END; ZyN7v7.WriteOut(tb, x); ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSIF id = xConfirm THEN ZyN7v7.Ret(base, kB, 0, 0.0)
    ELSIF id = xPrompt THEN ZyN7v7.Ret(base, kNull, 0, 0.0)
    ELSIF id = xComputed THEN
      e := NodeArg(base, argc, 0); IF e >= 0 THEN x := StyleOf(e) ELSE x := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto) END; ZyN7v7.Ret(base, kO, x, 0.0)
    ELSIF (id >= xGetItem) & (id <= xClearItems) THEN
      r := ObjOf(o, aEl); IF r < 0 THEN r := ZyN7v7.NewObj(oPlain, -1); ZyN7v7.SetOwn(o, aEl, kO, r, 0.0) END;
      IF id = xGetItem THEN
        s := ZyN7v7.ArgStr(base, argc, 0); p := ZyN7v7.FindOwn(r, ZyN7v7.StrAtom(s)); IF p >= 0 THEN ZyN7v7.Ret(base, ZyN7v7.pK[p], ZyN7v7.pI[p], 0.0) ELSE ZyN7v7.Ret(base, kNull, 0, 0.0) END
      ELSIF id = xSetItem THEN s := ZyN7v7.ArgStr(base, argc, 0); x := ZyN7v7.ArgStr(base, argc, 1); ZyN7v7.SetOwn(r, ZyN7v7.StrAtom(s), kS, x, 0.0); ZyN7v7.Ret(base, kU, 0, 0.0)
      ELSIF id = xRemoveItem THEN s := ZyN7v7.ArgStr(base, argc, 0); ZyN7v7.DelOwn(r, ZyN7v7.StrAtom(s)); ZyN7v7.Ret(base, kU, 0, 0.0)
      ELSE r := ZyN7v7.NewObj(oPlain, -1); ZyN7v7.SetOwn(o, aEl, kO, r, 0.0); ZyN7v7.Ret(base, kU, 0, 0.0)
      END
    ELSIF (id = xEncURI) OR (id = xEncURI + 10) THEN s := ZyN7v7.ArgStr(base, argc, 0); UriEnc(s, id = xEncURI); s := ZyN7v7.NewStr(hob, hon); ZyN7v7.Ret(base, kS, s, 0.0)
    ELSIF id = xDecURI THEN s := ZyN7v7.ArgStr(base, argc, 0); UriDec(s); s := ZyN7v7.NewStr(hob, hon); ZyN7v7.Ret(base, kS, s, 0.0)
    ELSIF id = xMedia THEN
      e := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.PushO(e); s := ZyN7v7.ArgStr(base, argc, 0);
      ZyN7v7.SetOwn(e, ZyN7v7.Atom("matches"), kB, 0, 0.0); ZyN7v7.SetOwn(e, ZyN7v7.Atom("media"), kS, s, 0.0);
      ZyN7v7.SetOwn(e, ZyN7v7.Atom("addListener"), kF, xNoop, 0.0); ZyN7v7.SetOwn(e, ZyN7v7.Atom("removeListener"), kF, xNoop, 0.0);
      ZyN7v7.SetOwn(e, ZyN7v7.Atom("addEventListener"), kF, xNoop, 0.0); ZyN7v7.SetOwn(e, ZyN7v7.Atom("removeEventListener"), kF, xNoop, 0.0);
      ZyN7v7.Ret(base, kO, e, 0.0)
    ELSIF id = xNow THEN ZyN7v7.Ret(base, kI, vnow, 0.0)
    ELSIF id = xAssign THEN s := ZyN7v7.ArgStr(base, argc, 0); ZyN7v7.SetOwn(o, aHref, kS, s, 0.0); ZyN7v7.Ret(base, kU, 0, 0.0)
    ELSE ZyN7v7.Ret(base, kU, 0, 0.0)
    END;
    ZyN7v7.SetNoGc(old)
  END NativeDom;


  (* ---------- Map and Set (ZyN7Dom5): #items holds [key, value] arrays (a Map) or the values (a Set), in order ---------- *)

  PROCEDURE SameKey(ak, ai: INTEGER; ar: REAL; bk, bi: INTEGER; br: REAL): BOOLEAN;   (* SameValueZero *)
    VAR r: BOOLEAN;
  BEGIN
    IF (ak = kI) & (bk = kR) THEN r := FLT(ai) = br
    ELSIF (ak = kR) & (bk = kI) THEN r := ar = FLT(bi)
    ELSIF ak # bk THEN r := FALSE
    ELSIF ak = kS THEN r := ZyN7v7.SameStr(ai, bi)
    ELSIF ak = kR THEN r := ar = br
    ELSIF (ak = kU) OR (ak = kNull) OR (ak = kNaN) THEN r := TRUE
    ELSE r := ai = bi
    END
    RETURN r
  END SameKey;

  PROCEDURE ItemsOf(o: INTEGER): INTEGER;   (* the array of items; made if there is none *)
    VAR a: INTEGER;
  BEGIN
    a := ObjOf(o, ZyN7v7.aItems); IF a < 0 THEN a := ZyN7v7.NewArr(); ZyN7v7.SetOwn(o, ZyN7v7.aItems, kO, a, 0.0) END
    RETURN a
  END ItemsOf;

  PROCEDURE FindItem(a: INTEGER; isMap: BOOLEAN; at: INTEGER): INTEGER;   (* the index of the item with the key at the stack place at; -1 *)
    VAR j, p, q, r: INTEGER;
  BEGIN
    r := -1; j := 0;
    WHILE (r < 0) & (j < ZyN7v7.oLen[a]) DO
      p := ZyN7v7.ArrGet(a, j);
      IF p >= 0 THEN
        IF isMap & (ZyN7v7.pK[p] = kO) THEN q := ZyN7v7.ArrGet(ZyN7v7.pI[p], 0) ELSE q := p END;
        IF (q >= 0) & SameKey(ZyN7v7.pK[q], ZyN7v7.pI[q], ZyN7v7.pR[q], ZyN7v7.sk[at], ZyN7v7.si[at], ZyN7v7.sr[at]) THEN r := j END
      END;
      INC(j)
    END
    RETURN r
  END FindItem;

  PROCEDURE PutItem(o: INTEGER; isMap: BOOLEAN; kAt, vAt: INTEGER);   (* map.set(k, v) / set.add(k); noGc *)
    VAR a, j, e, p: INTEGER;
  BEGIN
    a := ItemsOf(o); j := FindItem(a, isMap, kAt);
    IF isMap THEN
      IF j >= 0 THEN p := ZyN7v7.ArrGet(a, j); ZyN7v7.SetOwn(ZyN7v7.pI[p], -2, ZyN7v7.sk[vAt], ZyN7v7.si[vAt], ZyN7v7.sr[vAt])
      ELSE e := ZyN7v7.NewArr(); ZyN7v7.ArrPush(e, ZyN7v7.sk[kAt], ZyN7v7.si[kAt], ZyN7v7.sr[kAt]); ZyN7v7.ArrPush(e, ZyN7v7.sk[vAt], ZyN7v7.si[vAt], ZyN7v7.sr[vAt]); ZyN7v7.ArrPush(a, kO, e, 0.0)
      END
    ELSIF j < 0 THEN ZyN7v7.ArrPush(a, ZyN7v7.sk[kAt], ZyN7v7.si[kAt], ZyN7v7.sr[kAt])
    END
  END PutItem;

  PROCEDURE FillFrom(o: INTEGER; isMap: BOOLEAN; at: INTEGER);   (* new Map(entries) / new Set(values) *)
    VAR src, j, p, e: INTEGER;
  BEGIN
    ZyN7v7.Iterable(at);
    IF (ZyN7v7.sk[at] = kO) & (ZyN7v7.oK[ZyN7v7.si[at]] = oArr) THEN
      src := ZyN7v7.si[at];
      FOR j := 0 TO ZyN7v7.oLen[src] - 1 DO
        p := ZyN7v7.ArrGet(src, j);
        IF p >= 0 THEN
          IF isMap THEN
            IF (ZyN7v7.pK[p] = kO) & (ZyN7v7.oK[ZyN7v7.pI[p]] = oArr) THEN
              e := ZyN7v7.pI[p]; p := ZyN7v7.ArrGet(e, 0); IF p >= 0 THEN ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]) ELSE ZyN7v7.PushU END;
              p := ZyN7v7.ArrGet(e, 1); IF p >= 0 THEN ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]) ELSE ZyN7v7.PushU END;
              PutItem(o, TRUE, ZyN7v7.sp - 2, ZyN7v7.sp - 1); ZyN7v7.Drop(2)
            END
          ELSE ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]); PutItem(o, FALSE, ZyN7v7.sp - 1, ZyN7v7.sp - 1); ZyN7v7.Drop(1)
          END
        END
      END
    ELSIF ZyN7v7.sk[at] = kS THEN
      j := 0; WHILE j < ZyN7v7.SLen(ZyN7v7.si[at]) DO e := ZyN7v7.CharAt(ZyN7v7.si[at], j); ZyN7v7.PushS(e); PutItem(o, FALSE, ZyN7v7.sp - 1, ZyN7v7.sp - 1); ZyN7v7.Drop(1); j := j + ZyN7v7.SLen(e) END
    END
  END FillFrom;

  PROCEDURE NativeLib(id, base, argc: INTEGER);   (* 700 .. 717: Map and Set *)
    VAR o, a, j, p, q, r, n: INTEGER; isMap, old: BOOLEAN;
  BEGIN
    Room; old := ZyN7v7.noGc; ZyN7v7.SetNoGc(TRUE);
    IF (id = ZyN7v7.nMap) OR (id = ZyN7v7.nSet) THEN   (* new Map(...), new Set(...) *)
      IF id = ZyN7v7.nMap THEN o := ZyN7v7.NewObj(oPlain, ZyN7v7.mapProto) ELSE o := ZyN7v7.NewObj(oPlain, ZyN7v7.setProto) END;
      a := ItemsOf(o); ZyN7v7.PushO(o);
      IF (argc > 0) & (ZyN7v7.sk[base + 2] # kU) & (ZyN7v7.sk[base + 2] # kNull) THEN FillFrom(o, id = ZyN7v7.nMap, base + 2) END;
      ZyN7v7.Ret(base, kO, o, 0.0)
    ELSIF (ZyN7v7.sk[base + 1] = kO) & (ZyN7v7.FindOwn(ZyN7v7.si[base + 1], ZyN7v7.aItems) >= 0) THEN
      o := ZyN7v7.si[base + 1]; a := ItemsOf(o); isMap := id < ZyN7v7.nSet;
      IF argc = 0 THEN ZyN7v7.PushU; INC(argc) END;
      IF (id = 701) OR (id = 703) OR (id = 712) THEN   (* get, has *)
        j := FindItem(a, isMap, base + 2);
        IF id = 701 THEN
          IF j >= 0 THEN p := ZyN7v7.ArrGet(a, j); q := ZyN7v7.ArrGet(ZyN7v7.pI[p], 1); IF q >= 0 THEN ZyN7v7.Ret(base, ZyN7v7.pK[q], ZyN7v7.pI[q], ZyN7v7.pR[q]) ELSE ZyN7v7.Ret(base, kU, 0, 0.0) END
          ELSE ZyN7v7.Ret(base, kU, 0, 0.0)
          END
        ELSE ZyN7v7.Ret(base, kB, B2I(j >= 0), 0.0)
        END
      ELSIF id = 702 THEN IF argc < 2 THEN ZyN7v7.PushU END; PutItem(o, TRUE, base + 2, base + 3); ZyN7v7.Ret(base, kO, o, 0.0)
      ELSIF id = 711 THEN PutItem(o, FALSE, base + 2, base + 2); ZyN7v7.Ret(base, kO, o, 0.0)
      ELSIF (id = 704) OR (id = 713) THEN   (* delete *)
        j := FindItem(a, isMap, base + 2);
        IF j >= 0 THEN p := ZyN7v7.ArrGet(a, j); IF ZyN7v7.ArrRemove(a, ZyN7v7.pK[p], ZyN7v7.pI[p]) THEN END END;
        ZyN7v7.Ret(base, kB, B2I(j >= 0), 0.0)
      ELSIF (id = 705) OR (id = 714) THEN ZyN7v7.SetLen(a, 0); ZyN7v7.Ret(base, kU, 0, 0.0)
      ELSIF (id = 706) OR (id = 715) THEN   (* forEach(f): f(value, key, the map) *)
        ZyN7v7.SetNoGc(FALSE); n := ZyN7v7.oLen[a]; j := 0;
        WHILE (j < ZyN7v7.oLen[a]) & (j < n + 100000) & (ZyN7v7.ctl = cNone) & ~ZyN7v7.err DO
          p := ZyN7v7.ArrGet(a, j);
          IF p >= 0 THEN
            ZyN7v7.Dup(base + 2); ZyN7v7.PushU;
            IF isMap & (ZyN7v7.pK[p] = kO) THEN
              r := ZyN7v7.pI[p]; q := ZyN7v7.ArrGet(r, 1); IF q >= 0 THEN ZyN7v7.Push(ZyN7v7.pK[q], ZyN7v7.pI[q], ZyN7v7.pR[q]) ELSE ZyN7v7.PushU END;
              q := ZyN7v7.ArrGet(r, 0); IF q >= 0 THEN ZyN7v7.Push(ZyN7v7.pK[q], ZyN7v7.pI[q], ZyN7v7.pR[q]) ELSE ZyN7v7.PushU END
            ELSE ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]); ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p])
            END;
            ZyN7v7.PushO(o); ZyN7v7.Call(3); ZyN7v7.Drop(1)
          END;
          INC(j)
        END;
        ZyN7v7.Ret(base, kU, 0, 0.0)
      ELSE   (* keys, values, entries: as arrays *)
        r := ZyN7v7.NewArr(); ZyN7v7.PushO(r);
        FOR j := 0 TO ZyN7v7.oLen[a] - 1 DO
          p := ZyN7v7.ArrGet(a, j);
          IF p >= 0 THEN
            IF isMap & (ZyN7v7.pK[p] = kO) THEN
              IF id = 707 THEN q := ZyN7v7.ArrGet(ZyN7v7.pI[p], 0); ZyN7v7.Push(ZyN7v7.pK[q], ZyN7v7.pI[q], ZyN7v7.pR[q])
              ELSIF id = 708 THEN q := ZyN7v7.ArrGet(ZyN7v7.pI[p], 1); ZyN7v7.Push(ZyN7v7.pK[q], ZyN7v7.pI[q], ZyN7v7.pR[q])
              ELSE q := ZyN7v7.NewArr(); ZyN7v7.PushO(q); n := ZyN7v7.ArrGet(ZyN7v7.pI[p], 0); ZyN7v7.ArrPush(q, ZyN7v7.pK[n], ZyN7v7.pI[n], ZyN7v7.pR[n]); n := ZyN7v7.ArrGet(ZyN7v7.pI[p], 1); ZyN7v7.ArrPush(q, ZyN7v7.pK[n], ZyN7v7.pI[n], ZyN7v7.pR[n])
              END
            ELSIF id = 717 THEN q := ZyN7v7.NewArr(); ZyN7v7.PushO(q); ZyN7v7.ArrPush(q, ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p]); ZyN7v7.ArrPush(q, ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p])
            ELSE ZyN7v7.Push(ZyN7v7.pK[p], ZyN7v7.pI[p], ZyN7v7.pR[p])
            END;
            ZyN7v7.ArrPush(r, ZyN7v7.sk[ZyN7v7.sp - 1], ZyN7v7.si[ZyN7v7.sp - 1], ZyN7v7.sr[ZyN7v7.sp - 1]); ZyN7v7.Drop(1)
          END
        END;
        ZyN7v7.Ret(base, kO, r, 0.0)
      END
    ELSE ZyN7v7.Ret(base, kU, 0, 0.0)
    END;
    ZyN7v7.SetNoGc(old)
  END NativeLib;



  (* ---------- JSON.parse and fetch (ZyN7Dom6) ---------- *)

  PROCEDURE JSpace(s: INTEGER; VAR p: INTEGER);
  BEGIN WHILE (p < ZyN7v7.SLen(s)) & ZyN7v7.IsSpace(ZyN7v7.SCh(s, p)) DO INC(p) END
  END JSpace;

  PROCEDURE JIs(s, p: INTEGER; c: CHAR): BOOLEAN;
  BEGIN RETURN (p < ZyN7v7.SLen(s)) & (ZyN7v7.SCh(s, p) = c)
  END JIs;

  PROCEDURE JWord(s: INTEGER; VAR p: INTEGER; w: ARRAY OF CHAR): BOOLEAN;   (* true, false, null at p *)
    VAR k: INTEGER; ok: BOOLEAN;
  BEGIN
    k := 0; ok := TRUE;
    WHILE ok & (k < LEN(w)) & (w[k] # 0X) DO IF ~JIs(s, p + k, w[k]) THEN ok := FALSE END; INC(k) END;
    IF ok THEN p := p + k END
    RETURN ok
  END JWord;

  PROCEDURE JStr(s: INTEGER; VAR p: INTEGER; VAR ok: BOOLEAN): INTEGER;   (* "..." at p: the string *)
    VAR n, v, k: INTEGER; c: CHAR;
  BEGIN
    INC(p); n := 0;
    WHILE (p < ZyN7v7.SLen(s)) & (ZyN7v7.SCh(s, p) # 22X) DO
      c := ZyN7v7.SCh(s, p);
      IF c = "\" THEN
        INC(p); c := ZyN7v7.SCh(s, p);
        IF c = "n" THEN ZyN7v7.AddCh(tb, n, 0AX) ELSIF c = "t" THEN ZyN7v7.AddCh(tb, n, 9X) ELSIF c = "r" THEN ZyN7v7.AddCh(tb, n, 0DX)
        ELSIF c = "b" THEN ZyN7v7.AddCh(tb, n, 8X) ELSIF c = "f" THEN ZyN7v7.AddCh(tb, n, 0CX)
        ELSIF c = "u" THEN
          v := 0; FOR k := 1 TO 4 DO IF p + k < ZyN7v7.SLen(s) THEN v := v * 16 + ZyN7v7.HexV(ZyN7v7.SCh(s, p + k)) END END; p := p + 4;
          IF v > 0 THEN ZyN7v7.Utf8(tb, n, v) END
        ELSE ZyN7v7.AddCh(tb, n, c)
        END
      ELSE ZyN7v7.AddCh(tb, n, c)
      END;
      INC(p)
    END;
    IF p < ZyN7v7.SLen(s) THEN INC(p) ELSE ok := FALSE END
    RETURN ZyN7v7.NewStr(tb, n)
  END JStr;

  PROCEDURE JValue(s: INTEGER; VAR p: INTEGER; VAR ok: BOOLEAN; depth: INTEGER);   (* the JSON value at p: pushed *)
    VAR o, k, st, nk, ni: INTEGER; nr: REAL; c: CHAR; more: BOOLEAN;
  BEGIN
    JSpace(s, p);
    IF (p >= ZyN7v7.SLen(s)) OR (depth > 200) THEN ok := FALSE; ZyN7v7.PushU
    ELSE
      c := ZyN7v7.SCh(s, p);
      IF c = "{" THEN
        o := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.PushO(o); INC(p); JSpace(s, p);
        more := ~JIs(s, p, "}"); IF ~more THEN INC(p) END;
        WHILE more & ok DO
          JSpace(s, p);
          IF JIs(s, p, 22X) THEN k := JStr(s, p, ok); k := ZyN7v7.StrAtom(k) ELSE ok := FALSE END;
          JSpace(s, p); IF ok & JIs(s, p, ":") THEN INC(p) ELSE ok := FALSE END;
          IF ok THEN JValue(s, p, ok, depth + 1); ZyN7v7.SetOwn(o, k, ZyN7v7.sk[ZyN7v7.sp - 1], ZyN7v7.si[ZyN7v7.sp - 1], ZyN7v7.sr[ZyN7v7.sp - 1]); ZyN7v7.Drop(1) END;
          JSpace(s, p);
          IF ok & JIs(s, p, ",") THEN INC(p)
          ELSIF ok & JIs(s, p, "}") THEN INC(p); more := FALSE
          ELSE ok := FALSE
          END
        END
      ELSIF c = "[" THEN
        o := ZyN7v7.NewArr(); ZyN7v7.PushO(o); INC(p); JSpace(s, p);
        more := ~JIs(s, p, "]"); IF ~more THEN INC(p) END;
        WHILE more & ok DO
          JValue(s, p, ok, depth + 1); ZyN7v7.ArrPush(o, ZyN7v7.sk[ZyN7v7.sp - 1], ZyN7v7.si[ZyN7v7.sp - 1], ZyN7v7.sr[ZyN7v7.sp - 1]); ZyN7v7.Drop(1);
          JSpace(s, p);
          IF ok & JIs(s, p, ",") THEN INC(p)
          ELSIF ok & JIs(s, p, "]") THEN INC(p); more := FALSE
          ELSE ok := FALSE
          END
        END
      ELSIF c = 22X THEN k := JStr(s, p, ok); ZyN7v7.PushS(k)
      ELSIF JWord(s, p, "true") THEN ZyN7v7.PushB(TRUE)
      ELSIF JWord(s, p, "false") THEN ZyN7v7.PushB(FALSE)
      ELSIF JWord(s, p, "null") THEN ZyN7v7.Push(kNull, 0, 0.0)
      ELSIF (c = "-") OR ZyN7v7.IsDigit(c) THEN
        st := p; INC(p);
        WHILE (p < ZyN7v7.SLen(s)) & (ZyN7v7.IsDigit(ZyN7v7.SCh(s, p)) OR (ZyN7v7.SCh(s, p) = ".") OR (ZyN7v7.SCh(s, p) = "e") OR (ZyN7v7.SCh(s, p) = "E") OR (ZyN7v7.SCh(s, p) = "+") OR (ZyN7v7.SCh(s, p) = "-")) DO INC(p) END;
        k := ZyN7v7.Sub(s, st, p); ZyN7v7.ToNum(kS, k, 0.0, nk, ni, nr); ZyN7v7.Push(nk, ni, nr)
      ELSE ok := FALSE; ZyN7v7.PushU
      END
    END
  END JValue;

  PROCEDURE JsonParse(s: INTEGER; VAR ok: BOOLEAN);   (* JSON.parse(s): pushed; ok FALSE: not JSON *)
    VAR p: INTEGER;
  BEGIN
    p := 0; ok := TRUE; JValue(s, p, ok, 0); JSpace(s, p); IF p < ZyN7v7.SLen(s) THEN ok := FALSE END
  END JsonParse;

  PROCEDURE SettleFetch(k, p: INTEGER);   (* the promise p of fetch k: the answer k that came (status 0: it did not) *)
    VAR o, s, x, n: INTEGER;
  BEGIN
    IF fSt[k] = 0 THEN ZyN7v7.PushS(ZyN7v7.AtomStr(ZyN7v7.Atom("TypeError: Failed to fetch"))); ZyN7v7.Settle(p, 2, ZyN7v7.sp - 1); ZyN7v7.Drop(1)
    ELSE
      s := ZyN7v7.NewStr(fAns[k], fAnsN[k]); ZyN7v7.PushS(s);
      o := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.PushO(o);
      ZyN7v7.SetOwn(o, ZyN7v7.Atom("#body"), kS, s, 0.0); ZyN7v7.SetOwn(o, ZyN7v7.Atom("status"), kI, fSt[k], 0.0);
      ZyN7v7.SetOwn(o, ZyN7v7.Atom("ok"), kB, B2I((fSt[k] >= 200) & (fSt[k] < 300)), 0.0); ZyN7v7.SetOwn(o, ZyN7v7.Atom("statusText"), kS, ZyN7v7.AtomStr(0), 0.0);
      n := 0; WHILE (n < 599) & (fUrl[k][n] # 0X) DO tb[n] := fUrl[k][n]; INC(n) END; x := ZyN7v7.NewStr(tb, n); ZyN7v7.SetOwn(o, ZyN7v7.Atom("url"), kS, x, 0.0);
      ZyN7v7.SetOwn(o, ZyN7v7.Atom("text"), kF, 721, 0.0); ZyN7v7.SetOwn(o, ZyN7v7.Atom("json"), kF, 722, 0.0);
      x := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.SetOwn(o, ZyN7v7.Atom("headers"), kO, x, 0.0); ZyN7v7.SetOwn(x, ZyN7v7.Atom("get"), kF, xNoop, 0.0);
      ZyN7v7.Settle(p, 1, ZyN7v7.sp - 1); ZyN7v7.Drop(2)
    END
  END SettleFetch;

  PROCEDURE NativeNet(id, base, argc: INTEGER);   (* 720 fetch, 721 response.text, 722 response.json, 723 JSON.parse *)
    VAR s, o, p, q, k, r: INTEGER; ok, old: BOOLEAN;
  BEGIN
    Room; old := ZyN7v7.noGc; ZyN7v7.SetNoGc(TRUE);
    IF id = 723 THEN
      s := ZyN7v7.ArgStr(base, argc, 0); JsonParse(s, ok);
      IF ok THEN ZyN7v7.Ret(base, ZyN7v7.sk[ZyN7v7.sp - 1], ZyN7v7.si[ZyN7v7.sp - 1], ZyN7v7.sr[ZyN7v7.sp - 1])
      ELSE ZyN7v7.ThrowErr("SyntaxError", "Unexpected token in JSON", "", ""); ZyN7v7.Ret(base, kU, 0, 0.0)
      END
    ELSIF id = 720 THEN   (* fetch(url, {method, body}): a promise; Nora fetches it after the page (Fetches, FetchCame) *)
      p := ZyN7v7.NewPromise();
      IF fN < NFETCH THEN
        s := ZyN7v7.ArgStr(base, argc, 0);
        IF fN < fCame THEN   (* the page runs again: the same fetch as before? its answer is here *)
          k := 0; WHILE (k < ZyN7v7.SLen(s)) & (k < 599) & (fUrl[fN][k] = ZyN7v7.SCh(s, k)) DO INC(k) END;
          IF (k < ZyN7v7.SLen(s)) & (k < 599) OR (k < 599) & (fUrl[fN][k] # 0X) THEN fCame := fN END
        END;
        k := 0; WHILE (k < ZyN7v7.SLen(s)) & (k < 599) DO fUrl[fN][k] := ZyN7v7.SCh(s, k); INC(k) END; fUrl[fN][k] := 0X;
        fPost[fN] := FALSE; fBody[fN][0] := 0X;
        IF (argc > 1) & (ZyN7v7.sk[base + 3] = kO) THEN
          q := ZyN7v7.FindOwn(ZyN7v7.si[base + 3], ZyN7v7.Atom("method"));
          IF (q >= 0) & (ZyN7v7.pK[q] = kS) & ValMatchS(ZyN7v7.pI[q], "post") THEN fPost[fN] := TRUE END;
          q := ZyN7v7.FindOwn(ZyN7v7.si[base + 3], ZyN7v7.Atom("body"));
          IF (q >= 0) & (ZyN7v7.pK[q] = kS) THEN s := ZyN7v7.pI[q]; k := 0; WHILE (k < ZyN7v7.SLen(s)) & (k < 1999) DO fBody[fN][k] := ZyN7v7.SCh(s, k); INC(k) END; fBody[fN][k] := 0X END
        END;
        q := ObjOf(ZyN7v7.global, ZyN7v7.Atom("#fetches")); IF q < 0 THEN q := ZyN7v7.NewArr(); ZyN7v7.SetOwn(ZyN7v7.global, ZyN7v7.Atom("#fetches"), kO, q, 0.0) END;
        ZyN7v7.ArrPush(q, kO, p, 0.0); IF fN < fCame THEN SettleFetch(fN, p) END; INC(fN)
      ELSE ZyN7v7.PushS(ZyN7v7.AtomStr(ZyN7v7.Atom("ZyN7: too many fetches"))); ZyN7v7.Settle(p, 2, ZyN7v7.sp - 1); ZyN7v7.Drop(1)
      END;
      ZyN7v7.Ret(base, kO, p, 0.0)
    ELSIF (id = 721) OR (id = 722) THEN
      q := ZyN7v7.FindOwn(ZyN7v7.si[base + 1], ZyN7v7.Atom("#body")); IF (q >= 0) & (ZyN7v7.pK[q] = kS) THEN s := ZyN7v7.pI[q] ELSE s := ZyN7v7.AtomStr(0) END;
      p := ZyN7v7.NewPromise();
      IF id = 721 THEN ZyN7v7.PushS(s); ZyN7v7.Settle(p, 1, ZyN7v7.sp - 1); ZyN7v7.Drop(1)
      ELSE
        JsonParse(s, ok);
        IF ok THEN ZyN7v7.Settle(p, 1, ZyN7v7.sp - 1) ELSE ZyN7v7.Drop(1); ZyN7v7.PushS(ZyN7v7.AtomStr(ZyN7v7.Atom("SyntaxError: the answer is not JSON"))); ZyN7v7.Settle(p, 2, ZyN7v7.sp - 1) END;
        ZyN7v7.Drop(1)
      END;
      ZyN7v7.Ret(base, kO, p, 0.0)
    ELSE ZyN7v7.Ret(base, kU, 0, 0.0)
    END;
    ZyN7v7.SetNoGc(old)
  END NativeNet;

  PROCEDURE Fetches*(): INTEGER;   (* how many fetch(...) the page asked for, so far *)
  BEGIN RETURN fN
  END Fetches;

  PROCEDURE FetchesCame*(): INTEGER;   (* how many of them have their answer here (Nora asks the others) *)
  BEGIN RETURN fCame
  END FetchesCame;

  PROCEDURE FetchUrl*(k: INTEGER; VAR u: ARRAY OF CHAR; VAR post: BOOLEAN; VAR body: ARRAY OF CHAR);   (* what fetch k asks *)
    VAR i: INTEGER;
  BEGIN
    u[0] := 0X; body[0] := 0X; post := FALSE;
    IF (k >= 0) & (k < fN) THEN
      i := 0; WHILE (i < LEN(u) - 1) & (fUrl[k][i] # 0X) DO u[i] := fUrl[k][i]; INC(i) END; u[i] := 0X;
      i := 0; WHILE (i < LEN(body) - 1) & (fBody[k][i] # 0X) DO body[i] := fBody[k][i]; INC(i) END; body[i] := 0X;
      post := fPost[k]
    END
  END FetchUrl;

  PROCEDURE NativeAll(id, base, argc: INTEGER);   (* the natives 600 .. 799 that ZyN7v5 asks of this module *)
  BEGIN IF id >= 720 THEN NativeNet(id, base, argc) ELSIF id >= 700 THEN NativeLib(id, base, argc) ELSE NativeDom(id, base, argc) END
  END NativeAll;


  (* ---------- ZyN7 v2: a page ---------- *)

  PROCEDURE Fl(name: ARRAY OF CHAR; f: INTEGER);   (* the tag name gets the flag f *)
    VAR a: INTEGER;
  BEGIN a := ZyN7v7.Atom(name); IF ~Bit(tagFlag[a], f) THEN tagFlag[a] := tagFlag[a] + f END
  END Fl;

  PROCEDURE Fls(names: ARRAY OF CHAR; f: INTEGER);   (* names with spaces between *)
    VAR b: ARRAY 32 OF CHAR; i, n: INTEGER;
  BEGIN
    i := 0;
    WHILE (i < LEN(names)) & (names[i] # 0X) DO
      n := 0; WHILE (i < LEN(names)) & (names[i] # 0X) & (names[i] # " ") DO IF n < 31 THEN b[n] := names[i]; INC(n) END; INC(i) END;
      b[n] := 0X; IF n > 0 THEN Fl(b, f) END;
      WHILE (i < LEN(names)) & (names[i] = " ") DO INC(i) END
    END
  END Fls;

  PROCEDURE Ds(names: ARRAY OF CHAR; d: INTEGER);   (* names with spaces between: domId d; d = 0: the next number each *)
    VAR b: ARRAY 40 OF CHAR; i, n: INTEGER;
  BEGIN
    i := 0;
    WHILE (i < LEN(names)) & (names[i] # 0X) DO
      n := 0; WHILE (i < LEN(names)) & (names[i] # 0X) & (names[i] # " ") DO IF n < 39 THEN b[n] := names[i]; INC(n) END; INC(i) END;
      IF n > 0 THEN domId[ZyN7v7.AtomOf(b, 0, n)] := d END;
      WHILE (i < LEN(names)) & (names[i] = " ") DO INC(i) END
    END
  END Ds;

  PROCEDURE D(name: ARRAY OF CHAR; d: INTEGER);
  BEGIN domId[ZyN7v7.Atom(name)] := d
  END D;

  PROCEDURE UrlPart(o: INTEGER; name: ARRAY OF CHAR; from, to: INTEGER);   (* location.name := pageUrl[from .. to) *)
    VAR n, s: INTEGER;
  BEGIN n := 0; ZyN7v7.AddS(tb, n, pageUrl, from, to); s := ZyN7v7.NewStr(tb, n); ZyN7v7.SetOwn(o, ZyN7v7.Atom(name), kS, s, 0.0)
  END UrlPart;

  PROCEDURE InitDom(url: ARRAY OF CHAR);
    VAR o, i, n, k, h, ps, q, hs: INTEGER; b: ARRAY 2000 OF CHAR;
  BEGIN
    aTag := ZyN7v7.Atom("#tag"); aKids := ZyN7v7.Atom("#kids"); aAttrs := ZyN7v7.Atom("#attrs"); aParent := ZyN7v7.Atom("#parent"); aText := ZyN7v7.Atom("#text");
    aOn := ZyN7v7.Atom("#on"); aStyle := ZyN7v7.Atom("#style"); aDoc := ZyN7v7.Atom("#document"); aHText := aText; aFrag := ZyN7v7.Atom("#document-fragment");
    aEl := ZyN7v7.Atom("#el"); aValue := ZyN7v7.Atom("#value"); aStop := ZyN7v7.Atom("#stop"); aStopNow := ZyN7v7.Atom("#stopnow"); aTimers := ZyN7v7.Atom("#timers");
    aCookie := ZyN7v7.Atom("#cookie"); aFn := ZyN7v7.Atom("#fn"); aDue := ZyN7v7.Atom("#due"); aEvery := ZyN7v7.Atom("#every"); aTid := ZyN7v7.Atom("#tid"); aDead := ZyN7v7.Atom("#dead");
    aClass := ZyN7v7.Atom("class"); aId := ZyN7v7.Atom("id"); aOnclick := ZyN7v7.Atom("onclick"); aStyleA := ZyN7v7.Atom("style"); aType := ZyN7v7.Atom("type");
    aTarget := ZyN7v7.Atom("target"); aCurTarget := ZyN7v7.Atom("currentTarget"); aPrevented := ZyN7v7.Atom("defaultPrevented"); aHidden := ZyN7v7.Atom("hidden");
    aClick := ZyN7v7.Atom("click"); aCss := ZyN7v7.Atom("#css"); aDisplay := ZyN7v7.Atom("display"); aNone := ZyN7v7.Atom("none"); aHref := ZyN7v7.Atom("href"); aRole := ZyN7v7.Atom("role");
    aLabel := ZyN7v7.Atom("aria-label"); aTitle := ZyN7v7.Atom("title"); aSrc := ZyN7v7.Atom("src"); aBody := ZyN7v7.Atom("body"); aHead := ZyN7v7.Atom("head");
    aHtml := ZyN7v7.Atom("html"); aScript := ZyN7v7.Atom("script"); aLocation := ZyN7v7.Atom("location"); aInput := ZyN7v7.Atom("input");
    Fls("area base br col embed hr img input link meta source track wbr param keygen", fVoid);
    Fls("script style textarea title noscript xmp", fRaw); Fls("textarea title", fRc);
    Fls("address article aside blockquote details dialog div dl fieldset figcaption figure footer form h1 h2 h3 h4 h5 h6", fClosesP);
    Fls("header hgroup hr main menu nav ol p pre section table ul", fClosesP);
    Fl("li", fLi); Fls("ul ol menu", fUlOl); Fls("dt dd", fDtDd); Fl("dl", fDl); Fl("tr", fTr); Fls("table tbody thead tfoot", fTableBox);
    Fls("td th", fCell); Fls("option optgroup", fOpt); Fls("script template", fHide); Fl("p", fP); Fl("button", fButton);
    D("tagName", dTagName); D("nodeName", dNodeName); D("nodeType", dNodeType); D("id", dId); D("className", dClassName);
    D("textContent", dTextContent); D("innerText", dInnerText); D("innerHTML", dInnerHTML); D("outerHTML", dOuterHTML);
    D("children", dChildren); D("childNodes", dChildNodes); D("firstChild", dFirstChild); D("lastChild", dLastChild);
    D("firstElementChild", dFirstEl); D("lastElementChild", dLastEl); D("parentNode", dParentNode); D("parentElement", dParentEl);
    D("nextSibling", dNextSib); D("previousSibling", dPrevSib); D("nextElementSibling", dNextEl); D("previousElementSibling", dPrevEl);
    D("childElementCount", dChildCount); D("style", dStyle); D("classList", dClassList); D("value", dValue); D("title", dTitle);
    D("hidden", dHidden); D("checked", dChecked); D("disabled", dDisabled); D("selected", dSelected); D("nodeValue", dNodeValue);
    D("data", dNodeValue); D("body", dBody); D("head", dHead); D("documentElement", dDocEl); D("readyState", dReadyState);
    D("cookie", dCookie); D("URL", dURL); D("ownerDocument", dOwnerDoc); D("isConnected", dConnected); D("dataset", dDataset);
    D("location", dLocation); D("defaultView", dDefaultView); D("currentScript", dCurScript);
    Ds("href src name type alt placeholder rel target lang dir action method content", dAttrStr);
    D("getElementById", xGetById); D("querySelector", xQuery); D("querySelectorAll", xQueryAll); D("getElementsByTagName", xByTag);
    D("getElementsByClassName", xByClass); D("getElementsByName", xGetByName); D("createElement", xCreate);
    D("createTextNode", xCreateText); D("createDocumentFragment", xFragment); D("appendChild", xAppend); D("removeChild", xRemoveChild);
    D("insertBefore", xInsertBefore); D("replaceChild", xReplaceChild); D("setAttribute", xSetAttr); D("getAttribute", xGetAttr);
    D("removeAttribute", xRemoveAttr); D("hasAttribute", xHasAttr); D("toggleAttribute", xToggleAttr);
    D("addEventListener", xListen); D("removeEventListener", xUnlisten); D("remove", xRemove); D("append", xAppendN);
    D("prepend", xPrepend); D("after", xAfter); D("before", xBefore); D("replaceWith", xReplaceWith); D("closest", xClosest);
    D("matches", xMatches); D("contains", xContains); D("hasChildNodes", xHasKids); D("cloneNode", xClone); D("write", xWrite);
    D("writeln", xWriteln); D("click", xClick); D("insertAdjacentHTML", xAdjacent); D("getBoundingClientRect", xRect);
    Ds("focus blur scrollIntoView select setSelectionRange", xNoop);
    (* the page's url *)
    n := 0; WHILE (n < LEN(url)) & (url[n] # 0X) & (n < 1999) DO b[n] := url[n]; INC(n) END; pageUrl := ZyN7v7.NewStr(b, n);
    (* the window: the global object *)
    ZyN7v7.G("window", kO, ZyN7v7.global); ZyN7v7.G("self", kO, ZyN7v7.global); ZyN7v7.G("parent", kO, ZyN7v7.global); ZyN7v7.G("top", kO, ZyN7v7.global);
    document := NewNode(aDoc); ZyN7v7.SetRoot(document); ZyN7v7.G("document", kO, document);
    ZyN7v7.M(ZyN7v7.global, "addEventListener", xListen); ZyN7v7.M(ZyN7v7.global, "removeEventListener", xUnlisten);
    ZyN7v7.M(ZyN7v7.global, "setTimeout", xTimeout); ZyN7v7.M(ZyN7v7.global, "setInterval", xInterval); ZyN7v7.M(ZyN7v7.global, "clearTimeout", xClear);
    ZyN7v7.M(ZyN7v7.global, "clearInterval", xClear); ZyN7v7.M(ZyN7v7.global, "requestAnimationFrame", xFrame); ZyN7v7.M(ZyN7v7.global, "cancelAnimationFrame", xClear);
    ZyN7v7.M(ZyN7v7.global, "queueMicrotask", xMicro); ZyN7v7.M(ZyN7v7.global, "alert", xAlert); ZyN7v7.M(ZyN7v7.global, "confirm", xConfirm); ZyN7v7.M(ZyN7v7.global, "prompt", xPrompt);
    ZyN7v7.M(ZyN7v7.global, "getComputedStyle", xComputed); ZyN7v7.M(ZyN7v7.global, "matchMedia", xMedia);
    ZyN7v7.M(ZyN7v7.global, "encodeURIComponent", xEncURI); ZyN7v7.M(ZyN7v7.global, "encodeURI", xEncURI + 10); ZyN7v7.M(ZyN7v7.global, "decodeURIComponent", xDecURI);
    ZyN7v7.M(ZyN7v7.global, "decodeURI", xDecURI); ZyN7v7.M(ZyN7v7.global, "scrollTo", xNoop); ZyN7v7.M(ZyN7v7.global, "scroll", xNoop); ZyN7v7.M(ZyN7v7.global, "scrollBy", xNoop);
    ZyN7v7.M(ZyN7v7.global, "focus", xNoop); ZyN7v7.M(ZyN7v7.global, "blur", xNoop); ZyN7v7.M(ZyN7v7.global, "postMessage", xNoop);
    ZyN7v7.G("innerWidth", kI, 412); ZyN7v7.G("innerHeight", kI, 892); ZyN7v7.G("outerWidth", kI, 412); ZyN7v7.G("outerHeight", kI, 892);
    ZyN7v7.G("devicePixelRatio", kI, 2); ZyN7v7.G("scrollX", kI, 0); ZyN7v7.G("scrollY", kI, 0); ZyN7v7.G("pageXOffset", kI, 0); ZyN7v7.G("pageYOffset", kI, 0);
    o := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.G("performance", kO, o); ZyN7v7.M(o, "now", xNow);
    o := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.G("Date", kO, o); ZyN7v7.M(o, "now", xNow);
    o := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.G("screen", kO, o); ZyN7v7.SetOwn(o, ZyN7v7.Atom("width"), kI, 412, 0.0); ZyN7v7.SetOwn(o, ZyN7v7.Atom("height"), kI, 892, 0.0);
    o := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.G("navigator", kO, o);
    i := 0; ZyN7v7.AddStr(tb, i, "Mozilla/5.0 (Linux; Android 14) Ozana/9 ZyN7/2"); k := ZyN7v7.NewStr(tb, i); ZyN7v7.SetOwn(o, ZyN7v7.Atom("userAgent"), kS, k, 0.0);
    ZyN7v7.SetOwn(o, ZyN7v7.Atom("language"), kS, ZyN7v7.AtomStr(ZyN7v7.Atom("ro-RO")), 0.0); ZyN7v7.SetOwn(o, ZyN7v7.Atom("platform"), kS, ZyN7v7.AtomStr(ZyN7v7.Atom("Linux")), 0.0);
    ZyN7v7.SetOwn(o, ZyN7v7.Atom("onLine"), kB, 1, 0.0); ZyN7v7.SetOwn(o, ZyN7v7.Atom("cookieEnabled"), kB, 0, 0.0);
    o := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.G("localStorage", kO, o);
    ZyN7v7.M(o, "getItem", xGetItem); ZyN7v7.M(o, "setItem", xSetItem); ZyN7v7.M(o, "removeItem", xRemoveItem); ZyN7v7.M(o, "clear", xClearItems);
    o := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.G("sessionStorage", kO, o);
    ZyN7v7.M(o, "getItem", xGetItem); ZyN7v7.M(o, "setItem", xSetItem); ZyN7v7.M(o, "removeItem", xRemoveItem); ZyN7v7.M(o, "clear", xClearItems);
    (* location: the parts of the url *)
    o := ZyN7v7.NewObj(oPlain, ZyN7v7.objectProto); ZyN7v7.G("location", kO, o); ZyN7v7.SetOwn(o, aHref, kS, pageUrl, 0.0);
    ZyN7v7.M(o, "assign", xAssign); ZyN7v7.M(o, "replace", xAssign); ZyN7v7.M(o, "reload", xNoop);
    k := 0; WHILE (k < n) & (b[k] # ":") DO INC(k) END;   (* https: *)
    IF k < n THEN
      UrlPart(o, "protocol", 0, k + 1); h := k + 1; WHILE (h < n) & (b[h] = "/") DO INC(h) END;
      ps := h; WHILE (ps < n) & (b[ps] # "/") & (b[ps] # "?") & (b[ps] # "#") DO INC(ps) END;
      UrlPart(o, "host", h, ps); q := h; WHILE (q < ps) & (b[q] # ":") DO INC(q) END; UrlPart(o, "hostname", h, q);
      UrlPart(o, "origin", 0, ps);
      q := ps; WHILE (q < n) & (b[q] # "?") & (b[q] # "#") DO INC(q) END;
      IF q > ps THEN UrlPart(o, "pathname", ps, q) ELSE ZyN7v7.SetOwn(o, ZyN7v7.Atom("pathname"), kS, ZyN7v7.AtomStr(ZyN7v7.Atom("/")), 0.0) END;
      hs := q; WHILE (hs < n) & (b[hs] # "#") DO INC(hs) END;
      UrlPart(o, "search", q, hs); UrlPart(o, "hash", hs, n)
    END;
    vnow := 0; timerSeq := 0; runs := 0; dirty := FALSE; anyDelegate := FALSE; curScript := -1; docState := ZyN7v7.Atom("loading")
  END InitDom;

  PROCEDURE LoadHtml(name: ARRAY OF CHAR): BOOLEAN;   (* the page into hb; FALSE: not there, or too big *)
    VAR h, c: INTEGER; ok: BOOLEAN;
  BEGIN
    hn := 0; h := File.Open(name); ok := h >= 0;
    IF ok THEN
      c := File.Read(h);
      WHILE (c >= 0) & (hn < HB DIV 2) DO hb[hn] := CHR(c); INC(hn); c := File.Read(h) END;
      ok := c < 0; File.Close(h)
    END;
    hb[hn] := 0X; hTop := hn + 1
    RETURN ok
  END LoadHtml;

  PROCEDURE HasScripts(): BOOLEAN;   (* <script somewhere, with code in it *)
    VAR i: INTEGER; found: BOOLEAN; c: CHAR;
  BEGIN
    i := 0; found := FALSE;
    WHILE ~found & (i + 8 < hn) DO
      IF hb[i] = "<" THEN
        c := hb[i + 1]; IF (c = "s") OR (c = "S") THEN found := HbIs(i + 1, "script") OR HbIs(i + 1, "SCRIPT") END
      END;
      INC(i)
    END
    RETURN found
  END HasScripts;

  PROCEDURE IsJs(e: INTEGER): BOOLEAN;   (* a script that is JavaScript (written in the page, or from elsewhere) *)
  BEGIN
    RETURN ((AttrP(e, aType) < 0) OR (ALen(AttrP(e, aType)) = 0) OR AttrIs(e, aType, "text/javascript")
      OR AttrIs(e, aType, "application/javascript") OR AttrIs(e, aType, "application/ecmascript"))
  END IsJs;

  PROCEDURE SrcOf(e: INTEGER; VAR s: ARRAY OF CHAR);   (* the address in src= (as written in the page) *)
    VAR p, n, k: INTEGER;
  BEGIN
    p := AttrP(e, aSrc); n := 0;
    IF p >= 0 THEN n := 0; AddAttr(p, tb, n); IF n > LEN(s) - 1 THEN n := 0 END; FOR k := 0 TO n - 1 DO s[k] := tb[k] END END;
    s[n] := 0X
  END SrcOf;

  PROCEDURE Has(VAR s: ARRAY OF CHAR; t: ARRAY OF CHAR): BOOLEAN;   (* t is in s *)
    VAR i, j: INTEGER; found: BOOLEAN;
  BEGIN
    found := FALSE; i := 0;
    WHILE ~found & (s[i] # 0X) DO
      j := 0; WHILE (t[j] # 0X) & (s[i + j] = t[j]) DO INC(j) END;
      found := t[j] = 0X; INC(i)
    END
    RETURN found
  END Has;

  PROCEDURE Tracker(VAR s: ARRAY OF CHAR): BOOLEAN;   (* ads and counting of visitors: she does not fetch them *)
  BEGIN
    RETURN Has(s, "googletagmanager") OR Has(s, "google-analytics") OR Has(s, "doubleclick") OR Has(s, "googlesyndication")
      OR Has(s, "adsystem") OR Has(s, "facebook") OR Has(s, "chartbeat") OR Has(s, "scorecardresearch") OR Has(s, "taboola")
      OR Has(s, "outbrain") OR Has(s, "hotjar") OR Has(s, "criteo") OR Has(s, "adnxs") OR Has(s, "prebid") OR Has(s, "/ads")
      OR Has(s, "analytics") OR Has(s, "optimizely") OR Has(s, "segment.") OR Has(s, "newrelic") OR Has(s, "onetrust")
  END Tracker;

  PROCEDURE NeedOf(VAR s: ARRAY OF CHAR): INTEGER;   (* which of the scripts from elsewhere s is; -1 *)
    VAR k, r, i: INTEGER;
  BEGIN
    r := -1; k := 0;
    WHILE (r < 0) & (k < needN) DO
      i := 0; WHILE (needUrl[k][i] # 0X) & (needUrl[k][i] = s[i]) DO INC(i) END;
      IF needUrl[k][i] = s[i] THEN r := k END; INC(k)
    END
    RETURN r
  END NeedOf;

  PROCEDURE LoadScript(k: INTEGER): INTEGER;   (* zsK.js into hob: its length; -1 when it is not there *)
    VAR h, c, n: INTEGER; nm: ARRAY 16 OF CHAR;
  BEGIN
    nm := "zs00.js"; nm[2] := CHR(ORD("0") + k DIV 10); nm[3] := CHR(ORD("0") + k MOD 10);
    n := -1; h := File.Open(nm);
    IF h >= 0 THEN
      n := 0; c := File.Read(h); WHILE (c >= 0) & (n < HOB - 1) DO hob[n] := CHR(c); INC(n); c := File.Read(h) END;
      File.Close(h)
    END
    RETURN n
  END LoadScript;

  PROCEDURE RunScripts(VAR nRun, nOut: INTEGER);   (* the page's scripts, in order (with full: those from elsewhere too) *)
    VAR list, j, e, p, t, s, k, x, n, i: INTEGER; u: ARRAY 600 OF CHAR;
  BEGIN
    nRun := 0; nOut := 0;
    list := ZyN7v7.NewArr(); ZyN7v7.SetOwn(document, ZyN7v7.Atom("#scripts"), kO, list, 0.0); s := ZyN7v7.AtomStr(aScript); x := Search(document, 2, s, list);
    FOR j := 0 TO ZyN7v7.oLen[list] - 1 DO
      p := ZyN7v7.ArrGet(list, j); e := ZyN7v7.pI[p];
      IF IsJs(e) & Inside(e, document) & (AttrP(e, aSrc) >= 0) THEN   (* from elsewhere (ZyN7 step 3) *)
        SrcOf(e, u);
        IF (u[0] # 0X) & ~Tracker(u) THEN
          IF ~full THEN
            INC(nOut); IF (needN < NNEED) & (NeedOf(u) < 0) THEN i := 0; WHILE u[i] # 0X DO needUrl[needN][i] := u[i]; INC(i) END; needUrl[needN][i] := 0X; INC(needN) END
          ELSE
            k := NeedOf(u); n := -1; IF k >= 0 THEN n := LoadScript(k) END;
            IF n >= 0 THEN
              curScript := e;
              IF ZyN7v7.RunCode(hob, 0, n) THEN INC(nRun)
              ELSE k := 0; ZyN7v7.AddStr(tb, k, "ZyN7: no more room for "); ZyN7v7.AddStr(tb, k, u); ZyN7v7.WriteOut(tb, k)
              END;
              ZyN7v7.TopReset
            ELSE INC(nOut)
            END
          END
        END
      ELSIF IsJs(e) & Inside(e, document) THEN
        t := KidAt(e, 0); p := -1; IF t >= 0 THEN p := ZyN7v7.FindOwn(t, aText) END;
        IF (p >= 0) & (ZyN7v7.pK[p] = kI) THEN
          curScript := e;
          IF ZyN7v7.RunCode(hb, ZyN7v7.pI[p], FLOOR(ZyN7v7.pR[p])) THEN INC(nRun)
          ELSE k := 0; ZyN7v7.AddStr(tb, k, "ZyN7: a script too long for her"); ZyN7v7.WriteOut(tb, k)
          END;
          ZyN7v7.TopReset
        END
      END
    END;
    curScript := -1
  END RunScripts;

  PROCEDURE NavTarget(): INTEGER;   (* the address the scripts went to (location.href = ...); noStr *)
    VAR p, o, r: INTEGER;
  BEGIN
    r := noStr; p := ZyN7v7.FindOwn(ZyN7v7.global, aLocation);
    IF (p >= 0) & (ZyN7v7.pK[p] = kS) THEN r := ZyN7v7.pI[p]
    ELSIF (p >= 0) & (ZyN7v7.pK[p] = kO) THEN
      o := ZyN7v7.pI[p]; p := ZyN7v7.FindOwn(o, aHref);
      IF (p >= 0) & (ZyN7v7.pK[p] = kS) & ~ZyN7v7.SameStr(ZyN7v7.pI[p], pageUrl) THEN r := ZyN7v7.pI[p] END
    END
    RETURN r
  END NavTarget;

  (* ---------- CSS (ZyN7Dom7): the rules of <style> that hide (display: none, visibility: hidden) or show ---------- *)

  PROCEDURE CLow(k: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN c := cssB[k]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END CLow;

  PROCEDURE CIs(k, to: INTEGER; w: ARRAY OF CHAR): BOOLEAN;   (* cssB at k starts with w (small letters) *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (w[i] # 0X) & (k + i < to) & (CLow(k + i) = w[i]) DO INC(i) END
    RETURN w[i] = 0X
  END CIs;

  PROCEDURE CFind(from, to: INTEGER; w: ARRAY OF CHAR): INTEGER;   (* where w is in cssB[from .. to); -1 *)
    VAR k: INTEGER;
  BEGIN k := from; WHILE (k < to) & ~CIs(k, to, w) DO INC(k) END; IF k >= to THEN k := -1 END
    RETURN k
  END CFind;

  PROCEDURE CSkip(VAR k: INTEGER; to: INTEGER);   (* spaces and comments *)
    VAR go: BOOLEAN;
  BEGIN
    go := TRUE;
    WHILE go & (k < to) DO
      IF ZyN7v7.IsSpace(cssB[k]) THEN INC(k)
      ELSIF (cssB[k] = "/") & (k + 1 < to) & (cssB[k + 1] = "*") THEN
        k := k + 2; WHILE (k + 1 < to) & ~((cssB[k] = "*") & (cssB[k + 1] = "/")) DO INC(k) END; k := k + 2
      ELSE go := FALSE
      END
    END
  END CSkip;

  PROCEDURE CBlockEnd(k, to: INTEGER): INTEGER;   (* cssB[k] is a {: where its } is (after it) *)
    VAR d: INTEGER;
  BEGIN
    d := 0;
    REPEAT
      IF cssB[k] = "{" THEN INC(d) ELSIF cssB[k] = "}" THEN DEC(d) END; INC(k)
    UNTIL (d = 0) OR (k >= to)
    RETURN k
  END CBlockEnd;

  PROCEDURE CNum(k, to: INTEGER): INTEGER;   (* the width after "max-width:" (px; em as 16 px); -1 *)
    VAR n: INTEGER; em: BOOLEAN;
  BEGIN
    WHILE (k < to) & ((cssB[k] = ":") OR ZyN7v7.IsSpace(cssB[k])) DO INC(k) END;
    n := -1; IF (k < to) & (cssB[k] >= "0") & (cssB[k] <= "9") THEN n := 0 END;
    WHILE (k < to) & (cssB[k] >= "0") & (cssB[k] <= "9") DO n := n * 10 + ORD(cssB[k]) - ORD("0"); INC(k) END;
    WHILE (k < to) & ((cssB[k] >= "0") & (cssB[k] <= "9") OR (cssB[k] = ".")) DO INC(k) END;
    em := CIs(k, to, "em") OR CIs(k, to, "rem"); IF em & (n >= 0) THEN n := n * 16 END
    RETURN n
  END CNum;

  PROCEDURE MediaOk(from, to: INTEGER): BOOLEAN;   (* @media ...: true on a phone (a screen about 400 px wide, standing) *)
    VAR ok: BOOLEAN; k, n: INTEGER;
  BEGIN
    ok := ~((CFind(from, to, "print") >= 0) & (CFind(from, to, "screen") < 0));
    IF CFind(from, to, "landscape") >= 0 THEN ok := FALSE END;
    IF CFind(from, to, "prefers-color-scheme") >= 0 THEN ok := FALSE END;
    k := CFind(from, to, "max-width"); IF k >= 0 THEN n := CNum(k + 9, to); IF (n >= 0) & (n < 400) THEN ok := FALSE END END;
    k := CFind(from, to, "min-width"); IF k >= 0 THEN n := CNum(k + 9, to); IF n > 400 THEN ok := FALSE END END
    RETURN ok
  END MediaOk;

  PROCEDURE CssDisp(from, to: INTEGER): INTEGER;   (* the declarations cssB[from .. to): 1 hide, 2 show, 0 neither *)
    VAR k, r, v: INTEGER;
  BEGIN
    r := 0; k := from;
    WHILE k < to DO
      IF CIs(k, to, "display") & ((k = from) OR ~((CLow(k - 1) >= "a") & (CLow(k - 1) <= "z") OR (cssB[k - 1] = "-"))) THEN
        v := k + 7; WHILE (v < to) & ZyN7v7.IsSpace(cssB[v]) DO INC(v) END;
        IF (v < to) & (cssB[v] = ":") THEN
          INC(v); WHILE (v < to) & ZyN7v7.IsSpace(cssB[v]) DO INC(v) END;
          IF CIs(v, to, "none") THEN r := 1 ELSE r := 2 END
        END
      ELSIF CIs(k, to, "visibility") THEN
        v := k + 10; WHILE (v < to) & ((cssB[v] = ":") OR ZyN7v7.IsSpace(cssB[v])) DO INC(v) END;
        IF CIs(v, to, "hidden") OR CIs(v, to, "collapse") THEN r := 1 END
      END;
      INC(k)
    END
    RETURN r
  END CssDisp;

  PROCEDURE CssSel(from, to, disp: INTEGER);   (* one selector (no commas) of a rule that hides or shows *)
    VAR k, sp, d: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    WHILE (from < to) & ZyN7v7.IsSpace(cssB[from]) DO INC(from) END;
    WHILE (to > from) & ZyN7v7.IsSpace(cssB[to - 1]) DO DEC(to) END;
    ok := (from < to) & (cssR < NCSS); k := from; sp := 0; d := 0;
    WHILE ok & (k < to) DO   (* what ZyN7 cannot judge: :hover, :not(...), ::before, + and ~ *)
      c := cssB[k];
      IF c = "[" THEN INC(d) ELSIF c = "]" THEN DEC(d)
      ELSIF d = 0 THEN
        IF (c = "+") OR (c = "~") OR (c = "(") OR (c = "@") THEN ok := FALSE
        ELSIF c = ":" THEN ok := CIs(k, to, ":first-child") OR CIs(k, to, ":last-child"); IF ok THEN INC(sp, 10) END
        ELSIF c = "#" THEN INC(sp, 100)
        ELSIF c = "." THEN INC(sp, 10)
        ELSIF ((c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z")) & ((k = from) OR ZyN7v7.IsSpace(cssB[k - 1]) OR (cssB[k - 1] = ">")) THEN INC(sp)
        END
      END;
      IF c = "[" THEN INC(sp, 10) END;
      INC(k)
    END;
    IF ok THEN cFrom[cssR] := from; cTo[cssR] := to; cDisp[cssR] := disp; cSpec[cssR] := sp; INC(cssR) END
  END CssSel;

  PROCEDURE CssRules(from, to: INTEGER; on: BOOLEAN);   (* the rules in cssB[from .. to) *)
    VAR k, s, e, b, disp, d: INTEGER;
  BEGIN
    k := from;
    WHILE k < to DO
      CSkip(k, to);
      IF k < to THEN
        IF cssB[k] = "@" THEN
          s := k; WHILE (k < to) & (cssB[k] # "{") & (cssB[k] # ";") DO INC(k) END;
          IF (k < to) & (cssB[k] = "{") THEN
            e := CBlockEnd(k, to);
            IF CIs(s, to, "@media") THEN CssRules(k + 1, e - 1, on & MediaOk(s + 6, k))
            ELSIF CIs(s, to, "@supports") THEN CssRules(k + 1, e - 1, on)
            END;
            k := e
          ELSE INC(k)
          END
        ELSIF cssB[k] = "}" THEN INC(k)
        ELSE
          s := k; WHILE (k < to) & (cssB[k] # "{") DO INC(k) END;
          IF k < to THEN
            b := k; e := CBlockEnd(k, to);
            disp := 0; IF on THEN disp := CssDisp(b + 1, e - 1) END;
            IF disp # 0 THEN   (* its selectors, one by one *)
              d := 0; k := s;
              WHILE k < b DO
                IF cssB[k] = "(" THEN INC(d) ELSIF cssB[k] = ")" THEN DEC(d)
                ELSIF (cssB[k] = ",") & (d = 0) THEN CssSel(s, k, disp); s := k + 1
                END;
                INC(k)
              END;
              CssSel(s, b, disp)
            END;
            k := e
          END
        END
      END
    END
  END CssRules;

  PROCEDURE CssFile(e: INTEGER);   (* <link rel=stylesheet href=...>: asked (Needs), or its text into cssB (full) *)
    VAR p, n, k, i: INTEGER; u: ARRAY 600 OF CHAR;
  BEGIN
    p := AttrP(e, aHref); n := 0; IF p >= 0 THEN AddAttr(p, tb, n); IF n > 599 THEN n := 0 END END;
    FOR k := 0 TO n - 1 DO u[k] := tb[k] END; u[n] := 0X;
    IF (n > 0) & ~Has(u, "font") & ~Has(u, "print") THEN
      IF ~full THEN
        IF (cssF < NCSSF) & (needN < NNEED) & (NeedOf(u) < 0) THEN
          i := 0; WHILE u[i] # 0X DO needUrl[needN][i] := u[i]; INC(i) END; needUrl[needN][i] := 0X; INC(needN); INC(cssF)
        END
      ELSE
        k := NeedOf(u); n := -1; IF k >= 0 THEN n := LoadScript(k) END;
        i := 0; WHILE (i < n) & (cssN < CSSB - 1) DO cssB[cssN] := hob[i]; INC(cssN); INC(i) END;
        IF cssN < CSSB - 1 THEN cssB[cssN] := 0AX; INC(cssN) END
      END
    END
  END CssFile;

  PROCEDURE CssTake(e: INTEGER);   (* the <style> and <link rel=stylesheet> elements under e: their text into cssB *)
    VAR a, p, m: INTEGER;
  BEGIN
    IF (TagOf(e) = ZyN7v7.Atom("link")) & AttrIs(e, ZyN7v7.Atom("rel"), "stylesheet") THEN
      m := AttrP(e, ZyN7v7.Atom("media"));
      IF (m < 0) OR AttrIs(e, ZyN7v7.Atom("media"), "screen") OR AttrIs(e, ZyN7v7.Atom("media"), "all") THEN CssFile(e) END
    ELSIF TagOf(e) = ZyN7v7.Atom("style") THEN
      m := AttrP(e, ZyN7v7.Atom("media"));
      IF (m < 0) OR AttrIs(e, ZyN7v7.Atom("media"), "screen") OR AttrIs(e, ZyN7v7.Atom("media"), "all") THEN
        TextOf(e, FALSE, cssB, cssN); IF cssN < CSSB - 1 THEN cssB[cssN] := 0AX; INC(cssN) END
      END
    ELSIF TagOf(e) # aHText THEN
      a := ObjOf(e, aKids);
      IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF ZyN7v7.pK[p] = kO THEN CssTake(ZyN7v7.pI[p]) END; p := ZyN7v7.pNext[p] END END
    END
  END CssTake;

  PROCEDURE CssLoad;   (* after the page is parsed: its CSS that hides or shows *)
    VAR k, n, m, r, i: INTEGER;
  BEGIN
    cssN := 0; cssR := 0; cssF := 0; aCss := ZyN7v7.Atom("#css"); CssTake(document);
    IF cssN > 0 THEN CssRules(0, cssN, TRUE) END;
    m := 0; r := 0;   (* only the selectors stay, in a small string of JavaScript *)
    FOR k := 0 TO cssR - 1 DO
      n := cTo[k] - cFrom[k];
      IF m + n + 1 < CSSSEL THEN
        FOR i := 0 TO n - 1 DO cssSel[m + i] := cssB[cFrom[k] + i] END; cssSel[m + n] := " ";
        cFrom[r] := m; cTo[r] := m + n; cDisp[r] := cDisp[k]; cSpec[r] := cSpec[k]; INC(r); m := m + n + 1
      END
    END;
    cssR := r; cssStr := noStr;
    IF cssR > 0 THEN cssStr := ZyN7v7.NewStr(cssSel, m); ZyN7v7.SetOwn(ZyN7v7.global, aCss, kS, cssStr, 0.0) END
  END CssLoad;

  PROCEDURE CssMark(e: INTEGER);   (* each element under e that the CSS hides gets #css (Ser leaves it out) *)
    VAR a, p, k, best, bs, st: INTEGER; hide: BOOLEAN;
  BEGIN
    IF IsElement(e) THEN
      best := 0; bs := -1;
      FOR k := 0 TO cssR - 1 DO
        IF (cSpec[k] >= bs) & MatchCx(e, cssStr, cFrom[k], cTo[k]) THEN best := cDisp[k]; bs := cSpec[k] END
      END;
      hide := best = 1;
      IF (AttrP(e, aStyleA) >= 0) OR (ObjOf(e, aStyle) >= 0) THEN   (* the element's own style is stronger *)
        st := StyleOf(e); p := ZyN7v7.FindOwn(st, aDisplay);
        IF (p >= 0) & (ZyN7v7.pK[p] = kS) & (ZyN7v7.SLen(ZyN7v7.pI[p]) > 0) THEN hide := ZyN7v7.SameStr(ZyN7v7.pI[p], ZyN7v7.AtomStr(aNone)) END
      END;
      IF hide THEN ZyN7v7.SetOwn(e, aCss, kB, 1, 0.0) ELSIF ZyN7v7.FindOwn(e, aCss) >= 0 THEN ZyN7v7.DelOwn(e, aCss) END
    ELSE hide := FALSE
    END;
    IF ~hide & (TagOf(e) # aHText) THEN
      a := ObjOf(e, aKids);
      IF a >= 0 THEN p := ZyN7v7.oFirst[a]; WHILE p >= 0 DO IF ZyN7v7.pK[p] = kO THEN CssMark(ZyN7v7.pI[p]) END; p := ZyN7v7.pNext[p] END END
    END
  END CssMark;

  PROCEDURE HasCss(): BOOLEAN;   (* <style somewhere, or style="display: none": the page goes through ZyN7Dom too *)
    VAR i: INTEGER; found: BOOLEAN;
  BEGIN
    i := 0; found := FALSE;
    WHILE ~found & (i + 8 < hn) DO
      IF (hb[i] = "<") & ((hb[i + 1] = "s") OR (hb[i + 1] = "S")) THEN found := HbIs(i + 1, "style") OR HbIs(i + 1, "STYLE")
      ELSIF (hb[i] = ":") & ((hb[i + 1] = "n") OR (hb[i + 2] = "n")) THEN found := HbIs(i + 1, "none") OR HbIs(i + 2, "none")
      ELSIF (hb[i] = "y") & (i >= 2) THEN found := HbIs(i - 2, "stylesheet")
      END;
      INC(i)
    END
    RETURN found
  END HasCss;

  PROCEDURE WritePage(outFile: ARRAY OF CHAR): BOOLEAN;
    VAR h, k: INTEGER; old: BOOLEAN;
  BEGIN
    hon := 0; anyDelegate := anyDelegate OR Listens(ZyN7v7.global, aClick) OR Listens(document, aClick);
    old := ZyN7v7.noGc; ZyN7v7.SetNoGc(TRUE); CssMark(document); ZyN7v7.SetNoGc(old);
    Ser(document, TRUE, FALSE, FALSE);
    ZyN7v7.CloseOut; conH := -1;   (* the console is closed first *)
    h := File.Create(outFile);
    IF h >= 0 THEN FOR k := 0 TO hon - 1 DO File.Write(h, ORD(hob[k])) END; File.Close(h) END
    RETURN h >= 0
  END WritePage;

  PROCEDURE Note(s: ARRAY OF CHAR; v: INTEGER);
    VAR n: INTEGER;
  BEGIN n := 0; ZyN7v7.AddStr(tb, n, s); ZyN7v7.AddInt(tb, n, v); ZyN7v7.WriteOut(tb, n)
  END Note;

  PROCEDURE ConMore(consoleFile: ARRAY OF CHAR);   (* the console again, keeping what the page wrote before (a tap, a fetch) *)
    VAR h, c, n, k: INTEGER;
  BEGIN
    n := 0; h := File.Open(consoleFile);
    IF h >= 0 THEN c := File.Read(h); WHILE (c >= 0) & (n < 200000) DO hob[n] := CHR(c); INC(n); c := File.Read(h) END; File.Close(h) END;
    conH := ZyN7v7.OpenOut(consoleFile);
    FOR k := 0 TO n - 1 DO ZyN7v7.OutByte(ORD(hob[k])) END
  END ConMore;

  PROCEDURE TapPath(n: INTEGER): BOOLEAN;   (* the tap on node n is kept as the way to it from the document *)
    VAR a, p, k, e, d, i, t: INTEGER; ok: BOOLEAN; path: ARRAY 48 OF INTEGER;
  BEGIN
    ok := tapN < 64; e := n; d := 0;
    WHILE ok & (e # document) DO
      a := ObjOf(e, aParent); ok := (a >= 0) & (d < 48);
      IF ok THEN
        p := ObjOf(a, aKids); k := -1; i := 0;
        IF p >= 0 THEN t := ZyN7v7.oFirst[p]; WHILE (t >= 0) & (k < 0) DO IF (ZyN7v7.pK[t] = kO) & (ZyN7v7.pI[t] = e) THEN k := i END; INC(i); t := ZyN7v7.pNext[t] END END;
        ok := k >= 0; path[d] := k; INC(d); e := a
      END
    END;
    IF ok THEN FOR i := 0 TO d - 1 DO tapP[tapN][i] := path[d - 1 - i] END; tapL[tapN] := d; INC(tapN) END
    RETURN ok
  END TapPath;

  PROCEDURE TapNode(k: INTEGER): INTEGER;   (* the node of tap k, in the page as it is now; -1 *)
    VAR e, i, a, p: INTEGER;
  BEGIN
    e := document; i := 0;
    WHILE (e >= 0) & (i < tapL[k]) DO
      a := ObjOf(e, aKids); e := -1;
      IF a >= 0 THEN p := ZyN7v7.ArrGet(a, tapP[k][i]); IF (p >= 0) & (ZyN7v7.pK[p] = kO) THEN e := ZyN7v7.pI[p] END END;
      INC(i)
    END
    RETURN e
  END TapNode;

  PROCEDURE Go(outFile, consoleFile, url: ARRAY OF CHAR): INTEGER;   (* the page in hb, from the start *)
    VAR r, nRun, nOut, x: INTEGER; b: BOOLEAN;
  BEGIN
    r := 0; INC(zGen); fN := 0; fMiss := FALSE;
    x := 0; WHILE (x < 599) & (x < LEN(url)) & (url[x] # 0X) DO pUrl[x] := url[x]; INC(x) END; pUrl[x] := 0X;
    ZyN7v7.Start(-1); conH := ZyN7v7.OpenOut(consoleFile); InitDom(url); ZyN7v7.SetLimit(3000000); hTop := hn + 1;
    ParseHtml(0, hn, document); dirty := FALSE;
    IF ~ZyN7v7.err THEN
      IF ~full THEN needN := 0 END; CssLoad;
      RunScripts(nRun, nOut);
      docState := ZyN7v7.Atom("interactive"); b := Dispatch(document, ZyN7v7.Atom("DOMContentLoaded"), TRUE); ZyN7v7.TopReset;
      docState := ZyN7v7.Atom("complete"); b := Dispatch(ZyN7v7.global, ZyN7v7.Atom("load"), FALSE); ZyN7v7.TopReset;
      RunTimers(5000); ZyN7v7.TopReset;
      Note("ZyN7: scripts run ", nRun);
      IF (nOut > 0) & ~full THEN Note("ZyN7: scripts from elsewhere, to fetch: ", needN)
      ELSIF nOut > 0 THEN Note("ZyN7: scripts from elsewhere that did not come: ", nOut)
      END;
      FOR x := 0 TO tapN - 1 DO   (* the page runs again (its fetches came): the taps again, in their order *)
        nRun := TapNode(x);
        IF (nRun >= 0) & (ZyN7v7.oK[nRun] = oElem) THEN ZyN7v7.SetOwn(ZyN7v7.global, ZyN7v7.Atom("#tap"), kO, nRun, 0.0); b := Dispatch(nRun, aClick, TRUE); ZyN7v7.TopReset; RunTimers(2000); ZyN7v7.TopReset END
      END;
      Note("ZyN7: loop turns ", ZyN7v7.Steps()); fMiss := ZyN7v7.awaitMiss & (fN > 0);
      IF cssR > 0 THEN dirty := TRUE; Note("ZyN7: CSS rules that hide or show ", cssR) END;
      IF fCame > fN THEN fCame := fN END;
      x := NavTarget();
      IF x # noStr THEN r := 2 ELSIF dirty & WritePage(outFile) THEN r := 1 END
    ELSE ZyN7v7.TopReset
    END;
    ZyN7v7.CloseOut; conH := -1
    RETURN r
  END Go;

  PROCEDURE Page*(inFile, outFile, consoleFile, url: ARRAY OF CHAR): INTEGER;
    (* the page as it came, with its scripts written in it. 0: nothing to do (no scripts, nothing changed): show inFile as
       it is; 1: the page, after its scripts, is in outFile; 2: the scripts went to another address: Target gives it.
       After it, Needs: the scripts from elsewhere; fetched into zs00.js, zs01.js ..., Full runs the page with them. *)
    VAR r: INTEGER;
  BEGIN
    r := 0; full := FALSE; needN := 0; have := FALSE; fCame := 0; tapN := 0; fullDone := FALSE;
    IF LoadHtml(inFile) & (HasScripts() OR HasCss()) THEN have := TRUE; r := Go(outFile, consoleFile, url) ELSE INC(zGen) END
    RETURN r
  END Page;

  PROCEDURE Needs*(): INTEGER;   (* how many scripts from elsewhere the last Page wants (ads and counters left out) *)
  BEGIN RETURN needN
  END Needs;

  PROCEDURE NeedUrl*(k: INTEGER; VAR s: ARRAY OF CHAR);   (* the address of script k, as the page wrote it *)
    VAR i: INTEGER;
  BEGIN
    s[0] := 0X; IF (k >= 0) & (k < needN) THEN i := 0; WHILE (i < LEN(s) - 1) & (needUrl[k][i] # 0X) DO s[i] := needUrl[k][i]; INC(i) END; s[i] := 0X END
  END NeedUrl;

  PROCEDURE Full*(outFile, consoleFile, url: ARRAY OF CHAR): INTEGER;   (* the last page again, with the scripts from elsewhere that came *)
    VAR r: INTEGER;
  BEGIN
    r := 0; IF have THEN full := TRUE; fullDone := TRUE; r := Go(outFile, consoleFile, url); full := FALSE END
    RETURN r
  END Full;

  PROCEDURE LinkHref(e: INTEGER): INTEGER;   (* the a with a real href that e is in; -1 *)
    VAR r: INTEGER;
  BEGIN
    r := -1;
    WHILE (e >= 0) & (r < 0) DO
      IF (TagOf(e) = ZyN7v7.Atom("a")) & (AttrP(e, aHref) >= 0) & ~AttrStarts(e, aHref, "#") & ~AttrStarts(e, aHref, "javascript") THEN r := e END;
      e := ObjOf(e, aParent)
    END
    RETURN r
  END LinkHref;

  PROCEDURE Click*(g, n: INTEGER; outFile, consoleFile: ARRAY OF CHAR): INTEGER;
    (* a tap on node n of page g: 0: that page is not here any more; 1: the page again, in outFile; 2: go to Target *)
    VAR r, x, a: INTEGER; ok: BOOLEAN;
  BEGIN
    r := 0;
    IF (g = zGen) & (document >= 0) & (n >= 0) & (n < ZyN7v7.no) & (ZyN7v7.oK[n] = oElem) THEN
      ConMore(consoleFile); ZyN7v7.SetLimit(3000000); runs := 0; fMiss := FALSE;
      ZyN7v7.SetOwn(ZyN7v7.global, ZyN7v7.Atom("#tap"), kO, n, 0.0); ok := TapPath(n);
      ok := Dispatch(n, aClick, TRUE); ZyN7v7.TopReset; RunTimers(2000); ZyN7v7.TopReset;
      fMiss := ZyN7v7.awaitMiss & (fN > fCame);   (* an await of the tap waits for a fetch: when it came, page and taps again *)
      x := NavTarget(); a := LinkHref(n);
      IF x # noStr THEN r := 2
      ELSIF ok & (a >= 0) THEN x := AttrStr(a, aHref); ZyN7v7.SetOwn(ZyN7v7.global, aLocation, kS, x, 0.0); r := 2
      ELSIF WritePage(outFile) THEN r := 1
      END;
      ZyN7v7.CloseOut; conH := -1
    END
    RETURN r
  END Click;

  PROCEDURE FetchCame*(k, status: INTEGER; file, outFile, consoleFile: ARRAY OF CHAR): INTEGER;
    (* fetch k came (status 0: it did not): its promise settles, the page's .then run; 0 the page is the same, 1 again in
       outFile, 2 go to Target. When an await of the page waited for a fetch, the page runs again from the start once
       all its fetches came, now with their answers ready (as with the scripts from elsewhere) *)
    VAR r, a, p, h, c, n, x: INTEGER;
  BEGIN
    r := 0; a := ObjOf(ZyN7v7.global, ZyN7v7.Atom("#fetches"));
    IF (document >= 0) & (a >= 0) & (k >= 0) & (k < ZyN7v7.oLen[a]) & (k < NFETCH) THEN
      fSt[k] := status; n := 0;
      IF status # 0 THEN
        h := File.Open(file);
        IF h >= 0 THEN c := File.Read(h); WHILE (c >= 0) & (n < FANS) DO fAns[k][n] := CHR(c); INC(n); c := File.Read(h) END; File.Close(h) END
      END;
      fAnsN[k] := n; IF k >= fCame THEN fCame := k + 1 END;
      IF fMiss & (fCame >= fN) THEN full := fullDone; r := Go(outFile, consoleFile, pUrl); full := FALSE
      ELSE
        ConMore(consoleFile); ZyN7v7.SetLimit(3000000); runs := 0; dirty := FALSE;
        p := ZyN7v7.ArrGet(a, k); p := ZyN7v7.pI[p]; SettleFetch(k, p);
        ZyN7v7.TopReset; RunTimers(2000); ZyN7v7.TopReset;
        x := NavTarget();
        IF x # noStr THEN r := 2 ELSIF dirty & WritePage(outFile) THEN r := 1 END;
        ZyN7v7.CloseOut; conH := -1
      END
    END
    RETURN r
  END FetchCame;

  PROCEDURE Target*(VAR s: ARRAY OF CHAR);   (* where the page wants to go (after Page or Click gave 2) *)
    VAR x, k, n: INTEGER;
  BEGIN
    x := NavTarget(); IF x = noStr THEN x := ZyN7v7.AtomStr(0) END; n := ZyN7v7.SLen(x); IF n > LEN(s) - 1 THEN n := LEN(s) - 1 END;
    FOR k := 0 TO n - 1 DO s[k] := ZyN7v7.SCh(x, k) END; s[n] := 0X;
    x := ZyN7v7.FindOwn(ZyN7v7.global, aLocation); IF (x >= 0) & (ZyN7v7.pK[x] = kO) THEN ZyN7v7.SetOwn(ZyN7v7.pI[x], aHref, kS, pageUrl, 0.0) END
  END Target;

  PROCEDURE Gen*(): INTEGER;   (* the number of the page now *)
  BEGIN RETURN zGen
  END Gen;

  PROCEDURE ElemMethod(key: INTEGER): INTEGER;   (* a method of the nodes: its native; 0 *)
    VAR m: INTEGER;
  BEGIN m := 0; IF (key >= 0) & (key < ZyN7v7.MA) & (domId[key] >= 600) THEN m := domId[key] END
    RETURN m
  END ElemMethod;

BEGIN
  ZyN7v7.Hooks(ElemGet, ElemSet, ElemMethod, NativeAll); document := -1; zGen := 0; conH := -1; needN := 0; full := FALSE; have := FALSE
END ZyN7Dom12.
