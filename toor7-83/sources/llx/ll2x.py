# ll2x.py - PROTOTYPE of Toor7's own back end: the LLVM IR that OLLX 13 writes -> x86-64 machine code -> a Linux ELF.
# No clang, no assembler, no linker: the instructions are encoded here, byte by byte, and the runtime (rt.bin, from rt8.s)
# is placed in front. This prototype fixes the design; the same algorithm is then written in Oberon (X86.Mod) so that it
# runs inside Toor7.  Use: python3 ll2x.py out.elf A.ll B.ll Prog.ll
# Pion & Claude, 15.12.2026
import sys, re, struct

BASE = 0x400000
RT_AT = 0x401000

# ---------------------------------------------------------------- the runtime
RT = open(sys.path[0] + '/rt.bin', 'rb').read()
RTSYM = {}
for ln in open(sys.path[0] + '/rt.sym'):
    a, n = ln.split()
    RTSYM[n] = int(a, 16)
RT_END = RTSYM['_end']

# ---------------------------------------------------------------- types
class Ty:
    def __init__(s, k, size, align, elem=None, n=0, fields=None, offs=None):
        s.k, s.size, s.align, s.elem, s.n, s.fields, s.offs = k, size, align, elem, n, fields, offs
PRIM = {'i1': Ty('i', 1, 1), 'i8': Ty('i', 1, 1), 'i16': Ty('i', 2, 2), 'i32': Ty('i', 4, 4), 'i64': Ty('i', 8, 8),
        'double': Ty('d', 8, 8), 'ptr': Ty('p', 8, 8), 'void': Ty('v', 0, 1)}
for k, t in PRIM.items(): t.name = k

def parse_type(s, i):
    """type at s[i:] -> (Ty, next i)"""
    while s[i] == ' ': i += 1
    if s[i] == '[':
        j = s.index(' x ', i); n = int(s[i+1:j]); el, i = parse_type(s, j + 3)
        while s[i] == ' ': i += 1
        assert s[i] == ']'; i += 1
        t = Ty('a', n * el.size, el.align, el, n); t.name = 'arr'; return t, i
    if s[i] == '{':
        i += 1; fl = []
        while True:
            while s[i] == ' ': i += 1
            if s[i] == '}': i += 1; break
            t, i = parse_type(s, i); fl.append(t)
            while s[i] == ' ': i += 1
            if s[i] == ',': i += 1
        off = 0; offs = []; al = 1
        for t in fl:
            off = (off + t.align - 1) // t.align * t.align; offs.append(off); off += t.size; al = max(al, t.align)
        size = (off + al - 1) // al * al
        t = Ty('s', size, al, None, 0, fl, offs); t.name = 'struct'; return t, i
    m = re.match(r'(i1|i8|i16|i32|i64|double|ptr|void)\b', s[i:])
    assert m, s[i:i+40]
    return PRIM[m.group(1)], i + len(m.group(1))

# ---------------------------------------------------------------- machine code
class Code:
    def __init__(s): s.b = bytearray(); s.fix = []   # (pos, kind, target): rel32 to symbol / label, abs64
    def e(s, *x):
        for v in x: s.b.append(v & 255)
    def d32(s, v): s.b += struct.pack('<i', v)
    def d64(s, v): s.b += struct.pack('<q', v)
    def pos(s): return len(s.b)

RAX, RCX, RDX, RBX, RSP, RBP, RSI, RDI = range(8)
ARGR = [7, 6, 2, 1, 8, 9]          # rdi rsi rdx rcx r8 r9

def rex(c, w, r, b, force=False):
    v = 0x40 | (8 if w else 0) | (4 if r & 8 else 0) | (1 if b & 8 else 0)
    if v != 0x40 or force: c.e(v)
def modrm_mem(c, r, base, disp):
    """[base + disp32]; base: 0..15 (not r12/rsp without SIB)"""
    if (base & 7) == 4:  # rsp/r12 need SIB
        c.e(0x80 | ((r & 7) << 3) | 4, 0x24); c.d32(disp)
    else:
        c.e(0x80 | ((r & 7) << 3) | (base & 7)); c.d32(disp)
def modrm_rr(c, r, rm): c.e(0xC0 | ((r & 7) << 3) | (rm & 7))

# loads / stores of a register from memory [base+disp], with the width of the IR type
def ld(c, r, base, disp, size, signed=False):
    if size == 8: rex(c, 1, r, base); c.e(0x8B); modrm_mem(c, r, base, disp)
    elif size == 4:
        if signed: rex(c, 1, r, base); c.e(0x63)
        else: rex(c, 0, r, base); c.e(0x8B)
        modrm_mem(c, r, base, disp)
    elif size == 2: rex(c, 1, r, base); c.e(0x0F, 0xBF if signed else 0xB7); modrm_mem(c, r, base, disp)
    else: rex(c, 1, r, base); c.e(0x0F, 0xBE if signed else 0xB6); modrm_mem(c, r, base, disp)
