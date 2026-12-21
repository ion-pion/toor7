H='''OLL v7 - IEEE-754 double real numbers computed exactly, with INTEGER only.
  The compiler does not use the host's REAL (on oberonc / JVM REAL has only 32 bits),
  so it produces the same .ll on any system: OBNC, oberonc, Eula Oberon.
  A real = sign+exponent (top, 12 bits) and a 52-bit mantissa in two pieces of 26.
  The computations run on big integers (digits in base 2^15), rounding to nearest (even).'''
C={'190 cifre de 15 biti = 2850 de biti':'190 digits of 15 bits = 2850 bits','ultimul rezultat a iesit prea mare':'the last result came out too large','impartire la zero intr-o constanta':'division by zero in a constant','---------- intregi mari ----------':'---------- big integers ----------',
'vreun bit sub pozitia k?':'any bit below position k?','---------- reale ----------':'---------- reals ----------','valoarea = (m + ceva sub 1 daca sticky) * 2^e, rotunjita la double':'the value = (m + something below 1 if sticky) * 2^e, rounded to double',
'cifre zecimale (fara punct) * 10^e10; sticky = s-au aruncat cifre nenule':'decimal digits (without the point) * 10^e10; sticky = non-zero digits were dropped','asa merge si pentru cel mai mic intreg':'this way it works for the smallest integer too','FALSE = nu incape in INTEGER':'FALSE = does not fit in INTEGER'}
