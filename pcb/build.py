#!/usr/bin/env python3
"""Build the custom controller board from circuit.py.

  python3 build.py place     write eggboard.kicad_pcb with every part placed and netted (no tracks)
  python3 build.py route     place, route, pour the ground planes, run KiCad's rule check
  python3 build.py sch       write eggboard.kicad_sch and check KiCad's reading of it against circuit.py
  python3 build.py fab       export Gerbers, drill files, the parts list and the placement file to fab/
  python3 build.py all       route, sch and fab in one go

Needs KiCad 7 (its `pcbnew` Python module and `kicad-cli`) and numpy. Routing is done by router.py."""
import csv, os, pathlib, re, subprocess, sys
import pcbnew
import circuit as ckt

HERE = pathlib.Path(__file__).resolve().parent
FP_DIR = "/usr/share/kicad/footprints"
PCB = str(HERE / "eggboard.kicad_pcb")
OX, OY = 100.0, 100.0          # where the board's top-left corner sits on the KiCad sheet
mm, MM = pcbnew.FromMM, pcbnew.ToMM


def pt(x, y):
    return pcbnew.VECTOR2I(mm(OX + x), mm(OY + y))


# ------------------------------------------------------------------ pins from KiCad's symbol libraries
def symbol_pins(spec):
    import symlib
    lib, name = spec.split(":")
    return [(p[0], p[1]) for p in symlib.pins(lib, name)]


def pad_nets(ref):
    """{pad number: net or None} for one part, resolved through its symbol's pin names."""
    sym, _, _, _, _, _, _, _, pins = ckt.PARTS[ref]
    out = {}
    for number, name in symbol_pins(sym):
        if name in pins:
            out[number] = pins[name]
        elif number in pins:
            out[number] = pins[number]
        else:
            raise SystemExit(f"{ref}: pin {number} ({name}) has no entry in circuit.py")
    for k in pins:                                    # pads with no symbol pin (mounting tabs)
        if k not in out and k not in [n for _, n in symbol_pins(sym)]:
            out[k] = pins[k]
    return out