def st(c, r, base, disp, size):
    if size == 8: rex(c, 1, r, base); c.e(0x89)
    elif size == 4: rex(c, 0, r, base); c.e(0x89)
    elif size == 2: c.e(0x66); rex(c, 0, r, base); c.e(0x89)
    else: rex(c, 0, r, base, force=True); c.e(0x88)
    modrm_mem(c, r, base, disp)
def lea(c, r, base, disp): rex(c, 1, r, base); c.e(0x8D); modrm_mem(c, r, base, disp)
def movimm(c, r, v):
    v &= 0xFFFFFFFFFFFFFFFF
    if v < 0x80000000: rex(c, 0, 0, r); c.e(0xB8 + (r & 7)); c.d32(v)            # mov r32, imm32 (zero-extends)
    else: rex(c, 1, 0, r); c.e(0xB8 + (r & 7)); c.d64(v - (1 << 64) if v >= 1 << 63 else v)
def movrr(c, d, s): rex(c, 1, s, d); c.e(0x89); modrm_rr(c, s, d)
def alu(c, op, d, s, w=1):  # op: add 01 or 09 and 21 sub 29 xor 31 cmp 39
    rex(c, w, s, d); c.e(op); modrm_rr(c, s, d)
def sx(c, r, size):  # sign-extend the low size bytes of r to 64 bits
    if size == 8: return
    if size == 4: rex(c, 1, r, r); c.e(0x63); modrm_rr(c, r, r)
    elif size == 2: rex(c, 1, r, r); c.e(0x0F, 0xBF); modrm_rr(c, r, r)
    else: rex(c, 1, r, r); c.e(0x0F, 0xBE); modrm_rr(c, r, r)
def zx(c, r, size):
    if size == 8: return
    if size == 4: rex(c, 0, r, r); c.e(0x89); modrm_rr(c, r, r)
    elif size == 2: rex(c, 1, r, r); c.e(0x0F, 0xB7); modrm_rr(c, r, r)
    else: rex(c, 1, r, r); c.e(0x0F, 0xB6); modrm_rr(c, r, r)
def sse_mem(c, pre, op, x, base, disp):  # movsd x,[m] (F2 0F 10) / movsd [m],x (F2 0F 11)
    c.e(pre); rex(c, 0, x, base); c.e(0x0F, op); modrm_mem(c, x, base, disp)
def sse_rr(c, pre, op, x, y, w=0): c.e(pre); rex(c, w, x, y); c.e(0x0F, op); modrm_rr(c, x, y)

# ---------------------------------------------------------------- tokens of an IR line
TOK = re.compile(r'\s*(c"[^"]*"|@"[^"]*"|%"[^"]*"|[@%][A-Za-z0-9_.$]+|-?0x[0-9A-Fa-f]+|-?[0-9]+(?:\.[0-9]+(?:e[+-]?[0-9]+)?)?|[A-Za-z_][A-Za-z0-9_.]*|\.\.\.|[\[\]{}(),=*:!])')
def toks(s):
    r = []; i = 0
    while i < len(s):
        m = TOK.match(s, i)
        if not m:
            if s[i:].strip() == '': break
            raise Exception('token? ' + s[i:i+30])
        r.append(m.group(1)); i = m.end()
    return r
def gname(t):  # @"x.y" / @x -> x.y
    t = t[1:]
    return t[1:-1] if t.startswith('"') else t

def cstring(t):  # c"..." -> bytes
    s = t[2:-1]; out = bytearray(); i = 0
    while i < len(s):
        if s[i] == '\\': out.append(int(s[i+1:i+3], 16)); i += 3
        else: out.append(ord(s[i])); i += 1
    return bytes(out)

def dbl(t):
    if t.startswith('0x') or t.startswith('-0x'): return int(t, 16) & 0xFFFFFFFFFFFFFFFF
    return struct.unpack('<Q', struct.pack('<d', float(t)))[0]

# ---------------------------------------------------------------- the program being linked
GLOB = {}     # name -> dict(ty, init(bytes), rel[(off, sym)], addr, zero)
FUNC = {}     # name -> Code + addr
ORDER_G = []; ORDER_F = []

def parse_const(ty, s, i, out, rel, at):
    """a constant of type ty from s[i:] into out (bytearray at offset 'at'); returns next i"""
    while s[i] == ' ': i += 1
    if s.startswith('zeroinitializer', i): return i + 15
    if s.startswith('null', i): return i + 4
    if s.startswith('undef', i): return i + 5
    if s.startswith('c"', i):
        j = s.index('"', i + 2); b = cstring(s[i:j+1]); out[at:at+len(b)] = b; return j + 1
    if s[i] == '[':
        i += 1; k = 0
        while True:
            while s[i] == ' ': i += 1
            if s[i] == ']': return i + 1
            et, i = parse_type(s, i)
            i = parse_const(et, s, i, out, rel, at + k * ty.elem.size); k += 1
            while s[i] == ' ': i += 1
            if s[i] == ',': i += 1
    if s[i] == '{':
        i += 1; k = 0
        while True:
            while s[i] == ' ': i += 1
            if s[i] == '}': return i + 1
            et, i = parse_type(s, i)
            i = parse_const(et, s, i, out, rel, at + ty.offs[k]); k += 1
            while s[i] == ' ': i += 1
            if s[i] == ',': i += 1
    if s[i] == '@':
        m = re.match(r'@("[^"]*"|[A-Za-z0-9_.$]+)', s[i:]); rel.append((at, gname(m.group(0)))); return i + m.end()
    m = re.match(r'(true|false|-?0x[0-9A-Fa-f]+|-?[0-9.]+(e[+-]?[0-9]+)?)', s[i:])
    t = m.group(0)
    if ty.k == 'd': v = dbl(t)
    else: v = 1 if t == 'true' else 0 if t == 'false' else int(t, 0)
    out[at:at+ty.size] = (v & ((1 << (8 * ty.size)) - 1)).to_bytes(ty.size, 'little')
    return i + len(t)

