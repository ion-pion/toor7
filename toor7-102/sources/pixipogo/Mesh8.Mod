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
  (* the fast parts of the films, for AvcP1 and Movie1 (film.s): nothing is checked there *)
  PROCEDURE Half*(VAR d: ARRAY OF CHAR; da: INTEGER; s: ARRAY OF CHAR; sa, ss, w, h, kind: INTEGER); BEGIN END Half;   (* the points between (0 across, 1 down, 2 the middle); d has 16 a line *)
  PROCEDURE Join*(VAR d: ARRAY OF CHAR; da, ds: INTEGER; s: ARRAY OF CHAR; sa, ss: INTEGER; t: ARRAY OF CHAR; ta, ts, w, h: INTEGER); BEGIN END Join;   (* d := the mean of s and t *)
  PROCEDURE Eighth*(VAR d: ARRAY OF CHAR; da: INTEGER; s: ARRAY OF CHAR; sa, ss, w, h, fx, fy: INTEGER); BEGIN END Eighth;   (* the colours, in eighths of a point *)
  PROCEDURE Soft*(VAR y: ARRAY OF CHAR; at, a, l, al, be, tc, n: INTEGER); BEGIN END Soft;   (* an edge between two blocks *)
  PROCEDURE Rows*(VAR d: ARRAY OF INTEGER; to: INTEGER; s: ARRAY OF CHAR; a, b, f, n: INTEGER); BEGIN END Rows;   (* a line between two lines, in words *)
  PROCEDURE Tint*(VAR p: ARRAY OF INTEGER; at: INTEGER; t: ARRAY OF INTEGER; n: INTEGER); BEGIN END Tint;   (* a line of the screen from light and colours *)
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