# ------------------------------------------------------------------ place
def place():
    board = pcbnew.BOARD()
    bds = board.GetDesignSettings()
    bds.m_TrackMinWidth = mm(0.15); bds.m_MinClearance = mm(0.15)
    bds.m_ViasMinSize = mm(0.5); bds.m_MinThroughDrill = mm(0.3)
    bds.m_CopperEdgeClearance = mm(0.3)
    nc = bds.m_NetSettings.m_DefaultNetClass
    nc.SetClearance(mm(0.15)); nc.SetTrackWidth(mm(0.2)); nc.SetViaDiameter(mm(0.6)); nc.SetViaDrill(mm(0.3))

    nets = {}
    def net(name):
        if name not in nets:
            nets[name] = pcbnew.NETINFO_ITEM(board, name)
            board.Add(nets[name])
        return nets[name]

    problems = []
    for ref, (sym, fp, value, mpn, lcsc, x, y, rot, _) in ckt.PARTS.items():
        lib, name = fp.split(":")
        f = pcbnew.FootprintLoad(f"{FP_DIR}/{lib}.pretty", name)
        if f is None:
            raise SystemExit(f"{ref}: footprint {fp} not found")
        f.SetReference(ref); f.SetValue(value)
        f.SetFPID(pcbnew.LIB_ID(lib, name))
        f.SetProperty("MPN", mpn); f.SetProperty("LCSC", lcsc)
        f.SetPosition(pt(x, y)); f.SetOrientationDegrees(rot)
        board.Add(f)
        want = pad_nets(ref)
        seen = set()
        for p in f.Pads():
            n = p.GetNumber()
            if n == "":
                continue
            seen.add(n)
            if n not in want:
                problems.append(f"{ref}: footprint pad {n} has no pin in the symbol")
            elif want[n] is not None:
                p.SetNet(net(want[n]))
        for n in want:
            if n not in seen:
                problems.append(f"{ref}: symbol pin {n} has no pad on the footprint")
        for p in f.Pads():
            # The radio module's footprint puts 0.2 mm vias in its ground pad; open them to 0.3 mm,
            # the smallest hole on the board, and join them solidly to the ground plane.
            if p.GetAttribute() == pcbnew.PAD_ATTRIB_PTH and MM(p.GetDrillSize().x) < 0.3:
                p.SetDrillSize(pcbnew.VECTOR2I(mm(0.3), mm(0.3)))
                p.SetSize(pcbnew.VECTOR2I(mm(0.6), mm(0.6)))
                p.SetZoneConnection(pcbnew.ZONE_CONNECTION_FULL)
        # Part numbers go on the assembly drawing rather than the board: there is no room to print them legibly.
        f.Reference().SetLayer(pcbnew.F_Fab)
        f.Reference().SetTextSize(pcbnew.VECTOR2I(mm(0.8), mm(0.8))); f.Reference().SetTextThickness(mm(0.13))
        for gi in list(f.GraphicalItems()):          # printed outlines that would run off the board edge
            if gi.GetLayer() == pcbnew.F_SilkS:
                bb = gi.GetBoundingBox()
                if (MM(bb.GetLeft()) - OX < 0.5 or MM(bb.GetTop()) - OY < 0.5 or
                        MM(bb.GetRight()) - OX > ckt.BOARD_W - 0.5 or MM(bb.GetBottom()) - OY > ckt.BOARD_H - 0.5):
                    f.Remove(gi)
    for i, (x, y) in enumerate(ckt.HOLES):
        f = pcbnew.FootprintLoad(f"{FP_DIR}/MountingHole.pretty", "MountingHole_3.2mm_M3")
        f.SetReference(f"H{i+1}"); f.SetValue("M3"); f.SetPosition(pt(x, y)); board.Add(f)
        f.Reference().SetLayer(pcbnew.F_Fab)
        f.SetAttributes(pcbnew.FP_EXCLUDE_FROM_BOM | pcbnew.FP_EXCLUDE_FROM_POS_FILES)

    for text, x, y, size in ckt.LABELS:
        t = pcbnew.PCB_TEXT(board); t.SetText(text); t.SetPosition(pt(x, y)); t.SetLayer(pcbnew.F_SilkS)
        t.SetTextSize(pcbnew.VECTOR2I(mm(size), mm(size))); t.SetTextThickness(mm(0.15)); board.Add(t)

    # outline
    W, H = ckt.BOARD_W, ckt.BOARD_H
    for a, b in (((0, 0), (W, 0)), ((W, 0), (W, H)), ((W, H), (0, H)), ((0, H), (0, 0))):
        s = pcbnew.PCB_SHAPE(board); s.SetShape(pcbnew.SHAPE_T_SEGMENT)
        s.SetStart(pt(*a)); s.SetEnd(pt(*b)); s.SetLayer(pcbnew.Edge_Cuts); s.SetWidth(mm(0.1)); board.Add(s)

    # ground planes on both sides
    for layer in (pcbnew.F_Cu, pcbnew.B_Cu):
        z = pcbnew.ZONE(board); z.SetLayer(layer); z.SetNet(net("GND"))
        o = z.Outline(); o.NewOutline()
        for x, y in ((0, 0), (W, 0), (W, H), (0, H)):
            o.Append(mm(OX + x), mm(OY + y))
        z.SetPadConnection(pcbnew.ZONE_CONNECTION_THT_THERMAL)     # solid to surface-mount pads, spokes to through-hole pins
        z.SetLocalClearance(mm(0.25)); z.SetMinThickness(mm(0.25))
        z.SetThermalReliefGap(mm(0.25)); z.SetThermalReliefSpokeWidth(mm(0.4))
        z.SetIslandRemovalMode(pcbnew.ISLAND_REMOVAL_MODE_ALWAYS)
        board.Add(z)

    pcbnew.SaveBoard(PCB, board)
    for p in problems:
        print("PROBLEM", p)
    print(f"placed {len(ckt.PARTS)} parts, {len(nets)} nets, {len(problems)} problems")
    return not problems