def global_line(ln):
    m = re.match(r'(@"[^"]*"|@[A-Za-z0-9_.$]+)\s*=\s*(.*)$', ln)
    name = gname(m.group(1)); rest = m.group(2)
    words = rest.split(' ')
    k = 0
    while words[k] in ('private', 'internal', 'linkonce_odr', 'unnamed_addr', 'external', 'dso_local', 'common'): k += 1
    ext = 'external' in words[:k]
    assert words[k] in ('global', 'constant'), ln
    s = ' '.join(words[k+1:])
    ty, i = parse_type(s, 0)
    if ext:
        return
    if name in GLOB: return            # linkonce_odr: the first one stays
    out = bytearray(ty.size); rel = []
    i = parse_const(ty, s, i, out, rel, 0)
    zero = all(b == 0 for b in out) and not rel
    GLOB[name] = dict(ty=ty, init=out, rel=rel, zero=zero); ORDER_G.append(name)

# ---------------------------------------------------------------- one function
class Fn:
    pass

def operand(t):
    """kind of an operand token: ('c', value) constant, ('v', name) SSA value, ('g', name) global, ('n',) null"""
    if t in ('null', 'zeroinitializer', 'undef'): return ('c', 0)
    if t == 'true': return ('c', 1)
    if t == 'false': return ('c', 0)
    if t[0] == '%': return ('v', t[1:].strip('"'))
    if t[0] == '@': return ('g', gname(t))
    if t.startswith('0x') or t.startswith('-0x'): return ('c', int(t, 16))
    if re.match(r'-?[0-9]+$', t): return ('c', int(t))
    if re.match(r'-?[0-9]', t): return ('c', dbl(t))
    raise Exception('operand ' + t)

