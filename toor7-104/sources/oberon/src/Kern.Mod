MODULE Kern;  (* KERN (23 Dec 2026, Toor7-93): what the Oberon of Toor7 needs from the machine and from the kernel. Only the declarations; the
     bodies are in kern1.s (assembly). Addresses are counted from 512 GB, where the program lives, so they fit in an INTEGER.
     Pion & Claude *)

  TYPE Proc* = PROCEDURE; Sink* = PROCEDURE (c: CHAR);

  (* ---------- running commands: a trap comes back here, the system goes on ---------- *)
  PROCEDURE Call*(p: Proc): INTEGER; BEGIN RETURN 0 END Call;          (* 0 = it came back by itself; else: 1 + the exception, 100 = stopped with Ctrl+C *)
  PROCEDURE Arm*(on: BOOLEAN); BEGIN END Arm;                          (* Ctrl+C stops what runs (100) only while it is on *)
  PROCEDURE CallAt*(adr: INTEGER): INTEGER; BEGIN RETURN 0 END CallAt;  (* the same, for the procedure at adr *)
  PROCEDURE Trap*(k: INTEGER): INTEGER; BEGIN RETURN 0 END Trap;        (* about the last trap: 0 where (the instruction), 1 the address asked for, 2 its rbp, 3 1 = the stack was full, 2 = the memory, 4 the check: line * 8 + kind (1 index, 2 NIL, 3 type, 4 CASE, 5 ASSERT, 6 NIL procedure), 0 = none, 5 what Call gave, 8 .. 19 who called it *)
  PROCEDURE Get*(adr: INTEGER): INTEGER; BEGIN RETURN 0 END Get;        (* 4 bytes; 0 if adr is not in the program *)

  PROCEDURE Adr*(p: Proc): INTEGER; BEGIN RETURN 0 END Adr;            (* where a procedure is *)

  (* ---------- memory ---------- *)
  PROCEDURE Heap*(): INTEGER; BEGIN RETURN 0 END Heap;                  (* where the heap begins: above all variables of OBERON.ELF *)
  PROCEDURE Used*(): INTEGER; BEGIN RETURN 0 END Used;                  (* bytes taken by NEW since the last Collect *)
  PROCEDURE Free*(): INTEGER; BEGIN RETURN 0 END Free;                  (* bytes free in the heap *)
  PROCEDURE Mark*(from, to: INTEGER); BEGIN END Mark;                   (* the variables between these addresses: what they point to stays *)
  PROCEDURE MarkStack*; BEGIN END MarkStack;                            (* the same for the variables of the procedures that run now *)
  PROCEDURE Runs*(from, to: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Runs;   (* does a procedure that lies there run now? *)
  PROCEDURE SetCollector*(p: Proc); BEGIN END SetCollector;             (* called by NEW when there is no room *)
  PROCEDURE Sweep*(): INTEGER; BEGIN RETURN 0 END Sweep;                (* the rest goes; how many bytes came back *)

  (* ---------- time, text out ---------- *)
  PROCEDURE Time*(): INTEGER; BEGIN RETURN 0 END Time;                  (* ms since the start of Toor7 *)
  PROCEDURE Sleep*(ms: INTEGER); BEGIN END Sleep;
  PROCEDURE SetSink*(s: Sink); BEGIN END SetSink;                       (* where Out goes; without it: to the log of the kernel *)
  PROCEDURE Echo*(b: ARRAY OF CHAR; n: INTEGER); BEGIN END Echo;        (* n bytes to the log of the kernel (F1, the phone) *)

  (* ---------- the screen: a picture in memory, shown by Show ---------- *)
  PROCEDURE Open*(): BOOLEAN; BEGIN RETURN FALSE END Open;
  PROCEDURE Width*(): INTEGER; BEGIN RETURN 0 END Width;
  PROCEDURE Height*(): INTEGER; BEGIN RETURN 0 END Height;
  PROCEDURE Fill*(x, y, w, h, c: INTEGER); BEGIN END Fill;
  PROCEDURE Dot*(x, y, c: INTEGER); BEGIN END Dot;
  PROCEDURE Glyph*(x, y, w, h: INTEGER; VAR g: ARRAY OF CHAR; at, fg, bg: INTEGER); BEGIN END Glyph;   (* a letter: w * h bytes 0..15 from g[at] *)
  PROCEDURE Show*; BEGIN END Show;                                      (* without the rows of Ring *)
  PROCEDURE Ring*(rows: INTEGER): INTEGER; BEGIN RETURN 0 END Ring;     (* Toor7-95: the lowest rows of the panel carry samples for the sound card, not a picture: how many fit; 0 = no sound here. Ring(0): a picture again *)
  PROCEDURE Put*(k, v: INTEGER); BEGIN END Put;                         (* word k of those rows; after the samples: their sign, then how many were written since the start *)
  PROCEDURE In*(k: INTEGER): INTEGER; BEGIN RETURN 0 END In;            (* the input of the panel: 0 buttons, 1 x, 2 y, 3 clicks, 4 all buttons, 5 shift 1 ctrl 2 alt 4, 16 how many keys, 32.. the keys *)

  (* ---------- files, besides the built-in File: names from the root, "/PIXIPOGO/A.Mod", or from /PIXIPOGO, "A.Mod" ---------- *)
  PROCEDURE Info*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN 0 END Info;   (* size * 2 (+ 1: a folder), -1 = no such file *)
  PROCEDURE Entry*(folder: ARRAY OF CHAR; k: INTEGER; VAR name: ARRAY OF CHAR): INTEGER; BEGIN RETURN 0 END Entry;   (* the k-th name: size * 2 (+ 1), -1 = no more *)
  PROCEDURE MakeDir*(name: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END MakeDir;
  PROCEDURE Delete*(name: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Delete;       (* a file, or an empty folder *)
  PROCEDURE Rename*(old, new: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Rename;

  (* ---------- other programs: Linux ones through the bridge, and fairies (kernel: Link1) ---------- *)
  PROCEDURE Start*(VAR words: ARRAY OF CHAR; n, count: INTEGER): INTEGER; BEGIN RETURN 0 END Start;
    (* words: the file, then its words, each with a 0X, n bytes, count words -> task + 64 * its input pipe + 1024 * its output pipe; < 0: -1 no such file, -2 not a program, -4 no memory *)
  PROCEDURE ReadPipe*(p: INTEGER; VAR b: ARRAY OF CHAR): INTEGER; BEGIN RETURN 0 END ReadPipe;   (* how many came, 0 = nothing yet, -1 = the end *)
  PROCEDURE WritePipe*(p: INTEGER; b: ARRAY OF CHAR; from, n: INTEGER): INTEGER; BEGIN RETURN 0 END WritePipe;   (* how many went, -1 = nobody reads *)
  PROCEDURE ClosePipe*(p: INTEGER); BEGIN END ClosePipe;
  PROCEDURE State*(task: INTEGER): INTEGER; BEGIN RETURN 0 END State;                   (* -1 = it runs; else the code it ended with (256 + n: it was stopped) *)
  PROCEDURE Stop*(task: INTEGER); BEGIN END Stop;

  (* ---------- the console: lines typed on F1 or on the phone; the kernel's own words ---------- *)
  PROCEDURE Line*(VAR s: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Line;
  PROCEDURE Word*(s: ARRAY OF CHAR): INTEGER; BEGIN RETURN 0 END Word;   (* tasks, server, disk, wifi, reboot ...; which line its answer begins with *)
  PROCEDURE Answer*(k: INTEGER; VAR s: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Answer;   (* line k of that answer *)

END Kern.
