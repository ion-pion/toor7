MODULE Mesh8;  (* MESH 8 (15 dec 2026, formerly Plasa7): the network seen by the fairies, as cells of the cube. Only the declarations:
     the real bodies are in mesh8.s (assembly, system call 13). Mesh8.o is NOT linked.
     Every connection sits in a cell of the layer z = 5 (49 cells): c = y * 7 + x.
     Pion & Claude, 14.12.2026 *)
  TYPE Job* = PROCEDURE;
  PROCEDURE Open*(address: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Open;   (* "name:port" -> cell, -1 *)
  PROCEDURE State*(c: INTEGER): INTEGER; BEGIN RETURN 0 END State;   (* 0 nothing 1 connecting 2 connected 3 closed 4 failed *)
  PROCEDURE Send*(c: INTEGER; VAR b: ARRAY OF CHAR; n: INTEGER): INTEGER; BEGIN RETURN 0 END Send;
  PROCEDURE Receive*(c: INTEGER; VAR b: ARRAY OF CHAR): INTEGER; BEGIN RETURN 0 END Receive;
  PROCEDURE Close*(c: INTEGER); BEGIN END Close;
  PROCEDURE Reason*(c: INTEGER; VAR s: ARRAY OF CHAR); BEGIN END Reason;
  PROCEDURE Dice*(VAR b: ARRAY OF CHAR); BEGIN END Dice;   (* random bytes: RDRAND if the processor has it, otherwise mixed TSC *)
  (* Toor7-90: the folders and the files of the stick, for the fairies that read them whole (system calls 14, 3, 2, 4) *)
  PROCEDURE Entry*(folder: ARRAY OF CHAR; k: INTEGER; VAR name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Entry;   (* thing k of a folder: its size * 2 + 1 if it is a folder; -1 = no more *)
  PROCEDURE OpenFile*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END OpenFile;   (* a number, or below 0 *)
  PROCEDURE Fetch*(h: INTEGER; VAR b: ARRAY OF CHAR; at, n: INTEGER): INTEGER; BEGIN RETURN 0 END Fetch;   (* up to n bytes into b[at ..]; how many came *)
  PROCEDURE CloseFile*(h: INTEGER); BEGIN END CloseFile;
  PROCEDURE MakeDir*(name: ARRAY OF CHAR); BEGIN END MakeDir;   (* Toor7-98: a folder, if it is not there yet *)
  (* Toor7-99: the picture of the program (its points are at 0RRGGBBH), many points at once *)
  PROCEDURE Paint*(p: ARRAY OF INTEGER; n: INTEGER); BEGIN END Paint;   (* the first n points of the picture := p *)
  PROCEDURE Wash*(VAR p: ARRAY OF INTEGER; n, v: INTEGER); BEGIN END Wash;   (* p[0 .. n) := v *)
  PROCEDURE Dab*(x, y, w, h: INTEGER; g: ARRAY OF CHAR; at, c: INTEGER); BEGIN END Dab;   (* a sign of Letters1 (g[at ..], 0 .. 255) in colour c, over what is there *)
  PROCEDURE Clean*(VAR p: ARRAY OF INTEGER; at, n: INTEGER); BEGIN END Clean;   (* p[at .. at + n) := 0 *)
  PROCEDURE Tri*(VAR z, p: ARRAY OF INTEGER; VAR t: ARRAY OF REAL; VAR k: ARRAY OF INTEGER); BEGIN END Tri;   (* a triangle with depth, see mesh8.s and Gl1.Tri3 *)
  (* Toor7-100: a big file (a film), read from any place *)
  PROCEDURE OpenBig*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END OpenBig;   (* a number, or below 0; Fetch and CloseFile as for the others *)
  PROCEDURE Jump*(h, at: INTEGER): INTEGER; BEGIN RETURN -1 END Jump;   (* the next Fetch begins here; the answer: where it is now *)
  PROCEDURE Size*(h: INTEGER): INTEGER; BEGIN RETURN -1 END Size;
  (* the films (film.s), for AvcB2, Avc2 and Movie2: nothing is checked there *)
  PROCEDURE CabTab*(i, v: INTEGER); BEGIN END CabTab;   (* the arithmetic decoder of H.264: its tables (AvcB2.States) *)
  PROCEDURE CabNew*(tab: ARRAY OF CHAR; at, qp: INTEGER); BEGIN END CabNew;   (* the contexts of a slice *)
  PROCEDURE CabGo*(r: ARRAY OF CHAR; at, n: INTEGER); BEGIN END CabGo;   (* reads from r[at] on; the piece ends at r[n] *)
  PROCEDURE Bin*(c: INTEGER): INTEGER; BEGIN RETURN 0 END Bin;   (* a bit with the context c *)
  PROCEDURE Pass*(): INTEGER; BEGIN RETURN 0 END Pass;   (* a bit without context *)
  PROCEDURE End*(): BOOLEAN; BEGIN RETURN FALSE END End;   (* the bit that ends the slice, or begins raw points *)
  PROCEDURE CabAt*(): INTEGER; BEGIN RETURN 0 END CabAt;   (* after End() = TRUE: the byte that follows *)
  PROCEDURE CabBad*(): BOOLEAN; BEGIN RETURN FALSE END CabBad;   (* it read far past the end *)
  PROCEDURE Some*(VAR q: ARRAY OF INTEGER; at: INTEGER; zz: ARRAY OF INTEGER; zat: INTEGER; dq: ARRAY OF INTEGER; dat, cat: INTEGER): INTEGER; BEGIN RETURN 0 END Some;   (* the coefficients of a block *)
  PROCEDURE Half*(VAR d: ARRAY OF CHAR; da, ds: INTEGER; s: ARRAY OF CHAR; sa, ss, w, h, kind: INTEGER); BEGIN END Half;   (* the points between (0 across, 1 down, 2 the middle) *)
  PROCEDURE Join*(VAR d: ARRAY OF CHAR; da, ds: INTEGER; s: ARRAY OF CHAR; sa, ss: INTEGER; t: ARRAY OF CHAR; ta, ts, w, h: INTEGER); BEGIN END Join;   (* d := the mean of s and t *)
  PROCEDURE Eighth*(VAR d: ARRAY OF CHAR; da, ds: INTEGER; s: ARRAY OF CHAR; sa, ss, w, h, fx, fy: INTEGER); BEGIN END Eighth;   (* the colours, in eighths of a point *)
  PROCEDURE Edge*(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR; base, st, W, H, x, y, w, h: INTEGER); BEGIN END Edge;   (* a block that leaves the picture; d has 32 a line *)
  PROCEDURE One*(VAR y: ARRAY OF CHAR; at, st, w, h, w0, o, lg: INTEGER); BEGIN END One;   (* a block with a weight *)
  PROCEDURE Two*(VAR y: ARRAY OF CHAR; at, st: INTEGER; t: ARRAY OF CHAR; ta, w, h, w0, w1, o, lg: INTEGER); BEGIN END Two;   (* two blocks with weights *)
  PROCEDURE Add4*(VAR y: ARRAY OF CHAR; at, st: INTEGER; q: ARRAY OF INTEGER; qa: INTEGER); BEGIN END Add4;   (* the inverse transform of a 4x4, added *)
  PROCEDURE Add8*(VAR y: ARRAY OF CHAR; at, st: INTEGER; q: ARRAY OF INTEGER; qa: INTEGER); BEGIN END Add8;
  PROCEDURE AddDC*(VAR y: ARRAY OF CHAR; at, st, n, dc: INTEGER); BEGIN END AddDC;
  PROCEDURE Lut*(i, v: INTEGER); BEGIN END Lut;   (* the table of the directions (AvcP2.Dirs) *)
  PROCEDURE Guess*(VAR y: ARRAY OF CHAR; at, st, n, mode, how: INTEGER); BEGIN END Guess;   (* a 4x4 or 8x8 from its neighbours *)
  PROCEDURE Guess16*(VAR y: ARRAY OF CHAR; at, st, mode, how: INTEGER); BEGIN END Guess16;
  PROCEDURE GuessC*(VAR y: ARRAY OF CHAR; at, st, mode, how: INTEGER); BEGIN END GuessC;
  PROCEDURE Smooth*(VAR y: ARRAY OF CHAR; inf, nzm, mv, rf, par: ARRAY OF INTEGER); BEGIN END Smooth;   (* the edges of a row of squares *)
  PROCEDURE Look*(a: ARRAY OF INTEGER; i: INTEGER): INTEGER; BEGIN RETURN 0 END Look;   (* a[i], which the other processor may change *)
  PROCEDURE Tell*(VAR a: ARRAY OF INTEGER; i, v: INTEGER); BEGIN END Tell;   (* a[i] := v, seen by the other one after all that was written before *)
  PROCEDURE Wink*; BEGIN END Wink;   (* a very short rest *)
  PROCEDURE Rows*(VAR d: ARRAY OF INTEGER; to: INTEGER; s: ARRAY OF CHAR; a, b, f, n: INTEGER); BEGIN END Rows;   (* a line between two lines, in words *)
  PROCEDURE Tint*(at: INTEGER; t: ARRAY OF INTEGER; n: INTEGER); BEGIN END Tint;   (* n points of a line on the canvas, from light and colours *)
  (* Toor7-103: straight to the screen; the second processor *)
  PROCEDURE Canvas*(VAR p: ARRAY OF INTEGER); BEGIN END Canvas;   (* the points of Tint and Dark go into p *)
  PROCEDURE Stage*(w: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Stage;   (* ... or straight into what the kernel shows, if its lines have w points *)
  PROCEDURE Dark*(at, n: INTEGER); BEGIN END Dark;   (* n black points *)
  PROCEDURE Now*(x0, y0, x1, y1, hide: INTEGER); BEGIN END Now;   (* this part of the stage is new: the kernel puts it on the glass at once; hide = 1: without the arrow *)
  PROCEDURE Ring*; BEGIN END Ring;   (* only the samples of the sound, without a new picture *)
  PROCEDURE Next*(VAR a: ARRAY OF INTEGER; i, n: INTEGER): INTEGER; BEGIN RETURN 0 END Next;   (* a[i], and a[i] + n in its place, in one step for both processors *)
  PROCEDURE Turn8*(VAR d: ARRAY OF CHAR; da, ds: INTEGER; s: ARRAY OF CHAR; sa, ss, n, db: INTEGER); BEGIN END Turn8;   (* n blocks of 8 x 8, lines become columns *)
  PROCEDURE TwinGo*(p: PROCEDURE): INTEGER; BEGIN RETURN 0 END TwinGo;   (* the second processor does p; 1 = it goes, else there is none *)
  PROCEDURE TwinState*(): INTEGER; BEGIN RETURN 0 END TwinState;   (* 0 there is none, 1 it rests, 2 it works, 3 it fell *)
  PROCEDURE TwinStop*(): INTEGER; BEGIN RETURN 0 END TwinStop;
  (* Toor7-101: files that are written, renamed, taken away (calls 14, 1, 15); SHA-256 *)
  PROCEDURE Info*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Info;   (* size * 2, + 1 if it is a folder; -1 = no such file *)
  PROCEDURE Bytes*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Bytes;   (* the size of a file; -1 = no such file, or over 2 GB *)
  PROCEDURE Create*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Create;   (* to write; an old file of this name stays until CloseFile. A number, or below 0 *)
  PROCEDURE Append*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Append;   (* to write at the end of it *)
  PROCEDURE Store*(h: INTEGER; b: ARRAY OF CHAR; at, n: INTEGER): INTEGER; BEGIN RETURN 0 END Store;   (* n bytes from b[at ..]; how many went *)
  PROCEDURE Rename*(old, new: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Rename;
  PROCEDURE Delete*(name: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Delete;
  PROCEDURE Room*(): INTEGER; BEGIN RETURN -1 END Room;   (* KB free on the stick; -1 = this kernel does not say it *)
  PROCEDURE OnDisk*(): INTEGER; BEGIN RETURN -1 END OnDisk;   (* 1 = the internal disk, 0 = the stick, -1 = not said *)
  PROCEDURE Disk*(k: INTEGER; VAR name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Disk;   (* Toor7-102: disk k inside the laptop: its name, how many MB; -1 none that the kernel can read, -3 an NVMe one, -4 RAID mode *)
  PROCEDURE Word*(s: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Word;   (* a word for the kernel, as typed on F1: "reboot" *)
  PROCEDURE Blocks*(VAR h: ARRAY OF INTEGER; b: ARRAY OF CHAR; at, n: INTEGER); BEGIN END Blocks;   (* SHA-256: n blocks of 64 bytes from b[at ..]; not checked, see Sum1 *)
  PROCEDURE Side*(k: INTEGER; p: Job; VAR s: ARRAY OF CHAR); BEGIN END Side;   (* p will run beside us, as line k (0, 1), on the stack s: 200 KB or more *)
  PROCEDURE Turn*(k: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Turn;   (* it goes on until it rests; FALSE = it has ended *)
  PROCEDURE Rest*; BEGIN END Rest;   (* from within it: back to the one who called Turn *)
  PROCEDURE Quit*(k: INTEGER); BEGIN END Quit;   (* it will not go on *)
END Mesh8.

