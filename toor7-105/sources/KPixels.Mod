MODULE KPixels;  (* KPIXELS (15 dec 2026, English edition of Nucleu37): what the kernel gives Panel1: the pixels on the screen (which can be above 4 GB), the keyboard and mouse queues, the screen header of every fairy.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KPixels.Name), so KPixels.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Width*(): INTEGER; BEGIN RETURN 0 END Width;
  PROCEDURE Height*(): INTEGER; BEGIN RETURN 0 END Height;
  PROCEDURE Screen*(): BOOLEAN; BEGIN RETURN FALSE END Screen;   (* is there a graphic screen? *)
  PROCEDURE Put*(x, y, c: INTEGER); BEGIN  END Put;   (* one pixel straight on the real screen (Watch1) *)
  PROCEDURE SetPanel*(p: INTEGER); BEGIN  END SetPanel;   (* the rest of the kernel learns which panel is shown *)
  PROCEDURE Zone*(x0, y0, x1, y1: INTEGER); BEGIN  END Zone;   (* redraws the zone from the cells of the panel *)
  PROCEDURE Dots*(n, active: INTEGER); BEGIN  END Dots;   (* the dots at the bottom *)
  PROCEDURE Hide*(on: BOOLEAN); BEGIN END Hide;   (* Toor7-103: Zone leaves the pointer out, until the mouse moves *)
  PROCEDURE Pointer*; BEGIN  END Pointer;   (* the mouse pointer, if it moved *)
  PROCEDURE Freeze*; BEGIN  END Freeze;   (* panel 0 keeps the input it has now *)
  PROCEDURE ShowPanel0*; BEGIN  END ShowPanel0;   (* the last frame of panel 0, back on the screen *)
  PROCEDURE AdrRk*(): INTEGER; BEGIN RETURN 0 END AdrRk;   (* the keyboard queue (256 bytes) *)
  PROCEDURE AdrRkw*(): INTEGER; BEGIN RETURN 0 END AdrRkw;
  PROCEDURE AdrRm*(): INTEGER; BEGIN RETURN 0 END AdrRm;   (* the mouse queue *)
  PROCEDURE AdrRmw*(): INTEGER; BEGIN RETURN 0 END AdrRmw;
  PROCEDURE Frame*(id: INTEGER): INTEGER; BEGIN RETURN 0 END Frame;   (* the frame number of the fairy, -1 = no screen *)
  PROCEDURE HasInput*(id: INTEGER): BOOLEAN; BEGIN RETURN FALSE END HasInput;
END KPixels.