def render(name="place"):
    out = HERE / "work"; out.mkdir(exist_ok=True)
    subprocess.run(["kicad-cli", "pcb", "export", "svg", "--layers", "F.Cu,B.Cu,F.SilkS,F.Fab,F.CrtYd,Edge.Cuts", "--page-size-mode", "2",
                    "--exclude-drawing-sheet", "-o", str(out / f"{name}.svg"), PCB], check=True, capture_output=True)
    print("rendered", out / f"{name}.svg")


# ------------------------------------------------------------------ schematic
def _lib_symbol_text(lib, name):
    """The symbol's definition, copied out of KiCad's library file (a derived symbol is given its parent's drawing)."""
    import symlib
    src = pathlib.Path(f"{symlib.SY}/{lib}.kicad_sym").read_text()
    base = symlib.base(lib, name).entryName
    i = src.index(f'(symbol "{base}"'); depth = 0; j = i
    while True:
        if src[j] == "(": depth += 1
        elif src[j] == ")":
            depth -= 1
            if depth == 0: break
        j += 1
    body = src[i:j + 1]
    body = re.sub(r'\(symbol "%s_(\d+_\d+)"' % re.escape(base), lambda m: f'(symbol "{name}_{m.group(1)}"', body)
    return body.replace(f'(symbol "{base}"', f'(symbol "{lib}:{name}"', 1)