def func(lines):
    head = lines[0]
    m = re.match(r'define\s+(?:internal\s+|linkonce_odr\s+|dso_local\s+)*(\S+)\s+(@"[^"]*"|@[A-Za-z0-9_.$]+)\((.*)\)\s*(?:#\d+\s*)?\{', head)
    rty = PRIM[m.group(1)]; name = gname(m.group(2)); params = m.group(3)
    if name in FUNC: return
    f = Fn(); f.name = name; f.rty = rty
    f.params = []
    for p in [x.strip() for x in params.split(',') if x.strip()]:
        ty, i = parse_type(p, 0); pn = p[i:].strip().split()[-1]
        f.params.append((ty, pn[1:]))
    # pass 1: blocks, slots, allocas, phis
    body = []; cur = 'entry0'; blocks = [cur]
    for ln in lines[1:]:
        s = ln.strip()
        if not s or s.startswith(';') or s == '}': continue
        if s.endswith(':') and ' ' not in s: cur = s[:-1]; blocks.append(cur); body.append(('L', cur)); continue
        body.append(('I', s, cur))
    slot = {}; size = 0
    def newslot(n, sz=8, al=8):
        nonlocal size
        size = (size + sz + al - 1) // al * al
        slot[n] = -size
    for ty, pn in f.params: newslot(pn)
    allocas = {}
    phis = {}     # block -> list of (dst, ty, [(val, pred)])
    for it in body:
        if it[0] != 'I': continue
        s = it[1]
        m = re.match(r'(%"[^"]*"|%[A-Za-z0-9_.$]+)\s*=\s*(.*)$', s)
        if m:
            dst = m.group(1)[1:].strip('"'); rest = m.group(2)
            if rest.startswith('alloca '):
                ty, i = parse_type(rest, 7)
                newslot('$a.' + dst, max(ty.size, 8), max(ty.align, 8)); allocas[dst] = slot['$a.' + dst]
            elif rest.startswith('load ') and rest[5:].lstrip('volatile ')[:1] in '[{':
                ty, i = parse_type(rest.replace('volatile ', ''), 5)
                newslot('$a.' + dst, max(ty.size, 8), 8); allocas[dst] = slot['$a.' + dst]
            else:
                newslot(dst)
            if rest.startswith('phi '):
                ty, i = parse_type(rest, 4)
                inc = re.findall(r'\[\s*([^,\]]+?)\s*,\s*(%"[^"]*"|%[A-Za-z0-9_.$]+)\s*\]', rest[i:])
                phis.setdefault(it[2], []).append((dst, ty, [(operand(v), p[1:].strip('"')) for v, p in inc]))
    frame = (size + 15) // 16 * 16
    c = Code(); lab = {}
    def val(r, op, ty=None, signed=False):
        """the operand into the integer register r"""
        if op[0] == 'c': movimm(c, r, op[1])
        elif op[0] == 'v':
            n = op[1]
            if n in allocas: lea(c, r, RBP, allocas[n])
            else:
                sz = ty.size if ty is not None and ty.k == 'i' else 8
                ld(c, r, RBP, slot[n], sz, signed)
                if ty is not None and ty.name == 'i1': pass
        elif op[0] == 'g':
            c.e(0x48 | (1 if r & 8 else 0), 0xB8 + (r & 7)); c.fix.append((c.pos(), 'abs', op[1])); c.d64(0)
    def xval(x, op):  # a double operand into xmm x
        if op[0] == 'c': movimm(c, 11, op[1]); sse_rr(c, 0x66, 0x6E, x, 11, 1)   # r11: free here
        else: sse_mem(c, 0xF2, 0x10, x, RBP, slot[op[1]])
    def setv(dst, r=RAX): st(c, r, RBP, slot[dst], 8)
    def setx(dst, x=0): sse_mem(c, 0xF2, 0x11, x, RBP, slot[dst])
    def jmp(target): c.e(0xE9); c.fix.append((c.pos(), 'lab', target)); c.d32(0)
    def phicopy(frm, to):
        lst = phis.get(to, [])
        if not lst: return
        for dst, ty, inc in lst:      # all values first (on the stack), then the stores: a parallel copy
            for v, p in inc:
                if p == frm:
                    val(RAX, v, ty if ty.k == 'i' else None) if ty.k != 'd' else (xval(0, v), sse_rr(c, 0x66, 0x7E, 0, RAX, 1))
                    c.e(0x50)          # push rax
        for dst, ty, inc in reversed(lst):
            for v, p in inc:
                if p == frm: c.e(0x58); setv(dst)   # pop rax
    # prologue
    c.e(0x55); c.e(0x48, 0x89, 0xE5)                      # push rbp; mov rbp, rsp
    c.e(0x48, 0x81, 0xEC); c.d32(frame)                    # sub rsp, frame
    ni = nx = 0; stk = 16
    for ty, pn in f.params:
        if ty.k == 'd':
            if nx < 8: sse_mem(c, 0xF2, 0x11, nx, RBP, slot[pn]); nx += 1
            else: ld(c, RAX, RBP, stk, 8); stk += 8; setv(pn)
        else:
            if ni < 6: st(c, ARGR[ni], RBP, slot[pn], 8); ni += 1
            else: ld(c, RAX, RBP, stk, 8); stk += 8; setv(pn)
    curblk = 'entry0'
    for it in body:
        if it[0] == 'L':
            lab[it[1]] = c.pos(); curblk = it[1]; continue
        s = it[1]
        m = re.match(r'(%"[^"]*"|%[A-Za-z0-9_.$]+)\s*=\s*(.*)$', s)
        dst = None
        if m: dst = m.group(1)[1:].strip('"'); s = m.group(2)
        w = s.split(' ', 1); op = w[0]; rest = w[1] if len(w) > 1 else ''
        try:
            gen(c, f, op, rest, dst, val, xval, setv, setx, jmp, phicopy, curblk, allocas, slot)
        except Exception as e:
            raise Exception('%s: %s  [%s]' % (name, e, it[1]))
    # labels
    for p, k, t in c.fix:
        if k == 'lab':
            struct.pack_into('<i', c.b, p, lab[t] - (p + 4))
    c.fix = [x for x in c.fix if x[1] != 'lab']
    FUNC[name] = c; ORDER_F.append(name)

CC = {'eq': 0x94, 'ne': 0x95, 'slt': 0x9C, 'sge': 0x9D, 'sle': 0x9E, 'sgt': 0x9F, 'ult': 0x92, 'uge': 0x93, 'ule': 0x96, 'ugt': 0x97}

