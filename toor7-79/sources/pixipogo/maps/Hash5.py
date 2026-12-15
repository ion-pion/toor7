I={}
S={}
H='''HASH 5 for Toor7 (14 dec 2026): SHA-384 and SHA-512 (FIPS 180-4), needed by Big4.
     Made again after Ozana's one could not be found any more, with the same rules as Cipher3: no RECORD, no number above 2^31.
     A 64-bit word = 4 pieces of 16 bits (piece 0 = the lowest), in "registers" R[r * 4 .. r * 4 + 3].
     XOR and AND through byte tables. SelfTest: the published vectors ("abc", and a two-block message).
     Pion & Claude, 14.12.2026'''
C={'registrul r := cele 16 cifre hexa':'register r := the 16 hex digits','r := a + b mod 2^64; r poate fi a sau b':'r := a + b mod 2^64; r may be a or b',
'r := a rotit (roll) sau mutat la dreapta cu n biti; r # a':'r := a rotated (roll) or shifted right by n bits; r # a','blk[0 .. 127] in starea rH':'blk[0 .. 127] into the state rH',
'n * 8, in 4 octeti de jos ajunge (n < 2^28)':'n * 8, the low 4 bytes are enough (n < 2^28)','64 octeti':'64 bytes','48 octeti':'48 bytes',
'0 = bine; 1 SHA-512 "abc", 2 SHA-384 "abc", 3 SHA-512 pe doua blocuri':'0 = good; 1 SHA-512 "abc", 2 SHA-384 "abc", 3 SHA-512 on two blocks'}