def schematic():
    """Write eggboard.kicad_sch: every part with a named label on every pin (no drawn wires between
    parts), then have KiCad read it back and compare its netlist with circuit.py."""
    import symlib, uuid
    uid = lambda: str(uuid.uuid4())
    root = uid(); out = []; libs = {}
    snap = lambda v: round(v / 2.54) * 2.54
    x, y, row_h = 40.0, 40.0, 0.0
    for ref, (sym, fp, value, mpn, lcsc, _, _, _, _) in ckt.PARTS.items():
        lib, name = sym.split(":")
        libs[sym] = _lib_symbol_text(lib, name)
        pins = symlib.pins(lib, name)
        xs = [p[2] for p in pins]; ys = [p[3] for p in pins]
        w, h = max(xs) - min(xs) + 66, max(ys) - min(ys) + 28
        if x + w > 800: x, y, row_h = 40.0, y + row_h, 0.0
        X, Y = snap(x + w / 2 - (max(xs) + min(xs)) / 2), snap(y + h / 2 + (max(ys) + min(ys)) / 2)
        x += w; row_h = max(row_h, h)
        nets = pad_nets(ref)
        top = Y - max(ys) - 6
        s = [f'(symbol (lib_id "{sym}") (at {X:.2f} {Y:.2f} 0) (unit 1) (in_bom yes) (on_board yes) (dnp no) (uuid {uid()})',
             f'  (property "Reference" "{ref}" (at {X:.2f} {top - 2.5:.2f} 0) (effects (font (size 1.27 1.27))))',
             f'  (property "Value" "{value}" (at {X:.2f} {top:.2f} 0) (effects (font (size 1.27 1.27))))',
             f'  (property "Footprint" "{fp}" (at {X:.2f} {Y:.2f} 0) (effects (font (size 1.27 1.27)) hide))',
             f'  (property "MPN" "{mpn}" (at {X:.2f} {Y:.2f} 0) (effects (font (size 1.27 1.27)) hide))',
             f'  (property "LCSC" "{lcsc}" (at {X:.2f} {Y:.2f} 0) (effects (font (size 1.27 1.27)) hide))']
        seen = set()
        for number, pname, px, py, ang, length, etype in pins:
            s.append(f'  (pin "{number}" (uuid {uid()}))')
            cx, cy = X + px, Y - py
            if (round(cx, 2), round(cy, 2)) in seen: continue          # stacked pins share one label
            seen.add((round(cx, 2), round(cy, 2)))
            net = nets.get(number)
            if net is None:
                out.append(f'(no_connect (at {cx:.2f} {cy:.2f}) (uuid {uid()}))'); continue
            dx, dy, la, just = {0: (-2.54, 0, 180, "right"), 180: (2.54, 0, 0, "left"),
                                90: (0, 2.54, 270, "right"), 270: (0, -2.54, 90, "left")}[int(ang) % 360]
            out.append(f'(wire (pts (xy {cx:.2f} {cy:.2f}) (xy {cx + dx:.2f} {cy + dy:.2f})) (stroke (width 0) (type default)) (uuid {uid()}))')
            out.append(f'(label "{net}" (at {cx + dx:.2f} {cy + dy:.2f} {la}) (effects (font (size 1.27 1.27)) (justify {just} bottom)) (uuid {uid()}))')
        s.append(f'  (instances (project "eggboard" (path "/{root}" (reference "{ref}") (unit 1))))')
        s.append(")")
        out.append("\n".join(s))
    text = (f'(kicad_sch (version 20230121) (generator eggboard_build)\n(uuid {root})\n(paper "A1")\n'
            f'(title_block (title "Egg controller board") (rev "1") (comment 1 "Generated from circuit.py - edit that, not this"))\n'
            "(lib_symbols\n" + "\n".join(libs.values()) + "\n)\n" + "\n".join(out) +
            '\n(sheet_instances (path "/" (page "1")))\n)\n')
    sch = HERE / "eggboard.kicad_sch"; sch.write_text(text)
    work = HERE / "work"; work.mkdir(exist_ok=True)
    subprocess.run(["kicad-cli", "sch", "export", "netlist", "-o", str(work / "sch.net"), str(sch)], check=True, capture_output=True)
    subprocess.run(["kicad-cli", "sch", "export", "pdf", "-o", str(HERE / "eggboard-schematic.pdf"), str(sch)], check=True, capture_output=True)
    # what KiCad made of it, against what circuit.py says
    net_txt = (work / "sch.net").read_text()
    got = {}
    for m in re.finditer(r'\(net \(code "?\d+"?\) \(name "([^"]*)"\)(.*?)(?=\n    \(net |\n  \)\n)', net_txt, re.S):
        nname = m.group(1).lstrip("/")
        for n in re.finditer(r'\(node \(ref "([^"]+)"\) \(pin "([^"]+)"\)', m.group(2)):
            got[(n.group(1), n.group(2))] = nname
    want = {(ref, pin): net for ref in ckt.PARTS for pin, net in pad_nets(ref).items()
            if net is not None and pin in [p[0] for p in symbol_pins(ckt.PARTS[ref][0])]}      # (mounting tabs are not symbol pins)
    diffs = [f"{k}: circuit.py {want.get(k)} / schematic {got.get(k)}" for k in sorted(set(want) | set(got))
             if want.get(k) != got.get(k) and not (want.get(k) is None and str(got.get(k, "")).startswith("unconnected-"))]
    for d in diffs[:20]: print("  MISMATCH", d)
    print(f"schematic: {len(ckt.PARTS)} parts; KiCad reads {len(got)} pin connections, circuit.py has {len(want)}; {len(diffs)} differences")
    return not diffs


# ------------------------------------------------------------------ route
def board_pads(board):
    """Every pad as (ref, number, net, cx, cy, x0, y0, x1, y1, layers, smd) in board millimetres."""
    out = []
    for f in board.GetFootprints():
        for p in f.Pads():
            bb = p.GetBoundingBox(); c = p.GetPosition()
            pth = p.GetAttribute() in (pcbnew.PAD_ATTRIB_PTH, pcbnew.PAD_ATTRIB_NPTH)
            out.append((f.GetReference(), p.GetNumber(), p.GetNetname(), MM(c.x) - OX, MM(c.y) - OY,
                        MM(bb.GetLeft()) - OX, MM(bb.GetTop()) - OY, MM(bb.GetRight()) - OX, MM(bb.GetBottom()) - OY,
                        (0, 1) if pth else (0,), not pth, p.GetAttribute() == pcbnew.PAD_ATTRIB_NPTH))
    return out


