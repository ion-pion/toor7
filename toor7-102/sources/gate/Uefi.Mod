MODULE Uefi;  (* What the assembly (uefi7.s) gives to the Gate. Declarations only: Uefi.o is NOT linked.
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
  PROCEDURE Graphics*(VAR width, height: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Graphics;   (* is there a graphics screen? its size now *)
  PROCEDURE Fill*(x, y, w, h, c: INTEGER); BEGIN END Fill;   (* 0RRGGBBH, on any screen *)
  PROCEDURE Blt*(VAR points: ARRAY OF INTEGER; x, y, w, h: INTEGER); BEGIN END Blt;
  PROCEDURE Serial*(c: INTEGER); BEGIN END Serial;   (* only in a virtual machine *)
  PROCEDURE Modes*(): INTEGER; BEGIN RETURN 0 END Modes;   (* how many screen modes *)
  PROCEDURE Mode*(): INTEGER; BEGIN RETURN -1 END Mode;   (* the one of now *)
  PROCEDURE ModeInfo*(i: INTEGER; VAR width, height, format: INTEGER): BOOLEAN; BEGIN RETURN FALSE END ModeInfo;
  PROCEDURE SetMode*(i: INTEGER): BOOLEAN; BEGIN RETURN FALSE END SetMode;
  PROCEDURE Panel*(VAR width, height: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Panel;   (* the size the screen says is its own (EDID) *)
  PROCEDURE MemoryMap*(where, max: INTEGER; VAR desc: INTEGER): INTEGER; BEGIN RETURN 0 END MemoryMap;   (* bytes; desc = size of one entry *)
  PROCEDURE Launch*(name: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Launch;   (* another UEFI program (Limine); returns only if it fails *)
  PROCEDURE CopyLater*(src, dst, n: INTEGER); BEGIN END CopyLater;   (* the trampoline copies n bytes src -> dst after ExitBootServices *)
  PROCEDURE Leave*(entry, handover, bss, end: INTEGER); BEGIN END Leave;   (* exit UEFI, clear the bss, switch to 32 bits and jump into the kernel *)
  PROCEDURE Look*(): INTEGER; BEGIN RETURN 0 END Look;   (* make the list of volumes again; -> how many *)
  PROCEDURE Wake*; BEGIN END Wake;   (* start the drivers of every device (then Look) *)
  PROCEDURE Volumes*(): INTEGER; BEGIN RETURN 0 END Volumes;   (* how many file systems the firmware sees *)
  PROCEDURE Volume*(i: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Volume;   (* from now on work on volume i; -1: the Gate's own *)
  PROCEDURE Own*(i: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Own;   (* is volume i the one we started from? *)
  PROCEDURE Write*(name: ARRAY OF CHAR; where, n: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Write;   (* a new file (and its folders) *)
  PROCEDURE Path*(name: ARRAY OF CHAR; where: INTEGER): INTEGER; BEGIN RETURN 0 END Path;   (* UEFI device path to the file, for the boot list *)
  PROCEDURE GetVar*(name: ARRAY OF CHAR; where, max: INTEGER): INTEGER; BEGIN RETURN -1 END GetVar;   (* firmware variable; -1: not there *)
  PROCEDURE SetVar*(name: ARRAY OF CHAR; where, n: INTEGER): BOOLEAN; BEGIN RETURN FALSE END SetVar;   (* n = 0: delete it *)
  PROCEDURE List*(name: ARRAY OF CHAR; where, max: INTEGER): INTEGER; BEGIN RETURN -1 END List;   (* a folder: entry after entry (+0 step, +8 size, +72 attributes: 10H = folder, +80 name in UTF-16) -> bytes; -1 *)
  PROCEDURE Delete*(name: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Delete;   (* a file, or an empty folder *)
  PROCEDURE Room*(): INTEGER; BEGIN RETURN -1 END Room;   (* free MB on the current volume *)
  PROCEDURE Sector*(where: INTEGER): INTEGER; BEGIN RETURN -1 END Sector;   (* its first sector at where; 0 a fixed disk, 1 removable, -1 cannot *)
  PROCEDURE Reset*; BEGIN END Reset;   (* the laptop starts again *)
  PROCEDURE Free*(addr, n: INTEGER); BEGIN END Free;   (* gives back n pages *)
  (* Gate 1i: whole disks *)
  PROCEDURE Disks*(): INTEGER; BEGIN RETURN 0 END Disks;   (* how many disks (not partitions) the firmware sees; the numbers below are theirs *)
  PROCEDURE DiskInfo*(i: INTEGER; VAR low, high, block, flags, bus: INTEGER); BEGIN END DiskInfo;   (* sectors (64 bits), bytes in one; 1 removable + 2 read only; 0 ?, 1 USB, 2 SATA, 3 NVMe, 4 a card *)
  PROCEDURE DiskName*(i: INTEGER; VAR s: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END DiskName;   (* at least 41 letters *)
  PROCEDURE DiskOf*(v: INTEGER): INTEGER; BEGIN RETURN -1 END DiskOf;   (* the disk that volume v is on (-1: the Gate's own); -1 = not known *)
  PROCEDURE Sectors*(writing: BOOLEAN; i, low, high, n, where: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Sectors;
  PROCEDURE Flush*(i: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Flush;
  PROCEDURE Drop*(i: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Drop;   (* the firmware forgets the partitions and the file systems of the disk *)
  PROCEDURE Join*(i: INTEGER); BEGIN END Join;   (* and looks for them again *)
  PROCEDURE Crc*(where, n: INTEGER): INTEGER; BEGIN RETURN 0 END Crc;   (* CRC-32 *)
  PROCEDURE Tsc*(): INTEGER; BEGIN RETURN 0 END Tsc;
  PROCEDURE Begin*(slot: INTEGER; writing: BOOLEAN; name: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END Begin;   (* a file that is there, piece by piece; slot 0 or 1 *)
  PROCEDURE Piece*(slot: INTEGER; writing: BOOLEAN; where, n: INTEGER): INTEGER; BEGIN RETURN -1 END Piece;
  PROCEDURE End*(slot: INTEGER); BEGIN END End;
  PROCEDURE Time*(VAR year, month, day, hour, minute: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Time;
  PROCEDURE Acpi*(VAR low, high: INTEGER); BEGIN END Acpi;
  PROCEDURE Off*; BEGIN END Off;   (* the laptop is switched off *)
END Uefi.
