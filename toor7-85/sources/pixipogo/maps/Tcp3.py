I={}
S={}
H='''TCP 3 FOR TOOR7 (14 dec 2026): the same procedures as Tcp3 on the phone (the ones
     Http11 needs), but there is no socket under them: every connection is a cell of the cube (Mesh8, the layer z = 5).
     Open("site", port) -> a connection; Dice gives the random bytes for TLS; Poll in every frame moves what came from the cell here; Get gives byte by byte.
     Pion & Claude, 14.12.2026'''
C={'celula; intrarea: citit / scris (inel); cat asteapta sa plece':'the cell; the input: read / written (ring); how much waits to leave','-1 = nicio legatura libera':'-1 = no free connection',
'ce asteapta aici intra in celula, cat incape':'what waits here goes into the cell, as much as fits','ce a venit in celula, in inelul de intrare':'what came into the cell, into the input ring',
'nu se intampla: Primeste da cel mult LEN(tmp)':'does not happen: Receive gives at most LEN(tmp)','urmatorul octet, -1 = nimic acum':'the next byte, -1 = nothing now',
'celula cubului in care sta legatura (y * 7 + x, pe z = 5), -1':'the cell of the cube where the connection sits (y * 7 + x, on z = 5), -1','64 octeti intamplatori (RDRAND, altfel TSC), pentru Tls8':'64 random bytes (RDRAND, otherwise TSC), for Tls8','in fiecare cadru':'in every frame'}
