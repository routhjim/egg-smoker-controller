"""Read pin lists out of KiCad's symbol libraries (resolving derived symbols)."""
from kiutils.symbol import SymbolLib
import functools
SY = '/usr/share/kicad/symbols'

@functools.lru_cache(None)
def lib(name):
    return SymbolLib.from_file(f'{SY}/{name}.kicad_sym')

def find(libname, sym):
    for s in lib(libname).symbols:
        if s.entryName == sym:
            return s
    raise KeyError(f'{libname}:{sym}')

def base(libname, sym):
    s = find(libname, sym)
    while s.extends:
        s = find(libname, s.extends)
    return s

def pins(libname, sym):
    """[(number, name, x, y, angle, length, etype)] for unit 1 / common units"""
    out = []
    for u in base(libname, sym).units:
        for p in u.pins:
            out.append((p.number, p.name, p.position.X, p.position.Y, p.position.angle or 0, p.length, p.electricalType))
    return out

def prop(libname, sym, key):
    for p in find(libname, sym).properties:
        if p.key == key: return p.value
    for p in base(libname, sym).properties:
        if p.key == key: return p.value
    return ''

if __name__ == '__main__':
    import sys
    for a in sys.argv[1:]:
        l, s = a.split(':')
        ps = pins(l, s)
        print(a, '| footprint:', prop(l, s, 'Footprint'), '| units:', len(base(l, s).units))
        print('   ', ', '.join(f'{n}={nm}' for n, nm, *_ in sorted(ps, key=lambda p: (len(p[0]), p[0]))))