def route_once(board, seed, first=()):
    import router
    r = router.Router(ckt.BOARD_W, ckt.BOARD_H, seed)
    W, H = ckt.BOARD_W, ckt.BOARD_H
    for x0, y0, x1, y1 in ((-5, -5, W + 5, 0.25), (-5, H - 0.25, W + 5, H + 5), (-5, -5, 0.25, H + 5), (W - 0.25, -5, W + 5, H + 5)):
        r.block_rect(x0, y0, x1, y1)                                   # keep copper off the board edge
    for x, y in ckt.HOLES:
        r.block_disc(x, y, 3.1)                                        # room for a screw head
    for f in board.GetFootprints():
        for z in f.Zones():
            if z.GetIsRuleArea():                                      # the radio module's antenna keep-out
                b = z.GetBoundingBox()
                r.block_rect(MM(b.GetLeft()) - OX, MM(b.GetTop()) - OY, MM(b.GetRight()) - OX, MM(b.GetBottom()) - OY)
    pads = board_pads(board)
    names = sorted({p[2] for p in pads if p[2]})
    ids = {n: i + 1 for i, n in enumerate(names)}
    by_net = {}
    for ref, num, net, cx, cy, x0, y0, x1, y1, layers, smd, npth in pads:
        r.add_pad(ids.get(net, 0), x0, y0, x1, y1, layers, smd, 0.15 if npth else 0.0)     # bare holes want a wider berth
        if net:
            by_net.setdefault(net, []).append((cx, cy, x0, y0, x1, y1, layers))
    rng = __import__("random").Random(seed)
    def span(n):
        ps = by_net[n]
        return (max(p[0] for p in ps) - min(p[0] for p in ps)) + (max(p[1] for p in ps) - min(p[1] for p in ps))
    todo = [n for n in names if n != "GND" and len(by_net[n]) > 1]
    todo.sort(key=lambda n: (n not in first, first.index(n) if n in first else 0, n not in ckt.POWER_NETS,
                             span(n) * (1 + 0.5 * rng.random() * (seed > 0))))
    gnd_missed = 0
    gnd = by_net.get("GND", [])
    anchors = [c for p in gnd if p[6] == (0, 1) for c in r.pad_cells(*p[2:6], p[6])]      # through-hole ground pins
    early = [p for p in gnd if p[6] == (0,) and (p[4] - p[2]) * (p[5] - p[3]) < 0.9]      # the small pads of ICs get boxed in first
    for p in early:
        if p[6] == (0,) and not r.ground_via("GND", ids["GND"], p):
            # boxed in: run a track to the nearest ground via or through-hole ground pin instead
            targets = anchors + [(l, round(x / router.G), round(y / router.G)) for n, x, y in r.vias if n == "GND" for l in (0, 1)]
            own = r.pad_cells(*p[2:6], p[6])
            path = r.astar(ids["GND"], "sig", own, targets, own)
            if path is None:
                gnd_missed += 1; print(f"    ground pad at ({p[0]:.1f}, {p[1]:.1f}) could not reach a via")
            else:
                r.commit("GND", ids["GND"], "sig", path); r.stub("GND", "sig", 0, p[0], p[1], path[0])
    missed = 0; missed_nets = []
    for n in todo:
        m = r.route_net(n, ids[n], "pwr" if n in ckt.POWER_NETS else "sig", by_net[n])
        if m: missed += m; missed_nets.append(n)
    gnd = by_net.get("GND", [])
    anchors = [c for p in gnd if p[6] == (0, 1) for c in r.pad_cells(*p[2:6], p[6])]      # through-hole ground pins
    for p in [q for q in gnd if q not in early]:
        if p[6] == (0,) and not r.ground_via("GND", ids["GND"], p):
            # boxed in: run a track to the nearest ground via or through-hole ground pin instead
            targets = anchors + [(l, round(x / router.G), round(y / router.G)) for n, x, y in r.vias if n == "GND" for l in (0, 1)]
            own = r.pad_cells(*p[2:6], p[6])
            path = r.astar(ids["GND"], "sig", own, targets, own)
            if path is None:
                gnd_missed += 1; print(f"    ground pad at ({p[0]:.1f}, {p[1]:.1f}) could not reach a via")
            else:
                r.commit("GND", ids["GND"], "sig", path); r.stub("GND", "sig", 0, p[0], p[1], path[0])
    r.stitch("GND", ids["GND"])
    return r, missed, gnd_missed, missed_nets


