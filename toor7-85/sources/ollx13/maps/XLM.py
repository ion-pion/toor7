H='''OLL v7 - modules: the symbol files (.smb) and the import.
  A .smb is text, one line per exported thing:
    T key def       type with a global name (key = Module.Name), def = its form
    Y name type     type exported under a name
    C name I|C|B v  integer / character / boolean constant;   C name R top hi lo  = exact real
    V name type     variable (read-only for the importer)
    F name P...     procedure
    E               end
  Types: I R C B S N (INTEGER REAL CHAR BOOLEAN SET none), @key, A length type, ^ type,
    { n field1 type1 ... }  (record),  X @base { n ... }  (extended record: all the fields, the inherited ones too),  P npar result {v|r type}  (procedure; v = value, r = VAR).
  The same type imported along two paths (directly and through another module) is the same object, by its key.'''
C={'modulele incarcate: name, dsc = obiectele exportate':'the loaded modules: name, dsc = the exported objects','importat direct de modulul compilat':'imported directly by the module being compiled','modulul care se compileaza':'the module being compiled',
'biblioteca (In, Strings): aici caut .smb daca nu e in dosarul curent':'the library (In, Strings): I look for the .smb here if it is not in the current folder','recursivitate fara FORWARD':'recursion without FORWARD','---------- ajutoare de text ----------':'---------- text helpers ----------',
'"XLB.Object" -> "XLB"':'"XLB.Object" -> "XLB"','tipul e al modulului compilat?':'is the type of the module being compiled?','---------- scriere ----------':'---------- writing ----------','-n nu incape pe 32 de biti':'-n does not fit in 32 bits',
'record fara nume: ii dau unul':'a record without a name: I give it one','forma completa a unui tip cu cheie':'the full form of a type with a key','scriu forma, nu cheia':'I write the form, not the key','constantele sir nu se exporta inca':'string constants are not exported yet',
'definitiile tipurilor proprii folosite (lista poate creste pe drum)':'the definitions of the own types used (the list may grow on the way)','---------- citire ----------':'---------- reading ----------','il completez cand ajung la randul lui T':'I complete it when I reach its T line',
'citeste forma de dupa token-ul curent in t':'reads the form after the current token into t','acum tok = "{"':'now tok = "{"','"}"':'"}"','indicele modulului, -1 daca lipseste':'the index of the module, -1 if missing','M nume':'M name',
'tipuri inca necompletate: le caut in modulele lor':'types not yet completed: I look for them in their modules','tip nou declarat in TYPE la nivelul modulului':'a new type declared in TYPE at module level','dosarul bibliotecii; "" = fara':'the folder of the library; "" = none'}
