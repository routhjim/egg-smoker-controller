"""A small two-layer grid router for build.py. Not clever, but everything it draws is checked
afterwards by KiCad's own design-rule check.

Tracks run between the centres of a 0.25 mm grid, straight or at 45 degrees. Each net is grown
as a tree, pad by pad, with A*. Ground is left to the copper pours on both sides: each
surface-mount ground pad just gets a short track to a via."""
import heapq, math, random
import numpy as np

G = 0.25                 # grid pitch, mm
CLR = 0.15               # copper-to-copper clearance the board is checked against
MARGIN = 0.06            # extra the router keeps, to cover the coarseness of the grid
VIA_D, VIA_DRILL = 0.6, 0.3
WIDTH = {"sig": 0.2, "pwr": 0.5}
VIA_COST, BOTTOM_COST = 10.0, 1.25
SQ2 = math.sqrt(2)


class Grid:
    def __init__(self, w, h):
        self.nx, self.ny = int(round(w / G)) + 1, int(round(h / G)) + 1
        self.w, self.h = w, h
        # occ[kind][layer]: 0 free, -1 blocked for all, k reserved for net k
        self.occ = {k: [np.zeros((self.ny, self.nx), np.int32) for _ in (0, 1)] for k in ("sig", "pwr", "via")}
        self.halo = {"sig": CLR + MARGIN + WIDTH["sig"] / 2, "pwr": CLR + MARGIN + WIDTH["pwr"] / 2,
                     "via": CLR + MARGIN + VIA_D / 2}
        self.novia = np.zeros((self.ny, self.nx), bool)       # no vias on surface-mount pads

    def _claim(self, a, y0, y1, x0, x1, owner, mask=None):
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, self.nx - 1), min(y1, self.ny - 1)
        if x0 > x1 or y0 > y1: return
        sub = a[y0:y1 + 1, x0:x1 + 1]
        m = np.ones(sub.shape, bool) if mask is None else mask[(y0 - self._my0):(y1 - self._my0) + 1, (x0 - self._mx0):(x1 - self._mx0) + 1]
        if owner < 0:
            sub[m] = -1
        else:
            clash = m & (sub != 0) & (sub != owner)
            sub[m & (sub == 0)] = owner
            sub[clash] = -1

    def rect(self, x0, y0, x1, y1, layers, owner, grow=0.0):
        for kind, h in self.halo.items():
            h += grow
            for l in layers:
                self._claim(self.occ[kind][l], math.ceil((y0 - h) / G - 1e-6), math.floor((y1 + h) / G + 1e-6),
                            math.ceil((x0 - h) / G - 1e-6), math.floor((x1 + h) / G + 1e-6), owner)

    def disc(self, cx, cy, r, layers, owner):
        for kind, h in self.halo.items():
            R = r + h
            x0, x1 = math.ceil((cx - R) / G - 1e-6), math.floor((cx + R) / G + 1e-6)
            y0, y1 = math.ceil((cy - R) / G - 1e-6), math.floor((cy + R) / G + 1e-6)
            if x0 > x1 or y0 > y1: continue
            ys, xs = np.mgrid[y0:y1 + 1, x0:x1 + 1]
            mask = (xs * G - cx) ** 2 + (ys * G - cy) ** 2 <= R * R + 1e-9
            self._mx0, self._my0 = x0, y0
            for l in layers:
                self._claim(self.occ[kind][l], y0, y1, x0, x1, owner, mask)