def route():
    place()                                   # always start from a clean, unrouted board
    board = pcbnew.LoadBoard(PCB)
    best = None; first = []
    for seed in range(int(os.environ.get("ROUTE_TRIES", "24"))):
        r, missed, gmiss, missed_nets = route_once(board, seed, first)
        first = missed_nets + [n for n in first if n not in missed_nets]      # nets that lost out go first next time
        length = sum(((t[4] - t[2]) ** 2 + (t[5] - t[3]) ** 2) ** 0.5 for t in r.tracks)
        print(f"  try {seed}: {missed} connections failed, {gmiss} ground pads without a via, {len(r.vias)} vias, {length:.0f} mm of track")
        key = (missed, gmiss, len(r.vias))
        if best is None or key < best[0]:
            best = (key, r)
        if missed == 0 and gmiss == 0:
            break
    r = best[1]
    for net, x, y in r.failed:
        print(f"  UNROUTED {net} near ({x:.1f}, {y:.1f})")
    gid = sorted({p.GetNetname() for f in board.GetFootprints() for p in f.Pads() if p.GetNetname()}).index("GND") + 1
    for net, layer, x0, y0, x1, y1, w in r.tracks:
        t = pcbnew.PCB_TRACK(board); t.SetStart(pt(x0, y0)); t.SetEnd(pt(x1, y1)); t.SetWidth(mm(w))
        t.SetLayer(pcbnew.B_Cu if layer else pcbnew.F_Cu); t.SetNet(board.FindNet(net)); board.Add(t)
    import router
    for net, x, y in r.vias:
        v = pcbnew.PCB_VIA(board); v.SetPosition(pt(x, y)); v.SetWidth(mm(router.VIA_D)); v.SetDrill(mm(router.VIA_DRILL))
        v.SetViaType(pcbnew.VIATYPE_THROUGH); v.SetLayerPair(pcbnew.F_Cu, pcbnew.B_Cu); v.SetNet(board.FindNet(net)); board.Add(v)
    def add_via(x, y):
        v = pcbnew.PCB_VIA(board); v.SetPosition(pt(x, y)); v.SetWidth(mm(router.VIA_D)); v.SetDrill(mm(router.VIA_DRILL))
        v.SetViaType(pcbnew.VIATYPE_THROUGH); v.SetLayerPair(pcbnew.F_Cu, pcbnew.B_Cu); v.SetNet(board.FindNet("GND")); board.Add(v)
    filler = pcbnew.ZONE_FILLER(board)
    for _ in range(6):
        filler.Fill(board.Zones())
        # Every separate piece of ground pour needs something that ties it to the other side:
        # a ground via or a through-hole ground pin. Give any piece without one a via of its own.
        ties = [v.GetPosition() for v in board.GetTracks() if v.GetClass() == "PCB_VIA" and v.GetNetname() == "GND"]
        ties += [p.GetPosition() for f in board.GetFootprints() for p in f.Pads()
                 if p.GetNetname() == "GND" and p.GetAttribute() == pcbnew.PAD_ATTRIB_PTH]
        added = 0
        for z in board.Zones():
            polys = z.GetFilledPolysList(z.GetLayer())
            for i in range(polys.OutlineCount()):
                if any(polys.Contains(t, i) for t in ties):
                    continue
                bb = polys.Outline(i).BBox(); done = False
                for iy in range(int((MM(bb.GetTop()) - OY) / router.G), int((MM(bb.GetBottom()) - OY) / router.G) + 1):
                    for ix in range(int((MM(bb.GetLeft()) - OX) / router.G), int((MM(bb.GetRight()) - OX) / router.G) + 1):
                        if not (0 <= ix < r.g.nx and 0 <= iy < r.g.ny) or not r.via_ok(gid, ix, iy): continue
                        x, y = ix * router.G, iy * router.G
                        if all(polys.Contains(pt(x + dx, y + dy), i) for dx, dy in ((0.45, 0), (-0.45, 0), (0, 0.45), (0, -0.45))):
                            r.add_via("GND", gid, x, y); add_via(x, y); added += 1; done = True; break
                    if done: break
        if not added:
            break
    # stitching vias that ended up with no pour around them on one side do nothing: drop them
    conn = board.GetConnectivity()
    for v in [t for t in board.GetTracks() if t.GetClass() == "PCB_VIA" and t.GetNetname() == "GND"]:
        if sum(1 for z in board.Zones() if z.GetFilledPolysList(z.GetLayer()).Contains(v.GetPosition())) < 2 \
                and not conn.GetConnectedTracks(v):
            board.Remove(v)
    filler.Fill(board.Zones())
    pcbnew.SaveBoard(PCB, board)
    return drc()