def gen(c, f, op, rest, dst, val, xval, setv, setx, jmp, phicopy, curblk, allocas, slot):
    if op == 'alloca' or op == 'phi': return
    if op in ('add', 'sub', 'mul', 'and', 'or', 'xor', 'shl', 'lshr', 'ashr', 'sdiv', 'srem', 'udiv', 'urem'):
        rest = re.sub(r'^(nsw |nuw |exact )+', '', rest)
        ty, i = parse_type(rest, 0); a, b = [x.strip() for x in rest[i:].split(',')]
        sgn = op in ('ashr', 'sdiv', 'srem')
        val(RAX, operand(a), ty, sgn); val(RCX, operand(b), ty, sgn)
        w = 1 if ty.size == 8 else 0
        if op in ('sdiv', 'srem', 'udiv', 'urem'):
            if ty.size < 4 and sgn: sx(c, RAX, ty.size); sx(c, RCX, ty.size)
            if sgn: (c.e(0x48, 0x99) if w else c.e(0x99))
            else: alu(c, 0x31, RDX, RDX, 0)
            rex(c, w, 0, RCX); c.e(0xF7, 0xF8 + 1 if sgn else 0xF0 + 1)
            setv(dst, RAX if op in ('sdiv', 'udiv') else RDX); return
        if op == 'mul': rex(c, w, RAX, RCX); c.e(0x0F, 0xAF); modrm_rr(c, RAX, RCX); setv(dst); return
        if op in ('shl', 'lshr', 'ashr'):
            if op == 'lshr': zx(c, RAX, ty.size)
            if op == 'ashr': sx(c, RAX, ty.size)
            rex(c, w if ty.size >= 4 else 1, 0, RAX); c.e(0xD3, {'shl': 0xE0, 'lshr': 0xE8, 'ashr': 0xF8}[op]); setv(dst); return
        alu(c, {'add': 0x01, 'sub': 0x29, 'and': 0x21, 'or': 0x09, 'xor': 0x31}[op], RAX, RCX, w); setv(dst); return
    if op in ('fadd', 'fsub', 'fmul', 'fdiv'):
        ty, i = parse_type(rest, 0); a, b = [x.strip() for x in rest[i:].split(',')]
        xval(0, operand(a)); xval(1, operand(b))
        sse_rr(c, 0xF2, {'fadd': 0x58, 'fsub': 0x5C, 'fmul': 0x59, 'fdiv': 0x5E}[op], 0, 1); setx(dst); return
    if op == 'fneg':
        ty, i = parse_type(rest, 0); xval(0, operand(rest[i:].strip())); sse_rr(c, 0x66, 0x7E, 0, RAX, 1)
        c.e(0x48, 0xB9); c.d64(-(1 << 63)); alu(c, 0x31, RAX, RCX); setv(dst); return
    if op == 'icmp':
        cc, rest = rest.split(' ', 1); ty, i = parse_type(rest, 0); a, b = [x.strip() for x in rest[i:].split(',')]
        sgn = cc[0] == 's'
        val(RAX, operand(a), ty, sgn); val(RCX, operand(b), ty, sgn)
        if ty.k == 'i' and ty.size < 8:
            (sx if sgn else zx)(c, RAX, ty.size); (sx if sgn else zx)(c, RCX, ty.size)
        if ty.name == 'i1': c.e(0x83, 0xE0, 1); c.e(0x83, 0xE1, 1)
        alu(c, 0x39, RAX, RCX, 1); c.e(0x0F, CC[cc], 0xC0); c.e(0x0F, 0xB6, 0xC0); setv(dst); return
    if op == 'fcmp':
        cc, rest = rest.split(' ', 1); ty, i = parse_type(rest, 0); a, b = [x.strip() for x in rest[i:].split(',')]
        xval(0, operand(a)); xval(1, operand(b))
        if cc in ('olt', 'ole'): sse_rr(c, 0x66, 0x2E, 1, 0); cc = {'olt': 'ogt', 'ole': 'oge'}[cc]   # ucomisd xmm1, xmm0
        else: sse_rr(c, 0x66, 0x2E, 0, 1)
        if cc == 'ogt': c.e(0x0F, 0x97, 0xC0)
        elif cc == 'oge': c.e(0x0F, 0x93, 0xC0)
        elif cc == 'oeq': c.e(0x0F, 0x94, 0xC0, 0x0F, 0x9B, 0xC1, 0x20, 0xC8)    # sete al; setnp cl; and al, cl
        elif cc == 'une': c.e(0x0F, 0x95, 0xC0, 0x0F, 0x9A, 0xC1, 0x08, 0xC8)    # setne al; setp cl; or al, cl
        else: raise Exception('fcmp ' + cc)
        c.e(0x0F, 0xB6, 0xC0); setv(dst); return
    if op == 'select':
        t1, i = parse_type(rest, 0); r2 = rest[i:].strip(); cnd, r2 = r2.split(',', 1)
        ty, i = parse_type(r2, 0); a, r3 = r2[i:].split(',', 1); ty2, i = parse_type(r3, 0); b = r3[i:].strip()
        val(RDX, operand(cnd.strip()), PRIM['i1']); val(RAX, operand(a.strip()), None); val(RCX, operand(b), None)
        c.e(0xF6, 0xC2, 1)                                          # test dl, 1
        c.e(0x48, 0x0F, 0x44, 0xC1)                                 # cmovz rax, rcx
        setv(dst); return
    if op in ('zext', 'sext', 'trunc', 'ptrtoint', 'inttoptr', 'bitcast'):
        ty, i = parse_type(rest, 0); v, t2 = rest[i:].split(' to ')
        ty2, _ = parse_type(t2.strip(), 0)
        val(RAX, operand(v.strip()), ty, op == 'sext')
        if op == 'zext': zx(c, RAX, ty.size); (c.e(0x83, 0xE0, 1) if ty.name == 'i1' else None)
        if op == 'sext':
            if ty.name == 'i1': c.e(0x48, 0xF7, 0xD8) if False else (c.e(0x83, 0xE0, 1), c.e(0x48, 0xF7, 0xD8))  # neg
            else: sx(c, RAX, ty.size)
        if op == 'trunc' and ty2.name == 'i1': c.e(0x83, 0xE0, 1)
        setv(dst); return
    if op == 'sitofp':
        ty, i = parse_type(rest, 0); v = rest[i:].split(' to ')[0].strip()
        val(RAX, operand(v), ty, True); sx(c, RAX, ty.size); sse_rr(c, 0xF2, 0x2A, 0, RAX, 1); setx(dst); return
    if op == 'fptosi':
        ty, i = parse_type(rest, 0); v = rest[i:].split(' to ')[0].strip()
        xval(0, operand(v)); sse_rr(c, 0xF2, 0x2C, RAX, 0, 1); setv(dst); return
    if op == 'load':
        rest = rest.replace('volatile ', '')
        ty, i = parse_type(rest, 0); r2 = rest[i:].strip()[1:].strip()
        p2, i2 = parse_type(r2, 0); ptrs = r2[i2:].strip().split(', align')[0].strip()
        if ptrs.startswith('getelementptr'): addr_cexpr(c, ptrs, val)
        else: val(RAX, operand(ptrs))
        if ty.k == 'd': sse_mem(c, 0xF2, 0x10, 0, RAX, 0); setx(dst)
        elif ty.k in 'as':                                           # an aggregate: copied into its own place in the frame
            movrr(c, RSI, RAX); lea(c, RDI, RBP, allocas[dst]); movimm(c, RCX, ty.size); c.e(0xF3, 0xA4)
        else: ld(c, RCX, RAX, 0, ty.size); setv(dst, RCX)
        return
    if op == 'store':
        rest = rest.replace('volatile ', '')
        ty, i = parse_type(rest, 0); r2 = rest[i:].strip()
        v, pp = split_top(r2)
        p2, i2 = parse_type(pp.strip(), 0); ptrs = pp.strip()[i2:].strip().split(', align')[0].strip()
        if ptrs.startswith('getelementptr'): addr_cexpr(c, ptrs, val)
        else: val(RAX, operand(ptrs))
        v = v.strip()
        if ty.k == 'd': xval(0, operand(v)); sse_mem(c, 0xF2, 0x11, 0, RAX, 0)
        elif ty.k in 'as':
            movrr(c, RDI, RAX); movimm(c, RCX, ty.size)
            if v in ('zeroinitializer', 'undef'): alu(c, 0x31, RAX, RAX, 0); c.e(0xF3, 0xAA)     # rep stosb
            else:
                if v.startswith('c"'):                                   # a string constant: a hidden global
                    gn = '.agg%d' % len(GLOB); out = bytearray(ty.size); b = cstring(v); out[:len(b)] = b
                    GLOB[gn] = dict(ty=ty, init=out, rel=[], zero=False); ORDER_G.append(gn); src = ('g', gn)
                else: src = operand(v)
                val(RSI, src); c.e(0xF3, 0xA4)
        else: val(RCX, operand(v), ty); st(c, RCX, RAX, 0, ty.size)
        return
    if op == 'getelementptr':
        rest = rest.replace('inbounds ', '')
        gep(c, rest, val); setv(dst); return
    if op == 'br':
        if rest.startswith('label'):
            t = rest.split()[1][1:].strip('"'); phicopy(curblk, t); jmp(t); return
        m = re.match(r'i1\s+(\S+),\s*label\s+(\S+),\s*label\s+(\S+)', rest)
        cnd, a, b = m.group(1), m.group(2)[1:].strip('"'), m.group(3)[1:].strip('"')
        val(RAX, operand(cnd), PRIM['i1']); c.e(0xA8, 1)              # test al, 1
        c.e(0x0F, 0x84); p = c.pos(); c.d32(0)                       # jz else
        phicopy(curblk, a); jmp(a)
        struct.pack_into('<i', c.b, p, c.pos() - (p + 4))
        phicopy(curblk, b); jmp(b); return
    if op == 'ret':
        if rest.strip() != 'void':
            ty, i = parse_type(rest, 0); v = operand(rest[i:].strip())
            if ty.k == 'd': xval(0, v)
            else: val(RAX, v, ty)
        c.e(0xC9, 0xC3); return                                       # leave; ret
    if op == 'unreachable': c.e(0x0F, 0x0B); return
    if op == 'fence': c.e(0x0F, 0xAE, 0xF0); return
    if op in ('call', 'tail'):
        if op == 'tail': rest = rest.split(' ', 1)[1]
        call(c, rest, dst, val, xval, setv, setx); return
    raise Exception('instruction ' + op)