class Router:
    def __init__(self, w, h, seed=1):
        self.g = Grid(w, h)
        self.rng = random.Random(seed)
        self.tracks, self.vias = [], []          # (net, layer, x0, y0, x1, y1, width), (net, x, y)
        self.failed = []

    # ---- obstacles -------------------------------------------------------------------------
    def block_rect(self, x0, y0, x1, y1, layers=(0, 1)):
        self.g.rect(x0, y0, x1, y1, layers, -1)

    def block_disc(self, cx, cy, r, layers=(0, 1)):
        self.g.disc(cx, cy, r, layers, -1)

    def add_pad(self, netid, x0, y0, x1, y1, layers, smd, grow=0.0):
        self.g.rect(x0, y0, x1, y1, layers, netid if netid else -1, grow)
        # no vias in surface-mount pads, and none crowding a drilled hole
        h = VIA_D / 2 + (0.05 if smd else 0.35)
        a, b = max(math.ceil((y0 - h) / G), 0), min(math.floor((y1 + h) / G), self.g.ny - 1)
        c, d = max(math.ceil((x0 - h) / G), 0), min(math.floor((x1 + h) / G), self.g.nx - 1)
        self.g.novia[a:b + 1, c:d + 1] = True

    def add_via(self, net, netid, x, y):
        self.vias.append((net, x, y))
        self.g.disc(x, y, VIA_D / 2, (0, 1), netid)
        r = int(round(0.9 / G)); ix, iy = int(round(x / G)), int(round(y / G))      # keep later vias of any net off this one
        self.g.novia[max(iy - r, 0):iy + r + 1, max(ix - r, 0):ix + r + 1] = True

    def via_ok(self, netid, ix, iy):
        g = self.g
        return (not g.novia[iy, ix]) and all(g.occ[k][l][iy, ix] in (0, netid) for k in ("sig", "via") for l in (0, 1))

    @staticmethod
    def pad_cells(x0, y0, x1, y1, layers):
        cells = [(l, ix, iy) for l in layers
                 for iy in range(math.ceil((y0 + 0.04) / G), math.floor((y1 - 0.04) / G) + 1)
                 for ix in range(math.ceil((x0 + 0.04) / G), math.floor((x1 - 0.04) / G) + 1)]
        if not cells:
            cells = [(l, round((x0 + x1) / 2 / G), round((y0 + y1) / 2 / G)) for l in layers]
        return cells

    # ---- search ----------------------------------------------------------------------------
    def _free(self, kind, netid, own):
        nx = self.g.nx
        out = []
        for l in (0, 1):
            a = self.g.occ[kind][l]
            f = ((a == 0) | (a == netid))
            for (ll, ix, iy) in own:
                if ll == l: f[iy, ix] = True
            out.append(f.ravel().tolist())
        return out

    def astar(self, netid, cls, sources, targets, own):
        g = self.g; nx, ny = g.nx, g.ny
        free = self._free(cls, netid, own)
        vfree = self._free("via", netid, ())
        novia = g.novia.ravel().tolist()
        tset = set(targets)
        tx = sum(c[1] for c in targets) / len(targets); ty = sum(c[2] for c in targets) / len(targets)
        def hfun(ix, iy):
            dx, dy = abs(ix - tx), abs(iy - ty)
            return (max(dx, dy) + (SQ2 - 1) * min(dx, dy)) * 0.999
        dist, prev, heap = {}, {}, []
        for s in sources:
            dist[s] = 0.0; heapq.heappush(heap, (hfun(s[1], s[2]), 0.0, s))
        steps = ((1, 0, 1.0), (-1, 0, 1.0), (0, 1, 1.0), (0, -1, 1.0), (1, 1, SQ2), (1, -1, SQ2), (-1, 1, SQ2), (-1, -1, SQ2))
        while heap:
            _, d, cur = heapq.heappop(heap)
            if d > dist.get(cur, 1e18): continue
            if cur in tset:
                path = [cur]
                while cur in prev: cur = prev[cur]; path.append(cur)
                return path[::-1]
            l, ix, iy = cur
            fl = free[l]; lc = BOTTOM_COST if l else 1.0
            for dx, dy, c in steps:
                jx, jy = ix + dx, iy + dy
                if not (0 <= jx < nx and 0 <= jy < ny): continue
                if not fl[jy * nx + jx]: continue
                if dx and dy and not (fl[iy * nx + jx] and fl[jy * nx + ix]): continue
                nd = d + c * lc; nxt = (l, jx, jy)
                if nd < dist.get(nxt, 1e18):
                    dist[nxt] = nd; prev[nxt] = cur; heapq.heappush(heap, (nd + hfun(jx, jy), nd, nxt))
            i = iy * nx + ix
            if free[1 - l][i] and vfree[0][i] and vfree[1][i] and not novia[i]:
                nd = d + VIA_COST; nxt = (1 - l, ix, iy)
                if nd < dist.get(nxt, 1e18):
                    dist[nxt] = nd; prev[nxt] = cur; heapq.heappush(heap, (nd + hfun(ix, iy), nd, nxt))
        return None

    # ---- committing a path ------------------------------------------------------------------
    def commit(self, net, netid, cls, path):
        w = WIDTH[cls]
        for (l, ix, iy) in path:
            self.g.disc(ix * G, iy * G, w / 2, (l,), netid)
        i = 0
        while i < len(path) - 1:
            l, ix, iy = path[i]; l2, jx, jy = path[i + 1]
            if l != l2:
                self.add_via(net, netid, ix * G, iy * G)
                i += 1; continue
            dx, dy = jx - ix, jy - iy; j = i + 1
            while j < len(path) - 1 and path[j + 1][0] == l and (path[j + 1][1] - path[j][1], path[j + 1][2] - path[j][2]) == (dx, dy):
                j += 1
            self.tracks.append((net, l, ix * G, iy * G, path[j][1] * G, path[j][2] * G, w))
            i = j

    def stub(self, net, cls, layer, px, py, cell):
        """Join a pad's exact centre to the grid cell the route starts or ends on."""
        cx, cy = cell[1] * G, cell[2] * G
        if abs(cx - px) > 1e-6 or abs(cy - py) > 1e-6:
            self.tracks.append((net, layer, px, py, cx, cy, WIDTH[cls]))

    # ---- one net: grow a tree over its pads ----------------------------------------------------
    def route_net(self, net, netid, cls, pads):
        """pads: [(cx, cy, x0, y0, x1, y1, layers)]. Returns the number of pads left unconnected."""
        own = [c for p in pads for c in self.pad_cells(*p[2:6], p[6])]
        cells = [self.pad_cells(*p[2:6], p[6]) for p in pads]
        # start from one end of the closest pair of pads, so short hops are made before long hauls
        first = min(((math.hypot(a[0] - b[0], a[1] - b[1]), i) for i, a in enumerate(pads) for j, b in enumerate(pads) if i != j))[1]
        done = {first}; tree = set(cells[first]); missed = 0
        todo = set(range(len(pads))) - done
        while todo:
            k = min(todo, key=lambda t: min(math.hypot(pads[t][0] - pads[d][0], pads[t][1] - pads[d][1]) for d in done))
            todo.discard(k)
            path = self.astar(netid, cls, tree, cells[k], own)
            if path is None:
                missed += 1; self.failed.append((net, pads[k][0], pads[k][1])); continue
            self.commit(net, netid, cls, path)
            tree.update(path); tree.update(cells[k]); done.add(k)
            # exact pad centres at both ends
            for end in (path[0], path[-1]):
                for p, cs in zip(pads, cells):
                    if end in cs:
                        self.stub(net, cls, end[0], p[0], p[1], end); break
        return missed

    def stitch(self, net, netid, pitch=4.0):
        """Vias on a coarse lattice wherever both sides are clear, tying the two ground pours together."""
        g = self.g; nx = g.nx; n = 0
        step = int(round(pitch / G))
        for iy in range(step // 2, g.ny, step):
            for ix in range(step // 2, nx, step):
                free = self._free("sig", netid, ()); vfree = self._free("via", netid, ())
                i = iy * nx + ix
                if free[0][i] and free[1][i] and vfree[0][i] and vfree[1][i] and not g.novia[iy, ix]:
                    self.add_via(net, netid, ix * G, iy * G); n += 1
        return n

    # ---- ground: a short track and a via from each surface-mount ground pad -------------------
    def ground_via(self, net, netid, pad, reach=24):
        cx, cy, x0, y0, x1, y1, layers = pad
        g = self.g; nx = g.nx
        own = self.pad_cells(x0, y0, x1, y1, (0,))
        free = self._free("sig", netid, own); vfree = self._free("via", netid, ()); novia = g.novia.ravel().tolist()
        seen = set(own); frontier = list(own); prev = {}
        have = {(round(x / G), round(y / G)) for n, x, y in self.vias if n == net}
        while frontier:
            nxt = []
            for cur in frontier:
                l, ix, iy = cur; i = iy * nx + ix
                if (ix, iy) in have:                      # an earlier ground via is within reach: share it
                    path = [cur]
                    while cur in prev: cur = prev[cur]; path.append(cur)
                    path = path[::-1]
                    self.commit(net, netid, "sig", path); self.stub(net, "sig", 0, cx, cy, path[0])
                    return True
                if free[1][i] and vfree[0][i] and vfree[1][i] and not novia[i]:
                    path = [cur]
                    while cur in prev: cur = prev[cur]; path.append(cur)
                    path = path[::-1] + [(1, ix, iy)]
                    self.commit(net, netid, "sig", path); self.stub(net, "sig", 0, cx, cy, path[0])
                    return True
                if max(abs(ix * G - cx), abs(iy * G - cy)) > reach * G: continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    c = (0, ix + dx, iy + dy)
                    if 0 <= c[1] < nx and 0 <= c[2] < g.ny and c not in seen and free[0][c[2] * nx + c[1]]:
                        seen.add(c); prev[c] = cur; nxt.append(c)
            frontier = nxt
        return False
