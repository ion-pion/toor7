MODULE Uefi;  (* What the assembly (uefi3.s) gives to the Gate. Declarations only: Uefi.o is NOT linked.
     Pion & Claude, 15.12.2026 *)
  PROCEDURE Char*(c: INTEGER); BEGIN END Char;   (* on the UEFI text screen; 10 = new line *)
  PROCEDURE Color*(c: INTEGER); BEGIN END Color;   (* 7 grey, 15 white, 14 yellow, 11 cyan, 10 green, 12 red *)
  PROCEDURE Clear*; BEGIN END Clear;
  PROCEDURE Key*(): INTEGER; BEGIN RETURN -1 END Key;   (* -1: nothing; a character; 1000 + code: up 1001, down 1002 *)
  PROCEDURE Stall*(us: INTEGER); BEGIN END Stall;   (* microseconds *)
  PROCEDURE Pages*(n, type, below: INTEGER): INTEGER; BEGIN RETURN 0 END Pages;   (* n pages of 4 KB below "below"; type 2: kept, 4: freed when we leave *)
  PROCEDURE PagesAt*(addr, n: INTEGER): BOOLEAN; BEGIN RETURN FALSE END PagesAt;   (* exactly at addr (for the kernel) *)
  PROCEDURE Size*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Size;   (* -1: not there *)
  PROCEDURE Read*(name: ARRAY OF CHAR; where, max: INTEGER): INTEGER; BEGIN RETURN -1 END Read;
  PROCEDURE Screen*(VAR low, high, pitch, width, height, format: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Screen;   (* GOP, current mode *)
  PROCEDURE MemoryMap*(where, max: INTEGER; VAR desc: INTEGER): INTEGER; BEGIN RETURN 0 END MemoryMap;   (* bytes; desc = size of one entry *)
  PROCEDURE Launch*(name: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Launch;   (* another UEFI program (Limine); returns only if it fails *)
  PROCEDURE CopyLater*(src, dst, n: INTEGER); BEGIN END CopyLater;   (* the trampoline copies n bytes src -> dst after ExitBootServices *)
  PROCEDURE Leave*(entry, handover, bss, end: INTEGER); BEGIN END Leave;   (* exit UEFI, clear the bss, switch to 32 bits and jump into the kernel *)
  PROCEDURE Volumes*(): INTEGER; BEGIN RETURN 0 END Volumes;   (* how many file systems the firmware sees *)
  PROCEDURE Volume*(i: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Volume;   (* from now on work on volume i; -1: the Gate's own *)
  PROCEDURE Own*(i: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Own;   (* is volume i the one we started from? *)
  PROCEDURE Write*(name: ARRAY OF CHAR; where, n: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Write;   (* a new file (and its folders) *)
  PROCEDURE Path*(name: ARRAY OF CHAR; where: INTEGER): INTEGER; BEGIN RETURN 0 END Path;   (* UEFI device path to the file, for the boot list *)
  PROCEDURE GetVar*(name: ARRAY OF CHAR; where, max: INTEGER): INTEGER; BEGIN RETURN -1 END GetVar;   (* firmware variable; -1: not there *)
  PROCEDURE SetVar*(name: ARRAY OF CHAR; where, n: INTEGER): BOOLEAN; BEGIN RETURN FALSE END SetVar;   (* n = 0: delete it *)
END Uefi.