def split_top(s):
    """'a, b' at the top level (not inside brackets / parentheses)"""
    d = 0
    for i, ch in enumerate(s):
        if ch in '([{': d += 1
        elif ch in ')]}': d -= 1
        elif ch == ',' and d == 0: return s[:i], s[i+1:]
    return s, ''

def gep(c, rest, val):
    ty, i = parse_type(rest, 0); r2 = rest[i:].strip()[1:].strip()     # skip ','
    p2, i2 = parse_type(r2, 0); r3 = r2[i2:].strip()
    parts = []
    while r3:
        a, r3 = split_top(r3); parts.append(a.strip())
    base = parts[0]; idx = parts[1:]
    val(RAX, operand(base))
    t = ty; first = True
    for ix in idx:
        it, k = parse_type(ix, 0); v = ix[k:].strip(); o = operand(v)
        if first: esz = t.size; nt = t; first = False
        elif t.k == 'a': esz = t.elem.size; nt = t.elem
        elif t.k == 's':
            assert o[0] == 'c'; off = t.offs[o[1]]
            if off: c.e(0x48, 0x05); c.d32(off)                        # add rax, imm32
            t = t.fields[o[1]]; continue
        else: raise Exception('gep into ' + t.k)
        if o[0] == 'c':
            if o[1] * esz: c.e(0x48, 0x05); c.d32(o[1] * esz)
        else:
            val(RCX, o, it, True); sx(c, RCX, it.size)
            c.e(0x48, 0x69, 0xC9); c.d32(esz)                           # imul rcx, rcx, esz
            alu(c, 0x01, RAX, RCX)
        t = nt

