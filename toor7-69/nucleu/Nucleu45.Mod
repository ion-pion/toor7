MODULE Nucleu45;  (* ce ii da assembly-ul (puntea13) lui Toor7k: consola programelor Linux. Doar declaratiile: Nucleu45.o NU se leaga.
     Pion & Claude, 14.12.2026 *)
  PROCEDURE Linux*(id: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Linux;   (* sarcina id e un program Linux? *)
  PROCEDURE Asteapta*(): BOOLEAN; BEGIN RETURN FALSE END Asteapta;   (* un program Linux asteapta un rand de la tastatura? *)
  PROCEDURE Da*(adr, n: INTEGER); BEGIN END Da;   (* randul (n litere la adr, in nucleu) + Enter; n < 0: sfarsit (Ctrl+D) *)
  PROCEDURE Prompt*(adr, cap: INTEGER): INTEGER; BEGIN RETURN 0 END Prompt;   (* ultimul rand neterminat scris pe ecran *)
  PROCEDURE Intrerupe*(): INTEGER; BEGIN RETURN 0 END Intrerupe;   (* Ctrl+C: opreste copiii shell-ului; cati *)
END Nucleu45.