def drc():
    # KiCad rewrites the project file when it saves a board. Two of its checks compare each
    # footprint with the library copy on this machine, which says nothing about the board itself.
    import json
    pro = HERE / "eggboard.kicad_pro"
    d = json.loads(pro.read_text()) if pro.exists() else {}
    sev = d.setdefault("board", {}).setdefault("design_settings", {}).setdefault("rule_severities", {})
    sev["lib_footprint_issues"] = "ignore"; sev["lib_footprint_mismatch"] = "ignore"
    pro.write_text(json.dumps(d, indent=2))
    board = pcbnew.LoadBoard(PCB)
    (HERE / "work").mkdir(exist_ok=True)
    rpt = HERE / "work" / "drc.txt"
    pcbnew.WriteDRCReport(board, str(rpt), pcbnew.EDA_UNITS_MILLIMETRES, True)
    text = rpt.read_text()
    counts = dict(re.findall(r"\*\* Found (\d+) (DRC violations|unconnected pads|Footprint errors) \*\*", text) and
                  [(k, int(n)) for n, k in re.findall(r"\*\* Found (\d+) (DRC violations|unconnected pads|Footprint errors) \*\*", text)])
    kinds = {}
    for m in re.finditer(r"^\[(\w+)\]: ", text, re.M):
        kinds[m.group(1)] = kinds.get(m.group(1), 0) + 1
    # "lib_footprint_issues" only says this machine has no footprint-library table for the project
    real = {k: v for k, v in kinds.items() if not k.startswith("lib_footprint")}
    print("rule check:", real if real else "clean", "| unconnected:", counts.get("unconnected pads", "?"))
    return real, counts.get("unconnected pads", 0)


# ------------------------------------------------------------------ order files
# JLCPCB's placement machines count rotation differently from KiCad for some packages. These
# offsets are the commonly published ones; JLCPCB's order page shows a picture of every part
# as it will be placed, and that picture is the thing to trust.
# Checked against JLCPCB's placement preview on 7 December 2026: SOT-223, SOIC-8, the radio module,
# the pin header and the USB-C socket (which needs no correction, despite what is commonly published).
# Not yet confirmed there: SOT-23 and SOT-23-6.
JLC_NUDGE = {}
JLC_ROTATION = [(r"^SOT-223", 180), (r"^SOT-23", 180), (r"^SOIC-", 270), (r"^PinHeader_1x", 270)]