def addr_cexpr(c, s, val):
    """getelementptr inbounds (T, ptr @g, i32 0, i32 k) as an operand"""
    m = re.match(r'getelementptr\s+(?:inbounds\s*)?\((.*)\)$', s)
    gep(c, m.group(1), val)

def call(c, rest, dst, val, xval, setv, setx):
    m = re.match(r'(\S+)\s+(\([^)]*\)\s+)?(@"[^"]*"|@[A-Za-z0-9_.$]+|%"[^"]*"|%[A-Za-z0-9_.$]+)\((.*)\)\s*(#\d+)?$', rest)
    rty = PRIM[m.group(1)]; var = m.group(2) is not None and '...' in m.group(2); callee = m.group(3); args = m.group(4)
    al = []
    r = args
    while r.strip():
        a, r = split_top(r); a = a.strip()
        ty, i = parse_type(a, 0); al.append((ty, a[i:].strip()))
    cname = gname(callee) if callee[0] == '@' else None
    # intrinsics
    if cname == 'llvm.trap': c.e(0x0F, 0x0B); return
    if cname and cname.startswith('llvm.memcpy'):
        val(RDI, operand(al[0][1])); val(RSI, operand(al[1][1])); val(RCX, operand(al[2][1]), al[2][0])
        c.e(0xF3, 0xA4); return                                     # rep movsb
    if cname in ('llvm.sqrt.f64', 'llvm.fabs.f64', 'llvm.floor.f64'):
        xval(0, operand(al[0][1]))
        if cname == 'llvm.sqrt.f64': sse_rr(c, 0xF2, 0x51, 0, 0)
        elif cname == 'llvm.fabs.f64':
            sse_rr(c, 0x66, 0x7E, 0, RAX, 1); c.e(0x48, 0xD1, 0xE0, 0x48, 0xD1, 0xE8); sse_rr(c, 0x66, 0x6E, 0, RAX, 1)  # shl 1; shr 1
        else: c.e(0x66, 0x0F, 0x3A, 0x0B, 0xC0, 0x09)                # roundsd xmm0, xmm0, 9 (down)
        setx(dst); return
    if cname == 'llvm.fshr.i32':
        val(RAX, operand(al[0][1]), PRIM['i32']); val(RCX, operand(al[2][1]), PRIM['i32']); c.e(0xD3, 0xC8)  # ror eax, cl
        setv(dst); return
    if cname and cname.startswith('llvm.'):
        cname = cname.split('.')[1]                                  # llvm.sin.f64 -> sin (from the runtime)
    # arguments: integer / pointer in rdi..r9, doubles in xmm0..7, the rest on the stack (right to left)
    ints = [a for a in al if a[0].k != 'd']; flts = [a for a in al if a[0].k == 'd']
    stack = []; ni = nx = 0; place = []
    for ty, v in al:
        if ty.k == 'd':
            if nx < 8: place.append(('x', nx, ty, v)); nx += 1
            else: stack.append((ty, v))
        else:
            if ni < 6: place.append(('r', ni, ty, v)); ni += 1
            else: stack.append((ty, v))
    pad = 8 if len(stack) % 2 else 0
    if pad: c.e(0x48, 0x83, 0xEC, 8)
    for ty, v in reversed(stack):
        if ty.k == 'd': xval(0, operand(v)); sse_rr(c, 0x66, 0x7E, 0, RAX, 1)
        else: val(RAX, operand(v), ty)
        c.e(0x50)
    for k, n, ty, v in place:
        if k == 'x': xval(n, operand(v))
        else: val(ARGR[n], operand(v), ty)
    if var: c.e(0xB0, nx)                                           # mov al, number of vector registers
    if cname:
        c.e(0xE8); c.fix.append((c.pos(), 'rel', cname)); c.d32(0)
    else:
        val(11, operand(callee)); c.e(0x41, 0xFF, 0xD3)             # call r11
    n = len(stack) * 8 + pad
    if n: c.e(0x48, 0x81, 0xC4); c.d32(n)
    if dst:
        if rty.k == 'd': setx(dst)
        else:
            if rty.name == 'i1': c.e(0x0F, 0xB6, 0xC0)
            setv(dst)

