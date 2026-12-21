# gen49.py: metal49.S = metal48.S fara plan48.c (C), plus lipici49.s (assembly)
s=open('metal48.S').read()
k=s.index("# ---- plan48.c compilat (clang -O2) ----")
a="""   intreruperile PS/2 sunt in assembly (rt48.s). In C a ramas doar lipiciul din plan48.c. */"""
s=s[:k].replace(a,"""   intreruperile PS/2 sunt in assembly (rt48.s). In C a ramas doar lipiciul din plan48.c.
   metal49: Toor7 1p - si lipiciul a iesit din C: lipici49.s (assembly) + Lipici1.Mod (Oberon). Nucleul e acum
   doar assembly + Oberon. */""")
open('metal49.S','w').write(s+"\n"+open('lipici49.s').read())
# exc18.c (C compilat) -> exc49.s
s=open('metal49.S').read()
a=s.index("# ---- exc18.c compilat (clang -O2) ----"); b=s.index("/* ===================== metal19/32: comutarea sarcinilor")
open('metal49.S','w').write(s[:a]+open('exc49.s').read()+"\n"+s[b:])
