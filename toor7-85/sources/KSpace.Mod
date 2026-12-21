MODULE KSpace;  (* KSPACE (15 dec 2026, English edition of Nucleu36): what the kernel gives Elf4 and Call1: the memory of the ring 3 programs, which is at 512 GB (64-bit addresses). Oberon works with offsets in the program memory (0 = 512 GB); the copying and the page tables stay in assembly.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KSpace.Name), so KSpace.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Size*(id: INTEGER): INTEGER; BEGIN RETURN 0 END Size;   (* how much memory program id has (0 = not a program) *)
  PROCEDURE FromProgram*(dst, off, n: INTEGER); BEGIN  END FromProgram;   (* n bytes from the current program (from off) to address dst *)
  PROCEDURE ToProgram*(off, src, n: INTEGER); BEGIN  END ToProgram;   (* n bytes from src into the current program, at off *)
  PROCEDURE Space*(size: INTEGER): INTEGER; BEGIN RETURN 0 END Space;   (* new program memory (cleared) + its tables; -1 = no *)
  PROCEDURE ToSpace*(s, off, src, n: INTEGER); BEGIN  END ToSpace;   (* copies into space s, at off *)
  PROCEDURE Free*(s: INTEGER); BEGIN  END Free;
  PROCEDURE Create*(s, entry, heap, nameAdr, quantum: INTEGER): INTEGER; BEGIN RETURN 0 END Create;   (* a ring 3 task in space s *)
  PROCEDURE Kind*(id, kind: INTEGER); BEGIN  END Kind;   (* which cell the fairy wants: 0 whole, 1 half, 2 quarter *)
  PROCEDURE Screen*(kind: INTEGER): INTEGER; BEGIN RETURN 0 END Screen;   (* call 11: .fb (0) / .in (1) for the current fairy *)
  PROCEDURE Key*(): INTEGER; BEGIN RETURN 0 END Key;   (* the next key code, -1 = nothing *)
  PROCEDURE Rect*(x, y, w, h, c: INTEGER); BEGIN  END Rect;   (* straight on the screen *)
END KSpace.