# ---------------------------------------------------------------- reading the .ll files
FILENO = [0]
def read(fn):
    text = open(fn).read()
    # private / internal names belong to their module: @.s1 of one module is not @.s1 of another
    loc = set(gname(m) for m in re.findall(r'^(@"[^"]*"|@[A-Za-z0-9_.$]+)\s*=\s*(?:private|internal)\b', text, re.M))
    loc |= set(gname(m) for m in re.findall(r'^define\s+internal\s+\S+\s+(@"[^"]*"|@[A-Za-z0-9_.$]+)', text, re.M))
    FILENO[0] += 1; pre = 'm%d#' % FILENO[0]
    if loc:
        parts = re.split(r'((?<=[ ,\[])c"[^"]*")', text)     # not inside string constants
        for k in range(0, len(parts), 2):
            parts[k] = re.sub(r'@("[^"]*"|[A-Za-z0-9_.$]+)', lambda m: '@"' + pre + gname(m.group(0)) + '"' if gname(m.group(0)) in loc else m.group(0), parts[k])
        text = ''.join(parts)
    lines = text.split('\n'); i = 0
    while i < len(lines):
        ln = lines[i]
        if ln.startswith('define'):
            j = i
            while lines[j].strip() != '}': j += 1
            func(lines[i:j+1]); i = j + 1; continue
        if ln.startswith('@'): global_line(ln)
        i += 1

# ---------------------------------------------------------------- layout and the ELF
def link(out):
    # only what main reaches (the runtimes of Net / Screen are written into every module, most programs never call them)
    live = set(); todo = ['main']
    while todo:
        n = todo.pop()
        if n in live: continue
        live.add(n)
        if n in FUNC: todo += [t for p, k, t in FUNC[n].fix]
        elif n in GLOB: todo += [t for o, t in GLOB[n]['rel']]
    ORDER_F[:] = [n for n in ORDER_F if n in live]; ORDER_G[:] = [n for n in ORDER_G if n in live]
    at = (RT_END + 15) & ~15
    for n in ORDER_F:
        at = (at + 15) & ~15; FUNC[n].addr = at; at += len(FUNC[n].b)
    code_end = at
    for n in ORDER_G:
        g = GLOB[n]
        if g['zero']: continue
        al = max(g['ty'].align, 8); at = (at + al - 1) // al * al; g['addr'] = at; at += g['ty'].size
    file_end = at
    for n in ORDER_G:
        g = GLOB[n]
        if not g['zero']: continue
        al = max(g['ty'].align, 8); at = (at + al - 1) // al * al; g['addr'] = at; at += g['ty'].size
    mem_end = at
    def addr(n):
        if n in FUNC: return FUNC[n].addr
        if n in GLOB: return GLOB[n]['addr']
        if n in RTSYM: return RTSYM[n]
        raise Exception('undefined: ' + n)
    img = bytearray(file_end - BASE)
    img[RT_AT - BASE:RT_AT - BASE + len(RT)] = RT
    for n in ORDER_F:
        c = FUNC[n]
        for p, k, t in c.fix:
            if k == 'rel': struct.pack_into('<i', c.b, p, addr(t) - (c.addr + p + 4))
            else: struct.pack_into('<Q', c.b, p, addr(t))
        img[c.addr - BASE:c.addr - BASE + len(c.b)] = c.b
    for n in ORDER_G:
        g = GLOB[n]
        if g['zero']: continue
        b = g['init']
        for off, t in g['rel']: struct.pack_into('<Q', b, off, addr(t))
        img[g['addr'] - BASE:g['addr'] - BASE + len(b)] = b
    struct.pack_into('<Q', img, RTSYM['rt_mainp'] - BASE, addr('main'))
    # ELF header + one program header (RWX)
    eh = struct.pack('<4sBBBBB7xHHIQQQIHHHHHH', b'\x7fELF', 2, 1, 1, 0, 0, 2, 62, 1, RTSYM['_start'], 64, 0, 0, 64, 56, 1, 64, 0, 0)
    ph = struct.pack('<IIQQQQQQ', 1, 7, 0, BASE, BASE, file_end - BASE, mem_end - BASE, 0x1000)
    img[0:64] = eh; img[64:120] = ph
    open(out, 'wb').write(img)
    import os; os.chmod(out, 0o755)
    return file_end - BASE, mem_end - BASE

if __name__ == '__main__':
    for fn in sys.argv[2:]: read(fn)
    if sys.argv[1] == '-d':
        with open('py.dump', 'w') as f:
            for n in ORDER_F:
                f.write(n + '\n' + ''.join(chr(48 + b // 16) + chr(48 + b % 16) for b in FUNC[n].b) + '\n')
        sys.exit(0)
    fs, ms = link(sys.argv[1])
    print('%s: %d functions, %d globals, %d bytes (%d in memory)' % (sys.argv[1], len(FUNC), len(GLOB), fs, ms))