def fab():
    out = HERE / "fab"; g = out / "gerbers"
    g.mkdir(parents=True, exist_ok=True); (HERE / "work").mkdir(exist_ok=True)
    for f in g.glob("*"): f.unlink()
    run = lambda *a: subprocess.run(a, check=True, capture_output=True)
    run("kicad-cli", "pcb", "export", "gerbers", "-o", str(g) + "/", "--subtract-soldermask",
        "--layers", "F.Cu,B.Cu,F.Paste,B.Paste,F.SilkS,B.SilkS,F.Mask,B.Mask,Edge.Cuts", PCB)
    run("kicad-cli", "pcb", "export", "drill", "-o", str(g) + "/", "--format", "excellon", "--excellon-separate-th", PCB)
    import zipfile
    with zipfile.ZipFile(out / "eggboard-gerbers.zip", "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(g.glob("*")): z.write(f, f.name)
    # parts list, one line per kind of part
    # One line per catalogue number: the assembler rejects the same part listed on two lines.
    groups = {}
    for ref, (sym, fp, value, mpn, lcsc, *_rest) in ckt.PARTS.items():
        grp = groups.setdefault((lcsc or value, fp.split(":")[1]), {"refs": [], "values": [], "mpn": mpn, "lcsc": lcsc})
        grp["refs"].append(ref)
        if value not in grp["values"]: grp["values"].append(value)
    with open(out / "eggboard-bom.csv", "w", newline="") as fh:
        w = csv.writer(fh); w.writerow(["Comment", "Designator", "Footprint", "LCSC Part #", "Manufacturer part / what to match", "Qty"])
        for (_, fp), grp in groups.items():
            comment = grp["values"][0] if len(grp["values"]) == 1 else grp["mpn"].split(" (")[0]
            w.writerow([comment, ",".join(grp["refs"]), fp, grp["lcsc"], grp["mpn"], len(grp["refs"])])
    # where each part goes
    run("kicad-cli", "pcb", "export", "pos", "-o", str(HERE / "work" / "pos.csv"), "--format", "csv", "--units", "mm", "--side", "front", PCB)
    rows = list(csv.DictReader(open(HERE / "work" / "pos.csv")))
    # JLCPCB places each part by the centre of its pads, which is not always where KiCad's
    # footprint has its reference point (the radio module and the connectors differ).
    centre = {}
    for f in pcbnew.LoadBoard(PCB).GetFootprints():
        boxes = [p.GetBoundingBox() for p in f.Pads() if p.GetNumber()]
        if boxes:
            x0 = min(b.GetLeft() for b in boxes); x1 = max(b.GetRight() for b in boxes)
            y0 = min(b.GetTop() for b in boxes); y1 = max(b.GetBottom() for b in boxes)
            centre[f.GetReference()] = (MM((x0 + x1) // 2), -MM((y0 + y1) // 2))
    moved = []
    with open(out / "eggboard-cpl.csv", "w", newline="") as fh:
        w = csv.writer(fh); w.writerow(["Designator", "Mid X", "Mid Y", "Layer", "Rotation"])
        for r in rows:
            if r["Ref"] not in ckt.PARTS: continue
            rot = float(r["Rot"])
            for pat, add in JLC_ROTATION:
                if re.match(pat, r["Package"]): rot = (rot + add) % 360
            rot %= 360                                   # never a negative angle
            cx, cy = centre.get(r["Ref"], (float(r["PosX"]), float(r["PosY"])))
            nx, ny = JLC_NUDGE.get(r["Ref"], (0.0, 0.0)); cx += nx; cy -= ny
            if abs(cx - float(r["PosX"])) > 0.05 or abs(cy - float(r["PosY"])) > 0.05:
                moved.append(f'{r["Ref"]} by ({cx - float(r["PosX"]):+.2f}, {cy - float(r["PosY"]):+.2f})')
            w.writerow([r["Ref"], f"{cx:.3f}mm", f"{cy:.3f}mm", "Top", f"{rot:.0f}"])
    print("  placement centres that differ from the footprint reference point:", ", ".join(moved))
    need = sum(1 for grp in groups.values() if not grp["lcsc"])
    print(f"fab/: {len(list(g.glob('*')))} Gerber and drill files, {len(groups)} BOM lines ({need} without an LCSC number), {len(rows)} placements")


if __name__ == "__main__":
    sys.path.insert(0, str(HERE))
    cmd = sys.argv[1] if len(sys.argv) > 1 else "place"
    if cmd == "place":
        ok = place(); render()
        sys.exit(0 if ok else 1)
    elif cmd == "route":
        route(); render("routed")
    elif cmd == "drc":
        drc()
    elif cmd == "sch":
        sys.exit(0 if schematic() else 1)
    elif cmd == "fab":
        fab()
    elif cmd == "all":
        real, unconnected = route()
        ok = schematic()
        fab()
        print("RESULT:", "clean" if (not real and not unconnected and ok) else "PROBLEMS - see above")
        sys.exit(0 if (not real and not unconnected and ok) else 1)
